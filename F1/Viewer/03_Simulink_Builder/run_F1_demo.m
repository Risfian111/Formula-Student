function result = run_F1_demo()
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'));
mdl='F1_Racing_Dynamics_R2025b';
if ~bdIsLoaded(mdl)
    path=fullfile(root,'03_Simulink_Builder',[mdl '.slx']);
    if ~isfile(path),build_F1_Simulink_R2025b();end
    load_system(path);
end
fprintf('[F1] Running 60 second open-loop engineering test.\n');
out=sim(mdl,'StopTime','60');
try
    logs=out.get('F1_states');
catch
    logs=evalin('base','F1_states');
end
t=logs.time;
x=squeeze(logs.signals.values);
if size(x,1)~=numel(t),x=x.';end
assert(all(isfinite(x(:))),'Nonfinite vehicle state!');
result=struct('time',t,'state',x,'peakSpeed_kph',max(hypot(x(:,4),x(:,5)))*3.6);
figure('Name','F1 Vehicle Dynamics - Validation','Color','w');
subplot(2,2,1);plot(t,hypot(x(:,4),x(:,5))*3.6);grid on;ylabel('Speed km/h');xlabel('t (s)');
subplot(2,2,2);plot(x(:,1),x(:,2));axis equal;grid on;xlabel('X (m)');ylabel('Y (m)');
subplot(2,2,3);plot(t,rad2deg(x(:,7)),t,rad2deg(x(:,9)));grid on;legend('Roll','Pitch');ylabel('deg');xlabel('t(s)');
subplot(2,2,4);plot(t,x(:,11:14));grid on;ylabel('Wheel rad/s');xlabel('t (s)');
fprintf('[F1] Peak simulated speed = %.1f km/h (NOT a validated F1 prediction).\n',result.peakSpeed_kph);
save(fullfile(root,'08_Results','latest_F1_demo.mat'),'result');
end
