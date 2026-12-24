function result=F1_V14J_build(projectRoot)
% F1_V14J_BUILD - Non-destructive experiment derived from VERIFIED V14I.
% Replace near-vertical internal force with EXACT +World-Z External Force;
% add Transform Sensor for direct 3D relative frame position (or at least Z).
% MATLAB R2025b. No existing .slx is saved or modified.
if nargin<1,projectRoot=[];end
root=f1_v14f_project_root(projectRoot);
res=fullfile(root,'04_Results');
sourceModel='F1_V14I_FL_CoiloverSensor';
mdl='F1_V14J_FL_ExactWorldZ';
src=fullfile(res,[sourceModel '.slx']);
dst=fullfile(res,[mdl '.slx']);
assert(isfile(src),'V14I source not found: %s',src);
assert(~bdIsLoaded(sourceModel) && ~bdIsLoaded(mdl), ...
    'Close both V14I and V14J before rebuilding. Save any edits first.');
if isfile(dst)
    bak=fullfile(res,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(dst,bak);assert(ok,'Cannot back up V14J: %s',msg);
    fprintf('[V14J] Previous model backup: %s\n',bak);
end
[ok,msg]=copyfile(src,dst,'f');assert(ok,'Cannot copy V14I: %s',msg);
load_system('sm_lib');load_system('nesl_utility');
load_system(dst);
try
    wc=[mdl '/Wheel_Center_Frame'];
    ch=[mdl '/Fixed_Chassis'];
    old={'V14G_Wheel_Centre_Load','V14G_Fixed_Load_Anchor', ...
         'V14G_Upward_Force_Command','V14G_Newton_Converter'};
    for i=1:numel(old)
        b=[mdl '/' old{i}];
        if getSimulinkBlockHandle(b)>0,delete_block(b);end
    end
    % External force, applied to the Wheel_Center_Frame origin.
    force=[mdl '/V14J_Exact_WorldZ_Force'];
    add_block('sm_lib/Forces and Torques/External Force and Torque',force, ...
        'Position',[1460 1820 1650 1910]);
    dp=get_param(force,'DialogParameters'); fn=fieldnames(dp);
    cand=fn(contains(lower(string(fn)),'force') & ...
        contains(lower(string(fn)),'resolution') & ...
        contains(lower(string(fn)),'frame'));
    if numel(cand)~=1
        cand=fn(contains(lower(string(fn)),'force') & ...
            contains(lower(string(fn)),'resolution'));
    end
    assert(numel(cand)==1, ['Unable to locate Force Resolution Frame mask field. ' ...
        'Run F1_V14J_diagnostics and send its output. Available: %s'],strjoin(fn,', '));
    set_param(force,cand{1},'World');
    assert(strcmpi(strtrim(get_param(force,cand{1})),'World'), ...
        'World force resolution could not be confirmed.');
    mode=enableForcePort(force); % returns 'Z' or 'Vector'
    connectFrame(wc,'RConn',force,'LConn'); % F port of External Force block

    srcF=[mdl '/V14J_WorldZ_Force_Command'];
    convF=[mdl '/V14J_Force_SimulinkPS'];
    add_block('simulink/Sources/From Workspace',srcF, ...
        'VariableName','F1_V14J_force_cmd','Position',[920 1760 1100 1800]);
    add_block('nesl_utility/Simulink-PS Converter',convF, ...
        'Unit','N','Position',[1190 1760 1350 1800]);
    add_line(mdl,'V14J_WorldZ_Force_Command/1','V14J_Force_SimulinkPS/1', ...
        'autorouting','on');
    fPorts=string({simscape.connectionPortProperties(force).Name});
    cPorts=string({simscape.connectionPortProperties(convF).Name});
    assert(nnz(contains(lower(cPorts),'output'))==1,'Converter output port ambiguous.');
    if strcmp(mode,'Z')
        idx=find(startsWith(lower(fPorts),'fz'),1);
    else
        idx=find(strcmpi(fPorts,'f') | strcmpi(fPorts,'f_in'),1);
    end
    assert(~isempty(idx),'Force physical signal input missing.');
    simscape.addConnection(convF,char(cPorts(contains(lower(cPorts),'output'))), ...
        force,char(fPorts(idx)));

    % Direct wheel position sensing relative to fixed, world-aligned chassis.
    % This frame is world aligned in the validated V14D rig. Only differences
    % between 0N and loaded readings are used in rate calculations.
    sensor=[mdl '/V14J_Wheel_Transform_Sensor'];
    add_block('sm_lib/Frames and Transforms/Transform Sensor',sensor, ...
        'Position',[1530 2040 1740 2120]);
    sensorMode=enableTranslationPort(sensor); % prefer vector p; else scalar z
    connectFrame(ch,'RConn',sensor,'LConn'); % base B
    connectFrame(wc,'RConn',sensor,'RConn'); % follower F
    convX=[mdl '/V14J_Position_PS_Simulink'];
    sink=[mdl '/V14J_Wheel_Position_Log'];
    add_block('nesl_utility/PS-Simulink Converter',convX, ...
        'Unit','m','Position',[1810 2040 1960 2080]);
    add_block('simulink/Sinks/To Workspace',sink, ...
        'VariableName','F1_V14J_wheel_position_m','SaveFormat','Timeseries', ...
        'Position',[2050 2040 2220 2080]);
    sPorts=string({simscape.connectionPortProperties(sensor).Name});
    xPorts=string({simscape.connectionPortProperties(convX).Name});
    idx=find(strcmpi(sPorts,sensorMode) | strcmpi(sPorts,[sensorMode '_out']),1);
    assert(~isempty(idx),'Transform Sensor %s port missing.',sensorMode);
    idxInput=find(strcmpi(xPorts,'input'),1);
    assert(~isempty(idxInput),'PS-Simulink Converter input not identified.');
    simscape.addConnection(sensor,char(sPorts(idx)),convX,char(xPorts(idxInput)));
    add_line(mdl,'V14J_Position_PS_Simulink/1','V14J_Wheel_Position_Log/1', ...
        'autorouting','on');

    [t,~,upward]=f1_v14h_force_profile(0);
    if strcmp(mode,'Z')
        fcmd=upward;
    else
        fcmd=[zeros(size(t)),zeros(size(t)),upward];
    end
    assignin('base','F1_V14J_force_cmd',timeseries(fcmd,t));
    set_param(mdl,'SolverType','Variable-step','Solver','ode15s','StopTime','3');
    set_param(mdl,'Description',['V14J: Source V14I with direct coilover force sensing, ' ...
        'EXACT world Z external force on wheel-centre frame and direct Transform Sensor. ' ...
        'Fixed world-aligned chassis. No tire contact or calibrated preload.']);
    save_system(mdl,dst);
    fprintf('[V14J] Force resolution: %s = World; signal: %s\n',cand{1},mode);
    fprintf('[V14J] Transform Sensor signal: %s (position measured directly)\n',sensorMode);
    fprintf('[V14J] BUILT: %s\n',dst);
    fprintf('[V14J] NEXT: report = F1_V14J_run;\n');
    result=struct('model',mdl,'modelFile',dst,'forceMode',mode, ...
        'sensorMode',sensorMode,'sourcePreserved',true, ...
        'solverVerified',false);
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14J] Build unsuccessful: %s\n',ME.message);
    fprintf(2,'[SAFE] Source V14I and earlier models unchanged.\n');
    rethrow(ME);
end
    function connectFrame(a,ap,b,bp)
        pa=get_param(a,'PortHandles'); pb=get_param(b,'PortHandles');
        assert(isfield(pa,ap) && ~isempty(pa.(ap)),'Missing %s on %s',ap,a);
        assert(isfield(pb,bp) && ~isempty(pb.(bp)),'Missing %s on %s',bp,b);
        add_line(mdl,pa.(ap)(1),pb.(bp)(1),'autorouting','on');
    end
end

function mode=enableForcePort(block)
% Prefer scalar fz; fall back to vector f. Do not guess undocumented mask IDs.
fields=fieldnames(get_param(block,'DialogParameters'));
props=simscape.connectionPortProperties(block);
names=string({props.Name});
if any(startsWith(lower(names),'fz')),mode='Z';return;end
if any(strcmpi(names,'f') | strcmpi(names,'f_in')),mode='Vector';return;end
candidates=fields(contains(lower(string(fields)),'force') & ...
    ~contains(lower(string(fields)),'resolution') & ...
    ~contains(lower(string(fields)),'unit') & ...
    ~contains(lower(string(fields)),'torque'));
choices={'Force (Z)','Force Z','Z','on','Input','Provided by Input', ...
    'Force','XYZ'};
for i=1:numel(candidates)
    field=candidates{i};
    for j=1:numel(choices)
        try
            set_param(block,field,choices{j});
            names=string({simscape.connectionPortProperties(block).Name});
            if any(startsWith(lower(names),'fz'))
                fprintf('[V14J] Set %s = %s (fz port enabled)\n',field,choices{j});
                mode='Z';return;
            end
        catch
        end
    end
end
% One more targeted attempt for vector force if there is no Z-mode.
for i=1:numel(candidates)
    for j=1:numel(choices)
        try
            set_param(block,candidates{i},choices{j});
            names=string({simscape.connectionPortProperties(block).Name});
            if any(strcmpi(names,'f') | strcmpi(names,'f_in'))
                fprintf('[V14J] Set %s = %s (f vector enabled)\n', ...
                    candidates{i},choices{j});
                mode='Vector';return;
            end
        catch
        end
    end
end
fprintf(2,'[V14J] Force mask fields: %s\n',strjoin(fields,', '));
fprintf(2,'[V14J] Force ports: %s\n',strjoin(cellstr(names),', '));
error('F1V14J:ForcePort','Could not enable fz or f. Send F1_V14J_diagnostics output.');
end

function mode=enableTranslationPort(block)
% Prefer p = XYZ world-relative position, else z = direct vertical position.
fields=fieldnames(get_param(block,'DialogParameters'));
names=string({simscape.connectionPortProperties(block).Name});
if any(strcmpi(names,'p') | strcmpi(names,'p_out')),mode='p';return;end
choicesXYZ={'XYZ','on','Translation','Position'};
choicesZ={'on','Z','XYZ','true'};
% For XYZ, prioritize exact Translation or TranslationXYZ mask field.
tr=fields(contains(lower(string(fields)),'translation') & ...
    ~contains(lower(string(fields)),'velocity') & ...
    ~contains(lower(string(fields)),'acceleration'));
score=zeros(size(tr));
for i=1:numel(tr)
    n=lower(tr{i});
    score(i)=100*strcmp(n,'translation')+80*contains(n,'xyz')+ ...
        30*contains(n,'position');
end
[~,order]=sort(score,'descend');tr=tr(order);
for i=1:numel(tr)
    for j=1:numel(choicesXYZ)
        try
            set_param(block,tr{i},choicesXYZ{j});
            names=string({simscape.connectionPortProperties(block).Name});
            if any(strcmpi(names,'p') | strcmpi(names,'p_out'))
                fprintf('[V14J] Set sensor %s=%s (XYZ vector)\n',tr{i},choicesXYZ{j});
                mode='p';return;
            end
        catch
        end
    end
end
% Then look for Z-specific checkbox fields.
tr=fields(contains(lower(string(fields)),'translation') & ...
    ~contains(lower(string(fields)),'velocity') & ...
    ~contains(lower(string(fields)),'acceleration'));
score=zeros(size(tr));
for i=1:numel(tr)
    n=lower(tr{i});score(i)=100*endsWith(n,'z')+50*contains(n,'z');
end
[~,order]=sort(score,'descend');tr=tr(order);
for i=1:numel(tr)
    for j=1:numel(choicesZ)
        try
            set_param(block,tr{i},choicesZ{j});
            names=string({simscape.connectionPortProperties(block).Name});
            if any(strcmpi(names,'z') | strcmpi(names,'z_out'))
                fprintf('[V14J] Set sensor %s=%s (direct Z)\n',tr{i},choicesZ{j});
                mode='z';return;
            end
        catch
        end
    end
end
fprintf(2,'[V14J] Transform Sensor mask fields: %s\n',strjoin(fields,', '));
fprintf(2,'[V14J] Transform Sensor ports: %s\n',strjoin(cellstr(names),', '));
error('F1V14J:TransformPort', ...
    'Could not enable Transform Sensor position. Send F1_V14J_diagnostics output.');
end
