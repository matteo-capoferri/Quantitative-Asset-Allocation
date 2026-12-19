%% Quantitative Asset Allocation - Version C
% Run all exercises from the repository root. Each script can also run alone.
% Keep the results in the workspace and leave the Excel template untouched.

%% 1 - Mean-variance portfolios and bootstrap
E1_MeanVariance

%% 2 - Black-Litterman and confidence in the third view
E2_BlackLitterman

% Both exercises must give the same classical constrained portfolio.
assert(norm(wClassical-w_MS_mandate,inf) < 1e-7,'Inconsistent Exercise 1b portfolio.');
assert(isequal(OmegaBase(1:2,1:2),OmegaHigh(1:2,1:2)));
assert(abs(OmegaHigh(3,3)/OmegaBase(3,3)-0.25) < 1e-10);

%% 3 - Diversification, risk contributions and tail losses
E3_DiversificationAndTailRisk

% Assemble the nine static portfolios in the order of the template.
staticWeightsAll = [staticWeights; staticWeights2; staticWeights3];
assert(height(staticWeightsAll) == 90,'Expected 90 static weights.');

%% 4 - Monthly risk-adjusted momentum
E4_RiskAdjustedMomentum

% Both tables are ready for consolidation once the group ID is known.
fprintf('\nCompleted all exercises. Static rows: %d. Dynamic rows: %d.\n', ...
    height(staticWeightsAll),height(dynamicWeights4));
