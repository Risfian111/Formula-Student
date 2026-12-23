function summary=F1_V14O_preflight(root)
% Read-only safety and dependency audit.
O=F1_V14O_config(root);
assert(isfile(O.sourceFile),'Calibrated V14M SLX not found.');
assert(isfile(O.v14nFile),'V14N report missing: run V14N first.');
N=load(O.v14nFile,'report');
assert(N.report.solverSucceeded && N.report.solverRunsCompleted==9, ...
    'V14N 9 solver runs must pass before V14O.');
assert(all(O.C.cornerSupport_N+min(O.signedOffsets_N)>0), ...
    'Negative nominal support would occur. Reduce load perturbation.');
assert(all(O.C.cornerSupport_N+max(O.signedOffsets_N)<O.maxTotalSupport_N), ...
    'Load exceeds configured test guard.');
loaded=bdIsLoaded(O.sourceModel);
if ~loaded,load_system(O.sourceFile);end
try
    if loaded
        assert(strcmpi(get_param(O.sourceModel,'Dirty'),'off'), ...
            'Loaded V14M contains unsaved edits. Save or close it first.');
    end
    for k=1:4
        id=O.ids{k};
        assert(getSimulinkBlockHandle([O.sourceModel '/' id '_WorldZ_Support_Force'])>0, ...
            'Missing %s external load.',id);
        ss=[O.sourceModel '/' id '_Wheel_Transform_Sensor'];
        pp=string({simscape.connectionPortProperties(ss).Name});
        assert(any(strcmpi(pp,'p_out')),'Missing position output for %s.',id);
        cv=[O.sourceModel '/' id '_Position_Converter'];
        assert(getSimulinkBlockHandle(cv)>0,'Missing position converter %s',id);
    end
catch ME
    if ~loaded,close_system(O.sourceModel,0);end
    rethrow(ME);
end
if ~loaded,close_system(O.sourceModel,0);end
summary=table(string(O.ids(:)),O.C.cornerSupport_N,1000*O.expectedStaticZ_m, ...
    repmat(O.bumpLimit_mm,4,1),repmat(O.reboundLimit_mm,4,1), ...
    'VariableNames',{'Corner','AssumedStaticSupport_N','StaticWheelZ_mm', ...
    'ProvisionalBumpStop_mm','ProvisionalReboundStop_mm'});
fprintf('\n=== V14O PREFLIGHT: FOUR-CORNER INDEPENDENT TRAVEL ===\n');
disp(summary);
fprintf('[PASS] Saved V14M and V14N (9/9) verified.\n');
fprintf('[TEST] One wheel at a time: %+g, %+g, %+g, %+g N offsets.\n',O.signedOffsets_N);
fprintf('[MODEL] Soft progressive Z force, not physical collision or hard constraint.\n');
fprintf('[SAFE] No source SLX modified by this check.\n');
end
