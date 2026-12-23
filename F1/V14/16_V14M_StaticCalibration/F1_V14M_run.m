function report=F1_V14M_run(root)
% V14M: 4-corner spring NaturalLength search using direct Transform Sensors.
% MATLAB R2025b. Calibrates on an isolated clone of V14L ALL. Source safe.
% WARNING: Fixed chassis, assumed sprung loads, NO tire/road contact.
assert(nargin>=1 && ~isempty(root),'Pass project root: F1_V14M_run(root)');
C=F1_V14L_config(root);
mdl='F1_V14M_ALL_StaticCalibrated';
file=fullfile(C.results,[mdl '.slx']);
assert(isfile(file),'Build first: F1_V14M_build(root)');
if ~bdIsLoaded(mdl),load_system(file);end
ids=C.ids; n=4;
coils=cell(n,1); lengths=zeros(n,1); targetZ=zeros(n,1);
for i=1:n
    id=ids{i};coils{i}=[mdl '/' id '_Coilover_Spring_Damper'];
    assert(getSimulinkBlockHandle(coils{i})>0,'Missing coilover %s',id);
    lengths(i)=str2double(get_param(coils{i},'NaturalLength'));
    q=strcmp(string(C.hardpoints.Corner),id) & ...
      strcmp(string(C.hardpoints.Hardpoint),'WheelCentre');
    assert(nnz(q)==1,'Wheel Centre target missing %s',id);
    targetZ(i)=1000*(C.hardpoints.Z_m(q)-C.baseParams.cgHeight_m);
end
assert(all(isfinite(lengths)) && all(lengths>=.290 & lengths<=.340), ...
    'Natural Length inputs invalid or outside safety guard.');
assert(all(C.cornerSupport_N>=0 & C.cornerSupport_N<2400), ...
    'Assumed support loads outside test guard 0..2400 N.');
% These are algorithm tolerances, not certified physical suspension limits.
tol_mm=.05; driftTol=.10; probe_mm=.30; maxTrials=7;
minL=.290;maxL=.340;maxStep_mm=1.5;
t=(0:.02:C.stop_s)';
u=zeros(size(t));rise=t>=C.rampStart_s & t<C.rampEnd_s;
r=(t(rise)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(rise)=r.^2.*(3-2*r);u(t>=C.rampEnd_s)=1;
hold=t>=C.holdStart_s & t<=C.holdEnd_s;
assert(nnz(hold)>3,'Hold interval too short.');
assert(C.rampEnd_s<C.holdStart_s && C.holdEnd_s<=C.stop_s);
history=table(); trialNumber=0;
bestL=lengths; bestScore=Inf; best=[]; converged=false;

fprintf('\n=== V14M FOUR CORNER STATIC PRELOAD OPTIMIZATION ===\n');
fprintf('Assumed sprung mass %.1f kg / front %.1f%% / chassis FIXED.\n', ...
    C.sprungMass_kg,C.frontSprungFraction*100);
fprintf('Target nominal wheel Z: %.3f mm at FL/FR/RL/RR (from hardpoints).\n',targetZ(1));
fprintf('Acceptance: |error| <= %.3f mm AND hold drift <= %.3f mm/s per corner.\n',tol_mm,driftTol);

current=trialSim(lengths,'Seed');
if acceptable(current),converged=true;end
if ~converged
    probeL=min(lengths + probe_mm/1000,maxL);
    assert(all(probeL-lengths>1e-6),'Not enough NaturalLength room to probe.');
    probe=trialSim(probeL,'Sensitivity probe');
    slope=(probe.error_mm-current.error_mm)./((probeL-lengths)*1000); % mm wheel/mm spring
    fprintf('[V14M] Wheel-Z sensitivity mm/mm (FL FR RL RR): %s\n',mat2str(slope',5));
    assert(all(isfinite(slope)) && all(slope<-.15 & slope>-10), ...
        'Unphysical/ambiguous NaturalLength sensitivity. Inspect trial CSV; no save.');
    % Iterative per-corner secant, constrained by tested slope, one ALL run per step.
    for iteration=1:maxTrials-2
        step_mm=-current.error_mm./slope;
        step_mm=max(-maxStep_mm,min(maxStep_mm,step_mm));
        nextL=min(max(current.length_m + step_mm/1000,minL),maxL);
        if max(abs((nextL-current.length_m)*1000))<.001
            fprintf(2,'[V14M CHECK] NaturalLength search stalled.\n');break;
        end
        next=trialSim(nextL,sprintf('Correction %d',iteration));
        oldSlope=slope;
        delta_mm=(next.length_m-current.length_m)*1000;
        updated=(next.error_mm-current.error_mm)./delta_mm;
        good=abs(delta_mm)>.01 & isfinite(updated) & updated<-.15 & updated>-10;
        slope(good)=updated(good);
        slope(~good)=oldSlope(~good);
        current=next;
        if acceptable(next),converged=true;break;end
    end
end

% Keep a conservative report even on failure. Only save SLX if all four pass.
if converged
    % Final candidate is the latest ACCEPTED trial (not merely the best score).
    final=current; finalL=current.length_m;
    % Test final parameters again with no SimulationInput block override by
    % setting them temporarily on the CLONED model, then saving after verification.
    for i=1:n
        set_param(coils{i},'NaturalLength',sprintf('%.15g',finalL(i)));
    end
    try
        verify=trialSim(finalL,'Final verified');
        if acceptable(verify)
            final=verify;
            save_system(mdl,file);  % only the new V14M model
            saved=true;
            fprintf('[PASS] Four-corner static calibration accepted and V14M copy saved.\n');
        else
            saved=false;converged=false;
            fprintf(2,'[CHECK] Post-setting verification failed tolerance; model NOT saved.\n');
        end
    catch ME
        saved=false;converged=false;
        fprintf(2,'[CHECK] Final verification failed: %s. V14M NOT saved.\n',ME.message);
    end
    if ~saved
        % Restore seed values on loaded copy without touching disk.
        for i=1:n
            set_param(coils{i},'NaturalLength',sprintf('%.15g',lengths(i)));
        end
    end
else
    saved=false;
    final=best;
    fprintf(2,'[CHECK] Search did not pass all four tolerance checks; V14M model NOT recalibrated.\n');
end
if isempty(final),error('V14M:NoTrials','No successful solver trials.');end

Summary=table(string(ids(:)),C.cornerSupport_N,final.length_m*1000, ...
    1000*(final.length_m-C.nominalCoilover_m),final.wheelZ_mm, ...
    targetZ,final.error_mm,final.drift_mmps,final.coilForce_N, ...
    'VariableNames',{'Corner','AssumedSupport_N','NaturalLength_mm', ...
    'NominalPreload_mm','LoadedWheelZ_mm','TargetWheelZ_mm', ...
    'PositionError_mm','HoldDrift_mmps','DirectCoiloverForce_N'});
report=struct();report.model=mdl;report.sourceModel='F1_V14L_ALL_FixedChassis';
report.calibrationSucceeded=converged && saved;
report.savedModelCalibrated=saved;
report.summary=Summary;report.trials=history;report.targetPositionTolerance_mm=tol_mm;
report.targetDriftTolerance_mmps=driftTol;
report.sprungMassAssumed_kg=C.sprungMass_kg;
report.frontSprungFractionAssumed=C.frontSprungFraction;
report.fixedChassis=true;report.tireContact=false;report.roadGroundClearanceCertified=false;
report.sourceV14LUnmodified=true;report.trueF1SetupCertified=false;

writetable(history,fullfile(C.results,'F1_V14M_Calibration_Trials.csv'));
writetable(Summary,fullfile(C.results,'F1_V14M_Final_Summary.csv'));
save(fullfile(C.results,'F1_V14M_Report.mat'),'report','C','Summary','history');
try
    f=figure('Name','V14M four-corner static calibration','Color','w');
    tiledlayout(2,1,'TileSpacing','compact');
    nexttile;
    bar(categorical(Summary.Corner),Summary.PositionError_mm);grid on;
    ylabel('Wheel Z error (mm)');title('Static nominal pose error');
    yline(tol_mm,'k--');yline(-tol_mm,'k--');
    nexttile;
    bar(categorical(Summary.Corner),Summary.NominalPreload_mm);grid on;
    ylabel('Natural Length minus nominal (mm)');
    title('Nominal preload parameter (not measured coilover compression)');
    try,disableDefaultInteractivity(gca);catch,end
    exportgraphics(f,fullfile(C.results,'F1_V14M_StaticCalibration.png'),'Resolution',160);
catch ME
    warning('V14M:Plot','Plot not generated: %s',ME.message);
end
fprintf('\n=== V14M STATIC CALIBRATION RESULTS ===\n');disp(Summary);
if report.calibrationSucceeded
    fprintf('[PASS] All FL/FR/RL/RR met %.3f mm and %.3f mm/s criteria.\n',tol_mm,driftTol);
else
    fprintf('[CHECK] Calibration not accepted. Examine trial history; source models remain unchanged.\n');
end
fprintf('[SAVE] CSV, MAT and plot in %s\n',C.results);
fprintf('[LIMIT] Fixed chassis; no tire, road, real mass split, stops, or free-chassis ride-height validation.\n');

    function yes=acceptable(R)
        yes=all(abs(R.error_mm)<=tol_mm) && all(R.drift_mmps<=driftTol);
    end

    function R=trialSim(Lm,tag)
        assert(all(isfinite(Lm)) && all(Lm>=minL & Lm<=maxL), ...
            'Proposed NaturalLength exceeds 290..340 mm engineering guard.');
        trialNumber=trialNumber+1;
        fprintf('[V14M] Solver trial %d: %s...\n',trialNumber,tag);
        in=Simulink.SimulationInput(mdl);
        for j=1:n
            in=in.setBlockParameter(coils{j},'NaturalLength',sprintf('%.15g',Lm(j)));
            in=in.setVariable(['F1_V14L_cmd_' ids{j}], ...
                timeseries(C.cornerSupport_N(j)*u,t));
        end
        in=in.setModelParameter('StopTime',num2str(C.stop_s));
        out=sim(in);
        zz=zeros(n,1);df=zeros(n,1);drift=zeros(n,1);
        for j=1:n
            ps=out.get(['F1_V14L_pos_' ids{j}]);
            fs=out.get(['F1_V14L_coil_' ids{j}]);
            assert(isa(ps,'timeseries') && isa(fs,'timeseries'), ...
                'Missing direct position / spring force sensor %s',ids{j});
            xyz=xyzInterp(ps,t); ff=scalarInterp(fs,t);
            assert(all(isfinite(xyz(:))) && all(isfinite(ff(:))), ...
                'Nonfinite Simscape output in corner %s',ids{j});
            zz(j)=mean(xyz(hold,3))*1000;
            df(j)=mean(ff(hold));
            q=t(hold); z=xyz(hold,3)*1000;
            drift(j)=mean(abs(diff(z)./diff(q)));
        end
        R=struct('length_m',Lm(:),'wheelZ_mm',zz,'error_mm',zz-targetZ, ...
            'drift_mmps',drift,'coilForce_N',df);
        score=max(abs(R.error_mm))+max(0,max(R.drift_mmps)-driftTol)*10;
        if score<bestScore
            bestScore=score; bestL=Lm; best=R;
        end
        trialRows=table(repmat(trialNumber,n,1),repmat(string(tag),n,1), ...
            string(ids(:)),Lm*1000,zz,targetZ,R.error_mm,drift,df, ...
            'VariableNames',{'Trial','Stage','Corner','NaturalLength_mm', ...
            'HoldWheelZ_mm','TargetWheelZ_mm','Error_mm', ...
            'Drift_mmps','DirectCoiloverForce_N'});
        if isempty(history)
            history=trialRows;
        else
            history=[history;trialRows]; %#ok<AGROW>
        end
        fprintf('  max |error| %.4f mm; max drift %.4f mm/s\n', ...
            max(abs(R.error_mm)),max(R.drift_mmps));
    end
end

function xyz=xyzInterp(ts,t)
tr=double(ts.Time(:));d=double(squeeze(ts.Data));
if size(d,1)==3 && size(d,2)==numel(tr),d=d.';end
assert(size(d,1)==numel(tr)&&size(d,2)==3, ...
    'Expected Nx3 direct Transform Sensor output, got %s',mat2str(size(d)));
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2,'Transform Sensor too few samples.');
xyz=interp1(tr,d(ia,:),t,'linear','extrap');
end
function v=scalarInterp(ts,t)
tr=double(ts.Time(:));d=double(ts.Data(:));
[tr,ia]=unique(tr,'stable');assert(numel(tr)>=2);
v=interp1(tr,d(ia),t,'linear','extrap');
end
