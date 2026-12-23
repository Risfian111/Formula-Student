function root=INSTALL_V14K(projectRoot)
% INSTALL_V14K(root) - install scripts without touching existing physics SLX.
% Example: root='C:\...\F1_V14_Multibody_Engineering_R2025b'; INSTALL_V14K(root)
src=fileparts(mfilename('fullpath'));
if nargin<1 || isempty(projectRoot)
    projectRoot='';
    cfg=which('f1_v14_params');
    if ~isempty(cfg), projectRoot=fileparts(fileparts(cfg)); end
    if isempty(projectRoot)
        projectRoot=uigetdir(pwd,'Select the ORIGINAL V14 project folder containing 04_Results');
        if isequal(projectRoot,0),error('V14K:Canceled','Project selection canceled.');end
    end
end
root=char(projectRoot);
res=fullfile(root,'04_Results');
assert(isfolder(res),'V14K expects 04_Results under project root: %s',root);
assert(isfile(fullfile(res,'F1_V14J_FL_ExactWorldZ.slx')), ...
    'Validated V14J source model missing in %s',res);
assert(isfile(fullfile(res,'V14C2_Candidate_Hardpoints.csv')), ...
    'V14C2 hardpoint file missing under 04_Results.');
dest=fullfile(root,'14_V14K_StaticPreload');
if ~isfolder(dest),mkdir(dest);end
scripts={'INSTALL_V14K.m','F1_V14K_config.m','F1_V14K_preflight.m','F1_V14K_build.m','F1_V14K_run.m','README_MULAI.md'};
for k=1:numel(scripts)
    a=fullfile(src,scripts{k}); b=fullfile(dest,scripts{k});
    assert(isfile(a),'V14K package incomplete: %s',a);
    if ~strcmpi(a,b)
        if isfile(b)
            bak=[b '.backup_' datestr(now,'yyyymmdd_HHMMSS_FFF')];
            [ok,msg]=copyfile(b,bak); assert(ok,'Backup failed: %s',msg);
        end
        [ok,msg]=copyfile(a,b,'f'); assert(ok,'Install copy failed: %s',msg);
    end
end
% Explicit, grounded dependency paths; do not add random unpacked downloads.
dirs={'09_V14F_Physical','11_V14H_Characterization', ...
      '12_V14I_DirectForce','13_V14J_WorldZ_DirectWheel', ...
      '14_V14K_StaticPreload'};
for k=1:numel(dirs)
    pathCandidate=fullfile(root,dirs{k});
    if isfolder(pathCandidate),addpath(pathCandidate,'-begin');end
end
rehash;
assert(~isempty(which('f1_v14f_config')), ...
    'V14F dependency not found. Check 09_V14F_Physical installation.');
assert(~isempty(which('F1_V14K_run')), 'V14K runner not found on path.');
fprintf('[V14K] Installed to: %s\n',dest);
fprintf('[V14K] Using validated V14J: %s\n',fullfile(res,'F1_V14J_FL_ExactWorldZ.slx'));
fprintf('[SAFE] V14J/V14I/V14F, sm_car, V13 and original hardpoints were NOT changed.\n');
fprintf('NEXT: F1_V14K_preflight(root); F1_V14K_build(root); report=F1_V14K_run(root);\n');
end
