# Corporate Bond Structural Estimation

Research code for estimating a dealer search-and-bargaining structural model of corporate bond spreads, incorporating riskless principal trades (RPT). The project spans MATLAB, Python, and SAS, covering maximum-likelihood estimation, grid search, and an early reinforcement-learning environment for dealer behavior.

## Overview

The project implements a structural estimation framework for corporate bond market microstructure:

1. **Data preparation** — TRACE roundtrip spreads merged with eigenvector centrality measures and RPT identification
2. **Maximum likelihood estimation** — Constrained optimization (`fmincon`) with 8 parameterization schemes, separate D2C (dealer-to-customer) and D2D (dealer-to-dealer) conditional likelihoods
3. **Grid search** — Parallel (`parfor`) 5×5 parameter grid for robust starting values
4. **Iterative solver** — First-order condition iteration + bisection root finding
5. **Reinforcement learning environment** — Gym-based dealer search-effort environment with DQN agent and Bellman equation validation

## Project Structure

```
corporate-bond-structural-estimation/
├── matlab/
│   ├── MLEUNIFORM_RPT.m           # Main MLE estimation with RPT
│   ├── GRIDSEARCH_RPT.m           # Parallel grid search for starting values
│   ├── spreads_all_eigenvector_rev.m  # Data merge: spreads + centrality + RPT
│   ├── custnloglfuniq_rpt.m       # Custom negative log-likelihood function
│   ├── numscores_rpt.m            # Numerical score (gradient) computation
│   └── root2dmleuniiter3q_rpt.m   # FOC iterative root finder
├── python_sas/
│   ├── RLestimation.py            # Gym dealer environment + DQN + Bellman validation
│   ├── code1.sas                  # RPT identification logic
│   ├── code2.sas                  # Summary statistics
│   └── code3.sas                  # Regression analysis
├── .gitignore
└── README.md
```

## Methodology

### Structural Model

The model estimates dealer search effort and bargaining power in the corporate bond market:

- **D2C trades** (dealer-to-customer): Customer search cost *θ*, dealer bargaining power *α*
- **D2D trades** (dealer-to-dealer): Inter-dealer search cost *β*
- **RPT** (Riskless Principal Trades): Identified and incorporated as a separate channel

### Estimation Pipeline

```
Data (TRACE + centrality + RPT)
         │
         ▼
   Grid Search (parfor 5×5)
         │  → Starting values
         ▼
   MLE (fmincon, 8 schemes)
         │  → Parameter estimates
         ▼
   Numerical Scores
         │  → Standard errors
         ▼
   FOC Iteration + Root Finding
            → Robustness check
```

### Reinforcement Learning Extension

`RLestimation.py` implements a Gym environment simulating dealer search-effort decisions:
- **State**: `[d, q, θ, α]` — trade characteristics and model parameters
- **Action**: Discretized search effort (10 bins, 0 to 1)
- **Reward**: Bellman equation-consistent dealer surplus
- **Agent**: DQN from `stable_baselines3`

## Tech Stack

- **MATLAB**: `fmincon`, `parfor`, `normcdf`, custom likelihood functions
- **Python**: OpenAI Gym, `stable_baselines3` (DQN), PyTorch
- **SAS**: RPT identification, summary statistics, regression analysis

## Installation (Python component)

```bash
git clone https://github.com/wangwang11111222/corporate-bond-structural-estimation.git
cd corporate-bond-structural-estimation
pip install -r requirements.txt
```

## Usage

### MATLAB Estimation

```matlab
% Step 1: Prepare data
run spreads_all_eigenvector_rev.m

% Step 2: Grid search for starting values
run GRIDSEARCH_RPT.m

% Step 3: Full MLE estimation
run MLEUNIFORM_RPT.m
```

### Python RL Environment

```python
from RLestimation import DealerEnv
from stable_baselines3 import DQN

env = DealerEnv(d, q, theta, alpha, observed_spread, beta, k, sigma, v_lower, v_upper)
model = DQN("MlpPolicy", env, verbose=1)
model.learn(total_timesteps=10000)
```

## Data Disclaimer

This repository contains **estimation code only**. Raw corporate bond transaction data (TRACE), large SAS datasets, and MATLAB data matrices are excluded due to licensing restrictions.

## License

MIT
