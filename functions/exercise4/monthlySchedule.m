function S = monthlySchedule(D,p,method)
% Una riga di pesi per ogni mese. Il primo investimento usa pesi uniformi.
% La data finale del campione non genera pesi finche' manca il giorno dopo.
    dates = D.priceDates;
    monthEnd = find(diff(dateshift(dates,'start','month')) > days(0));
    formation = [1; monthEnd];
    M = numel(formation);
    N = D.N;
    W = ones(M,N)/N;
    active = false(M,1);
    riskError = nan(M,1);
    topWeights = W;

    for j = 2:M
        t = formation(j);
        % j=2 e' la prima fine mese. Nel periodo iniziale torniamo a EW
        % ogni mese, anche se il mercato ha fatto variare i pesi detenuti.
        if j-1 <= p.lookbackMonths || t-1 < p.volWindow
            continue
        end
        active(j) = true;
        % R(t-1,:) termina alla chiusura t. R(t,:) e' ancora sconosciuto.
        Sigma = cov(D.R(t-p.volWindow:t-1,:));
        % Estensione dello shrinkage della Lesson 2 alla covarianza.
        % Il target diagonale mantiene le volatilita dei singoli asset.
        % Usiamo la stessa stima per ERC e MDP per confrontarli alla pari.
        Sigma = (1-p.shrinkage)*Sigma + p.shrinkage*diag(diag(Sigma));
        prev = W(j-1,:)';

        switch method
            case "MomentumERC"
                % Lesson 5: escludere l'ultimo mese dal solo momentum.
                startIdx = formation(j-p.lookbackMonths);
                endIdx = formation(j-p.skipMonths);
                trend = D.prices(endIdx,:)./D.prices(startIdx,:) - 1;
                [w,keep] = momentumRiskParityRule(Sigma,trend,prev,p.K,p.maxWeight);

                % Stessa selezione, ma pesi uniformi per isolare l'effetto ERC.
                topWeights(j,:) = 0;
                topWeights(j,keep) = 1/p.K;
                % Con il cap al 35% non sempre si raggiunge 1/K di rischio.
                share = w.*(Sigma*w)/(w'*Sigma*w);
                riskError(j) = max(abs(share(keep)-1/p.K));
            case "RiskParity"
                ew = ones(N,1)/N;
                w = equalRiskWeights(Sigma,p.maxWeight,[prev,ew]);
            case "MDP"
                w = maxDiversificationRule(Sigma,p.maxWeight,string(D.names(:)));
            otherwise
                error('Metodo di allocazione sconosciuto.');
        end
        W(j,:) = w';
    end

    assert(all(abs(sum(W,2)-1)<1e-9) && all(W>=0 & W<=p.maxWeight+1e-9,'all'));
    S.formationDates = dates(formation);
    S.effectiveDates = dates(formation+1);
    S.weights = W;
    S.topWeights = topWeights;
    S.active = active;
    S.riskError = riskError;
end

function [w,keep] = momentumRiskParityRule(Sigma,trend,wPrev,K,maxWeight)
%MOMENTUMRISKPARITYRULE Relative momentum selection + equal risk contribution.
% Keep the K assets with the highest 12-1 trend (Lesson 1 momentum ranking),
% then give them equal risk contributions with 0 <= w <= maxWeight
% (Lesson 5 risk budgeting). The other assets get zero weight.
% Without a cash asset the rule is always fully invested: it ranks assets
% against each other instead of switching the market exposure off.
    N = numel(trend);
    [~,order] = sort(trend,'descend');
    keep = sort(order(1:K));
    Sk = Sigma(keep,keep);
    vol = sqrt(diag(Sk));
    assert(all(vol>0),'Volatilita nulla tra gli asset selezionati.');
    prevK = wPrev(keep);
    if sum(prevK) <= 0
        prevK = ones(K,1);
    end
    starts = [prevK/sum(prevK), (1./vol)/sum(1./vol), ones(K,1)/K];
    wk = equalRiskWeights(Sk,maxWeight,starts);
    w = zeros(N,1);
    w(keep) = wk;
end
