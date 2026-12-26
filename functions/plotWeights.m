function plotWeights(names,W,labels,caption)
    %PLOTWEIGHTS Compare portfolio weights as percentages of capital.
    figure('Name',caption);
    bar(100*W,'grouped');
    ylim([0 110*max(W,[],'all')]);  % leave space above capped weights
    ylabel('Portfolio weight (%)'); xlabel('Asset');
    set(gca,'XTick',1:numel(names),'XTickLabel',names,'TickLabelInterpreter','none');
    xtickangle(25);
    legend(labels,'Interpreter','none','Location','northoutside','Orientation','horizontal');
    title(caption,'Interpreter','none'); grid on;
end
