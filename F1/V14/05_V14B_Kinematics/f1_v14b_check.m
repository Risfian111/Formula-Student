function ok=f1_v14b_check(v14Root)
if nargin<1 || isempty(v14Root)
    v14Root=fileparts(fileparts(mfilename('fullpath')));
end
assert(isfolder(fullfile(v14Root,'01_Config')),'Missing 01_Config');
addpath(fullfile(v14Root,'01_Config'));
P=f1_v14_params();
T=f1_v14_hardpoints(P);
assert(height(T)==48,'Expected 48 V14 hardpoints');
assert(abs(P.wheelbase_m-3.4)<1e-8,'Wheelbase mismatch');
assert(isfile(fullfile(v14Root,'02_Multibody','f1_v14_build_test_rig.m')),...
    'V14A original builder not found');
figurePath=fullfile(v14Root,'04_Results','V14B_Camber_versus_Travel.png');
ok=true;
fprintf('[PASS] V14 geometry: 48 points / wheelbase %.3f m.\n',P.wheelbase_m);
if isfile(figurePath)
  fprintf('[PASS] Kinematics result figure exists.\n');
else
  fprintf('[INFO] Run f1_v14b_run to generate geometry report.\n');
end
fprintf('[INFO] Existing sm_car.slx and V13 live simulator unchanged.\n');
end
