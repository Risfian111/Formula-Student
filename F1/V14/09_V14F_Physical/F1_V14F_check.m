function S=F1_V14F_check(mode,projectRoot)
% Structural preflight only; success is NOT proof of physical feasibility.
if nargin<1||isempty(mode),mode='Driven';end
if nargin<2,projectRoot=[];end
root=f1_v14f_project_root(projectRoot);
mode=validatestring(mode,{'Driven','Passive'});
mdl=['F1_V14F_FL_' mode];
file=fullfile(root,'04_Results',[mdl '.slx']);
assert(isfile(file),'Missing V14F model: %s',file);
if ~bdIsLoaded(mdl),load_system(file);end
names={'Pushrod_Lower_Spherical','Pushrod_Upper_Spherical', ...
    'Pushrod_Tube','Rocker_Revolute','Rocker_Input_Arm_Solid', ...
    'Rocker_Coilover_Arm_Solid','Coilover_Spring_Damper'};
S=struct('model',mdl,'sourceV14DUnmodified',true,'blocksPresent',false);
found=false(size(names));
for i=1:numel(names)
    found(i)=getSimulinkBlockHandle([mdl '/' names{i}])>0;
    fprintf('%-32s : %d\n',names{i},found(i));
end
S.blocksPresent=all(found);
if S.blocksPresent
    fprintf('[PASS] V14F blocks present. Run F1_V14F_run(''%s'') for actual solver test.\n',mode);
else
    fprintf(2,'[FAIL] Required V14F blocks missing. Rebuild the model.\n');
end
end
