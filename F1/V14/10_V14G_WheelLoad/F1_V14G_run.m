function report=F1_V14G_run(projectRoot,peakUpward_N)
% F1_V14G_RUN Compare baseline zero force vs smooth 450 N wheel-centre load.
% Two simulations use exactly the same V14G model and different input data.
% Report force-sensitive wheel/pushrod/rocker kinematics and CSV/plots.
% Not a validation of tire/road forces, spring preload, actual F1 rates.
if nargin<1,projectRoot=[];end
if nargin<2||isempty(peakUpward_N),peakUpward_N=450;end
root=f1_v14f_project_root(projectRoot);
P=f1_v14f_config(root);
mdl='F1_V14G_FL_WheelLoad';
modelFile=fullfile(root,'04_Results',[mdl '.slx']);
assert(isfile(modelFile),'Build V14G first with F1_V14G_build.');
if ~bdIsLoaded(mdl),load_system(modelFile);end
[tCmd,fm,pulse]=f1_v14g_force_profile(peakUpward_N,1.2);

% SimulationInput model variables keep each experiment independent.
baseData=simulateWithForce(zeros(size(fm)),'baseline');
loadData=simulateWithForce(fm,'loaded');

t=loadData.t;
baseDz=interp1(baseData.t,baseData.dz,t,'linear','extrap');
baseL=interp1(baseData.t,baseData.L,t,'linear','extrap');
baseQ=interp1(baseData.t,baseData.qRocker,t,'linear','extrap');
deltaWheel_mm=1000*(loadData.dz-baseDz);
deltaCoil_mm=1000*(loadData.L-baseL);
forceApplied=interp1(tCmd,fm,t,'linear',0);
% The fixed anchor is nominally directly above wheel. Small lateral motion
% changes the force direction; use 'near vertical', not 'exact world +Z'.
maxDeltaWheel=max(abs(deltaWheel_mm));
maxDeltaCoil=max(abs(deltaCoil_mm));
maxRockerDelta=rad2deg(max(abs(loadData.qRocker-baseQ)));
valid=all(isfinite(deltaWheel_mm))&&all(isfinite(deltaCoil_mm));
assert(valid,'Nonfinite motion response, inspect model and solver.');
report=struct( ...
    'model',mdl,'simulationSucceeded',true, ...
    'experiment','Nearly vertical force at wheel-centre frame (no road contact)', ...
    'appliedForceCommand_N',peakUpward_N, ...
    'maxDifferentialWheelTravel_mm',maxDeltaWheel, ...
    'maxDifferentialCoiloverStroke_mm',maxDeltaCoil, ...
    'maxDifferentialRockerAngle_deg',maxRockerDelta, ...
    'forceResponseObserved',maxDeltaWheel>0.01, ...
    'loadCommandIsWorldZExact',false, ...
    'validatedF1Suspension',false);
T=table(t,forceApplied,1000*baseDz,1000*loadData.dz, ...
    deltaWheel_mm,1000*(baseL-P.coiloverNominalLength_m), ...
    1000*(loadData.L-P.coiloverNominalLength_m), ...
    deltaCoil_mm,rad2deg(loadData.qRocker), ...
    'VariableNames',{'Time_s','InternalForceCommand_N', ...
    'BaselineWheelTravel_mm','LoadedWheelTravel_mm', ...
    'DifferenceWheelTravel_mm', 'BaselineCoiloverLengthChange_mm', ...
    'LoadedCoiloverLengthChange_mm','DifferenceCoiloverStroke_mm', ...
    'LoadedRockerAngle_deg'});
folder=fullfile(root,'04_Results');
writetable(T,fullfile(folder,[mdl '_telemetry.csv']));
save(fullfile(folder,[mdl '_report.mat']),'report','T','P', ...
    'baseData','loadData','tCmd','fm','pulse');
f=figure('Name','V14G Passive Suspension - Force Response','Color','w');
tiledlayout(2,2,'TileSpacing','compact');
nexttile;plot(t,forceApplied,'LineWidth',1.4);grid on;
ylabel('Internal force fm (N)');xlabel('Time (s)');
title('Negative = upward attraction');
nexttile;plot(t,1000*baseDz,'--',t,1000*loadData.dz,'-','LineWidth',1.2);
grid on;legend('No load','With load','Location','best');
ylabel('Wheel-centre proxy travel (mm)');xlabel('Time (s)');
title('Passive suspension position');
nexttile;plot(t,deltaWheel_mm,'LineWidth',1.3);grid on;
ylabel('Difference (mm)');xlabel('Time (s)');
title('Response due to applied load');
nexttile;plot(t,deltaCoil_mm,'LineWidth',1.3);grid on;
ylabel('Difference (mm)');xlabel('Time (s)');
title('Coilover response due to load');
try
    exportgraphics(f,fullfile(folder,[mdl '_plots.png']),'Resolution',150);
catch ME
    warning('F1V14G:Export','Plot export skipped: %s',ME.message);
end
fprintf('\n=== V14G PASSIVE EXTERNAL LOAD RESPONSE ===\n');
fprintf('Baseline and loaded model solver runs: PASS\n');
fprintf('Peak commanded near-vertical upward load: %.1f N\n',peakUpward_N);
fprintf('Max differential wheel-centre proxy travel: %.3f mm\n',maxDeltaWheel);
fprintf('Max differential coilover stroke: %.3f mm\n',maxDeltaCoil);
fprintf('Max differential rocker angle: %.4f deg\n',maxRockerDelta);
fprintf('Force-sensitive mechanism: %d\n',report.forceResponseObserved);
fprintf('[LIMIT] Force direction is near vertical, NOT exact.\n');
fprintf('[LIMIT] Fixed chassis and NO tire/road contact or calibrated spring preload.\n');
fprintf('[LIMIT] Do not interpret this as validated F1 ride performance.\n');
fprintf('[SAVE] CSV/PNG/MAT in %s\n',folder);

    function data=simulateWithForce(forceVec,label)
        input=Simulink.SimulationInput(mdl);
        input=input.setVariable('F1_V14G_force_cmd',timeseries(forceVec,tCmd));
        input=input.setModelParameter('StopTime','1.2', ...
            'SimscapeLogType','all','SimscapeLogName','simlog_V14G');
        fprintf('[V14G] Running %s force case...\n',label);
        output=sim(input);
        simlog=output.get('simlog_V14G');
        [ts,lower]=jointQ(simlog,'Lower_Pivot_Revolute');
        [tr,rocker]=jointQ(simlog,'Rocker_Revolute');
        if numel(ts)~=numel(tr)||any(abs(ts-tr)>1e-8)
            rocker=interp1(tr,rocker,ts,'linear','extrap');
        end
        n=numel(ts);dz=zeros(n,1);L=zeros(n,1);
        for ii=1:n
            lowerJoint=P.lowerIn+rotateX(P.lowerBall-P.lowerIn,lower(ii));
            dz(ii)=lowerJoint(3)-P.lowerBall(3);
            springPos=P.rockerPivot+rotateX(P.rockerSpringTip-P.rockerPivot,rocker(ii));
            L(ii)=norm(springPos-P.chassisSpringMount);
        end
        data=struct('t',ts,'qLower',lower,'qRocker',rocker,'dz',dz,'L',L);
    end
    function [tx,q]=jointQ(simlog,name)
        node=simscape.logging.findNode(simlog,[mdl '/' name]);
        assert(~isempty(node),'Missing simscape log node %s',name);
        ser=node.Rz.q.series;
        tx=double(time(ser));q=double(values(ser,'Units','rad'));
        tx=tx(:);q=q(:);
        assert(numel(tx)==numel(q)&&all(isfinite(q)), ...
            'Invalid joint data from %s',name);
    end
    function v=rotateX(x,a)
        c=cos(a);s=sin(a);
        v=[x(1),c*x(2)-s*x(3),s*x(2)+c*x(3)];
    end
end
