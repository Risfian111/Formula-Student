function P = f1_v14_params()
% F1 V14 engineering reference parameters (NOT a measured Red Bull vehicle).
% X forward, Y left, Z up. Origins at the *assumed* vehicle CG projection.
% These are adjustable design assumptions, not regulation certification.
P.version = 'V14_ENGINEERING_CONCEPT';
P.note = 'Concept inputs for separate Simscape test rig. Not F1 homologation data.';
P.wheelbase_m = 3.400;
P.frontTrack_m = 1.530;  % wheel-centre to wheel-centre
P.rearTrack_m = 1.475;
P.frontTireWidth_m = 0.305;
P.rearTireWidth_m = 0.405;
P.tireRadius_m = 0.355;
P.bodyLength_m = 3.05;
P.bodyWidth_m = 1.15;
P.bodyHeight_m = 0.30;
P.cgHeight_m = 0.34;
P.frontAxleX_m = 1.875;
P.rearAxleX_m = P.frontAxleX_m-P.wheelbase_m;
P.massTotal_kg = 770;
P.massUnsprungPerCorner_kg = 32;
P.massSprung_kg = P.massTotal_kg-4*P.massUnsprungPerCorner_kg;
P.g = 9.80665;
% Initial design targets are preserved, explicitly separate from V14N fitted rates.
P.designWheelRate_Npm = [165000 145000];
P.benchSprungFrontFraction = .45;
P.benchGravity = 9.81;
P.benchSpring_Npm = 140000;
P.benchDamper_Nspm = 1200;
% Nominal vertical rates for the simplified rig, from the V14N fitted incremental data.
P.frontWheelRate_Npm = 49623.88625;
P.rearWheelRate_Npm = 51256.71132;
P.frontDamping_Nspm = 8000;
P.rearDamping_Nspm = 7200;
P.frontStaticFraction = -P.rearAxleX_m/P.wheelbase_m;
P.rearStaticFraction = 1-P.frontStaticFraction;
P.frontOuterWidth_m = P.frontTrack_m+P.frontTireWidth_m;
P.rearOuterWidth_m = P.rearTrack_m+P.rearTireWidth_m;
P.hardpointConvention = 'Absolute chassis coordinates; illustrative only.';
assert(abs(P.frontAxleX_m-P.rearAxleX_m-P.wheelbase_m)<1e-10);
assert(P.massSprung_kg>0 && P.frontStaticFraction>0 && P.frontStaticFraction<1);
assert(max(P.frontOuterWidth_m,P.rearOuterWidth_m) <= 1.90+1e-10, ...
  'Outer width exceeds the 1.90 m concept envelope.');
end
