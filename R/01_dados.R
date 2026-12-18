# Leitura, limpeza e divisão treino/teste.
# Mantém os oito preditores, a base de modelagem e a semente do Check-in #3.
# Entrada: dados/brutos/rhfspuf2024.csv
# Saída:   dados/processados/base_modelagem.rds e dados/processados/divisao.rds

bruta <- readr::read_csv(file.path("dados", "brutos", "rhfspuf2024.csv"),
                         show_col_types = FALSE)

# Variáveis usadas nos modelos
vars_uso <- c("OPEX_R", "TOTCOLL", "NUMUNITS_R", "MRKTVALPU_R", "MNGMNT",
              "OWNOTHPROP", "ADVERTISE", "COMMSPACE", "IELEC", "DEBT")

# Códigos especiais do codebook: -9 = não informado, -8 = não se aplica
limpa <- bruta |>
  mutate(across(all_of(vars_uso), ~ if_else(.x %in% c(-9, -8), NA_real_, .x)))

# Despesa anual por unidade abaixo deste valor é tratada como implausível
# (menos de US$ 100 por ano, cerca de US$ 8 por mês)
LIMITE_OPEX <- 100

dados <- limpa |>
  mutate(
    opex_unid     = OPEX_R / NUMUNITS_R,
    opex_implaus  = !is.na(opex_unid) & opex_unid < LIMITE_OPEX,
    opex_unid     = if_else(opex_implaus, NA_real_, opex_unid),
    log_opex_unid = log(opex_unid),
    # Receita por unidade: só para a comparação pedida na devolutiva do #3
    log_receita     = if_else(TOTCOLL > 0, log(TOTCOLL), NA_real_),
    log_receita_unid = if_else(TOTCOLL > 0, log(TOTCOLL / NUMUNITS_R), NA_real_),
    log_unidades  = log(NUMUNITS_R),
    log_valor_unid = log(MRKTVALPU_R),
    hipoteca      = factor(DEBT, levels = c(2, 1), labels = c("Não", "Sim")),
    # Referências iguais às do Check-in #3 (categoria mais frequente ou "não")
    gestao        = factor(MNGMNT, levels = c(3, 1, 2, 4),
                           labels = c("Empresa administradora", "Dono ou agente não pago",
                                      "Agente contratado", "Outra")),
    outras_prop   = factor(OWNOTHPROP, levels = c(2, 1), labels = c("Não", "Sim")),
    propaganda    = factor(ADVERTISE, levels = c(2, 1), labels = c("Não", "Sim")),
    comercial     = factor(COMMSPACE, levels = c(2, 1), labels = c("Não", "Sim")),
    eletricidade  = factor(IELEC, levels = c(2, 1), labels = c("Não", "Sim")),
    estrato       = factor(SAMPSTRATA, levels = c("02", "00", "01", "03", "04"),
                           labels = c("5 a 24", "1", "2 a 4", "25 a 49", "50 ou mais"))
  )

preditores <- c("log_unidades", "log_valor_unid", "gestao", "outras_prop",
                "propaganda", "comercial", "eletricidade", "estrato")

# ---------------------------------------------------------------------
# Base de modelagem: os oito preditores completos (mesma regra do #3)
# ---------------------------------------------------------------------
base_modelagem <- dados |> tidyr::drop_na(all_of(preditores))
base_linear <- base_modelagem |> filter(!is.na(log_opex_unid))
base_logistica <- base_modelagem |> filter(!is.na(hipoteca))
n_implaus <- sum(base_modelagem$opex_implaus)

fluxo <- tibble::tibble(
  Etapa = c("Base original (RHFS 2024, arquivo público)",
            "Com os oito preditores completos (base de modelagem)",
            "Modelo linear: com despesa operacional informada",
            "Modelo linear: sem despesa implausível",
            "Modelo logístico: com resposta sobre hipoteca"),
  Observacoes = c(nrow(bruta), nrow(base_modelagem),
                  sum(!is.na(base_modelagem$OPEX_R)), nrow(base_linear),
                  nrow(base_logistica)),
  Motivo = c("",
             "Algum preditor com código -9 ou -8 (sobretudo o valor por unidade)",
             "OPEX\\_R = -9 em grande parte dos registros",
             paste0("Despesa abaixo de US\\$ ", LIMITE_OPEX, " por unidade ao ano"),
             "DEBT = -9 vira ausente")
)

# ---------------------------------------------------------------------
# Divisão treino/teste, feita uma única vez (80/20) com a semente do #3,
# estratificada pela situação de DEBT (sim, não e ausente como estrato).
# O teste só é usado na avaliação final.
# ---------------------------------------------------------------------
base_modelagem <- base_modelagem |>
  mutate(estrato_debt = forcats::fct_na_value_to_level(hipoteca, "Ausente"))

set.seed(2024)
divisao <- rsample::initial_split(base_modelagem, prop = 0.8, strata = estrato_debt)
treino <- rsample::training(divisao)
teste  <- rsample::testing(divisao)

treino_lin <- treino |> filter(!is.na(log_opex_unid))
teste_lin  <- teste  |> filter(!is.na(log_opex_unid))
treino_log <- treino |> filter(!is.na(hipoteca))
teste_log  <- teste  |> filter(!is.na(hipoteca))

saveRDS(base_modelagem, file.path("dados", "processados", "base_modelagem.rds"))
saveRDS(list(treino = treino, teste = teste),
        file.path("dados", "processados", "divisao.rds"))
