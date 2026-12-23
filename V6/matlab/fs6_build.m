function [mdl,file]=fs6_build(opt)
% V6.0 for R2025b. Keep fs6_session.m from V6.0.
% Build into a new work directory. No alterations to existing sm_car diagrams.
% The held force vector comes from current tyre/contact calculations. Each
% chassis integrates its own displacement and sends SIX sensor values back.
p=opt.p;
assert(abs(p.settings.step_s-.020)<1e-12 && numel(p.drivers)==8 && isequal(size(p.pose),[8 3]), ...
    'FS6:Layout','Expected eight anchors and 20 ms controller step.');
isMB=~strcmp(opt.backend,'SL'); full=strcmp(opt.backend,'MB');
load_system('simulink');
if isMB,load_system('sm_lib');load_system('nesl_utility');end
mdl=['FS6_' opt.backend '_' opt.scenario '_' datestr(now,'HHMMSSFFF')];
file=fullfile(opt.work,[mdl '.slx']);
assert(~bdIsLoaded(mdl) && ~isfile(file),'Model already exists.');
new_system(mdl);
try
    set_param(mdl,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','0.02', ...
        'StartTime','0','StopTime',num2str(p.settings.duration_s+.02,12),'SimulationMode','normal', ...
        'ReturnWorkspaceOutputs','on','SaveTime','off','SaveOutput','off','SignalLogging','off');
    if isMB
        set_param(mdl,'Solver','ode4','FixedStep','0.01');
    end
    description=sprintf([ ...
        'FormulaLab 06    |    HOCKENHEIM F    |    %s\n' ...
        '8 coupled FS01 cars. SI units. Open a vehicle to inspect the chassis.\n' ...
        'Controller reads 8 measured poses and velocities every 20 ms.\n' ...
        'Initialise from START_V6 in the extracted FormulaLab folder.'],opt.backend);
    library='simulink/User-Defined Functions/Level-2 MATLAB S-Function';
    hub=create(mdl,library,'Race control and A-Star',[175 372 397 464], ...
        'FunctionName','fs6_sfun','BackgroundColor','[0.72 0.91 0.99]');
    % Store the configuration on the actual controller block before the
    % first diagram update. Persist it for BUILD followed by a manual Run.
    set_param(hub,'Description',description);
    set_param(hub,'UserDataPersistent','on');
    set_param(hub,'UserData',opt);
    assert(isequaln(get_param(hub,'UserData'),opt) && ...
        strcmp(get_param(hub,'UserDataPersistent'),'on'), ...
        'FS6:ControllerConfig','Cannot store the V6 configuration on %s.',hub);
    channel=create(mdl,'simulink/Signal Routing/Demux','Actuation and finish',[441 389 453 455],'Outputs','[104 1]');
    split=create(mdl,'simulink/Signal Routing/Demux','Eight commands',[507 124 521 772],'Outputs','8');
    join=create(mdl,'simulink/Signal Routing/Mux','Measured poses',[1004 124 1018 772],'Inputs','8');
    delay=create(mdl,'simulink/Discrete/Unit Delay','Sensor sample 20 ms',[1070 373 1220 428], ...
        'SampleTime','.02','InitialCondition','0');
    % Scalar IC expands to the propagated vector without creating a 2-D matrix.

    stop=create(mdl,'simulink/Sinks/Stop Simulation','End race',[414 551 465 586]);
    log=create(mdl,'simulink/Sinks/To Workspace','Physical feedback',[1070 610 1235 664], ...
        'VariableName','FS6sense','SaveFormat','Timeseries','Decimation','1','MaxDataPoints','inf');
    send(mdl,hub,1,channel,1);send(mdl,channel,1,split,1);send(mdl,channel,2,stop,1);
    send(mdl,join,1,delay,1);send(mdl,delay,1,hub,1);send(mdl,delay,1,log,1);
    if isMB
        world=create(mdl,'sm_lib/Frames and Transforms/World Frame','World',[130 44 176 90]);
        sc=create(mdl,'nesl_utility/Solver Configuration','Physical solver',[35 40 85 91]);
        mc=create(mdl,'sm_lib/Utilities/Mechanism Configuration','Mechanism',[218 44 268 90], ...
            'UniformGravity','Constant','GravityVector','[0 0 -9.80665]');
        raw(mdl,world,sc);raw(mdl,world,mc);
        g=sub(mdl,'Hockenheim and pit lane',[356 25 542 87]);
        rt=anchor(g,'Origin',[0 0 0]);
        solids(g,opt,rt,'F','venue','',361,15);
        raw(mdl,world,g);
    end
    drivers=p.drivers;if isstruct(drivers),drivers=num2cell(drivers);end
    for i=1:8
        d=drivers{i};yy=93+81*(i-1);
        name=sprintf('FS01  %s   %s',d.no,d.name);
        name=regexprep(name,'[^A-Za-z0-9 _-]','');
        area=[649 yy 897 yy+62];
        if i==1
            first=sub(mdl,name,area);b=first;
            if isMB
                buildVehicle(b,opt,full);
            else
                buildDiscrete(b,p);
            end
        else
            b=[mdl '/' name];add_block(first,b,'Position',area);
        end
        set_param(b,'BackgroundColor',mat2str(.57+.43*rgb(d.base),6),'ShowName','on');
        if isMB
            origin=p.pose(i,:);
            set_param([b '/Grid offset'],'TranslationCartesianOffset',mat2str([origin(1:2) 0],16));
            set_param([b '/Heading'],'RotationAngle',num2str(rad2deg(origin(3)),16));
            for m={'paint','accent','livery'}
                field=m{1};
                if strcmp(field,'paint'),k='base';elseif strcmp(field,'livery'),k='trim';else,k='accent';end
                set_param([b '/body_' field],'GraphicDiffuseColor',mat2str(rgb(d.(k)),7));
            end
            raw(mdl,world,b);
        end
        send(mdl,split,i,b,1);send(mdl,b,1,join,i);
    end

    fprintf('[V6] Updating eight coupled %s chassis ...\n',opt.backend);
    set_param(mdl,'SimulationCommand','update');
    assert(isequaln(get_param(hub,'UserData'),opt), ...
        'FS6:ControllerConfig','Controller configuration changed during model update.');
    save_system(mdl,file);
    open_system(mdl);
    try,set_param(mdl,'ZoomFactor','FitSystem');catch,end
    fprintf('[V6] %s\n',file);
catch ME
    % Never close an unrelated user model.
    if bdIsLoaded(mdl),close_system(mdl,0);end
    rethrow(ME)
end
end
function b=sub(mdl,n,rect)
b=[mdl '/' n];add_block('built-in/SubSystem',b,'Position',rect);
end
function b=create(s,src,n,box,varargin)
% Block names in some installations contain line breaks. Resolve only an
% exact normalised match within the requested parent library.
b=[s '/' n];
if ~startsWith(src,'built-in/') && getSimulinkBlockHandle(src)<0
    path=strsplit(src,'/');scope=path{1};
    for i=2:numel(path)
        choices=find_system(scope,'SearchDepth',1,'Type','Block');
        titles=cellfun(@(entry)strtrim(regexprep(get_param(entry,'Name'),'\s+',' ')),choices,'UniformOutput',false);
        match=choices(strcmpi(titles,path{i}));
        assert(numel(match)==1,'Cannot uniquely locate block %s in %s.',path{i},scope);
        scope=match{1};
    end
    src=scope;
end
add_block(src,b,'Position',box,varargin{:});
end
function send(s,src,i,dst,j)
a=get_param(src,'PortHandles');b=get_param(dst,'PortHandles');
add_line(s,a.Outport(i),b.Inport(j),'autorouting','on');
end
function raw(s,a,b)
a=get_param(a,'PortHandles');b=get_param(b,'PortHandles');
left=[a.LConn(:);a.RConn(:)];right=[b.LConn(:);b.RConn(:)];
assert(numel(left)==1 && numel(right)==1,'World reference must have one frame.');
add_line(s,left(1),right(1),'autorouting','on');
end
function connect(a,aa,b,bb)
simscape.addConnection(a,physicalName(a,aa),b,physicalName(b,bb),'autorouting','off');
end
function name=physicalName(block,want)
% Use the library port name, even when the visible frame label differs.
p=simscape.connectionPortProperties(block);
assert(~isempty(p),'FS6:Port','No physical ports found on %s',block);
names=string({p.Name}); hit=find(names==string(want));
if isempty(hit) && isprop(p(1),'Label')
    labels=string({p.Label});hit=find(labels==string(want));
end
assert(isscalar(hit),'FS6:Port','Port %s on %s is ambiguous or absent. Ports %s',char(want),block,char(strjoin(names,', ')));
name=char(names(hit));
end
function z=ports(b)
q=simscape.connectionPortProperties(b);z=string({q.Name});
end
function port=enable(b,key,val)
% Discover the new port by difference. A force input f_in cannot alias frame F.
old=ports(b);set_param(b,key,val);new=ports(b);added=setdiff(new,old,'stable');
assert(numel(added)==1,'Expected a single new physical port at %s (%s). Before %s. After %s.', ...
    b,key,strjoin(cellstr(old),','),strjoin(cellstr(new),','));
port=char(added(1));
end
function rt=anchor(s,n,xyz)
portSource='nesl_utility/Connection Port';
if getSimulinkBlockHandle(portSource)<0,portSource='built-in/PMIOPort';end
cp=create(s,portSource,'Track frame',[20 215 51 241],'Side','Left');
rt=translation(s,n,xyz,96,210);
c=get_param(cp,'PortHandles');r=get_param(rt,'PortHandles');
h=[c.RConn(:);c.LConn(:)];assert(numel(h)==1);add_line(s,h(1),r.LConn(1),'autorouting','off');
end
function b=translation(s,n,v,x,y)
b=create(s,'sm_lib/Frames and Transforms/Rigid Transform',n,[x y x+75 y+43], ...
    'TranslationMethod','Cartesian','TranslationCartesianOffset',mat2str(v,16));
end
function b=rotate(s,n,axis,ang,x,y)
b=create(s,'sm_lib/Frames and Transforms/Rigid Transform',n,[x y x+69 y+42], ...
    'RotationMethod','StandardAxis','RotationStandardAxis',axis,'RotationAngle',num2str(ang,16),'RotationAngleUnits','deg');
end
function x=rgb(s)
x=hex2dec(reshape(char(s),2,3).').'/255;
end
function solids(s,opt,rt,port,group,prefix,x,y)
list=opt.cad(strcmp({opt.cad.group},group));
for i=1:numel(list)
    k=list(i);off=69*(i-1);
    n=[char(prefix) group '_' k.name];
    b=create(s,'sm_lib/Body Elements/File Solid',n,[x y+off x+116 y+off+39], ...
        'ExtGeomFileName',fullfile(opt.v,'assets','cad',k.file), ...
        'InertiaType','PointMass','Mass','0','GraphicVisPropType','SimpleVisualProperties', ...
        'GraphicDiffuseColor',mat2str(rgb(k.color),7),'GraphicOpacity','1');
    % All V6 STL vertices are in metres. Select Custom first so the File
    % Solid reads the explicit unit instead of looking for units in STL.
    set_param(b,'UnitType','Custom');
    set_param(b,'ExtGeomFileUnits','m');
    assert(strcmp(get_param(b,'UnitType'),'Custom') && ...
           strcmp(get_param(b,'ExtGeomFileUnits'),'m'), ...
           'FS6:STLUnits','Expected Custom units in metres on block %s.',b);
    connect(rt,port,b,'R');
end
end
function [u,y]=interface(s)
u=create(s,'built-in/Inport','Command',[21 33 55 51]);
y=create(s,'built-in/Outport','Measured',[2224 110 2260 128]);
end
function buildDiscrete(s,p)
[u,y]=interface(s);dt=p.settings.step_s;M=diag([1/p.mass 1/p.mass 1/p.iz]);
A=[eye(3) dt*eye(3);zeros(3) eye(3)];B=[.5*dt^2*M;dt*M];
g=create(s,'simulink/Math Operations/Gain','World wrench',[130 31 250 82], ...
    'Gain','[eye(3) zeros(3,10)]','Multiplication','Matrix(K*u)');
b=create(s,'simulink/Discrete/Discrete State-Space','Planar chassis',[340 26 576 113], ...
    'A',mat2str(A,16),'B',mat2str(B,16),'C','eye(6)','D','zeros(6,3)', ...
    'InitialCondition','zeros(6,1)','SampleTime','0.02');
set_param(y,'Position',[660 58 706 76]);send(s,u,1,g,1);send(s,g,1,b,1);send(s,b,1,y,1);
end
function buildVehicle(s,opt,full)
p=opt.p;[u,y]=interface(s);
cmd=create(s,'simulink/Signal Routing/Demux','Force and wheel signals',[103 26 115 179],'Outputs','13');send(s,u,1,cmd,1);
mux=create(s,'simulink/Signal Routing/Mux','Pose and velocity',[2090 23 2104 213],'Inputs','6');send(s,mux,1,y,1);
base=anchor(s,'Grid offset',[0 0 0]);
last=base;axes={'+Y','+X'};angles=[90 -90];
for i=1:3
    if i<=2
        x=210+(i-1)*490;
        rt=rotate(s,['Axis ' num2str(i)],axes{i},angles(i),x,212);
        connect(last,'F',rt,'B');last=rt;
        kind='Prismatic';units={'N','m','m/s'};
    else
        x=1190;kind='Revolute';units={'N*m','rad','rad/s'};
    end
    j=create(s,['sm_lib/Joints/' kind ' Joint'],['Free DOF ' num2str(i)],[x+147 191 x+235 276]);
    drive=enable(j,'TorqueActuationMode','InputTorque');
    pos=enable(j,'SensePosition','on');vel=enable(j,'SenseVelocity','on');
    connect(last,'F',j,'B');
    inject(s,cmd,i,j,drive,units{1},x+20,84,false);
    observe(s,j,pos,mux,i,units{2},x+260,22);
    observe(s,j,vel,mux,i+3,units{3},x+260,89);
    if i<=2
        last=rotate(s,['Restore ' num2str(i)],axes{i},-angles(i),x+300,210);
        connect(j,'F',last,'B');
    else
        last=j;
    end
end
frame=rotate(s,'Heading','+Z',0,1545,208);connect(last,'F',frame,'B');
% One dynamic rigid mass per car. All CAD overlays are massless.
cg=translation(s,'Centre of gravity',[0 0 opt.cgHeight],1700,199);connect(frame,'F',cg,'B');
brick=create(s,'sm_lib/Body Elements/Brick Solid','FS01 mass and inertia',[1850 201 1960 243], ...
    'BrickDimensions','[.15 .10 .04]','InertiaType','Custom','Mass',num2str(p.mass,15), ...
    'CenterOfMass','[0 0 0]','MomentsOfInertia',mat2str(opt.inertia,16),'ProductsOfInertia','[0 0 0]','GraphicOpacity','0');
connect(cg,'F',brick,'R');
solids(s,opt,frame,'F','body','',1840,311);
tags={'FL','FR','RL','RR'};xx=[p.front p.front p.front-p.base p.front-p.base];
yy=[p.track(1) -p.track(1) p.track(2) -p.track(2)]/2;
for i=1:4
    n=tags{i};h=818+(i-1)*411;
    rt=translation(s,[n ' Wheel centre'],[xx(i),yy(i),p.radius],287,h);
    connect(frame,'F',rt,'B');
    if full
        rt=prescribe(s,cmd,i+9,rt,[n ' Jounce'],'Prismatic','m',524,h);
        if i<=2,rt=prescribe(s,cmd,i+3,rt,[n ' Steer'],'Revolute','rad',816,h);end
        shaft=rotate(s,[n ' Shaft axis'],'+X',-90,1100,h);
        connect(rt,'F',shaft,'B');
        w=prescribe(s,cmd,i+5,shaft,[n ' Spin'],'Revolute','rad',1334,h);
        rt=rotate(s,[n ' Rim frame'],'+X',90,1555,h);connect(w,'F',rt,'B');
        % Negligible inertia keeps the prescribed end body well defined.
        hub=create(s,'sm_lib/Body Elements/Brick Solid',[n ' Hub marker'],[1700 h-69 1810 h-23], ...
            'BrickDimensions','[.01 .01 .01]','InertiaType','CalculateFromGeometry', ...
            'BasedOnType','Mass','Mass','1e-6','GraphicOpacity','0');
        connect(rt,'F',hub,'R');
    end
    solids(s,opt,rt,'F','wheel',[n '_'],1840,h);
end
if ~full
    for k=4:13
        endp=create(s,'simulink/Sinks/Terminator',['Unused visual ' num2str(k)],[235 325+36*k 264 345+36*k]);
        send(s,cmd,k,endp,1);
    end
end
end
function j=prescribe(s,cmd,k,parent,n,kind,unit,x,y)
j=create(s,['sm_lib/Joints/' kind ' Joint'],n,[x y x+78 y+57]);
old=ports(j);set_param(j,'TorqueActuationMode','ComputedTorque','MotionActuationMode','InputMotion');
input=setdiff(ports(j),old,'stable');assert(numel(input)==1,'Expected one motion input at %s',n);
connect(parent,'F',j,'B');inject(s,cmd,k,j,char(input(1)),unit,x-104,y-90,true);
end
function inject(s,cmd,k,j,port,unit,x,y,filtered)
ps=create(s,'nesl_utility/Simulink-PS Converter',sprintf('Set %02d',k),[x y x+97 y+40],'Unit',unit);
if filtered
    set_param(ps,'FilteringAndDerivatives','filter','SimscapeFilterOrder','2','InputFilterTimeConstant','0.036');
else
    set_param(ps,'FilteringAndDerivatives','zero');
end
names=ports(ps);
if numel(names)>1,names=names(contains(lower(names),'output'));end
assert(numel(names)==1,'Cannot find physical output of %s',ps);
send(s,cmd,k,ps,1);connect(ps,names(1),j,port);
end
function observe(s,j,port,mux,k,unit,x,y)
ps=create(s,'nesl_utility/PS-Simulink Converter',sprintf('Read %02d',k),[x y x+88 y+36],'Unit',unit);
names=ports(ps);
if numel(names)>1,names=names(contains(lower(names),'input'));end
assert(numel(names)==1,'Cannot find physical input of %s',ps);
connect(j,port,ps,names(1));send(s,ps,1,mux,k);
end
