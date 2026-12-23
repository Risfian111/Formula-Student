function pre = F1_V14R2B_preflight(root)
% Check front rack geometry and physical connectivity without altering SLX.
assert(nargin==1&&isfolder(root),'Pass valid project root.');root=char(root);
res=fullfile(root,'04_Results');
source=fullfile(res,'F1_V14R1_ALL_DualBranchAArm.slx');
assert(isfile(source),'Build and validate V14R1 model first: %s',source);
Hfile=fullfile(res,'V14C2_Candidate_Hardpoints.csv');
assert(isfile(Hfile),'Missing V14C2 tuned hardpoints: %s',Hfile);
H=readtable(Hfile);C=F1_V14L_config(root);
preA=F1_V14R2A_preflight(root); %#ok<NASGU>
F=pt('FL','SteeringLinkIn');R=pt('FR','SteeringLinkIn');
assert(abs(F(1)-R(1))<.002 && abs(F(3)-R(3))<.002 && ...
    abs(F(2)+R(2))<.002,'Front rack pickups not symmetric within 2mm.');
assert(norm(F(1:2)-[1.685 .259])<.02, ...
    'Unexpected FL rack hardpoint; review geometry before build.');
center=(F+R)/2;
assert(abs(center(2))<.002,'Rack center must lie near chassis centerline.');
ref=fullfile(res,'F1_V14R2A_Rack_Feasibility_FrontPair.csv');
assert(isfile(ref),'Run F1_V14R2A_rack_sweep(root) first.');
TA=readtable(ref);
assert(all(ismember({'RackTravel_mm','FLYawChange_deg','FRYawChange_deg'}, ...
    TA.Properties.VariableNames)),'Unexpected V14R2A comparison CSV columns.');
assert(all(ismember([-4;-2;0;2;4],TA.RackTravel_mm)), ...
    'V14R2A comparison must include rack positions +/-4 and +/-2 mm.');
pre=struct('sourceSLX',source,'hardpointFile',Hfile,'rackCenter_m',center, ...
    'FLPickup_m',F,'FRPickup_m',R,'chassisCGHeight_m',C.baseParams.cgHeight_m, ...
    'comparisonCSV',ref,'recommendedFirstRun_mm',[0;-2;2;-4;4], ...
    'sourceSLXUnchanged',true,'physicalRackSolverVerified',false);
fprintf('\n=== V14R2B PHYSICAL RACK PREFLIGHT ===\n');
fprintf('Rack center xyz: [%.1f %.1f %.1f] mm\n',1000*center);
fprintf('Left / right rack pickup Y: %.1f / %.1f mm\n',1000*F(2),1000*R(2));
fprintf('V14R1 SLX: %s\n',source);
fprintf('[PASS] Rack pickup symmetry and analytic comparison CSV.\n');
fprintf('[LIMIT] This is a motion-driven prismatic rack with ideal distance tie rods,\n');
fprintf('        not a structural two-spherical tie-rod assembly.\n');
    function p=pt(id,name)
        idx=strcmp(string(H.Corner),id) & strcmp(string(H.Hardpoint),name);
        assert(nnz(idx)==1,'Hardpoint missing: %s/%s',id,name);
        p=[H.X_m(idx),H.Y_m(idx),H.Z_m(idx)];
    end
end
