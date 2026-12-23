function report=F1_V14J_diagnostics()
% Read-only probe of MATLAB R2025b Simscape block masks/ports.
load_system('sm_lib');
probe='F1_V14J_Mask_Probe';
assert(~bdIsLoaded(probe),'Close %s before diagnostics.',probe);
new_system(probe);
cleanup=onCleanup(@()closeProbe(probe));
blocks={ ...
    'sm_lib/Forces and Torques/External Force and Torque', ...
    'sm_lib/Frames and Transforms/Transform Sensor'};
labels={'ExternalForce','TransformSensor'};
report=struct();
for k=1:numel(blocks)
    b=[probe '/' labels{k}];
    add_block(blocks{k},b,'Position',[80,70+130*k,260,140+130*k]);
    p=fieldnames(get_param(b,'DialogParameters'));
    props=simscape.connectionPortProperties(b);
    names=string({props.Name});
    fprintf('\n[V14J PROBE] %s mask fields:\n  %s\n',labels{k},strjoin(p,', '));
    fprintf('[V14J PROBE] %s ports: %s\n',labels{k},strjoin(cellstr(names),', '));
    report.(labels{k})=struct('maskFields',{p},'portNames',names);
end
fprintf('\n[V14J] Diagnostic completed without changing project files.\n');
end
function closeProbe(probe)
if bdIsLoaded(probe),close_system(probe,0);end
end
