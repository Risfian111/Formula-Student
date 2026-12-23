function mdl = build_F1_legacy_Simulink_no_Stateflow(mode)
% Fallback for systems without Stateflow using deprecated Interpreted MATLAB Fcn.
% Supported in R2025b, Normal simulation mode only, slower than MATLAB Function.
if nargin<1,mode='Demo';end
assert(any(strcmpi(mode,{'Demo','Track'})),'Mode must be Demo or Track');
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'));
mdl='F1_Racing_Dynamics_Legacy';
out=fullfile(root,'03_Simulink_Builder',[mdl '.slx']);
assert(~bdIsLoaded(mdl),'Close F1_Racing_Dynamics_Legacy model before rebuild.');
if isfile(out)
    copyfile(out,fullfile(root,'08_Results',['Legacy_previous_' datestr(now,'yyyymmdd_HHMMSS') '.slx']));
    delete(out);
end
load_system('simulink');new_system(mdl);
set_param(mdl,'Solver','ode23tb','SolverType','Variable-step', ...
    'MaxStep','0.02','StopTime','60','RelTol','1e-5');
add_block('simulink/Sources/Clock',[mdl '/Clock'],'Position',[30 40 70 80]);
add_block('simulink/Signal Routing/Mux',[mdl '/TimeStateMux'],'Inputs','2', ...
    'Position',[130 40 135 115]);
add_block('simulink/Signal Routing/Mux',[mdl '/StateControlMux'],'Inputs','2', ...
    'Position',[365 120 370 205]);
lib='simulink/User-Defined Functions/MATLAB Fcn';
try
    add_block(lib,[mdl '/Driver'],'Position',[190 40 320 110]);
    add_block(lib,[mdl '/Dynamics'],'Position',[440 130 600 190]);
catch
    close_system(mdl,0);
    error('F1:LegacyBlockMissing', ...
        'Deprecated Interpreted MATLAB Fcn block not found. Install Stateflow instead.');
end
if strcmpi(mode,'Track')
    f='f1_driver_interpreted_track';
    set_param(mdl,'StopTime','220');
else
    f='f1_driver_interpreted_demo';
end
set_param([mdl '/Driver'],'MATLABFcn',f,'OutputDimensions','3','Output1D','on');
set_param([mdl '/Dynamics'],'MATLABFcn','f1_rhs_interpreted', ...
    'OutputDimensions','14','Output1D','on');
P=f1_parameters_2026(); x0=zeros(14,1);
x0(4)=P.initialSpeed; x0(11:14)=P.initialSpeed./P.wheelRadius;
add_block('simulink/Continuous/Integrator',[mdl '/VehicleStates'], ...
    'InitialCondition',mat2str(x0,14),'Position',[670 130 695 190]);
add_block('simulink/Sinks/To Workspace',[mdl '/LogStates'], ...
    'SaveFormat','Structure With Time','VariableName','F1_states', ...
    'Position',[770 130 885 175]);
add_line(mdl,'Clock/1','TimeStateMux/1');
add_line(mdl,'VehicleStates/1','TimeStateMux/2');
add_line(mdl,'TimeStateMux/1','Driver/1');
add_line(mdl,'Driver/1','StateControlMux/2');
add_line(mdl,'VehicleStates/1','StateControlMux/1');
add_line(mdl,'StateControlMux/1','Dynamics/1');
add_line(mdl,'Dynamics/1','VehicleStates/1');
add_line(mdl,'VehicleStates/1','LogStates/1');
save_system(mdl,out);open_system(mdl);
fprintf('F1 fallback model: %s\n',out);
fprintf('INTERPRETED mode is slow and not suitable for code generation.\n');
end
