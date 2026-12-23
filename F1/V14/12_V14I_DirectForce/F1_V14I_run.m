function report = F1_V14I_run(projectRoot, forceLevels_N)
% F1_V14I_RUN - Compare Simscape spring-force sensor vs reconstructed force.
% Uses separate V14I model; five independent SimulationInput force commands.
% World motion remains a lower-ball geometric proxy; external force NEAR vertical.
if nargin < 1, projectRoot = []; end
if nargin < 2 || isempty(forceLevels_N), forceLevels_N = [0 150 300 450 600]; end
validateattributes(forceLevels_N,{'numeric'}, ...
    {'vector','real','finite','nonnegative','<=',1000});
forceLevels_N = unique(forceLevels_N(:),'sorted');
assert(numel(forceLevels_N)>=3 && forceLevels_N(1)==0, ...
    'Supply at least 3 force levels, including 0 N.');
root = f1_v14f_project_root(projectRoot);
P = f1_v14f_config(root);
mdl = 'F1_V14I_FL_CoiloverSensor';
modelFile = fullfile(root,'04_Results',[mdl '.slx']);
assert(isfile(modelFile),'Run F1_V14I_build first: %s',modelFile);
if ~bdIsLoaded(mdl),load_system(modelFile);end
[t,~] = f1_v14h_force_profile(0);
N = numel(forceLevels_N);
rec = cell(N,1);
for k = 1:N
    F = forceLevels_N(k);
    [~,cmd] = f1_v14h_force_profile(F);
    sinput = Simulink.SimulationInput(mdl);
    sinput = sinput.setVariable('F1_V14G_force_cmd',timeseries(cmd,t));
    sinput = sinput.setModelParameter('StopTime','3', ...
        'SimscapeLogType','all','SimscapeLogName','simlog_V14I');
    fprintf('[V14I] Running %.0f N with direct coilover force sensor...\n',F);
    out = sim(sinput);
    direct = out.get('F1_V14I_coilover_force_N');
    assert(isa(direct,'timeseries'), ...
        'Expected sensed coilover force as timeseries. Check V14I_Force_Log.');
    ft = double(direct.Time(:));
    fd = double(direct.Data(:));
    [ft,ia] = unique(ft,'stable'); fd = fd(ia);
    assert(numel(ft)>=2 && all(isfinite(fd)), ...
        'Direct coilover force signal invalid.');
    measured_N = interp1(ft,fd,t,'linear','extrap');
    logData = out.get('simlog_V14I');
    [tL,qL] = jointAngle(logData,mdl,'Lower_Pivot_Revolute');
    [tR,qR] = jointAngle(logData,mdl,'Rocker_Revolute');
    lo = interp1(tL,qL,t,'linear','extrap');
    rock = interp1(tR,qR,t,'linear','extrap');
    wheel = zeros(size(t)); length_m = zeros(size(t));
    for ii = 1:numel(t)
        lowerBall = P.lowerIn + rotateX(P.lowerBall-P.lowerIn,lo(ii));
        wheel(ii) = lowerBall(3)-P.lowerBall(3);
        tip = P.rockerPivot + rotateX(P.rockerSpringTip-P.rockerPivot,rock(ii));
        length_m(ii) = norm(tip-P.chassisSpringMount);
    end
    % True block sign convention: positive repulsive, negative attractive.
    % This is a reconstruction from rigid geometry, not a second sensor.
    dLdt = gradient(length_m,t(2)-t(1));
    reconstructed_N = P.springStiffness_Npm*(P.coiloverNominalLength_m-length_m) ...
        - P.damping_NsPm*dLdt;
    rec{k} = struct('F_N',F,'wheel_m',wheel,'coilL_m',length_m, ...
        'rock_rad',rock,'forceMeasured_N',measured_N, ...
        'forceReconstructed_N',reconstructed_N);
end
holdMask = t>=1.70 & t<=2.15;
ref=rec{1};
meanDz = zeros(N,1);meanDL=zeros(N,1); meanSensor=zeros(N,1);
meanSensorDelta=zeros(N,1);meanError=zeros(N,1);
for k = 1:N
    meanDz(k) = mean(1000*(rec{k}.wheel_m(holdMask)-ref.wheel_m(holdMask)));
    meanDL(k) = mean(1000*(rec{k}.coilL_m(holdMask)-ref.coilL_m(holdMask)));
    meanSensor(k) = mean(rec{k}.forceMeasured_N(holdMask));
    meanSensorDelta(k) = mean(rec{k}.forceMeasured_N(holdMask) - ref.forceMeasured_N(holdMask));
    meanError(k) = mean(abs(rec{k}.forceMeasured_N(holdMask) - ...
        rec{k}.forceReconstructed_N(holdMask)));
end
coef=polyfit(meanDz,forceLevels_N,1);
pred=polyval(coef,meanDz);
R2=1-sum((forceLevels_N-pred).^2)/sum((forceLevels_N-mean(forceLevels_N)).^2);
mr=abs(polyfit(meanDz,meanDL,1));mr=mr(1);
Summary = table(forceLevels_N,meanDz,meanDL,meanSensor,meanSensorDelta,meanError, ...
    'VariableNames',{'CommandedUpward_N','HoldDeltaWheel_mm', ...
    'HoldDeltaCoilover_mm','HoldMeasuredCoiloverForce_N', ...
    'HoldSensorDeltaFromBaseline_N','MeanAbsSensorVsGeometry_N'});
Telemetry=table(t,'VariableNames',{'Time_s'});
for k=1:N
    suffix = sprintf('%dN',round(forceLevels_N(k)));
    Telemetry.(['SensedCoilForce_' suffix]) = rec{k}.forceMeasured_N;
    Telemetry.(['ReconstructedCoilForce_' suffix]) = rec{k}.forceReconstructed_N;
    Telemetry.(['DifferentialWheel_mm_' suffix]) = 1000*(rec{k}.wheel_m-ref.wheel_m);
end
outdir=fullfile(root,'04_Results');
writetable(Summary,fullfile(outdir,'F1_V14I_ForceSensor_Summary.csv'));
writetable(Telemetry,fullfile(outdir,'F1_V14I_ForceSensor_Telemetry.csv'));
report=struct('model',mdl,'simulationSucceeded',true, ...
    'levels_N',forceLevels_N,'loadVsWheelRate_Npermm',coef(1), ...
    'loadFit_R2',R2,'holdMotionRatio_abs',mr, ...
    'maxHoldMeanAbsForceReconstructionError_N',max(meanError), ...
    'directSensingUsed',true,'exactVerticalLoad',false, ...
    'wheelTravelDirectSensor',false,'roadTireContact',false, ...
    'F1HardwareCalibrated',false);
save(fullfile(outdir,'F1_V14I_ForceSensor_Report.mat'), ...
    'report','Summary','Telemetry','rec','P');
try
    fig=figure('Name','V14I - Direct Coilover Force Verification','Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;hold on;
    for k=1:N
        plot(t,rec{k}.forceMeasured_N,'DisplayName',sprintf('%.0f N',forceLevels_N(k)));
    end
    legend('Location','best');grid on;xlabel('Time (s)');ylabel('Direct coilover force (N)');
    title('Sensor output from Spring and Damper Force');
    nexttile;hold on;
    for k=1:N
        plot(t,rec{k}.forceMeasured_N-rec{k}.forceReconstructed_N, ...
            'DisplayName',sprintf('%.0f N',forceLevels_N(k)));
    end
    grid on;xlabel('Time (s)');ylabel('Direct - reconstructed (N)');
    title('Force comparison');
    nexttile;plot(meanDz,forceLevels_N,'o-');grid on;
    xlabel('Hold differential wheel proxy (mm)');ylabel('Upward command (N)');
    title(sprintf('Wheel rate estimate %.2f N/mm',coef(1)));
    nexttile;plot(forceLevels_N,meanSensorDelta,'o-');grid on;
    xlabel('Upward command (N)');ylabel('Hold coilover sensor delta (N)');
    title('Direct spring-damper load transfer');
    exportgraphics(fig,fullfile(outdir,'F1_V14I_Direct_Force_Plots.png'),'Resolution',160);
catch ME
    warning('F1V14I:Figure','Could not export plots: %s',ME.message);
end
fprintf('\n=== V14I DIRECT COILOVER FORCE VALIDATION ===\n');
disp(Summary);
fprintf('[PASS] %d solver runs with direct fm spring-damper force sensor.\n',N);
fprintf('Hold load-vs-wheel proxy slope: %.3f N/mm (R^2=%.4f)\n',coef(1),R2);
fprintf('Hold motion ratio: %.4f\n',mr);
fprintf('Max mean |direct - reconstructed force| in hold window: %.3f N\n',max(meanError));
fprintf('[LIMIT] Wheel travel still geometric; wheel force near-vertical, not exact.\n');
fprintf('[LIMIT] No calibrated preload, no tire/road contact, not F1 ride validation.\n');
fprintf('[SAVE] %s\n',outdir);
end

function [ts,q] = jointAngle(logData,model,jointName)
node = simscape.logging.findNode(logData,[model '/' jointName]);
assert(~isempty(node),'Missing logged node: %s',jointName);
ser = node.Rz.q.series;
ts = double(time(ser));q = double(values(ser,'Units','rad'));
ts=ts(:);q=q(:);
[ts,ia]=unique(ts,'stable');q=q(ia);
assert(numel(ts)>1 && all(isfinite(q)),'Invalid joint angle log for %s',jointName);
end
function v = rotateX(p,a)
c=cos(a);s=sin(a);
v = [p(1),c*p(2)-s*p(3),s*p(2)+c*p(3)];
end
