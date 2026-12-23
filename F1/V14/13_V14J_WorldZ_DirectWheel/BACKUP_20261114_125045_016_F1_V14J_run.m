function report=F1_V14J_run(projectRoot,levels_N)
% V14J: Five independent solver runs with exact +World Z force and direct
% Transform Sensor wheel position. Retains V14I direct coilover force output.
% Measurements are FRAME-TO-FRAME, not tire-road contact or F1 validation.
if nargin<1,projectRoot=[];end
if nargin<2||isempty(levels_N),levels_N=[0 150 300 450 600];end
validateattributes(levels_N,{'numeric'}, ...
    {'vector','real','finite','nonnegative','<=',1000});
levels_N=unique(levels_N(:),'sorted');
assert(numel(levels_N)>=3 && levels_N(1)==0, ...
    'Use at least three levels including baseline zero.');
root=f1_v14f_project_root(projectRoot);
res=fullfile(root,'04_Results');
mdl='F1_V14J_FL_ExactWorldZ';
file=fullfile(res,[mdl '.slx']);
assert(isfile(file),'Run F1_V14J_build first.');
if ~bdIsLoaded(mdl),load_system(file);end
% Inspect physical ports, so the builder and runner agree even across masks.
forcePorts=string({simscape.connectionPortProperties( ...
    [mdl '/V14J_Exact_WorldZ_Force']).Name});
mode='Vector';
if any(startsWith(lower(forcePorts),'fz')),mode='Z';end
sensorPorts=string({simscape.connectionPortProperties( ...
    [mdl '/V14J_Wheel_Transform_Sensor']).Name});
sensorMode='p';
if ~any(strcmpi(sensorPorts,'p') | strcmpi(sensorPorts,'p_out'))
    sensorMode='z';
    assert(any(strcmpi(sensorPorts,'z') | strcmpi(sensorPorts,'z_out')), ...
        'No p or z output on V14J Transform Sensor.');
end
P=f1_v14f_config(root);
[t,~,~,pulse]=f1_v14h_force_profile(0);
N=numel(levels_N);
rec=cell(N,1);
for k=1:N
    force=levels_N(k)*pulse;
    if strcmp(mode,'Z')
        cmd=force;
    else
        cmd=[zeros(size(force)) zeros(size(force)) force];
    end
    input=Simulink.SimulationInput(mdl);
    input=input.setVariable('F1_V14J_force_cmd',timeseries(cmd,t));
    input=input.setModelParameter('StopTime','3', ...
        'SimscapeLogType','all','SimscapeLogName','simlog_V14J');
    fprintf('[V14J] Simulating EXACT +world Z force %.0f N ...\n',levels_N(k));
    output=sim(input);
    directPos=output.get('F1_V14J_wheel_position_m');
    directSpring=output.get('F1_V14I_coilover_force_N');
    assert(isa(directPos,'timeseries'), ...
        'V14J Transform Sensor did not produce timeseries.');
    assert(isa(directSpring,'timeseries'), ...
        'Original V14I coilover sensor did not produce timeseries.');
    [wheelZ,wheelXYZ]=extractDirectPosition(directPos,t,sensorMode);
    spring=sampleScalar(directSpring,t);
    logData=output.get('simlog_V14J');
    [tj,q]=jointAngle(logData,mdl,'Lower_Pivot_Revolute');
    lower=interp1(tj,q,t,'linear','extrap');
    proxy=zeros(size(t));
    for n=1:numel(t)
        r=rotateX(P.lowerBall-P.lowerIn,lower(n));
        proxy(n)=P.lowerIn(3)+r(3);
    end
    assert(all(isfinite(wheelZ)) && all(isfinite(spring)) && ...
        all(isfinite(proxy)),'Non-finite sensor data at %.1f N.',levels_N(k));
    rec{k}=struct('F_N',levels_N(k),'directZ_m',wheelZ, ...
        'directXYZ_m',wheelXYZ,'proxyZ_m',proxy,'coiloverForce_N',spring);
end
holdWindow=t>=1.70&t<=2.15;
base=rec{1};
Dz=zeros(N,1);Dproxy=zeros(N,1);Dspring=zeros(N,1);
Drift=zeros(N,1);Lateral=zeros(N,1);
for k=1:N
    dz=rec{k}.directZ_m-base.directZ_m;
    Dz(k)=mean(1000*dz(holdWindow));
    Dproxy(k)=mean(1000*(rec{k}.proxyZ_m(holdWindow) ...
        -base.proxyZ_m(holdWindow)));
    Dspring(k)=mean(rec{k}.coiloverForce_N(holdWindow) ...
        -base.coiloverForce_N(holdWindow));
    tt=t(holdWindow); zz=dz(holdWindow);
    if numel(tt)>1
        Drift(k)=mean(abs(1000*diff(zz)./diff(tt)));
    end
    if ~isempty(rec{k}.directXYZ_m)
        dp=rec{k}.directXYZ_m-base.directXYZ_m;
        Lateral(k)=mean(1000*hypot(dp(holdWindow,1),dp(holdWindow,2)));
    else
        Lateral(k)=NaN;
    end
end
rate=polyfit(Dz,levels_N,1);
fitted=polyval(rate,Dz);
R2=1-sum((levels_N-fitted).^2)/sum((levels_N-mean(levels_N)).^2);
assert(isfinite(rate(1)) && isfinite(R2),'Force/displacement fit invalid.');
Summary=table(levels_N,Dz,Dproxy,Dz-Dproxy,Dspring,Drift,Lateral, ...
    'VariableNames',{'CommandedWorldZ_N','HoldDirectWheelZ_mm', ...
    'HoldGeometricProxy_mm','DirectMinusProxy_mm', ...
    'HoldDeltaDirectCoiloverForce_N','HoldMeanAbsDrift_mmps', ...
    'MeanLateralXYDifference_mm'});
Telemetry=table(t,'VariableNames',{'Time_s'});
for k=1:N
    suffix=sprintf('%dN',round(levels_N(k)));
    Telemetry.(['DirectWheelDeltaZ_' suffix '_mm'])= ...
        1000*(rec{k}.directZ_m-base.directZ_m);
    Telemetry.(['ProxyWheelDeltaZ_' suffix '_mm'])= ...
        1000*(rec{k}.proxyZ_m-base.proxyZ_m);
    Telemetry.(['CoiloverForce_' suffix '_N'])=rec{k}.coiloverForce_N;
end
report=struct('model',mdl,'simulationSucceeded',true, ...
    'forceResolution','EXACT World Z in External Force and Torque block', ...
    'sensorType',sensorMode,'loadLevels_N',levels_N, ...
    'directWheelRate_Npermm',rate(1),'regressionR2',R2, ...
    'maxDirectVsProxyDelta_mm',max(abs(Dz-Dproxy)), ...
    'maxHoldDrift_mmps',max(Drift), ...
    'directCoiloverForceAvailable',true, ...
    'tireRoadContact',false,'preloadCalibrated',false, ...
    'fullF1Validated',false);
writetable(Summary,fullfile(res,'F1_V14J_ExactWorldZ_Summary.csv'));
writetable(Telemetry,fullfile(res,'F1_V14J_ExactWorldZ_Telemetry.csv'));
save(fullfile(res,'F1_V14J_ExactWorldZ_Report.mat'), ...
    'report','Summary','Telemetry','rec','P');
try
    f=figure('Name','V14J: World-Z Force and Direct Wheel Z','Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;plot(Dz,levels_N,'o-','LineWidth',1.2);grid on;
    xlabel('Direct wheel Z displacement (mm)');ylabel('World Z load (N)');
    title(sprintf('Direct sensor rate %.3f N/mm',rate(1)));
    nexttile;plot(levels_N,Dz,'o-',levels_N,Dproxy,'x--');grid on;
    xlabel('Force (N)');ylabel('Hold displacement (mm)');
    legend('Transform Sensor','Old geometric proxy','Location','best');
    nexttile;plot(levels_N,Dspring,'o-');grid on;
    xlabel('External force (N)');ylabel('Direct coilover sensor delta (N)');
    nexttile;plot(levels_N,Dz-Dproxy,'o-');grid on;
    xlabel('External force (N)');ylabel('Direct minus proxy (mm)');
    exportgraphics(f,fullfile(res,'F1_V14J_ExactWorldZ_Plots.png'), ...
        'Resolution',160);
catch ME
    warning('F1V14J:Plot','Plot export skipped: %s',ME.message);
end
fprintf('\n=== V14J EXACT WORLD-Z + DIRECT WHEEL SENSOR ===\n');
disp(Summary);
fprintf('[PASS] %d solver runs finished. Exact +world Z command.\n',N);
fprintf('Direct measured hold wheel rate: %.3f N/mm (R^2=%.5f)\n',rate(1),R2);
fprintf('Max mean direct-vs-proxy wheel displacement difference: %.4f mm\n', ...
    report.maxDirectVsProxyDelta_mm);
fprintf('Direct coilover sensor retained from V14I: YES\n');
fprintf('[LIMIT] Fixed chassis, no tire contact or calibrated spring preload.\n');
fprintf('[SAVE] Results: %s\n',res);
end

function [z,xyz]=extractDirectPosition(series,t,mode)
tp=double(series.Time(:)); d=double(squeeze(series.Data));
[tp,ia]=unique(tp,'stable');
if strcmp(mode,'z')
    dd=d(:);dd=dd(ia);z=interp1(tp,dd,t,'linear','extrap');
    xyz=[];return;
end
if size(d,1)==3 && size(d,2)==numel(series.Time)
    d=d.';
end
assert(size(d,1)==numel(series.Time) && size(d,2)==3, ...
    'XYZ Transform Sensor expected Nx3 samples; got %s.',mat2str(size(d)));
d=d(ia,:);
xyz=interp1(tp,d,t,'linear','extrap');z=xyz(:,3);
end
function vals=sampleScalar(series,t)
tp=double(series.Time(:)); v=double(series.Data(:));
[tp,ia]=unique(tp,'stable');v=v(ia);
assert(numel(tp)>1,'Sensor force has fewer than 2 samples.');
vals=interp1(tp,v,t,'linear','extrap');
end
function [tt,q]=jointAngle(logData,mdl,joint)
node=simscape.logging.findNode(logData,[mdl '/' joint]);
assert(~isempty(node),'Missing logged joint %s.',joint);
s=node.Rz.q.series;
tt=double(time(s));q=double(values(s,'Units','rad'));
tt=tt(:);q=q(:);
[tt,ia]=unique(tt,'stable');q=q(ia);
end
function r=rotateX(v,a)
c=cos(a);s=sin(a);
r=[v(1) c*v(2)-s*v(3) s*v(2)+c*v(3)];
end
