function mdl = build_F1_Simulink_R2025b(mode)
% Generate a NEW self-contained vehicle dynamics model in MATLAB R2025b.
% Model uses MATLAB Function blocks and Simulink Integrator; it does NOT
% overwrite or falsely claim to convert legacy FSAE Multibody sm_car.slx.
if nargin<1,mode='Demo';end
assert(any(strcmpi(mode,{'Demo','Track'})),'Mode must be Demo or Track');
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'));
addpath(fullfile(root,'02_Dynamics'));
mdl='F1_Racing_Dynamics_R2025b';
out=fullfile(root,'03_Simulink_Builder',[mdl '.slx']);
if bdIsLoaded(mdl)
    error('F1:ModelOpen','Close %s before rebuilding.',mdl);
end
if exist(out,'file')
    backup=fullfile(root,'08_Results',[mdl '_previous_' datestr(now,'yyyymmdd_HHMMSS') '.slx']);
    copyfile(out,backup);
    delete(out);  % model name may be on MATLAB search path
end
load_system('simulink');
new_system(mdl);
set_param(mdl,'Solver','ode23tb','SolverType','Variable-step', ...
    'MaxStep','0.02','RelTol','1e-5','AbsTol','1e-6','StopTime','60', ...
    'SaveTime','on','TimeSaveName','tout');
add_block('simulink/Sources/Clock',[mdl '/Clock'],'Position',[50 80 90 110]);
add_block('simulink/User-Defined Functions/MATLAB Function', ...
    [mdl '/Driver_Inputs'],'Position',[135 65 255 130]);
add_block('simulink/Signal Routing/Mux',[mdl '/Driver_Time_And_State'], ...
    'Inputs','2','Position',[90 60 95 130]);
add_block('simulink/Signal Routing/Mux',[mdl '/State_And_Control'], ...
    'Inputs','2','Position',[345 140 350 205]);
add_block('simulink/User-Defined Functions/MATLAB Function', ...
    [mdl '/Nonlinear_F1_Vehicle_Dynamics'], 'Position',[400 148 590 198]);
P=f1_parameters_2026();
x0=zeros(14,1);
x0(4)=P.initialSpeed;
x0(11:14)=P.initialSpeed./P.wheelRadius;
add_block('simulink/Continuous/Integrator',[mdl '/14_State_Integrator'], ...
    'InitialCondition',mat2str(x0,14), 'Position',[670 140 700 200]);
add_block('simulink/Sinks/To Workspace',[mdl '/F1_States'], ...
    'VariableName','F1_states','SaveFormat','Structure With Time', ...
    'Position',[790 135 900 175]);
add_block('simulink/Sinks/To Workspace',[mdl '/F1_Driver'], ...
    'VariableName','F1_driver','SaveFormat','Structure With Time', ...
    'Position',[285 35 395 65]);
add_block('simulink/Sinks/Scope',[mdl '/States_Scope'], ...
    'Position',[790 220 830 250]);
add_line(mdl,'Clock/1','Driver_Time_And_State/1','autorouting','on');
add_line(mdl,'14_State_Integrator/1','Driver_Time_And_State/2','autorouting','on');
add_line(mdl,'Driver_Time_And_State/1','Driver_Inputs/1','autorouting','on');
add_line(mdl,'Driver_Inputs/1','State_And_Control/2','autorouting','on');
add_line(mdl,'Driver_Inputs/1','F1_Driver/1','autorouting','on');
add_line(mdl,'14_State_Integrator/1','State_And_Control/1','autorouting','on');
add_line(mdl,'State_And_Control/1','Nonlinear_F1_Vehicle_Dynamics/1','autorouting','on');
add_line(mdl,'Nonlinear_F1_Vehicle_Dynamics/1','14_State_Integrator/1','autorouting','on');
add_line(mdl,'14_State_Integrator/1','F1_States/1','autorouting','on');
add_line(mdl,'14_State_Integrator/1','States_Scope/1','autorouting','on');
% MATLAB Function block scripts: vector inputs and 14-vector derivative output.
rt=sfroot;
c=rt.find('-isa','Stateflow.EMChart','Path',[mdl '/Driver_Inputs']);
if isempty(c),error('F1:Stateflow','Cannot find Driver_Inputs MATLAB Function chart');end
if strcmpi(mode,'Track')
    driverCall='cmd = f1_driver_track(z(1),z(2:15));';
    set_param(mdl,'StopTime','220');
else
    driverCall='cmd = f1_driver_profile(z(1));';
end
c.Script=sprintf([ ...
    'function cmd = Driver_Inputs(z)\n' ...
    '%%#codegen\n' ...
    '%s\n' ...
    'end\n'],driverCall);
c2=rt.find('-isa','Stateflow.EMChart','Path',[mdl '/Nonlinear_F1_Vehicle_Dynamics']);
if isempty(c2),error('F1:Stateflow','Cannot find F1_Dynamics MATLAB Function chart');end
c2.Script=sprintf([ ...
    'function dx = Nonlinear_F1_Vehicle_Dynamics(input)\n' ...
    '%%#codegen\n' ...
    's = input(1:14);\n' ...
    'cmd = input(15:17);\n' ...
    'P = f1_parameters_2026();\n' ...
    'dx = f1_rhs_core(s,cmd,P);\n' ...
    'end\n']);
set_param(mdl,'Description', ...
    'Nonlinear F1 concept dynamics: 4 wheels, aerodynamic load, tire friction, roll/pitch; R2025b');
save_system(mdl,out);
open_system(mdl);
fprintf('\n[F1] BUILT: %s\n',out);
fprintf('[F1] State order: X Y yaw vx vy yawRate roll rollRate pitch pitchRate wFL wFR wRL wRR.\n');
fprintf('[F1] Mode: %s. This NEW model is independent from the FSAE sm_car.slx.\n',mode);
end
