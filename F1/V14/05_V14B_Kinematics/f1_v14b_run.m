function results = f1_v14b_run(v14Root)
% F1_V14B_RUN 2D geometric double-wishbone closure study using V14 hardpoints.
% R2025b-compatible; no extra toolbox beyond base MATLAB.
% Not a Simscape dynamics model. V14A and Hybrid V13 remain untouched.
if nargin<1 || isempty(v14Root)
    here=fileparts(mfilename('fullpath'));
    v14Root=fileparts(here);
end
assert(isfolder(fullfile(v14Root,'01_Config')),...
    'V14 root must contain 01_Config: %s',v14Root);
addpath(fullfile(v14Root,'01_Config'));
P=f1_v14_params();
H=f1_v14_hardpoints(P);
ids={'FL','FR','RL','RR'};
N=121;
travelAngle=linspace(-10,10,N).';
resultRows=cell(N*4,8);
summaryRows=cell(4,6);
row=0;
for k=1:4
    id=ids{k};
    sg=1; if id(2)=='R',sg=-1;end
    U0=point('UpperInboardFront');
    U1=point('UpperInboardRear');
    L0=point('LowerInboardFront');
    L1=point('LowerInboardRear');
    upper=point('UpperBallJoint');
    lower=point('LowerBallJoint');
    wheel=point('WheelCentre');
    steerIn=point('SteeringLinkIn');
    steerOut=point('SteeringLinkOut');
    % Collapse front/rear inboard pivots into an axis in the Y-Z plane.
    Pu=[sg*mean([U0(2) U1(2)]),mean([U0(3) U1(3)])];
    Pl=[sg*mean([L0(2) L1(2)]),mean([L0(3) L1(3)])];
    Bu=[sg*upper(2),upper(3)];
    Bl=[sg*lower(2),lower(3)];
    W0=[sg*wheel(2),wheel(3)];
    Sin=[sg*steerIn(2),steerIn(3)];
    Sout=[sg*steerOut(2),steerOut(3)];
    ru=norm(Bu-Pu); rl=norm(Bl-Pl); upright=norm(Bu-Bl);
    theta0=atan2(Bl(2)-Pl(2),Bl(1)-Pl(1));
    upright0=atan2(Bu(2)-Bl(2),Bu(1)-Bl(1));
    offsetW0=W0-Bl;
    offsetS0=Sout-Bl;
    tie0=norm(Sout-Sin);
    maxClosure=0; failed=0; tieDiff=zeros(N,1); camber=zeros(N,1); wheelZ=zeros(N,1);
    lastUpper=Bu;
    for j=1:N
        angle=theta0+deg2rad(travelAngle(j));
        Lb=Pl+rl*[cos(angle) sin(angle)];
        v=Lb-Pu; dist=norm(v);
        if dist<1e-12 || dist>ru+upright+1e-10 || dist<abs(ru-upright)-1e-10
            error('F1V14B:UnreachableGeometry',...
              '%s: suspension unreachable at lower-arm angle %+g deg.',id,travelAngle(j));
        end
        along=(ru^2-upright^2+dist^2)/(2*dist);
        height=sqrt(max(0,ru^2-along^2));
        ev=v/dist; evPerp=[-ev(2) ev(1)];
        base=Pu+along*ev;
        candidates=[base+height*evPerp; base-height*evPerp];
        [~,branch]=min(sum((candidates-lastUpper).^2,2));
        Ub=candidates(branch,:);
        lastUpper=Ub;
        closure=max(abs(norm(Ub-Pu)-ru),abs(norm(Ub-Lb)-upright));
        maxClosure=max(maxClosure,closure);
        a=atan2(Ub(2)-Lb(2),Ub(1)-Lb(1));
        da=atan2(sin(a-upright0),cos(a-upright0));
        R=[cos(da) -sin(da); sin(da) cos(da)];
        W=Lb+(R*offsetW0.').';
        tieEndpoint=Lb+(R*offsetS0.').';
        tieDiff(j)=1000*(norm(tieEndpoint-Sin)-tie0);
        camber(j)=rad2deg(da);
        wheelZ(j)=W(2);
        row=row+1;
        resultRows(row,:)={id,travelAngle(j),1000*(W(2)-W0(2)),camber(j),...
            1000*(W(1)-W0(1)),tieDiff(j),closure*1000,true};
    end
    summaryRows(k,:)={id,round(1000*(min(wheelZ)-W0(2)),2),...
        round(1000*(max(wheelZ)-W0(2)),2),...
        round(max(abs(camber)),3),round(max(abs(tieDiff)),3),...
        maxClosure*1000};
end
D=table(resultRows(:,1),cell2mat(resultRows(:,2)),cell2mat(resultRows(:,3)),...
    cell2mat(resultRows(:,4)),cell2mat(resultRows(:,5)),cell2mat(resultRows(:,6)),...
    cell2mat(resultRows(:,7)),logical(cell2mat(resultRows(:,8))), ...
    'VariableNames',{'Corner','LowerArmDelta_deg','WheelTravel_mm', ...
    'CamberChange_deg','LateralWheelMotion_mm','TieRodLengthChange_mm', ...
    'LinkClosureError_mm','Reachable'});
S=table(summaryRows(:,1),cell2mat(summaryRows(:,2)),cell2mat(summaryRows(:,3)),...
    cell2mat(summaryRows(:,4)),cell2mat(summaryRows(:,5)), ...
    cell2mat(summaryRows(:,6)),...
    'VariableNames',{'Corner','MinWheelTravel_mm','MaxWheelTravel_mm',...
    'MaxAbsCamberChange_deg','MaxAbsTieRodMismatch_mm',...
    'MaxClosureError_mm'});
outDir=fullfile(v14Root,'04_Results');
if ~isfolder(outDir),mkdir(outDir);end
writetable(D,fullfile(outDir,'V14B_Wheel_Travel_Study.csv'));
writetable(S,fullfile(outDir,'V14B_Kinematics_Summary.csv'));
fig=figure('Name','F1 V14B - Geometry closure (2D concept)',...
 'Color','w','Position',[100 90 1180 660]);
tiledlayout(fig,2,2,'TileSpacing','compact');
for i=1:4
  ax=nexttile; sel=strcmp(D.Corner,ids{i});
  x=D.WheelTravel_mm(sel); c=D.CamberChange_deg(sel);
  plot(ax,x,c,'LineWidth',1.8); hold(ax,'on');yline(ax,0,':');
  grid(ax,'on'); xlabel(ax,'Wheel vertical displacement (mm)');
  ylabel(ax,'Upright inclination change (deg)'); title(ax,ids{i});
end
sgtitle('2D linkage closure - NOT calibrated 3D suspension kinematics');
saveas(fig,fullfile(outDir,'V14B_Camber_versus_Travel.png'));
results=struct('data',D,'summary',S,'outputFolder',outDir,...
 'method','Planar circle-intersection (YZ) with nominal hardpoints',...
 'warnings','No fore-aft, toe, steering, compliance, or full 3D assembly closure.');
save(fullfile(outDir,'V14B_Kinematics_Results.mat'),'results');
fprintf('\n=== F1 V14B: GEOMETRY CHECK (NOT Simscape simulation) ===\n');
disp(S);
fprintf('Output folder: %s\n',outDir);
fprintf('[PASS] All 4 planar corner linkages solved without closure failure.\n');
fprintf('[LIMIT] Next step: actual closed-loop Multibody assembly + bump steer + force inputs.\n');

    function p=point(label)
        mask=strcmp(H.Corner,id) & strcmp(H.Hardpoint,label);
        assert(nnz(mask)==1,'Hardpoint missing or duplicated: %s %s',id,label);
        p=[H.X_m(mask) H.Y_m(mask) H.Z_m(mask)];
    end
end
