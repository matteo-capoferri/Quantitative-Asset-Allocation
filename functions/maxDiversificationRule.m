function [w,p] = maxDiversificationRule(Sigma,maxWeight,assetNames,A,b)
% Lesson 3 - With rf=0 and asset volatilities as proxy returns, the
% Sharpe objective is the diversification ratio. E3 also needs group limits.
    N = size(Sigma,1);
    p = makePortfolio(assetNames,sqrt(diag(Sigma)),Sigma,0);
    p = setBounds(p,zeros(N,1),maxWeight(:).*ones(N,1));
    if nargin >= 4
        p = setInequality(p,A,b);
    end
    w = estimateMaxSharpeRatio(p);
end
