function report = check_Unreal_Toolboxes()
% Tools/products on local system; does not trigger an install.
fprintf('MATLAB release: %s\n',version('-release'));
toolboxNames={'Simulink','Simscape','Simscape Multibody','Simulink 3D Animation', ...
    'Vehicle Dynamics Blockset','Automated Driving Toolbox','Stateflow'};
v=ver;
report=struct();
for k=1:numel(toolboxNames)
    tf=any(strcmp({v.Name},toolboxNames{k}));
    key=matlab.lang.makeValidName(toolboxNames{k});
    report.(key)=tf;
    fprintf('%-31s : %s\n',toolboxNames{k},mat2str(tf));
end
fprintf('Note: installed does NOT imply available network/support-package/license access.\n');
end
