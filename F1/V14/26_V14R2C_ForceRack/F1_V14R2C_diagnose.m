function D = F1_V14R2C_diagnose(root)
% READ-ONLY: inspect exact R2B source joint, relevant ports, and R2C output.
if nargin<1 || isempty(root), root=fileparts(fileparts(mfilename('fullpath'))); end
root=F1_V14R2C_setup(root);
res=fullfile(root,'04_Results');
mdl='F1_V14R2B_ALL_PhysicalRack';
file=fullfile(res,[mdl '.slx']);
assert(isfile(file),'R2B SLX does not exist: %s',file);
wasLoaded=bdIsLoaded(mdl);
if ~wasLoaded, load_system(file); end
try
    block=[mdl '/V14R2B_Rack_Prismatic'];
    D=struct('sourceFile',file, ...
        'motion',get_param(block,'MotionActuationMode'), ...
        'force',get_param(block,'TorqueActuationMode'), ...
        'r2cExists',isfile(fullfile(res,'F1_V14R2C_ALL_ForceRack.slx')));
    prop=simscape.connectionPortProperties(block);
    D.jointPorts=cellstr(string({prop.Name}));
    fprintf('\n=== V14R2C READ-ONLY DIAGNOSTIC ===\n');
    fprintf('R2B file: %s\n',D.sourceFile);
    fprintf('Joint Motion=%s; Force=%s\n',D.motion,D.force);
    fprintf('Joint ports: %s\n',strjoin(D.jointPorts,', '));
    fprintf('R2C candidate exists: %d\n',D.r2cExists);
    fprintf('[SAFE] No model changed or saved.\n');
catch ME
    if ~wasLoaded, close_system(mdl,0); end
    rethrow(ME);
end
if ~wasLoaded, close_system(mdl,0); end
end
