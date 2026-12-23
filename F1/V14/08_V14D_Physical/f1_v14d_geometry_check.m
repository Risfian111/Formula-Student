function report = f1_v14d_geometry_check(root)
% F1 V14D: validate tuned FL candidate using the original V14 design table.
% Geometric checks only; cannot establish Multibody closure/dynamics.
if nargin<1 || isempty(root)
    cfg=which('f1_v14_params');
    assert(~isempty(cfg),'V14 configuration not found on MATLAB path. Run INSTALL_V14D first.');
    root=fileparts(fileparts(cfg));
end
addpath(fullfile(root,'01_Config'));
P=f1_v14_params();
H=loadHardpoints(root,P);
id='FL';
labels={'UpperInboardFront','UpperInboardRear','UpperBallJoint', ...
    'LowerInboardFront','LowerInboardRear','LowerBallJoint', ...
    'SteeringLinkIn','SteeringLinkOut','WheelCentre'};
q=zeros(numel(labels),3);
for j=1:numel(labels)
    m=strcmp(H.Corner,id) & strcmp(H.Hardpoint,labels{j});
    assert(nnz(m)==1,'Missing or duplicate FL hardpoint: %s',labels{j});
    q(j,:)=[H.X_m(m) H.Y_m(m) H.Z_m(m)];
end
uIn=mean(q(1:2,:),1); lIn=mean(q(4:5,:),1);
uBJ=q(3,:); lBJ=q(6,:); si=q(7,:); so=q(8,:); wc=q(9,:);
assert(norm(q(1,:)-q(2,:))>0 && norm(q(4,:)-q(5,:))>0, ...
    'Wishbone pivots must have nonzero fore-aft spacing.');
assert(norm(uBJ-lBJ)>.1,'Upright ball joints nearly coincident.');
assert(norm(si-so)>.1,'Invalid tie rod geometry.');
assert(norm(wc-lBJ)>.1,'Invalid wheel centre hardpoint.');
assert(norm(uBJ-uIn)>0 && norm(lBJ-lIn)>0);
report=struct('corner',id,'wheelbase_m',P.wheelbase_m, ...
    'upperArmPivotToBall_m',norm(uBJ-uIn), ...
    'lowerArmPivotToBall_m',norm(lBJ-lIn), ...
    'uprightJointSpacing_m',norm(uBJ-lBJ), ...
    'tieRodLength_m',norm(si-so), ...
    'tunedTieRodIn_Z_m',si(3),'tunedTieRodIn_Y_m',si(2), ...
    'upperPivot',uIn,'lowerPivot',lIn,'upperBall',uBJ,'lowerBall',lBJ, ...
    'steeringInner',si,'steeringOuter',so,'wheelCentre',wc);
T=struct2table(rmfield(report,{'upperPivot','lowerPivot','upperBall','lowerBall', ...
    'steeringInner','steeringOuter','wheelCentre'}));
out=fullfile(root,'04_Results'); if ~isfolder(out),mkdir(out);end
writetable(T,fullfile(out,'V14D_FL_geometry_audit.csv'));
fig=figure('Name','F1 V14D - FL Hardpoint Geometry (concept)','Color','w');
ax=axes(fig);hold(ax,'on');grid(ax,'on');axis(ax,'equal');
plot3(ax,[uIn(1) uBJ(1)],[uIn(2) uBJ(2)],[uIn(3) uBJ(3)],'-b','LineWidth',3);
plot3(ax,[lIn(1) lBJ(1)],[lIn(2) lBJ(2)],[lIn(3) lBJ(3)],'-r','LineWidth',3);
plot3(ax,[lBJ(1) uBJ(1)],[lBJ(2) uBJ(2)],[lBJ(3) uBJ(3)],'-k','LineWidth',3);
plot3(ax,[si(1) so(1)],[si(2) so(2)],[si(3) so(3)],'-g','LineWidth',2.5);
scatter3(ax,q(:,1),q(:,2),q(:,3),38,'filled');
for j=1:numel(labels)
    text(ax,q(j,1),q(j,2),q(j,3),['  ' labels{j}],'FontSize',8);
end
xlabel(ax,'X forward (m)');ylabel(ax,'Y left (m)');zlabel(ax,'Z up (m)');
title(ax,'Front-left F1 concept suspension - tuned toe pickup, not full assembly');
view(ax,[-45 22]);
saveas(fig,fullfile(out,'V14D_FL_geometry_preview.png'));
fprintf('[V14D] FL hardpoints: upper arm %.4f m, lower arm %.4f m, upright %.4f m, tie rod %.4f m.\n', ...
    report.upperArmPivotToBall_m,report.lowerArmPivotToBall_m, ...
    report.uprightJointSpacing_m,report.tieRodLength_m);
fprintf('[V14D] Inner tie rod Y=%.4f m, Z=%.4f m.\n',si(2),si(3));
fprintf('[V14D] Geometry audit saved. Next: f1_v14d_build_FL_rig.\n');
end

function H=loadHardpoints(root,P)
fn=fullfile(root,'04_Results','V14C2_Candidate_Hardpoints.csv');
if isfile(fn)
    H=readtable(fn);
else
    % Explicit fail: do not silently use untuned pickup locations.
    error('F1V14D:MissingTuning', ...
        'Tuned candidate hardpoints missing: %s. Run f1_v14c2_evaluate first.',fn);
end
assert(height(H)==48,'Expected 48 candidate hardpoints.');
assert(abs(P.wheelbase_m-3.4)<.001,'Unexpected reference wheelbase.');
end
