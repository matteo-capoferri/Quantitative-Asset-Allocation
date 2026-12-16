function rows = staticWeightRows(dataDir,exercise,ids,assetNames,W)
%STATICWEIGHTROWS Match each template row to one asset and one portfolio.
% The workbook stays unchanged, including the group ID and other exercises.
    template = readtable(fullfile(dataDir,'Weights_Template_Version_C.xlsx'), ...
        'Sheet','STATIC_WEIGHTS','TextType','string');
    rows = template(template.Exercise == exercise,:);

    [okP,p] = ismember(string(rows.Portfolio_ID),ids);
    [okA,i] = ismember(string(rows.Asset),assetNames);
    assert(all(okP & okA) && height(rows) == numel(W), ...
        'Unexpected Exercise %d rows in the template.',exercise);
    entries = sub2ind(size(W),i,p);
    assert(numel(unique(entries)) == numel(W),'Duplicate asset/portfolio pair.');
    rows.Weight = W(entries);
end
