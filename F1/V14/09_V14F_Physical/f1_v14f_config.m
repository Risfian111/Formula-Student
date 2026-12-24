function P = f1_v14f_config(projectRoot)
% F1 V14F engineering prototype, single front-left corner.
% Coordinates follow validated V14D/C2 candidate convention [X Y Z] meters.
% These are DESIGN ASSUMPTIONS, not real F1 manufacturer specifications.
if nargin<1 || isempty(projectRoot)
    projectRoot=f1_v14f_project_root();
end
hFile=fullfile(projectRoot,'04_Results','V14C2_Candidate_Hardpoints.csv');
assert(isfile(hFile),'Candidate hardpoints missing: %s',hFile);
H=readtable(hFile);
lowIn=0.5*(getPt(H,'FL','LowerInboardFront')+getPt(H,'FL','LowerInboardRear'));
lowBall=getPt(H,'FL','LowerBallJoint');
wheel=getPt(H,'FL','WheelCentre');
% Outboard attachment stays on lower arm, with an upright welded bracket.
lowPush=lowIn+0.82*(lowBall-lowIn)+[0 0 0.040];
% Bellcrank pivot and its two arms are near the chassis interior.
rockerPivot=lowIn+[0 -0.040 0.410];
rockerPushTip=rockerPivot+[0 0.170 0.040];
rockerSpringTip=rockerPivot+[0 -0.120 0.080];
chassisSpringMount=rockerPivot+[0 -0.165 -0.220];
P=struct();
P.root=projectRoot;
P.lowerIn=lowIn;
P.lowerBall=lowBall;
P.lowerPush=lowPush;
P.rockerPivot=rockerPivot;
P.rockerPushTip=rockerPushTip;
P.rockerSpringTip=rockerSpringTip;
P.chassisSpringMount=chassisSpringMount;
P.wheelCentre=wheel;
P.pushrodVector=rockerPushTip-lowPush;
P.pushrodLength_m=norm(P.pushrodVector);
P.coiloverNominalLength_m=norm(rockerSpringTip-chassisSpringMount);
P.springStiffness_Npm=140000;
P.damping_NsPm=1200;
P.pushrodMass_kg=0.8;
P.rockerMass_kg=1.5;
P.duration_s=1.2;
P.excursion_deg=2;
P.modeDescription='Rigid spherical-ended pushrod + pivot rocker + physical axial spring/damper';
assert(abs(P.pushrodVector(1))<1e-9,'Pushrod initial vector must be in YZ plane for chosen geometry.');
assert(P.pushrodLength_m>0.20 && P.pushrodLength_m<1, 'Pushrod length out of design bounds.');
assert(P.coiloverNominalLength_m>0.10 && P.coiloverNominalLength_m<.6, 'Coilover length out of design bounds.');
end
function pt=getPt(H,corner,label)
sel=strcmp(string(H.Corner),corner)&strcmp(string(H.Hardpoint),label);
assert(nnz(sel)==1,'Expected one %s/%s hardpoint',corner,label);
pt=[H.X_m(sel), H.Y_m(sel), H.Z_m(sel)];
end
