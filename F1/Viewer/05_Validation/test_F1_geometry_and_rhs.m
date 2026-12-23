function test_F1_geometry_and_rhs()
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'));
P=f1_parameters_2026();
assert(abs(P.lf+P.lr-P.wheelbase)<1e-12);
assert(P.wheelbase<=3.40 && P.vehicleWidthMax<=1.90);
assert(P.mass>700 && P.mass<850);
assert(all(P.wheelRadius>0) && all(P.wheelInertia>0));
assert(P.frontSpringPerWheel>0 && P.rearSpringPerWheel>0);
x=zeros(14,1);x(4)=P.initialSpeed;x(11:14)=P.initialSpeed./P.wheelRadius;
for t=0:5:60
    u=f1_driver_profile(t);
    dx=f1_rhs_core(x,u,P);
    assert(isequal(size(dx),[14,1]) && all(isfinite(dx)));
end
fprintf('[PASS] 2026 geometry checks and RHS finite at sample controls.\n');
fprintf('[REMINDER] Does not prove stability, correct suspension kinematics, or real F1 performance.\n');
end
