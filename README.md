# Quantitative Asset Allocation

MATLAB project for Computational Finance, Asset Management (2026/27, Version C).
Exercise 1 compares four allocations across ten assets. It examines how portfolio
constraints and uncertainty in estimated returns and covariances affect the weights.

## Run Exercise 1

Use MATLAB with Optimization Toolbox (`quadprog` and `linprog`). Set the MATLAB
Current Folder to the repository root, then run the full script.

```matlab
Exercise1
```

The script adds [functions/](functions/) to the MATLAB path and reads the price
series, asset mapping and Version C weights template from [data/](data/).
Keep the original file and sheet names. The exercise specifications are in
[docs/](docs/).

## Portfolio construction

| Part | Portfolio ID | Allocation rule |
| --- | --- | --- |
| 1a | `E1_GMV_BASE` | Minimise variance with a 30% cap per asset. |
| 1a | `E1_MAXSHARPE_BASE` | Maximise expected Sharpe under the same cap. |
| 1b | `E1_MAXSHARPE_MANDATE` | Maximise expected Sharpe under the multi-asset mandate. |
| 1c | `E1_MAXSHARPE_RESAMPLED` | Average the constrained Maximum Sharpe weights from 100 bootstrap samples. |

All portfolios are long-only and fully invested. The mandate caps each asset
at 25% and `Credit_B` at 15%. Equity must account for 30–55%, government bonds
for at least 20% and real assets for 10–30%.

[computeFrontier.m](functions/computeFrontier.m) traces each efficient frontier
over 150 target returns. [maxSharpe.m](functions/maxSharpe.m) solves a separate
quadratic program so that the optimal weights are independent of the plotting grid.
The bootstrap samples whole daily return vectors with replacement to preserve
cross-asset dependence and uses `rng(2026,'twister')` for reproducibility.

## Data and evaluation

The script calculates simple returns before splitting the price history. Each
return belongs to its ending date, so the first evaluation return uses the
30 December 2019 closing level.

| Period | Dates | Daily returns | Use |
| --- | --- | ---: | --- |
| Estimation | 4 Jan 2010 – 30 Dec 2019 | 2,350 | Estimate annual means and covariances, then construct the portfolios. |
| Evaluation | 6 Jan 2020 – 29 Dec 2023 | 940 | Apply the same four weight vectors without re-estimation. |

Annualisation uses 252 trading days and a zero risk-free rate. The optimiser
uses the arithmetic expected return. Reported realised Sharpe uses CAGR
divided by annualised volatility.

## Results in the MATLAB workspace

| Variable | Contents |
| --- | --- |
| `weights` | Asset weights for all four portfolios, expressed as decimals. |
| `construction` | Expected return, volatility, Sharpe, concentration, diversification and group exposures. |
| `mandateLimits` | Slack and binding constraints for the portfolio in part 1b. |
| `bootstrapSummary` | Classical and resampled weights with their bootstrap dispersion. |
| `performanceEst`, `performanceEval` | CAGR, volatility, realised Sharpe, maximum drawdown and Calmar for each period. |
| `staticWeights` | The 40 Exercise 1 rows in the order of the `STATIC_WEIGHTS` sheet, including zero weights. |

The script displays three figures comparing the frontiers, allocations and
bootstrap distributions. It leaves the Excel template unchanged. When preparing
the group workbook, fill in the group ID and transfer the decimal weights from
`staticWeights` using the portfolio ID and asset name.
