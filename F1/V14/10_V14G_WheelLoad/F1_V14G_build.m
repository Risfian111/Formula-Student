function result=F1_V14G_build(projectRoot)
% F1_V14G_BUILD Create a NEW model that applies a smooth external load
% approximately vertically at the wheel centre of the V14F PASSIVE rig.
%
% Reliable design: Internal Force block has fm physical signal port without
% dynamic mask configuration. A fixed chassis force-anchor 1 m ABOVE the
% wheel centre produces a nearly vertical upward wheel load for fm<0.
% This is an external FORCE test, NOT real tire-road contact.
% Source V14F model is NEVER modified or saved.
if nargin<1,projectRoot=[];end
root=f1_v14f_project_root(projectRoot);
P=f1_v14f_config(root);
sourceName='F1_V14F_FL_Passive';
mdl='F1_V14G_FL_WheelLoad';
resultDir=fullfile(root,'04_Results');
sourceFile=fullfile(resultDir,[sourceName '.slx']);
modelFile=fullfile(resultDir,[mdl '.slx']);
assert(isfile(sourceFile),'V14F passive source is missing: %s',sourceFile);
assert(~bdIsLoaded(sourceName), ...
    'Close the V14F Passive source first. Do not lose unsaved source edits.');
assert(~bdIsLoaded(mdl),'Close V14G model before rebuilding.');
if isfile(modelFile)
    backup=fullfile(resultDir,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(modelFile,backup);
    assert(ok,'Could not back up old V14G: %s',msg);
    fprintf('[V14G] Previous model backed up: %s\n',backup);
end
[ok,msg]=copyfile(sourceFile,modelFile,'f');
assert(ok,'Could not copy source rig: %s',msg);
load_system('sm_lib');load_system('nesl_utility');
load_system(modelFile);
try
    % Verified source frames: fixed chassis + upright wheel centre, no spin.
    ch=[mdl '/Fixed_Chassis'];
    wc=[mdl '/Wheel_Center_Frame'];
    assert(getSimulinkBlockHandle(ch)>0,'Source chassis block missing.');
    assert(getSimulinkBlockHandle(wc)>0,'Wheel_Center_Frame not found.');
    % Apply force along line anchor (above) --> moving wheel centre.
    % The chassis anchor is one metre above the nominal wheel centre.
    params=f1_v14_params();
    cg=[0 0 params.cgHeight_m];
    anchorNom=P.wheelCentre+[0 0 1.0];
    anchor=[mdl '/V14G_Fixed_Load_Anchor'];
    add_block('sm_lib/Frames and Transforms/Rigid Transform',anchor, ...
        'Position',[650 1920 800 1980]);
    set_param(anchor,'TranslationMethod','Cartesian', ...
        'TranslationCartesianOffset',mat2str(anchorNom-cg,13));
    % Internal Force exerts reciprocal forces along the line of the two
    % frame origins. The chassis is world-fixed so it receives the reaction.
    loadBlock=[mdl '/V14G_Wheel_Centre_Load'];
    add_block('sm_lib/Forces and Torques/Internal Force',loadBlock, ...
        'Position',[1430 1930 1590 2000]);
    frameConnect(ch,'RConn',anchor,'LConn');
    frameConnect(anchor,'RConn',loadBlock,'LConn'); % Base at fixed anchor
    frameConnect(wc,'RConn',loadBlock,'RConn');     % Follower at upright wheel centre

    src=[mdl '/V14G_Upward_Force_Command'];
    ps=[mdl '/V14G_Newton_Converter'];
    add_block('simulink/Sources/From Workspace',src, ...
        'VariableName','F1_V14G_force_cmd', ...
        'Position',[880 1760 1080 1800]);
    add_block('nesl_utility/Simulink-PS Converter',ps, ...
        'Unit','N','Position',[1170 1760 1330 1800]);
    add_line(mdl,'V14G_Upward_Force_Command/1','V14G_Newton_Converter/1', ...
        'autorouting','on');

    % Explicit physical signal name inspection: user machine R2025b
    % sometimes reports port names with '_in' suffix.
    c1=simscape.connectionPortProperties(ps);
    c2=simscape.connectionPortProperties(loadBlock);
    n1=string({c1.Name});n2=string({c2.Name});
    fprintf('[V14G] PS ports: %s\n',strjoin(cellstr(n1),', '));
    fprintf('[V14G] Internal Force ports: %s\n',strjoin(cellstr(n2),', '));
    isFm=startsWith(lower(n2),'fm');
    if nnz(isFm)~=1
        error('F1V14G:Port','Expected fm signal port, found: %s',strjoin(n2,', '));
    end
    isOut=contains(lower(n1),'output');
    if nnz(isOut)~=1
        error('F1V14G:Port','Expected single PS converter output. Found: %s',strjoin(n1,', '));
    end
    simscape.addConnection(ps,char(n1(isOut)),loadBlock,char(n2(isFm)));
    fprintf('[V14G] Physical signal connected: %s -> %s\n', ...
        char(n1(isOut)),char(n2(isFm)));

    [t,fm]=f1_v14g_force_profile(450,1.2);
    assignin('base','F1_V14G_force_cmd',timeseries(fm,t));
    set_param(mdl,'StopTime','1.2','Solver','ode15s', ...
        'SolverType','Variable-step');
    set_param(mdl,'Description',[ ...
        'V14G standalone FL force-response test. V14F Passive + fixed force anchor ' ...
        '1m above the wheel centre + smooth signed Internal Force input. ' ...
        'Applied force is nearly (NOT perfectly) vertical. Fixed chassis, no ' ...
        'tire-road contact, no true full-vehicle sprung load.']);
    save_system(mdl,modelFile);
    fprintf('[V14G] BUILT: %s\n',modelFile);
    fprintf('[V14G] NEXT: report=F1_V14G_run;\n');
    result=struct('model',mdl,'modelFile',modelFile,'forcePeak_N',450, ...
        'direction','approximately +world Z','anchorOffset_m',1, ...
        'isRoadContact',false,'status','Awaiting solver test');
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14G] BUILD ERROR: %s\n',ME.message);
    fprintf(2,'[SAFE] V14D/V14E/V14F/Hybrid V13 files unchanged.\n');
    rethrow(ME);
end
    function frameConnect(a,ap,b,bp)
        pa=get_param(a,'PortHandles');pb=get_param(b,'PortHandles');
        assert(isfield(pa,ap)&&numel(pa.(ap))>=1,'Missing frame %s on %s',ap,a);
        assert(isfield(pb,bp)&&numel(pb.(bp))>=1,'Missing frame %s on %s',bp,b);
        add_line(mdl,pa.(ap)(1),pb.(bp)(1),'autorouting','on');
    end
end
