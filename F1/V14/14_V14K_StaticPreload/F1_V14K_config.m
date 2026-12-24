function C=F1_V14K_config(projectRoot)
% F1_V14K_CONFIG - ALL NON-HARDWARE-VALIDATED design assumptions.
% Edit these inputs for your car before treating any result as engineering design.
if nargin<1, projectRoot=[]; end
if isempty(projectRoot)
    cfg=which('f1_v14_params');
    assert(~isempty(cfg),'Pass the original V14 project root explicitly.');
    projectRoot=fileparts(fileparts(cfg));
end
assert(isfolder(fullfile(projectRoot,'04_Results')),'Invalid V14 project root');
P=f1_v14f_config(projectRoot);
C=struct();
C.projectRoot=char(projectRoot);
C.sourceModel='F1_V14J_FL_ExactWorldZ';
C.model='F1_V14K_FL_StaticPreload';
C.coiloverBlock='Coilover_Spring_Damper';
% V9/V14 design hypotheses. DOES NOT make sprung mass physically present in rig.
C.totalVehicleMass_kg=770;       % prototype design assumption
C.sprungVehicleMass_kg=642;     % prototype design assumption
C.unsprungPerCorner_kg=32;      % explanatory reference only
C.frontSprungLoadFraction=0.45; % F/R weight bias assumption (adjust if measured)
C.gravity_mps2=9.81;
C.frontLeftSprungSupport_N= C.sprungVehicleMass_kg * ...
    C.frontSprungLoadFraction * C.gravity_mps2 / 2;
% +World-Z external force represents wheel support in a FIXED chassis bench.
% It is not a tire contact law or the total true corner scale weight.
C.targetWheelZoffsetFromNominal_mm=0;  % neutral initial wheel-centre assembly pose
C.springRate_Npm=P.springStiffness_Npm;
C.damping_NsPm=P.damping_NsPm;
C.nominalCoiloverLength_m=P.coiloverNominalLength_m;
C.referenceWheelRate_Npermm=48.205; % V14J direct, valid only near 0-600N
C.referenceMotionRatio=0.5808;       % V14H/J, valid only over measured travel
C.minNaturalLength_m=C.nominalCoiloverLength_m-0.005; % search bounds, not physical stops
C.maxNaturalLength_m=C.nominalCoiloverLength_m+0.040;
C.positionTolerance_mm=0.5;
C.driftThreshold_mmps=0.30;
C.maxCalibrationTrials=9;
C.simStopTime_s=4.0;
C.forceRiseStart_s=0.35;
C.forceRiseEnd_s=1.35;
C.holdStart_s=3.40;
C.holdEnd_s=3.90;
C.forcePerturbation_N=150; % only evaluate AFTER preload calibration; ±150 N
C.extraTravelAnalysisWindow_mm=25; % monitoring window, NOT mechanical bump stop
validateattributes(C.frontSprungLoadFraction,{'numeric'},{'scalar','>',0,'<',1});
validateattributes(C.frontLeftSprungSupport_N,{'numeric'},{'scalar','>',0,'<',2200});
assert(C.minNaturalLength_m>0 && C.maxNaturalLength_m>C.minNaturalLength_m);
assert(C.holdStart_s>C.forceRiseEnd_s && C.holdEnd_s<C.simStopTime_s);
end
