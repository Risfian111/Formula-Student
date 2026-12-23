function result=fs_viewer(cmd,varargin)
% FS01 GP. Direct, read-only visualisation of this session's vehicle signals.
% Closed figures stay closed throughout the current run.
persistent L
result=[];
switch cmd
    case 'arm'
        if ~isempty(L) && isgraphics(L.fig),delete(L.fig);end
        cfg=varargin{3};
        L=struct('fig',gobjects(1),'last',NaN,'lastXYZ',zeros(1,3),'z0',0, ...
            'distance',0,'speed',zeros(1,4),'spin',zeros(1,4),'drawing',false, ...
            'frames',0,'samples',0,'mode','off','error','','lastDraw',-Inf);
        if ~cfg.live || ~usejava('awt'),return;end
        try
            L.interval=1/max(1,min(20,cfg.refresh_Hz));
            L.fig=gp_window(varargin{1},varargin{2},'SIMSCAPE  /  LIVE',cfg,[]);
            L.mode='live';L.drawing=true;
        catch e
            L.error=e.message;L.mode='graphics error';
            warning('FS01:Window','Visualisation unavailable. %s',e.message);
        end
    case 'sample'
        if isempty(L) || ~L.drawing,return;end
        if ~isgraphics(L.fig),L.drawing=false;L.mode='closed';return;end
        t=varargin{1};a=varargin{2};L.samples=L.samples+1;
        if numel(a)~=35 || any(~isfinite(a)),L.error='Invalid sample';return;end
        q=fs_live_row(a(:).');
        if ~isfinite(L.last) || t<L.last
            L.z0=q(3);L.spin=zeros(1,4);L.distance=0;L.lastDraw=-Inf;
        elseif t>L.last
            L.distance=L.distance+norm(q(1:2)-L.lastXYZ(1:2));
            L.spin=L.spin+.5*(q(7:10)+L.speed)*(t-L.last);
        end
        L.last=t;L.speed=q(7:10);L.lastXYZ=q(1:3);
        L.q=q;
        if t-L.lastDraw < L.interval-1e-7,return;end
        try
            gp_frame(L.fig,q,L.spin,t,L.distance,L.z0);
            L.lastDraw=t;L.frames=L.frames+1;
            drawnow limitrate
        catch e
            L.error=e.message;L.mode='graphics error';L.drawing=false;
            warning('FS01:Frame','Viewer paused. Simulation continues. %s',e.message);
        end
    case 'finish'
        if isempty(L),return;end
        L.drawing=false;
        if isgraphics(L.fig)
            try
                if isfield(L,'q'),gp_frame(L.fig,L.q,L.spin,L.last,L.distance,L.z0);end
                u=getappdata(L.fig,'ui');
                set(u.mode,'String','SIMSCAPE  /  LAST FRAME');
                figure(L.fig);drawnow
            catch e
                L.error=e.message;
            end
        end
        result=struct('mode',L.mode,'samples',L.samples,'frames',L.frames,'issue',L.error);
        fprintf('[GP] %d live frames from %d samples. %s\n',L.frames,L.samples,L.error);
        if ~L.frames && ~strcmp(L.mode,'off')
            warning('FS01:NoView','No live frames. Use START_FS(''REPLAY'') with the CSV.');
        end
    case 'play'
        lap=varargin{2};h=gp_window(varargin{1},lap.id,lap.kind,varargin{3},lap);
        result=struct('figure',h,'file',lap.file,'seconds',lap.time(end),'samples',numel(lap.time));
    otherwise
        error('Unknown viewer action');
end
end
