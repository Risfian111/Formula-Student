function report = F1_V14Q2_run(root, selection)
% F1_V14Q2_RUN Non-destructive dynamic primitive clearance screening.
% MATLAB R2025b / Simulink / Simscape Multibody.
%
% Usage: report = F1_V14Q2_run(root);         % REAR (5 x 12 s)
%        report = F1_V14Q2_run(root,'ALL');    % ALL (9 x 12 s)
%
% Reuses existing V14P wheel-center p and rotation R sensor signals.
% Does NOT modify or save any .slx or hardpoint/calibration parameter.
% WARNING: V14 tire is a solid cylindrical proxy; chassis is a Brick Solid.
% Observed solid-boundary/brick intersections are proxy collisions only,
% NOT validation of an actual F1 tire and shaped monocoque CAD geometry.
if nargin<1||isempty(root),error('V14Q2:Root','Pass root explicitly.');end
if nargin<2||isempty(selection),selection='REAR';end
selection=upper(char(selection));
assert(any(strcmp(selection,{'REAR','ALL'})),'Selection must be REAR or ALL.');
root=char(root);
info=F1_V14Q2_preflight(root);
O=F1_V14O_config(root);C=O.C;ids=O.ids;
mdl='F1_V14P_ALL_3D_Kinematics';
wasLoaded=bdIsLoaded(mdl);
if ~wasLoaded,load_system(info.modelFile);end
% Avoid inadvertently comparing against an unsaved modified open model.
assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
    'V14P is open with unsaved modifications. Save a separate copy or close it first.');
scenarios=struct('id','BASELINE','offset',0);
if strcmp(selection,'REAR'),testIds={'RL','RR'};else,testIds=ids;end
for k=1:numel(testIds)
    scenarios(end+1)=struct('id',testIds{k},'offset',-1150); %#ok<AGROW>
    scenarios(end+1)=struct('id',testIds{k},'offset', 1150); %#ok<AGROW>
end
stopT=12;
t=(0:.025:stopT)';
u=zeros(size(t));
ix=t>=C.rampStart_s & t<C.rampEnd_s;
s=(t(ix)-C.rampStart_s)/(C.rampEnd_s-C.rampStart_s);
u(ix)=s.^2.*(3-2*s);
u(t>=C.rampEnd_s)=1;
% Resample at intervals for geometry screening. It is NOT continuous-time
% collision detection; impacts between samples could be missed.
tq=unique([0:.20:stopT, 10.5:.10:11.5])';
late=tq>=10.5 & tq<=11.5;
assert(nnz(late)>=5,'Insufficient late hold samples.');
rows=table();
baseline=struct();
minInnerY=inf(1,4);
fprintf('\n=== V14Q2 WHEEL CYLINDER vs CHASSIS BRICK 3D AUDIT ===\n');
fprintf('Cases %d, run length %.0fs, sample interval ~%.2fs.\n', ...
    numel(scenarios),stopT,.2);
fprintf('[LIMIT] Proxy solid intersection, NOT real tire/monocoque CAD clearance.\n');
try
for si=1:numel(scenarios)
    target=scenarios(si).id;dF=scenarios(si).offset;
    fprintf('[V14Q2] Solver %d/%d: %s %+d N ...\n', ...
        si,numel(scenarios),target,dF);
    in=Simulink.SimulationInput(mdl);
    for k=1:4
        id=ids{k};F=C.cornerSupport_N(k);
        if strcmp(target,id),F=F+dF;end
        assert(F>0&&F<O.maxTotalSupport_N, ...
            'Support %.1f N outside V14O tested range at %s.',F,id);
        in=in.setVariable(['F1_V14L_cmd_' id],timeseries(F*u,t));
    end
    in=in.setModelParameter('StopTime',num2str(stopT));
    out=sim(in);
    for k=1:4
        id=ids{k};
        tsP=out.get(['F1_V14L_pos_' id]);
        tsR=out.get(['F1_V14P_R_' id]);
        assert(isa(tsP,'timeseries')&&isa(tsR,'timeseries'), ...
            'Missing direct p/R wheel sensor output %s',id);
        P=extractPosition(tsP,tq);
        R=extractRotation(tsR,tq);
        if si==1,baseline.(id)=P;end
        centerShift_mm=1000*max(vecnorm(P-baseline.(id),2,2));
        g=info.corners.(id);
        sdf=zeros(numel(tq),1);
        overlap=false(numel(tq),1);
        innerY=inf;
        for m=1:numel(tq)
            cc=F1_V14Q2_tire_box(P(m,:),R(:,:,m), ...
                g.radius_m,g.width_m,info.chassisDims_m);
            sdf(m)=cc.minSampledSignedDistance_m*1000;
            overlap(m)=cc.sampledPrimitiveOverlap;
            innerY=min(innerY,cc.innerMostAbsY_m);
        end
        minInnerY(k)=min(minInnerY(k),innerY);
        worst=min(sdf);meanLate=mean(sdf(late));
        pct=100*mean(overlap);
        side=1000*(abs(P(:,2))-g.width_m/2-info.chassisDims_m(2)/2);
        row=table(string(target),dF,string(id),worst,meanLate,pct,...
            min(side),centerShift_mm, ...
            'VariableNames',{'ExcitedCorner','SignedOffset_N','MeasuredCorner',...
            'WorstSampledSurfaceDistance_mm','LateMeanSurfaceDistance_mm',...
            'PercentSampledTimesOverlapping','WorstCenterBasedSideGap_mm',...
            'MaxCenterTranslationFromBaseline_mm'});
        rows=[rows;row]; %#ok<AGROW>
    end
end
summary=table();
for k=1:4
    id=ids{k};sel=rows.MeasuredCorner==string(id);
    worst=min(rows.WorstSampledSurfaceDistance_mm(sel));
    maxPct=max(rows.PercentSampledTimesOverlapping(sel));
    flag="NO SAMPLED PROXY OVERLAP - NOT CAD CLEARED";
    if worst<-1e-7
        flag="CYLINDER-TO-BRICK PROXY OVERLAP";
    end
    summary=[summary;table(string(id),worst,maxPct,...
        1000*minInnerY(k),string(flag), ...
        'VariableNames',{'Corner','WorstSampledSurfaceDistance_mm',...
        'MaxPercentTimeOverlapping','MinimumInboardTireSurfaceAbsY_mm',...
        'ProxyGeometryStatus'})]; %#ok<AGROW>
end
% A guaranteed Y-only geometric separation from the RECTANGULAR proxy
% would require the chassis local half-width to stay inward of the
% innermost sampled tire point by a chosen 10 mm. This is a DESIGN OPTION,
% not an automatic geometry modification or a CAD-approved clearance.
rearIdx=[3 4];nominalWidth_mm=info.chassisDims_m(2)*1000;
conservativeRearMaxWidth_mm=2*(1000*min(minInnerY(rearIdx))-10);
report=struct();
report.sourceModel=mdl;report.selection=selection;
report.solverRuns=numel(scenarios);report.stopTime_s=stopT;
report.sampleTimes_s=tq;report.table=rows;report.summary=summary;
report.chassisDims_m=info.chassisDims_m;
report.nominalChassisWidth_mm=nominalWidth_mm;
report.rearLocalWidthSufficientFor10mmYSeparation_mm=conservativeRearMaxWidth_mm;
report.geometryVerified='Simscape primitive Brick Solid / Cylindrical Solid samples only';
report.actualCADVerified=false;
report.wishboneClearanceVerified=false;
report.isTrueContinuousCollisionCheck=false;
report.physicsSLXModified=false;
base=fullfile(O.results,'F1_V14Q2_3D_ProxyClearance');
writetable(rows,[base '_Cases.csv']);
writetable(summary,[base '_Summary.csv']);
save([base '_Report.mat'],'report');
fprintf('\n=== V14Q2 DYNAMIC PROXY-CLEARANCE SUMMARY ===\n');
disp(summary);
fprintf('Nominal chassis width: %.1f mm\n',nominalWidth_mm);
fprintf('Local REAR box width sufficient for >=10 mm Y-only separation in SAMPLED states: %.1f mm\n',...
    conservativeRearMaxWidth_mm);
fprintf('[DESIGN OPTION] A wheel-well/local rear-body taper may be preferable to narrowing the whole chassis.\n');
fprintf('[LIMIT] Width suggestion covers sampled tire primitive only, not full swept CAD or suspension links.\n');
if any(summary.WorstSampledSurfaceDistance_mm<-1e-7)
    fprintf('[CHECK] One or more wheel cylinder surfaces enter the rectangular chassis solid.\n');
else
    fprintf('[CHECK] No sampled proxy overlap; continuous clearance and real CAD still unverified.\n');
end
fprintf('[SAVE] %s_{Cases,Summary}.csv and report MAT\n',base);
try
    F1_V14Q2_plot_nominal(info,summary,O.results);
catch Eplot
    warning('V14Q2:Plot','Optional plot not generated: %s',Eplot.message);
end
fprintf('[SAFE] No .slx or original calibration/hardpoint file saved or modified.\n');
catch ME
    if ~wasLoaded,close_system(mdl,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(mdl,0);end
end

function xyz=extractPosition(ts,tq)
t0=double(ts.Time(:)); n=numel(t0);a=double(ts.Data);
if ismatrix(a)&&isequal(size(a),[n 3])
    mat=a;
elseif ismatrix(a)&&isequal(size(a),[3 n])
    mat=a.';
elseif size(a,1)==3&&size(a,2)==1&&size(a,3)==n
    mat=reshape(a,3,n).';
elseif size(a,1)==1&&size(a,2)==3&&size(a,3)==n
    mat=reshape(permute(a,[2 1 3]),3,n).';
else
    error('V14Q2:PositionShape','Unrecognized position shape: %s',mat2str(size(a)));
end
assert(all(isfinite(mat(:))),'Nonfinite position signal');
xyz=interp1(t0,mat,tq,'linear','extrap');
end
function rot=extractRotation(ts,tq)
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
    error('V14Q2:RotationShape','Unrecognized R shape: %s',mat2str(size(a)));
end
% Nearest measured orthogonal frame avoids non-orthogonal matrix interpolation.
flat=reshape(d,9,n).';
q=interp1(t0,flat,tq,'nearest','extrap');
rot=reshape(q.',3,3,numel(tq));
end
