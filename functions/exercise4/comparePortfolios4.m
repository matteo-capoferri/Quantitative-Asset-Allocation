function out = comparePortfolios4(D,p,S,B)
% Stesse date e stessi costi. I due confronti centrali isolano selezione
% (ERC su tutti gli asset) e allocazione (stessi cinque asset, pesi uguali).
    rp = monthlySchedule(D,p,"RiskParity");
    mdp = monthlySchedule(D,p,"MDP");
    ew = ones(size(S.weights))/D.N;
    targets = {ew,S.topWeights,rp.weights,mdp.weights};
    labels = ["Momentum ERC";"Equal Weight";"Momentum EW";"Risk Parity";"Rolling MDP"];
    net = zeros(D.T,numel(labels));
    net(:,1) = B.net;
    for j = 1:numel(targets)
        alt = backtestSchedule(D.retDates,D.R,S.effectiveDates,targets{j},p.costRate);
        net(:,j+1) = alt.net;
    end
    out.windows = rollingWindows4(D,S,net);
    out.net = net;
    out.labels = labels;
    returns = [net,B.gross];
    ids = [labels+" net";"Momentum ERC gross"];
    early = year(D.retDates)<2020;
    active = D.retDates>=S.effectiveDates(find(S.active,1));
    out.full = performanceTable(ids,returns,252,0);
    out.early = performanceTable(ids,returns(early,:),252,0);
    out.recent = performanceTable(ids,returns(~early,:),252,0);
    out.afterWarmup = performanceTable(ids,returns(active,:),252,0);
    % I rendimenti per anno solare sono composti sui giorni effettivi.
    years4 = unique(year(D.retDates));
    annual = zeros(numel(years4),size(net,2));
    for j = 1:numel(years4)
        annual(j,:) = prod(1+net(year(D.retDates)==years4(j),:),1)-1;
    end
    out.annual = array2table(annual,'RowNames',cellstr(string(years4)), ...
        'VariableNames',cellstr(labels));
end

function windows = rollingWindows4(D,S,net)
% Il test dura 34 mesi. Spostiamo l'inizio di un mese alla volta dal primo
% segnale attivo. Le finestre si sovrappongono e non sono prove indipendenti.
    months = 34;
    dates = S.effectiveDates(S.active);
    [found,first] = ismember(dates,D.retDates);
    assert(all(found));
    first = [first; D.T+1];
    n = numel(dates)-months+1;
    values = zeros(n,4);
    for j = 1:n
        rows = first(j):first(j+months)-1;
        strategy = computePerformanceMetrics(net(rows,1),252,0);
        ew = computePerformanceMetrics(net(rows,2),252,0);
        values(j,:) = [strategy.AnnReturn,ew.AnnReturn,strategy.Sharpe,ew.Sharpe];
    end
    windows = array2table(values,'VariableNames',{'CAGR','CAGR_EW','Sharpe','Sharpe_EW'});
    windows.StartDate = dates(1:n);
    windows.EndDate = D.retDates(first(months+1:end)-1);
    fprintf('Finestre di 34 mesi: Sharpe sopra EW in %d su %d. CAGR minimo %.2f%%.\n', ...
        nnz(windows.Sharpe>windows.Sharpe_EW),n,100*min(windows.CAGR));
end
