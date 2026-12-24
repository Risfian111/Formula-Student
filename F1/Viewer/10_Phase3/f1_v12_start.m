function f1_v12_start(varargin)
% F1_V12_START live simulator V11 physics + V12 crowd circuit assets.
% Installed ONLY to .../F1_Grand_Project_R2025b/10_Phase3.
% Avoids calling old V11 extracted ZIP copy or rebuilding a dirty model.
phase3=fileparts(mfilename('fullpath'));
root=fileparts(phase3);
assert(isfile(fullfile(root,'02_Dynamics','f1_rhs_core.m')), ...
  'F1V12:WrongRuntime', ...
  ['This function must run from the installed V9 project folder 10_Phase3.\n' ...
   'Run INSTALL_PHASE4_V12_FIXED in the V12 repair package first.']);
assert(isfile(fullfile(phase3,'assets','f1_v10_visual_assets.mat')), ...
  'F1V12:AssetsMissing','V12 assets are missing. Reinstall V12 repair package.');
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'), ...
    fullfile(root,'03_Simulink_Builder'),phase3,'-begin');

p=inputParser;
addParameter(p,'Pace',2,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>0);
addParameter(p,'Duration',220,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>0);
addParameter(p,'Scenery',true,@(x)islogical(x)||isnumeric(x));
parse(p,varargin{:});

model='F1_Live_Simulator_R2025b';
file=fullfile(phase3,[model '.slx']);
% If wrong copy of same-name model is loaded, do not silently overwrite it.
if bdIsLoaded(model)
    openFile=get_param(model,'FileName');
    if ~isempty(openFile) && ~strcmpi(char(openFile),file)
        error('F1V12:WrongModelOpened', ...
         ['A model of the same name is already open from ANOTHER folder:\n%s\n' ...
          'V12 expects:\n%s\nSave your edits to a separate file and close the wrong model, then retry.'], ...
          char(openFile),file);
    end
    if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
        error('F1V12:AlreadyRunning', ...
              'Stop the running/paused F1 simulator before restarting.');
    end
end
if ~isfile(file)
    if bdIsLoaded(model) && strcmp(get_param(model,'Dirty'),'on')
        error('F1V12:DirtyModelNoFile', ...
         ['Model is open with unsaved changes, and the expected .slx does not exist.\n' ...
          'Use Save As to preserve your changes, then close the model before retrying.']);
    end
    fprintf('[F1 V12] Existing live .slx not found: building it once in correct V9 root.\n');
    f1_v11_build_live();
elseif ~bdIsLoaded(model)
    load_system(file);
end
set_param(model,'StopTime',num2str(p.Results.Duration));
try
    set_param(model,'EnablePacing','on','PacingRate',num2str(p.Results.Pace));
catch ME
    warning('F1V12:Pacing','Pacing could not be configured: %s',ME.message);
end
f1_v11_viewer('create',logical(p.Results.Scenery));
open_system(model);
fprintf('[F1 V12] LIVE WORLD running for %.0f simulation seconds.\n',p.Results.Duration);
fprintf('[F1 V12] Track scenery from: %s\n',fullfile(phase3,'assets'));
fprintf('[F1 V12] Keyboard controls and HUD unchanged from V11.\n');
set_param(model,'SimulationCommand','start');
end
