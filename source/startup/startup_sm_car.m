function startup_sm_car
% Startup file for sm_car.slx Example
% Copyright 2019-2026 The MathWorks, Inc.

curr_proj = simulinkproject;
cd(curr_proj.RootFolder);

% Add folders with Simscape Multibody tire subsystem to path
% if MATLAB version R2021b or higher
if verLessThan('matlab', '9.11')
    addpath([curr_proj.RootFolder filesep 'Libraries' filesep 'Vehicle' filesep 'Tire' filesep 'MFMbody' filesep 'MFMbody_None']);
else
    addpath([curr_proj.RootFolder filesep 'Libraries' filesep 'Vehicle' filesep 'Tire' filesep 'MFMbody' filesep 'MFMbody']);
end

%% Load visualization and other parameters in workspace
Visual = sm_car_param_visual('default',false);
assignin('base','Visual',Visual);

%% Create .mat files with Vehicle structure presets
evalin('base','Vehicle_data_dwishbone')

%% Load Initial Vehicle state database
evalin('base','Init_data_hockenheim_f')

%% Load Maneuver database
MDataList = dir('**/Maneuver_data*.m');
for j= 1:length(MDataList)
    eval(MDataList(j).name(1:end-2))
    MDatabase.(Maneuver.Type).Sedan_Hamba = Maneuver;
end
assignin('base','MDatabase',MDatabase)
evalin('base','Maneuver_data_hockenheim_f')
    

%% Load Driver database
sm_car_gen_driver_database;
evalin('base','Driver = DDatabase.CRG_Hockenheim.FSAE_Achilles;');

%% Load Camera Frame Database
CDatabase.Camera = sm_car_gen_camera_database;
assignin('base','CDatabase',CDatabase)

%% Load driving surface parameters
Scene = sm_car_import_scene_data;
assignin('base','Scene',Scene);

%% Load control parameters
Control = sm_car_import_control_param;
Control.TrqVec = Control.Ideal_L1_R1_L2_R2_achilles;
assignin('base','Control',Control);

%% Create custom components for drag calculation
custom_code = dir('**/custom_abs.ssc');
cd(custom_code.folder)
ssc_build
cd(fileparts(which('sm_car.slx')))

%% Modify solver settings - patch from development
limitDerivativePerturbations()
daesscSetMultibody()

% FS01 initializes here. START_FS owns build and simulation.
end
