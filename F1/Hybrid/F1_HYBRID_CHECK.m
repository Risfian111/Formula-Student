function info=F1_HYBRID_CHECK()
% F1_HYBRID_CHECK Static runtime + path diagnostic (no model compilation).
root=fileparts(mfilename('fullpath'));
file=fullfile(root,'sm_car.slx');
assert(isfile(file),'F1Hybrid:CarMissing','sm_car.slx not found in %s',root);
assert(isfile(fullfile(root,'F1_HYBRID_CONFIG.mat')), ...
    'F1Hybrid:ConfigMissing','Hybrid configuration missing. Re-run installer.');
D=load(fullfile(root,'F1_HYBRID_CONFIG.mat'),'cfg');cfg=D.cfg;
cfg.v9Root=fullfile(fileparts(fileparts(root)),'F1','Viewer');
cfg.smCarRoot=root;
phase3=fullfile(cfg.v9Root,'10_Phase3');
info=struct;
info.multibodyModel=isfile(file);
info.viewer=isfile(fullfile(phase3,'f1_v11_viewer.m'));
info.sceneAssets=isfile(fullfile(phase3,'assets','f1_v10_visual_assets.mat'));
info.bridgeCode=isfile(fullfile(root,'f1_hybrid_bridge.m')) && ...
    isfile(fullfile(root,'f1_hybrid_sink_sfun.m'));
if info.sceneAssets
    A=load(fullfile(phase3,'assets','f1_v10_visual_assets.mat'),'sceneParts');
    info.scenePartCount=numel(A.sceneParts);
else
    info.scenePartCount=0;
end
% Register the original project callbacks before loading sm_car.
cfgDir=fullfile(root,'Scripts_Data');
if isfolder(cfgDir), addpath(genpath(cfgDir),'-begin'); end
libDir=fullfile(root,'Libraries');
if isfolder(libDir), addpath(genpath(libDir),'-end'); end
addpath(root,'-begin');
if ~bdIsLoaded('sm_car'),load_system(file);end
viz='sm_car/Visualization';
sensor=[viz '/Data for Unreal'];
bridge=[viz '/F1_HYBRID_MULTIBODY_TO_V12'];
info.sensorExists=getSimulinkBlockHandle(sensor)>0;
info.numericBusSelector=getSimulinkBlockHandle([viz '/F1_HYBRID_VEHICLE_CHANNELS'])>0;
info.numericMux=getSimulinkBlockHandle([viz '/F1_HYBRID_NUMERIC_VECTOR'])>0;
info.driverSelector=getSimulinkBlockHandle([viz '/F1_HYBRID_DRIVER_STEER'])>0;
info.bridgeBlockExists=getSimulinkBlockHandle(bridge)>0;
info.terminatorExists=getSimulinkBlockHandle([viz '/F1_HYBRID_TERMINATOR'])>0;
info.connectedPorts=0;
info.totalBridgeInputs=0;
if info.bridgeBlockExists
    ph=get_param(bridge,'PortHandles');
    info.totalBridgeInputs=numel(ph.Inport);
    for k=1:numel(ph.Inport)
        L=get_param(ph.Inport(k),'Line');
        if L~=-1, info.connectedPorts=info.connectedPorts+1; end
    end
end
fprintf('\n=== F1 HYBRID V13 PRE-FLIGHT (no simulation run) ===\n');
fprintf('Simscape sm_car          : %d\n',info.multibodyModel);
fprintf('V12 3D viewer           : %d\n',info.viewer);
fprintf('V12 scenery assets      : %d (%d groups)\n',info.sceneAssets,info.scenePartCount);
fprintf('Physical pose sensor    : %d\n',info.sensorExists);
fprintf('Hybrid sink block       : %d\n',info.bridgeBlockExists);
fprintf('Terminator connected    : %d\n',info.terminatorExists);
fprintf('VehBus selector + mux   : %d / %d\n',info.numericBusSelector,info.numericMux);
fprintf('Driver steering selector: %d\n',info.driverSelector);
fprintf('Connected input ports   : %d / %d (expected 1/1)\n', ...
    info.connectedPorts, info.totalBridgeInputs);
if info.multibodyModel && info.viewer && info.sceneAssets && ...
        info.sensorExists && info.bridgeBlockExists && info.numericBusSelector && ...
        info.numericMux && info.driverSelector && info.terminatorExists && info.connectedPorts==1 && info.totalBridgeInputs==1
    fprintf('[PASS] V13.2 one-port installation and connections exist.\n');
    fprintf('Next: F1_HYBRID_RUN(''Pace'',1,''Scenery'',true)\n');
else
    fprintf('[FAIL] V13.2 installation incomplete or older two-port observer detected.\n');
end
fprintf('Note: PASS does NOT certify dynamic correctness or MATLAB compilation.\n');
end
