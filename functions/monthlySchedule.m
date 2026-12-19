function S = monthlySchedule(dates,prices,params,rule)
%MONTHLYSCHEDULE Monthly decision dates and target weights for Exercise 4.
% At each month end (Formation_Date = last trading day of the month) the
% rule receives only information available on that day:
%   Sigma - covariance of the last params.volWindow daily returns;
%   trend - month-end price return from m-lookbackMonths to m-skipMonths;
%   wPrev - previous target weights (used as a starting point only).
% rule(Sigma,trend,wPrev) returns an N-by-1 weight vector.
% Weights become effective on the next trading day (Effective_From).
% Before enough history exists the portfolio holds Equal Weight
% (formed on the first price date, effective on the second).
    dates = dates(:);
    [T,N] = size(prices);
    ret = prices(2:end,:) ./ prices(1:end-1,:) - 1;   % ret(k) ends on dates(k+1)

    % Last available trading day of every calendar month in the data.
    [~,~,monthId] = unique(dateshift(dates,'start','month'));
    monthEnd = accumarray(monthId,(1:T)',[],@max);
    M = numel(monthEnd);

    formation = dates(1);
    effective = dates(2);
    W = ones(1,N)/N;
    trends = nan(1,N);

    wPrev = ones(N,1)/N;
    for m = 1:M
        idx = monthEnd(m);
        if m <= params.lookbackMonths || idx >= T || idx-1 < params.volWindow
            continue   % not enough history, or no next trading day in the data
        end
        trend = prices(monthEnd(m-params.skipMonths),:) ./ ...
                prices(monthEnd(m-params.lookbackMonths),:) - 1;
        Sigma = cov(ret(idx-params.volWindow:idx-1,:));
        Sigma = (Sigma + Sigma')/2;

        w = rule(Sigma,trend(:),wPrev);
        w = max(w(:),0);
        w = w / sum(w);

        formation(end+1,1) = dates(idx);   %#ok<AGROW>
        effective(end+1,1) = dates(idx+1); %#ok<AGROW>
        W(end+1,:) = w';                   %#ok<AGROW>
        trends(end+1,:) = trend;           %#ok<AGROW>
        wPrev = w;
    end

    assert(all(effective > formation),'Effective_From must follow Formation_Date.');
    assert(all(abs(sum(W,2)-1) < 1e-9) && all(W(:) >= 0) && ...
        all(W(:) <= params.maxWeight + 1e-8),'Invalid Exercise 4 weights.');

    S.formationDates = formation;
    S.effectiveDates = effective;
    S.weights = W;
    S.trends = trends;
end
