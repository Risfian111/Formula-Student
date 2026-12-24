function model=f1_v11_build_live()
% Builds a NEW normal-mode Simulink model, separate from V9 and sm_car.
% Requires V9 Phase 1's fixed-size f1_vehicle_dynamics_sfun_v9.
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'), ...
    fullfile(root,'03_Simulink_Builder'),fullfile(root,'10_Phase3'));
assert(exist('f1_vehicle_dynamics_sfun_v9','file')==2, ...
    'Install the V9 S-Function fix before building V11.');
assert(exist('f1_rhs_core','file')==2 && exist('f1_driver_track','file')==2, ...
    'Original V9 dynamics and path-following controller are missing.');
model='F1_Live_Simulator_R2025b';
file=fullfile(root,'10_Phase3',[model '.slx']);
if bdIsLoaded(model)
    if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
        error('F1V11:Running','Stop the current V11 simulation before rebuilding.');
    end
    if strcmp(get_param(model,'Dirty'),'on')
        error('F1V11:Unsaved','Save your changes separately before rebuilding.');
    end
    close_system(model,0);
end
if isfile(file)
    backup=fullfile(root,'10_Phase3','backups');
    if ~isfolder(backup),mkdir(backup);end
    dest=fullfile(backup,[model '_' datestr(now,'yyyymmdd_HHMMSS') '.slx']);
    [ok,msg]=copyfile(file,dest);assert(ok,'Backup failed: %s',msg);
end
load_system('simulink');
new_system(model);
try
    set_param(model,'Solver','ode23tb','SolverType','Variable-step', ...
        'MaxStep','0.02','RelTol','1e-5','AbsTol','1e-6', ...
        'SimulationMode','normal','StopTime','220', ...
        'SaveTime','on','TimeSaveName','tout');
    add_block('simulink/Sources/Clock',[model '/Clock'], ...
        'Position',[55 70 85 94]);
    add_block('simulink/Signal Routing/Mux',[model '/Time_And_States'], ...
        'Inputs','2','Position',[125 63 130 133]);
    add_block('simulink/User-Defined Functions/Level-2 MATLAB S-Function', ...
        [model '/Autopilot_Manual_Driver'],'FunctionName','f1_v11_driver_sfun', ...
        'Position',[178 78 355 126]);
    add_block('simulink/Signal Routing/Mux',[model '/States_And_Controls'], ...
        'Inputs','2','Position',[422 156 427 228]);
    add_block('simulink/User-Defined Functions/Level-2 MATLAB S-Function', ...
        [model '/Nonlinear_F1_Dynamics'], ...
        'FunctionName','f1_vehicle_dynamics_sfun_v9', ...
        'Position',[482 154 665 208]);
    P=f1_parameters_2026();
    x0=zeros(14,1);x0(4)=P.initialSpeed;
    x0(11:14)=P.initialSpeed./P.wheelRadius;
    add_block('simulink/Continuous/Integrator',[model '/14_State_Integrator'], ...
        'InitialCondition',mat2str(x0,15), ...
        'Position',[720 149 754 212]);
    add_block('simulink/User-Defined Functions/Level-2 MATLAB S-Function', ...
        [model '/LIVE_3D_STREAM'], ...
        'FunctionName','f1_v11_live_sink_sfun', ...
        'Position',[510 306 676 362]);
    add_block('simulink/Sinks/Terminator',[model '/Live_Speed_Terminator'], ...
        'Position',[728 325 752 345]);
    add_block('simulink/Sinks/To Workspace',[model '/F1_Live_States'], ...
        'VariableName','F1_live_states', 'SaveFormat','Structure With Time', ...
        'Position',[826 115 937 146]);
    add_block('simulink/Sinks/To Workspace',[model '/F1_Live_Controls'], ...
        'VariableName','F1_live_controls', 'SaveFormat','Structure With Time', ...
        'Position',[371 30 491 57]);
    add_line(model,'Clock/1','Time_And_States/1','autorouting','on');
    add_line(model,'14_State_Integrator/1','Time_And_States/2','autorouting','on');
    add_line(model,'Time_And_States/1','Autopilot_Manual_Driver/1','autorouting','on');
    add_line(model,'Autopilot_Manual_Driver/1','States_And_Controls/2','autorouting','on');
    add_line(model,'Autopilot_Manual_Driver/1','F1_Live_Controls/1','autorouting','on');
    add_line(model,'14_State_Integrator/1','States_And_Controls/1','autorouting','on');
    add_line(model,'States_And_Controls/1','Nonlinear_F1_Dynamics/1','autorouting','on');
    add_line(model,'States_And_Controls/1','LIVE_3D_STREAM/1','autorouting','on');
    add_line(model,'Nonlinear_F1_Dynamics/1','14_State_Integrator/1','autorouting','on');
    add_line(model,'14_State_Integrator/1','F1_Live_States/1','autorouting','on');
    add_line(model,'LIVE_3D_STREAM/1','Live_Speed_Terminator/1','autorouting','on');
    set_param(model,'Description', ...
        ['Phase 3 V11 live simulator: V9 physics, driver switchable auto/manual, ' ...
         'MATLAB 3D live state streaming. Visual-only scenery.']);
    save_system(model,file);
    fprintf('[F1 V11] BUILT: %s\n',file);
    fprintf('[F1 V11] Driver 15->3, dynamics 17->14, live stream 17->1.\n');
    fprintf('[F1 V11] Original V9 model and sm_car.slx are untouched.\n');
    open_system(model);
catch ME
    if bdIsLoaded(model),close_system(model,0);end
    rethrow(ME);
end
end
