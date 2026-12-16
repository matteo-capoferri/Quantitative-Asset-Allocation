function [muBL, SigmaBL, Omega] = blackLitterman(prior, Sigma, tau, P, Q, c)
%BLACKLITTERMAN Annual posterior excess returns and predictive covariance.
% Each row of P describes a view. Q holds the targets in the same order.
% A smaller c(k) means less uncertainty about view k.

    % Lesson 4, with one uncertainty multiplier per view for Version C.
    viewVariance = diag(P * Sigma * P');
    Omega = tau * diag(c(:) .* viewVariance);

    % Update the prior by the gap between each target and its implied value.
    priorMeanCov = tau * Sigma;
    middle = P * priorMeanCov * P' + Omega;
    innovation = Q - P * prior;
    muBL = prior + priorMeanCov * P' * (middle \ innovation);

    % Future returns include both market risk and uncertainty in the mean.
    M = priorMeanCov - priorMeanCov * P' * (middle \ (P * priorMeanCov));
    SigmaBL = Sigma + M;
    SigmaBL = (SigmaBL + SigmaBL') / 2;  % remove numerical asymmetry
end
