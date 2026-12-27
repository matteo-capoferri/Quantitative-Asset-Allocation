%% Additional diagnostics quoted in the report
% Run after Main, or alone. Nothing here changes weights or parameters.
if ~exist('staticWeightsAll','var') || ~exist('results4','var')
    Main
end
addpath(fullfile(fileparts(mfilename('fullpath')),'functions'), ...
    fullfile(fileparts(mfilename('fullpath')),'functions','exercise4'));
names = string(D4.names(:));
est = D4.retDates <= datetime(2019,12,30);
eval4 = D4.retDates >= datetime(2020,1,6);

%% Asset behaviour in the two periods
assetEst = performanceTable(names,D4.R(est,:),252,0);
assetEval = performanceTable(names,D4.R(eval4,:),252,0);
assetEval.Return2022 = (prod(1+D4.R(year(D4.retDates)==2022,:),1)-1)';
disp('Single assets, 2010-2019'); disp(assetEst)
disp('Single assets, 2020-2023'); disp(assetEval)
Cest = corr(D4.R(est,:)); Ceval = corr(D4.R(eval4,:));
pairs = ["Equity_A" "GovBond_A"; "Equity_A" "Credit_A"; "GovBond_A" "Credit_A"; "GovBond_A" "GovBond_B"];
[~,i] = ismember(pairs(:,1),names); [~,j] = ismember(pairs(:,2),names);
k = sub2ind(size(Cest),i,j);
disp(table(pairs,Cest(k),Ceval(k),'VariableNames',{'Pair','Corr2010_19','Corr2020_23'}))

%% Static portfolios: risk shares, drawdown dates and VaR exceedances
ids = unique(staticWeightsAll.Portfolio_ID,'stable');
Wall = reshape(staticWeightsAll.Weight,10,[]);
[found,order] = ismember(names,staticWeightsAll.Asset(1:10)); assert(all(found));
Wall = Wall(order,:);
Cov = cov(D4.R(est,:));
equityRisk = sum(Wall(1:4,:).*(Cov(1:4,:)*Wall),1)'./sum(Wall.*(Cov*Wall),1)';
datesEval = D4.retDates(eval4);
peak = NaT(numel(ids),1); trough = peak; exceed95 = zeros(numel(ids),1); exceed99 = exceed95;
for q = 1:numel(ids)
    r = D4.R(eval4,:)*Wall(:,q);
    wealth = [1; cumprod(1+r)];
    dd = wealth./cummax(wealth)-1;
    [~,b] = min(dd); [~,a] = max(wealth(1:b));
    trough(q) = datesEval(b-1); peak(q) = datesEval(max(a-1,1));
    limits = quantile(-D4.R(est,:)*Wall(:,q),[0.95 0.99]);
    exceed95(q) = mean(-r > limits(1)); exceed99(q) = mean(-r > limits(2));
end
disp(table(ids,equityRisk,peak,trough,exceed95,exceed99))

%% Exercise 4: is the advantage over Equal Weight distinguishable from noise?
% Paired circular block bootstrap of the daily net returns, 21-day blocks.
% The two rules are fixed. This interval excludes parameter selection risk.
sharpe = @(r) (prod(1+r,1).^(252/size(r,1))-1)./(std(r,0,1)*sqrt(252));
X = results4.net(:,[1 2]); T4 = size(X,1); nBlocks = ceil(T4/21);
previousRng = rng; rng(2026,'twister');
gap = zeros(5000,1);
for q = 1:numel(gap)
    rows = mod(randi(T4,1,nBlocks)-1+(0:20)',T4)+1;
    s = sharpe(X(rows(1:T4),:));
    gap(q) = s(1)-s(2);
end
rng(previousRng);
s = sharpe(X);
fprintf('Sharpe gap vs EW %.3f, 95%% interval [%.3f, %.3f], share below zero %.1f%%\n', ...
    s(1)-s(2),quantile(gap,[0.025 0.975]),100*mean(gap<=0));

%% Exercise 4: average of nine neighbouring rules (K = 4-6, lookback = 11-13)
% This is a separate portfolio, not a forecast of the submitted rule's Sharpe.
Wmean = zeros(size(S4.weights));
for K = 4:6
    for L = 11:13
        q4 = params4; q4.K = K; q4.lookbackMonths = L;
        alt = monthlySchedule(D4,q4,"MomentumERC");
        Wmean = Wmean + alt.weights/9;
    end
end
Bmean = backtestSchedule(D4.retDates,D4.R,S4.effectiveDates,Wmean,params4.costRate);
recent4 = year(D4.retDates) >= 2020;
disp(performanceTable("Average rule 2010-23",Bmean.net,252,0))
disp(performanceTable("Average rule 2020-23",Bmean.net(recent4),252,0))
fprintf('Average monthly turnover %.1f%%\n',100*mean(Bmean.turnoverTarget(2:end)));
selected = S4.weights(S4.active,:) > 0;
fprintf('Names replaced per month %.2f. Months with a weight at the cap: %d of %d\n', ...
    mean(sum(diff(selected)>0,2)),nnz(max(S4.weights(S4.active,:),[],2)>0.3499),nnz(S4.active));

%% Exercise 1a without the 30% cap: how much would go to Credit_B?
free = makePortfolio(names,252*mean(D4.R(est,:),1)',252*Cov,0);
free = setBounds(free,zeros(10,1),ones(10,1));
disp(array2table([estimateFrontierLimits(free,'min'),estimateMaxSharpeRatio(free)], ...
    'RowNames',cellstr(names),'VariableNames',{'GMV_uncapped','MaxSharpe_uncapped'}))

%% Exercise 4: verify that weights use past prices only
checkNoLookAhead(D4,params4,S4);
