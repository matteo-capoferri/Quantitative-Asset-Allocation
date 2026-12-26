function exportWeights(templateFile,outputFile,groupID,staticRows,dynamicRows)
%EXPORTWEIGHTS Fill a copy of the official template with values only.
% The supplied template is never modified. For the hidden period, pass
% [dynamicWeights4; dynamicWeightsOOS] as dynamicRows.
    groupID = string(groupID);
    staticRows.Group_ID = repmat(groupID,height(staticRows),1);
    dynamicRows.Group_ID = repmat(groupID,height(dynamicRows),1);
    checkRows(staticRows,"Portfolio_ID");
    checkRows(dynamicRows,"Effective_From");
    assert(all(dynamicRows.Effective_From > dynamicRows.Formation_Date) && ...
        all(dynamicRows.Weight <= 0.35+1e-9),'Invalid dynamic dates or weights.');

    % The static rows must keep the order and the names of the template.
    template = readtable(templateFile,'Sheet','STATIC_WEIGHTS','TextType','string');
    keys = {'Version','Exercise','Portfolio_ID','Asset'};
    assert(isequal(string(template{:,keys(3:4)}),string(staticRows{:,keys(3:4)})) && ...
        isequal(template.Exercise,staticRows.Exercise),'Static rows differ from the template.');

    copyfile(templateFile,outputFile,'f');
    fileattrib(outputFile,'+w');
    info = table(groupID,"C","Dynamic","Monthly");
    put = @(data,sheet) writetable(data,outputFile,'Sheet',sheet,'Range','A2', ...
        'WriteVariableNames',false,'AutoFitWidth',false);
    put(info,'INFO');
    put(staticRows,'STATIC_WEIGHTS');
    put(dynamicRows,'DYNAMIC_WEIGHTS');

    repairMetadata(outputFile);

    % Read the file back: the saved weights must equal the computed ones.
    savedStatic = readtable(outputFile,'Sheet','STATIC_WEIGHTS','TextType','string');
    savedDynamic = readtable(outputFile,'Sheet','DYNAMIC_WEIGHTS','TextType','string');
    assert(height(savedStatic)==height(staticRows) && height(savedDynamic)==height(dynamicRows));
    assert(max(abs(savedStatic.Weight-staticRows.Weight)) < 1e-12 && ...
        max(abs(savedDynamic.Weight-dynamicRows.Weight)) < 1e-12,'Weights changed on saving.');
    assert(isequal(dateshift(savedDynamic.Effective_From,'start','day'),dynamicRows.Effective_From) && ...
        isequal(dateshift(savedDynamic.Formation_Date,'start','day'),dynamicRows.Formation_Date), ...
        'Dates changed on saving.');
    fprintf('Saved %s: %d static and %d dynamic rows.\n',outputFile, ...
        height(staticRows),height(dynamicRows));
end

function checkRows(rows,key)
% Each portfolio or date contains the ten assets once and sums to one.
    g = findgroups(rows.(key));
    assert(all(isfinite(rows.Weight)) && all(rows.Weight >= -1e-9),'Invalid weights.');
    assert(all(abs(splitapply(@sum,rows.Weight,g)-1) < 1e-7),'Weights must sum to one.');
    assert(all(splitapply(@numel,rows.Weight,g) == 10) && ...
        height(unique(rows(:,{char(key),'Asset'}))) == height(rows),'Missing or duplicate assets.');
end

function repairMetadata(file)
% writetable saves a blank xsi namespace in docProps/core.xml. Excel accepts
% it, but strict readers such as openpyxl and pandas cannot open the file.
% New date cells also lose the dd-mmm-yyyy format of the template.
    folder = tempname;
    mkdir(folder);
    cleaner = onCleanup(@() rmdir(folder,'s'));
    unzip(file,folder);
    core = fullfile(folder,'docProps','core.xml');
    replaceText(core,'xmlns:xsi=" "','xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"');
    styles = fullfile(folder,'xl','styles.xml');
    id = regexp(fileread(styles),'numFmtId="(\d+)" formatCode="dd-mmm-yyyy"','tokens','once');
    if ~isempty(id)
        replaceText(styles,'numFmtId="22"',['numFmtId="' id{1} '"']);
    end
    parts = dir(fullfile(folder,'**','*'));
    parts = parts(~[parts.isdir]);
    names = erase(fullfile({parts.folder},{parts.name}),[folder filesep]);
    archive = [tempname '.zip'];
    zip(archive,names,folder);
    movefile(archive,file,'f');
end

function replaceText(file,old,new)
    text = strrep(fileread(file,'Encoding','UTF-8'),old,new);
    fid = fopen(file,'w','n','UTF-8');
    fwrite(fid,text,'char');
    fclose(fid);
end
