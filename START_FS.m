function report=START_FS(action,inputPath)
% FS01 GRID 08 3.0 | MATLAB R2025b
% START_FS runs the 4 s SMOKE test. RACE uses Hockenheim F for 20 s.
% GRID/PREVIEW: recorded 8-car race. SIMGRID: rerun Python dynamics. WEB: race player.
if nargin==0,action='SMOKE';end
if nargin<2,inputPath='';end
action=upper(char(action));root=fileparts(mfilename('fullpath'));
addpath(root,fullfile(root,'engine'),'-begin');rehash;
assert(strcmpi(which('fs_case'),fullfile(root,'engine','fs_case.m')),'Other fs_case on path.');
f=jsondecode(fileread(fullfile(root,'FS01.json')));
standard={'SMOKE','ACCEL','BRAKE','COAST','STEP','SLALOM','SKIDPAD'};
valid=[standard {'GRID','SIMGRID','GRIDCHECK','SOLO','WEB_SOLO','RACE','HOCKENHEIM','BUILD','ALL','CORE','CHECK','VIEW','WEB','PREVIEW','REPLAY','RECHECK','TEST'}];
assert(ismember(action,valid),'Unknown FS01 action. See README.md');
if ismember(action,{'GRID','PREVIEW','SIMGRID','GRIDCHECK'})
    if strcmp(action,'SIMGRID')
        folder=fs_grid_compute(root);
    elseif isempty(inputPath)
        folder=fullfile(root,'race','grid');
    else
        folder=char(inputPath);
    end
    data=fs_read_grid(root,folder);
    report=struct('folder',folder,'source','Numerical FS01 grid','stats',data.info, ...
        'solver','Python Car / Drive','rerun',strcmp(action,'SIMGRID'));
    if ~strcmp(action,'GRIDCHECK'),report.figure=grid_window(data);end
    fprintf('[GRID 08] %d cars | %d plans | %d contacts | %s\n',data.n,data.info.plans,data.info.contact_samples,folder);
    return
elseif ismember(action,{'WEB','WEB_SOLO'})
    if strcmp(action,'WEB_SOLO'),name='GrandPrix.html';else,name='Grid08.html';end
    report=fullfile(root,'race',name);web(report,'-browser');return
elseif strcmp(action,'VIEW')
    web(fullfile(root,'examples','Dashboard.html'),'-browser');report=[];return
elseif strcmp(action,'TEST')
    report=fs_selftest(root,f);return
elseif ismember(action,{'SOLO','REPLAY'})
    if strcmp(action,'SOLO')
        file=fullfile(root,'examples','GrandPrix.csv');
    elseif ~isempty(inputPath),file=char(inputPath);
    else
        [name,dirName]=uigetfile('*.csv','FS01 | Select a run',root);
        if isequal(name,0),report=[];return;end
        file=fullfile(dirName,name);
    end
    lap=fs_read_lap(file);report=fs_viewer('play',root,lap,f.viewer);
    return
end
f.mode='FS01_GP';if strcmp(action,'CORE'),f.mode='FS01_Core';end
folder=fullfile(root,'results',['FS01_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
assert(~isfolder(folder));mkdir(folder);copyfile(fullfile(root,'FS01.json'),folder);
fprintf('Folder hasil: %s\n',folder);
try
    assert(~verLessThan('matlab','25.2'),'Target MATLAB R2025b.');
    saveText(fullfile(folder,'MATLAB.txt'),evalc('ver'));
    report=struct('action',action,'project',f.mode,'folder',folder,'compiled',false,'runs',struct());
    if strcmp(action,'RECHECK')
        if isempty(inputPath)
            [n,p]=uigetfile('SMOKE.mat','Select a trusted FS01 SMOKE.mat',root);
            if isequal(n,0),report=[];return;end
            inputPath=fullfile(p,n);
        end
        raw=load(inputPath,'log','f','id');
        assert(strcmp(raw.id,'SMOKE') && strcmp(raw.f.vehicle,'FS01'),'Select the original SMOKE.mat.');
        report.project='Saved SMOKE';report.reviewSource=char(inputPath);
        report.runs.SMOKE=fs_case('SMOKE',raw.f,folder,raw.log);
        saveText(fullfile(folder,'status.json'),jsonencode(report,'PrettyPrint',true));
        disp(report.runs.SMOKE);return
    end
    libs={'sim','sscbuild','sm_lib','nesl_utility','fl_lib','ee_lib','sdl_lib','SimscapeFluids_lib','batteryecm_lib'};
    for i=1:numel(libs)
        report.libraries.(libs{i})=which(libs{i});
        if isempty(report.libraries.(libs{i})),fprintf(2,'Check MATLAB path for %s\n',libs{i});end
    end
    if strcmp(action,'CHECK')
        disp(report.libraries);
        saveText(fullfile(folder,'status.json'),jsonencode(report,'PrettyPrint',true));return
    end
    assert(~isempty(which('sscbuild')) && ~isempty(which('sim')),'Requires Simscape and Simulink.');
    if strcmp(action,'CORE'),todo={'SMOKE'};
    elseif strcmp(action,'ALL'),todo=standard;
    else,todo={action};end
    fprintf('[FS01 v3] %s | single motor | RWD\n',f.mode);
    file=fs_build(root,f);report.model=file;
    report.originalValuesMatched=fs_guard(root,evalin('base','Vehicle'));
    if strcmp(action,'BUILD')
        set_param('sm_car','SimulationCommand','update');report.compiled=true;
        open_system('sm_car');saveText(fullfile(folder,'status.json'),jsonencode(report));return
    end
    for n=1:numel(todo)
        id=todo{n};fprintf('\n[FS01] %s (%d/%d)\n',id,n,numel(todo));
        r=fs_case(id,f,folder);report.compiled=true;report.runs.(id)=r;
        saveText(fullfile(folder,'status.json'),jsonencode(report,'PrettyPrint',true));disp(r)
        if ~r.driveChecks
            warning('FS01:CHECK','Stopped at %s. Inspect failedChecks in status.json.',id);break
        end
    end
    fprintf('[FS01] Replay with START_FS(''REPLAY'',report.runs.%s.csv)\n',id);
catch ME
    saveText(fullfile(folder,'ERROR.txt'),getReport(ME,'extended','hyperlinks','off'));
    fprintf(2,'Detail error: %s\n',fullfile(folder,'ERROR.txt'));rethrow(ME);
end
end
function saveText(path,s)
fid=fopen(path,'wt');assert(fid>=0);cl=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',s);
end
