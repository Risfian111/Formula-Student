function R=f1_v14_report()
P=f1_v14_params;
Ffront=P.massTotal_kg*P.g*P.frontStaticFraction;
Frear=P.massTotal_kg*P.g*P.rearStaticFraction;
Pfront=P.massSprung_kg*P.benchGravity*P.benchSprungFrontFraction;
Prear=P.massSprung_kg*P.benchGravity*(1-P.benchSprungFrontFraction);
R=struct('parameters',P,'staticFrontAxle_N',Ffront, ...
 'staticRearAxle_N',Frear, ...
 'frontPerCorner_N',Ffront/2,'rearPerCorner_N',Frear/2, ...
 'frontWheelSpringDeflection_m',(Pfront/2)/P.frontWheelRate_Npm, ...
 'rearWheelSpringDeflection_m',(Prear/2)/P.rearWheelRate_Npm);
fprintf('\n=== F1 V14 MECHANICAL DESIGN INPUTS (not validated F1 data) ===\n');
fprintf('Wheelbase          : %.3f m\n',P.wheelbase_m);
fprintf('Track F / R        : %.3f / %.3f m\n',P.frontTrack_m,P.rearTrack_m);
fprintf('Overall width F/R  : %.3f / %.3f m\n',P.frontOuterWidth_m,P.rearOuterWidth_m);
fprintf('Mass total/sprung  : %.1f / %.1f kg\n',P.massTotal_kg,P.massSprung_kg);
fprintf('Static load F/R    : %.1f%% / %.1f%%\n',100*P.frontStaticFraction,100*P.rearStaticFraction);
fprintf('Sprung defl F/R    : %.1f / %.1f mm (static estimate only)\n', ...
 1000*R.frontWheelSpringDeflection_m,1000*R.rearWheelSpringDeflection_m);
fprintf('Note: no aero load, tire kinematics or chassis compliance included.\n');
end
