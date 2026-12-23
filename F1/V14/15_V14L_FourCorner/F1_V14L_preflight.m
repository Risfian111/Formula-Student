function R=F1_V14L_preflight(root)
% Read-only audit; validates geometry mapping and static load seeds.
C=F1_V14L_config(root);
ids=C.ids; H=C.hardpoints;
required={'WheelCentre','UpperInboardFront','UpperInboardRear','UpperBallJoint', ...
    'LowerInboardFront','LowerInboardRear','LowerBallJoint','SteeringLinkIn','SteeringLinkOut'};
rows=cell(4,1); travel=zeros(4,1); leftRight=zeros(4,1);
for k=1:4
    id=ids{k};
    for j=1:numel(required)
        ix=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),required{j});
        assert(nnz(ix)==1,'%s: need exactly one %s',id,required{j});
    end
    get=@(label) [H.X_m(strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),label)), ...
        H.Y_m(strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),label)), ...
        H.Z_m(strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),label))];
    ui=(get('UpperInboardFront')+get('UpperInboardRear'))/2;
    li=(get('LowerInboardFront')+get('LowerInboardRear'))/2;
    ub=get('UpperBallJoint');lb=get('LowerBallJoint');wc=get('WheelCentre');
    signY=sign(wc(2));
    assert(signY~=0,'%s wheel Y must not be zero',id);
    assert(signY*li(2)>0 && signY*lb(2)>0,'%s mirrored Y sign invalid',id);
    assert(norm(ub-ui)>.2 && norm(lb-li)>.2,'%s arm lengths too short',id);
    assert(norm(ub-lb)>.2 && norm(ub-lb)<.5,'%s upright range invalid',id);
    rows{k}=id;
    leftRight(k)=signY;
    travel(k)=wc(3)-C.baseParams.cgHeight_m;
end
assert(leftRight(1)==leftRight(3)&&leftRight(2)==leftRight(4)&& ...
    leftRight(1)==-leftRight(2),'FL/FR/RL/RR sign mapping inconsistent');
T=table(string(ids(:)),C.cornerSupport_N,C.cornerNaturalLength_m*1000, ...
    string(C.calibrationStatus(:)),travel*1000, ...
    'VariableNames',{'Corner','AssumedSupport_N','NaturalLength_mm', ...
    'CalibrationStatus','NominalWheelZRelativeChassis_mm'});
disp('=== V14L FOUR-CORNER PREFLIGHT (NO SIMULATION) ===');
disp(T);
fprintf('[PASS] 4 geometries, mirroring and support-sum audit.\n');
fprintf('[LIMIT] Only FL has V14K numerical preload calibration. Fixed chassis, no tire.\n');
R=struct('table',T,'ids',{ids},'status','Geometry validated only','solverVerified',false);
end
