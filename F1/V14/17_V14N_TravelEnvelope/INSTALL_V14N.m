function root=INSTALL_V14N(root)
% INSTALL_V14N - Install analysis scripts without modifying existing SLX.
if nargin<1 || isempty(root)
    root=uigetdir(pwd,'Select original F1 V14 project folder containing 04_Results');
    if isequal(root,0),error('V14N:Canceled','No project folder selected.');end
end
root=char(root);
res=fullfile(root,'04_Results');
assert(isfolder(res),'Invalid project root: %s',root);
assert(isfile(fullfile(res,'F1_V14M_ALL_StaticCalibrated.slx')), ...
    'V14M calibrated source model not found in %s',res);
assert(isfile(fullfile(res,'F1_V14M_Report.mat')), ...
    'V14M calibration report MAT is missing.');
source=fileparts(mfilename('fullpath'));
target=fullfile(root,'17_V14N_TravelEnvelope');
if ~isfolder(target),mkdir(target);end
filenames={'INSTALL_V14N.m','F1_V14N_config.m','F1_V14N_preflight.m', ...
    'F1_V14N_build.m','F1_V14N_run.m','README_MULAI.md'};
for i=1:numel(filenames)
    a=fullfile(source,filenames{i});b=fullfile(target,filenames{i});
    assert(isfile(a),'Incomplete package, missing %s',filenames{i});
    if strcmpi(a,b),continue;end
    if isfile(b)
        backup=[b '.backup_' datestr(now,'yyyymmdd_HHMMSS_FFF')];
        [ok,msg]=copyfile(b,backup);
        assert(ok,'Could not back up script: %s',msg);
    end
    [ok,msg]=copyfile(a,b,'f');
    assert(ok,'Script installation failed: %s',msg);
end
needed={'01_Config','09_V14F_Physical','14_V14K_StaticPreload', ...
    '15_V14L_FourCorner','16_V14M_StaticCalibration','17_V14N_TravelEnvelope'};
for i=1:numel(needed)
    p=fullfile(root,needed{i});
    if isfolder(p),addpath(p,'-begin');end
end
rehash;
assert(~isempty(which('F1_V14L_config')), ...
    'F1_V14L_config not available; check 15_V14L_FourCorner folder.');
fprintf('[V14N] Installed in %s\n',target);
fprintf('[SAFE] V14M/V14L/V14K, hardpoints, sm_car and V13 unchanged.\n');
fprintf('NEXT: F1_V14N_preflight(root); F1_V14N_build(root); report=F1_V14N_run(root);\n');
end
