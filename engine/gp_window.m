function h=gp_window(root,id,kind,cfg,lap)
% This display uses the full-scale F1 exterior. Collision geometry remains in FS01.
path=fullfile(root,'F1','Viewer','10_Phase3','assets','f1_v10_visual_assets.mat');
A=load(path);D=load(fullfile(root,'race','Trim.mat'));
assert(numel(A.sceneParts)==40 && size(A.centerlineXY,1)==572,'Wrong V12 assets.');
bg=[.039 .055 .089];panel=[.070 .094 .141];ink=[.945 .96 .995];mut=[.65 .73 .82];
gold=[1 .77 .13];teal=[.19 .90 .73];red=[.98 .22 .29];
if contains(kind,'DEMO'),status=gold;else,status=teal;end
h=figure('Name',['FormulaLab   |   FS01 Grand Prix   /   ' id], ...
    'Color',bg,'NumberTitle','off','MenuBar','none','ToolBar','none', ...
    'Units','normalized','Position',[.05 .09 .90 .82],'Visible','off');
try
    ax=axes('Parent',h,'Units','normalized','Position',[0 .12 .774 .804], ...
        'Projection','perspective','Visible','off','Clipping','off', ...
        'DataAspectRatio',[1 1 1],'DataAspectRatioMode','manual');
    hold(ax,'on');axis(ax,[-800 900 -1800 250 -4 160]);axis(ax,'manual');
    set(ax,'CameraUpVector',[0 0 1],'CameraUpVectorMode','manual');
    % A closed environment surrounds the track with sky and a ground plane.
    patch('Parent',ax,'Vertices',[-1600 -2400 -.14;1600 -2400 -.14;1600 1100 -.14;-1600 1100 -.14], ...
        'Faces',[1 2 3 4],'FaceColor',[.23 .39 .23],'EdgeColor','none','FaceLighting','none');
    t=linspace(0,2*pi,49);xx=1900*cos(t);yy=1900*sin(t)-600;
    surface(ax,[xx;xx],[yy;yy],[-2*ones(size(t));2000*ones(size(t))], ...
        'FaceColor',[.54 .74 .92],'FaceLighting','none','EdgeColor','none','Clipping','off');
    isSkid=strcmp(id,'SKIDPAD');
    isGP=ismember(id,{'RACE','HOCKENHEIM','GRANDPRIX','SMOKE'});
    if isGP
        circuit=load(fullfile(root,'race','Circuit.mat'),'arena','xy');
        drawParts(ax,circuit.arena,false);
        route=double(circuit.xy);
        if strcmp(id,'SMOKE'),event='START STRAIGHT   /   SMOKE';
        else,event=['HOCKENHEIM F   /   ' id];end
    elseif isSkid
        route=skidpad(ax);event='SKIDPAD   /   FIGURE 8';
    else
        route=straight(ax);event=['TEST STRAIGHT   /   ' id];
    end
    U.legacy=contains(kind,'22 CH');U.ax=ax;U.car=hgtransform('Parent',ax);
    drawParts(U.car,A.bodyParts,true);drawParts(U.car,D.extras,true);
    U.wheel=gobjects(4,1);
    for j=1:4
        U.wheel(j)=hgtransform('Parent',U.car);drawParts(U.wheel(j),D.wheels,true);
    end
    U.shadow=hgtransform('Parent',ax);
    for j=1:4
        a=2.5-.16*j;b=1.05-.09*j;
        patch('Parent',U.shadow,'XData',a*cos(t),'YData',b*sin(t),'ZData',t*0+.013+.0004*j, ...
            'FaceColor',[.019 .026 .041],'FaceAlpha',.18,'EdgeColor','none','FaceLighting','none');
    end
    light('Parent',ax,'Style','infinite','Position',[1.4 -1.2 2],'Color',[.97 .93 .84]);
    light('Parent',ax,'Style','infinite','Position',[-1 1 .55],'Color',[.4 .48 .66]);
    % High-contrast dashboard and a map on a second axes.
    box(h,[0 .924 1 .076],bg);
    box(h,[0 .921 .773 .003],red);
    label(h,[.017 .937 .29 .045],'FS01    /    GRAND PRIX',ink,14,bg);
    label(h,[.302 .937 .335 .041],event,mut,10,bg);
    U.mode=label(h,[.667 .937 .322 .041],kind,status,10,bg);
    box(h,[.774 0 .226 .924],panel);
    label(h,[.796 .85 .179 .043],'EV    /    1 MOTOR    /    RWD',mut,10,panel);
    U.speed=label(h,[.795 .74 .18 .115],'0',ink,40,panel);
    label(h,[.8 .708 .154 .04],'km/h',gold,13,panel);
    U.clock=label(h,[.8 .645 .19 .05],'0.00 s',ink,14,panel);
    U.trip=label(h,[.8 .598 .192 .04],'0.0 m',mut,11,panel);
    U.motor=label(h,[.8 .538 .191 .049],'Motor',ink,12,panel);
    U.dc=label(h,[.8 .495 .192 .04],'DC',mut,10,panel);
    U.soc=label(h,[.8 .434 .19 .044],'SOC',teal,12,panel);
    box(h,[.8 .419 .167 .009],bg);U.charge=box(h,[.8 .419 .14 .009],teal);
    U.gas=label(h,[.8 .361 .168 .04],'Gas',ink,10,panel);
    U.brake=label(h,[.8 .311 .170 .04],'Rem',ink,10,panel);
    U.wheeltext=label(h,[.8 .257 .193 .042],'Roda',mut,9,panel);
    m=axes('Parent',h,'Units','normalized','Position',[.797 .02 .18 .224], ...
        'Color',panel,'Visible','off');hold(m,'on');
    plot(m,route(:,1),route(:,2),'-','Color',[.6 .68 .77],'LineWidth',1.6);
    axis(m,'equal');axis(m,'tight');axis(m,'off');
    lim=[min(route);max(route)];pad=max(.1*(lim(2,:)-lim(1,:)),[3 3]);
    xlim(m,[lim(1,1)-pad(1) lim(2,1)+pad(1)]);ylim(m,[lim(1,2)-pad(2) lim(2,2)+pad(2)]);
    U.pin=plot(m,0,0,'o','Color',[1 1 1],'MarkerFaceColor',red,'MarkerSize',7);
    label(h,[.015 .052 .072 .041],'Kamera',mut,10,bg);
    U.cam=uicontrol(h,'Style','popupmenu','Units','normalized','Position',[.095 .046 .169 .051], ...
        'String',{'Front 3/4','Chase','Cockpit','Top','Trackside','Orbit'}, ...
        'Value',min(6,max(1,round(cfg.first_camera))),'Callback',@redraw);
    U.steer=label(h,[.282 .051 .22 .042],'',ink,10,bg);
    if isempty(lap)
        label(h,[.506 .05 .255 .045],'C   Ganti kamera',mut,10,bg);
    else
        U.play=uicontrol(h,'Style','togglebutton','Units','normalized','Position',[.528 .047 .099 .054], ...
            'String','Jeda','Value',1,'Callback',@togglePlay);
        U.rate=uicontrol(h,'Style','popupmenu','Units','normalized','Position',[.64 .045 .102 .054], ...
            'String',{'0.25x','0.5x','1x','2x','4x'},'Value',3,'Callback',@resetTick);
        U.slide=uicontrol(h,'Style','slider','Units','normalized','Position',[.015 .009 .731 .027], ...
            'Min',lap.time(1),'Max',lap.time(end),'Value',lap.time(1), ...
            'SliderStep',[min(1,.04/rangeT(lap)) min(1,2/rangeT(lap))],'Callback',@scrub);
    end
    setappdata(h,'ui',U);set(h,'WindowKeyPressFcn',@keys,'DeleteFcn',@releaseClock);
    if isempty(lap)
        q=zeros(1,25);q(20)=NaN;q(24:25)=NaN;
        if isGP,q(1)=6;elseif isSkid,q(1)=-25;end
        gp_frame(h,q,zeros(1,4),0,0,0);
    else
        setappdata(h,'lap',lap);showAt(h,lap.time(1));
    end
    set(h,'Visible','on');figure(h);drawnow
    if ~isempty(lap) && isgraphics(h)
        c=timer('ExecutionMode','fixedRate','Period',.04,'BusyMode','drop', ...
            'Name','FS01 replay','TimerFcn',@(~,~)advance(h));
        setappdata(h,'gpClock',c);setappdata(h,'clockStart',tic);start(c);
    end
catch err
    if isgraphics(h),delete(h);end
    rethrow(err)
end
end
function n=rangeT(lap)
n=max(.001,lap.time(end)-lap.time(1));
end
function u=label(h,p,txt,fg,sz,bg)
u=uicontrol(h,'Style','text','Units','normalized','Position',p,'String',txt, ...
    'FontName','Arial','FontSize',sz,'FontWeight','bold','HorizontalAlignment','left', ...
    'ForegroundColor',fg,'BackgroundColor',bg);
end
function u=box(h,p,bg)
u=uipanel('Parent',h,'Units','normalized','Position',p,'BorderType','none','BackgroundColor',bg);
end
function drawParts(parent,parts,lit)
for i=1:numel(parts)
    p=parts{i};v=double(p.vertices);f=double(p.faces);
    if isempty(f),continue;end
    obj=patch('Parent',parent,'Vertices',v,'Faces',f,'FaceColor',double(p.color(:).'), ...
        'EdgeColor','none','Clipping','off','FaceLighting','none');
    if lit
        set(obj,'FaceLighting','gouraud','AmbientStrength',.62,'DiffuseStrength',.62, ...
            'SpecularStrength',.24,'SpecularExponent',24,'BackFaceLighting','reverselit');
    end
end
end
function path=straight(ax)
patch(ax,[-45 700 700 -45],[-40 -40 40 40],[0 0 0 0],[.24 .25 .28],'EdgeColor','none');
for y=[-38 38]
    plot3(ax,[-45 700],y*[1 1],[.01 .01],'-w','LineWidth',2);
end
for j=0:10:690
    plot3(ax,[j j+4],[0 0],[.006 .006],'-w','LineWidth',1.5);
end
path=[-5 0;500 0];
end
function path=skidpad(ax)
patch(ax,[-42 65 65 -42],[-37 -37 37 37],[0 0 0 0],[.235 .244 .272],'EdgeColor','none');
t=linspace(0,2*pi,257)';path=[];
for s=[-1 1]
    for r=[7.625 10.625]
        plot3(ax,r*cos(t),s*9.125+r*sin(t),.006*ones(size(t)),'-w','LineWidth',2);
    end
    path=[path;9.125*sin(t) s*9.125*(1-cos(t))]; %#ok<AGROW>
end
end
function keys(h,e)
if ~isgraphics(h),return;end
u=getappdata(h,'ui');
if strcmpi(e.Key,'c')
    u.cam.Value=1+mod(u.cam.Value,6);redraw(u.cam,[]);
elseif strcmpi(e.Key,'space') && isfield(u,'play')
    u.play.Value=1-u.play.Value;togglePlay(u.play,[]);
end
end
function resetTick(src,~)
setappdata(ancestor(src,'figure'),'clockStart',tic);
end
function togglePlay(src,~)
h=ancestor(src,'figure');u=getappdata(h,'ui');
if src.Value
    if u.slide.Value>=u.slide.Max,u.slide.Value=u.slide.Min;end
    src.String='Jeda';
else,src.String='Putar';end
resetTick(src,[]);
end
function scrub(src,~)
h=ancestor(src,'figure');showAt(h,src.Value);resetTick(src,[]);
end
function redraw(src,~)
h=ancestor(src,'figure');
if isappdata(h,'lastPose'),a=getappdata(h,'lastPose');gp_frame(h,a{:});end
end
function advance(h)
if ~isgraphics(h),return;end
u=getappdata(h,'ui');if ~u.play.Value,return;end
speed=[.25 .5 1 2 4];elapsed=toc(getappdata(h,'clockStart'));setappdata(h,'clockStart',tic);
t=min(u.slide.Max,u.slide.Value+elapsed*speed(u.rate.Value));
u.slide.Value=t;showAt(h,t);
if t>=u.slide.Max,u.play.Value=0;u.play.String='Putar';end
end
function showAt(h,t)
d=getappdata(h,'lap');j=find(d.time>=t,1);
if isempty(j),j=numel(d.time);end
gp_frame(h,d.q(j,:),d.spin(j,:),d.time(j),d.distance(j),d.q(1,3));
end
function releaseClock(h,~)
if isappdata(h,'gpClock')
    c=getappdata(h,'gpClock');
    if isvalid(c),stop(c);delete(c);end
end
end
