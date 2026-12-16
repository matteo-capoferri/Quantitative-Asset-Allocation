function [A,b,ub] = mandate1b(equity,gov,realAssets,assetNames)
%MANDATE1B Same constraints for 1b, every bootstrap sample and the 2c benchmark.
% In A*w <= b a minimum allocation g*w >= L becomes -g*w <= -L.
    A = [-equity; equity; -gov; -realAssets; realAssets];
    b = [-0.30; 0.55; -0.20; -0.10; 0.30];

    ub = 0.25 * ones(numel(assetNames),1);
    creditB = assetNames == "Credit_B";
    assert(nnz(creditB) == 1,'Expected one Credit_B in the price data.');
    ub(creditB) = 0.15;
end
