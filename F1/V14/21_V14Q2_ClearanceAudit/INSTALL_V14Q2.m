function root=INSTALL_V14Q2(root)
% INSTALL_V14Q2 Copies only .m scripts and README into the V14 project.
% No SLX/hardpoint/config/report files modified. R2025b.
if nargin<1||isempty(root)
    root=uigetdir(pwd,'Select F1 V14 project root containing 04_Results');
    if isequal(root,0),error('V14Q2:Cancelled','Project folder not selected.');end
end
root=char(root);
assert(isfolder(fullfile(root,'04_Results')),'Missing project 04_Results: %s',root);
assert(isfile(fullfile(root,'04_Results','F1_V14P_ALL_3D_Kinematics.slx')),...
    'V14P source SLX missing. Run V14P first.');
source=fileparts(mfilename('fullpath'));
dest=fullfile(root,'21_V14Q2_ClearanceAudit');
if ~isfolder(dest),mkdir(dest);end
files=[dir(fullfile(source,'*.m'));dir(fullfile(source,'README_MULAI.md'))];
for i=1:numel(files)
    p=fullfile(source,files(i).name);
    q=fullfile(dest,files(i).name);
    if strcmpi(p,q),continue;end
    if isfile(q)
        backup=fullfile(dest,[files(i).name '.backup_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
        [ok,msg]=copyfile(q,backup);
        assert(ok,'Cannot back up installed script: %s',msg);
    end
    [ok,msg]=copyfile(p,q,'f');
    assert(ok,'Cannot install script %s: %s',files(i).name,msg);
end
addpath(dest,'-begin');
paths={'01_Config','15_V14L_FourCorner','18_V14O_PhysicalStops',...
    '19_V14P_3D_Kinematics'};
for i=1:numel(paths)
    dd=fullfile(root,paths{i});
    if isfolder(dd),addpath(dd,'-end');end
end
rehash;
fprintf('[V14Q2] Installed read-only clearance tools: %s\n',dest);
fprintf('[SAFE] No SLX, hardpoints, spring parameters, or prior reports modified.\n');
fprintf('NEXT: F1_V14Q2_preflight(root); report=F1_V14Q2_run(root);\n');
fprintf('OPTION: reportAll=F1_V14Q2_run(root,''ALL'');\n');
end
