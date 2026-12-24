function f1_v11_start(varargin)
% START LIVE 3D SIMULATOR with autopilot; use keys/sliders to drive manually.
% f1_v11_start('Pace',2,'Duration',220,'Scenery',true)
p=inputParser;
addParameter(p,'Pace',2,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>0);
addParameter(p,'Duration',220,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>0);
addParameter(p,'Scenery',true,@(x)islogical(x)||isnumeric(x));
parse(p,varargin{:});
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'), ...
    fullfile(root,'03_Simulink_Builder'),fullfile(root,'10_Phase3'));
model='F1_Live_Simulator_R2025b';
file=fullfile(root,'10_Phase3',[model '.slx']);
if ~isfile(file)
    f1_v11_build_live();
elseif ~bdIsLoaded(model)
    load_system(file);
end
state=get_param(model,'SimulationStatus');
assert(strcmp(state,'stopped'), ...
    'F1 V11 simulator is already running or paused. Stop it in Simulink before restarting.');
set_param(model,'StopTime',num2str(p.Results.Duration));
try
    set_param(model,'EnablePacing','on','PacingRate',num2str(p.Results.Pace));
    fprintf('[F1 V11] Simulink pacing = %.2fx simulation-time / wall-time.\n',p.Results.Pace);
catch ME
    warning('F1V11:Pacing','Pacing setup failed; use Simulink Run > Simulation Pacing: %s',ME.message);
end
f1_v11_viewer('create',p.Results.Scenery);
open_system(model);
fprintf('[F1 V11] Starting LIVE simulator, %.0f simulation seconds.\n',p.Results.Duration);
fprintf('[F1 V11] Click 3D window; press A for MANUAL, arrows to steer/accelerate/brake, C for camera.\n');
fprintf('[F1 V11] If it feels sluggish, reduce scenery or increase pacing; true real-time is NOT guaranteed.\n');
set_param(model,'SimulationCommand','start');
end
