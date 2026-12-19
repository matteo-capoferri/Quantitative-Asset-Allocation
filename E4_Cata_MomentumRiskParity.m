%% Exercise 4 (Cata version) - Momentum selection with equal risk contribution (Version C)
% Dynamic strategy, rebalanced monthly. At each month end:
%   - rank the 10 assets by their 12-1 month trend (12-month price return
%     skipping the last month, Lesson 1 / Lesson 5 momentum);
%   - keep the K = 5 best-ranked assets (half of the universe);
%   - estimate the covariance matrix on the last 252 daily returns;
%   - give the selected assets equal risk contributions with
%     0 <= w_i <= 35% (Lesson 5 risk budgeting); the others get zero.
% New weights are effective from the next trading day (no look-ahead).
% Until 12 months of history exist the portfolio holds Equal Weight.
% Benchmarks on the same dates and costs: Equal Weight (required),
% plain risk parity on all 10 assets and the rolling Maximum
% Diversification Portfolio (Lesson 3).
% Alternative to E4_RiskAdjustedMomentum.m, for comparison within the group.
% Lab references: top-N momentum ranking (Lesson 1 MomentumStrategy),
% 12-1 momentum skipping the last month (Lesson 5 L5_04), rolling covariance
% (Lesson 1 InverseVolatility), constrained ERC with fmincon (Lesson 5 L5_01),
% MDP via Portfolio object (Lesson 3), turnover and costs (Lesson 1 bonus).
% Run independently. Requires Financial and Optimization Toolboxes. Weights are decimals.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'functions'));
dataDir = fullfile(root,'data');
periodsPerYear = 252;
rf = 0;

% Strategy parameters - fixed ex ante, standard values from the course labs.
params.lookbackMonths = 12;    % trend measured from month m-12 ...
params.skipMonths = 1;         % ... to month m-1 ("12-1" momentum)
params.volWindow = 252;        % one year of daily returns for Sigma
params.maxWeight = 0.35;       % exam limit
K = 5;                         % assets held: half of the universe
costRate = 0.0010;             % 10 bps x turnover

%% Data - full in-sample period 04 Jan 2010 - 29 Dec 2023
D = load_asset_data(fullfile(dataDir,'Exam_Asset_Prices.xlsx'),'Sheet1');
prices = D.prices;
priceDates = D.priceDates;
assetNames = string(D.names(:));
N = numel(assetNames);
assert(priceDates(1) == datetime(2010,1,4) && priceDates(end) == datetime(2023,12,29) ...
    && N == 10,'Unexpected Exercise 4 sample.');
R = D.allRet;
retDates = D.allRetDates;

mapping = readtable(fullfile(dataDir,'Exam_Asset_Mapping.xlsx'),'Sheet','Mapping');
[found,idx] = ismember(assetNames,string(mapping.Asset));
assert(all(found) && numel(unique(idx)) == N,'Prices and mapping must match.');
groups = string(mapping.Group(idx));
groupNames = ["Equity","Government Bonds","Credit","Real Assets"];

%% 4a - Build the schedules
strategyRule = @(Sigma,trend,wPrev) momentumRiskParityRule(Sigma,trend,wPrev,K,params.maxWeight);
rpRule = @(Sigma,trend,wPrev) riskBudgetWeights(Sigma,ones(N,1)/N,params.maxWeight, ...
    [wPrev, ones(N,1)/N]);
mdpRule = @(Sigma,trend,wPrev) maxDiversificationRule(Sigma,params.maxWeight,assetNames);

S = monthlySchedule(priceDates,prices,params,strategyRule);
S_rp = monthlySchedule(priceDates,prices,params,rpRule);
S_mdp = monthlySchedule(priceDates,prices,params,mdpRule);
W_ew = repmat(ones(1,N)/N,numel(S.effectiveDates),1);
assert(isequal(S.effectiveDates,S_rp.effectiveDates,S_mdp.effectiveDates), ...
    'All schedules must share the rebalancing dates.');

%% 4b - Backtest with drifting weights between rebalances
B = backtestSchedule(retDates,R,S.effectiveDates,S.weights,costRate);
B_rp = backtestSchedule(retDates,R,S.effectiveDates,S_rp.weights,costRate);
B_mdp = backtestSchedule(retDates,R,S.effectiveDates,S_mdp.weights,costRate);
B_ew = backtestSchedule(retDates,R,S.effectiveDates,W_ew,costRate);
btDates = B.dates;

ids = ["E4_STRATEGY (net)"; "E4_STRATEGY (gross)"; "Equal Weight (net)"; ...
       "Risk parity (net)"; "Rolling MDP (net)"];
returnsAll = [B.net, B.gross, B_ew.net, B_rp.net, B_mdp.net];

%% 4c - Performance over the full period and sub-periods
performanceFull = performanceTable(ids,returnsAll,periodsPerYear,rf);
firstRule = S.effectiveDates(2);               % first month driven by the rule
inRule = btDates >= firstRule;
performanceRule = performanceTable(ids,returnsAll(inRule,:),periodsPerYear,rf);
pre2020 = btDates < datetime(2020,1,1);
performance2010_19 = performanceTable(ids,returnsAll(pre2020,:),periodsPerYear,rf);
performance2020_23 = performanceTable(ids,returnsAll(~pre2020,:),periodsPerYear,rf);

calendarYears = unique(year(btDates));
annualReturns = zeros(numel(calendarYears),4);
for y = 1:numel(calendarYears)
    inYear = year(btDates) == calendarYears(y);
    annualReturns(y,:) = prod(1 + returnsAll(inYear,[1 3 4 5]),1) - 1;
end
annualReturns = array2table(annualReturns,'RowNames',string(calendarYears), ...
    'VariableNames',{'Strategy','EqualWeight','RiskParity','RollingMDP'});

% Turnover and costs. Costs follow the exam formula on target weights;
% the drift-based measure shows the amount actually traded.
years = days(btDates(end) - btDates(1)) / 365.25;
allB = {B,B_ew,B_rp,B_mdp};
turnoverRows = zeros(4,4);
for j = 1:4
    turnoverRows(j,:) = [mean(allB{j}.turnoverTarget(2:end)), mean(allB{j}.turnover(2:end)), ...
        sum(allB{j}.turnoverTarget)/years, sum(allB{j}.cost)/years];
end
turnoverSummary = [table(["E4_STRATEGY";"Equal Weight";"Risk parity";"Rolling MDP"], ...
    'VariableNames',{'Strategy'}), array2table(turnoverRows,'VariableNames', ...
    {'AvgTurnoverPerRebalance','AvgTradedIncludingDrift','AnnualTurnover','AnnualCostDrag'})];

% Concentration and group exposures of the target weights (rule months only).
Wrule = S.weights(2:end,:);
HHI = sum(Wrule.^2,2);
concentration = table(mean(max(Wrule,[],2)),max(Wrule,[],'all'),mean(HHI),mean(1./HHI), ...
    min(1./HHI),mean(sum(Wrule > 0,2)), ...
    'VariableNames',{'AvgMaxWeight','MaxWeightEver','AvgHHI','AvgEffectiveHoldings', ...
    'MinEffectiveHoldings','AvgAssetsHeld'});
groupExposure = zeros(size(Wrule,1),numel(groupNames));
for g = 1:numel(groupNames)
    groupExposure(:,g) = sum(Wrule(:,groups == groupNames(g)),2);
end
avgGroupExposure = array2table([mean(groupExposure,1); min(groupExposure,[],1); ...
    max(groupExposure,[],1)],'RowNames',{'Mean','Min','Max'}, ...
    'VariableNames',cellstr(groupNames));
selectionShare = array2table(mean(Wrule > 0,1),'VariableNames',cellstr(assetNames));
avgWeights = array2table([mean(Wrule,1); max(Wrule,[],1)], ...
    'RowNames',{'Mean','Max'},'VariableNames',cellstr(assetNames));

%% Robustness - number of assets held (all other parameters unchanged)
Kgrid = 3:7;
robust = zeros(numel(Kgrid),6);
for j = 1:numel(Kgrid)
    rule = @(Sigma,trend,wPrev) momentumRiskParityRule(Sigma,trend,wPrev,Kgrid(j),params.maxWeight);
    Sj = monthlySchedule(priceDates,prices,params,rule);
    Bj = backtestSchedule(retDates,R,Sj.effectiveDates,Sj.weights,costRate);
    mj = computePerformanceMetrics(Bj.net,periodsPerYear,rf);
    robust(j,:) = [Kgrid(j), mj.AnnReturn, mj.AnnVol, mj.MaxDrawdown, mj.Sharpe, ...
        sum(Bj.turnoverTarget)/years];
end
robustnessK = array2table(robust,'VariableNames', ...
    {'K','CAGR','AnnVol','MaxDrawdown','Sharpe','AnnualTurnover'});

disp('Performance, full period 04 Jan 2010 - 29 Dec 2023'); disp(performanceFull);
fprintf('Rule-driven period from %s\n',string(firstRule,'dd-MMM-yyyy'));
disp(performanceRule);
disp('Performance, 2010-2019'); disp(performance2010_19);
disp('Performance, 2020-2023'); disp(performance2020_23);
disp('Calendar-year net returns'); disp(annualReturns);
disp('Turnover and costs'); disp(turnoverSummary);
disp('Concentration of target weights'); disp(concentration);
disp('Group exposure of target weights'); disp(avgGroupExposure);
disp('Share of months each asset is held'); disp(selectionShare);
disp('Target weights across rebalances'); disp(avgWeights);
disp('Robustness to the number of assets held (net)'); disp(robustnessK);

%% Weights for the template - DYNAMIC_WEIGHTS, one row per date and asset
% Formation_Date is the last date whose prices are used; Effective_From is
% the first day the weights are held. The group ID is set at consolidation.
nDates = numel(S.effectiveDates);
dynamicWeights = table( ...
    repmat("C",nDates*N,1), repmat("E4_STRATEGY",nDates*N,1), ...
    repelem(S.formationDates,N), repelem(S.effectiveDates,N), ...
    repmat(assetNames,nDates,1), reshape(S.weights',[],1), ...
    'VariableNames',{'Version','Strategy_ID','Formation_Date','Effective_From','Asset','Weight'});
check = groupsummary(dynamicWeights,'Effective_From','sum','Weight');
assert(all(abs(check.sum_Weight - 1) < 1e-9) && all(check.GroupCount == N), ...
    'Each Effective_From date must have 10 weights summing to one.');
fprintf('DYNAMIC_WEIGHTS rows: %d (%d dates x %d assets)\n',height(dynamicWeights),nDates,N);

%% Figures
labels = ["Momentum top-5 ERC","Equal Weight","Risk parity","Rolling MDP"];
wealth = cumprod([ones(1,4); 1 + returnsAll(:,[1 3 4 5])],1);
plotDates = [btDates(1) - caldays(1); btDates];
figure('Name','Exercise 4 - Wealth (net of costs)');
plot(plotDates,100*wealth,'LineWidth',1.4);
xline(firstRule,'k:','Rule starts','HandleVisibility','off', ...
    'LabelVerticalAlignment','bottom');
ylabel('Wealth (initial value = 100)'); grid on;
legend(labels,'Location','northwest');
title('Net wealth, 04 Jan 2010 - 29 Dec 2023');

figure('Name','Exercise 4 - Drawdowns');
plot(plotDates,100*(wealth./cummax(wealth,1) - 1),'LineWidth',1.2);
ylabel('Drawdown (%)'); grid on;
legend(labels,'Location','southwest');
title('Drawdowns, net of costs');

figure('Name','Exercise 4 - Group exposure');
area(S.effectiveDates(2:end),100*groupExposure);
ylim([0 100]); ylabel('Weight (%)');
legend(groupNames,'Location','eastoutside');
title('Group exposure of the strategy target weights');

figure('Name','Exercise 4 - Selected assets');
imagesc(datenum(S.formationDates(2:end)),1:N,100*Wrule');
colormap(flipud(gray)); cb = colorbar; cb.Label.String = 'Weight (%)';
yticks(1:N); yticklabels(assetNames); set(gca,'TickLabelInterpreter','none');
datetick('x','yyyy','keeplimits');
title('Target weight of each asset at every rebalance');

figure('Name','Exercise 4 - Turnover');
bar(S.effectiveDates(2:end),100*B.turnoverTarget(2:end));
ylabel('Turnover (% of portfolio)'); grid on;
title(sprintf('Monthly turnover, average %.1f%%',100*mean(B.turnoverTarget(2:end))));
