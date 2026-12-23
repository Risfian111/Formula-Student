function info = F1_V14R2A_preflight(root)
% V14R2A: read-only steering topology/geometry preflight for V14R1 baseline.
% Uses the exact tuned V14C2 hardpoints and the validated V14R1 SLX name.
% Does not open or modify any model. No additional toolboxes required.
assert(nargin == 1 && (ischar(root) || isstring(root)), 'Provide root.');
root = char(root);
assert(isfolder(root), 'Project root is not a folder: %s', root);
res = fullfile(root, '04_Results');
assert(isfolder(res), 'Missing 04_Results');
source = fullfile(res, 'F1_V14R1_ALL_DualBranchAArm.slx');
assert(isfile(source), 'Verified V14R1 source model missing: %s', source);
file = fullfile(res, 'V14C2_Candidate_Hardpoints.csv');
assert(isfile(file), 'Tuned hardpoints missing: %s', file);
H = readtable(file);
columns = {'Corner','Hardpoint','X_m','Y_m','Z_m'};
assert(all(ismember(columns, H.Properties.VariableNames)), ...
    'Hardpoint CSV requires columns: %s', strjoin(columns, ', '));
ids = {'FL','FR','RL','RR'};
records = cell(numel(ids),8);
for k = 1:numel(ids)
    id = ids{k};
    U = pt(id,'UpperBallJoint');
    B = pt(id,'LowerBallJoint');
    R = pt(id,'SteeringLinkIn');
    T = pt(id,'SteeringLinkOut');
    axle = U-B;
    L = norm(T-R);
    lever = norm(cross(T-B,axle))/norm(axle);
    assert(norm(axle) > 0.05 && L > 0.1 && L < 1.0 && lever > .015, ...
        'Unphysical kingpin / tie rod geometry for %s',id);
    records(k,:) = {string(id),1000*norm(axle),1000*L,1000*lever, ...
        1000*R(1),1000*R(2),1000*R(3),1000*T(2)};
end
T = cell2table(records,'VariableNames',{'Corner','KingpinSpan_mm', ...
    'NominalTieRodLength_mm','SteeringArmLever_mm', ...
    'RackPickupX_mm','RackPickupY_mm','RackPickupZ_mm', ...
    'OuterTieRodY_mm'});
frontR = [pt('FL','SteeringLinkIn');pt('FR','SteeringLinkIn')];
refOK = abs(frontR(1,1)-frontR(2,1)) < 0.002 && ...
    abs(frontR(1,3)-frontR(2,3)) < 0.002 && ...
    abs(frontR(1,2)+frontR(2,2)) < 0.002;
info = struct('sourceModel',source,'hardpoints',file,'table',T, ...
    'frontRackPickupSymmetryPass',refOK, 'rackActuatedInSimscape',false, ...
    'physicalSteeringValidated',false,'steeringAnalyticOnly',true);
fprintf('\n=== V14R2A STEERING HARDPOINT PREFLIGHT ===\n');disp(T);
if refOK
    fprintf('[PASS] Front pickup X/Z and mirrored Y consistent within 2 mm.\n');
else
    fprintf('[CHECK] Front pickup positions are not symmetric within 2 mm.\n');
end
fprintf('[INFO] V14R1 SLX exists; it is NOT edited or simulated here.\n');
fprintf('[LIMIT] Kingpin approximation: axis between upper/lower ball joints.\n');
fprintf('[NEXT] report=F1_V14R2A_rack_sweep(root);\n');
    function p=pt(id,label)
        mask = strcmp(string(H.Corner), id) & ...
               strcmp(string(H.Hardpoint),label);
        assert(nnz(mask)==1,'Missing/duplicate hardpoint %s/%s',id,label);
        p = [H.X_m(mask),H.Y_m(mask),H.Z_m(mask)];
        assert(all(isfinite(p)), 'Nonfinite hardpoint %s/%s',id,label);
    end
end
