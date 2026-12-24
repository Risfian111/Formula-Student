function result=f1_v14_run_test_rig()
% Execute only the V14 separate physical suspension test bench.
root=fileparts(fileparts(mfilename('fullpath')));
model='F1_V14_4Corner_Suspension_Bench';
if ~bdIsLoaded(model)
    file=fullfile(root,'04_Results',[model '.slx']);
    if ~isfile(file)
        error('F1V14:BuildFirst','Run f1_v14_build_test_rig first.');
    end
    load_system(file);
end
fprintf('[V14] Running 2s four-corner spring/damper TEST RIG, not a driven F1.\n');
try
    result=sim(model,'StopTime','2');
    fprintf('[V14] PASS: physics test bench compiled and simulated.\n');
catch ME
    fprintf(2,'[V14] Compilation/simulation failed: %s\n',ME.message);
    fprintf(2,'[V14] Please send Diagnostic Viewer details. Existing sm_car is safe.\n');
    rethrow(ME);
end
end
