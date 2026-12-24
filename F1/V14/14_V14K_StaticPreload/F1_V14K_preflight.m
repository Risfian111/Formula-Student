function C=F1_V14K_preflight(projectRoot)
% Read-only check that V14J source, sensor outputs, and force ports exist.
if nargin<1,projectRoot=[];end
C=F1_V14K_config(projectRoot);
sourceFile=fullfile(C.projectRoot,'04_Results',[C.sourceModel '.slx']);
assert(isfile(sourceFile),'V14J source SLX missing: %s',sourceFile);
wasLoaded=bdIsLoaded(C.sourceModel);
if ~wasLoaded,load_system(sourceFile);end
try
    coil=[C.sourceModel '/' C.coiloverBlock];
    force=[C.sourceModel '/V14J_Exact_WorldZ_Force'];
    sensor=[C.sourceModel '/V14J_Wheel_Transform_Sensor'];
    assert(getSimulinkBlockHandle(coil)>0,'V14J coilover missing.');
    assert(getSimulinkBlockHandle(force)>0,'V14J WorldZ force block missing.');
    assert(getSimulinkBlockHandle(sensor)>0,'V14J position sensor missing.');
    dp=get_param(coil,'DialogParameters');
    assert(isfield(dp,'NaturalLength'),'NaturalLength mask field missing.');
    assert(strcmpi(strtrim(get_param(force,'ForceResolutionFrame')),'World'), ...
        'ForceResolutionFrame is not World.');
    pForce=string({simscape.connectionPortProperties(force).Name});
    pSense=string({simscape.connectionPortProperties(sensor).Name});
    assert(any(startsWith(pForce,'fz','IgnoreCase',true)), ...
        'fz force port is not enabled. Use the successfully tested V14J.');
    assert(any(strcmpi(pSense,'p')|strcmpi(pSense,'p_out')), ...
        'Transform Sensor p output not enabled.');
    est= C.frontLeftSprungSupport_N / (C.springRate_Npm*C.referenceMotionRatio);
    fprintf('\n=== V14K PREFLIGHT (READ-ONLY) ===\n');
    fprintf('Source V14J: %s\n',sourceFile);
    fprintf('World-Z force port(s): %s\n',strjoin(cellstr(pForce),', '));
    fprintf('Transform sensor port(s): %s\n',strjoin(cellstr(pSense),', '));
    fprintf('Assumed sprung FL support load: %.1f N\n',C.frontLeftSprungSupport_N);
    fprintf('First-guess nominal spring preload: %.3f mm (not calibrated)\n',1000*est);
    fprintf('Target wheel-center Z relative to initial neutral: %+g mm\n', ...
        C.targetWheelZoffsetFromNominal_mm);
    fprintf('[PASS] Script/model dependencies found. This is NOT a solver test.\n');
    fprintf('[SAFE] Source V14J and V14K models unchanged.\n');
catch ME
    if ~wasLoaded && bdIsLoaded(C.sourceModel),close_system(C.sourceModel,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(C.sourceModel,0);end
end
