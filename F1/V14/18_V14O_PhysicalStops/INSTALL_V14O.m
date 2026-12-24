function root=INSTALL_V14O(root)
% Install V14O without touching accepted V14M / V14N .slx files.
if nargin<1 || isempty(root)
    root=uigetdir(pwd,'Select main F1 V14 project directory with 04_Results');
    if isequal(root,0),error('V14O:Canceled','No project root selected.');end
end
root=char(root);
assert(isfolder(fullfile(root,'04_Results')),'Invalid F1 project root.');
assert(isfile(fullfile(root,'04_Results','F1_V14M_ALL_StaticCalibrated.slx')), ...
    'Missing calibrated V14M model.');
assert(isfile(fullfile(root,'04_Results','F1_V14N_Report.mat')), ...
    'Missing V14N Report.mat (run V14N first).');
source=fileparts(mfilename('fullpath'));
target=fullfile(root,'18_V14O_PhysicalStops');
if ~isfolder(target),mkdir(target);end
filenames={'INSTALL_V14O.m','F1_V14O_config.m','F1_V14O_preflight.m', ...
    'F1_V14O_build.m','F1_V14O_run.m','F1_V14O_stop_law.m', ...
    'F1_V14O_clearance_screen.m','README_MULAI.md'};
for i=1:numel(filenames)
    a=fullfile(source,filenames{i});b=fullfile(target,filenames{i});
    assert(isfile(a),'Incomplete V14O package: %s',a);
    if strcmpi(a,b),continue;end
    if isfile(b)
        stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
        [ok,msg]=copyfile(b,[b '.backup_' stamp]);
        assert(ok,'Cannot back up script %s: %s',b,msg);
    end
    [ok,msg]=copyfile(a,b,'f');
    assert(ok,'Cannot install %s: %s',filenames{i},msg);
end
folders={'01_Config','09_V14F_Physical','14_V14K_StaticPreload', ...
    '15_V14L_FourCorner','16_V14M_StaticCalibration','17_V14N_TravelEnvelope', ...
    '18_V14O_PhysicalStops'};
for i=1:numel(folders)
    fp=fullfile(root,folders{i});
    if isfolder(fp),addpath(fp,'-begin');end
end
rehash;
assert(~isempty(which('F1_V14L_config')) && ~isempty(which('F1_V14O_config')), ...
    'Dependency resolution failed. Inspect MATLAB path.');
fprintf('[V14O] Installed to %s\n',target);
fprintf('[SAFE] V14M/V14N source SLX, V13 hybrid, hardpoints unchanged.\n');
fprintf('NEXT: F1_V14O_preflight(root); F1_V14O_build(root);\n');
fprintf('      report=F1_V14O_run(root); F1_V14O_clearance_screen(root);\n');
end
