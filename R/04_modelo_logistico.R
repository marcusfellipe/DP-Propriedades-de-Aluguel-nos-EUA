# Regressão logística: probabilidade de o imóvel ter hipoteca (DEBT = 1).
# Classe de interesse = "Sim", segundo nível do fator (event_level = "second").

# Os dois modelos do Check-in #3: simples (porte) e múltiplo (oito preditores)
formulas_log <- list(
  "Simples"  = hipoteca ~ log_unidades,
  "Múltiplo" = update(f_amp, hipoteca ~ .)
)

# Custos relativos dos erros, definidos com o cliente (ver seção 5):
# deixar de fora um imóvel com hipoteca custa o dobro de visitar um sem hipoteca
CUSTO_FN <- 2
CUSTO_FP <- 1

set.seed(2025)
folds_log <- rsample::vfold_cv(treino_log, v = 10, strata = hipoteca)

# Previsões fora do fold (out-of-fold) para cada candidato
oof <- purrr::map_dfr(names(formulas_log), function(nome) {
  purrr::map_dfr(seq_along(folds_log$splits), function(i) {
    s <- folds_log$splits[[i]]
    ajuste <- glm(formulas_log[[nome]], data = rsample::analysis(s),
                  family = binomial)
    val <- rsample::assessment(s)
    tibble::tibble(Modelo = nome, fold = i, hipoteca = val$hipoteca,
                   prob = predict(ajuste, newdata = val, type = "response"))
  })
})

cv_log <- oof |>
  group_by(Modelo, fold) |>
  summarise(auc = yardstick::roc_auc_vec(hipoteca, prob, event_level = "second"),
            logloss = yardstick::mn_log_loss_vec(hipoteca, prob, event_level = "second"),
            .groups = "drop") |>
  group_by(Modelo) |>
  summarise(auc_cv = mean(auc), auc_ep = sd(auc) / sqrt(n()),
            ll_cv = mean(logloss), ll_ep = sd(logloss) / sqrt(n()),
            .groups = "drop")

nome_final_log <- cv_log$Modelo[which.max(cv_log$auc_cv)]

# Limiar: menor custo esperado nas previsões fora do fold do modelo escolhido
oof_final <- oof |> filter(Modelo == nome_final_log)
grade <- seq(0.05, 0.95, by = 0.01)
custo_limiar <- purrr::map_dfr(grade, function(l) {
  prev <- oof_final$prob >= l
  obs <- oof_final$hipoteca == "Sim"
  tibble::tibble(limiar = l,
                 fn = sum(obs & !prev), fp = sum(!obs & prev),
                 custo = (CUSTO_FN * fn + CUSTO_FP * fp) / length(obs))
})
limiar <- custo_limiar$limiar[which.min(custo_limiar$custo)]

# Sensibilidade do limiar a outras razões de custo (apêndice)
limiar_para <- function(razao) {
  obs <- oof_final$hipoteca == "Sim"
  custos <- vapply(grade, function(l) {
    prev <- oof_final$prob >= l
    razao * sum(obs & !prev) + sum(!obs & prev)
  }, numeric(1))
  grade[which.min(custos)]
}
limiares_alt <- tibble::tibble(razao = c(1, 1.5, 2, 3),
                               limiar = vapply(c(1, 1.5, 2, 3), limiar_para, numeric(1)))

# Modelo final ajustado em todo o treino
m_log <- glm(formulas_log[[nome_final_log]], data = treino_log, family = binomial)

or_log <- broom::tidy(m_log, conf.int = TRUE, exponentiate = TRUE)
or_de <- function(termo) or_log |> filter(term == termo)

# Probabilidades para perfis concretos (mesmos perfis do modelo linear)
prob_perfis <- predict(m_log, newdata = perfis, type = "response")

# Perfil 1 com dono que possui outras propriedades
perfil_1_outras <- perfis[1, ] |>
  mutate(outras_prop = factor("Sim", levels = levels(treino$outras_prop)))
prob_1_outras <- predict(m_log, newdata = perfil_1_outras, type = "response")

# ---------------------------------------------------------------------
# Avaliação final no teste (uma vez)
# ---------------------------------------------------------------------
aval_teste <- teste_log |>
  mutate(prob = predict(m_log, newdata = teste_log, type = "response"),
         classe = factor(if_else(prob >= limiar, "Sim", "Não"),
                         levels = c("Não", "Sim")))

mc <- yardstick::conf_mat(aval_teste, truth = hipoteca, estimate = classe)
met_teste <- tibble::tibble(
  sens = yardstick::sens_vec(aval_teste$hipoteca, aval_teste$classe, event_level = "second"),
  espec = yardstick::spec_vec(aval_teste$hipoteca, aval_teste$classe, event_level = "second"),
  prec = yardstick::precision_vec(aval_teste$hipoteca, aval_teste$classe, event_level = "second"),
  acur = yardstick::accuracy_vec(aval_teste$hipoteca, aval_teste$classe),
  auc = yardstick::roc_auc_vec(aval_teste$hipoteca, aval_teste$prob, event_level = "second")
)
prev_teste <- mean(teste_log$hipoteca == "Sim")

# Matriz de confusão em números absolutos
tab_mc <- as.data.frame(mc$table) |>
  tidyr::pivot_wider(names_from = Truth, values_from = Freq)
vp <- mc$table["Sim", "Sim"]; fn <- mc$table["Não", "Sim"]
fp <- mc$table["Sim", "Não"]; vn <- mc$table["Não", "Não"]

# Custo da regra do modelo x regra trivial "visitar todos" (no teste)
custo_modelo_teste <- CUSTO_FN * fn + CUSTO_FP * fp
custo_todos_teste  <- CUSTO_FP * sum(teste_log$hipoteca == "Não")
custo_ninguem_teste <- CUSTO_FN * sum(teste_log$hipoteca == "Sim")

# Desempenho no limiar 0,5 (referência do Check-in #3), também no teste
classe_05 <- factor(if_else(aval_teste$prob >= 0.5, "Sim", "Não"), levels = c("Não", "Sim"))
sens_05 <- yardstick::sens_vec(aval_teste$hipoteca, classe_05, event_level = "second")
espec_05 <- yardstick::spec_vec(aval_teste$hipoteca, classe_05, event_level = "second")
