function w = momentumRiskParityRule(Sigma,trend,wPrev,K,maxWeight)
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
    prevK = wPrev(keep);
    if sum(prevK) <= 0
        prevK = ones(K,1);
    end
    starts = [prevK/sum(prevK), (1./vol)/sum(1./vol), ones(K,1)/K];
    wk = riskBudgetWeights(Sk,ones(K,1)/K,maxWeight,starts);
    w = zeros(N,1);
    w(keep) = wk;
end
