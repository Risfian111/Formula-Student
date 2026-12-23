function screening=F1_V14O_clearance_screen(root)
% Conservative design-space SCREENING only, not body-to-body collision.
% Uses nominal wheel-center hardpoints and AABB body width, plus measured
% lateral deviations from V14O/14N. Wheels and suspension pieces have
% non-trivial shapes, so negative AABB gaps are NOT proof of contact.
O=F1_V14O_config(root);P=O.C.baseParams;H=O.C.hardpoints;
resultsFile=fullfile(O.results,'F1_V14O_Report.mat');
assert(isfile(resultsFile),'Run F1_V14O_run first.');
S=load(resultsFile,'report');
T=table();
for k=1:4
    id=string(O.ids{k});
    sel=string(H.Corner)==id & string(H.Hardpoint)=="WheelCentre";
    assert(nnz(sel)==1,'Missing wheel-center hardpoint %s',id);
    yc=H.Y_m(sel);
    if startsWith(id,"F"),w=P.frontTireWidth_m;
    else,w=P.rearTireWidth_m;end
    bodyHalf=P.bodyWidth_m/2;
    nominalSideGap=abs(yc)-w/2-bodyHalf;
    rr=S.report.cases;
    rr=rr(rr.MeasuredCorner==id,:);
    maxLateral=max(rr.HoldLateralShift_mm);
    worstConservative=1000*nominalSideGap-maxLateral;
    if worstConservative<=0
        label="AABB OVERLAP / REQUIRES CAD INSPECTION";
    else
        label="POSITIVE AABB SIDE GAP; NOT CLEARED";
    end
    line=table(id,1000*abs(yc),1000*w,1000*P.bodyWidth_m, ...
        maxLateral,1000*nominalSideGap,worstConservative,label, ...
        'VariableNames',{'Corner','NominalWheelAbsY_mm','TireWidth_mm', ...
        'ChassisAABBWidth_mm','MaxMeasuredLateralShift_mm', ...
        'NominalSideEnvelopeGap_mm','WorstScreenedSideGap_mm','ScreeningFlag'});
    T=[T;line]; %#ok<AGROW>
end
screening=struct();
screening.method='Conservative chassis AABB / tire axial half-width screening';
screening.table=T;
screening.trueSolidClearanceVerified=false;
screening.linkClearanceVerified=false;
screening.sweptEnvelope3DVerified=false;
screening.notes=['Signed side-envelope gap is NOT actual collision distance. ' ...
    'Real upright/arm/pushrod/rocker/CAD tire clearance must be measured ' ...
    'from 3D geometry with an appropriate collision/interference tool.'];
writetable(T,fullfile(O.results,'F1_V14O_Conservative_Clearance_Screen.csv'));
save(fullfile(O.results,'F1_V14O_Clearance_Screen.mat'),'screening');
fprintf('\n=== V14O STATIC/MEASURED AABB CLEARANCE SCREEN ===\n');
disp(T);
fprintf('[LIMIT] AABB overlap is a conservative flag, NOT proven contact.\n');
fprintf('[LIMIT] Tire steering/camber envelopes, pushrod/rocker swept solids NOT validated.\n');
end
