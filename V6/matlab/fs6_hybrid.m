function out=fs6_hybrid(root,work,py)
% Experimental sm_car adapter. Only the newly generated FS01_GP work copy is opened.
% The bus additions are held in memory, never saved into a user project.
assert(~bdIsLoaded('sm_car'),'Start HYBRID with sm_car closed. Save your work first.');
addpath(fullfile(root,'engine'),'-begin');
v=fullfile(root,'V6');f=jsondecode(fileread(fullfile(root,'FS01.json')));
f.mode='FS01_GP';src=fs_build(root,f);mdl='sm_car';
assert(strcmpi(get_param(mdl,'FileName'),src),'Unexpected sm_car working model.');
guard=onCleanup(@()closeLocal(mdl,src)); %#ok<NASGU>
sm_car_config_maneuver(mdl,'CRG Hockenheim F');
fs_assert_model(mdl,true);
assert(fs_guard(root,evalin('base','Vehicle'))==490);
folder=fullfile(root,'results',['FS6_HYBRID_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
mkdir(folder);opt=struct('v',v,'folder',folder,'py',py);
view=[mdl '/Visualization'];hub=[mdl '/FS6 Hybrid'];
add_block([view '/GP Live Observer'],hub,'Position',[730 790 920 850]);
set_param(hub,'FunctionName','fs6_hybrid_sfun','UserDataPersistent','off','UserData',opt);
tag=[view '/FS6 telemetry'];
vp=get_param(view,'PortHandles');n=numel(vp.Outport)+1;
add_block('built-in/Outport',tag,'Port',num2str(n),'Position',[871 1230 901 1244]);
add_line(view,'FS01 Vector/1','FS6 telemetry/1','autorouting','on');
delay=[mdl '/FS6 Hold command'];cmd=[mdl '/FS6 Split commands'];
add_block('simulink/Discrete/Unit Delay',delay,'InitialCondition','0','SampleTime','0.02','Position',[950 790 1050 840]);
add_block('simulink/Signal Routing/Demux',cmd,'Outputs','3','Position',[1105 790 1112 867]);
sampler=[mdl '/FS6 raw sample 20 ms'];
add_block('simulink/Discrete/Zero-Order Hold',sampler,'SampleTime','0.02','Position',[591 790 674 830]);
route(mdl,view,n,sampler,1);route(mdl,sampler,1,hub,1);route(mdl,hub,1,delay,1);route(mdl,delay,1,cmd,1);
driver=[mdl '/Driver'];ports=get_param(driver,'PortHandles');wire=get_param(ports.Outport(1),'Line');
assert(isscalar(wire) && wire>0,'Missing driver bus.');
targets=get_param(wire,'DstPortHandle');
targets=unique(targets(:),'stable');
assert(~isempty(targets) && all(targets>0),'Incompatible Driver bus layout.');
assert(isequal(size(targets,2),1),'Invalid Driver bus branches.');
bus=[mdl '/FS6 driver bus'];[~,~,elements]=fs_channels(true);
add_block('simulink/Signal Routing/Bus Assignment',bus,'Position',[1190 710 1320 870], ...
    'AssignedSignals',strjoin(elements,','));
bp=get_param(bus,'PortHandles');
assert(numel(bp.Inport)==4,'Expected driver bus and 3 control values.');
delete_line(wire);
route(mdl,driver,1,bus,1);
for j=1:3,route(mdl,cmd,j,bus,j+1);end
for j=1:numel(targets),add_line(mdl,bp.Outport(1),targets(j),'autorouting','on');end
f.viewer.live=false;fs_viewer('arm',root,'HYBRID',f.viewer);
set_param(mdl,'SimulationCommand','update');
input=Simulink.SimulationInput(mdl);
input=input.setModelParameter('StopTime','25.02','SimulationMode','normal');
y=sim(input);sensors=y.get('FS01Log');
save(fullfile(folder,'sensors.mat'),'sensors');
log=readtable(fullfile(folder,'sm_car_log.csv'));
assert(size(log,2)==39 && height(log)>=1252,'FS6:HybridLog','Incomplete time base or telemetry.');
assert(isa(sensors,'timeseries') && all(isfinite(sensors.Data(:))) && any(size(sensors.Data)==35), ...
    'FS6:HybridLog','FS01Log requires 35 finite signals.');
assert(sensors.Time(1)<1e-6 && sensors.Time(end)>=25-1e-6,'FS6:HybridLog','Incomplete solver clock.');
out=struct('model',src,'folder',folder,'compiled',true,'scenario','HYBRID','backend','sm_car');
out.race=fs6_finish(v,folder,py,true);out.checks=fs6_verify_run(folder,out.race);
fprintf('[V6] Experimental HYBRID checks.passed = %d\n',out.checks.passed);
end
function route(m,a,i,b,j)
p=get_param(a,'PortHandles');q=get_param(b,'PortHandles');
add_line(m,p.Outport(i),q.Inport(j),'autorouting','on');
end
function closeLocal(mdl,src)
if bdIsLoaded(mdl) && strcmpi(get_param(mdl,'FileName'),src),close_system(mdl,0);end
end
