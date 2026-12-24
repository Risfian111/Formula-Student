function report=F1_V14L_run(root,selection)
% F1_V14L_RUN Validates ALL FOUR 3-D closed-loop branches and direct sensors.
% Uses two runs: 0 N reference and simultaneous assumed static support loads.
% Does not modify/save the assembled SLX. Front/rear preload is NOT certified.
if nargin<1,root=[];end
if nargin<2||isempty(selection),selection='ALL';end
selection=upper(char(selection));
C=F1_V14L_config(root);
if strcmp(selection,'ALL'),ids=C.ids;else
    assert(any(strcmp(selection,C.ids)),'Use ALL, FL, FR, RL or RR.');
    ids={selection};
end
mdl=['F1_V14L_' selection '_FixedChassis'];
file=fullfile(C.results,[mdl '.slx']);
assert(isfile(file),'Build first: F1_V14L_build(root,''%s'')',selection);
if ~bdIsLoaded(mdl),load_system(file);end
for k=1:numel(ids)
    id=ids{k};
    coil=[mdl '/' id '_Coilover_Spring_Damper'];
    ext=[mdl '/' id '_WorldZ_Support_Force'];
    sensor=[mdl '/' id '_Wheel_Transform_Sensor'];
    assert(getSimulinkBlockHandle(coil)>0 && getSimulinkBlockHandle(ext)>0 && ...
        getSimulinkBlockHandle(sensor)>0, 'Required %s blocks missing.',id);
    assert(strcmpi(get_param(ext,'ForceResolutionFrame'),'World'), ...
        '%s external force is not resolved in world frame.',id);
end
% All runs share the same clock vector and ramp schedule.
t=(0:.02:C.stop_s)';
u=zeros(size(t));rise=t>=C.rampStart_s & t<C.rampEnd_s;
r=(t(rise)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(rise)=r.^2.*(3-2*r);u(t>=C.rampEnd_s)=1;
rec=cell(2,1);
for trial=1:2
    doLoad=(trial==2);
    if doLoad
        fprintf('[V14L] Solving %s: STATIC SUPPORT candidate (all selected corners)...\n',selection);
    else
        fprintf('[V14L] Solving %s: 0 N baseline...\n',selection);
    end
    in=Simulink.SimulationInput(mdl);
    for k=1:numel(ids)
        id=ids{k};ix=find(strcmp(C.ids,id));
        amplitude=0;
        if doLoad,amplitude=C.cornerSupport_N(ix);end
        var=['F1_V14L_cmd_' id];
        in=in.setVariable(var,timeseries(amplitude*u,t));
    end
    in=in.setModelParameter('StopTime',num2str(C.stop_s));
    try
        out=sim(in);
    catch ME
        fprintf(2,'[V14L] Solver failed during %s trial.\n', ...
            conditional(doLoad,'loaded','baseline'));
        rethrow(ME);
    end
    result=struct();
    for k=1:numel(ids)
        id=ids{k};
        ps=out.get(['F1_V14L_pos_' id]);
        cs=out.get(['F1_V14L_coil_' id]);
        assert(isa(ps,'timeseries')&&isa(cs,'timeseries'), ...
            '%s direct position or spring force not logged.',id);
        R=struct();R.xyz_m=sampleXYZ(ps,t);R.coilForce_N=sampleScalar(cs,t);
        assert(all(isfinite(R.xyz_m(:)))&&all(isfinite(R.coilForce_N)), ...
            '%s has nonfinite data.',id);
        result.(id)=R;
    end
    rec{trial}=result;
end
holdMask=t>=C.holdStart_s & t<=C.holdEnd_s;
idxList=zeros(numel(ids),1);err=zeros(numel(ids),1);
loadedZ=zeros(numel(ids),1);baseZ=zeros(numel(ids),1);
deltaZ=zeros(numel(ids),1);xy=zeros(numel(ids),1);
coilDiff=zeros(numel(ids),1);drift=zeros(numel(ids),1);
cornerLabels=strings(numel(ids),1);status=strings(numel(ids),1);
for k=1:numel(ids)
    id=ids{k};ix=find(strcmp(C.ids,id));idxList(k)=ix;
    cornerLabels(k)=string(id);
    b=rec{1}.(id);a=rec{2}.(id);
    loadedZ(k)=mean(a.xyz_m(holdMask,3))*1000;
    baseZ(k)=mean(b.xyz_m(holdMask,3))*1000;
    deltaZ(k)=loadedZ(k)-baseZ(k);
    nominalZ=(getWheelZ(C.hardpoints,id)-C.baseParams.cgHeight_m)*1000;
    err(k)=loadedZ(k)-nominalZ;
    coilDiff(k)=mean(a.coilForce_N(holdMask)-b.coilForce_N(holdMask));
    diffXY=a.xyz_m(:,1:2)-b.xyz_m(:,1:2);
    xy(k)=mean(1000*hypot(diffXY(holdMask,1),diffXY(holdMask,2)));
    q=t(holdMask);z=a.xyz_m(holdMask,3);
    drift(k)=mean(abs(1000*diff(z)./diff(q)));
    status(k)="ESTIMATE ONLY";
    if strcmp(id,'FL'),status(k)="V14K SEEDED - RECHECK";end
end
Summary=table(cornerLabels,C.cornerSupport_N(idxList), ...
    C.cornerNaturalLength_m(idxList)*1000,loadedZ,err,deltaZ, ...
    coilDiff,drift,xy,status, ...
    'VariableNames',{'Corner','AssumedSupport_N','NaturalLength_mm', ...
     'LoadedWheelZRelativeChassis_mm','ErrorFromNominalPose_mm', ...
     'LoadedMinusZeroSupportZ_mm','DeltaDirectCoiloverForce_N', ...
     'HoldDrift_mmps','LateralShiftFromBaseline_mm','CalibrationStatus'});
report=struct();report.model=mdl;report.corners=ids;
report.solverPassed=true;report.fixedCommonChassis=true;
report.springRate_Npm=C.springRate_Npm;
report.frontPreloadReadFromV14K=true;
report.otherCornersCalibrated=false;
report.roadContact=false;report.freeChassis=false;
report.trueRideHeightCertified=false;
report.summary=Summary;report.supportSource='642kg sprung, 45pct front, left-right symmetric hypothesis';
Telemetry=table(t,'VariableNames',{'Time_s'});
for k=1:numel(ids)
    id=ids{k};
    A=rec{2}.(id);B=rec{1}.(id);
    Telemetry.(['WheelZ_' id '_mm'])=1000*A.xyz_m(:,3);
    Telemetry.(['WheelDeltaLoadedVsZero_' id '_mm'])=1000*(A.xyz_m(:,3)-B.xyz_m(:,3));
    Telemetry.(['CoiloverForce_' id '_N'])=A.coilForce_N;
end
prefix=['F1_V14L_' selection];
writetable(Summary,fullfile(C.results,[prefix '_FourCorner_Summary.csv']));
writetable(Telemetry,fullfile(C.results,[prefix '_Telemetry.csv']));
save(fullfile(C.results,[prefix '_Report.mat']),'report','Summary','Telemetry','rec','C');
try
    f=figure('Name',['V14L ' selection ' four-corner fixed-chassis response'], ...
        'Color','w','Visible','on');
    tiledlayout(2,1,'TileSpacing','compact');
    nexttile;hold on;
    for k=1:numel(ids)
        id=ids{k};A=rec{2}.(id);
        plot(t,1000*A.xyz_m(:,3),'DisplayName',id,'LineWidth',1.1);
    end
    xlabel('Time (s)');ylabel('Wheel Z relative to chassis (mm)');
    title('Transform Sensor direct measurement');grid on;legend('show');
    nexttile;hold on;
    for k=1:numel(ids)
        id=ids{k};A=rec{2}.(id);
        plot(t,A.coilForce_N,'DisplayName',id,'LineWidth',1.1);
    end
    xlabel('Time (s)');ylabel('Direct coilover force (N)');
    title('Spring and Damper Force measurement');grid on;legend('show');
    try,disableDefaultInteractivity(gca);catch,end
    exportgraphics(f,fullfile(C.results,[prefix '_Plots.png']),'Resolution',160);
catch ME
    warning('V14L:Plot','Plot export skipped: %s',ME.message);
end
fprintf('\n=== V14L %s SHARED-CHASSIS SUSPENSION TEST ===\n',selection);
disp(Summary);
fprintf('[PASS] %d corner branches solved in both baseline and loaded cases.\n',numel(ids));
fprintf('[CHECK] Maximum |nominal wheel Z error| %.3f mm; drift %.3f mm/s\n', ...
    max(abs(err)),max(drift));
fprintf('[LIMIT] Only FL preload is based on V14K. No tire contact/free chassis.\n');
fprintf('[SAVE] Summary/telemetry/MAT/PNG to %s\n',C.results);
end

function x=sampleXYZ(ts,t)
tr=double(ts.Time(:));d=double(squeeze(ts.Data));
if size(d,1)==3 && size(d,2)==numel(tr),d=d.';end
assert(size(d,1)==numel(tr)&&size(d,2)==3, ...
    'Transform Sensor XYZ expected Nx3, got %s',mat2str(size(d)));
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2,'Too few wheel sensor time samples.');
x=interp1(tr,d(ia,:),t,'linear','extrap');
end
function x=sampleScalar(ts,t)
tr=double(ts.Time(:));d=double(ts.Data(:));
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2,'Too few coilover force time samples.');
x=interp1(tr,d(ia),t,'linear','extrap');
end
function z=getWheelZ(H,id)
sel=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),'WheelCentre');
assert(nnz(sel)==1,'WheelCentre hardpoint %s missing',id);
z=H.Z_m(sel);
end
function s=conditional(b,t,f)
if b,s=t;else,s=f;end
end
