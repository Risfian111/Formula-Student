function [VehicleF1,report] = prepare_F1_candidate_vehicle(VehicleOriginal)
% PREPARE_F1_CANDIDATE_VEHICLE - experimental retrofit for FSAE sm_car.
% Takes original Vehicle struct. Does NOT automatically modify an SLX, tire,
% internal joint topology or user workspace. It returns a candidate struct.
% Real F1 multibody use requires new suspension hardpoint layout and tires.
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'));
P=f1_parameters_2026();
V=VehicleOriginal;
assert(isfield(V,'Chassis') && isfield(V.Chassis,'SuspA1') && ...
       isfield(V.Chassis,'SuspA2'),'Requires Simscape Vehicle Templates Vehicle struct.');
oldWheelbase=abs(V.Chassis.Body.sAxle2.Value(1)-V.Chassis.Body.sAxle1.Value(1));
oldF=2*abs(V.Chassis.SuspA1.Linkage.Upright.sWheelCentre.Value(2));
oldR=2*abs(V.Chassis.SuspA2.Linkage.Upright.sWheelCentre.Value(2));
assert(oldWheelbase>0 && oldF>0 && oldR>0,'Invalid original coordinates');
V.Chassis.Body.sAxle2.Value = V.Chassis.Body.sAxle1.Value+[-P.wheelbase 0 0];
V.Chassis.Body.sCG.Value = [-P.lf 0 P.cgHeight];
V.Chassis.Body.sPower.Value = [-P.wheelbase+0.35 0 0];
% Body mass is only a fraction of total mass; this is NOT automatically 770kg.
V.Chassis.Body.m.Value = 630; % estimated chassis/sprung body only
V.Chassis.Body.J.Value = [P.Ixx P.Iyy P.Izz];
V.Chassis.Body.Width.Value=P.vehicleWidthMax;
% Shift Y geometry for local suspension modules, preserving the axle-local X.
V.Chassis.SuspA1=scaleSuspensionY(V.Chassis.SuspA1,P.trackFront/oldF);
V.Chassis.SuspA2=scaleSuspensionY(V.Chassis.SuspA2,P.trackRear/oldR);
% Template fields; shock motion ratio not 1:1 with these spring rates.
V.Chassis.Spring.Axle1.K.Value=P.frontSpringPerWheel;
V.Chassis.Spring.Axle2.K.Value=P.rearSpringPerWheel;
V.Chassis.Damper.Axle1.Damping.d.Value=P.frontDamperPerWheel;
V.Chassis.Damper.Axle2.Damping.d.Value=P.rearDamperPerWheel;
VehicleF1=V;
report=struct('OldWheelbase',oldWheelbase,'NewWheelbase',P.wheelbase, ...
    'OldFrontTrack',oldF,'NewFrontTrack',P.trackFront, ...
    'OldRearTrack',oldR,'NewRearTrack',P.trackRear, ...
    'LegacyTiresUnchanged',true,'Status','CANDIDATE_NOT_VALIDATED');
fprintf('[PROTOTYPE] Wheelbase %.3f -> %.3f m; tracks %.3f/%.3f -> %.3f/%.3f m\n', ...
    oldWheelbase,P.wheelbase,oldF,oldR,P.trackFront,P.trackRear);
warning('F1Candidate:NotValidated', ...
    ['This candidate STILL USES Formula Student tire files, suspension ' ...
     'topology and drivetrain. It requires joint/ride-height/kinematics ' ...
     'inspection before running, and is NOT F1-calibrated.']);
end

function S=scaleSuspensionY(S,ratio)
% Recurse ONLY into points tagged s* with 3D Value; preserve other data.
fs=fieldnames(S);
for ii=1:numel(fs)
    f=fs{ii}; item=S.(f);
    if isstruct(item)
        if isfield(item,'Value') && ~isempty(f) && f(1)=='s' && ...
           isnumeric(item.Value) && isvector(item.Value) && numel(item.Value)==3
            item.Value(2)=item.Value(2)*ratio;
            S.(f)=item;
        else
            S.(f)=scaleSuspensionY(item,ratio);
        end
    end
end
end
