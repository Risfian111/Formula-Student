function report=F1_V14P_run(root)
% F1_V14P_RUN Empirical 3D camber/toe frame-angle changes vs wheel travel.
% Excites ONE CORNER at a time. All other supports retain static baseline.
% No model sources, preload, hardpoints or original .slx are altered.
if nargin<1||isempty(root),error('Pass explicit project root.');end
O=F1_V14O_config(root); C=O.C; ids=O.ids;
name='F1_V14P_ALL_3D_Kinematics';
modelFile=fullfile(O.results,[name '.slx']);
assert(isfile(modelFile),'Run F1_V14P_build(root) first.');
wasLoaded=bdIsLoaded(name);
if ~wasLoaded,load_system(modelFile);end
for i=1:4
  assert(getSimulinkBlockHandle([name '/' ids{i} '_V14P_Rotation_Log'])>0,...
      'Rotation logger absent on %s.',ids{i});
end
scenarios=struct('corner',{'BASELINE'},'offset',{0});
for k=1:4
    for offset=[-1150,-600,600,1150]
        scenarios(end+1)=struct('corner',ids{k},'offset',offset); %#ok<AGROW>
    end
end
t=(0:0.02:C.stop_s)';
u=zeros(size(t));
idx=t>=C.rampStart_s & t<C.rampEnd_s;
r=(t(idx)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(idx)=r.^2.*(3-2*r);u(t>=C.rampEnd_s)=1;
results=table();baseline=[];
fprintf('\n=== V14P 3D WHEEL-FRAME ORIENTATION AUDIT ===\n');
fprintf('[LIMIT] Chassis fixed, wheel frame on upright, no tire contact or compliance.\n');
for si=1:numel(scenarios)
    target=scenarios(si).corner;
    offset=scenarios(si).offset;
    fprintf('[V14P] Solver %d/%d: %s %+g N, soft stops ON ...\n',...
        si,numel(scenarios),target,offset);
    in=Simulink.SimulationInput(name);
    for k=1:4
        id=ids{k};amp=C.cornerSupport_N(k);
        if strcmp(id,target),amp=amp+offset;end
        assert(amp>0&&amp<O.maxTotalSupport_N,...
            'Support command outside validation range: %s %.3f N.',id,amp);
        in=in.setVariable(['F1_V14L_cmd_' id],timeseries(amp*u,t));
    end
    in=in.setModelParameter('StopTime',num2str(C.stop_s));
    out=sim(in);
    signals=struct();
    for k=1:4
        id=ids{k};
        tsR=out.get(['F1_V14P_R_' id]);
        tsP=out.get(['F1_V14L_pos_' id]);
        assert(isa(tsR,'timeseries')&&isa(tsP,'timeseries'),...
            'Missing rotation or position timeseries for %s',id);
        [tt,camber,toe]=extractAngles(tsR);
        camber=interp1(tt,camber,t,'linear','extrap');
        toe=interp1(tt,toe,t,'linear','extrap');
        xyz=extractXYZ(tsP,t);
        assert(all(isfinite([camber;toe]))&&all(isfinite(xyz(:))),...
            'Nonfinite kinematics telemetry %s',id);
        signals.(id)=struct('p',xyz,'camber',camber,'toe',toe);
    end
    if si==1
        baseline=signals;
        continue;
    end
    k=find(strcmp(ids,target),1);id=ids{k};
    dP=signals.(id).p-baseline.(id).p;
    dz=1000*dP(:,3);
    dCamber=signals.(id).camber-baseline.(id).camber;
    dToe=signals.(id).toe-baseline.(id).toe;
    holdWindow=t>=C.holdStart_s&t<=C.holdEnd_s;
    z=mean(dz(holdWindow));
    camber=mean(dCamber(holdWindow));
    toe=mean(dToe(holdWindow));
    drift=mean(abs(diff(dz(holdWindow))./diff(t(holdWindow))));
    camberSlope=NaN;toeSlope=NaN;
    if abs(z)>0.1
        camberSlope=camber/z;toeSlope=toe/z;
    end
    otherMax=0;
    for j=1:4
        if j==k,continue;end
        oth=ids{j};
        dd=signals.(oth).p-baseline.(oth).p;
        otherMax=max(otherMax,max(abs(dd(:,3)))*1000);
    end
    line=table(string(id),offset,z,camber,toe,camberSlope,toeSlope,drift,otherMax,...
        'VariableNames',{'Corner','SignedOffset_N','HoldDeltaWheelZ_mm',...
        'HoldCamberChange_deg','HoldToeChange_deg',...
        'CamberChange_degPermm','BumpSteer_degPermm',...
        'HoldDrift_mmps','OtherCornerMaxDeltaZ_mm'});
    results=[results;line]; %#ok<AGROW>
end
report=struct();
report.model=name;report.source='Repaired V14O model, plus direct R matrix sensing';
report.nCompletedSimulations=numel(scenarios);
report.solverVerified=true;
report.table=results;
report.validationLimits=['Frame-orientation changes on simplified upright geometry; ' ...
    'not real tire camber, full steering caster/KPI geometry, compliance, ' ...
    'or verified collision clearance.'];
report.rearChassisCollisionCleared=false;
report.chassisFree=false;
report.tireRoadContact=false;
fn=fullfile(O.results,'F1_V14P_3D_Kinematics');
writetable(results,[fn '_Results.csv']);
save([fn '_Report.mat'],'report');
fprintf('\n=== V14P ESTIMATED 3D CAMBER / TOE CHANGES ===\n');
disp(results);
fprintf('[PASS] %d/%d solver runs. Direct 3D wheel-frame rotation matrices used.\n',...
    numel(scenarios),numel(scenarios));
fprintf('[CHECK] Rear AABB overlap from V14O still requires actual CAD inspection.\n');
fprintf('[SAVE] %s_Results.csv and report MAT\n',fn);
if ~wasLoaded,close_system(name,0);end
end

function [tt,camber,toe]=extractAngles(ts)
% Transform Sensor R maps F axes into B axes (wheel frame to chassis).
tt=double(ts.Time(:));n=numel(tt);
a=double(ts.Data);
sz=size(a);
if ndims(a)==3&&sz(1)==3&&sz(2)==3&&sz(3)==n
    data=a;
elseif ndims(a)==3&&sz(1)==n&&sz(2)==3&&sz(3)==3
    data=permute(a,[2 3 1]);
elseif ismatrix(a)&&n==1&&isequal(sz,[3 3])
    data=reshape(a,3,3,1);
elseif ismatrix(a)&&size(a,1)==n&&size(a,2)==9
    data=reshape(a.',3,3,n);
else
    error('Unexpected R matrix timeseries shape %s for %d samples.',...
        mat2str(sz),n);
end
camber=zeros(n,1);toe=zeros(n,1);
for i=1:n
    R=data(:,:,i);
    if ~all(isfinite(R(:)))||norm(R.'*R-eye(3),'fro')>0.02
        error('Invalid rotation matrix near t = %.3f s.',tt(i));
    end
    axle=R(:,2);
    % Rotation about chassis X (lean) and Z (yaw) of the upright Y-axis.
    % These are geometric frame-angle indicators, not tire sign conventions.
    camber(i)=atan2d(axle(3),hypot(axle(1),axle(2)));
    toe(i)=atan2d(-axle(1),axle(2));
end
camber=unwrap(deg2rad(camber))*180/pi;
toe=unwrap(deg2rad(toe))*180/pi;
end

function xyz=extractXYZ(ts,t)
a=double(ts.Data);t0=double(ts.Time(:));
if size(a,1)==numel(t0)&&size(a,2)==3
    v=a;
elseif size(a,2)==numel(t0)&&size(a,1)==3
    v=a.';
else
    error('Unexpected XYZ signal shape: %s',mat2str(size(a)));
end
xyz=interp1(t0,v,t,'linear','extrap');
end
