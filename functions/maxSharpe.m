function w = maxSharpe(mu, Sigma, rf, A, b, lb, ub)
%MAXSHARPE Fully invested, long-only portfolio with the largest model Sharpe.
% Inputs use the same time unit. A*w <= b and lb <= w <= ub constrain
% the ORIGINAL weights. A positive expected excess return must be feasible.

    excess = mu(:) - rf;
    n = numel(excess);
    one = ones(1,n);

    % With y = w/(excess'*w), excess'*y = 1 and sum(y) = 1/(excess'*w).
    % Thus y'*Sigma*y is the inverse squared Sharpe ratio. The budget
    % constraint is recovered by normalising y AFTER solving the QP.
    % Every bound must scale with sum(y), including single-asset caps.
    G = [eye(n) - ub(:)*one; lb(:)*one - eye(n)];
    if ~isempty(A)
        G = [G; A - b(:)*one];
    end

    opts = optimoptions('quadprog','Display','off', ...
        'OptimalityTolerance',1e-10,'ConstraintTolerance',1e-10);
    [y,~,flag] = quadprog(2*Sigma,zeros(n,1),G,zeros(size(G,1),1), ...
        excess',1,[],[],[],opts);
    if flag <= 0 || any(~isfinite(y)) || sum(y) <= 0
        error('maxSharpe:SolverFailure', ...
            'QP failed (exitflag %d). Check feasibility and positive excess return.',flag);
    end

    w = y/sum(y);
    % Remove only round-off at zero. Never repair an infeasible portfolio
    % by clipping its weights, which could break the group constraints.
    w(abs(w) < 1e-10) = 0;
    w = w/sum(w);
    tol = 1e-7;
    assert(all(w >= lb(:)-tol & w <= ub(:)+tol) && ...
        (isempty(A) || all(A*w <= b(:)+tol)) && excess'*w > 0, ...
        'Maximum Sharpe solution violates the original mandate.');
end
