# Quantitative Asset Allocation

MATLAB project for Computational Finance, Asset Management (2026/27, Version C).
Exercise 1 studies mean-variance allocation and bootstrap resampling. Exercise 2
uses the same ten assets to study how confidence in a Black-Litterman view
affects expected returns and portfolio weights. Exercise 3 compares diversification,
risk contributions and historical tail losses under one mandate. Exercise 4 backtests a monthly
momentum strategy with constrained equal risk contributions.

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
| 4 | [E4_MomentumRiskParity.m](E4_MomentumRiskParity.m) |

Main leaves the results in the MATLAB workspace. It combines the nine static
portfolios in `staticWeightsAll` (90 rows) and prepares `dynamicWeights4`
(1,680 rows).
The scripts leave the Excel files unchanged.

Then run [ExportResults.m](ExportResults.m) to create `output/Group17_Weights.xlsx`
from the official template and save every figure as a PNG. It checks sums, dates,
duplicates and template order, then reads the workbook back.

[ReportDiagnostics.m](ReportDiagnostics.m) prints the extra figures quoted in
`report/Group17_Report.pdf`: single assets, VaR exceedances, the bootstrap of the Sharpe
gap and the average of nine neighbouring rules. It changes no weights or parameters.
It also runs [checkNoLookAhead.m](functions/exercise4/checkNoLookAhead.m), which recomputes
every active allocation from past prices only and repeats the strategy with random future prices.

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

## Exercise 4 - Momentum and constrained risk parity

[E4_MomentumRiskParity.m](E4_MomentumRiskParity.m) runs the in-sample study.
Monthly scheduling, simulation and diagnostics are in
[functions/exercise4/](functions/exercise4/). Exercises 3 and 4 share
[equalRiskWeights.m](functions/equalRiskWeights.m) and
[maxDiversificationRule.m](functions/maxDiversificationRule.m).
Only Exercise 3 passes group inequalities to these solvers.
The previous strategy remains in [alternatives/](alternatives/) for reference.
Run only the main strategy for the submitted weights.

1. Rebalance to equal weights monthly until the first signal on 31 January 2011.
2. At month-end m, rank the ten assets by the return from m-12 to m-1
   (Lesson 5). Keep the top five. Use original column order to break ties.
3. Estimate covariance from 126 daily returns through the formation date.
   Blend the sample covariance equally with its diagonal, preserving
   variances and halving correlations. This extends the Lesson 2 idea
   of mean shrinkage to covariance estimation.
   Minimise squared deviations from equal relative risk contributions
   with long-only weights, full investment and a 35% cap. A binding cap
   can prevent exact equality. All other assets receive zero.
4. Apply each target on the next trading day. Holdings drift within the
   month. Costs are 10 bps times the sum of absolute changes in targets.
   Initial entry is free. The drift-based cost is a separate sensitivity.

### Outputs and robustness

| Variable | Contents |
| --- | --- |
| `performance4` | Full-period returns and risk for the strategy and benchmarks. |
| `results4` | Net daily returns, calendar years, active period, 2010-2019 and 2020-2023. |
| `diagnostics4` | Dates, turnover, concentration and maximum absolute risk share deviation from 20%. |
| `drivers4` | Asset contributions to annualised arithmetic gross return and group exposures. |
| `sensitivityTable4` | Change one input at a time, double costs or include drift in turnover. |
| `windows4` | 34-month windows from the first signal, matching the hidden test horizon. |
| `dynamicWeights4` | 168 monthly decisions, each with all ten assets and a blank Group_ID. |

The 126-day window and 50% shrinkage were chosen during development using the available
2010-2023 data. A shorter window adapts faster but can increase turnover.
The original 252-day comparison uses raw covariance and the same monthly
equal-weight warm-up. Compare 40% and 60% shrinkage as well. Check
the adjacent 105- and 147-day windows, top 4 and 6, and 11-1 and 13-1
signals. The subperiods and overlapping windows are in-sample diagnostics.
The report should disclose parameter selection and sensitivity.

### Hidden period

Freeze [strategyParameters4.m](functions/exercise4/strategyParameters4.m)
and the implementation at submission. After release, put the official
`Exam_Asset_Prices_HiddenOOS.xlsx` in `data/`. Confirm the first sheet contains
the ten price series. Check continuity with 29 December 2023 before use.
A shared closing date allows the function to align the index levels.
Without overlap, levels on the same scale continue the series. If all indices restart
at 100 on 2 January 2024, that day's return is unobservable: the rule, fixed before the
release, sets it to zero for every asset and still charges the January rebalance.
Disclose this in the OOS note. Any other change of scale stops the function.

```matlab
[performanceOOS,dynamicWeightsOOS] = E4_HiddenOOS();
```

The function carries history and December targets into January, including
the first rebalance cost. After Main, this command saves the updated workbook with the
340 new rows. The supplied template remains unchanged.

```matlab
exportWeights('data/Weights_Template_Version_C.xlsx','output/Group17_Weights.xlsx', ...
    "Group17",staticWeightsAll,[dynamicWeights4;dynamicWeightsOOS]);
```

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
