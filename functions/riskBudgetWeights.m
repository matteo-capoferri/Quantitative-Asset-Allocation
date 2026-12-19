function [w,budgetError] = riskBudgetWeights(Sigma,budget,ub,starts)
%RISKBUDGETWEIGHTS Lesson 5 risk budgeting with long-only bounds.
% Minimise sum((RRC(w)-b).^2) subject to sum(w) = 1 and 0 <= w <= ub.
% RRC is scale-invariant, so Sigma may be daily or annual.
% starts: N-by-K matrix of starting points; the best converged one is kept.
    N = size(Sigma,1);
    budget = budget(:) / sum(budget);
    ub = ub(:) .* ones(N,1);
    rrc = @(w) (w .* (Sigma*w)) / (w' * Sigma * w);
    objective = @(w) sum((rrc(w) - budget).^2);
    options = optimoptions('fmincon','Algorithm','sqp','Display','off', ...
        'ConstraintTolerance',1e-10,'OptimalityTolerance',1e-10, ...
        'StepTolerance',1e-12,'MaxIterations',2000);

    budgetError = Inf;
    w = [];
    for j = 1:size(starts,2)
        x0 = max(starts(:,j),0);
        x0 = x0 / sum(x0);
        [x,value,flag] = fmincon(objective,x0,[],[],ones(1,N),1, ...
            zeros(N,1),ub,[],options);
        if flag > 0 && value < budgetError
            budgetError = value;
            w = x;
        end
    end
    assert(~isempty(w),'Risk budgeting did not converge from any start.');

    % Remove solver noise of order 1e-12 so the weights are exactly feasible.
    w = min(max(w,0),ub);
    w = w / sum(w);
    assert(all(w <= ub + 1e-8),'Risk-budget weights exceed the upper bound.');
end
