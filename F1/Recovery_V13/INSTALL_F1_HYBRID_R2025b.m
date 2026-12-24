function info=INSTALL_F1_HYBRID_R2025b(smCarRoot,v9Root)
% INSTALL_F1_HYBRID_R2025b
% Connect Simscape Multibody sm_car measured outputs into the V12 live F1 world.
% Modifies sm_car.slx ONLY after saving a dated original backup.
% Does NOT connect V9 dynamics; sm_car alone supplies physical vehicle motion.
%
%   INSTALL_F1_HYBRID_R2025b
%   INSTALL_F1_HYBRID_R2025b(smCarRoot,v9Root)
%
% smCarRoot: project root containing sm_car.slx and SSVT_FSAE.prj
% v9Root: installed V9 root containing 02_Dynamics and 10_Phase3
patchDir=fileparts(mfilename('fullpath'));
if nargin<1 || isempty(smCarRoot),smCarRoot=findCarRoot();end
if isempty(smCarRoot)
    smCarRoot=uigetdir(pwd,'Select Simscape project root containing sm_car.slx');
    if isequal(smCarRoot,0),error('F1Hybrid:Canceled','Selection canceled.');end
end
if nargin<2 || isempty(v9Root),v9Root=findV9Root();end
if isempty(v9Root)
    v9Root=uigetdir(pwd,'Select V9 project root containing 10_Phase3');
    if isequal(v9Root,0),error('F1Hybrid:Canceled','Selection canceled.');end
end
smCarRoot=normalizeRoot(smCarRoot);
v9Root=normalizeRoot(v9Root);
if strcmpi(lastFolder(smCarRoot),'10_Phase3'),smCarRoot=fileparts(smCarRoot);end
if strcmpi(lastFolder(v9Root),'10_Phase3'),v9Root=fileparts(v9Root);end
modelFile=fullfile(smCarRoot,'sm_car.slx');
assert(isfile(modelFile),'F1Hybrid:WrongCarRoot', ...
    'sm_car.slx is missing from %s',smCarRoot);
phase3=fullfile(v9Root,'10_Phase3');
assert(isfile(fullfile(phase3,'f1_v11_viewer.m')) && ...
       isfile(fullfile(phase3,'assets','f1_v10_visual_assets.mat')), ...
       'F1Hybrid:WrongV9Root','V12 viewer/assets not found in %s',phase3);
% Prevent accidental saving when a different sm_car is already open.
if bdIsLoaded('sm_car')
    existingFile=get_param('sm_car','FileName');
    assert(strcmpi(char(existingFile),modelFile),'F1Hybrid:WrongModelOpen', ...
        'Close sm_car from another folder first:\n%s',char(existingFile));
    assert(strcmp(get_param('sm_car','SimulationStatus'),'stopped'), ...
        'F1Hybrid:ModelRunning','Stop the Simscape simulation first.');
    assert(strcmp(get_param('sm_car','Dirty'),'off'), ...
        'F1Hybrid:Unsaved','Save your own sm_car changes before running installer.');
end
% All source runtime scripts must be available first.
source=fullfile(patchDir,'INSTALL_FILES');
needed={'f1_hybrid_bridge.m','f1_hybrid_sink_sfun.m', ...
        'F1_HYBRID_RUN.m','F1_HYBRID_CHECK.m','F1_HYBRID_REMOVE.m','F1_HYBRID_AUDIT.m'};
for k=1:numel(needed)
    assert(isfile(fullfile(source,needed{k})),'F1Hybrid:IncompletePatch', ...
        'Missing patch source %s',needed{k});
end
% Load model and preflight the already-existing pose sensor outputs.
if ~bdIsLoaded('sm_car'),load_system(modelFile);end
viz='sm_car/Visualization';
sensor=[viz '/Data for Unreal'];
assert(getSimulinkBlockHandle(viz)>0 && getSimulinkBlockHandle(sensor)>0, ...
    'F1Hybrid:UnexpectedModel', ...
    'Expected Visualization/Data for Unreal block not found in this sm_car.slx.');
ph=get_param(sensor,'PortHandles');
assert(numel(ph.Outport)>=5,'F1Hybrid:SignalMismatch', ...
    'Data for Unreal does not have the expected 5 outputs.');
% Full backup of the actual physical model before any edits.
bakFolder=fullfile(smCarRoot,'F1_HYBRID_BACKUPS', ...
    ['before_hybrid_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
if ~isfolder(bakFolder),mkdir(bakFolder);end
[ok,msg]=copyfile(modelFile,fullfile(bakFolder,'sm_car.slx'));
assert(ok,'F1Hybrid:BackupFailed','Failed to back up original sm_car.slx: %s',msg);
for k=1:numel(needed)
    dest=fullfile(smCarRoot,needed{k});
    if isfile(dest),copyfile(dest,fullfile(bakFolder,needed{k}));end
end
cfgFile=fullfile(smCarRoot,'F1_HYBRID_CONFIG.mat');
if isfile(cfgFile),copyfile(cfgFile,fullfile(bakFolder,'F1_HYBRID_CONFIG.mat'));end
cfg=struct('v9Root',v9Root,'smCarRoot',smCarRoot,'scenery',true, ...
    'alignment','direct','startXY',[0;0],'wheelRateUnit','rpm', ...
    'steeringRatio',15,'installedAt',datestr(now,30));
save(cfgFile,'cfg');
for k=1:numel(needed)
    [ok,msg]=copyfile(fullfile(source,needed{k}),fullfile(smCarRoot,needed{k}),'f');
    assert(ok,'F1Hybrid:CopyFailed','File copy failed: %s',msg);
end
% Tap the existing measured VehBus and Driver bus. Data for Unreal
% exposes xyz and rpy as BUSES (not numeric vectors!), so explicitly
% select scalar sub-signals and multiplex them into a fixed-width vector.
blk=[viz '/F1_HYBRID_MULTIBODY_TO_V12'];
vehSel=[viz '/F1_HYBRID_VEHICLE_CHANNELS'];
vehMux=[viz '/F1_HYBRID_NUMERIC_VECTOR'];
drvSel=[viz '/F1_HYBRID_DRIVER_STEER'];
term=[viz '/F1_HYBRID_TERMINATOR'];
if getSimulinkBlockHandle(blk)<=0
    add_block('simulink/Signal Routing/Bus Selector',vehSel, ...
        'Position',[155 195 160 455]);
    add_block('simulink/Signal Routing/Bus Selector',drvSel, ...
        'Position',[145 490 150 525]);
    % Branch the bus signals before selecting individual numeric elements.
    add_line(viz,'VehBus/1','F1_HYBRID_VEHICLE_CHANNELS/1','autorouting','on');
    add_line(viz,'DrvBus/1','F1_HYBRID_DRIVER_STEER/1','autorouting','on');
    signals={'World.x','World.y','World.z', ...
        'World.aRoll','World.aPitch','World.aYaw', ...
        'Chassis.WhlL1.n','Chassis.WhlR1.n','Chassis.WhlL2.n','Chassis.WhlR2.n', ...
        'Chassis.WhlL1.aCamber','Chassis.WhlR1.aCamber', ...
        'Chassis.WhlL2.aCamber','Chassis.WhlR2.aCamber'};
    set_param(vehSel,'OutputSignals',strjoin(signals,','),'OutputAsBus','off');
    set_param(drvSel,'OutputSignals','aSteerWheel','OutputAsBus','off');
    add_block('simulink/Signal Routing/Mux',vehMux, ...
        'Inputs','14','Position',[215 215 220 435]);
    for k=1:numel(signals)
        add_line(viz,sprintf('F1_HYBRID_VEHICLE_CHANNELS/%d',k), ...
            sprintf('F1_HYBRID_NUMERIC_VECTOR/%d',k),'autorouting','on');
    end
    add_block('simulink/User-Defined Functions/Level-2 MATLAB S-Function',blk, ...
        'FunctionName','f1_hybrid_sink_sfun', ...
        'Position',[280 282 470 362]);
    add_line(viz,'F1_HYBRID_NUMERIC_VECTOR/1', ...
        'F1_HYBRID_MULTIBODY_TO_V12/1','autorouting','on');
    add_line(viz,'F1_HYBRID_DRIVER_STEER/1', ...
        'F1_HYBRID_MULTIBODY_TO_V12/2','autorouting','on');
    add_block('simulink/Sinks/Terminator',term, ...
        'Position',[505 305 525 325]);
    add_line(viz,'F1_HYBRID_MULTIBODY_TO_V12/1', ...
        'F1_HYBRID_TERMINATOR/1','autorouting','on');
else
    set_param(blk,'FunctionName','f1_hybrid_sink_sfun');
    fprintf('[HYBRID] Existing passive observer found; no duplicate created.\n');
end
addpath(smCarRoot,phase3,'-begin');rehash;
save_system('sm_car');
info=struct('model',modelFile,'viewer',fullfile(phase3,'f1_v11_viewer.m'), ...
    'backup',bakFolder,'bridgeBlock',blk);
fprintf('\n[HYBRID] INSTALLED: Simscape sm_car is the authoritative PHYSICS.\n');
fprintf('[HYBRID] Visual receiver: %s\n',info.viewer);
fprintf('[HYBRID] Backed up original: %s\n',bakFolder);
fprintf('[HYBRID] Next:\n  F1_HYBRID_CHECK\n  F1_HYBRID_RUN(''Scenery'',true)\n');
fprintf('[HYBRID] Note: manual input comes from sm_car Driver, NOT V12 keyboard.\n');
end
function s=findCarRoot()
s='';f=which('sm_car.slx');if ~isempty(f),s=fileparts(f);end
if isempty(s) && isfile(fullfile(pwd,'sm_car.slx')),s=pwd;end
end
function s=findV9Root()
s=''; f=which('f1_rhs_core');
if ~isempty(f)
    candidate=fileparts(fileparts(f));
    if isfile(fullfile(candidate,'10_Phase3','f1_v11_viewer.m')),s=candidate;end
end
if isempty(s)
    f=which('f1_v12_start');
    if ~isempty(f)
        candidate=fileparts(fileparts(f));
        if isfile(fullfile(candidate,'10_Phase3','f1_v11_viewer.m')),s=candidate;end
    end
end
end
function s=normalizeRoot(s)
s=char(s);
while ~isempty(s) && any(s(end)=='\/')
    s(end)=[];
end
end
function s=lastFolder(path)
[~,s]=fileparts(path);
end
