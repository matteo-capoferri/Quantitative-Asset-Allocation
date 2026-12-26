function exportFigures(outputDir)
%EXPORTFIGURES Save every open "Exercise ..." figure as a 300 dpi PNG.
% White background and a common size keep the report figures consistent.
    figures = findobj(groot,'Type','figure','-regexp','Name','^Exercise \d');
    for f = figures'
        set(f,'Units','centimeters','Position',[2 2 20 12],'Color','w');
        drawnow;
        name = regexprep(f.Name,'[^A-Za-z0-9]+','_');
        exportgraphics(f,fullfile(outputDir,[name '.png']),'Resolution',300);
    end
    fprintf('Saved %d figures in %s.\n',numel(figures),outputDir);
end
