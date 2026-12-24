function info = F1_V14R2C_build(root)
% F1 V14R2C rev3: exact-case physical FORCE port fix, safe force-driven experiment.
% Source: existing V14R2B .slx (READ ONLY). MATLAB R2025b target.
% Uses feedback on measured chassis-to-rack Y displacement (m):
%    f = sat(Kp*(target_y - measured_y) - Kd*d(measured_y)/dt).
% Force is in newtons; motion is COMPUTED by the Simscape solver.
% Gains are STARTING ASSUMPTIONS, NOT validated controller parameters.
% Does not change V14R1, V14R2B, V14Q3, V13, or sm_car models.
if nargin<1 || isempty(root),root=fileparts(fileparts(mfilename('fullpath')));end
root=F1_V14R2C_setup(root);
F1_V14R2B_preflight(root);
results=fullfile(root,'04_Results');
srcModel='F1_V14R2B_ALL_PhysicalRack';
mdl='F1_V14R2C_ALL_ForceRack';
src=fullfile(results,[srcModel '.slx']);
dest=fullfile(results,[mdl '.slx']);
assert(isfile(src),'F1V14R2C:MissingR2B','Cannot find the R2B .slx: %s',src);
% Never overwrite an existing R2C candidate. An old FAILED run leaves an
% unmodified binary clone behind; only that exact clone can be archived
% automatically. Any distinct R2C file is preserved for manual review.
assert(~bdIsLoaded(srcModel) && ~bdIsLoaded(mdl), ...
    'F1V14R2C:Loaded','Close R2B and R2C models WITHOUT saving before the build.');
if isfile(dest)
    if isequal(fileBytes(src),fileBytes(dest))
        backup=fullfile(results, ...
            [mdl '_failed_clone_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
        [ok,msg]=movefile(dest,backup);
        assert(ok,'F1V14R2C:Archive','Failed to archive old R2C clone: %s',msg);
        fprintf('[R2C RECOVERY] Previous failed, unchanged clone archived: %s\n',backup);
    else
        error('F1V14R2C:ExistingOutput', ...
            ['Existing R2C model is NOT an unchanged clone; it may contain work. ' ...
             'No overwrite performed. Inspect and rename ONLY this file: %s'],dest);
    end
end
[ok,msg]=copyfile(src,dest); assert(ok,'F1V14R2C:Copy','Clone failed: %s',msg);
load_system('sm_lib');load_system('nesl_utility');
try
    load_system(dest);
    assert(bdIsLoaded(mdl),'F1V14R2C:Name', ...
        'Cloned R2C model did not load under the expected model name.');
    joint=[mdl '/V14R2B_Rack_Prismatic'];
    position=[mdl '/V14R2B_Rack_Position_PS'];
    cmd=[mdl '/V14R2B_Rack_Command'];
    cmdPS=[mdl '/V14R2B_Rack_Command_PS'];
    logblk=[mdl '/V14R2B_Rack_Position_Log'];
    for q={joint,position,cmd,cmdPS,logblk}
        assert(getSimulinkBlockHandle(q{1})>0,'F1V14R2C:Layout', ...
            'Missing expected R2B source block: %s',q{1});
    end
    % R2B original SLX = InputMotion/NoTorque, but the supplied R2B
    % .autosave = ComputedMotion/InputTorque. Users may have saved either.
    % The old assert rejected the latter without checking its real state.
    sourceMotion=char(get_param(joint,'MotionActuationMode'));
    sourceForce=char(get_param(joint,'TorqueActuationMode'));
    fprintf('[R2C SOURCE] Prismatic Motion=%s; Force=%s\n', ...
        sourceMotion,sourceForce);
    supported=(strcmp(sourceMotion,'InputMotion') && strcmp(sourceForce,'NoTorque')) ...
        || (strcmp(sourceMotion,'ComputedMotion') && strcmp(sourceForce,'NoTorque')) ...
        || (strcmp(sourceMotion,'ComputedMotion') && strcmp(sourceForce,'InputTorque'));
    assert(supported,'F1V14R2C:UnsupportedSourceMode', ...
        ['Cannot safely normalize source joint Motion=%s, Force=%s. ' ...
         'Run F1_V14R2C_diagnose(root) and share output.'], ...
        sourceMotion,sourceForce);
    if strcmp(sourceMotion,'ComputedMotion') && strcmp(sourceForce,'InputTorque')
        fprintf('[R2C RECOVERY] Source already force-driven; replacing OLD command PS path with PD force.\n');
    end

    % Remove original command PS converter and its old physical signal link.
    % This is required even if the source already had InputTorque.
    % The From Workspace input is RETAINED as target displacement in metres.
    delete_block(cmdPS);
    set_param(joint,'MotionActuationMode','ComputedMotion', ...
                    'TorqueActuationMode','InputTorque');
    assert(strcmp(get_param(joint,'MotionActuationMode'),'ComputedMotion') ...
        && strcmp(get_param(joint,'TorqueActuationMode'),'InputTorque'), ...
        'F1V14R2C:Actuation','Joint did not accept force-driven actuation settings.');
    port=simscape.connectionPortProperties(joint);
    n=string({port.Name});
    % IMPORTANT: DO NOT use strcmpi(n,'f') here. Port 'F' is the
    % Multibody follower FRAME, whereas 'f_in' is the FORCE signal.
    % The old case-insensitive comparison selected BOTH 'F' and 'f_in'.
    ix=find(strcmp(n,'f_in'));    % actual R2025b force-input port
    if isempty(ix)
        ix=find(strcmp(n,'f'));   % only a literal lowercase 'f' is allowed
    end
    fprintf('[R2C PORT CHECK] Joint ports=%s; force candidates=%d\n', ...
        strjoin(cellstr(n),', '),numel(ix));
    assert(numel(ix)==1,'F1V14R2C:ForcePort', ...
        'Expected one actual force input. Available joint ports: %s',strjoin(cellstr(n),', '));
    forcePort=char(n(ix));
    assert(~any(strcmpi(n,'p_in')),'F1V14R2C:MotionPort', ...
        'Old prescribed-motion port is still present.');
    set_param(cmd,'VariableName','F1_V14R2C_rack_cmd');
    set_param(logblk,'VariableName','F1_V14R2C_rack_pos');

    % The existing PS-Simulink Converter outputs the 3-component translation
    % [X Y Z] in metres, where the rack translates in WORLD Y.
    dm=make('simulink/Signal Routing/Demux','R2C_Rack_XYZ_Demux', ...
        [2330 10630 2390 10735]);
    set_param(dm,'Outputs','3');
    connectSim('V14R2B_Rack_Position_PS/1','R2C_Rack_XYZ_Demux/1');

    % f = saturate( Kp * (r-y) - Kd * s/(tau*s+1) * y )
    ep=make('simulink/Math Operations/Sum','R2C_TargetMinusY', ...
        [2600 10800 2650 10855]);
    set_param(ep,'Inputs','+-');
    kp=make('simulink/Math Operations/Gain','R2C_Kp_N_per_m', ...
        [2790 10797 2900 10848]);
    set_param(kp,'Gain','12000');
    d=make('simulink/Continuous/Transfer Fcn','R2C_Velocity_Estimator', ...
        [2580 10580 2730 10635]);
    set_param(d,'Numerator','[1 0]','Denominator','[0.03 1]');
    kd=make('simulink/Math Operations/Gain','R2C_Kd_Ns_per_m', ...
        [2790 10587 2900 10637]);
    set_param(kd,'Gain','200');
    add=make('simulink/Math Operations/Sum','R2C_PD_Force_Sum', ...
        [3020 10705 3070 10765]);
    set_param(add,'Inputs','+-');
    sat=make('simulink/Discontinuities/Saturation','R2C_Force_Limit', ...
        [3200 10708 3330 10763]);
    set_param(sat,'UpperLimit','250','LowerLimit','-250');
    fps=make('nesl_utility/Simulink-PS Converter','R2C_Force_Input_PS', ...
        [3440 10708 3600 10763]);
    set_param(fps,'Unit','N');
    flog=make('simulink/Sinks/To Workspace','R2C_Force_Log', ...
        [3450 10910 3600 10960]);
    set_param(flog,'VariableName','F1_V14R2C_force_N', ...
        'SaveFormat','Timeseries');
    connectSim('V14R2B_Rack_Command/1','R2C_TargetMinusY/1');
    connectSim('R2C_Rack_XYZ_Demux/2','R2C_TargetMinusY/2');
    connectSim('R2C_Rack_XYZ_Demux/2','R2C_Velocity_Estimator/1');
    connectSim('R2C_TargetMinusY/1','R2C_Kp_N_per_m/1');
    connectSim('R2C_Velocity_Estimator/1','R2C_Kd_Ns_per_m/1');
    connectSim('R2C_Kp_N_per_m/1','R2C_PD_Force_Sum/1');
    connectSim('R2C_Kd_Ns_per_m/1','R2C_PD_Force_Sum/2');
    connectSim('R2C_PD_Force_Sum/1','R2C_Force_Limit/1');
    connectSim('R2C_Force_Limit/1','R2C_Force_Input_PS/1');
    connectSim('R2C_Force_Limit/1','R2C_Force_Log/1');
    pp=simscape.connectionPortProperties(fps);
    fn=string({pp.Name});
    outIdx=find(strcmpi(fn,'output') | strcmpi(fn,'ps_output'));
    assert(numel(outIdx)==1,'F1V14R2C:ConverterPort', ...
        'Cannot determine force-converter physical output: %s',strjoin(cellstr(fn),', '));
    simscape.addConnection(fps,char(fn(outIdx)),joint,forcePort,'autorouting','off');

    t=(0:0.025:12)';
    assignin('base','F1_V14R2C_rack_cmd',timeseries(zeros(size(t)),t));
    set_param(mdl,'StopTime','12','SolverType','Variable-step','Solver','ode15s');
    set_param(mdl,'Description',[ ...
        'EXPERIMENTAL V14R2C force-driven prismatic front rack, cloned from V14R2B. ' ...
        'Rack position is derived from the existing chassis-to-rack transform sensor, Y-axis. ' ...
        'PD gains Kp=12000 N/m, Kd=200 Ns/m, filter=0.03s, saturation +/-250N. ' ...
        'Still ideal distance tie rods; all other inherited constraints unchanged. ' ...
        'No solver pass, tire collision or real F1 fidelity implied.']);
    save_system(mdl,dest);
    info=struct('model',mdl,'file',dest,'source',src,'jointForcePort',forcePort, ...
        'forceMode',get_param(joint,'TorqueActuationMode'), ...
        'motionMode',get_param(joint,'MotionActuationMode'), ...
        'sourceMotionMode',sourceMotion,'sourceForceMode',sourceForce, ...
        'Kp_Npm',12000,'Kd_NsPm',200,'forceLimit_N',250, ...
        'sourceModelsUnchanged',true,'solverValidated',false);
    fprintf('\n[R2C BUILT] %s\n',dest);
    fprintf('[JOINT] Motion=%s; Force=%s via %s.\n', ...
        info.motionMode,info.forceMode,forcePort);
    fprintf('[NEXT] zero=F1_V14R2C_run(root,''ZERO'');\n');
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[R2C BUILD FAILED] %s\n',ME.message);
    fprintf(2,'[SAFETY] R2B source unchanged. Only R2C candidate may need review.\n');
    rethrow(ME);
end
    function data=fileBytes(path)
        fid=fopen(path,'rb');
        assert(fid>0,'F1V14R2C:ReadBytes','Cannot read SLX: %s',path);
        cleaner=onCleanup(@()fclose(fid)); %#ok<NASGU>
        data=fread(fid,inf,'*uint8');
    end
    function path=make(lib,name,pos)
        path=[mdl '/' name];
        add_block(lib,path,'Position',pos);
    end
    function connectSim(a,b)
        add_line(mdl,a,b,'autorouting','on');
    end
end
