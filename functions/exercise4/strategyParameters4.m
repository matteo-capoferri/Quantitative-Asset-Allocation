function p = strategyParameters4()
% Unico punto in cui definire la regola da congelare prima del test.
    p.lookbackMonths = 12;  % prezzo iniziale a m-12
    p.skipMonths = 1;       % prezzo finale a m-1 (Lesson 5)
    p.K = 5;                % selezioniamo meta' dell'universo
    p.volWindow = 126;      % rendimenti giornalieri per la covarianza
    p.shrinkage = 0.50;     % dimezziamo le correlazioni, varianze invariate
    p.maxWeight = 0.35;
    p.costRate = 10/10000;  % 10 punti base
end
