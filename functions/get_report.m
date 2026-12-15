function tab = get_report(labels,W,muRef,SigmaRef,rfAnnual,cutoff)
    %GET_REPORT Evaluate every candidate with ONE reference model.
    % EffectiveHoldings is CAPITAL concentration, not independent risk factors.
    if nargin<6, cutoff=0.01; end
    refReturn=(muRef(:)'*W)';
    refVol=sqrt(max(0,sum(W.*(SigmaRef*W),1)))';
    refSharpe=(refReturn-rfAnnual)./refVol;
    maxWeight=max(W,[],1)';
    HHI=sum(W.^2,1)';
    neff=1./HHI;
    count=sum(W>=cutoff,1)';
    tab=table(labels(:),refReturn,refVol,refSharpe,maxWeight,HHI,neff,count, ...
        'VariableNames',{'Portfolio','RefExpectedReturn','RefVolatility', ...
        'RefExpectedSharpe','MaxWeight','HHI','EffectiveHoldings','PositionsAtLeast1pct'});
    if cutoff~=0.01
        tab.Properties.VariableNames{end}='PositionsAboveCutoff';
    end
    % Weighted stand-alone volatilities divided by portfolio volatility.
    tab.DiversificationRatio = (W' * sqrt(diag(SigmaRef))) ./ refVol;
end
