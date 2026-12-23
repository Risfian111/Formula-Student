function report=f1_v12_check()
% Confirm V12 is installed in REAL V9 root/10_Phase3.
phase3=fileparts(mfilename('fullpath'));
root=fileparts(phase3);
mat=fullfile(phase3,'assets','f1_v10_visual_assets.mat');
assert(isfile(fullfile(root,'02_Dynamics','f1_rhs_core.m')), ...
    'F1V12:WrongRuntime','This checker is not running from installed V9/10_Phase3.');
assert(isfile(mat),'F1V12:MissingMat','V12 circuit MAT is missing.');
A=load(mat,'sceneParts','centerlineXY');
N=numel(A.sceneParts);
names=cell(N,1);
for k=1:N, names{k}=char(A.sceneParts{k}.name);end
count=sum(startsWith(names,'V12_'));
report=struct('runtime',phase3,'totalSceneMaterials',N, ...
 'newSceneMaterials',count,'trackPoints',size(A.centerlineXY,1), ...
 'ready',N>=40&&count>=24&&size(A.centerlineXY,1)==572);
fprintf('\n[F1 V12 FIX] Runtime: %s\n',phase3);
fprintf('[F1 V12 FIX] Scene material groups: %d total, %d NEW\n',N,count);
fprintf('[F1 V12 FIX] Hockenheim centerline points: %d\n',report.trackPoints);
if report.ready
    fprintf('[PASS] Crowded-circuit assets are in the correct V11 runtime.\n');
else
    warning('F1V12:Incomplete','Dense assets missing/incomplete. Re-run INSTALL_PHASE4_V12_FIXED.');
end
end
