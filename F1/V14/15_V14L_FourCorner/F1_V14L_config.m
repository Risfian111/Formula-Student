function C = F1_V14L_config(root)
% F1_V14L_CONFIG Prototype parameters (NOT manufacturer-validated).
% Coordinates and tuned toe-link positions come from the actual V14C2 CSV.
if nargin<1 || isempty(root)
    p=which('f1_v14_params');
    assert(~isempty(p),'Pass original V14 project root explicitly.');
    root=fileparts(fileparts(p));
end
root=char(root);
res=fullfile(root,'04_Results');
assert(isfolder(res),'Missing 04_Results: %s',res);
csvFile=fullfile(res,'V14C2_Candidate_Hardpoints.csv');
assert(isfile(csvFile),'V14C2 hardpoint file missing: %s',csvFile);
calModel=fullfile(res,'F1_V14K_FL_StaticPreload.slx');
assert(isfile(calModel),'Calibrated V14K SLX missing: %s',calModel);
alreadyLoaded=bdIsLoaded('F1_V14K_FL_StaticPreload');
if ~alreadyLoaded
    load_system(calModel);
else
    assert(strcmpi(get_param('F1_V14K_FL_StaticPreload','Dirty'),'off'), ...
        'V14K is open with unsaved edits. Save or close it before using its preload.');
end
try
    flNatural=str2double(get_param('F1_V14K_FL_StaticPreload/Coilover_Spring_Damper','NaturalLength'));
catch ME
    if ~alreadyLoaded,close_system('F1_V14K_FL_StaticPreload',0);end
    rethrow(ME);
end
if ~alreadyLoaded,close_system('F1_V14K_FL_StaticPreload',0);end
assert(isfinite(flNatural)&&flNatural>0.29&&flNatural<0.34, ...
    'Calibrated FL NaturalLength outside safe prototype range: %g m',flNatural);
P=f1_v14_params();
C=struct(); C.root=root; C.results=res;
C.hardpoints=readtable(csvFile);
C.baseParams=P;
C.ids={'FL','FR','RL','RR'};
C.sprungMass_kg=P.massSprung_kg; % benchmark assumption, NOT real F1 mass distribution
C.frontSprungFraction=P.benchSprungFrontFraction;
C.gravity_mps2=P.benchGravity;
C.springRate_Npm=P.benchSpring_Npm;
C.damping_NsPm=P.benchDamper_Nspm;
C.nominalCoilover_m=norm([0 -.120 .080]-[0 -.165 -.220]);
C.referenceMotionRatio=.5808;
C.flNaturalLength_m=flNatural;
C.cornerSupport_N=[1;1;1;1];
C.cornerSupport_N(1:2)=C.sprungMass_kg*C.frontSprungFraction*C.gravity_mps2/2;
C.cornerSupport_N(3:4)=C.sprungMass_kg*(1-C.frontSprungFraction)*C.gravity_mps2/2;
C.cornerNaturalLength_m=[flNatural;flNatural; ...
    flNatural+(C.cornerSupport_N(3)-C.cornerSupport_N(1))/(C.springRate_Npm*C.referenceMotionRatio); ...
    flNatural+(C.cornerSupport_N(4)-C.cornerSupport_N(1))/(C.springRate_Npm*C.referenceMotionRatio)];
% Only FL length is V14K verified. Others are FIRST GUESS values.
C.calibrationStatus={'V14K measured','mirrored FL guess','rear load guess','rear load guess'};
C.stop_s=4.0;
C.rampStart_s=.35;
C.rampEnd_s=1.35;
C.holdStart_s=3.40;
C.holdEnd_s=3.90;
C.allowCalibratedOnly=false;
assert(abs(sum(C.cornerSupport_N)-C.sprungMass_kg*C.gravity_mps2)<1e-6);
assert(all(C.cornerNaturalLength_m>0.29&C.cornerNaturalLength_m<0.34));
end
