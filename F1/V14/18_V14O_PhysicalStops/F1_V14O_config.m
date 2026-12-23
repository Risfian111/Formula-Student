function O=F1_V14O_config(root)
% V14O configuration. R2025b. All distances in metres and forces in newtons.
if nargin<1 || isempty(root)
    root=uigetdir(pwd,'Select F1 V14 project root containing 04_Results');
    if isequal(root,0),error('V14O:Canceled','Project root not selected.');end
end
root=char(root);
assert(isfolder(fullfile(root,'04_Results')),'Invalid V14 project root: %s',root);
C=F1_V14L_config(root);
O=struct(); O.root=root;O.C=C;O.ids=C.ids;O.results=C.results;
O.sourceModel='F1_V14M_ALL_StaticCalibrated';
O.model='F1_V14O_ALL_SoftTravelStops';
O.sourceFile=fullfile(O.results,[O.sourceModel '.slx']);
O.modelFile=fullfile(O.results,[O.model '.slx']);
O.calibrationFile=fullfile(O.results,'F1_V14M_Report.mat');
O.v14nFile=fullfile(O.results,'F1_V14N_Report.mat');
% Mechanical end-stop threshold is a CONCEPT, not a measured collision gap.
O.bumpLimit_mm=20;O.reboundLimit_mm=20;
% Soft penalty law: Fz = -k1*penetration - k3*penetration^3.
% Damping of the main coilover is kept; no impact hysteresis in V14O.
O.kLinear_Npm=150000;O.kCubic_Npm3=3e9;
% One-at-a-time wheel loads. Full static support remains on other corners.
O.signedOffsets_N=[600;1150;-600;-1150];
O.maxTotalSupport_N=3300;
O.stop_s=C.stop_s;O.holdStart_s=C.holdStart_s;O.holdEnd_s=C.holdEnd_s;
O.expectedStaticZ_m=zeros(4,1);
S=load(O.calibrationFile,'report');
assert(S.report.calibrationSucceeded && S.report.savedModelCalibrated, ...
    'V14M must have accepted AND saved its four-corner preload.');
for i=1:4
    rr=string(S.report.summary.Corner)==string(O.ids{i});
    assert(nnz(rr)==1,'V14M missing calibrated %s row',O.ids{i});
    O.expectedStaticZ_m(i)=S.report.summary.TargetWheelZ_mm(rr)/1000;
end
O.runNoStopReference=true; % execute same cases with stop gains disabled
O.reportPrefix='F1_V14O_';
end
