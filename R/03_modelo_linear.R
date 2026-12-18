# Regressão linear múltipla: log(despesa operacional anual por unidade).
# Candidatos com os preditores do Check-in #3.
# Validação cruzada 10-fold apenas no treino; teste usado uma vez, no fim.

f_amp <- ~ log_unidades + log_valor_unid + gestao + outras_prop + propaganda +
  comercial + eletricidade + estrato

formulas_lin <- list(
  "Nulo"       = log_opex_unid ~ 1,
  "Inicial"    = log_opex_unid ~ log_unidades + log_valor_unid,
  "Ampliado"   = update(f_amp, log_opex_unid ~ .),
  "Modificado" = update(f_amp, log_opex_unid ~ . + I(log_unidades^2))
)

rmse <- function(obs, prev) sqrt(mean((obs - prev)^2))

# Mesmos folds para todos os candidatos
set.seed(2024)
folds_lin <- rsample::vfold_cv(treino_lin, v = 10)

cv_lin <- purrr::map_dfr(names(formulas_lin), function(nome) {
  erros <- vapply(folds_lin$splits, function(s) {
    ajuste <- lm(formulas_lin[[nome]], data = rsample::analysis(s))
    val <- rsample::assessment(s)
    rmse(val$log_opex_unid, predict(ajuste, newdata = val))
  }, numeric(1))
  tibble::tibble(Modelo = nome,
                 Coeficientes = length(coef(lm(formulas_lin[[nome]], data = treino_lin))) - 1,
                 rmse_cv = mean(erros), ep_cv = sd(erros) / sqrt(length(erros)))
})

# Escolha entre o ampliado e o modificado (os candidatos do Check-in #3):
# menor RMSE médio, mas se a diferença for menor que um erro padrão fica o
# mais simples (regra de um erro padrão).
rmse_de <- function(m) cv_lin$rmse_cv[cv_lin$Modelo == m]
ep_de <- function(m) cv_lin$ep_cv[cv_lin$Modelo == m]
melhor_cv_lin <- if (rmse_de("Modificado") < rmse_de("Ampliado")) "Modificado" else "Ampliado"
dif_cv <- abs(rmse_de("Modificado") - rmse_de("Ampliado"))
ep_melhor <- ep_de(melhor_cv_lin)
nome_final_lin <- if (melhor_cv_lin == "Modificado" && dif_cv > ep_melhor) "Modificado" else "Ampliado"

m_nulo <- lm(formulas_lin[["Nulo"]], data = treino_lin)
m_amp  <- lm(formulas_lin[["Ampliado"]], data = treino_lin)
m_lin  <- lm(formulas_lin[[nome_final_lin]], data = treino_lin)
g_lin  <- broom::glance(m_lin)

# Coeficientes com IC 95% e leitura em variação percentual
coef_lin <- broom::tidy(m_lin, conf.int = TRUE) |>
  mutate(pct = pct_log(estimate), pct_inf = pct_log(conf.low),
         pct_sup = pct_log(conf.high))
coef_de <- function(termo) coef_lin |> filter(term == termo)

# Elasticidades: efeito de dobrar o número de unidades ou o valor por unidade
dobra <- function(b) 100 * (2^b - 1)

# ---------------------------------------------------------------------
# Avaliação final no teste (uma vez)
# ---------------------------------------------------------------------
prev_teste_lin  <- predict(m_lin, newdata = teste_lin)
rmse_teste_lin  <- rmse(teste_lin$log_opex_unid, prev_teste_lin)
rmse_teste_nulo <- rmse(teste_lin$log_opex_unid, predict(m_nulo, newdata = teste_lin))

fator_erro <- exp(rmse_teste_lin)
razao_obs_prev <- exp(teste_lin$log_opex_unid - prev_teste_lin)
erro_mediano_pct <- median(abs(razao_obs_prev - 1))
pct_dentro_50 <- mean(razao_obs_prev >= 0.5 & razao_obs_prev <= 2)

# ---------------------------------------------------------------------
# Diagnóstico
# ---------------------------------------------------------------------
n_lin <- nobs(m_lin)
rs_lin <- rstudent(m_lin)
n_out_lin <- sum(abs(rs_lin) > 3)
cook_lin <- cooks.distance(m_lin)
n_cook_lin <- sum(cook_lin > 4 / n_lin)
max_cook_lin <- max(cook_lin)

vif_lin <- car::vif(m_amp)
vif_tab <- tibble::tibble(
  Variavel = rownames(vif_lin),
  GL = vif_lin[, "Df"],
  GVIF_aj = vif_lin[, "GVIF^(1/(2*Df))"]
)
max_gvif_aj <- max(vif_tab$GVIF_aj)

# Sensibilidade aos pesos amostrais: mesmos dados de treino, ajuste ponderado
m_lin_w <- lm(formula(m_lin), data = treino_lin, weights = WEIGHT)
sens_pesos <- full_join(
  broom::tidy(m_lin) |> select(term, sem = estimate),
  broom::tidy(m_lin_w) |> select(term, com = estimate),
  by = "term")

# Quanto os preditores explicam de cada resposta (devolutiva do #3):
# receita total, receita por unidade e despesa por unidade, no treino
r2_de <- function(resp) {
  dd <- treino |> filter(!is.na(.data[[resp]]))
  m <- lm(update(f_amp, as.formula(paste(resp, "~ ."))), data = dd)
  tibble::tibble(n = nobs(m), r2 = summary(m)$r.squared,
                 r2_aj = summary(m)$adj.r.squared)
}
comp_respostas <- dplyr::bind_rows(
  r2_de("log_receita") |> mutate(Resposta = "ln(receita total), como no Check-in \\#3"),
  r2_de("log_receita_unid") |> mutate(Resposta = "ln(receita por unidade)"),
  r2_de("log_opex_unid") |> mutate(Resposta = "ln(despesa operacional por unidade)")
)
r2_receita_total <- comp_respostas$r2[1]
r2_receita_unid  <- comp_respostas$r2[2]

# Perfis concretos (os mesmos do Check-in #3, com o estrato coerente com o porte)
novo_perfil <- function(un, valor, ge, op, pr, co, el, es) {
  tibble::tibble(
    log_unidades   = log(un),
    log_valor_unid = log(valor),
    gestao       = factor(ge, levels = levels(treino$gestao)),
    outras_prop  = factor(op, levels = levels(treino$outras_prop)),
    propaganda   = factor(pr, levels = levels(treino$propaganda)),
    comercial    = factor(co, levels = levels(treino$comercial)),
    eletricidade = factor(el, levels = levels(treino$eletricidade)),
    estrato      = factor(es, levels = levels(treino$estrato)))
}
perfis <- dplyr::bind_rows(
  novo_perfil(12, 120000, "Empresa administradora", "Não", "Não", "Não", "Não", "5 a 24"),
  novo_perfil(150, 200000, "Empresa administradora", "Não", "Sim", "Não", "Não", "50 ou mais"))
perfis_desc <- c("12 unidades, US\\$ 120 mil por unidade, não anuncia",
                 "150 unidades, US\\$ 200 mil por unidade, anuncia")

pred_ic <- predict(m_lin, perfis, interval = "confidence")
pred_ip <- predict(m_lin, perfis, interval = "prediction")
