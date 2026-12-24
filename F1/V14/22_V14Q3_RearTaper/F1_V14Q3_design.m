function G = F1_V14Q3_design(root)
% F1_V14Q3_DESIGN - READ-ONLY geometric and inertial candidate audit.
% Original chassis is 3.05 x 1.15 x 0.30 m Brick Solid.
% Candidate: 1.02-m-wide core over the original length, plus 2 forward
% side panels. This is a stepped proxy rear wheel-well, NOT a CAD monocoque.
if nargin<1 || isempty(root),error('V14Q3:Root','Pass root explicitly.');end
root=char(root);
assert(exist('F1_V14Q2_preflight','file')==2, ...
    'F1_V14Q2_preflight not on path. Add the V14Q2 scripts.');
info=F1_V14Q2_preflight(root);
D=info.chassisDims_m;
assert(max(abs(D-[3.05 1.15 .30]))<1e-6, ...
    'Unexpected chassis dimensions. Inspect geometry before applying candidate.');
coreWidth=1.020;rearTaperEndX=-1.10;
assert(coreWidth<D(2) && coreWidth>0 && ...
    rearTaperEndX>-D(1)/2 && rearTaperEndX<D(1)/2);
sideWidth=(D(2)-coreWidth)/2;
sideLength=D(1)/2-rearTaperEndX;
sideCX=(rearTaperEndX+D(1)/2)/2;
sideCY=coreWidth/2+sideWidth/2;
G=struct();
G.root=root;
G.sourceModel='F1_V14P_ALL_3D_Kinematics';
G.candidateModel='F1_V14Q3_ALL_RearTaper';
G.chassisOriginalDims_m=D;
G.coreDims_m=[D(1) coreWidth D(3)];
G.boxes=struct('name',{},'center_m',{},'dims_m',{});
G.boxes(1)=struct('name','Center_Core', ...
    'center_m',[0 0 0],'dims_m',G.coreDims_m);
G.boxes(2)=struct('name','Left_Forward_Panel', ...
    'center_m',[sideCX sideCY 0], ...
    'dims_m',[sideLength sideWidth D(3)]);
G.boxes(3)=struct('name','Right_Forward_Panel', ...
    'center_m',[sideCX -sideCY 0], ...
    'dims_m',[sideLength sideWidth D(3)]);
G.rearLocalWidth_m=coreWidth;
G.rearNotchEndsAtX_m=rearTaperEndX;
% The source model is independently verified by V14Q2 preflight.
mdl=G.sourceModel;
wasLoaded=bdIsLoaded(mdl);
if ~wasLoaded,load_system(info.modelFile);end
try
    assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
        'Source V14P model has unsaved changes. Close it without losing work.');
    parent=[mdl '/Fixed_Chassis'];
    mass=str2double(get_param(parent,'Mass'));
    assert(isfinite(mass)&&mass>0,'Chassis Mass must be numeric.');
catch ME
    if ~wasLoaded,close_system(mdl,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(mdl,0);end
G.totalSprungMass_kg=mass;
volumes=arrayfun(@(b)prod(b.dims_m),G.boxes);
G.segmentMass_kg=mass*volumes/sum(volumes);
centres=vertcat(G.boxes.center_m);
G.compoundCG_Reference_m=(G.segmentMass_kg*centres)/mass;
% Summed inertia about the original body reference frame (parallel-axis).
I=zeros(3);
for k=1:numel(G.boxes)
    d=G.boxes(k).dims_m; m=G.segmentMass_kg(k); r=G.boxes(k).center_m(:);
    I0=diag(m/12*[d(2)^2+d(3)^2, d(1)^2+d(3)^2, d(1)^2+d(2)^2]);
    I=I+I0+m*((r.'*r)*eye(3)-r*r.');
end
G.inertiaAboutOriginalReference_kgm2=I;
rows=table();
for k=1:numel(info.table.Corner)
    id=char(info.table.Corner(k));
    P=info.corners.(id).nominalCenter_Chassis_m;
    r=info.corners.(id).radius_m;
    w=info.corners.(id).width_m;
    cand=F1_V14Q3_tire_compound(P,eye(3),r,w,G.boxes);
    orig=F1_V14Q2_tire_box(P,eye(3),r,w,D);
    rows=[rows;table(string(id), ...
        orig.minSampledSignedDistance_m*1000, ...
        cand.minSampledSignedDistance_m*1000, ...
        'VariableNames',{'Corner','OriginalNominalSampleGap_mm', ...
        'CandidateNominalSampleGap_mm'})]; %#ok<AGROW>
end
G.nominalTable=rows;
fprintf('\n=== V14Q3 REAR WHEEL-WELL CANDIDATE (READ ONLY) ===\n');
fprintf('Original [L W H]: %.1f / %.1f / %.1f mm\n',1000*D);
fprintf('Candidate rear local width: %.1f mm; outer width forward: %.1f mm\n', ...
    coreWidth*1000,D(2)*1000);
fprintf('Forward side panels begin at x = %.1f mm\n',1000*rearTaperEndX);
disp(rows);
fprintf('Source chassis mass: %.3f kg; compound segments: [%.3f %.3f %.3f] kg\n', ...
    mass,G.segmentMass_kg);
fprintf('Compound CG shift from original frame: [%.2f %.2f %.2f] mm\n', ...
    1000*G.compoundCG_Reference_m);
fprintf('[LIMIT] Candidate changes chassis mass distribution/inertia. Revalidate for FREE chassis.\n');
fprintf('[LIMIT] Only primitive solids and nominal pose checked here, not CAD collision.\n');
end
