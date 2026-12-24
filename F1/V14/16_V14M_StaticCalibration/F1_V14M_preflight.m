function report=F1_V14M_preflight(root)
% Read-only verification of V14L baseline. Does not simulate or modify SLX.
assert(nargin>=1 && ~isempty(root),'Pass project root: F1_V14M_preflight(root)');
C=F1_V14L_config(root);
file=fullfile(C.results,'F1_V14L_ALL_FixedChassis.slx');
assert(isfile(file),'Missing four-corner V14L model: %s',file);
mdl='F1_V14L_ALL_FixedChassis';
wasLoaded=bdIsLoaded(mdl);
if ~wasLoaded,load_system(file);end
try
    ids=C.ids; lens=zeros(4,1); target=zeros(4,1);
    for i=1:4
        id=ids{i};
        coil=[mdl '/' id '_Coilover_Spring_Damper'];
        pos=[mdl '/' id '_Wheel_Transform_Sensor'];
        f=[mdl '/' id '_WorldZ_Support_Force'];
        assert(getSimulinkBlockHandle(coil)>0 && ...
            getSimulinkBlockHandle(pos)>0 && getSimulinkBlockHandle(f)>0, ...
            'Missing coilover, position sensor, or world-Z force on %s',id);
        assert(strcmpi(get_param(f,'ForceResolutionFrame'),'World'), ...
            'Support force on %s is not world-aligned.',id);
        lens(i)=str2double(get_param(coil,'NaturalLength'));
        rows=strcmp(string(C.hardpoints.Corner),id) & ...
             strcmp(string(C.hardpoints.Hardpoint),'WheelCentre');
        assert(nnz(rows)==1,'WheelCentre hardpoint ambiguous: %s',id);
        target(i)=1000*(C.hardpoints.Z_m(rows)-C.baseParams.cgHeight_m);
    end
    assert(all(lens>=.290 & lens<=.340),'Preload seed outside engineering guard 290-340 mm.');
    Summary=table(string(ids(:)),C.cornerSupport_N,lens*1000,target, ...
        'VariableNames',{'Corner','AssumedWorldZSupport_N', ...
         'InitialNaturalLength_mm','TargetWheelZRelativeChassis_mm'});
    disp('=== V14M FOUR-CORNER STATIC PRELOAD PREFLIGHT ===');disp(Summary);
    fprintf('[PASS] V14L four-corner source and 4× direct sensors present.\n');
    fprintf('[LIMIT] Target Z is nominal hardpoint pose; not true road-ground clearance.\n');
    report=struct('table',Summary,'sourceModel',file,'solverTested',false);
catch ME
    if ~wasLoaded,close_system(mdl,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(mdl,0);end
end
