function varargout=f1_hybrid_bridge(action,varargin)
% F1_HYBRID_BRIDGE maps sm_car's measured multibody outputs to V12 viewer.
% No feedback, no alterations to physical vehicle dynamics.
% Action: 'create', 'update', 'reset', 'status', 'close'.
persistent S
if nargin<1, action='status'; end
switch lower(char(action))
    case 'status'
        if isempty(S)
            varargout{1}=struct('ready',false,'reason','Not initialized');
        else
            varargout{1}=S;
        end
    case 'reset'
        S=[];
    case 'close'
        try, f1_v11_viewer('close'); catch, end
        S=[];
    case 'create'
        if isempty(S)
            S=initialize(false);
        end
        if ~isViewerAlive()
            if exist('f1_v11_viewer','file')~=2
                S=initialize(true);
            end
            h=f1_v11_viewer('create',logical(S.config.scenery));
            set(h,'Name','F1 HYBRID V13 | SIMSCAPE MULTIBODY PHYSICS + V12 RACING WORLD');
            % V11 manual keyboard/slider controls DO NOT act on Multibody physics.
            % Disable the controls to prevent giving a false impression.
            controls=findall(h,'Type','uicontrol');
            for k=1:numel(controls)
                typ=get(controls(k),'Style');
                if any(strcmpi(typ,{'slider','togglebutton'}))
                    set(controls(k),'Enable','off');
                end
            end
            S.fig=h;
        end
    case 'update'
        if isempty(S), S=initialize(false); end
        if numel(varargin)~=6
            error('F1Hybrid:BadArgs','Expected (time,xyz,rpy,wheelRates,camber,steer).');
        end
        t=double(varargin{1}); xyz=double(varargin{2}(:));
        rpy=double(varargin{3}(:)); wheels=double(varargin{4}(:));
        camber=double(varargin{5}(:));
        steer=double(varargin{6});
        if numel(xyz)~=3 || numel(rpy)~=3 || numel(wheels)~=4 || numel(camber)~=4 || ~isscalar(steer) || ...
                ~all(isfinite([t;xyz;rpy;wheels;camber;steer]))
            return;
        end
        if ~isViewerAlive(), f1_hybrid_bridge('create'); end
        if t < S.prevTime || ~isfinite(S.prevTime)
            S.prevTime=nan; S.prevXYZ=nan(3,1); S.speed=0;
            S.firstXYZ=xyz; S.firstYaw=rpy(3);
        end
        cfg=S.config;
        % If needed, align first Simscape pose with start of Hockenheim V12.
        pos=xyz;
        yaw=rpy(3);
        if strcmpi(cfg.alignment,'start')
            dx=xyz(1:2)-S.firstXYZ(1:2);
            a= -S.firstYaw;
            v=[cos(a) -sin(a); sin(a) cos(a)]*dx;
            pos(1:2)=cfg.startXY(:)+v;
            yaw=wrapAngle(yaw-S.firstYaw);
        end
        if isfinite(S.prevTime) && t>S.prevTime
            dt=t-S.prevTime;
            if dt>1e-5
                dp=(pos-S.prevXYZ)/dt;
                S.speed=hypot(dp(1),dp(2));
            end
        end
        if ~isfinite(S.prevTime), S.speed=0; end
        S.prevTime=t;S.prevXYZ=pos;
        switch lower(cfg.wheelRateUnit)
            case 'rpm',  wheelRadS=wheels*(2*pi/60);
            case 'rps',  wheelRadS=wheels*2*pi;
            case 'rad/s',wheelRadS=wheels;
            otherwise,error('F1Hybrid:BadUnit','Unsupported wheel rate unit.');
        end
        % V12 viewer expects a 14-state vector, but the pose and wheel rates
        % are all measured by Simscape, NOT computed by the V9 14-state ODE.
        x=zeros(14,1);
        x(1:2)=pos(1:2);
        x(3)=yaw; x(4)=S.speed; x(7)=rpy(1); x(9)=rpy(2);
        x(11:14)=wheelRadS;
        % Approximate tire steer from steering wheel angle (visual only).
        u=[0;0;steer/max(cfg.steeringRatio,1)];
        f1_v11_viewer('update',t,x,u);
        % Supplement V12 viewer with measured chassis heave and camber.
        applyMeasuredHeaveCamber(S.fig,xyz(3)-S.firstXYZ(3),camber);
        % Mark the source explicitly; HUD strings may be multiline arrays.
        % V13.3: use a scalar-safe predicate, including after HUD has
        % already been relabeled to 'MULTIBODY LIVE'.
        if isgraphics(S.fig)
            objs=findall(S.fig,'Type','uicontrol','Style','text');
            for k=1:numel(objs)
                str=get(objs(k),'String');
                if f1_hybrid_hud_matches(str)
                    set(objs(k),'String',sprintf(['MULTIBODY LIVE  %6.1f s\nSPEED (pos) %5.1f km/h\n' ...
                        'WORLD XYZ: %.1f %.1f %.1f m\nROLL  %6.2f deg\nPITCH %6.2f deg\n' ...
                        'YAW   %6.2f deg\nV12 circuit / visual only\nControl via sm_car Driver'], ...
                        t,3.6*S.speed,xyz(1),xyz(2),xyz(3),rpy(1)*180/pi,rpy(2)*180/pi,yaw*180/pi));
                    break;
                end
            end
        end
    otherwise
        error('F1Hybrid:UnknownAction','Unknown action %s',char(action));
end
end

function S=initialize(forceAddpath)
if nargin<1, forceAddpath=false; end
root=fileparts(mfilename('fullpath'));
cfgfile=fullfile(root,'F1_HYBRID_CONFIG.mat');
assert(isfile(cfgfile),'F1Hybrid:ConfigMissing', ...
  'F1_HYBRID_CONFIG.mat not found. Run INSTALL_F1_HYBRID_R2025b first.');
tmp=load(cfgfile,'cfg');cfg=tmp.cfg;
cfg.v9Root=fullfile(fileparts(fileparts(root)),'F1','Viewer');
cfg.smCarRoot=root;
phase3=fullfile(cfg.v9Root,'10_Phase3');
assert(isfile(fullfile(phase3,'f1_v11_viewer.m')),'F1Hybrid:V12Missing', ...
    'Missing V12 viewer in: %s',phase3);
if forceAddpath || exist('f1_v11_viewer','file')~=2 || ...
        ~strcmpi(which('f1_v11_viewer'),fullfile(phase3,'f1_v11_viewer.m'))
    addpath(phase3,'-begin'); rehash;
end
S=struct('config',cfg,'fig',[],'firstXYZ',nan(3,1),'firstYaw',0, ...
    'prevTime',nan,'prevXYZ',nan(3,1),'speed',0);
end
function ok=isViewerAlive()
try
    ok=exist('f1_v11_viewer','file')==2 && logical(f1_v11_viewer('exists'));
catch
    ok=false;
end
end
function a=wrapAngle(a)
a=atan2(sin(a),cos(a));
end

function applyMeasuredHeaveCamber(fig,relativeHeave,camber)
% Actual dynamics come from Simscape; graphical offsets only here.
if isempty(fig) || ~isgraphics(fig), return; end
transforms=findall(fig,'Type','hgtransform');
car=[];
for k=1:numel(transforms)
    p=get(transforms(k),'Parent');
    if isgraphics(p,'axes')
        car=transforms(k); break;
    end
end
if isempty(car), return; end
M=get(car,'Matrix');
M(3,4)=M(3,4)+relativeHeave;
set(car,'Matrix',M);
% Wheel transforms attached to vehicle coordinate system; map by XY offset.
children=get(car,'Children');
expected=[1.52 .80;1.52 -.80;-1.88 .78;-1.88 -.78];
for j=1:numel(children)
    if ~isgraphics(children(j),'hgtransform'), continue; end
    C=get(children(j),'Matrix');
    [~,w]=min(sum((expected-C(1:2,4).').^2,2));
    cc=camber(w);
    if isfinite(cc) && abs(cc)<pi/2
        R=[1 0 0;0 cos(cc) -sin(cc);0 sin(cc) cos(cc)];
        C(1:3,1:3)=R*C(1:3,1:3);
        set(children(j),'Matrix',C);
    end
end
end
