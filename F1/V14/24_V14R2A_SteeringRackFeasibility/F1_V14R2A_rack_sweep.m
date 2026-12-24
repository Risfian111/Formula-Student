function report = F1_V14R2A_rack_sweep(root, rackTravel_mm)
% V14R2A read-only ANALYTIC rack feasibility sweep.
% The tire/upright is rotated around the upper-to-lower-ball-joint axis.
% Tie-rod length remains constant while inboard rack pickups translate +Y.
% Suspension heave, caster trail compliance and dynamic steering loads are
% intentionally held out; this is NOT a Simscape steering actuation test.
if nargin<2 || isempty(rackTravel_mm)
    rackTravel_mm = -8:2:8;
end
validateattributes(rackTravel_mm, {'numeric'}, {'real','finite','vector'});
rackTravel_mm = double(rackTravel_mm(:));
assert(numel(rackTravel_mm)>=3 && numel(rackTravel_mm)<=101, ...
    'Provide 3..101 rack-travel samples.');
assert(any(abs(rackTravel_mm)<1e-10), ...
    'The sweep must include zero to define the nominal steering angle.');
assert(all(abs(rackTravel_mm)<=15), ...
    'Limit preliminary rack travel to +/-15 mm.');
pre = F1_V14R2A_preflight(root); %#ok<NASGU>
res = fullfile(char(root),'04_Results');
H = readtable(fullfile(res,'V14C2_Candidate_Hardpoints.csv'));
ids = {'FL','FR'};
rows = cell(numel(ids)*numel(rackTravel_mm),8);
rr = 0;
fprintf('\n=== V14R2A ANALYTIC STEERING RACK FEASIBILITY ===\n');
fprintf('[INFO] Front pickup translation: chassis +Y, constant rod length.\n');
fprintf('[INFO] Upright rotates about the upper/lower ball joint axis.\n');
for i=1:numel(ids)
    id=ids{i};
    U=pt(id,'UpperBallJoint'); B=pt(id,'LowerBallJoint');
    R=pt(id,'SteeringLinkIn'); T=pt(id,'SteeringLinkOut');
    kp=(U-B)/norm(U-B); L=norm(T-R);
    for j=1:numel(rackTravel_mm)
        delta=rackTravel_mm(j)/1000;
        Rshift=R+[0 delta 0];
        f=@(a) norm(rotateAxis(T,B,kp,a)-Rshift)-L;
        angles=linspace(-25,25,2001)*pi/180;
        vals=arrayfun(f,angles);
        crossings=find(vals(1:end-1).*vals(2:end)<=0);
        success=false; rootval=NaN;
        if abs(delta)<1e-12
            rootval=0;success=true;
        elseif ~isempty(crossings)
            % Select the physically continuous, closest-to-nominal branch.
            mid=abs(angles(crossings)+angles(crossings+1))/2;
            [~,order]=sort(mid);
            for c=order(:)'
                idx=crossings(c);
                try
                    rootval=fzero(f,[angles(idx),angles(idx+1)]);
                    if abs(rootval)<=25*pi/180 + 1e-9
                        success=true;break;
                    end
                catch
                    % Search the next bracket instead of accepting bad data.
                end
            end
        end
        if success
            nForward=rotateVector([1 0 0],kp,rootval);
            yaw=atan2d(nForward(2),nForward(1));
            outer=rotateAxis(T,B,kp,rootval);
            rodResidual_mm=1000*(norm(outer-Rshift)-L);
            if abs(rodResidual_mm)>0.01
                success=false; yaw=NaN;
            end
        else
            yaw=NaN; rodResidual_mm=NaN;
        end
        rr=rr+1;
        rows(rr,:)={string(id),rackTravel_mm(j),yaw, ...
            rootval*180/pi,rodResidual_mm,1000*L,success, ...
            1000*norm(cross(T-B,kp))};
    end
end
T=cell2table(rows,'VariableNames',{'Corner','RackTravel_mm', ...
    'EstimatedWheelYawChange_deg','KingpinRotation_deg', ...
    'TieRodLengthResidual_mm','NominalTieRodLength_mm', ...
    'RootFound','SteeringArmLever_mm'});
idxL=T.Corner=="FL";idxR=T.Corner=="FR";
L=T(idxL,:);Rr=T(idxR,:);
assert(all(abs(L.RackTravel_mm-Rr.RackTravel_mm)<1e-12), ...
    'Rack sampling mismatch.');
A=table(L.RackTravel_mm,L.EstimatedWheelYawChange_deg, ...
    Rr.EstimatedWheelYawChange_deg, ...
    L.EstimatedWheelYawChange_deg-Rr.EstimatedWheelYawChange_deg, ...
    'VariableNames',{'RackTravel_mm','FLYawChange_deg', ...
    'FRYawChange_deg','FLminusFR_deg'});
small=abs(A.RackTravel_mm)<=4;
valid=all(T.RootFound) && all(isfinite(T.EstimatedWheelYawChange_deg));
maxangle=max(abs(T.EstimatedWheelYawChange_deg),[],'omitnan');
if ~isfinite(maxangle),maxangle=NaN;end
report=struct('modelBaseline','F1_V14R1_ALL_DualBranchAArm', ...
    'method','Constant-length sphere intersect rotated steering-arm path', ...
    'rackTravel_mm',rackTravel_mm,'fullTable',T,'pairTable',A, ...
    'allRootsFound',valid,'maxEstimatedYaw_deg',maxangle, ...
    'simscapeSolverRuns',0,'actualSteeringRackPresent',false, ...
    'heaveBumpSteerVerified',false,'rackDynamicsVerified',false, ...
    'noSourceFilesModified',true);
output=fullfile(res,'F1_V14R2A_Rack_Feasibility');
writetable(T,[output '_All.csv']);
writetable(A,[output '_FrontPair.csv']);
save([output '_Report.mat'],'report');
fprintf('\n--- Front wheel yaw vs rack travel (analytic, degrees) ---\n');
disp(A);
if valid
    fprintf('[PASS] All %d analytically requested root solutions found.\n',height(T));
else
    fprintf('[CHECK] One or more rack positions have no solution in +/-25 deg.\n');
end
fprintf('[INFO] Max nominal static wheel yaw magnitude: %.4f deg.\n',maxangle);
if any(small)
    fprintf('[INFO] Front steering asymmetry for +/-4mm range is in CSV.\n');
end
fprintf('[LIMIT] Not an actuated Simscape rack, no force/torque or dynamic bump steer.\n');
fprintf('[LIMIT] No wheel/rod/chassis CAD clearance, Ackermann geometry unverified.\n');
fprintf('[SAVE] %s_{All,FrontPair}.csv + MAT\n',output);
    function p=pt(id,label)
        sel=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),label);
        assert(nnz(sel)==1,'Missing/duplicate hardpoint: %s/%s',id,label);
        p=[H.X_m(sel),H.Y_m(sel),H.Z_m(sel)];
    end
end
function p=rotateAxis(P,C,a,theta)
    p=C+rotateVector(P-C,a,theta);
end
function v=rotateVector(v0,a,t)
    v=v0*cos(t)+cross(a,v0)*sin(t)+a*dot(a,v0)*(1-cos(t));
end
