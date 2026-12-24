function report=START_V6(action,backend)
% FormulaLab V6 / MATLAB R2025b. Extract beside START_FS.m.
% START_V6                    25 s physical start, live race dashboard
% START_V6('BUILD')           generate the 2-lap model, then click Run
% START_V6('PIT')             64 s pit-entry and release test
% START_V6('RACE')            2 laps, 3 planned tyre stops
% START_V6('RACE','LITE')     same 8 physical bodies with static wheel meshes
% START_V6('RACE','SL')       discrete Simulink planar bodies, no Multibody
% START_V6('WEB')             bundled 3D reference race
% START_V6('CHECK')           preflight, including bridge smoke test
% START_V6('RACE','PY')       offline numerical reference, no Simulink
% START_V6('WET')             one lap, variable grip
% START_V6('ATTACK')          A* without predictive speed control
% START_V6('TWIN')            synthetic DAQ alignment and battery observer
% START_V6('CAN')             decode supplied virtual CAN frames
% START_V6('VERIFY')          integrity of this stock release
% START_V6('SELFTEST')        regression including injected faults
% START_V6('COMPARE')         verify matching SL / LITE / MB 25 s traces
% START_V6('HOLDOUT')         synthetic slalom calibration and skidpad validation
% START_V6('AB')              three strategy runs
% START_V6('GEARS')           four 22 km ratio trials
% START_V6('HYBRID')          experimental sm_car + 7 numerical vehicles
% START_V6('QUALIFY')        staged R2025b qualification, with partial reports
% START_V6('LAB')            quick numerical validation suite
% START_V6('GEOMETRY')       steering, suspension, tyres and road
% START_V6('MATRIX')         12 full two-lap runs, may take a long time
% START_V6('STUDY')          interactive results included in this release
if nargin<1,action='START';end
if nargin<2,backend='MB';end
action=upper(char(action));backend=upper(char(backend));
root=fileparts(mfilename('fullpath'));v=fullfile(root,'V6');
addpath(root,fullfile(v,'matlab'),'-begin');rehash;
if strcmp(action,'TWIN'),report=TWIN_V6();return;end
if strcmp(action,'CAN')
    report=TWIN_V6(fullfile(root,'examples','can.csv'),fullfile(root,'examples','skidpad.csv'),40,'CAN');return
end
if strcmp(action,'SOLO'),report=fs6_solo();return;end
if strcmp(action,'QUALIFY'),report=fs6_qualify(root);return;end
if strcmp(action,'STUDY')
    report=fullfile(v,'reference','Study.html');assert(isfile(report));web(report,'-browser');return
end
if strcmp(action,'COMPARE')
    addpath(fullfile(v,'tests'),'-begin');report=VERIFY_V6_ALL();return
end
if strcmp(action,'WEB')
    report=fullfile(v,'Grid06.html');assert(isfile(report),'Missing reference viewer.');web(report,'-browser');return
end
if strcmp(action,'REPLAY')
    [file,parent]=uigetfile('race.json','Select a V6 run',fullfile(root,'results'));
    if isequal(file,0),report=[];return;end
    report=fs6_finish(v,parent,fs6_exec('python'),true);return
end
assert(ismember(action,{'START','RACE','BUILD','LAP','PIT','CHECK','DUEL','WET','ATTACK','REACTIVE','LAB','GEOMETRY','MATRIX','GEARS','HOLDOUT','AB','SELFTEST','VERIFY','HYBRID'}),'Unknown V6 scenario.');
assert(ismember(backend,{'MB','LITE','SL','PY'}),'Use MB, LITE, SL or PY.');
assert(strcmpi(which('fs6_sfun'),fullfile(v,'matlab','fs6_sfun.m')),'Another V6 folder is on the path.');
if strcmp(action,'BUILD'),scenario='RACE';else,scenario=action;end
if strcmp(action,'CHECK'),scenario='START';end
tag=datestr(now,'yyyymmdd_HHMMSS_FFF');
work=fullfile(root,'work',['Grid6_' tag]);assert(~isfolder(work));mkdir(work);
fprintf('[V6] Diagnostics %s\n',work);
try
    py=fs6_exec('python');
    if ismember(action,{'LAB','GEOMETRY','MATRIX','GEARS','HOLDOUT','AB','VERIFY','SELFTEST'})
        report=fs6_extra(root,work,py,action);return
    end
    if strcmp(action,'HYBRID'),report=fs6_hybrid(root,work,py);return;end
    script=fullfile(v,'core','race6.py');pre=fullfile(work,'setup.json');
    fs6_exec('run',{py,'-B',script,'prepare',pre,scenario},v,fullfile(work,'prepare.log'));
    opt=struct('v',v,'work',work,'py',py,'backend',backend,'scenario',scenario);
    opt.p=jsondecode(fileread(pre));opt.car=jsondecode(fileread(fullfile(root,'FS01.json')));
    opt.inertia=opt.car.screen.inertia_kgm2(:).';opt.cgHeight=opt.car.geometry.cg_height_m;
    opt.cad=jsondecode(fileread(fullfile(v,'assets','cad','manifest.json')));
    for k=1:numel(opt.cad)
        assert(isfile(fullfile(v,'assets','cad',opt.cad(k).file)),'Missing CAD layer %s',opt.cad(k).file);
    end
    report=struct('folder',work,'backend',backend,'scenario',scenario,'model','','compiled',false);
    if strcmp(action,'CHECK')
        report.matlab=version;report.python=py;report.simulink=which('sim');
        report.multibody=which('sm_lib');report.simscape=which('nesl_utility');
        report.assets=numel(opt.cad);report.drivers=numel(opt.p.drivers);
        report.handshake=fs6_probe(opt);
        report.controllingBlock='Race control and A-Star';
        report.foundFunctions=struct('ports',which('simscape.connectionPortProperties'), ...
            'connect',which('simscape.addConnection'),'sscbuild',which('sscbuild'));
        report.readySL=~isempty(report.simulink) && report.handshake;
        report.readyMB=report.readySL && ~isempty(report.simscape) && ~isempty(report.multibody) && ...
            ~isempty(report.foundFunctions.ports) && ~isempty(report.foundFunctions.connect);
        if ~report.readyMB
            warning('FS6:Preflight','Multibody files not found on path. Check toolboxes and use START_V6(''START'',''PY'') for the numerical test.');
        end
        report.mode='Interface only. No model compiled.';
        report.versionTarget=~verLessThan('matlab','25.2');
        report.readySL=report.readySL && report.versionTarget;
        report.readyMB=report.readyMB && report.versionTarget;
        report.release='V6';
        fs6_json(fullfile(work,'preflight.json'),report);
        disp(report);return
    end
    if strcmp(backend,'PY')
        assert(~strcmp(action,'BUILD'),'BUILD requires MB, LITE or SL.');
        folder=fullfile(root,'results',['FS6_PY_' tag]);
        fprintf('[V6] Calculating numerical reference. See %s\n',fullfile(work,'reference.log.out'));
        fs6_exec('run',{py,'-B','-u',script,'run',folder,scenario},v,fullfile(work,'reference.log'));
        report.folder=folder;
    else
        [mdl,file]=fs6_build(opt);report.model=file;report.compiled=true;
        if strcmp(action,'BUILD'),return;end
        simulation=sim(mdl,'ReturnWorkspaceOutputs','on');
        folder=fs6_session('last',[]);
        assert(~isempty(folder) && isfile(fullfile(folder,'race.json')),'Missing run summary. Inspect worker.log.');
        report.folder=folder;
        sensors=simulation.get('FS6sense');
        save(fullfile(folder,'sensors.mat'),'sensors');
        fs6_feedback(sensors,folder);
    end
    report.race=fs6_finish(v,folder,py,strcmp(backend,'PY'));
    report.checks=fs6_verify_run(folder,report.race);
    if ~strcmp(backend,'PY') && report.checks.passed
        assert(isfield(report.checks,'evidence') && report.checks.evidence.active==48 && ...
            strcmp(report.checks.evidence.file,'feedback.csv'),'FS6:Feedback','No independent sensor capture.');
    end
    if report.checks.sampled
        fprintf('[V6] %d rows | 8 vehicles | checks.passed = %d\n',report.checks.rows,report.checks.passed);
    end
catch ME
    fid=fopen(fullfile(work,'ERROR.txt'),'wt');
    if fid>=0,fprintf(fid,'%s\n',getReport(ME,'extended','hyperlinks','off'));fclose(fid);end
    fprintf(2,'[V6] %s\n',fullfile(work,'ERROR.txt'));rethrow(ME)
end
end
function ok=fs6_probe(opt)
folder=fullfile(opt.work,'probe');mkdir(folder);
conn=fs6_exec('spawn',{opt.py,'-B','-u',fullfile(opt.v,'core','race6.py'),'pipe',folder,'START', ...
    '--source','Interface check'},opt.v,fullfile(folder,'probe.log'));
closeProbe=onCleanup(@()fs6_exec('end',conn)); %#ok<NASGU>
assert(strcmp(fs6_exec('receive',conn),'READY 6 48 104'));
for j=0:5
    conn.tx.println(java.lang.String([num2str(j) repmat(' 0',1,48)]));
    q=sscanf(fs6_exec('receive',conn),'%f');assert(q(1)==j && all(isfinite(q)));
    assert(numel(q)==106+498*(j==5));
end
ok=true;
end
