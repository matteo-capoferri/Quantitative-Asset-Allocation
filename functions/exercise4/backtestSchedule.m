function B = backtestSchedule(retDates,R,effectiveDates,W,costRate)
%BACKTESTSCHEDULE Daily gross and net returns of a rebalancing schedule.
% From each Effective_From date the target weights are bought and then left
% to drift with returns (no trading inside the month). On every later
% Effective_From date the portfolio trades back to the new target.
%   turnover(m)       = sum|w_target(m) - w_held before trading|  (traded amount)
%   turnoverTarget(m) = sum|w_target(m) - w_target(m-1)|          (exam formula)
% The cost charged on the rebalancing day is costRate * turnoverTarget,
% following the exam convention; the initial entry is free.
% retDates(k) is the date on which return R(k,:) ends.
    retDates = retDates(:);
    effectiveDates = effectiveDates(:);
    [found,loc] = ismember(effectiveDates,retDates);
    assert(all(found) && all(diff(loc) > 0),'Effective dates must be increasing return dates.');
    T = numel(retDates);
    M = size(W,1);
    assert(loc(1)==1 && M==numel(loc) && size(R,1)==T && size(W,2)==size(R,2));

    gross = nan(T,1);
    contributions = zeros(size(R));
    turnover = zeros(M,1);
    turnoverTarget = zeros(M,1);
    held = [];
    for m = 1:M
        target = W(m,:);
        if m > 1
            turnover(m) = sum(abs(target - held));
            turnoverTarget(m) = sum(abs(target - W(m-1,:)));
        end
        held = target;
        if m < M
            lastDay = loc(m+1) - 1;
        else
            lastDay = T;
        end
        for t = loc(m):lastDay
            contributions(t,:) = held .* R(t,:);
            gross(t) = sum(contributions(t,:));
            held = held .* (1 + R(t,:));
            held = held / sum(held);
        end
    end

    cost = zeros(T,1);
    cost(loc(2:end)) = costRate * turnoverTarget(2:end);
    net = gross - cost;

    assert(all(isfinite(net)) && cost(1)==0 && abs(sum(cost)-costRate*sum(turnoverTarget))<1e-10);
    B.dates = retDates;
    B.gross = gross;
    B.net = net;
    B.cost = cost;
    B.contributions = contributions;
    B.turnover = turnover;
    B.turnoverTarget = turnoverTarget;
end
