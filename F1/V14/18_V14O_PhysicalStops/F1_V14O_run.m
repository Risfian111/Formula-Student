function report=F1_V14O_run(root)
% Independent wheel bump/rebound with/without SOFT stops, fixed chassis.
% No tire/road contacts or 3D collision checking. R2025b.
O=F1_V14O_config(root);C=O.C;ids=O.ids;
assert(isfile(O.modelFile),'Run F1_V14O_build(root) first.');
wasLoaded=bdIsLoaded(O.model);
if ~wasLoaded,load_system(O.modelFile);end
for k=1:4
    id=ids{k};
    assert(getSimulinkBlockHandle([O.model '/' id '_V14O_Stop_Force_On_Wheel'])>0, ...
        '%s soft stop block missing; rebuild V14O.',id);
    assert(strcmpi(get_param([O.model '/' id '_V14O_Stop_Force_On_Wheel'], ...
        'ForceResolutionFrame'),'World'), ...
        '%s stop force is not World-resolved.',id);
end
% Unit tests for reference law: no stop inside, correct restoring sign outside.
testF=F1_V14O_stop_law(O.expectedStaticZ_m(1)+[-.03,0,.03], ...
    O.expectedStaticZ_m(1),.02,.02,O.kLinear_Npm,O.kCubic_Npm3);
assert(testF(1)>0 && testF(2)==0 && testF(3)<0, ...
    'Soft-stop sign logic invalid.');
% Five test settings per corner; 8 extra references without stop at high load.
scenarios=table();
scenarios=appendCase(scenarios,'BASELINE',0,true);
for k=1:4
    for j=1:numel(O.signedOffsets_N)
        scenarios=appendCase(scenarios,ids{k},O.signedOffsets_N(j),true);
    end
end
if O.runNoStopReference
    for k=1:4
        for f=[-1150,1150]
            scenarios=appendCase(scenarios,ids{k},f,false);
        end
    end
end
t=(0:.02:O.stop_s)';
u=zeros(size(t));
idx=t>=C.rampStart_s & t<C.rampEnd_s;
r=(t(idx)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(idx)=r.^2.*(3-2*r);
u(t>=C.rampEnd_s)=1;
iHold=t>=O.holdStart_s & t<=O.holdEnd_s;
assert(nnz(iHold)>=5,'Hold window too short.');

fprintf('\n=== V14O INDIVIDUAL WHEEL SOFT-STOP TEST ===\n');
fprintf('One-wheel-at-a-time; other 3 supports stay nominal.\n');
fprintf('Stop zone: %.1f mm bump / %.1f mm rebound.\n', ...
    O.bumpLimit_mm,O.reboundLimit_mm);
fprintf('Soft stiffness: %.0f N/m + %.3g N/m^3 cubic. No discrete impact model.\n', ...
    O.kLinear_Npm,O.kCubic_Npm3);
results=table();telemetry=table();
refXYZ=[];
for si=1:height(scenarios)
    whichCorner=char(scenarios.ExcitedCorner(si));
    dF=scenarios.Offset_N(si);
    active=scenarios.StopsEnabled(si);
    fprintf('[V14O] Solver %d/%d: %s %+g N, stops %s ...\n', ...
        si,height(scenarios),whichCorner,dF,ternary(active,'ON','OFF'));
    in=Simulink.SimulationInput(O.model);
    for k=1:4
        id=ids{k};total=C.cornerSupport_N(k);
        if strcmp(whichCorner,id),total=total+dF;end
        assert(total>0 && total<O.maxTotalSupport_N, ...
            'Support load out of range for %s: %.1f N',id,total);
        in=in.setVariable(['F1_V14L_cmd_' id],timeseries(total*u,t));
        if ~active
            in=in.setBlockParameter([O.model '/' id '_V14O_Stop_Linear_Gain'],'Gain','0');
            in=in.setBlockParameter([O.model '/' id '_V14O_Stop_Cubic_Gain'],'Gain','0');
        end
    end
    in=in.setModelParameter('StopTime',num2str(O.stop_s));
    out=sim(in);
    data=struct();
    trace=table(repmat(si,numel(t),1),t, ...
        'VariableNames',{'Trial','Time_s'});
    for k=1:4
        id=ids{k};
        q=out.get(['F1_V14L_pos_' id]);
        v=out.get(['F1_V14O_stop_' id]);
        c=out.get(['F1_V14L_coil_' id]);
        assert(isa(q,'timeseries')&&isa(v,'timeseries')&&isa(c,'timeseries'), ...
            'Missing wheel/stop/coil telemetry %s',id);
        xyz=readTS(q,t,3);
        stopF=readTS(v,t,1);
        coilF=readTS(c,t,1);
        assert(all(isfinite(xyz(:))) && all(isfinite(stopF)) && ...
            all(isfinite(coilF)),'Invalid telemetry %s',id);
        data.(id)=struct('xyz',xyz,'stop',stopF,'coil',coilF);
        trace.(['Z_' id '_mm'])=1000*xyz(:,3);
        trace.(['Stop_' id '_N'])=stopF;
    end
    telemetry=[telemetry;trace]; %#ok<AGROW>
    if si==1
        refXYZ=data;
    end
    for k=1:4
        id=ids{k};
        xyz=data.(id).xyz;ref=refXYZ.(id).xyz;
        dz=1000*(xyz(:,3)-ref(:,3));
        drift=mean(abs(diff(xyz(iHold,3))./diff(t(iHold))))*1000;
        holdZ=mean(dz(iHold));
        maxAbsStop=max(abs(data.(id).stop));
        holdStop=mean(data.(id).stop(iHold));
        lat=mean(1000*hypot(xyz(iHold,1)-ref(iHold,1), ...
            xyz(iHold,2)-ref(iHold,2)));
        newrow=table(si,string(whichCorner),string(id),dF,active, ...
            holdZ,max([dz;0]),max([-dz;0]),drift, ...
            maxAbsStop,holdStop,lat, ...
            'VariableNames',{'Trial','ExcitedCorner','MeasuredCorner','SignedOffset_N', ...
            'StopsEnabled','HoldDeltaZ_mm','PeakBump_mm','PeakRebound_mm', ...
            'HoldDrift_mmps','PeakAbsStopForce_N','HoldStopForce_N', ...
            'HoldLateralShift_mm'});
        results=[results;newrow]; %#ok<AGROW>
    end
end
% Only evaluate each excited corner's own response. Other corners serve as
% cross-coupling checks and are saved in the detailed results table.
excited=results(results.MeasuredCorner==results.ExcitedCorner,:);
paired=table();
for k=1:4
    id=string(ids{k});
    for signedF=[-1150,1150]
        on=excited(excited.ExcitedCorner==id & excited.SignedOffset_N==signedF & ...
            excited.StopsEnabled,:);
        off=excited(excited.ExcitedCorner==id & excited.SignedOffset_N==signedF & ...
            ~excited.StopsEnabled,:);
        if height(on)==1 && height(off)==1
            p=table(id,signedF,on.HoldDeltaZ_mm,off.HoldDeltaZ_mm, ...
                abs(off.HoldDeltaZ_mm)-abs(on.HoldDeltaZ_mm),on.PeakAbsStopForce_N, ...
                'VariableNames',{'Corner','SignedOffset_N','WithStopHoldDeltaZ_mm', ...
                'WithoutStopHoldDeltaZ_mm','TravelReduction_mm','PeakStopForce_N'});
            paired=[paired;p]; %#ok<AGROW>
        end
    end
end
hasStopEngagement=any(abs(excited.HoldStopForce_N)>1 & excited.StopsEnabled & ...
    abs(excited.SignedOffset_N)>=1000);
physicalBenefit=isempty(paired) || all(paired.TravelReduction_mm>-.05);
maxStaticError=max(abs(results.HoldDeltaZ_mm(results.Trial==1)));
report=struct();
report.model=O.model;report.solverCompleted=true;
report.trialsCompleted=height(scenarios);
report.independentWheelCases=true;
report.softStopsInstalled=true;
report.stopEngagementObserved=hasStopEngagement;
report.engagementReducedTravel=physicalBenefit;
report.allChecksPass=hasStopEngagement&&physicalBenefit;
report.cases=results;report.paired=paired;
report.staticBaselineHoldDelta_mm=maxStaticError;
report.actualCollisionGeometryValidated=false;
report.mechanicalHardLimitCertified=false;
report.freeChassis=false;report.tireRoadContact=false;
report.notes=['Z-relative penalty soft-stops with equal/opposite world-Z ' ...
    'forces. Independent excitation under fixed chassis, no solid-body ' ...
    'collision clearance, stops are assumed.'];
prefix=fullfile(O.results,O.reportPrefix);
writetable(results,[prefix 'All_Corners_Cases.csv']);
writetable(telemetry,[prefix 'Telemetry.csv']);
if ~isempty(paired),writetable(paired,[prefix 'Stop_ON_vs_OFF.csv']);end
save([prefix 'Report.mat'],'report','O','scenarios');
try
    fig=figure('Name','V14O independent wheel end-stop validation','Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    for k=1:4
        nexttile;hold on;
        id=string(ids{k});p=excited(excited.ExcitedCorner==id,:);
        on=p(p.StopsEnabled,:); off=p(~p.StopsEnabled,:);
        plot(on.SignedOffset_N,on.HoldDeltaZ_mm,'o-', ...
            'LineWidth',1.3,'DisplayName','Soft stop ON');
        if ~isempty(off),plot(off.SignedOffset_N,off.HoldDeltaZ_mm,'x--', ...
            'LineWidth',1.3,'DisplayName','Stop OFF');end
        yline(O.bumpLimit_mm,':','Bump candidate');
        yline(-O.reboundLimit_mm,':','Rebound candidate');
        xlabel('Extra world-Z support on only this corner (N)');
        ylabel('Wheel delta Z from static (mm)');title(char(id));grid on;
        legend('Location','best');
    end
    exportgraphics(fig,[prefix 'SoftStop_Response.png'],'Resolution',160);
catch ME
    warning('V14O:Plot','Optional plot export failed: %s',ME.message);
end
fprintf('\n=== V14O SOFT-STOP SIMULATION RESULTS ===\n');
if ~isempty(paired),disp(paired);end
fprintf('[PASS] %d/%d solver runs completed.\n',height(scenarios),height(scenarios));
if hasStopEngagement
    fprintf('[OBSERVED] Soft end-stop force engaged at high-load hold.\n');
else
    fprintf(2,'[CHECK] No end-stop force observed; test forces did not reach assumed limits.\n');
end
if ~physicalBenefit
    fprintf(2,'[CHECK] Some ON/OFF results do not show reduced held travel; inspect plots.\n');
end
fprintf('[LIMIT] Not real CAD collision clearance or a certified hard stop.\n');
fprintf('[SAVE] CSV/MAT/PNG to %s\n',O.results);
end

function T=appendCase(T,which,dF,on)
row=table(string(which),double(dF),logical(on), ...
    'VariableNames',{'ExcitedCorner','Offset_N','StopsEnabled'});
T=[T;row];
end
function out=readTS(ts,t,nCol)
tr=double(ts.Time(:));d=double(squeeze(ts.Data));
if isvector(d) && nCol==1,d=d(:);end
if size(d,1)==nCol && size(d,2)==numel(tr),d=d.';end
assert(size(d,1)==numel(tr) && size(d,2)==nCol, ...
    'Unexpected timeseries size: %s, expected %d channels',mat2str(size(d)),nCol);
[tr,ia]=unique(tr,'stable');
assert(numel(tr)>=2 && tr(1)<=t(1)+1e-9 && tr(end)>=t(end)-1e-9, ...
    'Timeseries does not span full test duration.');
out=interp1(tr,d(ia,:),t,'linear','extrap');
end
function s=ternary(cond,a,b)
if cond,s=a;else,s=b;end
end
