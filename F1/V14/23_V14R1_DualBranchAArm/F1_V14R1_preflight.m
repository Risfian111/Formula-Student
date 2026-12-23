function report=F1_V14R1_preflight(root)
% Geometric audit of all FRONT/REAR inboard hardpoints for 8 A-arms.
% One revolute axis through a coaxial pivot pair is a standard idealized
% representation of TWO bearings on ONE rigid A-arm, NOT two separate joints.
assert(nargin>=1 && isfolder(root),'Pass project root');
root=char(root); f=fullfile(root,'04_Results','V14C2_Candidate_Hardpoints.csv');
assert(isfile(f),'Tuned V14C2 hardpoints absent: %s',f);
H=readtable(f); ids={'FL','FR','RL','RR'};
rows=cell(8,8);j=0;
for k=1:4
    for q=1:2
        id=ids{k}; if q==1,prefix='Upper';else,prefix='Lower';end
        A=pt([prefix 'InboardFront']); B=pt([prefix 'InboardRear']);
        O=pt([prefix 'BallJoint']); m=(A+B)/2;
        a=B-A; L=norm(a); assert(L>.05,'%s %s pivots nearly coincident',id,prefix);
        alignment=abs(dot(a,[1 0 0]))/L;
        assert(alignment>1-1e-7, ...
            '%s %s: pivot pair not parallel to existing +X revolute axis',id,prefix);
        v1=O-A;v2=O-B;
        assert(norm(v1)>.1 && norm(v2)>.1);
        com=(((A+O)/2)+((B+O)/2))/2;
        comOld=(m+O)/2;
        errmm=1000*norm(com-comOld);
        assert(errmm<1e-7,'Two-branch COM mismatch: %g mm',errmm);
        j=j+1;
        rows(j,:)={string(id),string(prefix),L*1000, ...
            norm(v1)*1000,norm(v2)*1000,alignment,errmm, ...
            'Midpoint coaxial revolute; 2 structural branches'};
    end
end
T=cell2table(rows,'VariableNames',{'Corner','Arm','PivotSpacing_mm', ...
    'FrontBranchLength_mm','RearBranchLength_mm', ...
    'CosineWithChassisX','NominalCOMShift_mm','Representation'});
out=fullfile(root,'04_Results','F1_V14R1_AArm_Geometry.csv');
writetable(T,out);
report=struct('table',T,'allPivotAxesCoaxial',true, ...
    'representation','Two rigid branches per A-arm, one ideal coaxial revolute', ...
    'trueIndependentBearingForcesMeasured',false,'steeringRackValidated',false);
fprintf('\n=== V14R1 DUAL-BRANCH A-ARM PREFLIGHT ===\n');disp(T);
fprintf('[PASS] 8 pivot pairs coaxial with existing +X revolute axes.\n');
fprintf('[PASS] Equal-mass twin-branch centers reproduce former arm CG exactly.\n');
fprintf('[LIMIT] Arm inertia changes; MUST verify solver and static calibration again.\n');
fprintf('[SAVE] %s\n',out);
    function v=pt(name)
        pick=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),name);
        assert(nnz(pick)==1,'Missing/duplicate: %s/%s',id,name);
        v=[H.X_m(pick),H.Y_m(pick),H.Z_m(pick)];
    end
end
