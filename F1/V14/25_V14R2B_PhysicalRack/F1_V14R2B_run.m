function report = F1_V14R2B_run(root,mode)
% First physical front-rack simulation. No plots, exportgraphics, or close_system.
% Mode SHORT (default): 0, -2, +2 mm. Mode FULL: 0,+/-2,+/-4 mm.
assert(nargin>=1&&isfolder(root),'Pass valid project root.');root=char(root);
if nargin<2||isempty(mode),mode='SHORT';end
mode=upper(char(mode));assert(any(strcmp(mode,{'SHORT','FULL'})), ...
    'Use SHORT or FULL mode');
if strcmp(mode,'SHORT'),travel_mm=[0;-2;2];
else,travel_mm=[0;-2;2;-4;4];end
pre=F1_V14R2B_preflight(root); %#ok<NASGU>
res=fullfile(root,'04_Results');mdl='F1_V14R2B_ALL_PhysicalRack';
assert(isfile(fullfile(res,[mdl '.slx'])), ...
    'Run F1_V14R2B_build(root) before this solver test.');
if ~bdIsLoaded(mdl),load_system(fullfile(res,[mdl '.slx']));end
assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
    'V14R2B model has unsaved edits; close without saving and reload.');
O=F1_V14O_config(root);C=O.C;G=F1_V14Q3_design(root);
TA=readtable(fullfile(res,'F1_V14R2A_Rack_Feasibility_FrontPair.csv'));
ids={'FL','FR','RL','RR'};
% Smooth force ramp (original V14) and later independent rack travel ramp.
t=(0:.025:12)';amp=zeros(size(t));
ind=t>=C.rampStart_s&t<C.rampEnd_s;
u=(t(ind)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
amp(ind)=u.^2.*(3-2*u);amp(t>=C.rampEnd_s)=1;
rackShape=zeros(size(t));moving=t>=5&t<6.5;
s=(t(moving)-5)/1.5;rackShape(moving)=s.^2.*(3-2*s);
rackShape(t>=6.5)=1;
tq=unique([0:.25:12,10.5:.10:11.5])';
last=tq>=10.5&tq<=11.5;
rows=table();baselineYaw=nan(1,4);baselineZ=nan(1,4);
fprintf('\n=== V14R2B PRISMATIC RACK: ACTUATED SIMSCAPE TEST ===\n');
fprintf('%d cases x 12s; motion +Y, 5.0..6.5 s ramp. No PNG generation.\n',numel(travel_mm));
for ci=1:numel(travel_mm)
    delta=travel_mm(ci);
    fprintf('[V14R2B] Solver %d/%d: rack %+g mm ...\n',ci,numel(travel_mm),delta);
    in=Simulink.SimulationInput(mdl);
    in=in.setVariable('F1_V14R2B_rack_cmd',timeseries(delta/1000*rackShape,t));
    for k=1:4
        in=in.setVariable(['F1_V14L_cmd_' ids{k}], ...
            timeseries(C.cornerSupport_N(k)*amp,t));
    end
    in=in.setModelParameter('StopTime','12');
    out=sim(in);
    rackPos=out.get('F1_V14R2B_rack_pos');
    assert(isa(rackPos,'timeseries'),'Rack position sensor timeseries missing');
    rk=vectorData(rackPos,tq);
    rack_y=1000*mean(rk(last,2));
    rack_error=rack_y-delta;
    yaw=nan(1,4);z=nan(1,4);worst=nan(1,4);overlap=nan(1,4);
    for k=1:4
        id=ids{k};
        rot=out.get(['F1_V14P_R_' id]);
        pos=out.get(['F1_V14L_pos_' id]);
        assert(isa(rot,'timeseries')&&isa(pos,'timeseries'), ...
            'Missing front/rear sensor timeseries for %s',id);
        xyz=vectorData(pos,tq);R=rotationData(rot,tq);
        angles=nan(numel(tq),1);gaps=nan(numel(tq),1);
        overlaps=false(numel(tq),1);
        for j=1:numel(tq)
            r=R(:,:,j);
            axle=r(:,2);angles(j)=atan2d(-axle(1),axle(2));
            assert(all(isfinite(r(:))) && abs(det(r)-1)<.02, ...
                'Invalid rotation matrix at %s t=%.3f',id,tq(j));
            width=C.baseParams.frontTireWidth_m;
            if startsWith(id,'R'),width=C.baseParams.rearTireWidth_m;end
            g=F1_V14Q3_tire_compound(xyz(j,:),r, ...
                C.baseParams.tireRadius_m,width,G.boxes);
            gaps(j)=1000*g.minSampledSignedDistance_m;
            overlaps(j)=g.sampledPrimitiveOverlap;
        end
        yaw(k)=mean(angles(last));z(k)=1000*mean(xyz(last,3));
        worst(k)=min(gaps);overlap(k)=100*mean(overlaps);
    end
    if ci==1,baselineYaw=yaw;baselineZ=z;end
    deltaYaw=yaw-baselineYaw;deltaZ=z-baselineZ;
    idx=find(abs(TA.RackTravel_mm-delta)<1e-7,1);
    assert(~isempty(idx),'V14R2A analytic reference %g mm not found.',delta);
    expected=[TA.FLYawChange_deg(idx),TA.FRYawChange_deg(idx)];
    err=deltaYaw(1:2)-expected;
    rows=[rows;table(delta,rack_y,rack_error,deltaYaw(1),deltaYaw(2), ...
        expected(1),expected(2),err(1),err(2), ...
        deltaZ(1),deltaZ(2),min(worst),max(overlap), ...
        'VariableNames',{'Command_mm','MeasuredRackY_mm','RackError_mm', ...
        'FLYawDelta_deg','FRYawDelta_deg', ...
        'AnalyticFLYaw_deg','AnalyticFRYaw_deg', ...
        'FLminusAnalytic_deg','FRminusAnalytic_deg', ...
        'FLWheelZChange_mm','FRWheelZChange_mm', ...
        'WorstFourCornerProxyGap_mm','MaxFourCornerOverlapPct'})]; %#ok<AGROW>
end
rackGood=all(abs(rows.RackError_mm)<=.25);
clearGood=all(rows.WorstFourCornerProxyGap_mm>=10 & ...
    rows.MaxFourCornerOverlapPct==0);
% Difference against simplified analytic rigid-kingpin rotation: advisory.
kinematicTol=.75;
yawGood=all(abs(rows.FLminusAnalytic_deg)<=kinematicTol & ...
    abs(rows.FRminusAnalytic_deg)<=kinematicTol);
report=struct('model',mdl,'mode',mode,'casesCompleted',numel(travel_mm), ...
    'results',rows,'solverCompleted',true,'rackMotionFollowedCommand',rackGood, ...
    'sampledTireChassisClearancePass',clearGood, ...
    'yawWithinPreliminaryAnalyticTolerance',yawGood, ...
    'analyticYawTolerance_deg',kinematicTol, ...
    'mechanismIsPrismaticWithIdealLengthConstraint',true, ...
    'realTwoBallTieRodsValidated',false, ...
    'rodArmCollisionsValidated',false,'ackermannValidated',false, ...
    'freeChassisValidated',false,'sourceModelsUnchanged',true);
base=fullfile(res,['F1_V14R2B_PhysicalRack_' mode]);
writetable(rows,[base '_Results.csv']);save([base '_Report.mat'],'report');
fprintf('\n=== V14R2B RACK MOTION / YAW / PROXY CLEARANCE ===\n');disp(rows);
fprintf('[PASS] %d/%d solver runs completed.\n',numel(travel_mm),numel(travel_mm));
if rackGood,fprintf('[PASS] Rack sensor tracks commanded movement within +/-0.25 mm.\n');
else,fprintf('[CHECK] Commanded-vs-measured rack displacement exceeds 0.25 mm.\n');end
if clearGood,fprintf('[PASS] Sampled primitive tire/chassis proxy gap >=10 mm.\n');
else,fprintf('[CHECK] Proxy gap <10 mm or overlap; inspect before proceeding.\n');end
if yawGood,fprintf('[PASS] Front yaw agrees within %.2f deg of analytic kingpin idealization.\n',kinematicTol);
else,fprintf('[CHECK] Front yaw differs from idealized V14R2A; inspect coordinate conventions and constraints.\n');end
fprintf('[LIMIT] No real two-ball tie-rod, steering rack compliance, Ackermann certification or CAD collision.\n');
fprintf('[SAFE] No figures/exportgraphics/automatic close_system; source SLX preserved.\n');
fprintf('[SAVE] %s_{Results.csv,Report.mat}\n',base);
fprintf('[DONE] V14R2B solver complete.\n');
end
function x=vectorData(ts,tq)
    a=double(ts.Data);tt=double(ts.Time(:));n=numel(tt);
    if ismatrix(a)&&isequal(size(a),[n 3]),v=a;
    elseif ismatrix(a)&&isequal(size(a),[3 n]),v=a.';
    elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n,v=reshape(a,3,n).';
    elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
        v=reshape(permute(a,[2 1 3]),3,n).';
    else,error('V14R2B:XYZ','XYZ signal shape unexpected: %s',mat2str(size(a)));end
    x=interp1(tt,v,tq,'linear','extrap');
    assert(all(isfinite(x(:))),'Non-finite XYZ signal');
end
function R=rotationData(ts,tq)
    a=double(ts.Data);tt=double(ts.Time(:));n=numel(tt);
    if size(a,1)==3 && size(a,2)==3 && size(a,3)==n,d=a;
    elseif size(a,1)==n&&size(a,2)==3&&size(a,3)==3,d=permute(a,[2 3 1]);
    elseif ismatrix(a)&&size(a,1)==n&&size(a,2)==9,d=reshape(a.',3,3,n);
    elseif n==1 && isequal(size(a),[3 3]),d=reshape(a,3,3,1);
    else,error('V14R2B:R','R shape unexpected: %s',mat2str(size(a)));end
    v=interp1(tt,reshape(d,9,n).',tq,'nearest','extrap');
    R=reshape(v.',3,3,numel(tq));
end
