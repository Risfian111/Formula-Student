function result = f1_v14c2_evaluate(v14Root)
% F1_V14C2_EVALUATE - Compare tuned tie-rod hardpoints to prior V14C.
% Candidate is ANALYTICAL ONLY. Does not edit any source file or SLX.
% MATLAB R2025b / base MATLAB. DOES NOT modify ANY Simulink model.
%
% Method (approximation only):
%  (1) Solve planar Y-Z double wishbone using V14B circle-intersections.
%  (2) Rotate a rigid upright about its local X axis by the planar camber change.
%  (3) Rotate the steering arm about the 3-D kingpin direction until a rigid
%      tie-rod length to a fixed chassis pickup point is satisfied.
%  (4) Report approximate toe angle vs wheel travel, and impossible roots.
%
% This is not a fully constrained closed-loop suspension dynamics simulation.
if nargin < 1 || isempty(v14Root)
    f=which('f1_v14_params');
    if ~isempty(f)
        v14Root=fileparts(fileparts(f));
    else
        v14Root=uigetdir(pwd,'Select V14 root containing 01_Config');
        if isequal(v14Root,0), error('F1V14C:Cancelled','No project folder selected.'); end
    end
end
v14Root=char(v14Root);
configDir=fullfile(v14Root,'01_Config');
assert(isfolder(configDir),'01_Config missing in %s',v14Root);
addpath(configDir);
P=f1_v14_params();
H=f1_v14_hardpoints(P);
% Candidate: tune ONLY the inner steering/toe-link pickups, not vehicle geometry.
% FL/FR: y=+/-0.259m, z=0.3695m; RL/RR z=0.3696m.
% x remains UNCHANGED. This is a design suggestion, not validated F1 data.
mask=strcmp(H.Hardpoint,'SteeringLinkIn');
assert(nnz(mask)==4,'Expected precisely four SteeringLinkIn rows');
H.Y_m(mask)=sign(H.Y_m(mask))*0.259;
isFront=mask & (strcmp(H.Corner,'FL') | strcmp(H.Corner,'FR'));
isRear=mask & (strcmp(H.Corner,'RL') | strcmp(H.Corner,'RR'));
H.Z_m(isFront)=0.3695;
H.Z_m(isRear)=0.3696;
ids={'FL','FR','RL','RR'};
N=121; delta=linspace(-10,10,N).';
dataRows=cell(4*N,10); summaryRows=cell(4,9); idxData=0;
for k=1:4
    id=ids{k};
    sg=1;
    if id(2)=='R',sg=-1; end
    U0=pt('UpperInboardFront'); U1=pt('UpperInboardRear');
    L0=pt('LowerInboardFront'); L1=pt('LowerInboardRear');
    Bu0=pt('UpperBallJoint'); Bl0=pt('LowerBallJoint');
    W0=pt('WheelCentre'); Si=pt('SteeringLinkIn'); So=pt('SteeringLinkOut');
    % Work with all corners in a mirrored left-side coordinate system.
    U0(2)=sg*U0(2);U1(2)=sg*U1(2);
    L0(2)=sg*L0(2);L1(2)=sg*L1(2);
    Bu0(2)=sg*Bu0(2);Bl0(2)=sg*Bl0(2);
    W0(2)=sg*W0(2);Si(2)=sg*Si(2);So(2)=sg*So(2);
    Pu=mean([U0(2:3);U1(2:3)],1); Pl=mean([L0(2:3);L1(2:3)],1);
    Bu=Bu0(2:3); Bl=Bl0(2:3);
    ru=norm(Bu-Pu); rl=norm(Bl-Pl); upright=norm(Bu-Bl);
    theta0=atan2(Bl(2)-Pl(2),Bl(1)-Pl(1));
    alpha0=atan2(Bu(2)-Bl(2),Bu(1)-Bl(1));
    steeringLength0=norm(So-Si);
    wheelZ0=W0(3);
    lastUpper=Bu;
    toeSol=nan(N,1); camber=nan(N,1); travel=nan(N,1);
    mismatch=nan(N,1); residual=nan(N,1);
    upperError=nan(N,1);lowerError=nan(N,1); valid=false(N,1);
    prevToe=0;
    for j=1:N
        a=theta0+deg2rad(delta(j));
        lb=Pl+rl*[cos(a) sin(a)]; v=lb-Pu; d=norm(v);
        if d<1e-12 || d>ru+upright+1e-10 || d<abs(ru-upright)-1e-10
            error('F1V14C:PlanarReach','Planar closure failed for %s at %.2f deg',id,delta(j));
        end
        along=(ru*ru-upright*upright+d*d)/(2*d);
        h=sqrt(max(0,ru*ru-along*along));
        ev=v/d; perp=[-ev(2) ev(1)]; base=Pu+along*ev;
        candidates=[base+h*perp;base-h*perp];
        [~,whichOne]=min(sum((candidates-lastUpper).^2,2));
        ub=candidates(whichOne,:);lastUpper=ub;
        angleUpright=atan2(ub(2)-lb(2),ub(1)-lb(1));
        da=atan2(sin(angleUpright-alpha0),cos(angleUpright-alpha0));
        RX=[1 0 0;0 cos(da) -sin(da);0 sin(da) cos(da)];
        B3=[Bl0(1) lb(1) lb(2)]; U3=[Bu0(1) ub(1) ub(2)];
        wheel3=B3+(RX*(W0-Bl0).').';
        arm=RX*(So-Bl0).';
        kingpin=(U3-B3).'; kingpin=kingpin/norm(kingpin);
        % Steering toe rotation about current kingpin, fixed rack location.
        fn=@(psi)norm(B3.'+axisRotate(arm,kingpin,psi)-Si.')-steeringLength0;
        mismatch(j)=1000*fn(0);
        [psi,ok]=findToe(fn,prevToe);
        valid(j)=ok;
        if ok
            prevToe=psi;
            toeSol(j)=rad2deg(psi);
            residual(j)=1000*abs(fn(psi));
        end
        travel(j)=1000*(wheel3(3)-wheelZ0);
        camber(j)=rad2deg(da);
        % 3D arm length checks. Pivot axes are idealized along vehicle X.
        upperError(j)=1000*max(abs(norm(U3-U0)-norm(Bu0-U0)), ...
                                abs(norm(U3-U1)-norm(Bu0-U1)));
        lowerError(j)=1000*max(abs(norm(B3-L0)-norm(Bl0-L0)), ...
                                abs(norm(B3-L1)-norm(Bl0-L1)));
        idxData=idxData+1;
        dataRows(idxData,:)={id,delta(j),travel(j),camber(j),toeSol(j), ...
            mismatch(j),residual(j),upperError(j),lowerError(j),valid(j)};
    end
    nominal=abs(travel)<=25;
    if ~any(nominal), nominal=true(N,1);end
    finiteToe=isfinite(toeSol);
    if any(nominal & finiteToe)
        toe25=max(abs(toeSol(nominal & finiteToe)));
    else
        toe25=NaN;
    end
    if any(finiteToe)
        maxToe=max(abs(toeSol(finiteToe)));
    else
        maxToe=NaN;
    end
    finiteRes=isfinite(residual);
    if any(finiteRes), maxRes=max(residual(finiteRes)); else, maxRes=NaN;end
    summaryRows(k,:)={id,min(travel),max(travel), ...
        max(abs(camber)),max(abs(mismatch)),toe25,maxToe, ...
        nnz(~valid),maxRes};
end
D=table(dataRows(:,1),cell2mat(dataRows(:,2)),cell2mat(dataRows(:,3)), ...
   cell2mat(dataRows(:,4)),cell2mat(dataRows(:,5)),cell2mat(dataRows(:,6)), ...
   cell2mat(dataRows(:,7)),cell2mat(dataRows(:,8)),cell2mat(dataRows(:,9)), ...
   logical(cell2mat(dataRows(:,10))), ...
   'VariableNames',{'Corner','LowerArmAngleDelta_deg','WheelTravel_mm','CamberApprox_deg', ...
   'ToeApprox_deg','TieRodMismatchAtZeroToe_mm','ToeClosureResidual_mm', ...
   'UpperArmLengthResidual_mm','LowerArmLengthResidual_mm','ToeSolvable'});
S=table(summaryRows(:,1),cell2mat(summaryRows(:,2)),cell2mat(summaryRows(:,3)), ...
    cell2mat(summaryRows(:,4)),cell2mat(summaryRows(:,5)), ...
    cell2mat(summaryRows(:,6)),cell2mat(summaryRows(:,7)), ...
    cell2mat(summaryRows(:,8)),cell2mat(summaryRows(:,9)), ...
    'VariableNames',{'Corner','MinTravel_mm','MaxTravel_mm', ...
    'MaxAbsCamber_deg','MaxZeroToeMismatch_mm','ApproxToe25mm_deg', ...
    'MaxAbsApproxToe_deg','NoToeSolutionSamples','MaxToeClosureResidual_mm'});
outFolder=fullfile(v14Root,'04_Results');
if ~isfolder(outFolder),mkdir(outFolder);end
writetable(D,fullfile(outFolder,'V14C2_Tuned_Sweep.csv'));
writetable(H,fullfile(outFolder,'V14C2_Candidate_Hardpoints.csv'));
writetable(S,fullfile(outFolder,'V14C2_Tuned_Summary.csv'));
fig=figure('Name','F1 V14C2 - Tuned Toe-Link Geometry vs Original', ...
    'Color','w','Position',[100 100 1200 780]);
tiledlayout(fig,2,2,'TileSpacing','compact');
for k=1:4
    ax=nexttile;
    mask=strcmp(D.Corner,ids{k});
    yy=D.ToeApprox_deg(mask);xx=D.WheelTravel_mm(mask);
    % Baseline overlay: optional, obtained from previous V14C result.
    baseFile=fullfile(outFolder,'V14C_Preassembly_Sweep.csv');
    hasBase=isfile(baseFile);
    if hasBase
        DB=readtable(baseFile);
        bmask=strcmp(DB.Corner,ids{k});
        plot(ax,DB.WheelTravel_mm(bmask),DB.ToeApprox_deg(bmask), ...
            '--','LineWidth',1.3,'DisplayName','Original V14C');
        hold(ax,'on');
    end
    plot(ax,xx,yy,'LineWidth',1.9,'DisplayName','Tuned candidate');hold(ax,'on');
    xline(ax,-25,':');xline(ax,25,':');yline(ax,0,':');
    xlabel(ax,'Wheel travel (mm)');ylabel(ax,'Approx. toe rotation (deg)');
    title(ax,ids{k});grid(ax,'on');legend(ax,'Location','best');
end
sgtitle('Candidate inboard toe-link hardpoints - analytic only, NOT 3D joint assembly');
saveas(fig,fullfile(outFolder,'V14C2_Original_vs_Tuned_Toe.png'));
result=struct('data',D,'summary',S,'outputFolder',outFolder, ...
    'method','2D wishbone linkage + 3D kingpin rotation and fixed tie rod length', ...
    'limitations','Upright fore-aft motion, compliant joints, kingpin caster, steering rack dynamics and actual 3D assembly are NOT solved.');
save(fullfile(outFolder,'V14C2_Tuned_Results.mat'),'result');
fprintf('\n=== V14C2 TUNED TOE-LINK CANDIDATE (ANALYTIC ONLY) ===\n');
disp(S);
fprintf('Output folder: %s\n',outFolder);
if any(S.NoToeSolutionSamples>0)
    fprintf('[WARN] Some toe rotation roots were infeasible; revise hardpoints before assembly.\n');
else
    fprintf('[PASS] Candidate toe-link closure solved in the idealized model.\n');
end
% Summarize differences from original baseline where available.
oldSummary=fullfile(outFolder,'V14C_Preassembly_Summary.csv');
if isfile(oldSummary)
    B=readtable(oldSummary);
    fprintf('Original vs tuned approx toe (maximum absolute, within +/-25 mm):\n');
    for i=1:height(S)
        fprintf('  %s: %.4f deg -> %.5f deg\n',ids{i}, ...
            B.ApproxToe25mm_deg(i),S.ApproxToe25mm_deg(i));
    end
end
fprintf('[LIMIT] These idealized results are not proof of true 3D bump-steer or assembly feasibility.\n');
fprintf('[SAFE] The 48 original hardpoints and SLX models were not modified.\n');

    function p=pt(label)
        mask=strcmp(H.Corner,id) & strcmp(H.Hardpoint,label);
        assert(nnz(mask)==1,'Missing or duplicate hardpoint: %s / %s',id,label);
        p=[H.X_m(mask) H.Y_m(mask) H.Z_m(mask)];
    end
end
function out=axisRotate(v,k,theta)
out=v*cos(theta)+cross(k,v)*sin(theta)+k*dot(k,v)*(1-cos(theta));
end
function [theta,ok]=findToe(fn,thetaPrev)
% Scan for a sign-changing interval and select the continuous nearby root.
ok=false;theta=NaN;
if abs(fn(0))<1e-9,theta=0;ok=true;return;end
scan=deg2rad(linspace(-20,20,321));
values=arrayfun(fn,scan);
good=isfinite(values);
roots=[];
for i=1:numel(scan)-1
    if ~good(i) || ~good(i+1),continue;end
    if values(i)==0,roots(end+1)=scan(i);continue;end %#ok<AGROW>
    if values(i)*values(i+1)<0
        try
            roots(end+1)=fzero(fn,[scan(i) scan(i+1)]); %#ok<AGROW>
        catch
        end
    end
end
if ~isempty(roots)
    [~,j]=min(abs(roots-thetaPrev));theta=roots(j);
    ok=isfinite(theta)&&abs(fn(theta))<1e-5;
end
end
