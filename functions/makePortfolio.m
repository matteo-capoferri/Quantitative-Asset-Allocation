function p = makePortfolio(assetNames,mu,Sigma,rf)
%MAKEPORTFOLIO Common setup from Lessons 2 and 4, with annual inputs.
% Apply the exercise-specific bounds and group limits in the calling script.
    p = Portfolio('AssetList',cellstr(assetNames),'RiskFreeRate',rf);
    p = setAssetMoments(p,mu,Sigma);
    p = setDefaultConstraints(p);  % fully invested and long-only

    qopts = optimoptions('quadprog','Display','off', ...
        'ConstraintTolerance',1e-9,'OptimalityTolerance',1e-10,'MaxIterations',1000);
    p = setSolver(p,'quadprog',qopts);
end
