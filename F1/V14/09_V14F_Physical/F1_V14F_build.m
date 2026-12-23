function result=F1_V14F_build(mode,projectRoot)
% F1_V14F_BUILD  Physical front-left suspension prototype for MATLAB R2025b.
%  F1_V14F_build('Driven') : use V14E controlled ±2deg lower pivot for kinematic verification.
%  F1_V14F_build('Passive'): use V14D with free motion, gravity, rocker spring/damper.
%
% Adds: MASSIVE pushrod with spherical joint at each end; a pivoting
% rocker on chassis; force-generating LINEAR coilover between rocker and chassis.
% Does not edit V14D, V14E, sm_car, or V13 hybrid.
if nargin<1||isempty(mode),mode='Driven';end
if nargin<2,projectRoot=[];end
mode=validatestring(mode,{'Driven','Passive'});
projectRoot=f1_v14f_project_root(projectRoot);
P=f1_v14f_config(projectRoot);
if strcmp(mode,'Driven')
    sourceName='F1_V14E_FL_ControlledMotion';
    mdl='F1_V14F_FL_Driven';
else
    sourceName='F1_V14D_FL_ClosedLoop';
    mdl='F1_V14F_FL_Passive';
end
rootOut=fullfile(projectRoot,'04_Results');
src=fullfile(rootOut,[sourceName '.slx']);
fileOut=fullfile(rootOut,[mdl '.slx']);
assert(isfile(src),'Source Simscape rig missing: %s',src);
assert(~bdIsLoaded(mdl),'Please close %s before rebuilding; preserve any edits separately.',mdl);
if isfile(fileOut)
    stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
    backup=fullfile(rootOut,[mdl '_backup_' stamp '.slx']);
    [ok,msg]=copyfile(fileOut,backup);
    assert(ok,'Backup before rebuild failed: %s',msg);
    fprintf('[V14F] Existing experiment backed up: %s\n',backup);
end
[ok,msg]=copyfile(src,fileOut,'f');
assert(ok,'Failed to create isolated experiment model: %s',msg);
load_system('sm_lib');
load_system('nesl_utility');
load_system(fileOut);
try
    % Orientation convention verified in V14D: joint z-axis -> world x via +Y 90.
    % Rocker pivot is a second 1-DOF revolute anchored to chassis.
    chassis=[mdl '/Fixed_Chassis'];
    lowerMoving=[mdl '/Lower_Frame_Back_To_XYZ'];
    assert(getSimulinkBlockHandle(chassis)>0,'Fixed_Chassis missing from source rig.');
    assert(getSimulinkBlockHandle(lowerMoving)>0,'Lower_Frame_Back_To_XYZ missing from source rig.');
    baseParams=f1_v14_params();
    cg=[0 0 baseParams.cgHeight_m];
    % 1) Lower-arm pushrod bracket frame.
    lowerPush=addRT('Pushrod_Lower_Eye_Frame',P.lowerPush-P.lowerIn,330,1020);
    join(lowerMoving,'RConn',lowerPush,'LConn');
    % 2) Chassis rocker mounting frame and rotational axis.
    rockerBase=addRT('Rocker_Mount_Frame',P.rockerPivot-cg,480,1160);
    join(chassis,'RConn',rockerBase,'LConn');
    rockerAxis=addRotation('Rocker_Pivot_Axis_ZtoX','+Y',90,620,1160);
    rockJ=place('sm_lib/Joints/Revolute Joint','Rocker_Revolute',770,1160);
    rockerRestore=addRotation('Rocker_Frame_Back_To_XYZ','+Y',-90,900,1160);
    join(rockerBase,'RConn',rockerAxis,'LConn');
    join(rockerAxis,'RConn',rockJ,'LConn');
    join(rockJ,'RConn',rockerRestore,'LConn');
    % Two rigid rocker arm segments: visual + inertia only.
    addRockerArm('Rocker_Input_Arm',P.rockerPushTip-P.rockerPivot,1110,1260,.75,[.36 .41 .48]);
    addRockerArm('Rocker_Coilover_Arm',P.rockerSpringTip-P.rockerPivot,1110,1420,.75,[.19 .24 .30]);
    rockerPush=addRT('Rocker_Pushrod_Eye_Frame',P.rockerPushTip-P.rockerPivot,1110,1020);
    join(rockerRestore,'RConn',rockerPush,'LConn');
    % 3) True rigid pushrod body between TWO spherical joints.
    lowBall=place('sm_lib/Joints/Spherical Joint','Pushrod_Lower_Spherical',510,970);
    upperBall=place('sm_lib/Joints/Spherical Joint','Pushrod_Upper_Spherical',1510,970);
    join(lowerPush,'RConn',lowBall,'LConn');
    rodEnd=addRT('Pushrod_Rigid_End_Frame',P.pushrodVector,1190,870);
    join(lowBall,'RConn',rodEnd,'LConn');
    join(rodEnd,'RConn',upperBall,'LConn');
    join(rockerPush,'RConn',upperBall,'RConn');
    % Rigid cylindrical material centered on the eye-to-eye axis.
    v=P.pushrodVector;
    theta=atan2d(-v(2),v(3));
    rodCenter=addRT('Pushrod_Body_Offset',v/2,820,800);
    set_param(rodCenter,'RotationMethod','StandardAxis', ...
        'RotationStandardAxis','+X','RotationAngle',num2str(theta,'%.14g'));
    rod=place('sm_lib/Body Elements/Cylindrical Solid','Pushrod_Tube',1010,790);
    set_param(rod,'CylinderRadius','.012', ...
        'CylinderLength',num2str(P.pushrodLength_m,'%.14g'), ...
        'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
        'Mass',num2str(P.pushrodMass_kg), ...
        'GraphicDiffuseColor','[.68 .70 .72]');
    join(lowBall,'RConn',rodCenter,'LConn');
    join(rodCenter,'RConn',rod,'RConn');
    % 4) Physical AXIAL spring and damper force between chassis and rocker.
    % This force pair directly affects rocker torque and wheel via pushrod.
    chassisSpring=addRT('Chassis_Coilover_Eye_Frame',P.chassisSpringMount-cg,480,1530);
    rockerSpring=addRT('Rocker_Coilover_Eye_Frame',P.rockerSpringTip-P.rockerPivot,1110,1600);
    coil=place('sm_lib/Forces and Torques/Spring and Damper Force','Coilover_Spring_Damper',1360,1520);
    setMask(coil,'NaturalLength',P.coiloverNominalLength_m);
    setMask(coil,'SpringStiffness',P.springStiffness_Npm);
    setMask(coil,'DampingCoefficient',P.damping_NsPm);
    join(chassis,'RConn',chassisSpring,'LConn');
    join(rockerRestore,'RConn',rockerSpring,'LConn');
    join(chassisSpring,'RConn',coil,'LConn');
    join(rockerSpring,'RConn',coil,'RConn');
    % Make driven source independent of base-workspace commands from prior runs.
    if strcmp(mode,'Driven')
        t=(0:.005:P.duration_s).';
        qcmd=deg2rad(P.excursion_deg)*sin(2*pi*t/P.duration_s).^3;
        assignin('base','F1_V14E_q_cmd',timeseries(qcmd,t));
    end
    set_param(mdl,'SolverType','Variable-step','Solver','ode15s', ...
        'StopTime',num2str(P.duration_s));
    set_param(mdl,'Description',sprintf(['V14F FL engineering rig (%s). ' ...
        'Rigid pushrod with two spherical joints; revolving rocker; ' ...
        'force-generating linear coilover. No road tire contact / push-pull steering. ' ...
        'Not validated F1 hardware.'],mode));
    save_system(mdl,fileOut);
    fprintf('[V14F] BUILT %s\n',fileOut);
    fprintf('[V14F] Physical pushrod %.1f mm, axial spring %.0f N/m, damping %.0f N*s/m\n', ...
        P.pushrodLength_m*1000,P.springStiffness_Npm,P.damping_NsPm);
    fprintf('[V14F] %s: NEXT F1_V14F_run(''%s'')\n',mode,mode);
    result=struct('model',mdl,'modelFile',fileOut,'mode',mode,'parameters',P, ...
        'status','Built structurally; run solver before claiming physical validity.');
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14F] Build error: %s\n',ME.message);
    fprintf(2,'[SAFE] Source V14D/V14E/sm_car files were not modified.\n');
    rethrow(ME);
end
    function b=place(lib,name,x,y)
        b=[mdl '/' name];
        add_block(lib,b,'Position',[x y x+110 y+60]);
    end
    function b=addRT(name,v,x,y)
        b=place('sm_lib/Frames and Transforms/Rigid Transform',name,x,y);
        set_param(b,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(v,13));
    end
    function b=addRotation(name,axis,angle,x,y)
        b=place('sm_lib/Frames and Transforms/Rigid Transform',name,x,y);
        set_param(b,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis',axis, ...
            'RotationAngle',num2str(angle));
    end
    function join(a,ap,b,bp)
        pa=get_param(a,'PortHandles'); pb=get_param(b,'PortHandles');
        assert(isfield(pa,ap)&&numel(pa.(ap))>=1,'Missing %s on %s',ap,a);
        assert(isfield(pb,bp)&&numel(pb.(bp))>=1,'Missing %s on %s',bp,b);
        add_line(mdl,pa.(ap)(1),pb.(bp)(1),'autorouting','on');
    end
    function addRockerArm(prefix,tipDelta,x,y,mass,color)
        halfTip=tipDelta/2;
        roff=addRT([prefix '_Center'],halfTip,x,y);
        set_param(roff,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis','+X', ...
            'RotationAngle',num2str(atan2d(tipDelta(3),tipDelta(2)),'%.14g'));
        joint=place('sm_lib/Body Elements/Brick Solid',[prefix '_Solid'],x+150,y);
        % Rough rectangular mass and graphic representation; no flex/compliance.
        set_param(joint,'BrickDimensions',mat2str([.055 max(norm(tipDelta),.11) .04],12), ...
            'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
            'Mass',num2str(mass), 'GraphicDiffuseColor',mat2str(color));
        join(rockerRestore,'RConn',roff,'LConn');
        join(roff,'RConn',joint,'RConn');
    end
    function setMask(block,want,val)
        pars=fieldnames(get_param(block,'DialogParameters'));
        idx=find(strcmpi(pars,want),1);
        if isempty(idx)
            idx=find(contains(lower(string(pars)),lower(string(want))),1);
        end
        if isempty(idx)
            fprintf(2,'[V14F] Available %s fields: %s\n',block,strjoin(pars,', '));
            error('F1V14F:MaskParameter','Cannot locate %s on %s.',want,block);
        end
        set_param(block,pars{idx},num2str(val,'%.14g'));
    end
end
