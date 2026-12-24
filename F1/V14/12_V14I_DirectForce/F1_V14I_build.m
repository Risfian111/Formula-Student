function report = F1_V14I_build(projectRoot)
% F1_V14I_BUILD - Isolated copy of proven V14G, enable direct coilover force sensing.
% MATLAB R2025b; DOES NOT SAVE/MODIFY V14G, V14F or earlier models.
% Direct force sensing via Spring and Damper Force -> PS-Simulink Converter.
if nargin < 1, projectRoot = []; end
root = f1_v14f_project_root(projectRoot);
base = 'F1_V14G_FL_WheelLoad';
mdl = 'F1_V14I_FL_CoiloverSensor';
res = fullfile(root,'04_Results');
src = fullfile(res,[base '.slx']);
dst = fullfile(res,[mdl '.slx']);
assert(isfile(src),'Validated V14G source missing: %s',src);
assert(~bdIsLoaded(mdl) && ~bdIsLoaded(base), ...
    'Close both V14G and V14I models before rebuilding (preserve unsaved work).');
if isfile(dst)
    backup = fullfile(res,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg] = copyfile(dst,backup);
    assert(ok,'V14I backup failed: %s',msg);
    fprintf('[V14I] Previous model backup: %s\n',backup);
end
[ok,msg] = copyfile(src,dst,'f');
assert(ok,'Copying source V14G failed: %s',msg);
load_system('sm_lib');
load_system('nesl_utility');
load_system(dst);
try
    spring = [mdl '/Coilover_Spring_Damper'];
    assert(getSimulinkBlockHandle(spring) > 0, 'Coilover block missing.');
    dp = get_param(spring,'DialogParameters');
    names = fieldnames(dp);
    % R2025b normally exposes SenseForce; detect rather than assume a joint mask name.
    idx = find(strcmpi(names,'SenseForce'),1);
    if isempty(idx)
        idx = find(contains(lower(string(names)),'senseforce'),1);
    end
    if isempty(idx)
        fprintf(2,'[V14I] Actual spring mask fields: %s\n',strjoin(names,', '));
        error('F1V14I:SenseMask','Sense Force parameter not found on Spring and Damper Force.');
    end
    set_param(spring,names{idx},'on');
    senseProps = simscape.connectionPortProperties(spring);
    springNames = string({senseProps.Name});
    fm = find(startsWith(lower(springNames),'fm'));
    fprintf('[V14I] Coilover ports after enabling Sense Force: %s\n',strjoin(cellstr(springNames),', '));
    assert(numel(fm) == 1,'Expected one fm sensor output; inspect printed ports.');

    conv = [mdl '/V14I_CoilForce_PS_to_Simulink'];
    sink = [mdl '/V14I_Force_Log'];
    add_block('nesl_utility/PS-Simulink Converter',conv, ...
        'Unit','N','Position',[1740 1520 1890 1560]);
    add_block('simulink/Sinks/To Workspace',sink, ...
        'VariableName','F1_V14I_coilover_force_N', ...
        'SaveFormat','Timeseries','Position',[1970 1520 2120 1560]);
    psProps = simscape.connectionPortProperties(conv);
    psNames = string({psProps.Name});
    in = find(strcmpi(psNames,'input'));
    if numel(in) ~= 1
        fprintf(2,'[V14I] PS-Simulink converter ports: %s\n',strjoin(cellstr(psNames),', '));
        error('F1V14I:InputPort','PS-Simulink converter physical input was not detected.');
    end
    simscape.addConnection(spring,char(springNames(fm)),conv,char(psNames(in)));
    add_line(mdl,'V14I_CoilForce_PS_to_Simulink/1', ...
        'V14I_Force_Log/1','autorouting','on');
    set_param(mdl,'StopTime','3','Solver','ode15s','SolverType','Variable-step');
    set_param(mdl,'Description',['V14I: isolated V14G passive force test with direct ' ...
        'Spring and Damper Force fm sensing. External wheel load is nearly vertical, ' ...
        'no tire contact, no calibrated preload.']);
    save_system(mdl,dst);
    fprintf('[V14I] BUILT %s\n',dst);
    fprintf('[V14I] Direct coilover output: %s -> %s (N)\n', ...
        char(springNames(fm)),char(psNames(in)));
    fprintf('[V14I] NEXT: report = F1_V14I_run;\n');
    report = struct('model',mdl,'modelFile',dst,'senseForceEnabled',true, ...
        'sourceV14GPreserved',true,'verifiedBySolver',false);
catch ME
    if bdIsLoaded(mdl), close_system(mdl,0); end
    fprintf(2,'[V14I] BUILD UNSUCCESSFUL: %s\n',ME.message);
    fprintf(2,'[SAFE] V14G/V14F/Hybrid V13 source files NOT modified.\n');
    rethrow(ME);
end
end
