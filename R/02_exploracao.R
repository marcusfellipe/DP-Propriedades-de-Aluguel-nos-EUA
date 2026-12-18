# Números descritivos e estimativas ponderadas para a população.
# Usa os objetos criados em 01_dados.R.

faixa_unid_lab <- c("1 unidade", "2 a 4", "5 a 24", "25 a 49", "50 ou mais")
dados <- dados |>
  mutate(faixa_unid = factor(NUMCAT_R, levels = 0:4, labels = faixa_unid_lab))

# Composição da amostra x composição da população (pesos amostrais)
composicao <- dados |>
  group_by(faixa_unid) |>
  summarise(n = n(), peso = sum(WEIGHT),
            opex_inf = mean(!is.na(OPEX_R)), .groups = "drop") |>
  mutate(pct_amostra = n / sum(n), pct_pop = peso / sum(peso))

pct_50_amostra <- composicao$pct_amostra[composicao$faixa_unid == "50 ou mais"]
pct_50_pop     <- composicao$pct_pop[composicao$faixa_unid == "50 ou mais"]
pct_1_pop      <- composicao$pct_pop[composicao$faixa_unid == "1 unidade"]
pct_opex_ausente <- mean(is.na(dados$OPEX_R))

# Mediana do número de unidades: amostra x população
mediana_unid_amostra <- median(dados$NUMUNITS_R)
mediana_unid_pop <- mediana_pond(dados$NUMUNITS_R, dados$WEIGHT)

# Estimativas ponderadas com erro padrão por replicação
d_debt <- dados |> filter(!is.na(hipoteca)) |>
  mutate(tem_hip = as.numeric(hipoteca == "Sim"))
est_hip <- estima_sdr(d_debt, media_pond, "tem_hip")
pct_hip_amostra <- mean(d_debt$tem_hip)

d_opex <- dados |> filter(!is.na(opex_unid))
est_mediana_opex <- estima_sdr(d_opex, mediana_pond, "opex_unid")

# Base do modelo linear: quartis e medianas por forma de gestão (sem pesos)
q_opex <- quantile(base_linear$opex_unid, c(0.25, 0.5, 0.75))
opex_gestao <- base_linear |>
  group_by(gestao) |>
  summarise(n = n(), mediana = median(opex_unid), .groups = "drop")
mediana_de <- function(g) opex_gestao$mediana[opex_gestao$gestao == g]

# Despesa por unidade com e sem eletricidade incluída no aluguel
opex_eletr <- base_linear |>
  group_by(eletricidade) |>
  summarise(n = n(), mediana = median(opex_unid), .groups = "drop")

# Proporção com hipoteca por faixa de unidades (base logística, sem pesos)
hip_faixa <- base_logistica |>
  mutate(faixa_unid = factor(NUMCAT_R, levels = 0:4, labels = faixa_unid_lab)) |>
  group_by(faixa_unid) |>
  summarise(n = n(), pct = mean(hipoteca == "Sim"), .groups = "drop")

# Ausência e arredondamento em variáveis citadas nas devolutivas
pct_aus_mrktval <- mean(bruta$MRKTVALPU_R < 0)
pct_aus_totcoll <- mean(bruta$TOTCOLL < 0)
n_totcoll_zero <- sum(bruta$TOTCOLL == 0)
n_totcoll_25 <- sum(bruta$TOTCOLL == 25000)
