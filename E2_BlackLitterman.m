%% Exercise 2 - Black-Litterman portfolio construction (Version C)
% Run independently of Exercise 1. Rates and weights are in decimals.
% Requires Financial Toolbox and Optimization Toolbox.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'functions'));
dataDir = fullfile(root,'data');
periodsPerYear = 252;
rf = 0;
tol = 1e-7;

%% Data - estimate all inputs using only daily returns through 2019
D = load_asset_data(fullfile(dataDir,'Exam_Asset_Prices.xlsx'),'Sheet1', ...
    datetime(2010,1,4),datetime(2019,12,30));
assetNames = string(D.names(:));
[T,N] = size(D.R);
assert(T == 2350 && N == 10,'Unexpected estimation sample.');
muHist = periodsPerYear * mean(D.R,1)';
Sigma = periodsPerYear * cov(D.R);

% The rows of both workbooks must follow the price columns in all calculations.
mapping = readtable(fullfile(dataDir,'Exam_Asset_Mapping.xlsx'),'Sheet','Mapping');
reference = readtable(fullfile(dataDir,'BL_Reference_Weights_C.xlsx'),'Sheet','ReferenceWeights');
groups = string(mapping.Group(assetOrder(mapping,assetNames)));
wRef = reference.ReferenceWeight(assetOrder(reference,assetNames));
assert(all(wRef >= 0) && abs(sum(wRef)-1) < tol,'Invalid reference weights.');

equity = double(groups == "Equity")';
gov = double(groups == "Government Bonds")';
credit = double(groups == "Credit")';
realAssets = double(groups == "Real Assets")';
assert(all(equity+gov+credit+realAssets == 1),'Unknown asset group.');

%% 2a - Infer equilibrium excess returns from the reference portfolio
% The implied premium of the reference portfolio must equal 5% per year.
marketPremium = 0.05;
delta = marketPremium / (wRef' * Sigma * wRef);
prior = delta * Sigma * wRef;
tau = 1/T;
assert(abs(wRef' * prior - marketPremium) < tol,'Inconsistent equilibrium prior.');

% A +1 selects an asset. A -1 subtracts the return of the comparison asset.
P = zeros(3,N);
P(1,assetNames == "RealAsset_B") =  1;
P(2,assetNames == "Equity_B")    =  1;
P(2,assetNames == "Equity_A")    = -1;
P(3,assetNames == "Credit_A")    =  1;
P(3,assetNames == "Credit_B")    = -1;
Q = [0.04; 0.01; 0.005];
assert(isequal(sum(abs(P),2),[1;2;2]),'Missing asset in the views.');

% Both BL portfolios have the same limits: 30-60% equity, at most 30%
% credit and 25% per asset. Follow the guided Portfolio example in Lesson 4.
A_BL = [-equity; equity; credit];
b_BL = [-0.30; 0.60; 0.30];
lb = zeros(N,1);
ub = 0.25 * ones(N,1);
cBase = [1; 1; 1];
[muBase,SigmaBase,OmegaBase] = blackLitterman(prior,Sigma,tau,P,Q,cBase);
pBL = makePortfolio(assetNames,muBase,SigmaBase,rf);
pBL = setBounds(pBL,lb,ub);
pBL = setInequality(pBL,A_BL,b_BL);
wBase = estimateMaxSharpeRatio(pBL);

%% 2b - Change only the uncertainty of the third view
cHigh = cBase;
cHigh(3) = 0.25;
[muHigh,SigmaHigh,OmegaHigh] = blackLitterman(prior,Sigma,tau,P,Q,cHigh);
pHigh = setAssetMoments(pBL,muHigh,SigmaHigh);
wHigh = estimateMaxSharpeRatio(pHigh);
assert(all(checkFeasibility(pBL,[wBase,wHigh])),'Invalid BL portfolio.');

% P*mu gives the posterior expectations of the three views. Relative
% views are spreads, so a positive value favours the first named asset.
views = ["RealAsset_B"; "Equity_B - Equity_A"; "Credit_A - Credit_B"];
viewValues = table(views,Q,P*prior,P*muBase,P*muHigh, ...
    'VariableNames',{'View','Target','Prior','Baseline','HighConfidence'});
posteriorReturns = table(assetNames,prior,muBase,muHigh, ...
    'VariableNames',{'Asset','Prior','Baseline','HighConfidence'});
activeWeights = table(assetNames,wBase-wRef,wHigh-wRef, ...
    'VariableNames',{'Asset','BaselineMinusRef','HighConfMinusRef'});

%% 2c - Reconstruct the classical portfolio under the original 1b mandate
% The mandates differ across exercises. Only the two BL portfolios isolate
% the effect of confidence, since their constraints and views are identical.
[A1,b1,ub1] = mandate1b(equity,gov,realAssets,assetNames);
pClassical = makePortfolio(assetNames,muHist,Sigma,rf);
pClassical = setBounds(pClassical,lb,ub1);
pClassical = setInequality(pClassical,A1,b1);
wClassical = estimateMaxSharpeRatio(pClassical);
assert(checkFeasibility(pClassical,wClassical),'Invalid Exercise 1b benchmark.');

ids2 = ["Reference"; "E1_MAXSHARPE_MANDATE"; "E2_BL_BASE"; "E2_BL_HIGHCONF"];
W2 = [wRef, wClassical, wBase, wHigh];
assert(all(abs(sum(W2,1)-1) < tol) && all(W2 >= -tol,'all'),'Invalid weights.');
weights2 = array2table(W2,'RowNames',cellstr(assetNames),'VariableNames',cellstr(ids2));

% Each row uses its own construction model. For BL the covariance includes
% posterior uncertainty about the mean. Compare realised returns below.
construction2 = [get_report(ids2(1),wRef,prior,Sigma,rf);
                 get_report(ids2(2),wClassical,muHist,Sigma,rf);
                 get_report(ids2(3),wBase,muBase,SigmaBase,rf);
                 get_report(ids2(4),wHigh,muHigh,SigmaHigh,rf)];
construction2.Equity = W2' * equity';
construction2.GovernmentBonds = W2' * gov';
construction2.Credit = W2' * credit';
construction2.RealAssets = W2' * realAssets';

% Fixed weights throughout both periods. The return ending on 6 Jan 2020
% uses the final 2019 price because the loader computes returns before splitting.
idxEval = D.allRetDates >= datetime(2020,1,6) & D.allRetDates <= datetime(2023,12,29);
R_eval = D.allRet(idxEval,:);
assert(size(R_eval,1) == 940,'Unexpected evaluation sample.');
performanceEst2 = performanceTable(ids2,D.R*W2,periodsPerYear,rf);
performanceEval2 = performanceTable(ids2,R_eval*W2,periodsPerYear,rf);

% Lesson 4: apply the same view matrix to annual arithmetic excess returns.
% Evaluation data enter only after the portfolios have been fixed.
muEval2 = periodsPerYear * mean(R_eval,1)' - rf;
viewValues.Realised2020_23 = P * muEval2;

% High confidence minus baseline. Contributions add up to the difference
% in annual arithmetic means. Realised Sharpe still uses CAGR above.
deltaW2 = wHigh - wBase;
contrib2 = deltaW2 .* muEval2;
confidenceImpact2 = table(assetNames,100*deltaW2,100*muEval2,100*contrib2, ...
    'VariableNames',{'Asset','WeightChangePP','AnnualMeanPct','ContributionPP'});
gap2 = periodsPerYear * mean(R_eval*wHigh - R_eval*wBase);
assert(abs(sum(contrib2)-gap2) < tol,'Inconsistent BL return attribution.');

% Only the two BL portfolios belong to the Exercise 2 template rows.
staticWeights2 = staticWeightRows(dataDir,2,ids2(3:4),assetNames,[wBase,wHigh]);
disp('Annual excess returns'); disp(posteriorReturns);
disp('Annual views and realised arithmetic means (decimals)'); disp(viewValues);
disp('High confidence minus baseline, 2020-2023'); disp(confidenceImpact2);
fprintf('Annual mean difference %.3f pp, of which equity %.3f pp.\n', ...
    100*gap2,100*equity*contrib2);
disp('Portfolio weights'); disp(weights2);
disp('Active weights relative to the reference'); disp(activeWeights);
disp('Construction diagnostics by model'); disp(construction2);
disp('Realised performance, 2010-2019'); disp(performanceEst2);
disp('Realised performance, 2020-2023'); disp(performanceEval2);
plotWeights(assetNames,W2,["Reference","MS mandate","BL base","BL high confidence"], ...
    'Exercise 2 - Portfolio weights');

function idx = assetOrder(inputTable,assetNames)
% Match by name so that reordering an input sheet leaves the result unchanged.
    [found,idx] = ismember(assetNames,string(inputTable.Asset));
    assert(all(found) && numel(unique(idx)) == numel(assetNames) && ...
        height(inputTable) == numel(assetNames),'Inconsistent asset names.');
end
