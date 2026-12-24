function report=F1_V14R1_run(root,selection)
% V14R1 sim tests (fixed chassis). No graphics/exportgraphics/close_system.
% Simulate newly split upper/lower A-arm rigid bodies; check clearance proxy
% and steady wheel Z relative to baseline. No mechanical certification.
assert(nargin>=1&&isfolder(root),'Pass project root');root=char(root);
if nargin<2||isempty(selection),selection='REAR';end
selection=upper(char(selection));
assert(any(strcmp(selection,{'REAR','ALL'})),'Use REAR or ALL');
G=F1_V14Q3_design(root); O=F1_V14O_config(root);C=O.C;
mdl='F1_V14R1_ALL_DualBranchAArm';
res=fullfile(root,'04_Results');file=fullfile(res,[mdl '.slx']);
assert(isfile(file),'Build V14R1 model before running it.');
if ~bdIsLoaded(mdl),load_system(file);end
assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
    'Model has unsaved edits. Close/rebuild or save separate copy.');
ids={'FL','FR','RL','RR'};chosen=ids;
if strcmp(selection,'REAR'),chosen={'RL','RR'};end
cases=struct('id','BASELINE','offset_N',0);
for i=1:numel(chosen)
    cases(end+1)=struct('id',chosen{i},'offset_N',-1150); %#ok<AGROW>
    cases(end+1)=struct('id',chosen{i},'offset_N',1150); %#ok<AGROW>
end
stopT=12;t=(0:.025:stopT)';u=zeros(size(t));
on=t>=C.rampStart_s&t<C.rampEnd_s;
s=(t(on)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(on)=s.^2.*(3-2*s);u(t>=C.rampEnd_s)=1;
tq=unique([0:.2:stopT,10.5:.1:11.5])';
rows=table();baselineZ=nan(1,4);baseLastZ=nan(1,4);
fprintf('\n=== V14R1 DOUBLE-BRANCH A-ARM PHYSICAL SOLVER ===\n');
fprintf('[INFO] %d cases, 12 s, no plot generation.\n',numel(cases));
for ci=1:numel(cases)
    excited=cases(ci).id;offset=cases(ci).offset_N;
    fprintf('[V14R1] Solver %d/%d: %s %+d N ...\n',ci,numel(cases),excited,offset);
    si=Simulink.SimulationInput(mdl);
    for i=1:4
        id=ids{i};F=C.cornerSupport_N(i);
        if strcmp(id,excited),F=F+offset;end
        assert(F>0&&F<O.maxTotalSupport_N, ...
            'Support %.2f N outside validated load bracket %s.',F,id);
        si=si.setVariable(['F1_V14L_cmd_' id],timeseries(F*u,t));
    end
    si=si.setModelParameter('StopTime',num2str(stopT));
    result=sim(si);
    for i=1:4
        id=ids{i};
        pos=result.get(['F1_V14L_pos_' id]);
        rot=result.get(['F1_V14P_R_' id]);
        assert(isa(pos,'timeseries')&&isa(rot,'timeseries'), ...
            'Missing pose signal for %s',id);
        xyz=xyzSamples(pos,tq);Rm=rotSamples(rot,tq);
        if ci==1,baselineZ(i)=mean(xyz(tq>=10.5& tq<=11.5,3));end
        rad=C.baseParams.tireRadius_m;
        width=C.baseParams.frontTireWidth_m;
        if startsWith(id,'R'),width=C.baseParams.rearTireWidth_m;end
        d=nan(numel(tq),1);overlap=false(numel(tq),1);
        for j=1:numel(tq)
            g=F1_V14Q3_tire_compound(xyz(j,:),Rm(:,:,j),rad,width,G.boxes);
            d(j)=1000*g.minSampledSignedDistance_m;
            overlap(j)=g.sampledPrimitiveOverlap;
        end
        mask=tq>=10.5&tq<=11.5;
        zz=xyz(mask,3)*1000;
        % Mean signed linear drift (mm/s), not mean abs velocity.
        linearDrift=polyfit(tq(mask),zz,1);
        meanHold=mean(zz);
        % DeltaZ only valid after baseline has run (first case).
        wheelDelta=meanHold-1000*baselineZ(i);
        rows=[rows;table(string(excited),offset,string(id), ...
            wheelDelta, min(d), 100*mean(overlap), linearDrift(1), ...
            'VariableNames',{'ExcitedCorner','Offset_N','MeasuredCorner', ...
            'HoldWheelZDeltaFromBaseline_mm','WorstProxyGap_mm', ...
            'PercentSamplesOverlapping','LateSignedTrend_mmps'})]; %#ok<AGROW>
    end
end
summary=table();
for i=1:4
    id=ids{i};mask=rows.MeasuredCorner==string(id);
    worst=min(rows.WorstProxyGap_mm(mask));
    pct=max(rows.PercentSamplesOverlapping(mask));
    lateMax=max(abs(rows.LateSignedTrend_mmps(mask)));
    status="CHECK";
    if worst>=10&&pct==0,status="PASS PROXY";end
    summary=[summary;table(string(id),worst,pct,lateMax,status, ...
        'VariableNames',{'Corner','WorstSampledGap_mm', ...
        'MaxOverlapPct','MaxLateSignedTrend_mmps','Screen'})]; %#ok<AGROW>
end
report=struct('testedModel',mdl,'selection',selection, ...
    'simulationsCompleted',numel(cases),'cases',rows,'summary',summary, ...
    'solverVerified',true,'sourceUnchanged',true, ...
    'trueTwoBearingReactionsVerified',false, ...
    'rackSteeringValidated',false,'cadClearanceValidated',false, ...
    'suspensionLinkClearanceValidated',false,'freeChassisValidated',false);
base=fullfile(res,['F1_V14R1_DualBranchAArm_' selection]);
writetable(rows,[base '_Cases.csv']);
writetable(summary,[base '_Summary.csv']);
save([base '_Report.mat'],'report');
fprintf('\n=== V14R1 RESULT ===\n');disp(summary);
fprintf('[PASS] %d/%d solver runs completed.\n',numel(cases),numel(cases));
if all(summary.WorstSampledGap_mm>=10)
    fprintf('[PASS] >=10 mm sampled primitive tire/chassis proxy gap.\n');
else
    fprintf('[CHECK] One or more sampled primitive tire/chassis proxy gaps <10 mm.\n');
end
fprintf('[LIMIT] Inertia changed due to dual branches; no CAD or link-link collision validated.\n');
fprintf('[LIMIT] Existing single coaxial inner revolute; steering remains fixed-distance toe link.\n');
fprintf('[SAVE] %s_{Cases,Summary}.csv + MAT\n',base);
fprintf('[SAFE] No exportgraphics, no automatic close_system, no source SLX edits.\n');
fprintf('[DONE] V14R1 solver complete.\n');
end
function xyz=xyzSamples(ts,tq)
t0=double(ts.Time(:));n=numel(t0);a=double(ts.Data);
if ismatrix(a)&&isequal(size(a),[n 3]),m=a;
elseif ismatrix(a)&&isequal(size(a),[3 n]),m=a.';
elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n
    m=reshape(a,3,n).';
elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
    m=reshape(permute(a,[2 1 3]),3,n).';
else
    error('V14R1:XYZ','Unknown xyz signal shape: %s',mat2str(size(a)));
end
xyz=interp1(t0,m,tq,'linear','extrap');assert(all(isfinite(xyz(:))));
end
function rot=rotSamples(ts,tq)
t0=double(ts.Time(:));n=numel(t0);a=double(ts.Data);
if size(a,1)==3&&size(a,2)==3&&size(a,3)==n
    d=a;
elseif size(a,1)==n&&size(a,2)==3&&size(a,3)==3
    d=permute(a,[2 3 1]);
elseif ismatrix(a)&&size(a,1)==n&&size(a,2)==9
    d=reshape(a.',3,3,n);
elseif n==1&&isequal(size(a),[3 3])
    d=reshape(a,3,3,1);
else
    error('V14R1:Rotation','Unknown R signal shape: %s',mat2str(size(a)));
end
q=interp1(t0,reshape(d,9,n).',tq,'nearest','extrap');
rot=reshape(q.',3,3,numel(tq));
end
