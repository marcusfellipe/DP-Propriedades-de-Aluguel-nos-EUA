# Funções auxiliares de formatação e de estimação com pesos amostrais.

# Números no padrão brasileiro: vírgula decimal e ponto de milhar
fmt <- function(x, d = 0) {
  formatC(x, format = "f", digits = d, decimal.mark = ",", big.mark = ".")
}
fmt_pct <- function(x, d = 1) paste0(fmt(100 * x, d), "\\%")
fmt_p <- function(p) ifelse(p < 0.001, "< 0,001", fmt(p, 3))
fmt_usd <- function(x, d = 0) paste0("US\\$ ", fmt(x, d))

# Variação percentual associada a um coeficiente em escala log
pct_log <- function(b) 100 * (exp(b) - 1)

# ---------------------------------------------------------------------
# Estimativas ponderadas com erro padrão por replicação (SDR).
# A metodologia da RHFS 2024 usa replicação por diferenças sucessivas
# com 100 réplicas: Var = (4/100) * soma((theta_r - theta)^2).
# ---------------------------------------------------------------------
media_pond <- function(x, w) sum(w * x) / sum(w)

mediana_pond <- function(x, w) {
  o <- order(x)
  x <- x[o]; w <- w[o]
  acum <- cumsum(w) / sum(w)
  x[which(acum >= 0.5)[1]]
}

estima_sdr <- function(dados, estatistica, var, n_rep = 100) {
  # estatistica: função (x, w) -> número
  x <- dados[[var]]
  theta <- estatistica(x, dados$WEIGHT)
  reps <- vapply(seq_len(n_rep), function(r) {
    estatistica(x, dados[[paste0("REPWGT", r)]])
  }, numeric(1))
  ep <- sqrt(4 / n_rep * sum((reps - theta)^2))
  c(estimativa = theta, ep = ep,
    ic_inf = theta - 1.96 * ep, ic_sup = theta + 1.96 * ep)
}

# Tabela em LaTeX no padrão do relatório (a legenda vem do bloco do Quarto)
tabela <- function(df, alinhamento = NULL, digitos = 2, ...) {
  tab <- knitr::kable(df, format = "latex", booktabs = TRUE, escape = FALSE,
                      align = alinhamento, digits = digitos, linesep = "",
                      format.args = list(decimal.mark = ",", big.mark = "."), ...)
  # Fonte menor para as tabelas caberem na largura da página
  structure(paste0("\\small\n", tab), format = "latex", class = "knitr_kable")
}

# Nomes legíveis para os termos dos modelos
rotula_termo <- function(t) {
  t <- sub("^\\(Intercept\\)$", "Intercepto", t)
  t <- sub("^log_unidades$", "ln(nº de unidades)", t)
  t <- sub("^I\\(log_unidades\\^2\\)$", "ln(nº de unidades)²", t)
  t <- sub("^log_valor_unid$", "ln(valor de mercado por unidade)", t)
  t <- sub("^gestao", "Gestão: ", t)
  t <- sub("^outras_propSim$", "Dono tem outras propriedades", t)
  t <- sub("^propagandaSim$", "Anuncia vagas", t)
  t <- sub("^comercialSim$", "Tem espaço comercial", t)
  t <- sub("^eletricidadeSim$", "Eletricidade incluída no aluguel", t)
  t <- sub("^estrato", "Estrato amostral: ", t)
  t
}
