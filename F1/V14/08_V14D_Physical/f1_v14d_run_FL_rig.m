function output = f1_v14d_run_FL_rig(root)
% Compile and simulate the new single-corner closed loop for 0.15s.
% Does NOT touch sm_car or V13. Reports assembly failures verbatim.
if nargin<1 || isempty(root)
    cfg=which('f1_v14_params');
    assert(~isempty(cfg),'Run INSTALL_V14D first.');
    root=fileparts(fileparts(cfg));
end
name='F1_V14D_FL_ClosedLoop';
modelFile=fullfile(root,'04_Results',[name '.slx']);
assert(isfile(modelFile),'New V14D model missing. Run f1_v14d_build_FL_rig first.');
if ~bdIsLoaded(name),load_system(modelFile);end
fprintf('[V14D] Attempting physical closed-loop assembly and short 0.15 s test.\n');
try
    % Static model update first surfaces invalid topology / frame initialisation.
    set_param(name,'SimulationCommand','update');
    fprintf('[V14D] Model update compiled: PASS.\n');
    output=sim(name,'StopTime','.15');
    fprintf('[V14D] PASS: 3D single-corner mechanism simulation finished.\n');
    fprintf('[NEXT] Inspect the assembly in Multibody Explorer and Variable Viewer.\n');
    fprintf('[LIMIT] No road contact, pushrod, rocker or full-chassis dynamics yet.\n');
catch ME
    fprintf(2,'[V14D] PHYSICAL ASSEMBLY/SIMULATION NOT YET VERIFIED.\n');
    fprintf(2,'[V14D] MATLAB diagnostic: %s\n',ME.message);
    fprintf(2,'[SAFE] sm_car and Hybrid V13 were not changed.\n');
    rethrow(ME);
end
end
