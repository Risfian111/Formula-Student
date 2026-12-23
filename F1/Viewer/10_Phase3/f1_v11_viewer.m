function varargout = f1_v11_viewer(action,varargin)
% F1_V11_VIEWER Live 3D graphics driven directly from a Simulink S-Function.
% Not Unreal; not post-simulation replay. Requires MATLAB graphics only.
% f1_v11_viewer('create',showScenery)     create figure before starting Simulink
% f1_v11_viewer('update',t,x,u)          stream 14 states + 3 controls
% f1_v11_viewer('close')                 close the window
% f1_v11_viewer('exists')                true if viewer available
persistent V
if nargin < 1, action='exists';end
switch lower(char(action))
    case 'exists'
        varargout{1}=~isempty(V) && isfield(V,'fig') && isgraphics(V.fig);
    case 'close'
        if ~isempty(V) && isfield(V,'fig') && isgraphics(V.fig), delete(V.fig); end
        V=[];
    case 'create'
        showScenery=true;
        if ~isempty(varargin), showScenery=logical(varargin{1}); end
        if ~isempty(V) && isfield(V,'fig') && isgraphics(V.fig), delete(V.fig);end
        V=[];
        try
            dataPath=fullfile(fileparts(mfilename('fullpath')),'assets','f1_v10_visual_assets.mat');
            assert(isfile(dataPath),'V11 assets MAT missing: %s',dataPath);
            A=load(dataPath);
            h=figure('Name','F1 V11 LIVE SIMULATOR | MATLAB graphics, Simulink-driven', ...
                'Color',[.07 .10 .15], 'Renderer','opengl', ...
                'Position',[70 70 1500 840], 'NumberTitle','off', ...
                'WindowKeyPressFcn',@(src,evt)keyEvent(src,evt,true), ...
                'WindowKeyReleaseFcn',@(src,evt)keyEvent(src,evt,false));
            ax=axes('Parent',h,'Position',[.01 .03 .79 .94], ...
                'Color',[.68 .80 .89]);
            hold(ax,'on');axis(ax,'equal');axis(ax,'vis3d');
            set(ax,'Projection','perspective','Visible','off', ...
                'Clipping','off','Color',[.68 .80 .89]);
            % Extra-wide low-cost ground plane. All objects are visual only.
            Vground=[-700 -1750 -.14;850 -1750 -.14;850 220 -.14;-700 220 -.14];
            patch('Parent',ax,'Faces',[1 2 3 4],'Vertices',Vground, ...
                'FaceColor',[.27 .40 .27],'EdgeColor','none');
            for i=1:numel(A.roadParts)
                addPart(ax,A.roadParts{i});
            end
            if showScenery
                for i=1:numel(A.sceneParts)
                    addPart(ax,A.sceneParts{i});
                end
            end
            path=double(A.centerlineXY);
            plot3(ax,path(:,1),path(:,2),.031*ones(size(path,1),1), ...
                'Color',[.83 .83 .66],'LineWidth',.3);
            T=hgtransform('Parent',ax);
            for i=1:numel(A.bodyParts)
                addPart(T,A.bodyParts{i});
            end
            WT=gobjects(4,1);
            for w=1:4
                WT(w)=hgtransform('Parent',T);
                for i=1:numel(A.wheelParts)
                    addPart(WT(w),A.wheelParts{i});
                end
            end
            light('Parent',ax,'Position',[100 -30 250],'Style','infinite');
            camup(ax,[0 0 1]);camproj(ax,'perspective');
            axis(ax,[-700 850 -1750 220 -2 120]);
            % Side panel: standard MATLAB controls, no special toolbox.
            P=uipanel('Parent',h,'Units','normalized','Position',[.81 .02 .18 .96], ...
                'Title','F1 V11 LIVE CONTROL','FontSize',12, 'FontWeight','bold', ...
                'BackgroundColor',[.11 .14 .19],'ForegroundColor',[1 1 1]);
            hud=uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .74 .88 .19], ...
                'ForegroundColor',[.92 .96 1],'BackgroundColor',[.11 .14 .19], ...
                'FontName','Consolas','FontSize',11, 'HorizontalAlignment','left', ...
                'String','READY | Press Run in Simulink');
            mode=uicontrol(P,'Style','togglebutton','Units','normalized', ...
                'Position',[.06 .66 .88 .06],'String','AUTOPILOT: ON', ...
                'Value',1,'FontSize',11,'Callback',@toggleMode);
            uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .59 .88 .035], 'String','CAMERA', ...
                'ForegroundColor','w','BackgroundColor',[.11 .14 .19]);
            cam=uicontrol(P,'Style','popupmenu','Units','normalized', ...
                'Position',[.06 .55 .88 .05],'String',{'Chase','Cockpit','Top','Trackside'}, ...
                'Value',1,'Callback',@cameraChanged);
            throttle=uicontrol(P,'Style','slider','Units','normalized', ...
                'Position',[.08 .43 .84 .035],'Min',0,'Max',1,'Value',0, ...
                'Callback',@(src,~)sliderChanged(src,'throttle'));
            brake=uicontrol(P,'Style','slider','Units','normalized', ...
                'Position',[.08 .32 .84 .035],'Min',0,'Max',1,'Value',0, ...
                'Callback',@(src,~)sliderChanged(src,'brake'));
            steer=uicontrol(P,'Style','slider','Units','normalized', ...
                'Position',[.08 .21 .84 .035],'Min',-1,'Max',1,'Value',0, ...
                'Callback',@(src,~)sliderChanged(src,'steer'));
            uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .47 .88 .04],'String','THROTTLE', ...
                'ForegroundColor','w','BackgroundColor',[.11 .14 .19]);
            uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .36 .88 .04],'String','BRAKE', ...
                'ForegroundColor','w','BackgroundColor',[.11 .14 .19]);
            uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .25 .88 .04],'String','STEERING', ...
                'ForegroundColor','w','BackgroundColor',[.11 .14 .19]);
            uicontrol(P,'Style','text','Units','normalized', ...
                'Position',[.06 .045 .88 .14], ...
                'String',sprintf(['KEYS: A auto/manual\nUP gas  DOWN brake\nLEFT/RIGHT steer\nC camera  SPACE brake\nStop/pause via Simulink']), ...
                'HorizontalAlignment','left','ForegroundColor',[.81 .86 .93], ...
                'BackgroundColor',[.11 .14 .19], 'FontSize',9);
            control=struct('manual',false,'throttle',0,'brake',0,'steer',0);
            setappdata(0,'F1_V11_CONTROL',control);
            V=struct('fig',h,'ax',ax,'car',T,'wheels',WT, ...
                'hud',hud,'cam',cam,'mode',mode,'throttle',throttle, ...
                'brake',brake,'steer',steer, 'wheelAngle',zeros(4,1), ...
                'previousTime',nan,'path',path);
            drawnow;
            if nargout>0, varargout{1}=h; end
        catch ME
            if exist('h','var') && isgraphics(h),delete(h);end
            V=[];
            rethrow(ME);
        end
    case 'update'
        if isempty(V) || ~isfield(V,'fig') || ~isgraphics(V.fig), return;end
        t=double(varargin{1}); x=double(varargin{2}(:)); u=double(varargin{3}(:));
        if numel(x)~=14 || numel(u)~=3 || ~all(isfinite(x)),return;end
        if ~isfinite(V.previousTime) || t<V.previousTime
            dt=0;V.wheelAngle=zeros(4,1);
        else
            dt=max(0,min(.25,t-V.previousTime));
        end
        V.previousTime=t;
        V.wheelAngle=V.wheelAngle+dt*x(11:14);
        yaw=x(3);roll=x(7);pitch=x(9);
        R=rotZ(yaw)*rotY(pitch)*rotX(roll);
        cg=[x(1);x(2);.33];cg=cg-R*[0;0;.33];
        V.car.Matrix=[R cg;0 0 0 1];
        wh=[1.52 .80 .355;1.52 -.80 .355;-1.88 .78 .355;-1.88 -.78 .355];
        for w=1:4
            z=0;if w<3,z=u(3);end
            V.wheels(w).Matrix=translate(wh(w,:))* ...
                [rotZ(z)*rotY(-mod(V.wheelAngle(w),2*pi)) zeros(3,1);0 0 0 1];
        end
        csel=get(V.cam,'Value');d=[cos(yaw);sin(yaw)];n=[-sin(yaw);cos(yaw)];
        pos=x(1:2);
        switch csel
            case 1 % chase
                eyePos=[pos-15*d+4*n;5.5]; look=[pos+9*d;1];angle=51;
            case 2 % near-onboard / simulated bonnet cam
                eyePos=[pos+.5*d;1.15];look=[pos+28*d;1.4];angle=68;
            case 3 % top
                eyePos=[pos;95];look=[pos;0];angle=43;
            otherwise % TV
                eyePos=[pos+35*d+24*n;17];look=[pos;1];angle=42;
        end
        campos(V.ax,eyePos.');camtarget(V.ax,look.');camva(V.ax,angle);
        v=3.6*hypot(x(4),x(5));
        pc=V.path;
        dist=sqrt(min(sum((pc-pos.').^2,2)));
        c=getappdata(0,'F1_V11_CONTROL');
        modeText='AUTO';if isstruct(c) && c.manual, modeText='MANUAL';end
        set(V.hud,'String',sprintf('SIM  %6.1f s\nSPEED %5.1f km/h\nTRACK %5.1f m*\nMODE  %s\nTHR   %4.0f %%\nBRK   %4.0f %%\nSTEER %5.1f deg', ...
                t,v,dist,modeText,100*u(1),100*u(2),u(3)*180/pi));
        % Standard graphics event processing: enables keyboard/sliders while Simulink runs.
        drawnow limitrate;
    otherwise
        error('F1V11:ViewerAction','Unknown action: %s',char(action));
end
end
function addPart(parent,p)
patch('Parent',parent,'Faces',double(p.faces),'Vertices',double(p.vertices), ...
    'FaceColor',double(p.color(:).'),'EdgeColor','none', ...
    'FaceLighting','flat','AmbientStrength',.85,'DiffuseStrength',.45);
end
function R=rotX(a), R=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];end
function R=rotY(a), R=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];end
function R=rotZ(a), R=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];end
function M=translate(v), M=eye(4);M(1:3,4)=v(:);end
function toggleMode(src,~)
 c=controlState();c.manual=(get(src,'Value')==0);
 set(src,'String',sprintf('AUTOPILOT: %s',onOff(~c.manual)));
 setappdata(0,'F1_V11_CONTROL',c);
end
function cameraChanged(~,~)
 % Figure keeps the selected popup value. No engine changes necessary.
end
function sliderChanged(src,which)
 c=controlState();c.(which)=get(src,'Value');
 setappdata(0,'F1_V11_CONTROL',c);
end
function keyEvent(h,ev,isDown)
 c=controlState();
 switch lower(ev.Key)
   case 'a'
     if isDown
         c.manual=~c.manual;
         M=findobj(h,'Style','togglebutton');
         if ~isempty(M)
           set(M(1),'Value',double(~c.manual), ...
               'String',sprintf('AUTOPILOT: %s',onOff(~c.manual)));
         end
     end
   case 'c'
     if isDown
         M=findobj(h,'Style','popupmenu');
         if ~isempty(M),set(M(1),'Value',mod(get(M(1),'Value'),4)+1);end
     end
   case 'uparrow'
     c.throttle=double(isDown);
   case {'downarrow','space'}
     c.brake=double(isDown);
   case 'leftarrow'
     c.steer=double(isDown)*.7;
   case 'rightarrow'
     c.steer=-double(isDown)*.7;
 end
 setappdata(0,'F1_V11_CONTROL',c);
end
function c=controlState()
 if isappdata(0,'F1_V11_CONTROL')
     c=getappdata(0,'F1_V11_CONTROL');
 else
     c=struct('manual',false,'throttle',0,'brake',0,'steer',0);
 end
end
function s=onOff(tf)
 s='OFF';if tf,s='ON';end
end
