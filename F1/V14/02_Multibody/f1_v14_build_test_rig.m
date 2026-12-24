function modelPath = f1_v14_build_test_rig()
% Build a four-corner physically-jointed *suspension bench* in a NEW model.
% NO road contact, no full double-wishbone, and chassis is fixed to world.
% It demonstrates F1-scale wheel positions and passive spring/damper behavior.
% Existing sm_car, F1 V9, and Hybrid V13 models are NEVER overwritten.
P = f1_v14_params();
load_system('sm_lib');
mdl='F1_V14_4Corner_Suspension_Bench';
folder=fullfile(fileparts(fileparts(mfilename('fullpath'))),'04_Results');
if ~isfolder(folder),mkdir(folder);end
modelPath=fullfile(folder,[mdl '.slx']);
if bdIsLoaded(mdl)
    error('F1V14:ModelOpen','Model %s is open. Close it before generating a new bench.',mdl);
end
if isfile(modelPath)
    modelPath=fullfile(folder,[mdl '_' datestr(now,'yyyymmdd_HHMMSS') '.slx']);
end
new_system(mdl);
try
    set_param(mdl,'StopTime','2','Solver','ode15s','SolverType','Variable-step');
    WF=[mdl '/World'];
    MC=[mdl '/Mechanism_Gravity'];
    CH=[mdl '/Chassis_Reference'];
    CB=[mdl '/Chassis_Body_FIXED'];
    add_block('sm_lib/Frames and Transforms/World Frame',WF,'Position',[40 230 95 280]);
    add_block('sm_lib/Utilities/Mechanism Configuration',MC,'Position',[40 330 100 380]);
    add_block('sm_lib/Frames and Transforms/Rigid Transform',CH,'Position',[175 210 260 270]);
    set_param(CH,'TranslationMethod','Cartesian','TranslationCartesianOffset', ...
        mat2str([0 0 P.cgHeight_m],10));
    add_block('sm_lib/Body Elements/Brick Solid',CB,'Position',[340 205 435 275]);
    setupBrick(CB,[P.bodyLength_m P.bodyWidth_m P.bodyHeight_m],P.massSprung_kg,[.05 .10 .20]);
    connectRightLeft(mdl,WF,CH);
    connectRightRight(mdl,CH,CB);
    connectToConfig(mdl,WF,MC);
    SC = [mdl '/Solver_Configuration'];

add_block('nesl_utility/Solver Configuration',SC, ...
    'Position',[40 420 130 475]);

pSC = get_param(SC,'PortHandles');
pWF = get_param(WF,'PortHandles');

add_line(mdl,pWF.RConn(1),pSC.RConn(1), ...
    'autorouting','on');
    ids={'FL','FR','RL','RR'};
    x=[P.frontAxleX_m P.frontAxleX_m P.rearAxleX_m P.rearAxleX_m];
    y=[P.frontTrack_m/2 -P.frontTrack_m/2 P.rearTrack_m/2 -P.rearTrack_m/2];
    widths=[P.frontTireWidth_m P.frontTireWidth_m P.rearTireWidth_m P.rearTireWidth_m];
    for i=1:4
        yy=80+(i-1)*190;
        % Each suspension joint is located at the correct wheel centre.
        offset=[x(i) y(i) P.tireRadius_m-P.cgHeight_m];
        rt=[mdl '/Mount_' ids{i}];
        pj=[mdl '/Vertical_Suspension_' ids{i}];
        wr=[mdl '/Wheel_Axis_' ids{i}];
        wh=[mdl '/Wheel_' ids{i}];
        add_block('sm_lib/Frames and Transforms/Rigid Transform',rt, ...
            'Position',[520 yy 600 yy+55]);
        set_param(rt,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(offset,10));
        add_block('sm_lib/Joints/Prismatic Joint',pj, ...
            'Position',[665 yy 750 yy+65]);
        setupSuspension(pj,P,i);
        add_block('sm_lib/Frames and Transforms/Rigid Transform',wr, ...
            'Position',[815 yy 900 yy+55]);
        % Cylinder's native axis is Z; rotate +90 about X for transverse tire axis Y.
        set_param(wr, ...
    'RotationMethod','StandardAxis', ...
    'RotationStandardAxis','+X', ...
    'RotationAngle','90');
        add_block('sm_lib/Body Elements/Cylindrical Solid',wh, ...
            'Position',[960 yy 1055 yy+70]);
        setupCylinder(wh,P.tireRadius_m,widths(i),P.massUnsprungPerCorner_kg);
        connectRightLeft(mdl,CB,rt);
        connectRightLeft(mdl,rt,pj);
        connectRightLeft(mdl,pj,wr);
        connectRightRight(mdl,wr,wh);
    end
    set_param(mdl,'Description',sprintf(['F1 V14 4-corner mechanics BENCH. ' ...
      'Chassis WORLD-FIXED. Four prismatic spring/damper joints. ' ...
      'No tire-road contact or double-wishbone kinematics. ' ...
      'Wheelbase %.2f m.'],P.wheelbase_m));
    save_system(mdl,modelPath);
    fprintf('\n[V14] Physical four-corner bench created: %s\n',modelPath);
    fprintf('[V14] Open in Simulink. This is a test rig, NOT a full vehicle model.\n');
    open_system(mdl);
catch ME
    try, close_system(mdl,0); catch, end
    fprintf(2,'[V14] Builder failed at: %s\n',ME.message);
    fprintf(2,'[V14] The working V13 sm_car model has NOT been modified.\n');
    rethrow(ME);
end
end
function setupBrick(b,dim,mass,color)
set_param(b,'BrickDimensions',mat2str(dim,10), ...
 'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
 'Mass',num2str(mass,'%.12g'),'GraphicDiffuseColor',mat2str(color));
end
function setupCylinder(b,radius,width,mass)
set_param(b,'CylinderRadius',num2str(radius,'%.12g'), ...
 'CylinderLength',num2str(width,'%.12g'), ...
 'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
 'Mass',num2str(mass,'%.12g'),'GraphicDiffuseColor','[0.13 0.13 0.15]');
end
function setupSuspension(b,P,index)
if index<=2
    k=P.frontWheelRate_Npm; c=P.frontDamping_Nspm;
else
    k=P.rearWheelRate_Npm; c=P.rearDamping_Nspm;
end
fields=fieldnames(get_param(b,'DialogParameters'));
if ismember('SpringStiffness',fields)
    spring='SpringStiffness'; damp='DampingCoefficient'; eq='EquilibriumPosition';
elseif ismember('PzSpringStiffness',fields)
    spring='PzSpringStiffness'; damp='PzDampingCoefficient'; eq='PzEquilibriumPosition';
else
    error('F1V14:UnknownJointParameters', ...
      'Prismatic Joint spring/damper mask differs in R2025b; inspect get_param(block,''DialogParameters'').');
end
set_param(b,spring,num2str(k,'%.12g'),damp,num2str(c,'%.12g'));
if ismember(eq,fields),set_param(b,eq,'0');end
end
function connectRightLeft(mdl,left,right)
a=portHandle(left,'RConn',1);
b=portHandle(right,'LConn',1);
add_line(mdl,a,b,'autorouting','on');
end
function connectRightRight(mdl,left,right)
a=portHandle(left,'RConn',1);
b=portHandle(right,'RConn',1);
add_line(mdl,a,b,'autorouting','on');
end
function connectToConfig(mdl,world,mechanism)
base=portHandle(world,'RConn',1);
p=get_param(mechanism,'PortHandles');
if isfield(p,'RConn') && ~isempty(p.RConn)
    target=p.RConn(1);
elseif isfield(p,'LConn') && ~isempty(p.LConn)
    target=p.LConn(1);
else
    error('F1V14:MechanismPort','Mechanism Configuration has no exposed frame connector.');
end
add_line(mdl,base,target,'autorouting','on');
end
function h=portHandle(block,field,index)
p=get_param(block,'PortHandles');
assert(isfield(p,field) && numel(p.(field))>=index, ...
    'Required frame port missing: %s / %s',block,field);
h=p.(field)(index);
end
