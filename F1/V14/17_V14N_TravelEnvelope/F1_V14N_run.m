function report=F1_V14N_run(root)
% F1_V14N_RUN - Four-corner bump/rebound RESPONSE audit around V14M static pose.
% MATLAB R2025b / Simscape Multibody. Requires V14N cloned SLX.
%
% IMPORTANT PHYSICAL INTERPRETATION:
% * Loads are BENCH support forces, varied simultaneously on all corners.
% * +Z world support increase generally moves wheel toward bump; reduced
%   support generally moves toward rebound (chassis fixed).
% * +/-20 mm is a USER-EDITABLE PROVISIONAL DESIGN ENVELOPE, not a
%   measured mechanical end-stop or an actual F1 geometry clearance.
% * No changes are saved to V14M, V14N, or other SLX during this run.
assert(nargin>=1 && ~isempty(root),'Pass root: report=F1_V14N_run(root)');
N=F1_V14N_config(root);
assert(isfile(N.testFile),'Run F1_V14N_build(root) first.');
load_report=load(N.calibrationFile,'report');
assert(load_report.report.calibrationSucceeded, ...
    'V14M saved calibration is not accepted.');
C=N.C; ids=N.ids; n=4;
if ~bdIsLoaded(N.testModel),load_system(N.testFile);end
coils=zeros(n,1); %#ok<NASGU>
for i=1:n
    id=ids{i};
    spring=[N.testModel '/' id '_Coilover_Spring_Damper'];
    f=[N.testModel '/' id '_WorldZ_Support_Force'];
    assert(getSimulinkBlockHandle(spring)>0 && getSimulinkBlockHandle(f)>0, ...
        'Required %s spring/support blocks not found.',id);
    assert(strcmpi(get_param(f,'ForceResolutionFrame'),'World'), ...
        '%s force no longer World resolved.',id);
    thisL=str2double(get_param(spring,'NaturalLength'));
    rr=strcmp(string(load_report.report.summary.Corner),id);
    assert(nnz(rr)==1,'Missing V14M calibration row for %s',id);
    desiredL=load_report.report.summary.NaturalLength_mm(rr)/1000;
    assert(isfinite(thisL)&&abs(thisL-desiredL)<1e-5, ...
        '%s spring NaturalLength no longer matches accepted V14M.',id);
end

% Use same slow force ramp/hold as V14M; output compared at equal times.
t=(0:.02:C.stop_s)';
u=zeros(size(t));
iRamp=(t>=C.rampStart_s & t<C.rampEnd_s);
r=(t(iRamp)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(iRamp)=r.^2.*(3-2*r);
u(t>=C.rampEnd_s)=1;
iHold=(t>=C.holdStart_s & t<=C.holdEnd_s);
assert(nnz(iHold)>=5 && C.holdEnd_s<=C.stop_s);
Nscenario=numel(N.deltaSupport_N);
records=cell(Nscenario,1);
telemetry=table();

fprintf('\n=== V14N FOUR CORNER TRAVEL-ENVELOPE AUDIT ===\n');
fprintf('Source: accepted V14M NaturalLength, held fixed during all tests.\n');
fprintf('Test delta-support levels: %s N (all 4 corners together)\n', ...
    mat2str(N.deltaSupport_N'));
fprintf('Provisional +/- %.1f/%.1f mm envelope is NOT a physical stop.\n', ...
    N.assumedBumpEnvelope_mm,N.assumedReboundEnvelope_mm);
for si=1:Nscenario
    df=N.deltaSupport_N(si);
    fprintf('[V14N] Solver %d/%d: signed load offset %+g N per corner...\n', ...
        si,Nscenario,df);
    in=Simulink.SimulationInput(N.testModel);
    for k=1:n
        total=C.cornerSupport_N(k)+df;
        assert(total>0 && total<N.maxTotalSupport_N, ...
            '%s total support %.1f N exceeds configured guard.',ids{k},total);
        in=in.setVariable(['F1_V14L_cmd_' ids{k}],timeseries(total*u,t));
    end
    in=in.setModelParameter('StopTime',num2str(C.stop_s));
    % A simulation failure stops this run. Earlier calibrated SLX unchanged.
    out=sim(in);
    R=struct();
    oneTele=table(repmat(df,numel(t),1),t, ...
        'VariableNames',{'SignedOffset_N','Time_s'});
    for k=1:n
        id=ids{k};
        pts=out.get(['F1_V14L_pos_' id]);
        cfs=out.get(['F1_V14L_coil_' id]);
        assert(isa(pts,'timeseries')&&isa(cfs,'timeseries'), ...
            'Missing Transform Sensor or coil force in %s',id);
        xyz=readPosition(pts,t);
        ff=readForce(cfs,t);
        assert(all(isfinite(xyz(:)))&&all(isfinite(ff(:))), ...
            'Nonfinite telemetry in %s, signed offset %g N',id,df);
        R.(id).xyz_m=xyz;
        R.(id).coilForce_N=ff;
        oneTele.(['WheelZ_' id '_mm'])=1000*xyz(:,3);
        oneTele.(['CoiloverForce_' id '_N'])=ff;
    end
    records{si}=R;
    telemetry=[telemetry;oneTele]; %#ok<AGROW>
end

% Compare signed load perturbations to the true calibrated-load baseline.
ref=records{1};
cases=table();
for si=1:Nscenario
    df=N.deltaSupport_N(si);
    R=records{si};
    for k=1:n
        id=ids{k};
        xyz=R.(id).xyz_m;
        bxyz=ref.(id).xyz_m;
        force=R.(id).coilForce_N;
        bforce=ref.(id).coilForce_N;
        dxyz=(xyz-bxyz)*1000;
        holdZ=mean(xyz(iHold,3))*1000;
        dHold=mean(dxyz(iHold,3));
        maxUp=max([dxyz(:,3);0]);
        maxDown=max([-dxyz(:,3);0]);
        dCoil=mean(force(iHold)-bforce(iHold));
        q=t(iHold);z=1000*xyz(iHold,3);
        drift=mean(abs(diff(z)./diff(q)));
        lateral=mean(hypot(dxyz(iHold,1),dxyz(iHold,2)));
        row=table(string(id),df,C.cornerSupport_N(k)+df,holdZ, ...
            dHold,maxUp,maxDown,dCoil,drift,lateral, ...
            'VariableNames',{'Corner','SignedOffset_N','TotalSupport_N', ...
            'HoldWheelZ_mm','HoldDeltaZ_mm','PeakBumpRelativeToBaseline_mm', ...
            'PeakReboundRelativeToBaseline_mm','HoldDeltaCoiloverForce_N', ...
            'HoldDrift_mmps','HoldLateralShift_mm'});
        cases=[cases;row]; %#ok<AGROW>
    end
end

calSummary=load_report.report.summary;
summary=table();
for k=1:n
    id=ids{k};
    sel=cases.Corner==string(id);
    x=cases.HoldDeltaZ_mm(sel); % mm, direct Transform Sensor
    y=cases.SignedOffset_N(sel); % N, commanded to external force
    assert(numel(x)==Nscenario && numel(unique(y))>3, ...
        'Insufficient load cases to fit %s',id);
    pp=polyfit(x,y,1);
    predicted=polyval(pp,x);
    denom=sum((y-mean(y)).^2);
    r2=1-sum((y-predicted).^2)/denom;
    maxBump=max(cases.PeakBumpRelativeToBaseline_mm(sel));
    maxRebound=max(cases.PeakReboundRelativeToBaseline_mm(sel));
    bumpMargin=N.assumedBumpEnvelope_mm-maxBump;
    reboundMargin=N.assumedReboundEnvelope_mm-maxRebound;
    maxDrift=max(cases.HoldDrift_mmps(sel));
    maxLateral=max(cases.HoldLateralShift_mm(sel));
    rcal=calSummary(string(calSummary.Corner)==string(id),:);
    zz=mean(ref.(id).xyz_m(iHold,3))*1000;
    staticError=zz-rcal.TargetWheelZ_mm;
    row=table(string(id),C.cornerSupport_N(k), ...
        rcal.NaturalLength_mm,staticError,pp(1),r2, ...
        maxBump,maxRebound,bumpMargin,reboundMargin,maxDrift,maxLateral, ...
        'VariableNames',{'Corner','StaticSupport_N','CalibratedNaturalLength_mm', ...
        'StaticPoseError_mm','FittedIncrementalWheelRate_Npermm','FitR2', ...
        'MaxTestedBump_mm','MaxTestedRebound_mm', ...
        'MarginToAssumedBumpEnvelope_mm', ...
        'MarginToAssumedReboundEnvelope_mm', ...
        'MaxHoldDrift_mmps','MaxHoldLateralShift_mm'});
    summary=[summary;row]; %#ok<AGROW>
end

% Two levels of reporting: solver success versus preliminary design checks.
allValid=all(isfinite(summary.FittedIncrementalWheelRate_Npermm)) && ...
    all(summary.FittedIncrementalWheelRate_Npermm>0) && ...
    all(summary.FitR2>.98);
withinCandidateEnvelope=all(summary.MarginToAssumedBumpEnvelope_mm>=0 & ...
    summary.MarginToAssumedReboundEnvelope_mm>=0);
stationary=all(summary.MaxHoldDrift_mmps<=N.maxHoldDrift_mmps);
poseConsistent=all(abs(summary.StaticPoseError_mm)<=N.maxStaticPoseError_mm);
checksPass=allValid && withinCandidateEnvelope && stationary && poseConsistent;
report=struct();
report.model=N.testModel;
report.sourceModel=N.sourceModel;
report.solverSucceeded=true;
report.solverRunsCompleted=Nscenario;
report.analysisChecksPass=checksPass;
report.calibratedSourcePreserved=true;
report.summary=summary;
report.cases=cases;
report.provisionalBumpEnvelope_mm=N.assumedBumpEnvelope_mm;
report.provisionalReboundEnvelope_mm=N.assumedReboundEnvelope_mm;
report.actualMechanicalStopsPresent=false;
report.actualBumpReboundLimitValidated=false;
report.freeChassis=false;
report.tireRoadContact=false;
report.massSplitMeasured=false;
report.notes=['Fixed-chassis force sweep. Travel and rate measured with ' ...
    'direct wheel sensor, force is a commanded +world-Z support; ' ...
    'envelope is an assumed clearance threshold, not a geometric/physical stop.'];

prefix=fullfile(N.results,N.resultsPrefix);
writetable(cases,[prefix 'SignedLoad_Cases.csv']);
writetable(summary,[prefix 'Corner_Envelope_Summary.csv']);
writetable(telemetry,[prefix 'Telemetry.csv']);
save([prefix 'Report.mat'],'report','N','cases','summary');
try
    fig=figure('Name','V14N fixed-chassis travel envelope', ...
        'Color','w','Visible','on');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;hold on;
    for k=1:n
        idx=cases.Corner==string(ids{k});
        plot(cases.HoldDeltaZ_mm(idx),cases.SignedOffset_N(idx),'-o', ...
            'DisplayName',ids{k},'LineWidth',1.2);
    end
    xlabel('Direct wheel delta Z from static (mm)');ylabel('Delta support force (N)');
    title('Local force vs wheel travel');grid on;legend('Location','best');
    nexttile;
    bar(categorical(summary.Corner),[summary.MaxTestedBump_mm ...
        summary.MaxTestedRebound_mm]);
    ylabel('Peak tested differential travel (mm)');title('Bump / rebound response');
    legend('Bump (+Z)','Rebound (-Z)','Location','best');grid on;
    nexttile;
    bar(categorical(summary.Corner),[summary.MarginToAssumedBumpEnvelope_mm ...
        summary.MarginToAssumedReboundEnvelope_mm]);
    ylabel('Margin to assumed boundary (mm)');
    title('Assumed +/- envelope margin (not actual stops)');grid on;
    nexttile;
    bar(categorical(summary.Corner),summary.MaxHoldDrift_mmps);
    yline(N.maxHoldDrift_mmps,'k--','Configured hold drift check');
    ylabel('Max hold drift (mm/s)');title('Hold stationarity');grid on;
    try,disableDefaultInteractivity(gca);catch,end
    exportgraphics(fig,[prefix 'Envelope.png'],'Resolution',170);
catch ME
    warning('V14N:Plot','Optional plot export skipped: %s',ME.message);
end
fprintf('\n=== V14N FOUR-CORNER TRAVEL BENCH RESULTS ===\n');
disp(summary);
fprintf('[PASS] %d/%d Simscape solver runs completed.\n',Nscenario,Nscenario);
if checksPass
    fprintf('[PASS] Numerical checks within PROVISIONAL envelope for tested forces.\n');
else
    fprintf(2,'[CHECK] At least one stationarity/pose/slope/envelope check needs review.\n');
end
fprintf('[LIMIT] No mechanical end-stops, actual geometric travel limits, ');
fprintf('tires, ground clearance, or chassis freedom.\n');
fprintf('[SAFE] V14M model and all prior SLX files not modified.\n');
fprintf('[SAVE] CSV/MAT/PNG in %s\n',N.results);
end

function out=readPosition(ts,t)
tr=double(ts.Time(:)); d=double(squeeze(ts.Data));
if size(d,1)==3 && size(d,2)==numel(tr),d=d.';end
assert(size(d,1)==numel(tr) && size(d,2)==3, ...
    'Wheel sensor expected N-by-3, obtained %s',mat2str(size(d)));
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2 && tr(1)<=t(1)+1e-9 && tr(end)>=t(end)-1e-9, ...
    'Transform Sensor does not span requested time range.');
out=interp1(tr,d(ia,:),t,'linear','extrap');
end
function out=readForce(ts,t)
tr=double(ts.Time(:));d=double(ts.Data(:));
assert(numel(tr)==numel(d),'Coilover force data size mismatch.');
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2 && tr(1)<=t(1)+1e-9 && tr(end)>=t(end)-1e-9, ...
    'Coilover force sensor does not span requested time range.');
out=interp1(tr,d(ia),t,'linear','extrap');
end
