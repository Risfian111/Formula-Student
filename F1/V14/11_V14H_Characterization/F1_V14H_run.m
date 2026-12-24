function report=F1_V14H_run(projectRoot,forceLevels_N)
% F1_V14H_RUN Longer-held multi-load characterization of the validated V14G rig.
% MATLAB R2025b - no model build, save, or parameter edit.
%
% Usage:
%   report=F1_V14H_run;
%   report=F1_V14H_run([], [0 150 300 450 600]);
%
% APPROXIMATIONS:
% - World-frame vertical travel is PROXIED from the lower ball-joint position.
% - V14G applies a NEAR-vertical Internal Force (frame-to-frame attraction).
% - Spring force is RECONSTRUCTED, NOT directly sensed.
% - Fitted wheel rate is a quasi-static ESTIMATE, not validated F1 data.
if nargin<1,projectRoot=[];end
if nargin<2||isempty(forceLevels_N),forceLevels_N=[0 150 300 450 600];end
validateattributes(forceLevels_N,{'numeric'},{'real','finite','vector','>=',0,'<=',1000});
forceLevels_N=forceLevels_N(:).';
assert(numel(forceLevels_N)>=3 && any(forceLevels_N==0) && ...
    numel(unique(forceLevels_N))==numel(forceLevels_N), ...
    'Provide at least 3 distinct levels including 0 N.');
forceLevels_N=sort(forceLevels_N);
root=f1_v14f_project_root(projectRoot);
P=f1_v14f_config(root);
model='F1_V14G_FL_WheelLoad';
modelFile=fullfile(root,'04_Results',[model '.slx']);
assert(isfile(modelFile),'V14G model missing: %s',modelFile);
if ~bdIsLoaded(model),load_system(modelFile);end
% Each run uses a distinct SimulationInput variable override; never save SLX.
[t,~,~,~]=f1_v14h_force_profile(0);
T=table(t,'VariableNames',{'Time_s'});
N=numel(forceLevels_N);
results=cell(N,1);
for k=1:N
    F=forceLevels_N(k);
    [~,cmd,upward]=f1_v14h_force_profile(F);
    sinput=Simulink.SimulationInput(model);
    sinput=sinput.setVariable('F1_V14G_force_cmd',timeseries(cmd,t));
    sinput=sinput.setModelParameter('StopTime','3', ...
        'SimscapeLogType','all','SimscapeLogName','simlog_V14H');
    fprintf('[V14H] Simulating near-vertical %.0f N (hold through 2.25 s)...\n',F);
    out=sim(sinput);
    logData=out.get('simlog_V14H');
    [tLo,qLo]=jointAngle(logData,'Lower_Pivot_Revolute');
    [tR,qR]=jointAngle(logData,'Rocker_Revolute');
    % Interpolate to a common command time grid; allows different solver steps.
    assert(tLo(1)<=t(1)+1e-8 && tLo(end)>=t(end)-1e-8, ...
        'Lower pivot log does not span the complete simulation duration.');
    assert(tR(1)<=t(1)+1e-8 && tR(end)>=t(end)-1e-8, ...
        'Rocker log does not span the complete simulation duration.');
    lo=interp1(tLo,qLo,t,'linear');
    rock=interp1(tR,qR,t,'linear');
    n=numel(t); wheelZ=zeros(n,1);coilL=zeros(n,1);
    for j=1:n
        ball=P.lowerIn+rotateAroundX(P.lowerBall-P.lowerIn,lo(j));
        wheelZ(j)=ball(3)-P.lowerBall(3);
        tip=P.rockerPivot+rotateAroundX( ...
            P.rockerSpringTip-P.rockerPivot,rock(j));
        coilL(j)=norm(tip-P.chassisSpringMount);
    end
    % Direct sensor is not enabled: reconstruct force from actual joint poses.
    dLdt=gradient(coilL,t(2)-t(1));
    reconstructedForce=P.springStiffness_Npm*(P.coiloverNominalLength_m-coilL) ...
        -P.damping_NsPm*dLdt;
    results{k}=struct('load_N',F,'wheelZ_m',wheelZ,'coilL_m',coilL, ...
        'rockRad',rock,'qLowerRad',lo, ...
        'reconstructedCoilForce_N',reconstructedForce,'commandedUpward_N',upward);
    col=sprintf('WheelTravel_%dN_mm',round(F));
    T.(col)=1000*wheelZ;
end
ref=results{1};
assert(ref.load_N==0,'First load level must be baseline 0 N.');
holdMask=t>=1.70 & t<=2.15;
releaseMask=t>=2.80 & t<=3.00;
peakDelta=zeros(N,1);holdDelta=zeros(N,1);holdCoil=zeros(N,1);
holdRocker=zeros(N,1);driftVelocity=zeros(N,1);residual=zeros(N,1);
for k=1:N
    F=forceLevels_N(k);
    dz_mm=1000*(results{k}.wheelZ_m-ref.wheelZ_m);
    dl_mm=1000*(results{k}.coilL_m-ref.coilL_m);
    dq_deg=rad2deg(results{k}.rockRad-ref.rockRad);
    peakDelta(k)=max(abs(dz_mm));
    holdDelta(k)=mean(dz_mm(holdMask));
    holdCoil(k)=mean(dl_mm(holdMask));
    holdRocker(k)=mean(dq_deg(holdMask));
    residual(k)=mean(dz_mm(releaseMask));
    % Window mean rate is a heuristic for whether the longer hold settled.
    vel=gradient(dz_mm,t(2)-t(1)); % mm/s
    driftVelocity(k)=mean(abs(vel(holdMask)));
    name=sprintf('Difference_%dN_mm',round(F));
    T.(name)=dz_mm;
end
levels=forceLevels_N(:);
Tsummary=table(levels,holdDelta,holdCoil,holdRocker,peakDelta, ...
    driftVelocity,residual, ...
    'VariableNames',{'LoadCommand_N','MeanHoldDeltaWheel_mm', ...
    'MeanHoldDeltaCoilover_mm','MeanHoldDeltaRocker_deg', ...
    'MaxAbsoluteDifferentialWheel_mm','HoldMeanAbsDrift_mmps', ...
    'PostReleaseResidualWheel_mm'});
% Least squares fit across load levels, using mean DIFFERENTIAL deflection.
% A fit is only meaningful if the hold response is reasonably stationary.
coef=polyfit(holdDelta,levels,1);
pred=polyval(coef,holdDelta);
ssTot=sum((levels-mean(levels)).^2);
R2=1-sum((levels-pred).^2)/ssTot;
rate_Npermm=coef(1);
% Signed motion ratio is based on variation between the load levels.
ratioPoly=polyfit(holdDelta,holdCoil,1);
MR_from_hold=abs(ratioPoly(1));
meanDrift=max(driftVelocity);
settlingHeuristic=meanDrift<0.5; % engineering diagnostic, NOT certification
ratePositive=rate_Npermm>0;
assert(all(isfinite([rate_Npermm,R2,MR_from_hold,meanDrift])), ...
    'Non-finite fit: inspect load cases and simulation logs.');
report=struct('model',model,'simulationSucceeded',true, ...
    'loadLevels_N',levels,'holdWindow_s',[1.70 2.15], ...
    'fitWheelRate_Npermm',rate_Npermm,'fitR2',R2, ...
    'holdMotionRatio_abs',MR_from_hold, ...
    'geometryWheelRateEstimate_Npermm',P.springStiffness_Npm*0.5805^2/1000, ...
    'maxHoldMeanAbsDrift_mmps',meanDrift, ...
    'nearStationaryHeuristic',settlingHeuristic, ...
    'positiveForceToTravelSlope',ratePositive, ...
    'validAsF1SuspensionCalibration',false, ...
    'remarks',['Force direction is approximate; wheel travel is a lower-ball proxy; ' ...
    'coilover force is reconstructed, not sensed; ' ...
    'a hold-time regression is not a tire-road or full-vehicle validation.']);
folder=fullfile(root,'04_Results');
writetable(T,fullfile(folder,'F1_V14H_MultiLoad_Timeseries.csv'));
writetable(Tsummary,fullfile(folder,'F1_V14H_MultiLoad_Summary.csv'));
save(fullfile(folder,'F1_V14H_MultiLoad_Report.mat'), ...
    'report','T','Tsummary','results','P');
try
    fig=figure('Name','V14H - Multiple Loads / Dynamic Characterization','Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;hold on;
    for k=1:N
        plot(t,1000*(results{k}.wheelZ_m-ref.wheelZ_m),'DisplayName', ...
            sprintf('%g N',forceLevels_N(k)));
    end
    grid on;legend('Location','best');xlabel('Time (s)');
    ylabel('Differential wheel travel (mm)');title('Wheel response vs zero-load baseline');
    nexttile;hold on;
    for k=1:N
        plot(t,1000*(results{k}.coilL_m-ref.coilL_m),'DisplayName', ...
            sprintf('%g N',forceLevels_N(k)));
    end
    grid on;xlabel('Time (s)');ylabel('Coilover stroke difference (mm)');
    title('Pushrod / rocker transmission');
    nexttile;
    plot(holdDelta,levels,'o','MarkerSize',7,'LineWidth',1.2);hold on;
    xx=linspace(min(holdDelta),max(holdDelta),100);
    plot(xx,polyval(coef,xx),'--','LineWidth',1.2);grid on;
    xlabel('Hold wheel deflection (mm)');ylabel('Commanded load (N)');
    title(sprintf('Hold-time fit: %.2f N/mm, R^2=%.3f',rate_Npermm,R2));
    nexttile;
    plot(levels,driftVelocity,'o-','LineWidth',1.2);hold on;
    yline(0.5,'--','0.5 mm/s diagnostic');grid on;
    xlabel('Commanded load (N)');ylabel('Hold mean |velocity| (mm/s)');
    title('Has the response become nearly stationary?');
    exportgraphics(fig,fullfile(folder,'F1_V14H_MultiLoad_Plots.png'), ...
        'Resolution',150,'ContentType','image');
catch ME
    warning('F1V14H:Plots','Plot export could not complete: %s',ME.message);
end
fprintf('\n=== F1 V14H MULTI-LOAD CHARACTERIZATION ===\n');
disp(Tsummary);
fprintf('[PASS] %d solver runs completed on V14G without changing SLX.\n',N);
fprintf('Hold-time fitted load/travel slope: %.3f N/mm (R^2=%.4f)\n',rate_Npermm,R2);
fprintf('Geometric spring-based rate reference: %.3f N/mm\n', ...
    P.springStiffness_Npm*0.5805^2/1000);
fprintf('Hold-time coilover/wheel motion ratio: %.4f\n',MR_from_hold);
fprintf('Max hold mean |differential velocity|: %.3f mm/s\n',meanDrift);
if settlingHeuristic && ratePositive
    fprintf('[CHECK] Near-stationary hold heuristic satisfied (not a calibration certificate).\n');
else
    fprintf('[CAUTION] Hold may not be stationary or slope sign unexpected; do not interpret as static wheel rate.\n');
end
fprintf('[LIMIT] Force is near vertical; no tire contact, no calibrated preload.\n');
fprintf('[LIMIT] Wheel travel is a geometric proxy; force magnitude is a command.\n');
fprintf('[SAVE] Report/CSV/PNG in %s\n',folder);
end

function [t,q]=jointAngle(logData,jointName)
node=simscape.logging.findNode(logData, ...
    ['F1_V14G_FL_WheelLoad/' jointName]);
assert(~isempty(node),'Logged joint not found: %s',jointName);
s=node.Rz.q.series;
t=double(time(s));q=double(values(s,'Units','rad'));
t=t(:);q=q(:);
% Zero-crossing/solver logging can contain repeated timestamps.
[t,ia]=unique(t,'stable');
q=q(ia);
assert(numel(t)>1 && numel(t)==numel(q) && all(isfinite(q)), ...
    'Invalid logged data for %s',jointName);
end

function v=rotateAroundX(p,angle)
c=cos(angle);s=sin(angle);
v=[p(1), c*p(2)-s*p(3), s*p(2)+c*p(3)];
end
