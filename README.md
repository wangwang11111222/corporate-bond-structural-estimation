# Corporate Bond Structural Estimation

Research code for structural estimation of a dealer search-and-bargaining model of
corporate bond transaction spreads, with explicit treatment of **riskless principal
trades (RPT)**. The codebase spans MATLAB (maximum likelihood estimation, grid
search, first-order-condition iteration), SAS (data preparation and descriptive
analysis), and a Python prototype that reformulates the dealer's problem as a
reinforcement-learning environment.

## Overview

The model treats a bond dealer who chooses **search effort** and then bargains with
counterparties. Observed roundtrip spreads are used to identify search-cost and
bargaining-power parameters. Riskless principal trades - where a dealer offsets a
customer trade almost immediately and therefore carries little inventory risk - are
identified in the data and enter the likelihood as a separate channel that switches
off inventory cost and coupon accrual.

The workflow has four stages:

1. **Data preparation (SAS + MATLAB)** - TRACE roundtrip spreads are imported,
   riskless principal trades are flagged, and the result is merged with bond
   characteristics and network (eigenvector) centrality measures.
2. **Grid search (MATLAB)** - a parallel `parfor` grid over starting values feeds
   `fmincon`, mitigating sensitivity to initial conditions.
3. **Maximum likelihood estimation (MATLAB)** - a custom negative log-likelihood
   with separate dealer-to-customer (D2C) and dealer-to-dealer (D2D) conditional
   contributions; numerical scores provide standard errors.
4. **Robustness (MATLAB)** - a first-order-condition fixed-point iteration with
   bisection root finding recovers equilibrium effort and the marginal valuation
   threshold independently of the optimizer.

A separate, experimental Python script explores whether the same dealer problem can
be estimated as a Markov decision process using a DQN agent. See
[Status of the Python prototype](#status-of-the-python-prototype) - it is not
currently runnable.

## Features

- Structural likelihood with **eight alternative parameterizations** (baseline,
  well-identified, parsimonious, fixed bargaining power, common maturity effect,
  centrality-dependent bargaining power, and two dealer-volume variants), selectable
  by commenting/uncommenting blocks in the likelihood and score files.
- Explicit **RPT indicator** that disables inventory cost and coupon terms for
  riskless principal trades.
- Separate **D2C and D2D likelihood contributions**, so customer and interdealer
  legs are not pooled.
- **Numerical score computation** for MLE standard errors.
- **Fixed-point plus bisection solver** for equilibrium search effort and the
  reservation valuation, used as a consistency check on the optimizer.
- Parallel grid search over starting values using MATLAB's Parallel Computing
  Toolbox.
- SAS pipeline for RPT identification, spread summary statistics, and regressions.

## Directory Structure

```text
corporate-bond-structural-estimation/
|-- matlab/
|   |-- spreads_all_eigenvector_rev.m   # Data prep: roundtrip spreads + centrality -> .mat
|   |-- GRIDSEARCH_RPT.m                # Parallel grid search for MLE starting values
|   |-- MLEUNIFORM_RPT.m                # Main MLE driver (fmincon)
|   |-- custnloglfuniq_rpt.m            # Negative log-likelihood and moment conditions
|   |-- numscores_rpt.m                 # Numerical scores for standard errors
|   `-- root2dmleuniiter3q_rpt.m        # FOC fixed-point iteration + bisection root finder
|-- python_sas/
|   |-- code1.sas                       # Import TRACE roundtrips; flag riskless principal trades
|   |-- code2.sas                       # Spread summary statistics by RPT status
|   |-- code3.sas                       # Frequency tables and regression analysis
|   `-- RLestimation.py                 # Prototype RL reformulation (see status note)
|-- requirements.txt
|-- LICENSE
`-- README.md
```

### Authorship of the estimation pipeline

The core estimation pipeline - `spreads_all_eigenvector_rev.m`, `GRIDSEARCH_RPT.m`
and `MLEUNIFORM_RPT.m` - was **originally authored by Evan Dudley**, and those files
are part of the published repository. The author and date headers inside those files
are preserved as written and must not be removed. The supporting likelihood, score,
and root-finding routines in `matlab/` accompany that pipeline.

> Note: the three files above are currently absent from the local working tree
> (deleted but not committed). They remain in the repository history; run
> `git checkout -- matlab/` to restore them before publishing.

## Installation

Clone the repository:

```bash
git clone https://github.com/wangwang11111222/corporate-bond-structural-estimation.git
cd corporate-bond-structural-estimation
```

**MATLAB** - no installation step; add the `matlab/` folder to the MATLAB path:

```matlab
addpath(genpath('matlab'));
```

**Python** (for the RL prototype only):

```bash
python -m venv .venv
source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

**SAS** - no installation step. The `.sas` files use hard-coded absolute paths
(`E:\CorporateBondDataAnalysis2024\data`); edit the `libname` and `filename`
statements to point at your own data directory before running.

## Usage

### MATLAB estimation

Run the stages in order from the MATLAB command window:

```matlab
% 1. Build the estimation dataset
%    In : roundtripspreads_fisd.csv, centrality_raw.mat
%    Out: spreads_all_eigenvector_rev.mat
run spreads_all_eigenvector_rev.m

% 2. Grid search for starting values
%    In : spreads_all_eigenvector_rev.mat
%    Out: para_RPT.mat, output_RPT.mat
run GRIDSEARCH_RPT.m

% 3. Full maximum likelihood estimation
%    In : spreads_all_eigenvector_rev.mat, para_GRIDSEARCH_RPT.mat
%    Out: para_RPT.mat, output_RPT.mat
run MLEUNIFORM_RPT.m
```

The remaining files are called by the drivers above rather than run directly:

```matlab
% Negative log-likelihood evaluated at a parameter vector
[fv, eff, F, vu, gamma, ...] = custnloglfuniq_rpt(para, other, Y, X, index1, index2, rpt);

% Numerical scores, used to form standard errors
ll = numscores_rpt(pars, other0, y, x, index1, index2, rpt);

% Equilibrium effort / valuation threshold by FOC iteration
[w, fval, maxiter, difvh, difeh] = root2dmleuniiter3q_rpt( ...
    alpha, beta, theta, gamma0, vu, vl, sigma, k, d, q, amt, iter, gammae, ef0, vt0, rpt);
```

Selecting a parameterization is a manual edit: open `custnloglfuniq_rpt.m` and
`numscores_rpt.m` and uncomment the block for the scheme you want
(`% Parametrization 1` through `% Parametrization 8`), keeping the two files
consistent.

### SAS pipeline

Run in order, after editing the paths at the top of each file:

```text
code1.sas   # import roundtrip spreads, flag riskLessPrincipal, export risklessprincipal.csv
code2.sas   # mean/median spread and percentiles by RPT status; export spread_summary.xlsx
code3.sas   # PairType frequencies for RPT vs non-RPT; regression analysis
```

`code1.sas` flags a trade as riskless principal when the buy and sell legs share the
same execution date, have equal volumes, and execute within 120 seconds of each
other.

### Status of the Python prototype

`python_sas/RLestimation.py` is an **exploratory prototype and does not run as-is.**
Known issues, left in place deliberately so the file reflects its actual state:

- `class Dlear_value(nn.Module):` is declared with an empty body, which raises a
  `SyntaxError` at import time.
- It targets the **legacy OpenAI Gym API** (`reset()` returning only the observation,
  `step()` returning a 4-tuple). Current Gymnasium and stable-baselines3 releases
  expect the 5-tuple API and will reject the environment.
- `calculate_value` references its own return value `V` before assignment, and
  `calculate_spread` uses square brackets where parentheses were intended.
- The file ends mid-statement in a trailing comment.

Treat it as a design sketch of the RL reformulation - state `[d, q, theta, alpha]`,
a discretized search-effort action space of 10 bins on `[0, 1]`, and a
Bellman-consistent reward - rather than as working code. Fixing it requires
completing the value-network class and porting to the current Gymnasium API.

## Dependencies

**MATLAB**

- MATLAB, with the toolboxes below available
- Optimization Toolbox - `fmincon`
- Statistics and Machine Learning Toolbox - `normcdf`, `datasample`
- Parallel Computing Toolbox - `parfor` in the grid search

**SAS**

- Base SAS with `PROC IMPORT` / `PROC EXPORT`, `PROC SQL`, `PROC FREQ`,
  `PROC UNIVARIATE`
- SAS/ACCESS to PC Files for the XLSX export in `code2.sas`

**Python** (see `requirements.txt`)

- `gym`, `stable-baselines3`, `torch`, `numpy`, `pandas`

## Notes

- **Data is not included.** TRACE corporate bond transaction data is licensed and
  cannot be redistributed. This repository contains estimation code only - no raw
  transaction data, no `.mat` matrices, no SAS datasets. You must supply
  `roundtripspreads_fisd.csv`, `centrality_raw.mat`, and the TRACE roundtrip CSV
  yourself.
- **No results are reproduced here.** No parameter estimates, tables, or figures are
  included, and none should be inferred from this README.
- File paths in the SAS scripts and in some MATLAB scripts are absolute and
  machine-specific; they require editing for any other environment.
- The parameterization blocks are toggled by editing comments rather than by a
  configuration flag, so `custnloglfuniq_rpt.m` and `numscores_rpt.m` must be kept
  in sync manually.

## License

Released under the [MIT License](LICENSE). Author attributions inside individual
source files are retained as written.
