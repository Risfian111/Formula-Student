function baseline=f1_v14_audit_baseline()
% READ-ONLY audit: never load, save, edit, or rebuild sm_car.slx.
baseline=struct('timestamp',datestr(now),'VehicleInWorkspace',false, ...
    'wheelbase_m',nan,'frontTrack_m',nan,'bodyMass_kg',nan, ...
    'source','Vehicle structure from MATLAB base workspace');
if ~evalin('base','exist(''Vehicle'',''var'')')
    fprintf('[V14 AUDIT] Vehicle not found in base workspace.\n');
    fprintf('Open your existing SSVT_FSAE.prj and run sm_car, then retry.\n');
    return;
end
V=evalin('base','Vehicle');
baseline.VehicleInWorkspace=true;
try
    B=V.Chassis.Body;
    fields=fieldnames(B);
    axle=fields(contains(fields,'sAxle'));
    if numel(axle)>=2
        baseline.wheelbase_m=abs(B.(axle{1}).Value(1)-B.(axle{end}).Value(1));
    end
    baseline.bodyMass_kg=B.m.Value;
catch ME
    warning('F1V14:ChassisAudit','Chassis geometry field unreadable: %s',ME.message);
end
try
    if isfield(V.Chassis.SuspA1,'Linkage')
        baseline.frontTrack_m=2*abs(V.Chassis.SuspA1.Linkage.Upright.sWheelCentre.Value(2));
    elseif isfield(V.Chassis.SuspA1,'Simple')
        baseline.frontTrack_m=2*abs(V.Chassis.SuspA1.Simple.sWheelCentre.Value(2));
    end
catch ME
    warning('F1V14:TrackAudit','Wheel center geometry field unreadable: %s',ME.message);
end
fprintf('\n=== EXISTING SIMSCAPE MODEL: READ ONLY ===\n');
fprintf('Wheelbase from axle positions: %.3f m\n',baseline.wheelbase_m);
fprintf('Front wheel-center track     : %.3f m\n',baseline.frontTrack_m);
fprintf('Chassis body mass field      : %.2f kg (not necessarily total vehicle mass)\n',baseline.bodyMass_kg);
fprintf('NO values have been changed in Vehicle or sm_car.\n');
root=fileparts(fileparts(mfilename('fullpath')));
folder=fullfile(root,'04_Results');if ~isfolder(folder),mkdir(folder);end
save(fullfile(folder,'V14_baseline_audit.mat'),'baseline');
end
