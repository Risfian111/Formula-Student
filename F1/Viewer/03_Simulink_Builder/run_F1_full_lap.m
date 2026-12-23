function report = run_F1_full_lap()
% Full-lap test: model follows reference Hockenheim centerline autonomously.
% Not FIA-grade control, and not a guarantee of no off-track moments.
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'));
mdl=build_F1_Simulink_R2025b('Track');
fprintf('[F1] Track following simulation started; initial target run: 220 sec.\n');
simOut=sim(mdl,'StopTime','220');
logs=simOut.get('F1_states');
t=logs.time;
X=squeeze(logs.signals.values);
if size(X,1)~=numel(t),X=X.';end
assert(all(isfinite(X(:))),'Nonfinite state. Check solver and parameters.');
path=f1_hockenheim_xy();
D=zeros(numel(t),1);idx=zeros(numel(t),1);
for k=1:numel(t)
    dd=(path(:,1)-X(k,1)).^2+(path(:,2)-X(k,2)).^2;
    [d2,idx(k)]=min(dd);
    D(k)=sqrt(d2);
end
completedLap=find(diff(idx)<-500,1,'first');
report=struct('time',t,'state',X,'crossTrackError_m',D,...
    'within6p3mFraction',mean(D<=6.32), ...
    'medianCrossTrack_m',median(D),'maxCrossTrack_m',max(D), ...
    'completedCenterlineWrap',~isempty(completedLap));
figure('Color','w','Name','F1 - Hockenheim F Track Follower');
tiledlayout(2,2);
nexttile([2 1]);
plot(path(:,1),path(:,2),'k--');hold on;
plot(X(:,1),X(:,2),'b');axis equal;grid on;
legend('Hockenheim centerline','Simulated F1 path','Location','best');
xlabel('X (m)');ylabel('Y (m)');title('Generated F1 trajectory');
nexttile(2);plot(t,hypot(X(:,4),X(:,5))*3.6);grid on;
ylabel('Speed (km/h)');xlabel('Time (s)');
nexttile(4);plot(t,D);grid on;ylabel('Path error (m)');xlabel('Time (s)');
fprintf('[F1] Track centerline median error %.2f m, maximum %.2f m, in +/-6.32m %.1f%%.\n', ...
    report.medianCrossTrack_m,report.maxCrossTrack_m,report.within6p3mFraction*100);
fprintf('[F1] One centerline-wrap completed? %s\n',mat2str(report.completedCenterlineWrap));
save(fullfile(root,'08_Results','latest_F1_full_lap.mat'),'report');
end
