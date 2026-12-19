%% Exercise 4 - Momentum corretto per la volatilita (Version C)
% Eseguire lo script completo. Il template Excel rimane invariato.
% Per il quarto esercizio usiamo tutta la serie storica, senza split nel 2019.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'functions'));
D = load_asset_data(fullfile(root,'data','Exam_Asset_Prices.xlsx'),'Sheet1');
assert(D.N == 10 && D.T == 3290 && D.priceDates(1) == datetime(2010,1,4) && ...
    D.priceDates(end) == datetime(2023,12,29),'Controllare il campione 2010-2023.');

%% 4a - Parametri della strategia (Lesson 1, Momentum e Inverse Volatility)
L = 6;                 % mesi di momentum
K = 4;                 % asset selezionati
volWindow = 60;        % rendimenti giornalieri
costRate = 10/10000;   % 10 punti base

%% 4b - Backtest giornaliero con ribilanciamento mensile
B4 = backtest4(D,L,K,volWindow,costRate);
ids4 = ["Equal Weight"; "Gross"; "Net"];
performance4 = performanceTable(ids4,B4.returns,252,0);
disp(performance4)

% Una riga per decisione, una colonna per asset. A pesi uniformi HHI = 0.1
% e il numero effettivo di posizioni (1/HHI) coincide con i 10 asset.
W4 = B4.weights;
hhi4 = sum(W4.^2,2);
diagnostics4 = table(D.priceDates(B4.formation),D.priceDates(B4.formation+1), ...
    B4.turnover,max(W4,[],2),hhi4,1./hhi4, ...
    'VariableNames',{'Formation_Date','Effective_From','Turnover','MaxWeight','HHI','EffectiveHoldings'});
fprintf('Turnover totale %.2f, medio mensile %.2f%% (ingresso escluso)\n', ...
    sum(B4.turnover),100*mean(B4.turnover(2:end)));

% Contributi aritmetici lordi annualizzati rispetto al benchmark.
% La loro somma misura la differenza di medie, non la differenza di CAGR.
names4 = string(D.names(:));
drivers4 = table(names4,252*mean(B4.active,1)', ...
    'VariableNames',{'Asset','AnnualActiveContribution'});
disp(drivers4)

%% Pesi per il foglio DYNAMIC_WEIGHTS
% Trasponiamo W4 prima di reshape per tenere insieme i 10 asset di ogni data.
% Completare Group_ID in fase di consolidamento del gruppo.
M = height(diagnostics4);
nRows = M*D.N;
dynamicWeights4 = table(strings(nRows,1),repmat("C",nRows,1), ...
    repmat("E4_STRATEGY",nRows,1),repelem(diagnostics4.Formation_Date,D.N), ...
    repelem(diagnostics4.Effective_From,D.N),repmat(names4,M,1),reshape(W4.',[],1), ...
    'VariableNames',{'Group_ID','Version','Strategy_ID','Formation_Date','Effective_From','Asset','Weight'});
effectiveMonths = dateshift(diagnostics4.Effective_From,'start','month');
assert(M == 168 && numel(unique(effectiveMonths)) == M, ...
    'Serve una sola data di applicazione per ciascun mese.');
assert(height(dynamicWeights4)==1680 && numel(unique(names4))==10);

%% 4c - Robustezza e drawdown
% Variare un solo parametro per volta, mantenendo la strategia di base.
cases4 = [5 K; 7 K; L 3; L 5];
sensitivity4 = zeros(D.T,size(cases4,1));
for j = 1:size(cases4,1)
    alt = backtest4(D,cases4(j,1),cases4(j,2),volWindow,costRate);
    sensitivity4(:,j) = alt.returns(:,3);
end
labels4 = "L=" + string(cases4(:,1)) + ", K=" + string(cases4(:,2));
sensitivityTable4 = performanceTable(labels4,sensitivity4,252,0);
disp(sensitivityTable4)

% Includere il capitale iniziale anche nel calcolo dei drawdown.
wealth4 = cumprod([ones(1,3); 1+B4.returns],1);
dd4 = wealth4./cummax(wealth4,1)-1;
assert(max(abs(min(dd4,[],1)'-performance4.MaxDrawdown)) < 1e-10);
figure('Name','Exercise 4'); tiledlayout(2,1);
nexttile; plot(D.priceDates,wealth4); grid on; ylabel('Wealth'); legend(ids4);
nexttile; plot(D.priceDates,100*dd4); grid on; ylabel('Drawdown (%)'); legend(ids4);

%% Stessa funzione per il caso base e per le prove di sensibilita
function B = backtest4(D,L,K,volWindow,costRate)
    P = D.prices;
    R = D.R;
    ew = ones(1,D.N)/D.N;

    % Ultima osservazione disponibile del mese. Escludere la fine del
    % campione, perche non esiste ancora un rendimento successivo.
    monthEnd = find(diff(month(D.priceDates))~=0);
    formation = [1; monthEnd];
    % Se il prezzo di formazione e' P(t), il primo rendimento e' R(t).
    % Il rendimento che termina alla prossima fine mese usa i vecchi pesi.
    last = [monthEnd-1; D.T];
    M = numel(formation);
    W = repmat(ew,M,1);
    gross = zeros(D.T,1);
    benchmark = zeros(D.T,1);
    active = zeros(size(R));

    for j = 1:M
        t = formation(j);
        % j=1 e' l'ingresso, j=2 e' la prima fine mese.
        % Prima di avere L+1 fine mese e 60 rendimenti si resta EW.
        if j >= L+2 && t-1 >= volWindow
            momentum = P(t,:)./P(formation(j-L),:) - 1;
            % R(t-1,:) termina alla chiusura t. R(t,:) e' ancora futuro.
            vol = std(R(t-volWindow:t-1,:),0,1);
            assert(all(vol>0),'Volatilita nulla nella finestra.');
            % Premiamo un momentum elevato rispetto al rischio recente.
            % Annualizzare tutte le volatilita non cambia la classifica.
            score = momentum./vol;
            [~,order] = sort(score,'descend');
            selected = order(1:K);
            % Meta' del capitale divisa tra tutti, meta' tra i primi K.
            % Con K=4 i pesi sono 17.5% per i primi quattro e 5% per gli altri.
            W(j,:) = 0.5*ew;
            W(j,selected) = W(j,selected) + 0.5/K;
        end

        % Una decisione al mese per entrambi. Tra due decisioni si
        % mantengono le quantita e i pesi cambiano con i prezzi.
        w = W(j,:);
        b = ew;
        for i = t:last(j)
            gross(i) = w*R(i,:)';
            benchmark(i) = b*R(i,:)';
            % Ogni asset spiega una parte del rendimento in eccesso lordo.
            active(i,:) = (w-b).*R(i,:);
            % Valore aggiornato di ciascuna posizione diviso per il nuovo
            % valore totale del portafoglio. Nessuno scambio tra due segnali.
            w = w.*(1+R(i,:))/(1+gross(i));
            b = b.*(1+R(i,:))/(1+benchmark(i));
        end
    end
    assert(all(abs(sum(W,2)-1)<1e-10) && all(W>=0 & W<=0.35,'all'));
    assert(max(abs(sum(active,2)-(gross-benchmark)))<1e-10);

    % Convenzione della traccia: differenza tra target consecutivi.
    % Nessun costo iniziale. Il cambio da EW al primo segnale costa.
    turnover = [0; sum(abs(diff(W,1,1)),2)];
    net = gross;
    net(formation) = gross(formation)-costRate*turnover;
    assert(abs(sum(gross-net)-costRate*sum(turnover)) < 1e-10);
    B.returns = [benchmark,gross,net];
    B.weights = W;
    B.formation = formation;
    B.turnover = turnover;
    B.active = active;
end
