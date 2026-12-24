function N=F1_V14N_config(root)
% F1_V14N_CONFIG - Travel-envelope benchmark configuration.
% Values below are TEST SETTINGS, NOT physical joint stops or F1 limits.
assert(nargin>=1 && ~isempty(root), ...
    'Pass the original project root: F1_V14N_config(root)');
C=F1_V14L_config(root);
N=struct();
N.root=char(root);
N.results=C.results;
N.C=C;
N.ids=C.ids;
N.sourceModel='F1_V14M_ALL_StaticCalibrated';
N.testModel='F1_V14N_ALL_TravelEnvelope';
N.sourceFile=fullfile(C.results,[N.sourceModel '.slx']);
N.testFile=fullfile(C.results,[N.testModel '.slx']);
N.calibrationFile=fullfile(C.results,'F1_V14M_Report.mat');
% Differential wheel-support force test: the load for each corner is
% its calibrated nominal support plus the specified signed perturbation.
% All four corners are perturbed together, which is legitimate for this
% FIXED-chassis mechanism but not a full-car dynamic load-transfer test.
N.deltaSupport_N=[0;-600;-450;-300;-150;150;300;450;600];
N.maxTotalSupport_N=2400;
N.assumedBumpEnvelope_mm=20;       % PROVISIONAL DESIGN BOUNDARY
N.assumedReboundEnvelope_mm=20;    % NOT A PHYSICAL STOP
N.maxHoldDrift_mmps=0.10;
N.maxStaticPoseError_mm=0.05;
N.solver='ode15s';
N.resultsPrefix='F1_V14N_';
end
