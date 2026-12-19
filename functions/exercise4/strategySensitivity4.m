function result = strategySensitivity4(D,p,S,B)
% Una modifica per volta. Nessuna variante sostituisce i pesi da consegnare.
    K = p.K;
    L = p.lookbackMonths;
    V = p.volWindow;
    a = p.shrinkage;
    % Colonne: asset, mesi, giorni di covarianza, shrinkage.
    cases = [K L V a; K L 252 0; K L 252 a; K L V 0; K L V 0.4; K L V 0.6;
             K-1 L V a; K+1 L V a; K L-1 V a; K L+1 V a; K L 105 a; K L 147 a];
    labels = ["Base";"Original 252";"Cov 252";"No shrinkage";"Shrink 40%";"Shrink 60%";
              "Top 4";"Top 6";"11-1";"13-1";"Cov 105";"Cov 147";"20 bps";"Drift cost"];
    returns = zeros(D.T,numel(labels));
    returns(:,1) = B.net;
    for j = 2:size(cases,1)
        q = p;
        q.K = cases(j,1);
        q.lookbackMonths = cases(j,2);
        q.volWindow = cases(j,3);
        q.shrinkage = cases(j,4);
        alt = monthlySchedule(D,q,"MomentumERC");
        test = backtestSchedule(D.retDates,D.R,alt.effectiveDates,alt.weights,q.costRate);
        returns(:,j) = test.net;
    end
    % Stress sui costi: raddoppiare la tariffa oppure contabilizzare anche
    % lo scostamento dei pesi dovuto ai prezzi tra due ribilanciamenti.
    returns(:,end-1) = B.gross-2*B.cost;
    returns(:,end) = B.gross;
    [found,loc] = ismember(S.effectiveDates,D.retDates);
    assert(all(found));
    returns(loc,end) = B.gross(loc)-p.costRate*B.turnover;
    result = performanceTable(labels,returns,252,0);
    recent = performanceTable(labels,returns(year(D.retDates)>=2020,:),252,0);
    result.Sharpe2020_23 = recent.Sharpe;
end
