function F = computeFrontier(mu, Sigma, A, b, lb, ub, nPoints)
%COMPUTEFRONTIER Trace the efficient branch from GMV to maximum return.
% Each column of F.weights is a fully invested portfolio at one target.

    mu = mu(:);
    n = numel(mu);
    one = ones(1,n);
    H = 2*Sigma;                 % quadprog minimises 0.5*w'*H*w
    f = zeros(n,1);
    opts = optimoptions('quadprog','Display','off', ...
        'OptimalityTolerance',1e-10,'ConstraintTolerance',1e-10);

    % GMV has no return target. Below its return the portfolios would be
    % dominated by the GMV itself, so that part of the curve is omitted.
    [wGMV,~,flag] = quadprog(H,f,A,b,one,1,lb,ub,[],opts);
    assert(flag > 0,'GMV optimisation failed (exitflag %d).',flag);
    [wMax,~,flag] = linprog(-mu,A,b,one,1,lb,ub, ...
        optimoptions('linprog','Display','none'));
    assert(flag > 0,'Maximum return optimisation failed (exitflag %d).',flag);

    target = linspace(mu'*wGMV,mu'*wMax,nPoints)';
    W = zeros(n,nPoints);
    W(:,1) = wGMV;
    % A convex combination of the endpoints is feasible at each target.
    % It gives the active-set solver a starting point even at the upper
    % endpoint, where several weights hit their bounds simultaneously.
    opts = optimoptions('quadprog','Algorithm','active-set','Display','off', ...
        'OptimalityTolerance',1e-10,'ConstraintTolerance',1e-10);
    for j = 2:nPoints
        alpha = (j-1)/(nPoints-1);
        w0 = (1-alpha)*wGMV + alpha*wMax;
        [w,~,flag] = quadprog(H,f,A,b,[one; mu'],[1; target(j)], ...
            lb,ub,w0,opts);
        assert(flag > 0,'Frontier failed at target %d (exitflag %d).',j,flag);
        W(:,j) = w;
    end

    tol = 1e-7;
    assert(all(isfinite(W(:))) && all(abs(sum(W,1)-1) <= tol) && ...
        all(W >= lb(:)-tol & W <= ub(:)+tol,'all') && ...
        (isempty(A) || all(A*W <= b(:)+tol,'all')) && ...
        all(abs(W'*mu-target) <= tol),'Invalid portfolio on the frontier.');
    F.weights = W;
    F.expectedReturn = W'*mu;
    F.volatility = sqrt(sum(W.*(Sigma*W),1))';
    assert(all(diff(F.volatility) >= -tol),'Volatility decreases above the GMV.');
end
