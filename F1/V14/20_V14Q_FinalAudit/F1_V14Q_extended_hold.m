function result=F1_V14Q_extended_hold(projectRoot)
% F1_V14Q_EXTENDED_HOLD - test late stabilization without modifying models.
% Five fresh simulations: BASELINE, FL +/-1150 N, RL -600 N, RR -600 N.
% Compare transient early hold (3.4..3.9 s) to late hold (7..7.5 s).
% MATLAB R2025b and the V14P model built and saved earlier are required.
if nargin<1 || isempty(projectRoot)
    error('V14Q:RootRequired','Pass the V14 project root explicitly.');
end
projectRoot=char(projectRoot);
res=fullfile(projectRoot,'04_Results');
model='F1_V14P_ALL_3D_Kinematics';
file=fullfile(res,[model '.slx']);
assert(isfile(file),'V14P model missing: %s',file);
base=load(fullfile(res,'F1_V14M_Report.mat'),'report');
T=base.report.summary;
ids={'FL','FR','RL','RR'};
forces=zeros(4,1);
for k=1:4
    idx=find(string(T.Corner)==string(ids{k}),1);
    assert(~isempty(idx),'No static force for %s.',ids{k});
    forces(k)=T.AssumedSupport_N(idx);
end
cases=struct('name',{'BASELINE','FL','FL','RL','RR'}, ...
    'delta',{0,-1150,1150,-600,-600});
endTime=8.0;dt=.02;
t=(0:dt:endTime)';
rampStart=.35;rampEnd=1.35;
u=zeros(size(t));j=(t>=rampStart & t<rampEnd);
v=(t(j)-rampStart)/(rampEnd-rampStart);
u(j)=v.^2.*(3-2*v);u(t>=rampEnd)=1;
winEarly=t>=3.40 & t<=3.90;
winLate=t>=7.00 & t<=7.50;
assert(nnz(winEarly)>5 && nnz(winLate)>5);
wasLoaded=bdIsLoaded(model);
if ~wasLoaded,load_system(file);end

results=table();baseline=[];
fprintf('\n=== V14Q EXTENDED HOLD (no SLX changes) ===\n');
fprintf('Five 8-s solver runs; compare early and late hold after stable load.\n');
try
    for ci=1:numel(cases)
        name=cases(ci).name;delta=cases(ci).delta;
        fprintf('[V14Q] %d/%d: %s %+g N ...\n',ci,numel(cases),name,delta);
        in=Simulink.SimulationInput(model);
        for k=1:4
            f=forces(k);
            if strcmp(name,ids{k}),f=f+delta;end
            assert(f>0 && f<3300,'Invalid assumed support force: %s %.2f N',ids{k},f);
            in=in.setVariable(['F1_V14L_cmd_' ids{k}],timeseries(f*u,t));
        end
        in=in.setModelParameter('StopTime',num2str(endTime));
        out=sim(in);
        z=struct();
        for k=1:4
            id=ids{k};
            ts=out.get(['F1_V14L_pos_' id]);
            assert(isa(ts,'timeseries'),'Position timeseries missing %s.',id);
            xyz=extractPosition(ts,t);
            z.(id)=1000*xyz(:,3);
        end
        if ci==1,baseline=z;continue;end
        id=name;
        dz=z.(id)-baseline.(id);
        holdEarly=mean(dz(winEarly));
        holdLate=mean(dz(winLate));
        driftEarly=mean(abs(diff(dz(winEarly))./diff(t(winEarly))));
        driftLate=mean(abs(diff(dz(winLate))./diff(t(winLate))));
        zLoaded=z.(id);
        absoluteLateDrift=mean(abs(diff(zLoaded(winLate))./diff(t(winLate))));
        row=table(string(id),delta,holdEarly,holdLate, ...
            holdLate-holdEarly,driftEarly,driftLate,absoluteLateDrift, ...
            'VariableNames',{'Corner','SignedOffset_N', ...
            'EarlyMeanDeltaZ_mm','LateMeanDeltaZ_mm', ...
            'EarlyToLateChange_mm','EarlyDrift_mmps', ...
            'LateDifferentialDrift_mmps','LateAbsoluteDrift_mmps'});
        results=[results;row]; %#ok<AGROW>
    end
catch ME
    if ~wasLoaded && bdIsLoaded(model),close_system(model,0);end
    rethrow(ME);
end
if ~wasLoaded && bdIsLoaded(model),close_system(model,0);end
result=struct();result.table=results;result.simulationsCompleted=numel(cases);
result.lateHoldConverged=all(results.LateDifferentialDrift_mmps<=.10 & ...
    results.LateAbsoluteDrift_mmps<=.10);
result.threshold_mmps=.10;
result.sourceModel=model;
result.sourceModelUnmodified=true;
result.isTireRideCertification=false;
prefix=fullfile(res,'F1_V14Q_Extended_Hold');
writetable(results,[prefix '.csv']);save([prefix '.mat'],'result');
fprintf('\n=== V14Q EXTENDED HOLD RESULTS ===\n');disp(results);
if result.lateHoldConverged
    fprintf('[PASS] Selected late-hold cases within 0.10 mm/s (selected cases only).\n');
else
    fprintf('[CHECK] One or more selected cases still drift at t=7.0..7.5 s.\n');
end
fprintf('[SAFE] Simscape models and parameters unchanged.\n');
end

function xyz=extractPosition(ts,t)
a=double(ts.Data);tt=double(ts.Time(:));n=numel(tt);
if ismatrix(a)&&size(a,1)==n&&size(a,2)==3
    v=a;
elseif ismatrix(a)&&size(a,1)==3&&size(a,2)==n
    v=a.';
elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n
    v=reshape(a,3,n).';
elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
    v=reshape(permute(a,[2 1 3]),3,n).';
else
    error('V14Q:XYZ','Unexpected position data %s.',mat2str(size(a)));
end
[tt,ia]=unique(tt,'stable');
assert(numel(tt)>1 && min(tt)<=min(t)+1e-9 && max(tt)>=max(t)-1e-9, ...
    'Position timeseries does not cover requested duration.');
xyz=interp1(tt,v(ia,:),t,'linear','extrap');
assert(all(isfinite(xyz(:))),'Nonfinite position data.');
end
