function report=F1_V14Q3_run(root,selection)
% F1_V14Q3_RUN - Simulate NEW compound-chassis candidate and sample
% wheel-cylinder / compound-brick distance using V14P direct 3D p, R.
%
% report=F1_V14Q3_run(root);       % baseline + RL/RR +/-1150 N: 5 runs
% report=F1_V14Q3_run(root,'ALL'); % baseline + all corners +/-1150 N: 9
%
% Positive sampled gap is NOT CAD or continuous collision certification.
if nargin<1||isempty(root),error('V14Q3:Root','Pass root explicitly.');end
if nargin<2||isempty(selection),selection='REAR';end
selection=upper(char(selection));
assert(any(strcmp(selection,{'REAR','ALL'})), ...
    'Selection must be REAR or ALL.');
G=F1_V14Q3_design(root);
O=F1_V14O_config(root);C=O.C;ids=O.ids;
res=fullfile(char(root),'04_Results');
mdl=G.candidateModel;
file=fullfile(res,[mdl '.slx']);
assert(isfile(file), ...
    'V14Q3 model absent. Run F1_V14Q3_build(root) first.');
loaded=bdIsLoaded(mdl);
if ~loaded,load_system(file);end
assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
    'V14Q3 model has unsaved edits. Save a separate copy or close it.');
checkSegments(mdl,G);
cases=struct('id','BASELINE','deltaF',0);
if strcmp(selection,'REAR'),chosen={'RL','RR'};else,chosen=ids;end
for k=1:numel(chosen)
    cases(end+1)=struct('id',chosen{k},'deltaF',-1150); %#ok<AGROW>
    cases(end+1)=struct('id',chosen{k},'deltaF',1150); %#ok<AGROW>
end
stopT=12;
t=(0:.025:stopT)';
u=zeros(size(t));
ix=t>=C.rampStart_s&t<C.rampEnd_s;
s=(t(ix)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(ix)=s.^2.*(3-2*s);
u(t>=C.rampEnd_s)=1;
tq=unique([0:.2:stopT,10.5:.1:11.5])';
rows=table();
minY=inf(1,4);
fprintf('\n=== V14Q3 COMPOUND REAR CHASSIS SOLVER + DYNAMIC CLEARANCE ===\n');
fprintf('Cases %d x %.0fs, fixed chassis. Old V14P remains unchanged.\n', ...
    numel(cases),stopT);
fprintf('Target: no sampled overlap; desired sample gap >=10 mm.\n');
try
    for ci=1:numel(cases)
        excited=cases(ci).id;offset=cases(ci).deltaF;
        fprintf('[V14Q3] Solver %d/%d: %s %+d N ...\n',ci,numel(cases),excited,offset);
        si=Simulink.SimulationInput(mdl);
        for k=1:4
            id=ids{k};F=C.cornerSupport_N(k);
            if strcmp(id,excited),F=F+offset;end
            assert(F>0 && F<O.maxTotalSupport_N, ...
                'Requested support %.1f N out of V14O validated range: %s',F,id);
            si=si.setVariable(['F1_V14L_cmd_' id],timeseries(F*u,t));
        end
        si=si.setModelParameter('StopTime',num2str(stopT));
        result=sim(si);
        for k=1:4
            id=ids{k};
            tsP=result.get(['F1_V14L_pos_' id]);
            tsR=result.get(['F1_V14P_R_' id]);
            assert(isa(tsP,'timeseries')&&isa(tsR,'timeseries'), ...
                'Missing p/R sensor output on %s',id);
            P=extractXYZ(tsP,tq);
            R=extractR(tsR,tq);
            % Each measured pose is evaluated against BOTH old and candidate
            % geometry to give apples-to-apples proxy comparisons.
            rad=G0radius(id);w=G0width(id);
            oldD=nan(numel(tq),1);newD=oldD;inside=false(numel(tq),1);
            for m=1:numel(tq)
                old=F1_V14Q2_tire_box(P(m,:),R(:,:,m),rad,w,G.chassisOriginalDims_m);
                cur=F1_V14Q3_tire_compound(P(m,:),R(:,:,m),rad,w,G.boxes);
                oldD(m)=1000*old.minSampledSignedDistance_m;
                newD(m)=1000*cur.minSampledSignedDistance_m;
                inside(m)=cur.sampledPrimitiveOverlap;
                minY(k)=min(minY(k),cur.innerMostAbsY_m);
            end
            rows=[rows;table(string(excited),offset,string(id), ...
                min(oldD),min(newD),100*mean(inside), ...
                min(newD)-min(oldD), ...
                'VariableNames',{'ExcitedCorner','DeltaForce_N','MeasuredCorner', ...
                'OriginalBrickWorstSampleGap_mm', ...
                'CandidateWorstSampleGap_mm', ...
                'CandidatePctSamplesWithOverlap','GapImprovement_mm'})]; %#ok<AGROW>
        end
    end
    summary=table();
    for k=1:4
        id=ids{k};mask=rows.MeasuredCorner==string(id);
        oldWorst=min(rows.OriginalBrickWorstSampleGap_mm(mask));
        newWorst=min(rows.CandidateWorstSampleGap_mm(mask));
        worstPct=max(rows.CandidatePctSamplesWithOverlap(mask));
        label="CHECK sampled proxy clearance: not continuous/CAD";
        if newWorst<0
            label="FAIL: sampled proxy overlap persists";
        elseif newWorst>=10
            label="PASS sampled proxy gap >=10 mm; NOT CAD-cleared";
        else
            label="CHECK: sampled gap below 10 mm";
        end
        summary=[summary;table(string(id),oldWorst,newWorst, ...
            worstPct,string(label), ...
            'VariableNames',{'Corner','OriginalWorstSampleGap_mm', ...
            'CandidateWorstSampleGap_mm','CandidateMaxOverlapPercent', ...
            'ProxyScreenStatus'})]; %#ok<AGROW>
    end
    report=struct('sourceModel',G.sourceModel,'testedModel',mdl, ...
        'selection',selection,'simulationsCompleted',numel(cases), ...
        'modelSolved',true,'cases',rows,'summary',summary, ...
        'geometry',G,'actualCADValidated',false, ...
        'continuousCollisionValidated',false, ...
        'suspensionLinkClearanceValidated',false, ...
        'isFreeChassis',false,'physicsSourceModified',false);
    base=fullfile(res,['F1_V14Q3_CompoundRearClearance_' selection]);
    writetable(rows,[base '_Cases.csv']);
    writetable(summary,[base '_Summary.csv']);
    save([base '_Report.mat'],'report');
    fprintf('\n=== V14Q3 OLD vs NEW COMPOUND PROXY CLEARANCE ===\n');
    disp(summary);
    fprintf('[PASS] %d/%d solver runs completed.\n',numel(cases),numel(cases));
    if all(summary.CandidateWorstSampleGap_mm>=10)
        fprintf('[PASS] SAMPLE-based >=10 mm proxy clearance in tested cases.\n');
    else
        fprintf('[CHECK] One or more corners failed the 10 mm sampled proxy clearance.\n');
    end
    fprintf('[LIMIT] No CAD, continuous collision, tire deformation, steering sweep or arm clearance.\n');
    fprintf('[LIMIT] Chassis CG and inertia change; free-chassis load split unvalidated.\n');
    fprintf('[SAVE] %s_{Cases,Summary}.csv + MAT\n',base);
    try
        F1_V14Q3_plot_layout(G,res);
    catch Ep
        warning('V14Q3:Plot','Optional geometry plot failed: %s',Ep.message);
    end
catch ME
    if ~loaded,close_system(mdl,0);end
    rethrow(ME);
end
if ~loaded,close_system(mdl,0);end

    function rad=G0radius(~)
        rad=O.C.baseParams.tireRadius_m;
    end
    function w=G0width(id)
        w=O.C.baseParams.frontTireWidth_m;
        if startsWith(id,'R'),w=O.C.baseParams.rearTireWidth_m;end
    end
end

function checkSegments(mdl,G)
core=str2num(get_param([mdl '/Fixed_Chassis'],'BrickDimensions')); %#ok<ST2NM>
assert(max(abs(core-G.coreDims_m))<1e-8,'Wrong center core dimensions.');
for k=2:3
    b=[mdl '/V14Q3_' G.boxes(k).name '_Solid'];
    assert(getSimulinkBlockHandle(b)>0,'Missing compound chassis solid: %s',b);
    v=str2num(get_param(b,'BrickDimensions')); %#ok<ST2NM>
    assert(max(abs(v-G.boxes(k).dims_m))<1e-8,'Wrong panel dimensions.');
end
end

function xyz=extractXYZ(ts,tq)
t0=double(ts.Time(:));n=numel(t0);a=double(ts.Data);
if ismatrix(a)&&isequal(size(a),[n 3]),m=a;
elseif ismatrix(a)&&isequal(size(a),[3 n]),m=a.';
elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n
    m=reshape(a,3,n).';
elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
    m=reshape(permute(a,[2 1 3]),3,n).';
else
    error('V14Q3:PositionShape','Unsupported p signal shape: %s',mat2str(size(a)));
end
assert(all(isfinite(m(:))));
xyz=interp1(t0,m,tq,'linear','extrap');
end

function rot=extractR(ts,tq)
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
    error('V14Q3:RotationShape','Unsupported R signal shape: %s',mat2str(size(a)));
end
q=interp1(t0,reshape(d,9,n).',tq,'nearest','extrap');
rot=reshape(q.',3,3,numel(tq));
end
