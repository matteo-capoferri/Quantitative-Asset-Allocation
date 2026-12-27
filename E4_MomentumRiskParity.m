%% Exercise 4 - Momentum 12-1 e Risk Parity vincolata
% Eseguire anche separatamente da Main. Nessuna scrittura sul file Excel.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'functions'),fullfile(root,'functions','exercise4'));
dataDir = fullfile(root,'data');
D4 = load_asset_data(fullfile(dataDir,'Exam_Asset_Prices.xlsx'),'Sheet1');
assert(D4.N == 10 && D4.T == 3290 && D4.priceDates(1) == datetime(2010,1,4) ...
    && D4.priceDates(end) == datetime(2023,12,29),'Controllare il campione.');

%% 4a - Regola di investimento e date dei ribilanciamenti
params4 = strategyParameters4();
S4 = monthlySchedule(D4,params4,"MomentumERC");
dynamicWeights4 = dynamicRows4(S4,D4.names);
assert(height(dynamicWeights4) == 1680,'Attese 168 date per 10 asset.');

%% 4b - Rendimenti lordi, netti e confronto con i benchmark
B4 = backtestSchedule(D4.retDates,D4.R,S4.effectiveDates,S4.weights,params4.costRate);
results4 = comparePortfolios4(D4,params4,S4,B4);
performance4 = results4.full;
disp(performance4)
disp('2010-2019'); disp(results4.early)
disp('2020-2023'); disp(results4.recent)
disp('Dal primo segnale momentum, escluso il periodo iniziale EW'); disp(results4.afterWarmup)

%% 4c - Rischio, concentrazione, costi e sensibilita dei parametri
diagnostics4 = table(S4.formationDates,S4.effectiveDates,B4.turnoverTarget, ...
    B4.turnover,max(S4.weights,[],2),1./sum(S4.weights.^2,2),S4.riskError, ...
    'VariableNames',{'Formation_Date','Effective_From','Turnover','TradedWithDrift', ...
    'MaxWeight','EffectiveHoldings','MaxRiskShareError'});
drivers4 = describeStrategy4(D4,S4,B4,dataDir);
% Pesi medi sui mesi attivi. Contributi additivi sulla media aritmetica
% lorda di tutto il campione, incluso il periodo iniziale a pesi uniformi.
fprintf('Media aritmetica annua lorda %.2f%%, CAGR lordo %.2f%%.\n', ...
    100*sum(drivers4.assets.GrossContribution),100*performance4.CAGR(end));
disp(drivers4.assets); disp(drivers4.groups)
sensitivityTable4 = strategySensitivity4(D4,params4,S4,B4);
disp(sensitivityTable4)
windows4 = results4.windows;
plotStrategy4(D4,results4,S4,B4);
