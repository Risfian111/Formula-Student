function result=F1_V14K_build(projectRoot)
% F1_V14K_BUILD - create one NEW SLX copy of validated V14J.
% Builder changes ONLY the coilover NaturalLength in a new model.
if nargin<1,projectRoot=[];end
C=F1_V14K_config(projectRoot);
res=fullfile(C.projectRoot,'04_Results');
src=fullfile(res,[C.sourceModel '.slx']);
dst=fullfile(res,[C.model '.slx']);
assert(isfile(src),'Validated V14J SLX is missing: %s',src);
assert(~bdIsLoaded(C.sourceModel) && ~bdIsLoaded(C.model), ...
    'Close V14J and V14K first, saving any unsaved edits separately.');
if isfile(dst)
    bk=fullfile(res,[C.model '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(dst,bk);assert(ok,'Backup failed: %s',msg);
    fprintf('[V14K] Previous V14K backed up: %s\n',bk);
end
[ok,msg]=copyfile(src,dst,'f');assert(ok,'Cannot copy source V14J: %s',msg);
load_system(dst);
try
    coil=[C.model '/' C.coiloverBlock];
    force=[C.model '/V14J_Exact_WorldZ_Force'];
    pos=[C.model '/V14J_Wheel_Transform_Sensor'];
    assert(getSimulinkBlockHandle(coil)>0,'Coilover block missing.');
    assert(getSimulinkBlockHandle(force)>0,'World-Z force block missing.');
    assert(getSimulinkBlockHandle(pos)>0,'Wheel position sensor missing.');
    d=get_param(coil,'DialogParameters');
    assert(isfield(d,'NaturalLength') && isfield(d,'SpringStiffness'), ...
        'Coilover mask does not have expected NaturalLength/SpringStiffness.');
    assert(strcmpi(strtrim(get_param(force,'ForceResolutionFrame')),'World'), ...
        'V14J force resolution MUST be World.');
    fNames=string({simscape.connectionPortProperties(force).Name});
    assert(any(startsWith(fNames,'fz','IgnoreCase',true)), ...
        'Physical force input fz_in absent: rebuild and verify V14J.');
    sNames=string({simscape.connectionPortProperties(pos).Name});
    assert(any(strcmpi(sNames,'p')|strcmpi(sNames,'p_out')), ...
        'V14K requires 3D Transform Sensor p output.');
    set_param(coil,'NaturalLength',sprintf('%.15g',C.nominalCoiloverLength_m));
    set_param(C.model,'StopTime',num2str(C.simStopTime_s), ...
        'Description',['V14K fixed-chassis wheel-force preload experiment. ' ...
          'Exact +world Z, direct Transform Sensor, sensed spring force. ' ...
          'No road, no free chassis, no validated F1 corner weight.']);
    save_system(C.model,dst);
    fprintf('[V14K] BUILT: %s\n',dst);
    fprintf('[V14K] Reference spring natural length %.3f mm; k=%.0f N/m\n', ...
        1000*C.nominalCoiloverLength_m,C.springRate_Npm);
    fprintf('[V14K] Assumed FL sprung support %.1f N (642kg x 45%% / 2 x 9.81).\n', ...
        C.frontLeftSprungSupport_N);
    fprintf('[V14K] NEXT: report = F1_V14K_run(root);\n');
    result=struct('model',C.model,'modelFile',dst,'sourcePreserved',true, ...
        'calibrated',false,'solverVerified',false);
catch ME
    if bdIsLoaded(C.model),close_system(C.model,0);end
    fprintf(2,'[V14K] Builder failed: %s\n',ME.message);
    fprintf(2,'[SAFE] Original V14J model untouched.\n');
    rethrow(ME);
end
end
