function w = maxDiversificationRule(Sigma,maxWeight,assetNames)
%MAXDIVERSIFICATIONRULE Long-only Maximum Diversification Portfolio (Lesson 3).
% Same reformulation as L3_StudentLab_MDP and Exercise 3: with the asset
% volatilities as proxy mean and RiskFreeRate = 0, the Sharpe score of the
% Portfolio object equals the Diversification Ratio
%       DR(w) = (w'*sigma) / sqrt(w'*Sigma*w),
% so estimateMaxSharpeRatio returns the MDP. Bounds 0 <= w <= maxWeight.
    N = size(Sigma,1);
    assetVol = sqrt(diag(Sigma));
    p = makePortfolio(assetNames,assetVol,Sigma,0);
    p = setBounds(p,zeros(N,1),maxWeight*ones(N,1));
    w = estimateMaxSharpeRatio(p);
end
