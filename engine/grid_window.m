function h=grid_window(g)
% Native MATLAB viewer, all cars are updated on one scene clock.
dark=[.032 .060 .11];panel=[.056 .09 .148];ink=[.95 .97 1];dim=[.68 .76 .84];mint=[.39 .973 .824];
h=figure('Name','FormulaLab   /   GRID 08   /   Hockenheim F','NumberTitle','off','Color',dark, ...
    'ToolBar','none','MenuBar','none','Units','normalized','Position',[.035 .08 .93 .85],'Visible','off');
try
    ax=axes('Parent',h,'Units','normalized','Position',[0 .141 .764 .784], ...
        'Projection','perspective','Visible','off','Clipping','off','DataAspectRatio',[1 1 1]);
    hold(ax,'on');axis(ax,[-700 920 -1780 310 -4 140]);axis(ax,'manual');
    patch(ax,'Vertices',[-2100 -2750 -.06;2100 -2750 -.06;2100 1300 -.06;-2100 1300 -.06], ...
        'Faces',[1 2 3 4],'FaceColor',[.245 .405 .203],'EdgeColor','none','FaceLighting','none');
    a=linspace(0,2*pi,44);u=1900*cos(a);v=1900*sin(a)-700;
    surface(ax,[u;u],[v;v],[-1*ones(size(a));2000*ones(size(a))],'FaceColor',[.58 .77 .92], ...
        'EdgeColor','none','FaceLighting','none','Clipping','off');
    drawMesh(ax,g.road.arena,[]);
    light('Parent',ax,'Position',[1 -.6 1.8],'Color',[.97 .955 .9],'Style','infinite');
    light('Parent',ax,'Position',[-1 .5 .8],'Color',[.45 .51 .67],'Style','infinite');
    car=gobjects(g.n,1);wh=gobjects(g.n,4);shadow=gobjects(g.n,1);
    for i=1:g.n
        car(i)=hgtransform('Parent',ax);
        drawMesh(car(i),g.mesh.body,g.colors(i,:));
        for k=1:4
            wh(i,k)=hgtransform('Parent',car(i));drawMesh(wh(i,k),g.mesh.wheel,g.colors(i,:));
        end
        shadow(i)=hgtransform('Parent',ax);
        patch('Parent',shadow(i),'XData',2.62*cos(a),'YData',1.02*sin(a),'ZData',0*a+.027, ...
            'FaceColor',[.04 .052 .067],'FaceAlpha',.52,'EdgeColor','none','FaceLighting','none');
    end
    pathLine=plot3(ax,nan,nan,nan,'-','Color',mint,'LineWidth',3.2);
    txt([.017 .936 .27 .047],'FORMULA LAB   /   GRID 08',ink,15);
    txt([.325 .937 .34 .042],'HOCKENHEIM F     /     FS01 EV',dim,11);
    txt([.77 .938 .22 .041],'REPLAY    /    MODEL NUMERIK',mint,10);
    badge=txt([.785 .864 .206 .055],'',mint,15);
    speed=txt([.785 .79 .207 .073],'',ink,24);
    stat=txt([.785 .66 .21 .117],'',dim,11);
    txt([.785 .601 .194 .045],'POSISI     /    GAP (m)',ink,11);
    rankList=uicontrol(h,'Style','listbox','Units','normalized','Position',[.78 .34 .202 .262], ...
        'BackgroundColor',panel,'ForegroundColor',ink,'FontName','Consolas','FontSize',10, ...
        'String',g.tags,'Value',g.ai,'Callback',@chooseRank);
    m=axes('Parent',h,'Units','normalized','Position',[.785 .043 .187 .26],'Color',dark);
    hold(m,'on');xy=g.road.xy;
    plot(m,xy(:,1),xy(:,2),'Color',dim,'LineWidth',1.5);axis(m,'equal');axis(m,'off');
    pin=gobjects(g.n,1);
    for k=1:g.n
        pin(k)=plot(m,0,0,'o','MarkerFaceColor',g.colors(k,7:9),'MarkerSize',5,'MarkerEdgeColor',ink);
    end
    btn=button('togglebutton',[.014 .071 .076 .053],'Putar',@toggle,0);
    carBox=button('popupmenu',[.099 .071 .155 .053],g.tags,@carChanged,g.ai);
    cam=button('popupmenu',[.264 .071 .149 .053],{'Grid TV','Chase','Front 3/4','Cockpit','Trackside','Helikopter','Orbit','Atas','Rombongan'},@refresh,1);
    rate=button('popupmenu',[.425 .071 .081 .053],{'0.25x','0.5x','1x','2x','4x','8x'},@refresh,3);
    guide=button('togglebutton',[.515 .071 .096 .053],'Jalur A*',@togglePath,0);
    button('pushbutton',[.621 .071 .125 .053],'Manuver A*',@nextPath,0);
    slide=uicontrol(h,'Style','slider','Units','normalized','Position',[.015 .02 .57 .030], ...
        'Min',0,'Max',g.t(end),'Value',0,'SliderStep',[.04/g.t(end) 3/g.t(end)],'Callback',@refresh);
    clockText=txt([.60 .011 .165 .044],'',ink,11);
    msg=txt([.016 .884 .268 .038],'',mint,10);
    order=1:g.n;focus=g.ai;tick=tic;
    timerObj=timer('ExecutionMode','fixedRate','Period',.04,'BusyMode','drop','TimerFcn',@advance,'Name','FormulaLab Grid 08');
    set(h,'DeleteFcn',@release,'WindowKeyPressFcn',@key);
    showAt(0);set(h,'Visible','on');figure(h);start(timerObj);
catch err
    if isgraphics(h),delete(h);end
    rethrow(err)
end
    function o=txt(rect,label,col,sz)
        o=uicontrol(h,'Style','text','Units','normalized','Position',rect,'String',label, ...
          'FontName','Arial','FontSize',sz,'HorizontalAlignment','left','BackgroundColor',dark,'ForegroundColor',col,'FontWeight','bold');
    end
    function b=button(kind,rect,label,cb,val)
        b=uicontrol(h,'Style',kind,'Units','normalized','Position',rect,'String',label,'Value',val,'Callback',cb,'FontSize',10);
    end
    function toggle(~,~)
        if btn.Value
            if slide.Value>=slide.Max,slide.Value=0;end
            btn.String='Jeda';
        else
            btn.String='Putar';
        end
        tick=tic;
    end
    function chooseRank(~,~)
        carBox.Value=order(rankList.Value);carChanged([],[]);
    end
    function carChanged(~,~)
        focus=carBox.Value;if focus~=g.ai,guide.Value=0;end
        if cam.Value==9,cam.Value=1;end
        refresh([],[]);
    end
    function key(~,e)
        if strcmpi(e.Key,'c'),cam.Value=mod(cam.Value,9)+1;refresh([],[]);end
        if strcmpi(e.Key,'space'),btn.Value=1-btn.Value;toggle([],[]);end
    end
    function togglePath(~,~)
        if guide.Value,focus=g.ai;carBox.Value=focus;cam.Value=6;end
        refresh([],[]);
    end
    function nextPath(~,~)
        pp=g.p.time_s(g.p.command~=g.p.from_lane);if isempty(pp),return;end
        z=find(pp>slide.Value+.5,1);if isempty(z),z=1;end
        guide.Value=1;slide.Value=max(0,pp(z)-.18);togglePath([],[]);btn.Value=1;toggle([],[]);
    end
    function refresh(~,~)
        showAt(slide.Value);tick=tic;
    end
    function advance(~,~)
        if ~isgraphics(h)||~btn.Value,return;end
        rates=[.25 .5 1 2 4 8];
        val=min(slide.Max,slide.Value+toc(tick)*rates(rate.Value));tick=tic;
        slide.Value=val;showAt(val);
        if val>=slide.Max,btn.Value=0;btn.String='Putar';end
    end
    function release(~,~)
        if isvalid(timerObj),stop(timerObj);delete(timerObj);end
    end
    function showAt(t)
        j=max(1,min(numel(g.t),round(t/g.info.sample_s)));
        q=reshape(g.x(j,:,:),29,g.n).';r=q(focus,:);
        [~,order]=sortrows([g.finish>t,min(t,g.finish),-q(:,1)],[1 2 3]);
        rows=cell(g.n,1);labels={'Kanan','Tengah','Kiri'};
        for ii=1:g.n
            a1=q(ii,:);rot=rz(a1(6)*pi/180)*ry(a1(7)*pi/180)*rx(a1(8)*pi/180);
            org=[a1(3:4).';.344+min(.09,max(-.04,a1(5)))]-rot*[0;0;.33];
            set(car(ii),'Matrix',[rot org;0 0 0 1]);
            set(shadow(ii),'Matrix',[rz(a1(6)*pi/180) [a1(3:4).';0];0 0 0 1]);
            for jj=1:4
                xw=[1.52 1.52 -1.88 -1.88];yw=[.8 -.8 .78 -.78];w=[xw(jj);yw(jj)];
                z=(.367-org(3)-rot(3,1:2)*w)/max(.4,rot(3,3));
                steer=0;if jj<3,steer=deg2rad(a1(15+jj));end
                set(wh(ii,jj),'Matrix',[rz(steer)*ry(a1(25+jj)) [w;z];0 0 0 1]);
            end
            set(pin(ii),'XData',a1(3),'YData',a1(4),'MarkerSize',5+4*(ii==focus));
            id=order(ii);gap=sprintf('+%.1f',q(order(1),1)-q(id,1));
            if t>=g.finish(id),gap='FIN';elseif ii==1,gap='P1';end
            rows{ii}=sprintf('%d  %-13s %6s',ii,g.tags{id},gap);
        end
        set(rankList,'String',rows,'Value',find(order==focus,1));
        badge.String=[g.tags{focus} '   /   ' g.d{focus}.style];
        speed.String=sprintf('%.0f km/h',r(9));
        stat.String=sprintf('SOC %.2f %%    |    %.1f Nm\nGas %.0f %%     Rem %.0f %%\nDaya %.1f kW',r(10)*100,r(11),r(14)*100,r(15)*100,r(12)*r(13)/1000);
        clockText.String=sprintf('%06.2f / %.2f s',t,g.t(end));
        msg.String=sprintf('P%d   /   Jarak %.1f m',find(order==focus,1),r(1));
        set(pathLine,'Visible','off');
        if guide.Value
            j0=find(g.p.time_s<=t,1,'last');
            if ~isempty(j0)
                pp=g.p(j0,:);msg.String=sprintf('A*  |  %s  |  %d simpul',labels{pp.command+1},pp.expanded);
                if strcmp(pp.status,'path')
                    path=plannedPath(g,pp,r(1));
                    set(pathLine,'XData',path(:,1),'YData',path(:,2),'ZData',.077*ones(size(path,1),1),'Visible','on');
                else
                    msg.String=sprintf('A*   /   %s',char(pp.status));
                end
            end
        end
        setView(ax,g,q,focus,cam.Value,t);
    end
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
function pts=plannedPath(g,p,s0)
lanes=g.info.lanes_m;step=g.info.step_m;pts=zeros(0,2);
for j=0:2
    a=lanes(p.(sprintf('lane%d',j))+1);b=lanes(p.(sprintf('lane%d',j+1))+1);
    for t=0:.025:1
        s=p.s_m+(j+t)*step;if s<s0+2.7,continue;end
        pts(end+1,:)=onRoad(g,s,a+(b-a)*t*t*(3-2*t)); %#ok<AGROW>
    end
end
end
function xy=onRoad(g,s,l)
n=size(g.road.xy,1);k=s*n/g.info.length_m;i=mod(floor(k),n)+1;j=mod(i,n)+1;
v=g.road.xy(j,:)-g.road.xy(i,:);
xy=g.road.xy(i,:)+v*(k-floor(k))+l*[-v(2) v(1)]/max(1e-8,norm(v));
end
function setView(ax,g,q,index,camera,t)
r=q(index,:);yaw=deg2rad(r(6));s=r(1);
d=[cos(yaw) sin(yaw)];n=[-d(2) d(1)];xy=r(3:4);
at=@(x,y,z)[xy+x*d+y*n z];up=[0 0 1];look=at(.4,0,.52);
switch camera
    case 1
        eye=at(-13.5,-3.85,5.2);look=at(8,.48,.33);va=31;
    case 2
        eye=at(-8.36,0,2.28);look=at(4,0,.39);va=36;
    case 3
        eye=at(6.25,-5.02,1.65);va=28;
    case 4
        eye=at(.53,0,1.095);look=at(20,0,-.52);va=57;
    case 5
        side=1;if r(2)>0,side=-1;end
        eye=[onRoad(g,floor(s/57)*57+29,8.35*side) 2.14];va=2*atand(3.4/norm(eye-look));
    case 6
        eye=[onRoad(g,s-24,-8) 29];look=[onRoad(g,s+8,0) .1];va=48;
    case 7
        eye=at(7.84*cos(t*.47),7.84*sin(t*.47),2.24);va=33;
    case 8
        eye=at(-.01,0,46);look=at(0,0,0);up=[d 0];va=62;
    otherwise
        lead=max(q(g.finish>t,1));if isempty(lead),lead=s;end
        eye=[onRoad(g,lead+12.5,-2.5) 3.88];look=[onRoad(g,lead-6,0) .58];va=30;
end
set(ax,'CameraPosition',eye,'CameraTarget',look,'CameraUpVector',up,'CameraViewAngle',va,'Projection','perspective');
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
