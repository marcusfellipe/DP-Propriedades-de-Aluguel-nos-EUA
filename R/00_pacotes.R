# Pacotes usados no projeto. Instala apenas o que estiver faltando.
pacotes <- c("readr", "dplyr", "tidyr", "tibble", "purrr", "forcats", "ggplot2", "scales",
             "broom", "rsample", "yardstick", "car", "knitr")

faltando <- pacotes[!vapply(pacotes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltando) > 0) {
  install.packages(faltando, repos = "https://cloud.r-project.org")
}

invisible(lapply(pacotes, function(p) {
  suppressPackageStartupMessages(library(p, character.only = TRUE))
}))
