function [V,C]=fs_apply(V,C,f)
% Explicit mapping. Do not equate screen.total_kg to the mass of the body.
assert(strcmp(f.vehicle,'FS01') && strcmp(f.drive,'RWD_1M_OPEN') && f.motor.units==1);
G=f.geometry; M=f.motor; B=f.battery; S=f.suspension; A=f.aero;
assert(M.gear>0 && strcmp(M.data,'Power.MotorL2'));
assert(strcmp(B.data,'Power.Battery') && B.min_soc<B.initial_soc && B.initial_soc<B.max_soc);
assert(abs(V.Chassis.Body.sAxle1.Value(1)-V.Chassis.Body.sAxle2.Value(1)-G.wheelbase_m)<1e-7);
assert(abs(V.Chassis.Body.sCG.Value(1)+G.cg_from_front_m)<1e-7 && abs(V.Chassis.Body.sCG.Value(3)-G.cg_height_m)<1e-7);
assert(abs(V.Chassis.SuspA1.Steer.Pinion.xRad.Value-G.pinion_radius_m)<1e-7);
for k=1:2
    kn=sprintf('SuspA%d',k); ax=sprintf('Axle%d',k);
    xy=V.Chassis.(kn).Linkage.Upright.sWheelCentre.Value;
    assert(abs(2*xy(2)-G.track_m(k))<1e-7 && abs(xy(3)-G.tire_radius_m)<1e-7, ...
        'Geometry mismatch. Change the linkage hardpoints before changing this geometry.');
    V.Chassis.Spring.(ax).K.Value=S.spring_N_m(k);
    V.Chassis.Damper.(ax).Damping.d.Value=S.damper_Ns_m(k);
end
% Proposed hardpoints in the left axle-local frame. Mirroring handled by template.
V.Chassis.SuspA1.Linkage.TrackRod.sOutboard.Value(2)=G.front_outer_rod_Y_m;
assert(G.aero_inset_mm==50,'Regenerate the aero mesh and clearance study if the inset is changed.');
V.Chassis.SuspA2.Linkage.TrackRod.sInboard.Value(1)=G.rear_inner_rod_X_m;
V.Chassis.SuspA2.Linkage.TrackRod.sInboard.Value(3)=G.rear_inner_rod_Z_m;
V=addfieldVehicleDW(V);
V.Chassis.Aero.CD.Value=A.Cd; V.Chassis.Aero.CL.Value=A.Cl;
V.Chassis.Aero.ARef.Value=A.area_m2; V.Chassis.Aero.rho_air.Value=A.rho;
V.Chassis.Aero.sPressureCentre.Value(1)=-G.wheelbase_m*(1-A.front_balance);
V.Powertrain.Driveline.GearboxL2.ratio.Value=M.gear;
V.Powertrain.Driveline.GearboxR2.ratio.Value=M.gear;
V.Powertrain.Driveline.GearboxL1.ratio.Value=1;
V.Powertrain.Driveline.GearboxR1.ratio.Value=1;
m=V.Powertrain.Power.MotorL2;
% Single original MotorL2 map, battery tables and capacity remain untouched.
b=V.Powertrain.Power.Battery;
assert(all(b.AhTable.Ah.Value(:)==230) && numel(m.TorqueSpd.w.Value)==14 && ...
    max(m.TorqueSpd.trq.Value)==200 && isequal(size(m.LossTable.efficiency.Value),[14 11]), ...
    'Original data set changed. Re-audit before running.');
V.Powertrain.Power.Battery.SOCInit.Value=B.initial_soc;
C.Default.maxTrqRequest=max(m.TorqueSpd.trq.Value); C.Default.pcnt_torque_on_f=0;
end
