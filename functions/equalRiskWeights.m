function [w,loss,objective] = equalRiskWeights(Sigma,ub,starts,A,b)
% Lesson 5 - Minimise deviations from equal relative risk contributions.
% Exercise 3 supplies group limits. Exercise 4 only needs individual caps.
    if nargin < 4
        A = [];
        b = [];
    end
    N = size(Sigma,1);
    lb = zeros(N,1);
    ub = ub(:).*ones(N,1);
    rrc = @(x) (x .* (Sigma*x)) / (x' * Sigma * x);
    objective = @(x) sum((rrc(x)-1/N).^2);
    options = optimoptions('fmincon','Algorithm','sqp','Display','off', ...
        'ConstraintTolerance',1e-10,'OptimalityTolerance',1e-10, ...
        'StepTolerance',1e-12,'MaxIterations',2000);

    % The objective is nonconvex. Keep the best feasible converged solution.
    loss = Inf;
    w = [];
    for j = 1:size(starts,2)
        [x,value,flag] = fmincon(objective,starts(:,j),A,b,ones(1,N),1, ...
            lb,ub,[],options);
        if flag <= 0 || value >= loss
            continue
        end
        feasible = abs(sum(x)-1)<1e-8 && all(x>=lb-1e-8 & x<=ub+1e-8);
        if feasible && (isempty(A) || all(A*x<=b+1e-8))
            loss = value;
            w = x;
        end
    end
    assert(~isempty(w),'No feasible ERC solution converged.');

    % Remove numerical noise at the bounds. Assign the rounding residual
    % to an interior position and check the mandate again.
    w = min(max(w,lb),ub);
    [~,i] = max(min(w,ub-w));
    w(i) = w(i) + (1-sum(w));
    assert(all(w>=lb & w<=ub) && (isempty(A) || all(A*w<=b+1e-8)));
    loss = objective(w);
end
