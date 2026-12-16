function risk = tailRiskTable(ids,R,W,periodsPerYear)
%TAILRISKTABLE One-day losses in decimals. Only volatility is annualised.
% Lesson 6 uses historical quantiles and a fractional observation for ES.
    losses = -R*W;
    sortedLosses = sort(losses,1,'descend');
    alpha = [0.95; 0.99];
    histVaR = quantile(losses,alpha,1);
    histES = zeros(2,size(W,2));
    for k = 1:numel(alpha)
        % At 95% with 2350 returns the tail contains 117.5 observations.
        tailCount = (1-alpha(k))*size(R,1);
        nFull = floor(tailCount);
        fraction = tailCount - nFull;
        tailSum = sum(sortedLosses(1:nFull,:),1);
        histES(k,:) = (tailSum + fraction*sortedLosses(nFull+1,:))/tailCount;
    end

    % Rows correspond to confidence levels, columns to portfolios.
    muP = mean(R,1)*W;
    sigmaP = sqrt(sum(W.*(cov(R)*W),1));
    z = norminv(alpha);
    gaussVaR = -muP + z*sigmaP;
    gaussES = -muP + (normpdf(z)./(1-alpha))*sigmaP;

    risk = table(ids(:),sqrt(periodsPerYear)*sigmaP', ...
        histVaR(1,:)',histES(1,:)',histVaR(2,:)',histES(2,:)', ...
        gaussVaR(1,:)',gaussES(1,:)',gaussVaR(2,:)',gaussES(2,:)', ...
        'VariableNames',{'Portfolio','AnnVol','HistVaR95','HistES95', ...
        'HistVaR99','HistES99','GaussVaR95','GaussES95','GaussVaR99','GaussES99'});
end
