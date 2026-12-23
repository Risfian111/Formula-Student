function report = F1_V14R2C_run(root,mode,outDir)
% Force-driven R2C test. No plots, exportgraphics, or model overwrites.
% Mode ZERO (recommended first): 0 mm. SHORT: 0, -2, +2. FULL: 0,+/-2,+/-4.
assert(nargin>=1&&isfolder(root),'Pass valid project root.');root=char(root);
if nargin<2||isempty(mode),mode='ZERO';end
mode=upper(char(mode));assert(any(strcmp(mode,{'ZERO','SHORT','FULL'})), ...
    'Use ZERO, SHORT or FULL mode');
if strcmp(mode,'ZERO'),travel_mm=0;
elseif strcmp(mode,'SHORT'),travel_mm=[0;-2;2];
else,travel_mm=[0;-2;2;-4;4];end
root=F1_V14R2C_setup(root);
if nargin<3
    outDir=fullfile(root,'runs',datestr(now,'yyyymmdd_HHMMSS_FFF'));mkdir(outDir);
end
assert(isfolder(outDir));
pre=F1_V14R2B_preflight(root); %#ok<NASGU>
res=fullfile(root,'04_Results');mdl='F1_V14R2C_ALL_ForceRack';
assert(isfile(fullfile(res,[mdl '.slx'])), ...
    'Run F1_V14R2C_build(root) before this solver test.');
if ~bdIsLoaded(mdl),load_system(fullfile(res,[mdl '.slx']));end
assert(strcmpi(get_param(mdl,'FileName'),fullfile(res,[mdl '.slx'])),'Shadowed SLX.');
assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
    'V14R2C model has unsaved edits; close without saving and reload.');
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
tq=(0:.05:12)';
last=tq>=10.5;
rows=table();baselineYaw=nan(1,4);baselineZ=nan(1,4);
fprintf('\n=== V14R2C PRISMATIC RACK: ACTUATED SIMSCAPE TEST ===\n');
fprintf('%d cases x 12s; motion +Y, 5.0..6.5 s ramp. No PNG generation.\n',numel(travel_mm));
for ci=1:numel(travel_mm)
    delta=travel_mm(ci);
    fprintf('[V14R2C] Solver %d/%d: rack %+g mm ...\n',ci,numel(travel_mm),delta);
    in=Simulink.SimulationInput(mdl);
    in=in.setVariable('F1_V14R2C_rack_cmd',timeseries(delta/1000*rackShape,t));
    for k=1:4
        in=in.setVariable(['F1_V14L_cmd_' ids{k}], ...
            timeseries(C.cornerSupport_N(k)*amp,t));
    end
    in=in.setModelParameter('StopTime','12');
    try
        out=sim(in);
    catch ME
        fprintf(2,'[R2C SOLVER ERROR] mode=%s, rack=%g mm\n',mode,delta);
        fprintf(2,'%s\n',getReport(ME,'extended','hyperlinks','off'));
        rethrow(ME);
    end
    rackPos=out.get('F1_V14R2C_rack_pos');
    forceTS=out.get('F1_V14R2C_force_N');
    assert(isa(forceTS,'timeseries'),'Force output logging missing');
    forceVec=double(forceTS.Data(:));
    maxAbsForce_N=max(abs(forceVec));
    tf=double(forceTS.Time(:));
    assert(numel(tf)==numel(forceVec) && all(isfinite([tf;forceVec])) && tf(1)<=1e-7 && ...
        tf(end)>=12-1e-7 && all(diff(tf)>=0),'Invalid force log.');
    forceSaturationPct=100*trapz(tf,double(abs(forceVec)>=249.9))/(tf(end)-tf(1));
    assert(isa(rackPos,'timeseries'),'Rack position sensor timeseries missing');
    rk=vectorData(rackPos,tq);
    rack_y=1000*mean(rk(last,2));
    rack_error=rack_y-delta;
    holdPeak=max(abs(1000*rk(last,2)-delta));
    holdDrift=polyfit(tq(last),1000*rk(last,2),1);
    save(fullfile(outDir,sprintf('%s_case%02d.mat',mode,ci)),'rackPos','forceTS','delta');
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
            assert(all(isfinite(r(:))) && abs(det(r)-1)<.02 && norm(r.'*r-eye(3),'fro')<.02, ...
                'Invalid rotation matrix at %s t=%.3f',id,tq(j));
            width=C.baseParams.frontTireWidth_m;
            if startsWith(id,'R'),width=C.baseParams.rearTireWidth_m;end
            g=F1_V14Q3_tire_compound(xyz(j,:),r, ...
                C.baseParams.tireRadius_m,width,G.boxes);
            gaps(j)=1000*g.minSampledSignedDistance_m;
            overlaps(j)=g.sampledPrimitiveOverlap;
        end
        save(fullfile(outDir,sprintf('%s_case%02d_%s.mat',mode,ci,id)),'rot','pos');
        yaw(k)=mean(angles(last));z(k)=1000*mean(xyz(last,3));
        worst(k)=min(gaps);overlap(k)=100*mean(overlaps);
    end
    if ci==1,baselineYaw=yaw;baselineZ=z;end
    deltaYaw=yaw-baselineYaw;deltaZ=z-baselineZ;
    idx=find(abs(TA.RackTravel_mm-delta)<1e-7,1);
    assert(~isempty(idx),'V14R2A analytic reference %g mm not found.',delta);
    expected=[TA.FLYawChange_deg(idx),TA.FRYawChange_deg(idx)];
    err=deltaYaw(1:2)-expected;
    rows=[rows;table(delta,rack_y,rack_error,holdPeak,holdDrift(1),maxAbsForce_N,forceSaturationPct,deltaYaw(1),deltaYaw(2), ...
        expected(1),expected(2),err(1),err(2), ...
        deltaZ(1),deltaZ(2),min(worst),max(overlap), ...
        'VariableNames',{'Command_mm','MeasuredRackY_mm','RackError_mm', ...
        'HoldPeakError_mm','HoldDrift_mmps','PeakAbsRackForce_N','ForceSaturation_pct', ...
        'FLYawDelta_deg','FRYawDelta_deg', ...
        'AnalyticFLYaw_deg','AnalyticFRYaw_deg', ...
        'FLminusAnalytic_deg','FRminusAnalytic_deg', ...
        'FLWheelZChange_mm','FRWheelZChange_mm', ...
        'WorstFourCornerProxyGap_mm','MaxFourCornerOverlapPct'})]; %#ok<AGROW>
end
rackGood=all(rows.HoldPeakError_mm<=.25 & abs(rows.HoldDrift_mmps)<=.10);
forceGood=all(rows.ForceSaturation_pct<=1 & rows.PeakAbsRackForce_N<=250.001);
symmetryGood=true;
for m=find(rows.Command_mm>0).'
    n=find(rows.Command_mm==-rows.Command_mm(m),1);
    symmetryGood=symmetryGood && abs(rows.FLYawDelta_deg(m)+rows.FRYawDelta_deg(n))<=.10 && ...
         abs(rows.FRYawDelta_deg(m)+rows.FLYawDelta_deg(n))<=.10;
end
clearGood=all(rows.WorstFourCornerProxyGap_mm>=10 & ...
    rows.MaxFourCornerOverlapPct==0);
% Difference against simplified analytic rigid-kingpin rotation: advisory.
kinematicTol=.20;
yawGood=all(abs(rows.FLminusAnalytic_deg)<=kinematicTol & ...
    abs(rows.FRminusAnalytic_deg)<=kinematicTol);
if any(rows.Command_mm~=0)
    ii=rows.Command_mm~=0;
    yawGood=yawGood && all(sign(rows.FLYawDelta_deg(ii))==sign(rows.AnalyticFLYaw_deg(ii))) && ...
        all(sign(rows.FRYawDelta_deg(ii))==sign(rows.AnalyticFRYaw_deg(ii)));
end
reviewPass=rackGood && clearGood && yawGood && symmetryGood && forceGood;
report=struct('reviewPass',reviewPass,'mirrorCheck',symmetryGood,'forceCheck',forceGood, ...
    'nonzeroTested',any(rows.Command_mm~=0),'model',mdl,'mode',mode,'casesCompleted',numel(travel_mm), ...
    'results',rows,'solverCompleted',true,'rackMotionFollowedCommand',rackGood, ...
    'sampledTireChassisClearancePass',clearGood, ...
    'yawWithinPreliminaryAnalyticTolerance',yawGood, ...
    'analyticYawTolerance_deg',kinematicTol, ...
    'mechanismIsPrismaticWithIdealLengthConstraint',true, ...
    'forceDrivenPD',true,'PDGainsProvisional',true, ...
    'realTwoBallTieRodsValidated',false, ...
    'rodArmCollisionsValidated',false,'ackermannValidated',false, ...
    'freeChassisValidated',false,'sourceModelsUnchanged',true);
base=fullfile(outDir,['F1_V14R2C_ForceRack_' mode]);
writetable(rows,[base '_Results.csv']);save([base '_Report.mat'],'report');
fprintf('\n=== V14R2C RACK MOTION / YAW / PROXY CLEARANCE ===\n');disp(rows);
fprintf('[SOLVER] %d/%d runs completed (not necessarily a mechanics PASS).\n',numel(travel_mm),numel(travel_mm));
if rackGood,fprintf('[PASS] Rack sensor tracks commanded movement within +/-0.25 mm.\n');
else,fprintf('[CHECK] Commanded-vs-measured rack displacement exceeds 0.25 mm.\n');end
if clearGood,fprintf('[PASS] Sampled primitive tire/chassis proxy gap >=10 mm.\n');
else,fprintf('[CHECK] Proxy gap <10 mm or overlap; inspect before proceeding.\n');end
if yawGood,fprintf('[PASS] Front yaw agrees within %.2f deg of analytic kingpin idealization.\n',kinematicTol);
else,fprintf('[CHECK] Front yaw differs from idealized V14R2A; inspect coordinate conventions and constraints.\n');end
fprintf('[LIMIT] No real two-ball tie-rod, steering rack compliance, Ackermann certification or CAD collision.\n');
fprintf('[SAFE] No figures/exportgraphics/automatic close_system; source SLX preserved.\n');
fprintf('[SAVE] %s_{Results.csv,Report.mat}\n',base);
fprintf('[GATE] solver=%d rack=%d clearance=%d yaw=%d. ALL must be 1 to advance.\n', ...
    report.solverCompleted,report.rackMotionFollowedCommand, ...
    report.sampledTireChassisClearancePass,report.yawWithinPreliminaryAnalyticTolerance);
fprintf('[REVIEW] force=%d mirror=%d combined=%d. ZERO is a baseline only.\n',forceGood,symmetryGood,reviewPass);
fprintf('[DONE] V14R2C solver complete.\n');
end
function x=vectorData(ts,tq)
    a=double(ts.Data);tt=double(ts.Time(:));n=numel(tt);
    if ismatrix(a)&&isequal(size(a),[n 3]),v=a;
    elseif ismatrix(a)&&isequal(size(a),[3 n]),v=a.';
    elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n,v=reshape(a,3,n).';
    elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
        v=reshape(permute(a,[2 1 3]),3,n).';
    else,error('V14R2C:XYZ','XYZ signal shape unexpected: %s',mat2str(size(a)));end
    assert(all(isfinite([tt;v(:)])) && all(diff(tt)>=0) && tt(1)<=0 && tt(end)>=12-1e-7,'Incomplete XYZ log');
    [tt,ix]=unique(tt,'last');x=interp1(tt,v(ix,:),min(tq,tt(end)),'linear');
    assert(all(isfinite(x(:))),'Non-finite XYZ signal');
end
function R=rotationData(ts,tq)
    a=double(ts.Data);tt=double(ts.Time(:));n=numel(tt);
    if size(a,1)==3 && size(a,2)==3 && size(a,3)==n,d=a;
    elseif size(a,1)==n&&size(a,2)==3&&size(a,3)==3,d=permute(a,[2 3 1]);
    elseif ismatrix(a)&&size(a,1)==n&&size(a,2)==9,d=reshape(a.',3,3,n);
    elseif n==1 && isequal(size(a),[3 3]),d=reshape(a,3,3,1);
    else,error('V14R2C:R','R shape unexpected: %s',mat2str(size(a)));end
    assert(all(isfinite([tt;d(:)])) && all(diff(tt)>=0) && tt(1)<=0 && tt(end)>=12-1e-7,'Incomplete rotation log');
    [tt,ix]=unique(tt,'last');q=reshape(d,9,n).';
    v=interp1(tt,q(ix,:),min(tq,tt(end)),'nearest');
    R=reshape(v.',3,3,numel(tq));
end
