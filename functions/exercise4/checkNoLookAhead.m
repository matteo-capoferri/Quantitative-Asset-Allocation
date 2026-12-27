function maxError = checkNoLookAhead(D,p,S)
%CHECKNOLOOKAHEAD Verify that every weight uses only past prices.
% Test 1 recomputes each active allocation with separate code. The helper
% receives the prices up to Formation_Date, so later data cannot be used.
% Test 2 replaces all prices after a cutoff with random numbers and runs the
% strategy again. The weights formed up to the cutoff must not change.
    assert(all(S.effectiveDates > S.formationDates),'Weights must start after formation.');
    [found,row] = ismember(S.effectiveDates,D.priceDates);
    assert(all(found) && isequal(D.priceDates(row-1),S.formationDates), ...
        'Weights must start on the first trading day after formation.');

    active = find(S.active)';
    errors = zeros(numel(active),1);
    for k = 1:numel(active)
        j = active(k);
        past = D.priceDates <= S.formationDates(j);
        w = weightsFromPast(D.priceDates(past),D.prices(past,:),p);
        errors(k) = max(abs(w' - S.weights(j,:)));
    end
    maxError = max(errors);
    assert(maxError < 1e-6,'Recomputed weights differ: %.2e.',maxError);

    previousRng = rng;
    restore = onCleanup(@() rng(previousRng));
    rng(2026,'twister');
    cutoffs = active(round(numel(active)*[1/3 2/3]));
    for j = cutoffs
        fake = D;
        future = fake.priceDates > S.formationDates(j);
        noise = exp(cumsum(0.02*randn(nnz(future),D.N),1));
        fake.prices(future,:) = fake.prices(find(future,1)-1,:).*noise;
        fake.R = fake.prices(2:end,:)./fake.prices(1:end-1,:) - 1;
        T = monthlySchedule(fake,p,"MomentumERC");
        assert(isequal(T.weights(1:j,:),S.weights(1:j,:)),'Future prices change past weights.');
        assert(~isequal(T.weights(j+1:end,:),S.weights(j+1:end,:)),'The test has no effect.');
    end
    fprintf(['No look-ahead: %d allocations recomputed, largest difference %.1e. ' ...
        'Random future prices leave past weights unchanged (%d cutoffs).\n'], ...
        numel(active),maxError,numel(cutoffs));
end

function w = weightsFromPast(dates,prices,p)
% The last row is the formation date. Rebuild signal, risk and weights.
    lastOfMonth = [find(month(dates(2:end)) ~= month(dates(1:end-1))); numel(dates)];
    signal = prices(lastOfMonth(end-p.skipMonths),:)./prices(lastOfMonth(end-p.lookbackMonths),:) - 1;
    [~,order] = sort(signal,'descend');
    keep = sort(order(1:p.K));

    window = prices(end-p.volWindow:end,keep);
    returns = diff(window)./window(1:end-1,:);
    sigma = std(returns)';
    C = corrcoef(returns);
    C = p.shrinkage*eye(p.K) + (1-p.shrinkage)*C;
    V = 252*(sigma*sigma').*C;

    % Gauss-Newton residuals instead of the scalar objective used in Exercise 4.
    gap = @(x) x.*(V*x)/(x'*V*x) - 1/p.K;
    options = optimoptions('lsqnonlin','Algorithm','interior-point','Display','off', ...
        'FunctionTolerance',1e-14,'OptimalityTolerance',1e-12,'StepTolerance',1e-13, ...
        'ConstraintTolerance',1e-12,'MaxIterations',2000,'MaxFunctionEvaluations',1e5);
    % The problem has local minima. Start from equal weights and from a capped
    % position in each asset, independently of the weights being checked.
    rest = (1-p.maxWeight)/(p.K-1);
    starts = [ones(p.K,1)/p.K, rest+(p.maxWeight-rest)*eye(p.K)];
    best = Inf;
    for i = 1:size(starts,2)
        [y,value] = lsqnonlin(gap,starts(:,i),zeros(p.K,1),p.maxWeight*ones(p.K,1), ...
            [],[],ones(1,p.K),1,[],options);
        if value < best
            best = value;
            x = y;
        end
    end
    w = zeros(size(prices,2),1);
    w(keep) = x;
end
