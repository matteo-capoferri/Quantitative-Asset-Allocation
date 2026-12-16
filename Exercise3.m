%% Exercise 3 - Tail risk versus risk diversification (Version C)
% Run independently. All weights, returns and losses are in decimals.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'functions'));
dataDir = fullfile(root,'data');
periodsPerYear = 252;
rf = 0;
tol = 1e-7;

%% Data and common mandate
D = load_asset_data(fullfile(dataDir,'Exam_Asset_Prices.xlsx'),'Sheet1', ...
    datetime(2010,1,4),datetime(2019,12,30));
R_est = D.R;
[T,N] = size(R_est);
assetNames = string(D.names(:));
assert(T == 2350 && N == 10,'Unexpected estimation sample.');
muDaily = mean(R_est,1)';
covDaily = cov(R_est);
Sigma = periodsPerYear * covDaily;
assetVol = sqrt(diag(Sigma));

mapping = readtable(fullfile(dataDir,'Exam_Asset_Mapping.xlsx'),'Sheet','Mapping');
[found,idx] = ismember(assetNames,string(mapping.Asset));
assert(all(found) && numel(unique(idx)) == N && height(mapping) == N, ...
    'Prices and mapping must contain the same unique assets.');
groups = string(mapping.Group(idx));
equity = double(groups == "Equity")';
gov = double(groups == "Government Bonds")';
credit = double(groups == "Credit")';
realAssets = double(groups == "Real Assets")';
assert(all(equity+gov+credit+realAssets == 1),'Unexpected asset group.');

% A*w <= b. The 25% minimum applies to government bonds and real assets together.
A = [-equity; credit; -(gov+realAssets)];
b = [-0.30; 0.30; -0.25];
lb = zeros(N,1);
ub = 0.25 * ones(N,1);

%% 3a - Most Diversified Portfolio (Lesson 3)
% With asset volatilities in place of expected returns and rf = 0, the
% Sharpe objective becomes the diversification ratio (w'*assetVol)/sigmaP.
pRisk = makePortfolio(assetNames,assetVol,Sigma,0);
pRisk = setBounds(pRisk,lb,ub);
pRisk = setInequality(pRisk,A,b);
wMDP = estimateMaxSharpeRatio(pRisk);

%% 3a - Minimum historical Expected Shortfall at 95% (Lesson 6)
% All limits are part of the linear program, including the group constraints.
[wMinES,esOptimal] = minHistoricalES(R_est,0.95,A,b,lb,ub);

%% 3a - Constrained Equal Risk Contribution (Lesson 5)
% The mandate may prevent exact equality. Minimise squared deviations from 1/N.
rrc = @(w) (w .* (Sigma*w)) / (w' * Sigma * w);
ercObjective = @(w) sum((rrc(w)-1/N).^2);
options = optimoptions('fmincon','Algorithm','sqp','Display','off', ...
    'ConstraintTolerance',1e-10,'OptimalityTolerance',1e-10, ...
    'StepTolerance',1e-12,'MaxIterations',2000);

% This objective is nonconvex. Try equal weights, the other two allocations
% and a 12.5% tilt towards each asset. All starts use estimation data only.
wEW = ones(N,1)/N;
starts = [wEW, wMDP, wMinES, 0.875*wEW + 0.125*eye(N)];
assert(all(checkFeasibility(pRisk,starts)),'Invalid ERC starting point.');
ercLoss = inf(size(starts,2),1);
solutions = zeros(size(starts));
for j = 1:size(starts,2)
    [wTry,value,flag] = fmincon(ercObjective,starts(:,j),A,b, ...
        ones(1,N),1,lb,ub,[],options);
    if flag > 0 && checkFeasibility(pRisk,wTry)
        solutions(:,j) = wTry;
        ercLoss(j) = value;
    end
end
[ercError,best] = min(ercLoss);
assert(isfinite(ercError),'No feasible ERC solution converged.');
wERC = solutions(:,best);

%% 3b - Compare weights and risk on the estimation sample
ids3 = ["E3_MDP"; "E3_ERC"; "E3_MINES"];
W3 = [wMDP,wERC,wMinES];
assert(all(checkFeasibility(pRisk,W3)) && all(abs(sum(W3,1)-1) < tol), ...
    'At least one portfolio violates the common mandate.');
weights3 = array2table(W3,'RowNames',cellstr(assetNames),'VariableNames',cellstr(ids3));
staticWeights3 = staticWeightRows(dataDir,3,ids3,assetNames,W3);

% Use actual sample means here. The MDP proxy was only for optimisation.
construction3 = get_report(ids3,W3,periodsPerYear*muDaily,Sigma,rf);
construction3.Equity = (equity*W3)';
construction3.GovernmentBonds = (gov*W3)';
construction3.Credit = (credit*W3)';
construction3.RealAssets = (realAssets*W3)';
construction3.RiskBudgetError = [ercObjective(wMDP); ercError; ercObjective(wMinES)];
riskEst3 = tailRiskTable(ids3,R_est,W3,periodsPerYear);
performanceEst3 = performanceTable(ids3,R_est*W3,periodsPerYear,rf);

% Cross-check each optimum against the other feasible portfolios. In particular,
% the LP value must equal the ES reconstructed from the sorted daily losses.
dr = construction3.DiversificationRatio;
assert(dr(1) >= max(dr)-tol && ercError <= min(construction3.RiskBudgetError)+tol, ...
    'Check the MDP and ERC optimisations.');
assert(abs(esOptimal-riskEst3.HistES95(3)) < tol && esOptimal <= min(riskEst3.HistES95)+tol, ...
    'Check the LP and the historical ES tail convention.');

% Sort each risk measure separately, from lowest to highest risk.
[~,order] = sort(riskEst3{:,2:end},1);
rankings3 = table(string(riskEst3.Properties.VariableNames(2:end))', ...
    ids3(order(1,:)),ids3(order(2,:)),ids3(order(3,:)), ...
    'VariableNames',{'Measure','Lowest','Middle','Highest'});

%% 3c - Attribute one-day Gaussian VaR at 95% (Lesson 6)
% Component VaR includes the mean term -w_i*mu_i. Divide by total VaR
% before comparing its shares with relative contributions to volatility.
attributionERC = attributeVaR(assetNames,wERC,muDaily,covDaily,riskEst3.GaussVaR95(2));
attributionMinES = attributeVaR(assetNames,wMinES,muDaily,covDaily,riskEst3.GaussVaR95(3));

%% Evaluation - keep all three portfolios fixed throughout 2020-2023
idxEval = D.allRetDates >= datetime(2020,1,6) & D.allRetDates <= datetime(2023,12,29);
R_eval = D.allRet(idxEval,:);
assert(size(R_eval,1) == 940,'Unexpected evaluation sample.');
returnsEval3 = R_eval*W3;
performanceEval3 = performanceTable(ids3,returnsEval3,periodsPerYear,rf);
riskEval3 = tailRiskTable(ids3,R_eval,W3,periodsPerYear);

disp('Portfolio weights'); disp(weights3);
disp('Construction diagnostics'); disp(construction3);
disp('Estimation risk, 2010-2019'); disp(riskEst3);
disp('Risk rankings, 2010-2019'); disp(rankings3);
disp('Gaussian VaR attribution, ERC'); disp(attributionERC);
disp('Gaussian VaR attribution, Minimum ES'); disp(attributionMinES);
disp('Realised performance, 2010-2019'); disp(performanceEst3);
disp('Realised performance, 2020-2023'); disp(performanceEval3);
disp('Realised risk, 2020-2023'); disp(riskEval3);

%% Figures
labels3 = ["MDP","ERC","Minimum ES"];
plotWeights(assetNames,W3,labels3,'Exercise 3 - Portfolio weights');
figure('Name','Exercise 3 - Risk contributions');
tiledlayout(2,1);
for j = 2:3
    if j == 2
        attribution = attributionERC;
    else
        attribution = attributionMinES;
    end
    nexttile;
    bar(100*[attribution.VolatilityShare,attribution.VaRShare]);
    yline(100/N,'k--','Equal share','HandleVisibility','off');
    set(gca,'XTick',1:N,'XTickLabel',assetNames,'TickLabelInterpreter','none');
    ylabel('Risk share (%)'); title(labels3(j)); grid on;
    legend('Volatility','Gaussian VaR 95%','Location','best');
end

% Include initial wealth in the running peak, as in computePerformanceMetrics.
wealth3 = cumprod([ones(1,3); 1+returnsEval3],1);
drawdown3 = wealth3./cummax(wealth3,1) - 1;
figure('Name','Exercise 3 - Evaluation drawdowns');
plot([D.retDates(end); D.allRetDates(idxEval)],100*drawdown3,'LineWidth',1.2);
ylabel('Drawdown (%)'); title('Fixed portfolios, 2020-2023'); grid on;
legend(labels3,'Location','best');

function result = attributeVaR(names,w,mu,Sigma,totalVaR)
% The derivative is taken with respect to each weight before rebalancing.
    sigmaP = sqrt(w'*Sigma*w);
    marginalVol = Sigma*w / sigmaP;
    volatilityShare = w .* marginalVol / sigmaP;
    marginalVaR = -mu + norminv(0.95)*marginalVol;
    componentVaR = w .* marginalVaR;
    assert(abs(sum(componentVaR)-totalVaR) < 1e-10 && ...
        abs(sum(volatilityShare)-1) < 1e-10,'Risk attribution does not add up.');
    result = table(names,w,marginalVaR,componentVaR,componentVaR/totalVaR,volatilityShare, ...
        'VariableNames',{'Asset','Weight','MarginalVaR','ComponentVaR','VaRShare','VolatilityShare'});
end
