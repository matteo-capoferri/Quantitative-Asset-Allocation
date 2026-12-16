function F = computeFrontier(p,nPoints)
%COMPUTEFRONTIER Lesson 2 uses the same Portfolio object for risk and return.
% The first column is the GMV. The last maximises expected return.
    F.weights = estimateFrontier(p,nPoints);
    [F.volatility,F.expectedReturn] = estimatePortMoments(p,F.weights);

    assert(all(checkFeasibility(p,F.weights)), 'Infeasible frontier portfolio.');
    assert(all(diff(F.expectedReturn) >= -1e-7) && all(diff(F.volatility) >= -1e-7), ...
        'Unexpected ordering of the efficient frontier.');
end
