function report=F1_V14F_run(mode,projectRoot)
% Compile and simulate V14F and measure rocker / pushrod / spring dynamics.
% Driven: V14E motion ACTUATION remains in lower pivot (kinematic test).
% Passive: V14D with NO motion actuation; spring-damper affects dynamics.
if nargin<1||isempty(mode),mode='Driven';end
if nargin<2,projectRoot=[];end
mode=validatestring(mode,{'Driven','Passive'});
root=f1_v14f_project_root(projectRoot);
P=f1_v14f_config(root);
if strcmp(mode,'Driven')
    mdl='F1_V14F_FL_Driven';
    t=(0:.005:P.duration_s).';
    qcmd=deg2rad(P.excursion_deg)*sin(2*pi*t/P.duration_s).^3;
    assignin('base','F1_V14E_q_cmd',timeseries(qcmd,t));
else
    mdl='F1_V14F_FL_Passive';
end
path=fullfile(root,'04_Results',[mdl '.slx']);
assert(isfile(path),'Run F1_V14F_build(''%s'') first: %s',mode,path);
if ~bdIsLoaded(mdl),load_system(path);end
simIn=Simulink.SimulationInput(mdl);
simIn=simIn.setModelParameter('StopTime',num2str(P.duration_s), ...
    'SimscapeLogType','all','SimscapeLogName','simlog_V14F');
fprintf('[V14F] Simulating %s for %.2f seconds...\n',mode,P.duration_s);
try
    out=sim(simIn);
    S=out.get('simlog_V14F');
    [t,qLower]=getJoint(S,mdl,'Lower_Pivot_Revolute');
    [tr,qRocker]=getJoint(S,mdl,'Rocker_Revolute');
    [tu,qUpper]=getJoint(S,mdl,'Upper_Pivot_Revolute');
    if numel(tr)~=numel(t)||any(abs(tr-t)>1e-6)
        qRocker=interp1(tr,qRocker,t,'linear','extrap');
    end
    if numel(tu)~=numel(t)||any(abs(tu-t)>1e-6)
        qUpper=interp1(tu,qUpper,t,'linear','extrap');
    end
    N=numel(t);
    L=nan(N,1);dz=nan(N,1);
    for i=1:N
        springPos=P.rockerPivot+rx(P.rockerSpringTip-P.rockerPivot,qRocker(i));
        L(i)=norm(springPos-P.chassisSpringMount);
        lowerBall=P.lowerIn+rx(P.lowerBall-P.lowerIn,qLower(i));
        dz(i)=lowerBall(3)-P.lowerBall(3);
    end
    % Mechanical spring force: projected magnitude using measured joint poses;
    % same ideal linear law as the Simscape Spring and Damper Force block.
    dLdt=gradient(L)./max(gradient(t),eps);
    springForce=P.springStiffness_Npm*(L-P.coiloverNominalLength_m) + ...
        P.damping_NsPm*dLdt;
    xx=dz-mean(dz);yy=L-mean(L);
    if max(abs(xx))>1e-7
        MR=abs((xx.'*yy)/(xx.'*xx));
    else
        MR=NaN;
    end
    qLowerTravel=rad2deg(max(qLower)-min(qLower));
    qRockerTravel=rad2deg(max(qRocker)-min(qRocker));
    lenTravel_mm=1000*(max(L)-min(L));
    zTravel_mm=1000*(max(dz)-min(dz));
    report=struct('model',mdl,'mode',mode,'simulationSucceeded',true, ...
        'samples',N,'lowerPivotRange_deg',qLowerTravel, ...
        'upperPivotRange_deg',rad2deg(max(qUpper)-min(qUpper)), ...
        'rockerRange_deg',qRockerTravel, ...
        'coiloverTravel_mm',lenTravel_mm, ...
        'lowerBallTravel_mm',zTravel_mm, ...
        'approxMotionRatio',MR,'maxAbsCoiloverForce_N',max(abs(springForce)), ...
        'noRoadContact',true,'unvalidatedParameters',true);
    T=table(t,qLower*180/pi,qUpper*180/pi,qRocker*180/pi, ...
        dz*1000,(L-P.coiloverNominalLength_m)*1000,springForce, ...
        'VariableNames',{'Time_s','LowerAngle_deg','UpperAngle_deg', ...
        'RockerAngle_deg','LowerBallTravel_mm','CoiloverExtension_mm', ...
        'CalculatedCoiloverForce_N'});
    resDir=fullfile(root,'04_Results');
    writetable(T,fullfile(resDir,[mdl '_telemetry.csv']));
    save(fullfile(resDir,[mdl '_report.mat']),'report','T','P');
    f=figure('Name',['V14F - ' mode ' Physical Pushrod / Rocker / Coilover'],'Color','w');
    tiledlayout(2,2,'TileSpacing','compact');
    nexttile;plot(t,180/pi*[qLower(:) qRocker(:)],'LineWidth',1.2);
    grid on;legend('Lower pivot','Rocker','Location','best');
    ylabel('Angle (deg)');xlabel('Time (s)');title('Physical joint motion');
    nexttile;plot(t,dz*1000,'LineWidth',1.3);
    grid on;ylabel('mm');xlabel('Time (s)');title('Lower ball vertical travel (approx)');
    nexttile;plot(t,1000*(L-P.coiloverNominalLength_m),'LineWidth',1.3);
    grid on;ylabel('mm');xlabel('Time (s)');title('Physical coilover length change');
    nexttile;plot(t,springForce,'LineWidth',1.3);
    grid on;ylabel('N');xlabel('Time (s)');title('Reconstructed spring + damper force');
    try,exportgraphics(f,fullfile(resDir,[mdl '_plots.png']),'Resolution',140);catch,end
    fprintf('[V14F] PASS: solver simulation completed (%d samples)\n',N);
    fprintf('[V14F] Lower pivot %.3f deg; rocker %.3f deg\n',qLowerTravel,qRockerTravel);
    fprintf('[V14F] Lower ball travel %.2f mm; coilover stroke %.2f mm\n',zTravel_mm,lenTravel_mm);
    fprintf('[V14F] Approximate motion ratio %.3f, max force %.1f N\n',MR,max(abs(springForce)));
    fprintf('[V14F] Telemetry CSV and plots saved to 04_Results.\n');
    if strcmp(mode,'Driven')
        fprintf('[LIMIT] Driven motion validates linkage; spring force is resisted by actuator, NOT road.\n');
    else
        fprintf('[LIMIT] Passive motion is gravity/initial-condition response, NOT tire/road bump.\n');
    end
catch ME
    fprintf(2,'[V14F] SIMULATION FAILED: %s\n',ME.message);
    fprintf(2,'[V14F] No source V14D/V14E/hybrid models were changed.\n');
    rethrow(ME);
end
end
function [t,q]=getJoint(simlog,mdl,name)
node=simscape.logging.findNode(simlog,[mdl '/' name]);
assert(~isempty(node),'No joint log node: %s',name);
s=node.Rz.q.series;
t=double(time(s));q=double(values(s,'Units','rad'));
t=t(:);q=q(:);
assert(numel(t)==numel(q)&&all(isfinite(q)), ...
    'Nonfinite or wrong-size joint log: %s',name);
end
function v=rx(p,a)
c=cos(a);s=sin(a);v=[p(1),c*p(2)-s*p(3),s*p(2)+c*p(3)];
end
