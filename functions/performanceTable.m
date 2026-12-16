function result = performanceTable(ids,returns,periodsPerYear,rf)
%PERFORMANCETABLE Compute realised metrics for each column of daily returns.
% Reported Sharpe uses CAGR, whereas the optimisation uses model means.
    rows = cell(numel(ids),1);
    for j = 1:numel(ids)
        rows{j} = computePerformanceMetrics(returns(:,j),periodsPerYear,rf);
    end
    result = [table(ids(:),'VariableNames',{'Portfolio'}), vertcat(rows{:})];
    result = renamevars(result,'AnnReturn','CAGR');
end
