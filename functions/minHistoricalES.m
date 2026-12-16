function [w,es] = minHistoricalES(R,alpha,A,b,lb,ub)
%MINHISTORICALES Rockafellar-Uryasev linear program from Lesson 6.
% Variables are [weights; loss threshold eta; scenario excess losses u].
    [T,N] = size(R);
    f = [zeros(N,1); 1; ones(T,1)/((1-alpha)*T)];

    % For each day, u(t) >= -R(t,:)*w - eta. The identity is sparse so
    % adding one variable per day does not require a dense T-by-T matrix.
    scenarios = [-sparse(R), -ones(T,1), -speye(T)];
    % Group limits act only on w. Enforce them inside the LP.
    mandate = [A, sparse(size(A,1),1+T)];
    Aeq = [ones(1,N), zeros(1,1+T)];
    lower = [lb; -Inf; zeros(T,1)];
    upper = [ub;  Inf; inf(T,1)];

    options = optimoptions('linprog','Display','none','ConstraintTolerance',1e-9);
    [x,es,flag] = linprog(f,[scenarios; mandate],[zeros(T,1); b], ...
        Aeq,1,lower,upper,options);
    assert(flag > 0,'Minimum ES failed (exitflag %d).',flag);
    w = x(1:N);
    assert(max(scenarios*x) < 1e-7,'Minimum ES scenario constraints violated.');
end
