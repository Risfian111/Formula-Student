function out=fs6_session(action,b)
% V6.0 for R2025b. Install with the matching fs6_build.m.
persistent state
out=[];
if strcmp(action,'last')
    if ~isempty(state),out=state.folder;end
    return
end
mdl=get_param(bdroot(b.BlockHandle),'Name');
switch action
    case 'open'
        % Use the running S-function block, including after a manual Run.
        % Block handles remain valid if the controller is renamed.
        opt=get_param(b.BlockHandle,'UserData');
        required={'v','backend','scenario','py','p','car'};
        assert(isstruct(opt) && isscalar(opt) && all(isfield(opt,required)) && ...
            isstruct(opt.p) && isscalar(opt.p) && all(isfield(opt.p,{'drivers','settings'})), ...
            'FS6:MissingConfig', ...
            'Missing controller configuration. Install both V6.0 files and rebuild with START_V6.');
        assert(isfolder(opt.v) && isfile(fullfile(opt.v,'core','race6.py')), ...
            'FS6:ProjectMoved','Rebuild from START_V6 in the current FormulaLab folder.');
        assert(isfile(opt.py),'FS6:PythonMoved', ...
            'Python executable not found. Run START_V6(''CHECK'') and rebuild with START_V6.');
        if ~isempty(state) && state.open
            assert(strcmp(mdl,state.model) || ~bdIsLoaded(state.model) || ...
                strcmp(get_param(state.model,'SimulationStatus'),'stopped'),'Another V6 race is active.');
            fs6_exec('end',state.pipe);
            state.open=false;
        end
        folder=fullfile(fileparts(opt.v),'results',['FS6_' opt.backend '_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
        assert(~isfolder(folder));mkdir(folder);
        src='Simscape Multibody / 8 chassis';
        if strcmp(opt.backend,'SL'),src='Simulink / discrete planar';end
        if strcmp(opt.backend,'LITE'),src='Simscape Multibody / fixed wheel graphics';end
        args={opt.py,'-B','-u',fullfile(opt.v,'core','race6.py'),'pipe',folder,opt.scenario,'--source',src};
        state=struct('open',false,'folder',folder,'model',mdl,'tick',-1,'cmd',zeros(105,1),'view',[],'opt',opt);
        state.pipe=fs6_exec('spawn',args,opt.v,fullfile(folder,'worker.log'));state.open=true;
        try
            line=fs6_exec('receive',state.pipe);
            assert(strcmp(line,'READY 6 48 104'),'Unexpected worker handshake.');
            % Protect fixed grid offsets, masses and profiles against stale models.
            snap=jsondecode(fileread(fullfile(folder,'configuration.json')));
            assert(isequaln(snap.drivers,opt.p.drivers) && isequaln(snap.settings,opt.p.settings) && ...
                isequaln(snap.fs01,opt.car),'Configuration changed. Build a fresh model with START_V6.');
        catch ME
            fs6_exec('end',state.pipe);state.open=false;rethrow(ME);
        end
        fprintf('[V6] Live %s | %s\n',src,folder);
        if opt.p.settings.dashboard_Hz>0
            try
                state.view=fs6_dash('open',opt,[],[]);
            catch ME
                warning('FS6:Graphics','Dashboard skipped. Logging active. %s',ME.message);
            end
        end
    case 'step'
        k=round(double(b.CurrentTime)/.02);
        assert(~isempty(state) && state.open && strcmp(mdl,state.model),'Worker unavailable.');
        if k==state.tick || state.cmd(end)>0,out=state.cmd;return;end
        assert(k==state.tick+1,'Controller missed a sample. Run in normal simulation mode.');
        x=double(b.InputPort(1).Data(:));
        assert(numel(x)==48 && all(isfinite(x)),'Invalid chassis feedback.');
        try
            line=[num2str(k) sprintf(' %.17g',x)];
        state.pipe.tx.println(java.lang.String(line));
        packet=sscanf(fs6_exec('receive',state.pipe),'%f');
        assert(ismember(numel(packet),[106 604]) && packet(1)==k && all(isfinite(packet)), ...
            'Invalid reply at step %d. See worker.log.',k);
        catch ME
            fs6_exec('end',state.pipe);state.open=false;rethrow(ME)
        end
        state.tick=k;state.cmd=[packet(3:106);packet(2)];out=state.cmd;
        if numel(packet)>106 && ~isempty(state.view)
            try
                state.view=fs6_dash('frame',state.view,reshape(packet(107:594),61,8).',packet(595:604));
            catch ME
                state.view=[];warning('FS6:Graphics','Dashboard paused. %s',ME.message);
            end
        end
    case 'close'
        if isempty(state) || ~state.open || ~strcmp(mdl,state.model),return;end
        fs6_exec('end',state.pipe);state.open=false;
        if ~isempty(state.view) && isgraphics(state.view.h)
            set(state.view.h,'Name','FormulaLab V6  /  Last recorded frame');
        end
        fprintf('[V6] Output %s\n',state.folder);
end
end
