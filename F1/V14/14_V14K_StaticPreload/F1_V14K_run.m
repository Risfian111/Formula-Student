function report=F1_V14K_run(projectRoot)
% F1_V14K_RUN - closed-loop (offline iterative) preload selection for fixed-chassis FL.
% MATLAB R2025b. Requires BUILT V14J copy F1_V14K_FL_StaticPreload.slx.
% Fixed chassis; world-Z wheel support is commanded, NO tire or road contact.
% Use 'report.calibrationSucceeded' before using preload result.
if nargin<1,projectRoot=[];end
C=F1_V14K_config(projectRoot);
res=fullfile(C.projectRoot,'04_Results');
file=fullfile(res,[C.model '.slx']);
assert(isfile(file),'Build model first: F1_V14K_build(root)');
if ~bdIsLoaded(C.model),load_system(file);end
coil=[C.model '/' C.coiloverBlock];
assert(getSimulinkBlockHandle(coil)>0,'Missing coilover block.');
assert(isfile(fullfile(res,[C.sourceModel '.slx'])), ...
    'Source V14J model missing. No model was changed.');
P=f1_v14f_config(C.projectRoot);
Ftarget=C.frontLeftSprungSupport_N;
L0=C.nominalCoiloverLength_m;
Lest=L0 + Ftarget/(C.springRate_Npm*C.referenceMotionRatio);
Lest=min(max(Lest,C.minNaturalLength_m),C.maxNaturalLength_m);

fprintf('\n=== F1 V14K - STATIC PRELOAD SEARCH, FL BENCH ===\n');
fprintf('Assumed FL sprung support: %.2f N (NOT complete tire corner load)\n',Ftarget);
fprintf('Nominal coilover: %.3f mm, rate: %.1f N/mm\n', ...
    1000*L0,C.springRate_Npm/1000);
fprintf('Analytic STARTING GUESS: natural length %.3f mm, preload %.3f mm\n', ...
    1000*Lest,1000*(Lest-L0));
fprintf('[LIMIT] Fixed chassis; nominal wheel pose is the assembly t=0 reference.\n');

% Reference from the nominal INITIAL frame geometry at t=0, without wheel force.
% IMPORTANT: not the settled unloaded wheel height, which may sag with gravity.
reference=simulateCase(0,L0);
referenceZ_m=reference.wheelXYZ_m(1,3);
targetZ_m=referenceZ_m + C.targetWheelZoffsetFromNominal_mm/1000;
fprintf('Neutral wheel Z relative to chassis: %.6f m (initial assembly)\n',referenceZ_m);
fprintf('Target static wheel Z relative to chassis: %.6f m\n',targetZ_m);

% Columns: trial number, naturalLength_mm, preloadNominal_mm, holdZ_mm,
% error_mm, drift_mm/s, sensed spring force_N, mean coiloverLength_mm.
trials=zeros(0,8);
traces={};
first=runTrial(L0);
best=first;
converged=isAcceptable(first);
if ~converged
    second=runTrial(Lest);
    if abs(second.error_mm)<abs(best.error_mm),best=second;end
    converged=isAcceptable(second);
else
    second=[];
end
if ~converged
    a=first;
    b=second;
    for k=3:C.maxCalibrationTrials
        dydL=(b.error_mm-a.error_mm)/(b.Lnatural_m-a.Lnatural_m); % mm / m
        if ~isfinite(dydL) || abs(dydL)<100
            fprintf(2,'[V14K] Weak/nonfinite preload sensitivity; cannot safely search further.\n');
            break;
        end
        Ln=b.Lnatural_m-b.error_mm/dydL;
        Ln=min(max(Ln,C.minNaturalLength_m),C.maxNaturalLength_m);
        % Limit iteration jumps to 12 mm. This is an algorithm guard, NOT a stop.
        Ln=b.Lnatural_m+max(-0.012,min(0.012,Ln-b.Lnatural_m));
        if abs(Ln-b.Lnatural_m)<2e-6
            fprintf(2,'[V14K] Iterations stalled at allowed natural-length boundary.\n');
            break;
        end
        trial=runTrial(Ln);
        if abs(trial.error_mm)<abs(best.error_mm),best=trial;end
        if isAcceptable(trial)
            converged=true;
            break;
        end
        a=b;b=trial;
    end
end

TrialHistory=array2table(trials, 'VariableNames', ...
    {'Trial','NaturalLength_mm','NominalPreload_mm','HoldWheelZ_mm', ...
     'ErrorToTarget_mm','HoldDrift_mmps','HoldDirectCoiloverForce_N', ...
     'HoldCoiloverLength_mm'});
writetable(TrialHistory,fullfile(res,'F1_V14K_Preload_Search.csv'));

report=struct();
report.model=C.model;
report.referenceModel=C.sourceModel;
report.targetSprungSupportFL_N=Ftarget;
report.neutralInitialWheelZ_m=referenceZ_m;
report.targetStaticWheelZ_m=targetZ_m;
report.preloadSearch=TrialHistory;
report.calibrationSucceeded=converged;
report.bestNaturalLength_mm=best.Lnatural_m*1000;
report.bestPreloadAtNominal_mm=1000*(best.Lnatural_m-L0);
report.bestMeanWheelError_mm=best.error_mm;
report.bestMeanAbsDrift_mmps=best.drift_mmps;
report.bestSensedCoiloverForce_N=best.coilForce_N;
report.bestCoiloverLength_mm=best.coilLen_mm;
report.directWheelSensorUsed=true;
report.directCoiloverSensorUsed=true;
report.fixedChassis=true;
report.roadContact=false;
report.hardpointLimitsCertified=false;
report.fullVehicleStaticRideHeightCertified=false;
report.sourceSLXPreserved=true;

if converged
    fprintf('[PASS] Static target reached within %.3f mm and drift <= %.3f mm/s.\n', ...
        C.positionTolerance_mm,C.driftThreshold_mmps);
    fprintf('[V14K] Calibrated NaturalLength: %.4f mm (nominal preload %.4f mm).\n', ...
        report.bestNaturalLength_mm,report.bestPreloadAtNominal_mm);
    % Sensitivity around static load, after preload. Two extra solver runs.
    Fspread=[Ftarget-C.forcePerturbation_N; Ftarget; Ftarget+C.forcePerturbation_N];
    local={};
    local{1}=simulateCase(Fspread(1),best.Lnatural_m);
    local{2}=best.sim;
    local{3}=simulateCase(Fspread(3),best.Lnatural_m);
    dPos=zeros(3,1);dCoil=zeros(3,1);drift=zeros(3,1);
    for i=1:3
        dPos(i)=1000*(local{i}.holdWheelZ_m-best.sim.holdWheelZ_m);
        dCoil(i)=local{i}.holdCoilForce_N-best.sim.holdCoilForce_N;
        drift(i)=local{i}.holdDrift_mmps;
    end
    fit=polyfit(dPos,Fspread-Ftarget,1);
    report.localWheelRate_Npermm=fit(1);
    report.localLoadSweep=table(Fspread,dPos,dCoil,drift, ...
        'VariableNames',{'WorldZSupport_N','WheelDeltaFromStatic_mm', ...
            'CoiloverForceDelta_N','HoldDrift_mmps'});
    writetable(report.localLoadSweep,fullfile(res,'F1_V14K_Local_Static_Sweep.csv'));
    % SAVE ONLY THIS V14K COPY. All other SLX files untouched.
    set_param(coil,'NaturalLength',sprintf('%.15g',best.Lnatural_m));
    save_system(C.model,file);
    report.calibratedModelSaved=true;
    fprintf('[V14K] Calibrated V14K SLX saved; source V14J NOT modified.\n');
    fprintf('[V14K] Local linearized wheel rate: %.3f N/mm (not F1 certification).\n', ...
        fit(1));
else
    report.localWheelRate_Npermm=NaN;
    report.localLoadSweep=table();
    report.calibratedModelSaved=false;
    fprintf(2,'[CHECK] No calibration accepted after %d trials. V14K SLX NOT recalibrated.\n', ...
        height(TrialHistory));
    fprintf(2,'[CHECK] Best error %.3f mm and drift %.3f mm/s. Review Trial CSV.\n', ...
        best.error_mm,best.drift_mmps);
end

save(fullfile(res,'F1_V14K_Static_Calibration_Report.mat'), ...
     'report','C','P','reference','best','traces');
try
    f=figure('Name','V14K - Static preload and force response','Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;
    plot(TrialHistory.NominalPreload_mm,TrialHistory.ErrorToTarget_mm,'o-','LineWidth',1.2);
    yline(0,'k:');grid on;xlabel('Nominal coilover preload (mm)');
    ylabel('Static wheel Z error (mm)'); title('NaturalLength search');
    nexttile;
    plot(reference.t,1000*(reference.wheelXYZ_m(:,3)-referenceZ_m),'k--');hold on;
    plot(best.sim.t,1000*(best.sim.wheelXYZ_m(:,3)-referenceZ_m));
    yline(C.targetWheelZoffsetFromNominal_mm,'k:');grid on;
    xlabel('Time (s)');ylabel('Wheel Z relative to neutral (mm)');
    legend('0 N, nominal spring','Best trial','Target','Location','best');
    nexttile;
    plot(best.sim.t,best.sim.coilForce_N,'LineWidth',1.1);grid on;
    xlabel('Time (s)');ylabel('Sensed coilover force (N)');
    title('Actual physical sensor');
    nexttile;
    plot(best.sim.t,best.sim.forceCommand_N,'LineWidth',1.1);grid on;
    xlabel('Time (s)');ylabel('Exact +World Z command (N)');
    title('Bench load ramp');
    exportgraphics(f,fullfile(res,'F1_V14K_Static_Preload_Plots.png'),'Resolution',160);
catch ME
    warning('V14K:Plot','Plot not exported: %s',ME.message);
end
fprintf('[SAVE] Trial CSV, report MAT, PNG in %s\n',res);
fprintf('[LIMIT] No free chassis, tire, ground clearance, physical stops, or measured mass split.\n');

    function T=runTrial(Lnatural)
        R=simulateCase(Ftarget,Lnatural);
        err=1000*(R.holdWheelZ_m-targetZ_m);
        row=[size(trials,1)+1,1000*Lnatural,1000*(Lnatural-L0), ...
             1000*R.holdWheelZ_m,err,R.holdDrift_mmps, ...
             R.holdCoilForce_N,1000*R.holdCoilLen_m];
        trials(end+1,:)=row;
        T=struct('Lnatural_m',Lnatural,'error_mm',err, ...
            'drift_mmps',R.holdDrift_mmps, ...
            'coilForce_N',R.holdCoilForce_N, ...
            'coilLen_mm',1000*R.holdCoilLen_m,'sim',R);
        traces{end+1}=R;
        fprintf('[V14K] Trial %d: L0=%.3f mm, wheel error=%+.3f mm, drift=%.4f mm/s, Fcoil=%.1f N\n', ...
            size(trials,1),1000*Lnatural,err,R.holdDrift_mmps,R.holdCoilForce_N);
    end
    function tf=isAcceptable(T)
        tf=abs(T.error_mm)<=C.positionTolerance_mm && ...
            T.drift_mmps<=C.driftThreshold_mmps;
    end
    function R=simulateCase(Fworld_N,Lnatural_m)
        assert(isfinite(Fworld_N)&&Fworld_N>=0&&Fworld_N<2400,'Support force outside test bound.');
        assert(Lnatural_m>=C.minNaturalLength_m-1e-9 && ...
            Lnatural_m<=C.maxNaturalLength_m+1e-9, 'Preload outside search bounds.');
        t=(0:0.02:C.simStopTime_s).';
        pulse=zeros(size(t));
        mask=t>=C.forceRiseStart_s & t<C.forceRiseEnd_s;
        u=(t(mask)-C.forceRiseStart_s)/(C.forceRiseEnd_s-C.forceRiseStart_s);
        pulse(mask)=u.^2.*(3-2*u);
        pulse(t>=C.forceRiseEnd_s)=1;
        fcmd=Fworld_N*pulse;
        simInput=Simulink.SimulationInput(C.model);
        simInput=simInput.setBlockParameter(coil,'NaturalLength', ...
            sprintf('%.15g',Lnatural_m));
        simInput=simInput.setVariable('F1_V14J_force_cmd',timeseries(fcmd,t));
        simInput=simInput.setModelParameter('StopTime',num2str(C.simStopTime_s), ...
            'SimscapeLogType','all','SimscapeLogName','simlog_V14K');
        try
            out=sim(simInput);
        catch ME
            fprintf(2,'[V14K] Solver failed F=%.1f N, NaturalLength=%.4f mm\n', ...
                Fworld_N,1000*Lnatural_m);
            rethrow(ME);
        end
        pos=out.get('F1_V14J_wheel_position_m');
        forceSensor=out.get('F1_V14I_coilover_force_N');
        assert(isa(pos,'timeseries') && isa(forceSensor,'timeseries'), ...
            'V14J direct wheel or V14I direct spring force signal missing.');
        xyz=sampleXYZ(pos,t);
        coilForce=sampleScalar(forceSensor,t);
        assert(all(isfinite(xyz(:))) && all(isfinite(coilForce)), ...
            'Nonfinite sensor outputs. Check solver/assembly.');
        hold=t>=C.holdStart_s & t<=C.holdEnd_s;
        tz=t(hold); zh=xyz(hold,3);
        drift=mean(abs(1000*diff(zh)./diff(tz)));
        % Reconstruct spring eye distance from Simscape-logged rocker joint
        % to report stroke only. Force output itself is the DIRECT physical sensor.
        simlog=out.get('simlog_V14K');
        node=simscape.logging.findNode(simlog,[C.model '/Rocker_Revolute']);
        assert(~isempty(node),'Rocker log missing for coilover length reconstruction.');
        series=node.Rz.q.series;
        tj=double(time(series));qj=double(values(series,'Units','rad'));
        [tj,ix]=unique(tj(:),'stable');qj=qj(ix);qj=qj(:);
        q=interp1(tj,qj,t,'linear','extrap');
        lengths=zeros(size(t));
        for j=1:numel(t)
            v=P.rockerSpringTip-P.rockerPivot;
            c=cos(q(j)); s=sin(q(j));
            vr=[v(1) c*v(2)-s*v(3) s*v(2)+c*v(3)];
            tip=P.rockerPivot+vr;
            lengths(j)=norm(tip-P.chassisSpringMount);
        end
        R=struct('t',t,'wheelXYZ_m',xyz,'coilForce_N',coilForce, ...
            'coiloverLength_m',lengths,'forceCommand_N',fcmd, ...
            'holdWheelZ_m',mean(zh),'holdDrift_mmps',drift, ...
            'holdCoilForce_N',mean(coilForce(hold)), ...
            'holdCoilLen_m',mean(lengths(hold)));
    end
end

function xyz=sampleXYZ(series,t)
tp=double(series.Time(:)); a=double(squeeze(series.Data));
if size(a,1)==3 && size(a,2)==numel(tp),a=a.';end
assert(size(a,1)==numel(tp) && size(a,2)==3, ...
    'V14K requires Transform Sensor XYZ Nx3. Got size %s.',mat2str(size(a)));
[tp,ix]=unique(tp,'stable');a=a(ix,:);
assert(numel(tp)>=2,'Transform Sensor has too few samples.');
xyz=interp1(tp,a,t,'linear','extrap');
end
function v=sampleScalar(series,t)
tp=double(series.Time(:));a=double(series.Data(:));
[tp,ix]=unique(tp,'stable');a=a(ix);
assert(numel(tp)>=2,'Coilover sensor has too few samples.');
v=interp1(tp,a,t,'linear','extrap');
end
