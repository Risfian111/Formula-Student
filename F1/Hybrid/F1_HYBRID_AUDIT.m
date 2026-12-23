function result=F1_HYBRID_AUDIT()
% Report the currently loaded Multibody Vehicle parameter values.
% Never changes mass/wheelbase/suspension geometry.
result=struct('available',false,'wheelbase_m',nan,'bodyMass_kg',nan, ...
    'bodyInertia_kgm2',[nan nan nan]);
if ~evalin('base','exist(''Vehicle'',''var'')')
    fprintf('[AUDIT] Vehicle struct is not in base workspace.\n');
    fprintf('[AUDIT] Open SSVT_FSAE.prj and initialize a vehicle configuration.\n');
    return;
end
V=evalin('base','Vehicle');
try
    f=double(V.Chassis.Body.sAxle1.Value(:));
    r=double(V.Chassis.Body.sAxle2.Value(:));
    result.wheelbase_m=abs(f(1)-r(1));
    result.bodyMass_kg=double(V.Chassis.Body.m.Value);
    result.bodyInertia_kgm2=double(V.Chassis.Body.J.Value);
    result.available=true;
catch ME
    fprintf('[AUDIT] Unable to read expected fields: %s\n',ME.message);
end
if result.available
    fprintf('\n=== ACTUAL SIMSCAPE CONFIGURATION ===\n');
    fprintf('Wheelbase (axle reference) : %.3f m\n',result.wheelbase_m);
    fprintf('Chassis body mass          : %.1f kg (NOT total vehicle mass)\n',result.bodyMass_kg);
    fprintf('Chassis body inertia Ixyz  : [%g %g %g] kg*m^2\n',result.bodyInertia_kgm2);
    fprintf('Target wheelbase reference : 3.40 m (NOT applied to mechanism).\n');
    fprintf('Hardpoints, tire contact, CG, and overall mass need coordinated rebuild.\n');
end
end
