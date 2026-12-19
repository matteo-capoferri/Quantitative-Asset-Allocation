function out = describeStrategy4(D,S,B,dataDir)
% Concentrazione calcolata sui soli mesi in cui il segnale e' disponibile.
    W = S.weights(S.active,:);
    names = string(D.names(:));
    mapping = readtable(fullfile(dataDir,'Exam_Asset_Mapping.xlsx'),'Sheet','Mapping');
    [found,idx] = ismember(names,string(mapping.Asset));
    assert(all(found) && numel(unique(idx))==D.N);
    groups = string(mapping.Group(idx));
    % Contributi lordi additivi alla media aritmetica annualizzata del
    % periodo completo. Non si possono sommare per ottenere il CAGR.
    contribution = 252*mean(B.contributions,1)';
    assert(abs(sum(contribution)-252*mean(B.gross))<1e-10);
    out.assets = table(names,mean(W,1)',max(W,[],1)',mean(W>1e-8,1)',contribution, ...
        'VariableNames',{'Asset','AvgWeight','MaxWeight','HeldFraction','GrossContribution'});
    labels = unique(groups,'stable');
    exposure = zeros(size(W,1),numel(labels));
    for g = 1:numel(labels)
        exposure(:,g) = sum(W(:,groups==labels(g)),2);
    end
    out.groups = table(labels,mean(exposure,1)',min(exposure,[],1)',max(exposure,[],1)', ...
        'VariableNames',{'Group','Mean','Min','Max'});
    fprintf('Turnover medio mensile %.2f%%, incl. drift %.2f%%, posizioni effettive %.2f\n', ...
        100*mean(B.turnoverTarget(2:end)),100*mean(B.turnover(2:end)),mean(1./sum(W.^2,2)));
    fprintf('Scarto massimo dal budget di rischio, media mensile %.2f punti percentuali\n', ...
        100*mean(S.riskError(S.active)));
end
