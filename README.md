# Quantitative Asset Allocation

MATLAB project for Computational Finance, Asset Management (2026/27, Version C).
Exercise 1 studies mean-variance allocation and bootstrap resampling. Exercise 2
uses the same ten assets to study how confidence in a Black-Litterman view
affects expected returns and portfolio weights. Exercise 3 compares diversification,
risk contributions and historical tail losses under one mandate. Exercise 4 backtests a monthly
risk-adjusted momentum strategy against Equal Weight.

## Run the exercises

Use MATLAB with Financial Toolbox (`Portfolio`) and Optimization Toolbox
(`quadprog`, `fmincon`, `linprog`). Exercise 3 also uses Statistics and Machine
Learning Toolbox (`norminv`, `normpdf`). Set the MATLAB Current Folder to the repository root.
Run [Main.m](Main.m) to execute all four exercises in order.

```matlab
Main
```

Each script can also run independently.

| Exercise | MATLAB script |
| --- | --- |
| 1 | [E1_MeanVariance.m](E1_MeanVariance.m) |
| 2 | [E2_BlackLitterman.m](E2_BlackLitterman.m) |
| 3 | [E3_DiversificationAndTailRisk.m](E3_DiversificationAndTailRisk.m) |
| 4 | [E4_RiskAdjustedMomentum.m](E4_RiskAdjustedMomentum.m) |

Main leaves the results in the MATLAB workspace. It combines the nine static
portfolios in `staticWeightsAll` (90 rows) and prepares `dynamicWeights4`
(1,680 rows). Fill in the group ID when consolidating the workbook.
The scripts leave the Excel files unchanged.

Each script adds [functions/](functions/) to the MATLAB path and reads
its inputs from [data/](data/).
Keep the original file and sheet names. The exercise specifications are in
[docs/](docs/).

## Exercise 1 — Mean-variance allocation

| Part | Portfolio ID | Allocation rule |
| --- | --- | --- |
| 1a | `E1_GMV_BASE` | Minimise variance with a 30% cap per asset. |
| 1a | `E1_MAXSHARPE_BASE` | Maximise expected Sharpe under the same cap. |
| 1b | `E1_MAXSHARPE_MANDATE` | Maximise expected Sharpe under the multi-asset mandate. |
| 1c | `E1_MAXSHARPE_RESAMPLED` | Average the constrained Maximum Sharpe weights from 100 bootstrap samples. |

All portfolios are long-only and fully invested. The mandate caps each asset
at 25% and `Credit_B` at 15%. Equity must account for 30–55%, government bonds
for at least 20% and real assets for 10–30%.

Following the Lesson 2 portfolio and resampling labs, [makePortfolio.m](functions/makePortfolio.m)
sets up the MATLAB `Portfolio` object. [computeFrontier.m](functions/computeFrontier.m)
uses `estimateFrontier` and `estimatePortMoments` for 150 points, starting at
the minimum-variance portfolio. `estimateMaxSharpeRatio` solves for the optimum
independently of the plotting grid.

The bootstrap samples whole daily return vectors with replacement and uses
`rng(2026,'twister')`. Each sample updates the mean and covariance with
`setAssetMoments`, preserving the [Exercise 1b mandate](functions/mandate1b.m).

## Data and evaluation

Exercises 1-3 calculate simple returns before splitting the price history. Each
return belongs to its ending date, so the first evaluation return uses the
30 December 2019 closing level.

| Period | Dates | Daily returns | Use |
| --- | --- | ---: | --- |
| Estimation | 4 Jan 2010 – 30 Dec 2019 | 2,350 | Estimate annual means and covariances, then construct the portfolios. |
| Evaluation | 6 Jan 2020 – 29 Dec 2023 | 940 | Keep each Exercise 1-3 portfolio fixed without re-estimation. |

Annualisation uses 252 trading days and a zero risk-free rate. The optimiser
uses the arithmetic expected return. Reported realised Sharpe uses CAGR
divided by annualised volatility.

## Exercise 1 results in the MATLAB workspace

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

## Exercise 2 — Black-Litterman allocation

[E2_BlackLitterman.m](E2_BlackLitterman.m) infers equilibrium returns from
`BL_Reference_Weights_C.xlsx` and a 5% annual market premium. It sets
`tau = 1/T`, where T is the number of estimation returns. The three views
target a 4% excess return on RealAsset_B, a 1 percentage point spread of
Equity_B over Equity_A and a 0.5 percentage point spread of Credit_A over Credit_B.

[blackLitterman.m](functions/blackLitterman.m) follows the guided Lesson 4
update and adds posterior mean uncertainty to the historical covariance.
The confidence experiment uses a separate multiplier for each view.
Both BL portfolios maximise Sharpe using this predictive covariance. Each asset is capped at 25%,
equity must be 30–60% and credit cannot exceed 30%.

| Output | What to compare |
| --- | --- |
| `posteriorReturns`, `viewValues` | Equilibrium and posterior estimates for each asset and view. |
| `OmegaBase`, `OmegaHigh` | Diagonal view-error covariance matrices. Only entry (3,3) changes. |
| `weights2`, `activeWeights` | All four allocations and the two BL deviations from the reference weights. |
| `construction2` | Diagnostics under each portfolio's own construction model. |
| `performanceEst2`, `performanceEval2` | Realised metrics under the same historical returns for all four portfolios. |
| `staticWeights2` | The 20 template rows for `E2_BL_BASE` and `E2_BL_HIGHCONF`. |

To isolate the effect of confidence, compare the two BL portfolios. The only
input that changes is the third view's uncertainty multiplier, from 1 to 0.25.
The classical portfolio retains its Exercise 1b constraints, so its differences
from BL reflect both the mandate and the model.

## Exercise 3 - Tail risk versus risk diversification

[E3_DiversificationAndTailRisk.m](E3_DiversificationAndTailRisk.m) applies the same long-only, fully invested mandate
to three portfolios. Each asset is capped at 25%. Equity must reach 30%,
credit cannot exceed 30%, and government bonds plus real assets must reach 25%.

| Portfolio ID | Method |
| --- | --- |
| `E3_MDP` | Lesson 3. Use individual volatilities as the numerator inputs to `estimateMaxSharpeRatio` to maximise the diversification ratio. |
| `E3_ERC` | Lesson 5. Minimise squared deviations from equal relative volatility contributions using `fmincon`. |
| `E3_MINES` | Lesson 6. Minimise one-day historical ES at 95% with all constraints in the [linear program](functions/minHistoricalES.m). |

The ERC objective can have several local minima. The script keeps the best
converged feasible solution from 13 deterministic starts, using estimation data
only. This does not certify a global minimum.

| Output | Contents |
| --- | --- |
| `weights3`, `construction3`, `staticWeights3` | Weights, diagnostics and the 30 rows required by the Excel template. |
| `riskEst3`, `rankings3` | Annual volatility and one-day historical and Gaussian VaR and ES at 95% and 99%, ranked by measure. |
| `attributionERC`, `attributionMinES` | Marginal and component Gaussian VaR at 95%, plus shares of VaR and volatility. |
| `performanceEst3`, `performanceEval3`, `riskEval3` | Fixed-weight performance in both periods and realised tail risk in 2020–2023. |

[tailRiskTable.m](functions/tailRiskTable.m) uses the loss convention and
fractional tail weights from Lesson 6. With 2,350 observations, ES at 95%
averages the worst 117 losses and half the next loss over 117.5 observations.
Each Gaussian component VaR includes the asset's expected-return contribution,
so its share may differ from its volatility share. Individual contributions
can be negative. Compare one-day ES with drawdowns separately because a
drawdown can accumulate across several days.

## Exercise 4 - Risk-adjusted momentum

Use all 3,290 daily returns from January 2010 through December 2023.
Start at equal weights until six months of month-end returns and 60 daily
returns are available. At each month-end, rank assets by six-month total
return divided by trailing 60-day volatility. Allocate half equally across
all assets and half equally across the top four. The resulting targets
are 17.5% for each selected asset and 5% for each remaining asset.

Targets apply from the next trading day. Both portfolios drift between
monthly rebalances. Charge 10 basis points times the sum of absolute
changes in consecutive targets, with no initial charge.

| Output | Contents |
| --- | --- |
| `performance4` | Equal Weight, gross and net performance. |
| `diagnostics4` | Formation and effective dates, turnover and concentration. |
| `drivers4` | Annualised arithmetic contributions to gross active return. |
| `sensitivityTable4` | Net results when changing the lookback or the number of selected assets. |
| `dynamicWeights4` | Ten rows per effective date for the DYNAMIC_WEIGHTS sheet. |

## Consistency checks

After running Main or the first three scripts in the same workspace, these checks compare the
shared benchmark, the confidence change and the template row counts.

```matlab
assert(norm(wClassical - w_MS_mandate, inf) < 1e-7)
assert(isequal(OmegaBase(1:2,1:2), OmegaHigh(1:2,1:2)))
assert(abs(OmegaHigh(3,3)/OmegaBase(3,3) - 0.25) < 1e-10)
assert(height(staticWeights) == 40 && height(staticWeights2) == 20 && height(staticWeights3) == 30)
assert(abs(esOptimal - riskEst3.HistES95(3)) < 1e-7)
assert(max(abs(min(drawdown3,[],1)' - performanceEval3.MaxDrawdown)) < 1e-10)
```
