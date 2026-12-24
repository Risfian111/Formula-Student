function root = F1_V14R2C_setup(root)
% Add only first-level V14 workstream folders; never recurse into backups.
% No SLX, configuration, or source file is modified.
if nargin < 1 || isempty(root)
    root = fileparts(fileparts(mfilename('fullpath')));
end
root = char(root);
assert(isfolder(root) && isfolder(fullfile(root,'04_Results')), ...
    'F1V14R2C:Root', 'Expected extracted F1_V14_Multibody_Engineering_R2025b project root.');
listing = dir(root);
for k = 1:numel(listing)
    if listing(k).isdir && ~isempty(regexp(listing(k).name,'^\d\d_','once')) ...
            && ~strcmp(listing(k).name,'04_Results')
        addpath(fullfile(root,listing(k).name),'-begin');
    end
end
fprintf('[R2C] Added first-level V14 folders only (no recursive backup paths).\n');
assert(exist('F1_V14R2B_preflight','file')==2, ...
    'F1V14R2C:MissingR2B','R2B preflight not found; extract full V14 project.');
end
