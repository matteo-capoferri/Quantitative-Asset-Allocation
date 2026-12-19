function [performanceOOS,dynamicWeightsOOS] = E4_HiddenOOS(hiddenFile)
% Eseguire solo dopo il rilascio del test, con prezzi sulla stessa scala.
% Se i prezzi sono ribasati serve almeno una data comune per raccordarli.
    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root,'functions'),fullfile(root,'functions','exercise4'));
    if nargin == 0
        hiddenFile = fullfile(root,'data','Exam_Asset_Prices_HiddenOOS.xlsx');
    end
    train = load_asset_data(fullfile(root,'data','Exam_Asset_Prices.xlsx'),'Sheet1');
    sheets = sheetnames(hiddenFile);
    test = load_asset_data(hiddenFile,sheets(1));
    [found,order] = ismember(train.names,test.names);
    assert(all(found) && train.N==test.N,'Controllare i nomi degli asset OOS.');
    prices = test.prices(:,order);
    cutoff = train.priceDates(end);
    assert(cutoff == datetime(2023,12,29));
    overlap = find(test.priceDates==cutoff,1);
    if ~isempty(overlap)
        prices = prices.*(train.prices(end,:)./prices(overlap,:));
    else
        warning('Nessuna data comune. Verificare che gli indici siano sulla stessa scala.');
        assert(test.priceDates(1)>cutoff && ~all(abs(prices(1,:)-100)<1e-8), ...
            'Controllare sovrapposizione o ribasamento dei prezzi OOS.');
    end
    use = test.priceDates>cutoff & test.priceDates<=datetime(2026,10,30);
    assert(any(use) && test.priceDates(find(use,1))==datetime(2024,1,2) && ...
        test.priceDates(find(use,1,'last'))==datetime(2026,10,30),'Periodo OOS incompleto.');

    % La prima variazione usa il livello del 29 dicembre. Fare il backtest
    % con lo storico evita di azzerare il momentum e il costo di gennaio.
    D.priceDates = [train.priceDates;test.priceDates(use)];
    D.prices = [train.prices;prices(use,:)];
    D.R = D.prices(2:end,:)./D.prices(1:end-1,:)-1;
    D.N = train.N;
    p = strategyParameters4();
    S = monthlySchedule(D,p,"MomentumERC");
    B = backtestSchedule(D.priceDates(2:end),D.R,S.effectiveDates,S.weights,p.costRate);
    assert(S.formationDates(find(S.effectiveDates>cutoff,1))==cutoff);
    performanceOOS = performanceTable(["Gross";"Net"], ...
        [B.gross(B.dates>cutoff),B.net(B.dates>cutoff)],252,0);
    rows = dynamicRows4(S,train.names);
    dynamicWeightsOOS = rows(rows.Effective_From>cutoff,:);
    assert(height(dynamicWeightsOOS)==340,'Attesi 34 mesi e 10 asset.');
    disp(performanceOOS)
end
