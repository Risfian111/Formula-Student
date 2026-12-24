function root = INSTALL_V14M(root)
% Install V14M scripts only. No existing SLX / hardpoints are modified.
if nargin<1 || isempty(root)
    root=uigetdir(pwd,'Select the original F1 V14 project root (contains 04_Results)');
    if isequal(root,0), error('V14M:Canceled','No project selected.'); end
end
root=char(root);
assert(isfolder(fullfile(root,'04_Results')),'Invalid V14 root: %s',root);
assert(isfile(fullfile(root,'04_Results','F1_V14L_ALL_FixedChassis.slx')), ...
    'Validated ALL-corner V14L model is missing.');
src=fileparts(mfilename('fullpath'));
dst=fullfile(root,'16_V14M_StaticCalibration');
if ~isfolder(dst),mkdir(dst);end
files={'INSTALL_V14M.m','F1_V14M_preflight.m','F1_V14M_build.m', ...
       'F1_V14M_run.m','README_MULAI.md'};
for k=1:numel(files)
    from=fullfile(src,files{k}); to=fullfile(dst,files{k});
    assert(isfile(from),'Package incomplete: %s',from);
    if ~strcmpi(from,to)
        if isfile(to)
            stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
            copyfile(to,[to '.backup_' stamp]);
        end
        [ok,msg]=copyfile(from,to,'f');assert(ok,'Install failed: %s',msg);
    end
end
folders={'01_Config','09_V14F_Physical','14_V14K_StaticPreload', ...
         '15_V14L_FourCorner','16_V14M_StaticCalibration'};
for k=1:numel(folders)
    folder=fullfile(root,folders{k});
    if isfolder(folder),addpath(folder,'-begin');end
end
rehash;
assert(~isempty(which('F1_V14L_config')),'V14L_config missing from MATLAB path.');
fprintf('[V14M] Installed at %s\n',dst);
fprintf('[SAFE] V14L, V14K, V13 and original 48 hardpoints NOT modified.\n');
fprintf('NEXT: F1_V14M_preflight(root); F1_V14M_build(root); report=F1_V14M_run(root);\n');
end
