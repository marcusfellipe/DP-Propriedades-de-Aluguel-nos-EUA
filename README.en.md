<div align="center">

# Operating Costs and Mortgage Debt of U.S. Rental Properties

**An analysis of the 2024 Rental Housing Finance Survey (RHFS) microdata in R and Quarto**

[![Status](https://img.shields.io/badge/status-complete-2E5E8C)](#)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.3-276DC3?logo=r&logoColor=white)](https://www.r-project.org/)
[![Quarto](https://img.shields.io/badge/Quarto-PDF%20via%20LaTeX-4A7A9D)](https://quarto.org/)
[![Data](https://img.shields.io/badge/data-RHFS%202024%20(PUF)-B5651D)](#data)
[![Reproducible](https://img.shields.io/badge/reproducible-fixed%20seeds-555555)](#how-to-reproduce)

[Português](README.md) · **English**

</div>

---

## Contents

- [About the project](#about-the-project)
- [Client question](#client-question)
- [Key findings](#key-findings)
- [Data](#data)
- [Methodology](#methodology)
- [How to reproduce](#how-to-reproduce)
- [Repository structure](#repository-structure)
- [Check-in history](#check-in-history)
- [Team](#team)
- [References](#references)

---

## About the project

This project was developed for the **Introduction to Data Science** course over four check-ins by the consultancy **Data Processing – Properties in USA**. It starts from the public-use microdata of the 2024 *Rental Housing Finance Survey*, conducted by the U.S. Census Bureau for the U.S. Department of Housing and Urban Development (HUD), and ends with a consulting report written for a client facing a decision.

The final report is a **Quarto** document that rebuilds the entire analysis from the raw file when rendered: data import, cleaning, models, tables, figures and every number quoted in the text. The PDF is produced through LaTeX, and the generated `.tex` file is kept in the repository. The report itself is written in Portuguese.

## Client question

The client is a **Housing Agency** running an affordable rental support program. It needs to decide:

1. whether to set **reference tiers by property type** for the per-unit payment, instead of a single amount;
2. whether it can **pre-select mortgaged properties** for a refinancing program without visiting all of them.

## Key findings

| Finding | Result |
|---|---|
| Owner-managed properties | Operating cost per unit about **25% lower** than properties run by a management company |
| Commercial space | Operating cost per unit about **34% higher** |
| Property value | When market value per unit doubles, operating cost per unit is about **12% higher** |
| Size | The number of units shows **no clear association** with cost per unit |
| Mortgages nationwide | About **38%** of U.S. rental properties carry a mortgage (survey-weighted estimate) |
| Model-based screening | The logistic regression **barely separates** mortgaged from non-mortgaged properties (test AUC about 0.59) |

Exact values with confidence intervals are in the report (`relatorio.pdf`). All results are associations in observational data, not causal effects.

## Data

| Item | Description |
|---|---|
| Source | 2024 *Rental Housing Finance Survey*, public-use file (U.S. Census Bureau / HUD) |
| File | `dados/brutos/rhfspuf2024.csv` |
| Unit of observation | Rental property (one or more buildings under the same owner) |
| Size | 4,425 properties and 410 variables |
| Reference period | Financial questions refer to calendar year 2023 |
| Special codes | `-9` = not reported, `-8` = not applicable (recoded to `NA`) |
| Weights | `WEIGHT` and 100 replicate weights (`REPWGT1` to `REPWGT100`), used for population estimates |

**Variables used in the models**

| Role | Variable | Description |
|---|---|---|
| Linear response | `OPEX_R / NUMUNITS_R` | Annual operating expenses per unit (log) |
| Logistic response | `DEBT` | Property has a mortgage or similar debt (1 = yes) |
| Predictor | `NUMUNITS_R` | Number of units (log) |
| Predictor | `MRKTVALPU_R` | Market value per unit (log) |
| Predictor | `MNGMNT` | Who handles day-to-day management |
| Predictor | `OWNOTHPROP` | Owner holds other properties |
| Predictor | `ADVERTISE` | Advertises vacancies |
| Predictor | `COMMSPACE` | Has commercial space |
| Predictor | `IELEC` | Electricity included in rent |
| Predictor | `SAMPSTRATA` | Original sampling stratum |

## Methodology

```
raw data (4,425)
   └── all eight predictors observed ........ modeling sample (2,522)
         ├── single 80/20 train/test split (seed 2024, stratified by DEBT)
         ├── linear regression ...... log(operating cost per unit)
         │     10-fold cross-validation on training data: null, initial, extended, modified
         └── logistic regression .... P(mortgage)
               10-fold cross-validation on training data: simple, multiple
               threshold chosen by error cost (false negative = 2 x false positive)
   └── final evaluation on the test set, used only once
```

- **Survey weights.** The sample deliberately over-represents large properties. Population estimates use `WEIGHT` and successive difference replication standard errors, following the survey methodology. Models are fit unweighted, with a weighted sensitivity analysis in the appendix.
- **Validation.** Every model and threshold choice uses training data only. Logistic metrics use `yardstick` with `event_level = "second"`.
- **Data quality.** The codebook shows that rent revenue (`TOTCOLL`) is rounded to multiples of USD 25,000, 100,000 or 1,000,000, while operating expenses carry less than 1% rounding error. For this reason the linear response moved from total revenue (Check-in #3) to operating cost per unit.

## How to reproduce

**Requirements**

- [R](https://www.r-project.org/) 4.3 or later
- [Quarto](https://quarto.org/docs/get-started/) 1.4 or later (bundled with recent RStudio)
- A LaTeX distribution. If you have none, run once:

```bash
quarto install tinytex
```

**Steps**

```bash
git clone https://github.com/marcusfellipe/DP-Propriedades-de-Aluguel-nos-EUA.git
cd DP-Propriedades-de-Aluguel-nos-EUA
quarto render relatorio.qmd
```

Or, in RStudio or Positron: open `checkin4-rhfs.Rproj`, open `relatorio.qmd` and click **Render**.

Missing packages are installed automatically by `R/00_pacotes.R`:
`readr`, `dplyr`, `tidyr`, `tibble`, `purrr`, `forcats`, `ggplot2`, `scales`, `broom`, `rsample`, `yardstick`, `car` and `knitr`.

**Getting identical numbers**

| Step | Seed |
|---|---|
| Train/test split | `set.seed(2024)` |
| Linear cross-validation folds | `set.seed(2024)` |
| Logistic cross-validation folds | `set.seed(2025)` |

The document does not depend on the R global environment: everything it uses is created by scripts called through `source()`. The R and package versions used for rendering are printed in Appendix E of the report.

## Repository structure

```
.
├── checkin4-rhfs.Rproj        RStudio project
├── relatorio.qmd              Report (Quarto)
├── relatorio.pdf              Rendered report
├── relatorio.tex              LaTeX produced during rendering
├── preambulo.tex              LaTeX settings (header, captions, tables)
├── referencias.bib            Bibliography
├── R/
│   ├── 00_pacotes.R           Installs and loads packages
│   ├── funcoes.R              Formatting and replicate-weight estimators
│   ├── 01_dados.R             Import, cleaning, sample flow and train/test split
│   ├── 02_exploracao.R        Descriptives and population estimates
│   ├── 03_modelo_linear.R     Linear regression, cross-validation and test
│   └── 04_modelo_logistico.R  Logistic regression, cost-based threshold and test
├── dados/
│   ├── brutos/                Original RHFS 2024 file
│   └── processados/           Files generated by the scripts (git-ignored)
├── README.md                  Portuguese version
└── README.en.md               This file
```

## Check-in history

| Stage | Content | Highlights |
|---|---|---|
| Check-in #1 | Getting to know the data | Data origin, unit of observation, data dictionary and five key variables (`NUMUNITS_R`, `MRKTVAL_R`, `TOTCOLL`, `OPEX_R`, `DEBT`) |
| Check-in #2 | Exploratory analysis | Handling of `-9` and `-8` codes, distributions and relationships between variables |
| Check-in #3 | First models | Linear (revenue) and logistic (mortgage) regression, with diagnostics and model comparison |
| Check-in #4 | Client report | Reproducible Quarto project, cross-validation, cost-based threshold, survey weights and a log of corrections from instructor feedback |

Corrections requested in the feedback on the first three check-ins are listed in Appendix D of the report.

## Team

**Data Processing – Properties in USA**

- Ana Karoline de Alcântara
- Leticia Pusso da Silva
- Marcus Fellipe Santos Silva

## References

- U.S. Census Bureau; U.S. Department of Housing and Urban Development. *Rental Housing Finance Survey 2024: Public Use File*.
- U.S. Census Bureau. *2024 Rental Housing Finance Survey: Codebook* and *Full Methodology*.
- James, G.; Witten, D.; Hastie, T.; Tibshirani, R. *An Introduction to Statistical Learning: with Applications in R*. 2nd ed. Springer, 2021.
- Ash, S. Using Successive Difference Replication for Estimating Variances. *Survey Methodology*, 40(1), 2014.
- R Core Team. *R: A Language and Environment for Statistical Computing*. R Foundation for Statistical Computing.

The full list is in `referencias.bib`.
