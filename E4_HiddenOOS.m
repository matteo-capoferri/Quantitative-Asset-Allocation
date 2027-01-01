function [performanceOOS,dynamicWeightsOOS] = E4_HiddenOOS(hiddenFile)
% Eseguire solo dopo il rilascio del test. Tre formati dei prezzi ammessi:
% 1) data comune 29/12/2023: raccordo esatto su quella data;
% 2) nessuna data comune ma stessa scala: i livelli proseguono la serie;
% 3) indici ribasati a 100 il 2/1/2024: vedi la regola fissata qui sotto.
    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root,'functions'),fullfile(root,'functions','exercise4'));
    if nargin == 0
        hiddenFile = fullfile(root,'data','Exam_Asset_Prices_Updated.xlsx');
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
        assert(test.priceDates(1)==datetime(2024,1,2),'La serie OOS deve iniziare il 2/1/2024.');
        if all(abs(prices(1,:)-100)<1e-8)
            % Il rendimento del 2 gennaio non e' osservabile. Regola fissata
            % prima del rilascio: vale zero per tutti gli asset, quindi il
            % livello del 2 gennaio coincide con quello del 29 dicembre.
            % Il costo del ribilanciamento di gennaio resta addebitato.
            warning('E4:rebased',['Prezzi ribasati a 100: rendimento del 2/1/2024 ' ...
                'posto a zero. Dichiararlo nella nota OOS.']);
            prices = prices.*(train.prices(end,:)/100);
        else
            % Il massimo movimento giornaliero nel campione e' circa 23%.
            jump = max(abs(prices(1,:)./train.prices(end,:)-1));
            assert(jump<0.30,['Scala dei prezzi OOS diversa dal campione ' ...
                '(salto %.0f%%). Serve una data comune.'],100*jump);
            fprintf('Nessuna data comune, stessa scala. Salto massimo il 2/1/2024: %.2f%%.\n',100*jump);
        end
    end
    use = test.priceDates>cutoff & test.priceDates<=datetime(2026,10,30);
    % Il file aggiornato passa dal 29/12/2023 al 4/1/2024. Usiamo la
    % prima seduta osservata, senza inserire rendimenti artificiali.
    assert(any(use) && ismember(test.priceDates(find(use,1)), ...
        [datetime(2024,1,2),datetime(2024,1,4)]) && ...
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
    dynamicWeightsOOS.Group_ID(:) = "Group17";
    assert(height(dynamicWeightsOOS)==340,'Attesi 34 mesi e 10 asset.');
    disp(performanceOOS)
end
