%% Export the weights workbook and the report figures
% Run after Main, or alone: Main starts if its results are not in memory.
% All files go to output/. The template in data/ stays unchanged.
if ~exist('staticWeightsAll','var') || ~exist('dynamicWeights4','var')
    Main
end
exportRoot = fileparts(mfilename('fullpath'));
addpath(fullfile(exportRoot,'functions'));
outputDir = fullfile(exportRoot,'output');
if ~isfolder(outputDir), mkdir(outputDir); end

exportWeights(fullfile(exportRoot,'data','Weights_Template_Version_C.xlsx'), ...
    fullfile(outputDir,'Group17_Weights.xlsx'),"Group17",staticWeightsAll,dynamicWeights4);
exportFigures(outputDir);
