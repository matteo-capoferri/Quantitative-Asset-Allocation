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
    nexttile; area(S.effectiveDates,100*S.weights); ylim([0 100]);
    ylabel('Weight (%)'); legend(D.names,'Interpreter','none','Location','eastoutside');
    nexttile; bar(S.effectiveDates,100*B.turnoverTarget); grid on
    ylabel('Turnover (%)');
end
