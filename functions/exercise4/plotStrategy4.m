function plotStrategy4(D,results,S,B)
% Includere il capitale iniziale nel massimo storico dei portafogli.
    wealth = cumprod([ones(1,size(results.net,2)); 1+results.net],1);
    drawdown = wealth./cummax(wealth,1)-1;
    assert(abs(min(drawdown(:,1))-results.full.MaxDrawdown(1))<1e-10);
    figure('Name','Exercise 4 - Net performance');
    tiledlayout(2,1);
    nexttile; plot(D.priceDates,100*wealth,'LineWidth',1.2); grid on
    ylabel('Wealth (initial = 100)'); legend(results.labels,'Location','northwest');
    nexttile; plot(D.priceDates,100*drawdown); grid on
    ylabel('Drawdown (%)');
    figure('Name','Exercise 4 - Allocation and turnover');
    tiledlayout(2,1);
    nexttile; h = area(S.effectiveDates,100*S.weights,'LineStyle','none'); ylim([0 100]);
    % Una tonalita' per gruppo: azioni, governativi, credito, asset reali.
    colors = [8 48 107; 33 113 181; 107 174 214; 189 215 231; 0 109 44; ...
        116 196 118; 217 72 1; 253 174 107; 84 39 143; 188 189 220]/255;
    for j = 1:numel(h), h(j).FaceColor = colors(j,:); end
    xlim(D.priceDates([1 end]));
    ylabel('Weight (%)'); legend(D.names,'Interpreter','none','Location','eastoutside');
    nexttile; bar(S.effectiveDates,100*B.turnoverTarget); grid on
    xlim(D.priceDates([1 end]));
    ylabel('Turnover (%)');
end
