<div align="center">

# Custo Operacional e Endividamento de Imóveis de Aluguel nos EUA

**Análise dos microdados da Rental Housing Finance Survey (RHFS) 2024 em R e Quarto**

[![Status](https://img.shields.io/badge/status-concluído-2E5E8C)](#)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.3-276DC3?logo=r&logoColor=white)](https://www.r-project.org/)
[![Quarto](https://img.shields.io/badge/Quarto-PDF%20via%20LaTeX-4A7A9D)](https://quarto.org/)
[![Dados](https://img.shields.io/badge/dados-RHFS%202024%20(PUF)-B5651D)](#dados)
[![Reprodutível](https://img.shields.io/badge/reprodutível-sementes%20fixas-555555)](#como-reproduzir)

**Português** · [English](README.en.md)

</div>

---

## Sumário

- [Sobre o projeto](#sobre-o-projeto)
- [Pergunta do cliente](#pergunta-do-cliente)
- [Principais resultados](#principais-resultados)
- [Dados](#dados)
- [Metodologia](#metodologia)
- [Como reproduzir](#como-reproduzir)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Histórico dos check-ins](#histórico-dos-check-ins)
- [Equipe](#equipe)
- [Referências](#referências)

---

## Sobre o projeto

Projeto da disciplina **Introdução à Ciência de Dados**, desenvolvido ao longo de quatro check-ins pela consultoria **Data Processing – Properties in USA**. O trabalho parte dos microdados públicos da *Rental Housing Finance Survey* 2024, pesquisa conduzida pelo U.S. Census Bureau para o Departamento de Habitação e Desenvolvimento Urbano dos EUA (HUD), e termina num relatório de consultoria escrito para um cliente com uma decisão a tomar.

O relatório final é um documento **Quarto** que, ao ser renderizado, refaz toda a análise a partir do arquivo bruto: leitura, limpeza, modelos, tabelas, figuras e cada número citado no texto. O PDF é gerado pelo LaTeX, e o arquivo `.tex` correspondente é mantido no repositório.

## Pergunta do cliente

O cliente é uma **Agência de Habitação** que administra um programa de apoio ao aluguel acessível. Ela precisa decidir:

1. se vale criar **faixas de referência por tipo de imóvel** para o valor repassado por unidade, em vez de um valor único;
2. se é possível **pré-selecionar imóveis com hipoteca** para uma linha de refinanciamento, sem visitar todos.

## Principais resultados

| Achado | Resultado |
|---|---|
| Gestão pelo próprio dono | Despesa operacional por unidade cerca de **25% menor** que a de imóveis geridos por empresa |
| Espaço comercial | Despesa por unidade cerca de **34% maior** |
| Padrão do imóvel | Quando o valor de mercado por unidade dobra, a despesa por unidade é cerca de **12% maior** |
| Porte | O número de unidades **não mostra relação clara** com a despesa por unidade |
| Hipoteca na população | Cerca de **38%** dos imóveis de aluguel do país têm hipoteca (estimativa com pesos amostrais) |
| Triagem por modelo | A regressão logística **separa mal** quem tem e quem não tem hipoteca (AUC de teste de cerca de 0,59) |

Os valores exatos, com intervalos de confiança, estão no relatório (`relatorio.pdf`). Todos são associações em dados observacionais, e não efeitos causais.

## Dados

| Item | Descrição |
|---|---|
| Fonte | *Rental Housing Finance Survey* 2024, arquivo de uso público (U.S. Census Bureau / HUD) |
| Arquivo | `dados/brutos/rhfspuf2024.csv` |
| Unidade de observação | Propriedade de aluguel (um ou mais prédios do mesmo dono) |
| Dimensões | 4.425 propriedades e 410 variáveis |
| Período | Perguntas financeiras referentes ao ano-calendário de 2023 |
| Códigos especiais | `-9` = não informado, `-8` = não se aplica (convertidos em `NA`) |
| Pesos | `WEIGHT` e 100 pesos replicados (`REPWGT1` a `REPWGT100`), usados nas estimativas para a população |

**Variáveis usadas nos modelos**

| Papel | Variável | Descrição |
|---|---|---|
| Resposta linear | `OPEX_R / NUMUNITS_R` | Despesa operacional anual por unidade (em log) |
| Resposta logística | `DEBT` | Tem hipoteca ou dívida semelhante (1 = sim) |
| Preditor | `NUMUNITS_R` | Número de unidades (em log) |
| Preditor | `MRKTVALPU_R` | Valor de mercado por unidade (em log) |
| Preditor | `MNGMNT` | Responsável pela gestão diária |
| Preditor | `OWNOTHPROP` | Dono possui outras propriedades |
| Preditor | `ADVERTISE` | Anuncia vagas |
| Preditor | `COMMSPACE` | Tem espaço comercial |
| Preditor | `IELEC` | Eletricidade incluída no aluguel |
| Preditor | `SAMPSTRATA` | Estrato original da amostra |

## Metodologia

```
dados brutos (4.425)
   └── oito preditores completos ............ base de modelagem (2.522)
         ├── divisão única treino/teste 80/20 (semente 2024, estratificada por DEBT)
         ├── regressão linear ........ ln(despesa por unidade)
         │     validação cruzada 10-fold no treino: nulo, inicial, ampliado, modificado
         └── regressão logística ..... P(hipoteca)
               validação cruzada 10-fold no treino: simples, múltiplo
               limiar escolhido pelo custo dos erros (falso negativo = 2 x falso positivo)
   └── avaliação final no teste, usado uma única vez
```

- **Pesos amostrais.** A amostra concentra imóveis grandes de propósito. As estimativas para a população usam `WEIGHT` e erro padrão por replicação de diferenças sucessivas, como na metodologia da pesquisa. Os modelos são ajustados sem pesos, com uma análise de sensibilidade ponderada no apêndice.
- **Validação.** Toda escolha de modelo e de limiar usa apenas o treino. As métricas da logística usam `yardstick` com `event_level = "second"`.
- **Qualidade dos dados.** O codebook mostra que a receita (`TOTCOLL`) é arredondada em múltiplos de US$ 25 mil, 100 mil ou 1 milhão, enquanto a despesa operacional tem erro de arredondamento inferior a 1%. Por isso a resposta linear passou de receita total (Check-in #3) para despesa por unidade.

## Como reproduzir

**Requisitos**

- [R](https://www.r-project.org/) 4.3 ou superior
- [Quarto](https://quarto.org/docs/get-started/) 1.4 ou superior (já incluído no RStudio recente)
- Uma distribuição LaTeX. Se não houver, rode uma vez:

```bash
quarto install tinytex
```

**Passo a passo**

```bash
git clone https://github.com/marcusfellipe/DP-Propriedades-de-Aluguel-nos-EUA.git
cd DP-Propriedades-de-Aluguel-nos-EUA
quarto render relatorio.qmd
```

Ou, no RStudio ou no Positron: abra `checkin4-rhfs.Rproj`, abra `relatorio.qmd` e clique em **Render**.

Os pacotes que faltarem são instalados automaticamente por `R/00_pacotes.R`:
`readr`, `dplyr`, `tidyr`, `tibble`, `purrr`, `forcats`, `ggplot2`, `scales`, `broom`, `rsample`, `yardstick`, `car` e `knitr`.

**Garantia de mesmos valores**

| Etapa | Semente |
|---|---|
| Divisão treino/teste | `set.seed(2024)` |
| Partes da validação cruzada linear | `set.seed(2024)` |
| Partes da validação cruzada logística | `set.seed(2025)` |

O documento não depende do *Environment* do R: tudo o que ele usa é criado pelos scripts chamados com `source()`. A versão do R e dos pacotes usada na renderização é impressa no Apêndice E do relatório.

## Estrutura do repositório

```
.
├── checkin4-rhfs.Rproj        Projeto do RStudio
├── relatorio.qmd              Relatório (Quarto)
├── relatorio.pdf              Relatório renderizado
├── relatorio.tex              LaTeX gerado na renderização
├── preambulo.tex              Ajustes de LaTeX (cabeçalho, legendas, tabelas)
├── referencias.bib            Referências bibliográficas
├── R/
│   ├── 00_pacotes.R           Instala e carrega os pacotes
│   ├── funcoes.R              Formatação e estimativas com pesos replicados
│   ├── 01_dados.R             Leitura, limpeza, fluxo da base e divisão treino/teste
│   ├── 02_exploracao.R        Descritivas e estimativas para a população
│   ├── 03_modelo_linear.R     Regressão linear, validação cruzada e teste
│   └── 04_modelo_logistico.R  Regressão logística, limiar por custo e teste
├── dados/
│   ├── brutos/                Arquivo original da RHFS 2024
│   └── processados/           Bases geradas pelos scripts (ignoradas pelo git)
├── README.md                  Este arquivo
└── README.en.md               Versão em inglês
```

## Histórico dos check-ins

| Etapa | Conteúdo | Principais pontos |
|---|---|---|
| Check-in #1 | Conhecer a base | Origem dos dados, unidade de observação, dicionário e cinco variáveis de interesse (`NUMUNITS_R`, `MRKTVAL_R`, `TOTCOLL`, `OPEX_R`, `DEBT`) |
| Check-in #2 | Análise exploratória | Tratamento dos códigos `-9` e `-8`, distribuições e relações entre as variáveis |
| Check-in #3 | Primeiros modelos | Regressão linear (receita) e logística (hipoteca), com diagnóstico e comparação de modelos |
| Check-in #4 | Relatório para o cliente | Projeto Quarto reprodutível, validação cruzada, limiar por custo, pesos amostrais e registro de correções das devolutivas |

As correções pedidas nas devolutivas dos três primeiros check-ins estão listadas no Apêndice D do relatório.

## Equipe

**Data Processing – Properties in USA**

- Ana Karoline de Alcântara
- Leticia Pusso da Silva
- Marcus Fellipe Santos Silva

## Referências

- U.S. Census Bureau; U.S. Department of Housing and Urban Development. *Rental Housing Finance Survey 2024: Public Use File*.
- U.S. Census Bureau. *2024 Rental Housing Finance Survey: Codebook* e *Full Methodology*.
- James, G.; Witten, D.; Hastie, T.; Tibshirani, R. *An Introduction to Statistical Learning: with Applications in R*. 2. ed. Springer, 2021.
- Ash, S. Using Successive Difference Replication for Estimating Variances. *Survey Methodology*, 40(1), 2014.
- R Core Team. *R: A Language and Environment for Statistical Computing*. R Foundation for Statistical Computing.

A lista completa está em `referencias.bib`.
