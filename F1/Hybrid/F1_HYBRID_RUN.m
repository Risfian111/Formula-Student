function F1_HYBRID_RUN(varargin)
% F1_HYBRID_RUN Start original Simscape Multibody sm_car with V12 live world.
% Examples:
%   F1_HYBRID_RUN('Scenery',true)
%   F1_HYBRID_RUN('Pace',1,'StopTime',90,'Scenery',true)
%   F1_HYBRID_RUN('Alignment','start','WheelRateUnit','rpm')
p=inputParser;
addParameter(p,'Pace',1,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>0);
addParameter(p,'StopTime',[],@(x)isempty(x)||(isnumeric(x)&&isscalar(x)&&x>0));
addParameter(p,'Scenery',true,@(x)islogical(x)||isnumeric(x));
addParameter(p,'Alignment','direct',@(x)any(strcmpi(char(x),{'direct','start'})));
addParameter(p,'WheelRateUnit','rpm',@(x)any(strcmpi(char(x),{'rpm','rad/s','rps'})));
parse(p,varargin{:});
root=fileparts(mfilename('fullpath'));
cf=fullfile(root,'F1_HYBRID_CONFIG.mat');
assert(isfile(cf),'F1Hybrid:MissingConfig','Run INSTALL_F1_HYBRID_R2025b first.');
tmp=load(cf,'cfg');cfg=tmp.cfg;
cfg.scenery=logical(p.Results.Scenery);
cfg.alignment=char(p.Results.Alignment);
cfg.wheelRateUnit=char(p.Results.WheelRateUnit);
save(cf,'cfg');
cfg.v9Root=fullfile(fileparts(fileparts(root)),'F1','Viewer');
cfg.smCarRoot=root;
phase3=fullfile(cfg.v9Root,'10_Phase3');
assert(isfile(fullfile(phase3,'f1_v11_viewer.m')),'F1Hybrid:MissingV12', ...
    'V12 viewer not found at %s',phase3);
addpath(root,phase3,'-begin');
cfgDir=fullfile(root,'Scripts_Data');
if isfolder(cfgDir), addpath(genpath(cfgDir),'-begin'); end
libDir=fullfile(root,'Libraries');
if isfolder(libDir), addpath(genpath(libDir),'-end'); end
rehash;
file=fullfile(root,'sm_car.slx');
assert(isfile(file),'F1Hybrid:MissingModel','Missing sm_car.slx at %s',file);
% Do not launch a copied sm_car from a different project.
if bdIsLoaded('sm_car')
    opened=get_param('sm_car','FileName');
    assert(strcmpi(char(opened),file),'F1Hybrid:WrongModel', ...
        'Another sm_car is loaded: %s. Close it first.',char(opened));
else
    load_system(file);
end
state=get_param('sm_car','SimulationStatus');
assert(strcmp(state,'stopped'),'F1Hybrid:AlreadyRunning', ...
    'Stop the sm_car simulation before starting the hybrid viewer.');
blk='sm_car/Visualization/F1_HYBRID_MULTIBODY_TO_V12';
assert(getSimulinkBlockHandle(blk)>0,'F1Hybrid:NoBridge', ...
    'Bridge block missing. Run INSTALL_F1_HYBRID_R2025b first.');
set_param('sm_car','SimulationMode','normal');
if ~isempty(p.Results.StopTime)
    set_param('sm_car','StopTime',num2str(p.Results.StopTime));
end
try
    set_param('sm_car','EnablePacing','on','PacingRate',num2str(p.Results.Pace));
catch ME
    warning('F1Hybrid:Pacing','Pacing unavailable; model can still run: %s',ME.message);
end
f1_hybrid_bridge('reset');
f1_hybrid_bridge('create');
open_system('sm_car');
fprintf('[F1 HYBRID] Running the ORIGINAL sm_car Simscape Multibody model.\n');
fprintf('[F1 HYBRID] V12 is a LIVE VIEWER of measured Simscape pose/wheel rates.\n');
fprintf('[F1 HYBRID] Driver inputs still come from sm_car Driver/Controller.\n');
fprintf('[F1 HYBRID] V12 keyboard throttle/steering does not command Multibody.\n');
set_param('sm_car','SimulationCommand','start');
end
