function A=F1_V14N_preflight(root)
% F1_V14N_PREFLIGHT - read-only verification of V14M source and configuration.
N=F1_V14N_config(root);
assert(isfile(N.sourceFile),'V14M model missing: %s',N.sourceFile);
assert(isfile(N.calibrationFile),'V14M calibration MAT missing.');
S=load(N.calibrationFile,'report');
assert(isfield(S,'report') && isfield(S.report,'calibrationSucceeded') ...
    && S.report.calibrationSucceeded && S.report.savedModelCalibrated, ...
    'V14M report does not confirm accepted AND saved calibration.');
assert(isfield(S.report,'summary') && height(S.report.summary)==4, ...
    'V14M summary must contain four corners.');
C=N.C;
assert(all(C.cornerSupport_N>0) && ...
    all(C.cornerSupport_N+min(N.deltaSupport_N)>0), ...
    'Load sweep would produce non-positive wheel support.');
assert(all(C.cornerSupport_N+max(N.deltaSupport_N)<N.maxTotalSupport_N), ...
    'Load sweep would exceed configured upper load guard.');
wasLoaded=bdIsLoaded(N.sourceModel);
if ~wasLoaded,load_system(N.sourceFile);end
try
    if wasLoaded
        assert(strcmpi(get_param(N.sourceModel,'Dirty'),'off'), ...
            'Loaded V14M has unsaved edits. Close/save it before preflight.');
    end
    ids=string(N.ids(:));
    natural=zeros(4,1);err=zeros(4,1);
    calibration=S.report.summary;
    for k=1:4
        id=char(ids(k));
        b=[N.sourceModel '/' id '_Coilover_Spring_Damper'];
        f=[N.sourceModel '/' id '_WorldZ_Support_Force'];
        sensor=[N.sourceModel '/' id '_Wheel_Transform_Sensor'];
        assert(getSimulinkBlockHandle(b)>0 && ...
            getSimulinkBlockHandle(f)>0 && getSimulinkBlockHandle(sensor)>0, ...
            'Missing mechanism block for corner %s',id);
        assert(strcmpi(get_param(f,'ForceResolutionFrame'),'World'), ...
            '%s force is not resolved in World.',id);
        natural(k)=1000*str2double(get_param(b,'NaturalLength'));
        rr=strcmp(string(calibration.Corner),id);
        assert(nnz(rr)==1,'V14M calibration row missing or duplicated: %s',id);
        err(k)=natural(k)-calibration.NaturalLength_mm(rr);
        assert(isfinite(natural(k)) && abs(err(k))<0.01, ...
            '%s current NaturalLength differs from saved V14M report.',id);
    end
catch ME
    if ~wasLoaded,close_system(N.sourceModel,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(N.sourceModel,0);end
A=table(ids,C.cornerSupport_N,natural,err, ...
    'VariableNames',{'Corner','NominalSupport_N','CalibratedNaturalLength_mm', ...
    'DifferenceFromReport_mm'});
fprintf('\n=== V14N FOUR-CORNER PREFLIGHT (READ-ONLY) ===\n');
disp(A);
fprintf('[PASS] Four calibrated coilovers match V14M result and world-Z ports.\n');
fprintf('[TEST] Signed load offsets: %s N\n',mat2str(N.deltaSupport_N'));
fprintf('[ASSUMPTION] Preliminary envelope: +%.1f/-%.1f mm from calibrated pose.\n', ...
    N.assumedBumpEnvelope_mm,N.assumedReboundEnvelope_mm);
fprintf('[LIMIT] Envelope is a chosen analysis threshold, NOT a mechanical stop.\n');
end
