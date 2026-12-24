function F1_HYBRID_REMOVE()
% Remove only the observer block and leave car physics and original model intact.
root=fileparts(mfilename('fullpath'));
file=fullfile(root,'sm_car.slx');
cfgDir=fullfile(root,'Scripts_Data');
if isfolder(cfgDir),addpath(genpath(cfgDir),'-begin');end
libDir=fullfile(root,'Libraries');
if isfolder(libDir),addpath(genpath(libDir),'-end');end
addpath(root,'-begin');
if ~bdIsLoaded('sm_car'),load_system(file);end
assert(strcmp(get_param('sm_car','Dirty'),'off'), ...
    'F1Hybrid:Unsaved','Save your model changes before removing the bridge.');
assert(strcmp(get_param('sm_car','SimulationStatus'),'stopped'), ...
    'F1Hybrid:Running','Stop simulation before removing the bridge.');
block='sm_car/Visualization/F1_HYBRID_MULTIBODY_TO_V12';
if getSimulinkBlockHandle(block)>0
    [ok,msg]=copyfile(file,fullfile(root,['sm_car_pre_hybrid_remove_' ...
        datestr(now,'yyyymmdd_HHMMSS') '.slx']));
    assert(ok,'F1Hybrid:BackupFailed','Backup failed: %s',msg);
    % Removing the observer and its private signal-tap blocks restores
    % the original wiring of the Visualization subsystem.
    names={'F1_HYBRID_MULTIBODY_TO_V12','F1_HYBRID_TERMINATOR', ...
        'F1_HYBRID_NUMERIC_VECTOR','F1_HYBRID_VEHICLE_CHANNELS', ...
        'F1_HYBRID_DRIVER_STEER'};
    for j=1:numel(names)
        path=['sm_car/Visualization/' names{j}];
        if getSimulinkBlockHandle(path)>0, delete_block(path); end
    end
    save_system('sm_car');
    fprintf('[F1 HYBRID] Observer removed. Physical sm_car remains unchanged.\n');
else
    fprintf('[F1 HYBRID] No observer block found.\n');
end
end
