%% Exercise 1 - Mean-variance allocation and robustness (Version C)
% Run the whole script. Each column of W is one portfolio, in the same
% asset order as the prices. All weights and returns are decimals.
% Requires Optimization Toolbox. The supplied Excel files are read-only.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'functions'));
dataDir = fullfile(root,'data');
periodsPerYear = 252;
rf = 0;
nPoints = 150;
tol = 1e-7;

%% Data - compute returns before splitting, assigning them to the end date
% The first evaluation return uses the last available price of 2019.
D = load_asset_data(fullfile(dataDir,'Exam_Asset_Prices.xlsx'),'Sheet1', ...
    datetime(2010,1,4),datetime(2019,12,30));
R_est = D.R;
[T,N] = size(R_est);
assert(T == 2350 && N == 10 && D.retDates(end) == datetime(2019,12,30), ...
    'Unexpected estimation sample. Check the Version C input and dates.');
assetNames = string(D.names(:));
mu = periodsPerYear * mean(R_est,1)';
Sigma = periodsPerYear * cov(R_est);

% Match groups by asset name, so reordering mapping rows is harmless.
mapping = readtable(fullfile(dataDir,'Exam_Asset_Mapping.xlsx'),'Sheet','Mapping');
[found,idx] = ismember(assetNames,string(mapping.Asset));
assert(all(found) && numel(unique(idx)) == N && height(mapping) == N, ...
    'Prices and mapping must contain the same unique assets.');
groups = string(mapping.Group(idx));
equity = double(groups == "Equity")';
gov = double(groups == "Government Bonds")';
credit = double(groups == "Credit")';
realAssets = double(groups == "Real Assets")';
creditB = double(assetNames == "Credit_B")';
assert(all(equity+gov+credit+realAssets == 1) && sum(creditB) == 1, ...
    'Unexpected asset group or missing Credit_B.');

%% 1a - Base opportunity set and exact Maximum Sharpe
% Both solvers impose full investment. Only the single-asset caps and
% the group inequalities change between the two opportunity sets.
lb = zeros(N,1);
ubBase = 0.30 * ones(N,1);
base = computeFrontier(mu,Sigma,[],[],lb,ubBase,nPoints);
w_GMV = base.weights(:,1);
w_MS_base = maxSharpe(mu,Sigma,rf,[],[],lb,ubBase);

%% 1b - Multi-asset mandate
% In A*w <= b, a lower bound g*w >= L becomes -g*w <= -L.
% Credit_B is a single asset, so its tighter cap belongs in ub.
A = [-equity; equity; -gov; -realAssets; realAssets];
b = [-0.30; 0.55; -0.20; -0.10; 0.30];
ub = 0.25 * ones(N,1);
ub(creditB == 1) = 0.15;
mandate = computeFrontier(mu,Sigma,A,b,lb,ub,nPoints);
w_MS_mandate = maxSharpe(mu,Sigma,rf,A,b,lb,ub);

% Zero slack identifies a binding limit, including long-only bounds.
constraint = ["Equity min"; "Equity max"; "Government Bonds min"; ...
    "Real Assets min"; "Real Assets max"; assetNames+" min"; assetNames+" max"];
slack = [b-A*w_MS_mandate; w_MS_mandate-lb; ub-w_MS_mandate];
mandateLimits = table(constraint,slack,abs(slack)<=tol, ...
    'VariableNames',{'Constraint','Slack','Binding'});

%% 1c - Historical bootstrap with replacement
% Draw whole days to preserve contemporaneous cross-asset dependence.
% Re-estimate BOTH inputs on each sample, always using the same mandate.
B = 100;
W_boot = zeros(N,B);
previousRng = rng;
rng(2026,'twister');
for k = 1:B
    rows = randi(T,T,1);
    R_boot = R_est(rows,:);
    mu_boot = periodsPerYear * mean(R_boot,1)';
    Sigma_boot = periodsPerYear * cov(R_boot);
    W_boot(:,k) = maxSharpe(mu_boot,Sigma_boot,rf,A,b,lb,ub);
end
rng(previousRng);

% Average the optimisers. Convexity of the mandate preserves feasibility.
w_resampled = mean(W_boot,2);
assert(all(A*w_resampled <= b+tol) && all(w_resampled >= lb-tol) && ...
    all(w_resampled <= ub+tol),'Resampled portfolio violates the mandate.');
bootstrapSummary = table(assetNames,w_MS_mandate,w_resampled,std(W_boot,0,2), ...
    'VariableNames',{'Asset','Classical','Resampled','BootstrapStd'});

%% Construction diagnostics - the original estimation model for all four
ids = ["E1_GMV_BASE"; "E1_MAXSHARPE_BASE"; ...
       "E1_MAXSHARPE_MANDATE"; "E1_MAXSHARPE_RESAMPLED"];
W = [w_GMV, w_MS_base, w_MS_mandate, w_resampled];
assert(all(abs(sum(W,1)-1) <= tol) && all(W >= -tol,'all'), ...
    'Weights must be fully invested and long-only.');
weights = array2table(W,'RowNames',cellstr(assetNames),'VariableNames',cellstr(ids));
construction = get_report(ids,W,mu,Sigma,rf);
construction.Equity = (equity*W)';
construction.GovernmentBonds = (gov*W)';
construction.Credit = (credit*W)';
construction.RealAssets = (realAssets*W)';

% Under the same model the optimum must dominate the discretised frontier
% and any other feasible candidate, including the average bootstrap weights.
sr = construction.RefExpectedSharpe;
assert(sr(2)+tol >= max((base.expectedReturn-rf)./base.volatility) && ...
       sr(3)+tol >= max((mandate.expectedReturn-rf)./mandate.volatility) && ...
       sr(3)+tol >= sr(4),'Check the Maximum Sharpe solutions.');

%% Realised performance - hold the same weight vectors throughout
% No evaluation observation enters estimation, optimisation or resampling.
idxEval = D.allRetDates >= datetime(2020,1,6) & ...
          D.allRetDates <= datetime(2023,12,29);
R_eval = D.allRet(idxEval,:);
assert(size(R_eval,1) == 940 && D.allRetDates(find(idxEval,1)) == datetime(2020,1,6), ...
    'Unexpected evaluation sample. Check the first return and the date split.');
returns_est = R_est*W;
returns_eval = R_eval*W;
performanceEst = performanceTable(ids,returns_est,periodsPerYear,rf);
performanceEval = performanceTable(ids,returns_eval,periodsPerYear,rf);

disp('Optimal weights (decimals)'); disp(weights);
disp('Binding mandate constraints'); disp(mandateLimits(mandateLimits.Binding,:));
disp('Bootstrap stability'); disp(bootstrapSummary);
disp('Construction model (annual arithmetic means)'); disp(construction);
disp('Realised performance, 2010-2019'); disp(performanceEst);
disp('Realised performance, 2020-2023'); disp(performanceEval);

%% Weights for the template - keep zero weights and use the exact IDs
% Join on portfolio and asset rather than assuming fixed Excel row order.
% The group ID and other exercises are filled in at final consolidation.
template = readtable(fullfile(dataDir,'Weights_Template_Version_C.xlsx'), ...
    'Sheet','STATIC_WEIGHTS','TextType','string');
staticWeights = template(template.Exercise == 1,:);
[okP,p] = ismember(string(staticWeights.Portfolio_ID),ids);
[okA,i] = ismember(string(staticWeights.Asset),assetNames);
assert(all(okP & okA) && height(staticWeights) == numel(W), ...
    'Unexpected Exercise 1 rows in the template.');
entries = sub2ind(size(W),i,p);
assert(numel(unique(entries)) == numel(W),'Duplicate asset/portfolio pair.');
staticWeights.Weight = W(entries);

%% Figures - express returns, volatility and weights in percent
labels = ["GMV base","MS base","MS mandate","MS resampled"];
figure('Name','Exercise 1 - Efficient frontiers');
plot(100*base.volatility,100*base.expectedReturn,'LineWidth',1.6);
hold on;
plot(100*mandate.volatility,100*mandate.expectedReturn,'LineWidth',1.6);
markers = {'o','^','s','d'};
for j = 1:numel(ids)
    plot(100*construction.RefVolatility(j),100*construction.RefExpectedReturn(j), ...
        markers{j},'MarkerSize',8,'LineWidth',1.8);
end
grid on;
xlabel('Annual volatility (%)'); ylabel('Expected annual return (%)');
legend(["Base","Mandate",labels],'Location','best');
title('Efficient frontiers and selected portfolios');
hold off;

plotWeights(assetNames,W,labels,'Exercise 1 - Portfolio weights');
figure('Name','Exercise 1 - Bootstrap stability');
boxchart(100*W_boot');
hold on;
plot(1:N,100*w_MS_mandate,'kd','MarkerFaceColor','k');
xticks(1:N); xticklabels(assetNames); xtickangle(25);
set(gca,'TickLabelInterpreter','none');
ylabel('Weight (%)'); grid on;
title('Dispersion of constrained Maximum Sharpe weights');
legend('100 bootstrap samples','Original estimate','Location','best');
hold off;

function result = performanceTable(ids,returns,periodsPerYear,rf)
% Reported Sharpe uses CAGR, whereas the optimisation uses model means.
    rows = cell(numel(ids),1);
    for j = 1:numel(ids)
        rows{j} = computePerformanceMetrics(returns(:,j),periodsPerYear,rf);
    end
    result = [table(ids,'VariableNames',{'Portfolio'}), vertcat(rows{:})];
    result = renamevars(result,'AnnReturn','CAGR');
end
