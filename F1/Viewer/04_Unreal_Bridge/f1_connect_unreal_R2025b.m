function newMdl = f1_connect_unreal_R2025b(customMeshPath)
% F1_CONNECT_UNREAL_R2025B - best-effort generated Simulink -> Unreal bridge.
% Requires licensed Simulink 3D Animation and installed Simulation 3D blocks.
% The custom Unreal mesh must FIRST be imported to a compatible Unreal scene.
% Use only a customMeshPath that exists inside that Unreal project.
if nargin<1,customMeshPath='';end
root=fileparts(fileparts(mfilename('fullpath')));
base='F1_Racing_Dynamics_R2025b';
newMdl='F1_Racing_Unreal_R2025b';
oldfile=fullfile(root,'03_Simulink_Builder',[base '.slx']);
newfile=fullfile(root,'04_Unreal_Bridge',[newMdl '.slx']);
if ~isfile(oldfile)
    error('F1UE:MissingModel','First run build_F1_Simulink_R2025b.');
end
if isempty(ver('sl3d'))
    error('F1UE:MissingToolbox', ...
        'Simulink 3D Animation not detected. Use Add-Ons to install/license it.');
end
if bdIsLoaded(newMdl),error('F1UE:Open','Close %s before rebuilding.',newMdl);end
srcScene=searchBlock('Simulation 3D Scene Configuration');
srcVehicle=searchBlock('Simulation 3D Vehicle with Ground Following');
if isempty(srcScene) || isempty(srcVehicle)
    error('F1UE:MissingBlocks', ...
        ['Required Simulation 3D blocks not found on installed library paths. ' ...
        'Open Library Browser > Simulink 3D Animation > Simulation 3D, then use MANUAL_UNREAL_SETUP.md.']);
end
if isfile(newfile)
    copyfile(newfile,fullfile(root,'08_Results', ...
        [newMdl '_backup_' datestr(now,'yyyymmdd_HHMMSS') '.slx']));
end
copyfile(oldfile,newfile,'f');
load_system(newfile);
try
    add_block(srcScene,[newMdl '/Unreal_Scene'], 'Position',[980 35 1190 115]);
    add_block(srcVehicle,[newMdl '/Unreal_F1_Actor'], 'Position',[990 220 1200 310]);
    add_block('simulink/Signal Routing/Demux',[newMdl '/State_to_Pose'], ...
        'Outputs','14','Position',[865 350 870 525]);
    add_line(newMdl,'14_State_Integrator/1','State_to_Pose/1','autorouting','on');
    % Vehicle ground following: inputs X, Y and yaw, supplied by our model.
    add_line(newMdl,'State_to_Pose/1','Unreal_F1_Actor/1','autorouting','on');
    add_line(newMdl,'State_to_Pose/2','Unreal_F1_Actor/2','autorouting','on');
    add_line(newMdl,'State_to_Pose/3','Unreal_F1_Actor/3','autorouting','on');
    try,set_param([newMdl '/Unreal_F1_Actor'],'PassVehMesh','Formula student vehicle');catch,end
    % Do NOT set Custom before the Unreal mesh has been imported.
    if ~isempty(customMeshPath)
        try
            set_param([newMdl '/Unreal_F1_Actor'],'PassVehMesh','Custom');
            vp=get_param([newMdl '/Unreal_F1_Actor'],'DialogParameters');
            choices={'VehMeshPath','MeshPath','CustomMeshPath'};
            for j=1:numel(choices)
                if isfield(vp,choices{j})
                    set_param([newMdl '/Unreal_F1_Actor'],choices{j},char(customMeshPath));
                    break;
                end
            end
        catch ME
            warning('F1UE:CustomMesh','Cannot set custom mesh automatically: %s',ME.message);
        end
    end
    set_param(newMdl,'StopTime','60');
    save_system(newMdl,newfile);
catch ME
    close_system(newMdl,0);
    rethrow(ME);
end
fprintf('\n[F1UE] MODEL CREATED: %s\n',newfile);
fprintf('[F1UE] Driver X,Y,Yaw -> Simulation 3D vehicle.\n');
fprintf('[F1UE] Scene and actor settings must be configured for installed scene/assets.\n');
fprintf('[F1UE] Not connected to custom Hockenheim Unreal project until imported.\n');
open_system(newMdl);
end

function path = searchBlock(displayName)
path='';
libs={'sl3dlib','sl3d','sim3d','vdynblks','driving','drivinglib', ...
      'aeroblks','robotics','simulink3d'};
for i=1:numel(libs)
    try
        load_system(libs{i});
        found=find_system(libs{i},'FollowLinks','off','LookUnderMasks','all', ...
            'MatchFilter',@Simulink.match.allVariants, 'Name',displayName);
        if ~isempty(found)
            path=found{1};return;
        end
    catch
    end
end
end
