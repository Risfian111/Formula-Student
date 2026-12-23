function state=fs6_dash(action,input,rows,plan)
% Render only a one-way copy of the physical feedback and per-car telemetry.
if strcmp(action,'open')
    state=build(input);return
end
state=input;
if ~isgraphics(state.h),state=[];return;end
t=rows(1,1);dt=t-state.time;
state.spin=state.spin+dt*pi/60*(rows(:,26:29)+state.rpm);
target=state.L*state.laps;
crossing=~isfinite(state.finish) & rows(:,3)>=target & state.lastS<target;
state.finish(crossing)=state.time+dt*(target-state.lastS(crossing))./ ...
    max(1e-12,rows(crossing,3)-state.lastS(crossing));
newLapEnd=any(crossing);state.lastS=rows(:,3);
state.time=t;state.rpm=rows(:,26:29);
if toc(state.clock)<1/state.hz && ~newLapEnd && t<state.duration,return;end
state.clock=tic;
i=state.select.Value;
[~,order]=sortrows([state.finish -rows(:,3)],[1 2]);
if state.leader.Value,i=order(1);state.select.Value=i;end
c=rows(i,:);cam=state.cam.Value;
for j=1:8
    r=rows(j,:);rot=rz(deg2rad(r(14)))*ry(deg2rad(r(15)))*rx(deg2rad(r(16)));
    pos=[r(11:12).';.344+min(.08,max(-.04,r(13)))]-rot*[0;0;.33];
    set(state.car(j),'Matrix',[rot pos;0 0 0 1]);
    set(state.shadow(j),'Matrix',[rz(deg2rad(r(14))) [r(11:12).';0];0 0 0 1]);
    for n=1:4
        centre=state.xy(n,:).';z=(.367-pos(3)-rot(3,1:2)*centre)/max(.4,rot(3,3));
        steer=0;if n<=2,steer=deg2rad(r(23+n));end
        set(state.wheel(j,n),'Matrix',[rz(steer)*ry(state.spin(j,n)) [centre;z];0 0 0 1]);
    end
    set(state.pin(j),'XData',r(11),'YData',r(12),'MarkerSize',6+4*(j==i));
end
label=cell(8,1);
for k=1:8
    j=order(k);r=rows(j,:);phase=state.pit{1+r(32)};
    if isfinite(state.finish(j)),phase='FIN';end
    label{k}=sprintf('%d %02d %-8s %3.0f %5.1f %3.0f %4.1f  %-6s',k,r(2),state.d{j}.name, ...
        max(0,r(17)),100*r(23),max(r(43:46)),100*max(r(47:50)),phase);
end
set(state.board,'String',label,'Value',find(order==i,1));
state.score.String=sprintf('#%02d   %s     |     %.0f km/h',c(2),state.d{i}.name,max(0,c(17)));
state.clockText.String=sprintf('LAP %d / %d       %02d:%05.2f       %s',c(31),state.laps,floor(t/60),mod(t,60),state.pit{c(32)+1});
state.details.String=sprintf(['Motor  %+.1f Nm     DC  %+.1f kW      SOC  %.2f %%\n' ...
    'Gas  %.0f %%    Rem  %.0f %%    Energi  %.1f Wh\n' ...
    'Drag  -%.1f %%    Downforce  -%.1f %%    Pit  %d\n' ...
    'Suhu ban FL / FR / RL / RR     %.1f   %.1f   %.1f   %.1f C\n' ...
    'Keausan ban     %.1f   %.1f   %.1f   %.1f %%'],c(20),c(21)*c(22)/1000,c(23)*100, ...
    c(18)*100,c(19)*100,c(30),c(34),c(35),c(33),c(43),c(44),c(45),c(46), ...
    100*c(47),100*c(48),100*c(49),100*c(50));
set(state.line,'Visible','off');
if isfinite(state.finish(i))
    msg=sprintf('FINIS    /    P%d   •    %.3f s',find(order==i,1),state.finish(i));
elseif c(37)<=0
    msg='KONTAK   /   Periksa data jarak';
elseif c(36)>0
    msg='Menghindar   /   Prioritas jarak aman';
elseif c(32)>0
    msg=sprintf('PIT   /   %s    •    %.1f km/h',state.pit{c(32)+1},c(17));
elseif i==state.ai && plan(2)>0
    msg=sprintf('A*   /   %d simpul    •    Target %.0f km/h',plan(2),c(7));
    if state.guide.Value && plan(3)==1
        pred=makeLine(state,plan,c(3));
        if ~isempty(pred),set(state.line,'Visible','on','XData',pred(:,1),'YData',pred(:,2),'ZData',.095*ones(size(pred,1),1));end
    end
else
    msg=sprintf('%s   /   Target %.1f km/h',state.d{i}.style,c(7));
end
state.notice.String=msg;
setCamera(state,c,cam,rows(order(1),3),t);
drawnow limitrate
end
function S=build(opt)
S.time=0;S.hz=min(10,opt.p.settings.dashboard_Hz);S.laps=opt.p.settings.laps;
S.d=opt.p.drivers;if isstruct(S.d),S.d=num2cell(S.d);end
S.ai=find(cellfun(@(a)isfield(a,'planner') && strcmp(a.planner,'astar'),S.d),1);
S.spin=zeros(8,4);S.rpm=zeros(8,4);S.L=opt.p.length_m;
S.finish=inf(8,1);S.lastS=opt.p.grid(:,1);S.duration=opt.p.settings.duration_s;
S.pit={'Track','Masuk','Pit','Servis','Keluar','Merge'};
tags=cellfun(@(d)['#' d.no '   ' d.name],S.d,'UniformOutput',false);
S.xy=[1.52 .80;1.52 -.80;-1.88 .78;-1.88 -.78];
dark=[.028 .057 .10];ink=[.94 .96 1];mint=[.31 .94 .8];dim=[.66 .76 .88];
S.h=figure('Name',['FormulaLab  /  V6   •   LIVE    /    ' opt.backend], ...
    'NumberTitle','off','Units','normalized','Position',[.027 .065 .946 .86], ...
    'MenuBar','none','ToolBar','none','Color',dark,'Visible','off');
h=S.h;
try
    panel=uipanel('Parent',h,'Units','normalized','Position',[.008 .099 .646 .80],'BorderType','none','BackgroundColor',dark);
    S.ax=axes('Parent',panel,'Units','normalized','Position',[0 0 1 1], ...
        'Projection','perspective','Visible','off','Clipping','off','DataAspectRatio',[1 1 1]);
    ax=S.ax;hold(ax,'on');axis(ax,[-700 920 -1780 310 -4 140]);axis(ax,'manual');
    patch('Parent',ax,'Vertices',[-2100 -2750 -.06;2100 -2750 -.06;2100 1300 -.06;-2100 1300 -.06], ...
        'Faces',[1 2 3 4],'FaceColor',[.245 .405 .203],'EdgeColor','none','FaceLighting','none');
    a=linspace(0,2*pi,44);u=1900*cos(a);v=1900*sin(a)-700;
    surface(ax,[u;u],[v;v],[-1*ones(size(a));2000*ones(size(a))],'FaceColor',[.58 .77 .92], ...
        'EdgeColor','none','FaceLighting','none','Clipping','off');
    road=load(fullfile(opt.v,'assets','Circuit.mat'));S.road=road.xy;
    mesh=load(fullfile(fileparts(opt.v),'race','Fleet.mat'));
    drawMesh(ax,road.arena,[]);
    light('Parent',ax,'Position',[1 -.6 1.8],'Color',[.97 .955 .9],'Style','infinite');
    light('Parent',ax,'Position',[-1 .5 .8],'Color',[.45 .51 .67],'Style','infinite');
    S.car=gobjects(8,1);S.shadow=gobjects(8,1);S.wheel=gobjects(8,4);S.pin=gobjects(8,1);
    mini=axes('Parent',h,'Units','normalized','Position',[.682 .035 .288 .274],'Color',dark);
    hold(mini,'on');plot(mini,S.road(:,1),S.road(:,2),'Color',dim,'LineWidth',1.5);axis(mini,'equal');axis(mini,'off');
    for i=1:8
        d=S.d{i};col=hex2dec(reshape([d.base d.accent d.trim],2,9).').'/255;
        S.car(i)=hgtransform('Parent',ax);drawMesh(S.car(i),mesh.body,col);
        for k=1:4
            S.wheel(i,k)=hgtransform('Parent',S.car(i));drawMesh(S.wheel(i,k),mesh.wheel,col);
        end
        S.shadow(i)=hgtransform('Parent',ax);
        patch('Parent',S.shadow(i),'XData',2.62*cos(a),'YData',1.02*sin(a),'ZData',0*a+.042, ...
            'FaceColor',[.04 .052 .067],'FaceAlpha',.52,'EdgeColor','none','FaceLighting','none');
        S.pin(i)=plot(mini,0,0,'o','MarkerSize',6,'MarkerEdgeColor',ink,'MarkerFaceColor',col(7:9));
    end
    S.line=plot3(ax,nan,nan,nan,'Color',mint,'LineWidth',3);
    txt([.018 .925 .30 .05],'FORMULA LAB    /    V6     LIVE',ink,14);
    txt([.354 .923 .292 .05],'HOCKENHEIM F    •    FS01 EV',dim,12);
    S.clockText=txt([.674 .927 .316 .045],'START',mint,11);
    S.score=txt([.674 .854 .316 .058],'Menunggu sensor',ink,15);
    S.details=txt([.674 .663 .32 .184],'',dim,10);
    txt([.674 .612 .32 .043],'P   NO    DRIVER    km/h    SOC    °C    AUS    MODE',mint,9);
    S.board=uicontrol(h,'Style','listbox','Units','normalized','Position',[.672 .357 .319 .258], ...
        'String',tags,'Value',S.ai,'FontName','Consolas','FontSize',9.5,'BackgroundColor',[.066 .11 .17],'ForegroundColor',ink);
    S.select=ctl('popupmenu',[.013 .035 .134 .041],tags,S.ai);
    S.cam=ctl('popupmenu',[.154 .035 .106 .041],{'Grid TV','Chase','Front 3/4','Cockpit','Helikopter','Pit lane','Rombongan'},1);
    S.leader=ctl('checkbox',[.272 .035 .079 .042],'P1',0);
    S.guide=ctl('checkbox',[.354 .035 .081 .042],'A*',1);
    S.notice=txt([.438 .018 .215 .066],'',mint,9);
    ui=S.select;follow=S.leader;ids=cellfun(@(d)str2double(d.no),S.d);
    S.board.Callback=@(b,~)pickDriver(b,ui,follow,ids);
    S.select.Callback=@(~,~)set(follow,'Value',0);
    S.clock=tic;
    setCamera(S,[zeros(1,10) opt.p.pose(S.ai,1:2) 0 rad2deg(opt.p.pose(S.ai,3))],1,0,0);
    set(h,'Visible','on');drawnow
catch err
    if isgraphics(h),delete(h);end
    rethrow(err)
end
    function x=txt(pos,str,color,sizePt)
        x=uicontrol(h,'Style','text','String',str,'Units','normalized','Position',pos,'HorizontalAlignment','left', ...
            'BackgroundColor',dark,'ForegroundColor',color,'FontWeight','bold','FontSize',sizePt);
    end
    function x=ctl(style,pos,str,val)
        x=uicontrol(h,'Style',style,'Units','normalized','Position',pos,'String',str,'Value',val,'FontSize',10);
        if strcmp(style,'checkbox'),set(x,'BackgroundColor',dark,'ForegroundColor',ink);end
    end
end
function pickDriver(b,ui,follow,ids)
v=sscanf(b.String{b.Value},'%d %d');if numel(v)==2,ui.Value=find(ids==v(2),1);follow.Value=0;end
end
function out=makeLine(S,p,s)
lanes=[-3.65 0 3.65];out=[];
for k=0:2
    t=(0:.05:1)';x=p(1)+(k+t)*55;
    off=lanes(1+p(4+k))+(lanes(1+p(5+k))-lanes(1+p(4+k)))*t.^2.*(3-2*t);
    pt=onRoad(S,x,off);out=[out;pt(x>s+3,:)]; %#ok<AGROW>
end
end
function pt=onRoad(S,x,off)
n=size(S.road,1);idx=x*n/S.L;ii=mod(floor(idx),n)+1;jj=mod(ii,n)+1;
v=S.road(jj,:)-S.road(ii,:);
pt=S.road(ii,:)+v.*(idx-floor(idx))+off.*[-v(:,2) v(:,1)]./max(1e-8,vecnorm(v,2,2));
end
function setCamera(S,r,cam,leader,t)
a=deg2rad(r(14));d=[cos(a) sin(a)];n=[-d(2) d(1)];xy=r(11:12);
at=@(x,y,z)[xy+x*d+y*n z];look=at(.5,0,.5);up=[0 0 1];
switch cam
    case 1,eyePoint=at(-14,-4,5);look=at(8,.4,.37);va=30;
    case 2,eyePoint=at(-8.36,0,2.28);look=at(4,0,.39);va=36;
    case 3,eyePoint=at(6.25,-5.02,1.65);va=28;
    case 4,eyePoint=at(.53,0,1.095);look=at(20,0,-.52);va=57;
    case 5,eyePoint=at(-20,-9,27);look=at(8,0,0);va=45;
    case 6,eyePoint=at(5.2,3.1,1.84);look=at(.1,0,.51);va=32;
    otherwise,eyePoint=[onRoad(S,leader+12,-2.4) 4.1];look=[onRoad(S,leader-8,0) .58];va=33;
end
set(S.ax,'CameraPosition',eyePoint,'CameraTarget',look,'CameraUpVector',up,'CameraViewAngle',va,'Projection','perspective');
end
function drawMesh(parent,parts,colors)
for n=1:numel(parts)
    a=parts{n};col=double(a.color(:).');lightMode='none';
    if ~isempty(colors)
        lightMode='gouraud';m=double(a.material)-10;
        if m>=0 && m<=2,col=colors(3*m+1:3*m+3);end
    end
    patch('Parent',parent,'Vertices',double(a.vertices),'Faces',double(a.faces), ...
        'FaceColor',col,'EdgeColor','none','Clipping','off','FaceLighting',lightMode, ...
        'AmbientStrength',.59,'DiffuseStrength',.68,'SpecularStrength',.29, ...
        'SpecularExponent',26,'BackFaceLighting','reverselit');
end
end
function r=rx(t)
r=[1 0 0;0 cos(t) -sin(t);0 sin(t) cos(t)];
end
function r=ry(t)
r=[cos(t) 0 sin(t);0 1 0;-sin(t) 0 cos(t)];
end
function r=rz(t)
r=[cos(t) -sin(t) 0;sin(t) cos(t) 0;0 0 1];
end
