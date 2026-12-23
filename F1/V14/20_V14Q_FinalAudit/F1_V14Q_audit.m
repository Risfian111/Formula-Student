function audit=F1_V14Q_audit(projectRoot)
% F1_V14Q_AUDIT - Read-only V14 M/N/O/P engineering gate review.
% Does NOT simulate, change model parameters, or save .slx files.
% Outputs: CSV/MAT audit ONLY in the project's 04_Results folder.
% 'PASS' here refers to evidence/data checks, NOT real F1 certification.
if nargin<1 || isempty(projectRoot)
    error('V14Q:RootRequired','Pass the V14 project root explicitly.');
end
projectRoot=char(projectRoot);
resultDir=fullfile(projectRoot,'04_Results');
assert(isfolder(resultDir),'Missing 04_Results: %s',resultDir);
m=readReport(resultDir,'F1_V14M_Report.mat','report');
n=readReport(resultDir,'F1_V14N_Report.mat','report');
o=readReport(resultDir,'F1_V14O_Report.mat','report');
p=readReport(resultDir,'F1_V14P_3D_Kinematics_Report.mat','report');
c=readReport(resultDir,'F1_V14O_Clearance_Screen.mat','screening');
assert(istable(m.summary) && height(m.summary)==4,'V14M must contain 4 rows.');
assert(istable(n.summary) && height(n.summary)==4,'V14N must contain 4 rows.');
assert(istable(o.paired) && height(o.paired)==8,'V14O must contain 8 ON/OFF pairs.');
assert(istable(p.table) && height(p.table)==16,'V14P must contain 16 excited cases.');
assert(istable(c.table) && height(c.table)==4,'V14O clearance screen must contain 4 rows.');
verifyCorners(m.summary.Corner);
verifyCorners(n.summary.Corner);
verifyCorners(c.table.Corner);
assert(m.calibrationSucceeded && m.savedModelCalibrated, ...
    'V14M did not save accepted calibration.');
assert(n.solverSucceeded && n.solverRunsCompleted==9,'V14N solver evidence incomplete.');
assert(o.solverCompleted && o.trialsCompleted==25,'V14O solver evidence incomplete.');
assert(p.solverVerified && p.nCompletedSimulations==17,'V14P solver evidence incomplete.');

maxPoseError=max(abs(m.summary.PositionError_mm));
maxCalDrift=max(m.summary.HoldDrift_mmps);
maxKinematicDrift=max(p.table.HoldDrift_mmps);
[~,maxDriftIndex]=max(p.table.HoldDrift_mmps);
worstDriftCorner=p.table.Corner(maxDriftIndex);
worstDriftOffset=p.table.SignedOffset_N(maxDriftIndex);
maxToe=max(abs(p.table.HoldToeChange_deg));
maxCamber=max(abs(p.table.HoldCamberChange_deg));
maxOtherCorner=max(p.table.OtherCornerMaxDeltaZ_mm);
minTravelReduction=min(o.paired.TravelReduction_mm);
maxStopPenetration=max(0,max(abs(o.paired.WithStopHoldDeltaZ_mm))-20);
maxWheelRate=max(n.summary.FittedIncrementalWheelRate_Npermm);
minWheelRate=min(n.summary.FittedIncrementalWheelRate_Npermm);
rear=ismember(string(c.table.Corner),["RL","RR"]);
assert(nnz(rear)==2,'Rear clearance rows missing.');
worstRearAABB=min(c.table.WorstScreenedSideGap_mm(rear));

% Explicit decision gates: numerical reliability and engineering reality.
staticOK=maxPoseError<=0.05 && maxCalDrift<=0.10;
wheelRateOK=minWheelRate>0 && all(n.summary.FitR2>=0.98);
stopOK=o.stopEngagementObserved && minTravelReduction>=0;
kinematicsObserved=maxToe>=0 && maxCamber>=0;
% The 0.10-mm/s cutoff is a deliberately strict review threshold.
% It is not a manufacturer specification nor a solver error threshold.
holdOK=maxKinematicDrift<=0.10;
clearanceProven=logical(c.trueSolidClearanceVerified) && ...
    logical(c.linkClearanceVerified) && logical(c.sweptEnvelope3DVerified);
% All available V14 rigs use fixed chassis and exclude tire/road contacts.
freeChassisReady=false;
fullWishboneAndSteeringValidated=false;

names=["Simscape M/N/O/P evidence";"Four-corner static calibration"; ...
    "Local positive wheel rate";"Soft stop travel reduction"; ...
    "3D camber/toe signal acquisition";"V14P hold convergence <= 0.10 mm/s"; ...
    "3D tire/chassis/link clearance verified"; ...
    "True A-arm / steering geometry validated"; ...
    "Free chassis and tire-ground contact"];
status=["PASS";ternary(staticOK,'PASS','CHECK'); ...
    ternary(wheelRateOK,'PASS','CHECK');ternary(stopOK,'PASS','CHECK'); ...
    ternary(kinematicsObserved,'PASS','CHECK'); ...
    ternary(holdOK,'PASS','CHECK'); ...
    ternary(clearanceProven,'PASS','OPEN'); ...
    ternary(fullWishboneAndSteeringValidated,'PASS','OPEN'); ...
    ternary(freeChassisReady,'PASS','OPEN')];
notes=["Verified saved reports and solver run counts"; ...
    "Uses assumed support loads, fixed chassis"; ...
    "Within tested force range, not manufacturer data"; ...
    "Penalty soft stop; penetration permitted"; ...
    "Simplified upright frame, not tire camber certification"; ...
    "V14P uses 3.40-3.90 s hold window; extended hold recommended"; ...
    "Rear AABB overlap is screening, not proven collision"; ...
    "Two-pivot A-arm/caster/steering rack not yet complete"; ...
    "Intentionally deferred to V15+ after mechanical validation"];
gates=table(names,status,notes,'VariableNames',{'Gate','Status','Interpretation'});

metricNames=["Max V14M static error";"Max V14M drift"; ...
    "Min V14N wheel rate";"Max V14N wheel rate"; ...
    "Max V14P |camber delta|";"Max V14P |toe delta|"; ...
    "Max V14P differential hold drift";"Max V14P other-corner response"; ...
    "Minimum soft-stop travel reduction";"Max stop penetration past 20 mm"; ...
    "Worst rear AABB screened side gap"];
metricValues=[maxPoseError;maxCalDrift;minWheelRate;maxWheelRate; ...
    maxCamber;maxToe;maxKinematicDrift;maxOtherCorner; ...
    minTravelReduction;maxStopPenetration;worstRearAABB];
units=["mm";"mm/s";"N/mm";"N/mm";"deg";"deg"; ...
    "mm/s";"mm";"mm";"mm";"mm"];
metrics=table(metricNames,metricValues,units, ...
    'VariableNames',{'Metric','Value','Unit'});

audit=struct();
audit.projectRoot=projectRoot;
audit.auditDataReadable=true;
audit.solverEvidenceConfirmed=true;
audit.staticFourCornerPass=staticOK;
audit.fourCornerKinematicsObserved=kinematicsObserved;
audit.extendedHoldRequired=~holdOK;
audit.rearCADInspectionRequired=~clearanceProven;
audit.releaseReadyForValidatedFullVehicle=all(status=="PASS");
audit.V14FixedBenchMilestoneComplete=staticOK && wheelRateOK && stopOK && kinematicsObserved;
audit.worstV14PHoldDrift_mmps=maxKinematicDrift;
audit.worstV14PHoldDriftCase=struct('Corner',worstDriftCorner, ...
    'SignedOffset_N',worstDriftOffset);
audit.gates=gates;
audit.metrics=metrics;
audit.limitations=['V14 is a fixed-chassis simplified suspension prototype, ' ...
    'not certified F1 handling or collision clearance.'];

prefix=fullfile(resultDir,'F1_V14Q_');
writetable(gates,[prefix 'Gate_Checklist.csv']);
writetable(metrics,[prefix 'Key_Metrics.csv']);
save([prefix 'Audit_Report.mat'],'audit');

fprintf('\n=== F1 V14Q ENGINEERING AUDIT: READ-ONLY ===\n');
disp(gates);
disp(metrics);
fprintf('Max V14P drift: %.4f mm/s at %s %+g N (review threshold 0.10).\n', ...
    maxKinematicDrift,char(worstDriftCorner),worstDriftOffset);
fprintf('Rear AABB worst gap: %.3f mm (NOT a measured collision).\n',worstRearAABB);
if audit.V14FixedBenchMilestoneComplete
    fprintf('[PASS] Fixed-chassis suspension prototype evidence collected.\n');
else
    fprintf(2,'[CHECK] At least one fixed-chassis baseline gate requires review.\n');
end
if ~audit.releaseReadyForValidatedFullVehicle
    fprintf('[HOLD] Do NOT certify V14 as collision-cleared/free-chassis F1 suspension.\n');
    fprintf('[NEXT] Run F1_V14Q_extended_hold(projectRoot), inspect rear CAD, and validate steering geometry.\n');
end
fprintf('[SAFE] No SLX or source reports modified. New CSV/MAT: %s\n',resultDir);
end

function out=readReport(resultDir,file,var)
p=fullfile(resultDir,file);
assert(isfile(p),'Required completed result missing: %s',p);
s=load(p,var);
assert(isfield(s,var),'Expected variable %s in %s',var,file);
out=s.(var);
end
function verifyCorners(ids)
x=string(ids(:));
assert(numel(x)==4 && isequal(sort(x),sort(["FL";"FR";"RL";"RR"])), ...
    'FL/FR/RL/RR table rows inconsistent.');
end
function y=ternary(tf,yes,no)
if tf,y=string(yes);else,y=string(no);end
end
