function R=F1_V14L_build(root,selection)
% F1_V14L_BUILD Physical four-corner suspension on ONE FIXED chassis.
% F1_V14L_build(root,'ALL') builds FL/FR/RL/RR in one connected multibody model.
% F1_V14L_build(root,'FR') makes a small isolated debugging model.
% This builds a NEW model. V14K and earlier SLX files are never saved/edited.
if nargin<1,root=[];end
if nargin<2||isempty(selection),selection='ALL';end
selection=upper(char(selection));
assert(any(strcmp(selection,{'ALL','FL','FR','RL','RR'})),'Use ALL/FL/FR/RL/RR');
C=F1_V14L_config(root); P=C.baseParams; H=C.hardpoints;
if strcmp(selection,'ALL'),ids=C.ids;else,ids={selection};end
mdl=['F1_V14L_' selection '_FixedChassis'];
file=fullfile(C.results,[mdl '.slx']);
assert(~bdIsLoaded(mdl),'Close %s before rebuild. Save edits separately.',mdl);
if isfile(file)
    bk=fullfile(C.results,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(file,bk);assert(ok,'Model backup failed: %s',msg);
    fprintf('[V14L] Old experimental model backed up: %s\n',bk);
end
load_system('sm_lib');load_system('nesl_utility');
new_system(mdl);
try
    set_param(mdl,'StopTime',num2str(C.stop_s), ...
        'SolverType','Variable-step','Solver','ode15s');
    W=add('sm_lib/Frames and Transforms/World Frame','World',[40 230]);
    MC=add('sm_lib/Utilities/Mechanism Configuration','Gravity',[40 340]);
    SC=add('nesl_utility/Solver Configuration','Solver_Configuration',[40 450]);
    CG=offset('Chassis_CG_Offset',[0 0 P.cgHeight_m],[220 235]);
    chassis=add('sm_lib/Body Elements/Brick Solid','Fixed_Chassis',[410 225]);
    solidBrick(chassis,[P.bodyLength_m P.bodyWidth_m P.bodyHeight_m], ...
        C.sprungMass_kg,[.12 .16 .23]);
    % These three connections duplicate the VERIFIED V14D world-network pattern.
    rawFrame(W,'RConn',CG,'LConn');
    rawFrame(CG,'RConn',chassis,'RConn');
    rawFrame(W,'RConn',MC,'RConn');
    rawFrame(W,'RConn',SC,'RConn');
    for c=1:numel(ids)
        id=ids{c}; ix=find(strcmp(C.ids,id)); assert(isscalar(ix));
        yBase=350+(c-1)*2350;
        fprintf('[V14L] Assembling %s on common fixed chassis...\n',id);
        s=geometry(id);
        p=[id '_'];
        pos=@(x,y) [x yBase+y];
        % Inboard attachments share the ONE chassis rigid body.
        uIn=offset([p 'Upper_Inboard_Location'],s.upperIn-s.cg,pos(570,-240));
        lIn=offset([p 'Lower_Inboard_Location'],s.lowerIn-s.cg,pos(570,20));
        physical(chassis,'R',uIn,'B');physical(chassis,'R',lIn,'B');
        % Simplified A-arm equivalent: one revolute at pair midpoint.
        uAxis=rotate([p 'Upper_Pivot_Axis_ZtoX'],'+Y',90,pos(725,-250));
        uRev=add('sm_lib/Joints/Revolute Joint',[p 'Upper_Pivot_Revolute'],pos(860,-250));
        uRestore=rotate([p 'Upper_Frame_Back_To_XYZ'],'+Y',-90,pos(1000,-250));
        uOut=offset([p 'Upper_Outboard_Location'],s.upperBall-s.upperIn,pos(1150,-250));
        physical(uIn,'F',uAxis,'B');physical(uAxis,'F',uRev,'B');
        physical(uRev,'F',uRestore,'B');physical(uRestore,'F',uOut,'B');
        uCenter=offset([p 'Upper_Arm_Center_Offset'],(s.upperBall-s.upperIn)/2,pos(1140,-135));
        uSolid=add('sm_lib/Body Elements/Brick Solid',[p 'Upper_Arm_Body'],pos(1300,-135));
        solidBrick(uSolid,[.048 norm(s.upperBall-s.upperIn) .045],4.5,[.12 .28 .72]);
        physical(uRestore,'F',uCenter,'B');physical(uCenter,'F',uSolid,'R');
        lAxis=rotate([p 'Lower_Pivot_Axis_ZtoX'],'+Y',90,pos(725,20));
        lRev=add('sm_lib/Joints/Revolute Joint',[p 'Lower_Pivot_Revolute'],pos(860,20));
        lRestore=rotate([p 'Lower_Frame_Back_To_XYZ'],'+Y',-90,pos(1000,20));
        lOut=offset([p 'Lower_Outboard_Location'],s.lowerBall-s.lowerIn,pos(1150,20));
        physical(lIn,'F',lAxis,'B');physical(lAxis,'F',lRev,'B');
        physical(lRev,'F',lRestore,'B');physical(lRestore,'F',lOut,'B');
        lCenter=offset([p 'Lower_Arm_Center_Offset'],(s.lowerBall-s.lowerIn)/2,pos(1140,140));
        lSolid=add('sm_lib/Body Elements/Brick Solid',[p 'Lower_Arm_Body'],pos(1300,140));
        solidBrick(lSolid,[.048 norm(s.lowerBall-s.lowerIn) .045],5.5,[.67 .20 .18]);
        physical(lRestore,'F',lCenter,'B');physical(lCenter,'F',lSolid,'R');
        % Upright closed by two spherical ball joints.
        loBall=add('sm_lib/Joints/Spherical Joint',[p 'Lower_Ball_Joint'],pos(1460,20));
        upBall=add('sm_lib/Joints/Spherical Joint',[p 'Upper_Ball_Joint'],pos(1460,-250));
        physical(lOut,'F',loBall,'B'); physical(uOut,'F',upBall,'B');
        uprightOffset=offset([p 'Upright_Solid_Center'], ...
            (s.upperBall-s.lowerBall)/2,pos(1630,120));
        upright=add('sm_lib/Body Elements/Brick Solid',[p 'Upright_Body'],pos(1810,120));
        solidBrick(upright,[.12 .11 norm(s.upperBall-s.lowerBall)],9,[.24 .25 .30]);
        physical(loBall,'F',uprightOffset,'B');physical(uprightOffset,'F',upright,'R');
        upLoc=offset([p 'Upright_Upper_Ball_Frame'],s.upperBall-s.lowerBall,pos(1630,-250));
        physical(loBall,'F',upLoc,'B');physical(upLoc,'F',upBall,'F');
        % Tuned fixed-distance toe-link (length constraint, not a compliant rod).
        toeIn=offset([p 'Tuned_Rack_Pickup'],s.steerIn-s.cg,pos(920,300));
        toeOut=offset([p 'Upright_Steer_Arm_Frame'],s.steerOut-s.lowerBall,pos(1630,300));
        toe=add('sm_lib/Constraints/Distance Constraint',[p 'Toe_Link_Fixed_Length'],pos(1450,310));
        set_param(toe,'Distance',sprintf('%.15g',norm(s.steerOut-s.steerIn)));
        physical(chassis,'R',toeIn,'B');physical(loBall,'F',toeOut,'B');
        physical(toeIn,'F',toe,'B');physical(toeOut,'F',toe,'F');
        % Revolute wheel: axle axis is local Y (orientation as validated V14D).
        wheelFrame=offset([p 'Wheel_Center_Frame'],s.wheelCentre-s.lowerBall,pos(1810,20));
        wheelAxis=rotate([p 'Wheel_Axis_Y'],'+X',-90,pos(1960,20));
        wheelSpin=add('sm_lib/Joints/Revolute Joint',[p 'Wheel_Spin'],pos(2110,20));
        wheel=add('sm_lib/Body Elements/Cylindrical Solid',[p 'Wheel'],pos(2250,20));
        tw=P.frontTireWidth_m;
        if startsWith(id,'R'),tw=P.rearTireWidth_m;end
        set_param(wheel,'CylinderRadius',sprintf('%.15g',P.tireRadius_m), ...
            'CylinderLength',sprintf('%.15g',tw), ...
            'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
            'Mass','13','GraphicDiffuseColor','[.13 .13 .15]');
        physical(loBall,'F',wheelFrame,'B');physical(wheelFrame,'F',wheelAxis,'B');
        physical(wheelAxis,'F',wheelSpin,'B');physical(wheelSpin,'F',wheel,'R');
        % Rocker pivot on chassis. Mirror y offsets for right side.
        rockMount=offset([p 'Rocker_Mount_Frame'],s.rockPivot-s.cg,pos(570,700));
        rockAxis=rotate([p 'Rocker_Pivot_Axis_ZtoX'],'+Y',90,pos(730,700));
        rockRev=add('sm_lib/Joints/Revolute Joint',[p 'Rocker_Revolute'],pos(880,700));
        rockRestore=rotate([p 'Rocker_Frame_Back_To_XYZ'],'+Y',-90,pos(1040,700));
        physical(chassis,'R',rockMount,'B');physical(rockMount,'F',rockAxis,'B');
        physical(rockAxis,'F',rockRev,'B');physical(rockRev,'F',rockRestore,'B');
        rockerP=offset([p 'Rocker_Pushrod_Eye_Frame'],s.rockPushTip-s.rockPivot,pos(1190,520));
        rockerS=offset([p 'Rocker_Coilover_Eye_Frame'],s.rockSpringTip-s.rockPivot,pos(1190,1030));
        physical(rockRestore,'F',rockerP,'B');physical(rockRestore,'F',rockerS,'B');
        % Two rocker solids supply mass and visual pieces.
        rockerArm(s.rockPushTip-s.rockPivot,[p 'Rocker_Input_Arm'], ...
            rockRestore,pos(1200,690),.75,[.36 .41 .48]);
        rockerArm(s.rockSpringTip-s.rockPivot,[p 'Rocker_Coilover_Arm'], ...
            rockRestore,pos(1200,840),.75,[.19 .24 .30]);
        lowEye=offset([p 'Pushrod_Lower_Eye_Frame'],s.lowerPush-s.lowerIn,pos(1170,490));
        physical(lRestore,'F',lowEye,'B');
        rodLo=add('sm_lib/Joints/Spherical Joint',[p 'Pushrod_Lower_Spherical'],pos(1340,510));
        rodHi=add('sm_lib/Joints/Spherical Joint',[p 'Pushrod_Upper_Spherical'],pos(1790,510));
        physical(lowEye,'F',rodLo,'B');
        rodEnd=offset([p 'Pushrod_Rigid_End_Frame'],s.rodVector,pos(1490,500));
        physical(rodLo,'F',rodEnd,'B');physical(rodEnd,'F',rodHi,'B');
        physical(rockerP,'F',rodHi,'F');
        % Mass on pushrod, oriented along its eye-to-eye vector.
        rodMid=offset([p 'Pushrod_Body_Offset'],s.rodVector/2,pos(1480,630));
        set_param(rodMid,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis','+X','RotationAngle', ...
            sprintf('%.15g',atan2d(-s.rodVector(2),s.rodVector(3))));
        rod=add('sm_lib/Body Elements/Cylindrical Solid',[p 'Pushrod_Tube'],pos(1640,630));
        set_param(rod,'CylinderRadius','.012', ...
            'CylinderLength',sprintf('%.15g',norm(s.rodVector)), ...
            'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
            'Mass','.8','GraphicDiffuseColor','[.68 .70 .72]');
        physical(rodLo,'F',rodMid,'B');physical(rodMid,'F',rod,'R');
        % A true physical axial force between chassis and rocker.
        springBase=offset([p 'Chassis_Coilover_Eye_Frame'],s.chassisSpring-s.cg,pos(560,1090));
        physical(chassis,'R',springBase,'B');
        coil=add('sm_lib/Forces and Torques/Spring and Damper Force', ...
            [p 'Coilover_Spring_Damper'],pos(1520,1100));
        set_param(coil,'NaturalLength',sprintf('%.15g',C.cornerNaturalLength_m(ix)), ...
            'SpringStiffness',sprintf('%.15g',C.springRate_Npm), ...
            'DampingCoefficient',sprintf('%.15g',C.damping_NsPm),'SenseForce','on');
        physical(springBase,'F',coil,'B');physical(rockerS,'F',coil,'F');
        % Direct force sensor logger: SenseForce -> fm_out (N).
        forceMeas=add('nesl_utility/PS-Simulink Converter', ...
            [p 'Coilover_Force_Converter'],pos(1770,1080));
        set_param(forceMeas,'Unit','N');
        forceLog=add('simulink/Sinks/To Workspace',[p 'Coilover_Force_Log'],pos(2010,1080));
        set_param(forceLog,'VariableName',['F1_V14L_coil_' id],'SaveFormat','Timeseries');
        physical(coil,port(coil,'fm_out'),forceMeas,port(forceMeas,'input'));
        simwire(forceMeas,1,forceLog,1);
        % EXACT +World Z force at Wheel Center Frame (bench support input).
        ext=add('sm_lib/Forces and Torques/External Force and Torque', ...
            [p 'WorldZ_Support_Force'],pos(1920,350));
        set_param(ext,'ForceResolutionFrame','World', ...
            'EnableForceZ','on','EnableForce','off');
        physical(wheelFrame,'F',ext,'F');
        assert(strcmpi(get_param(ext,'ForceResolutionFrame'),'World'));
        fzPort=port(ext,'fz_in');
        cmd=add('simulink/Sources/From Workspace',[p 'Support_Force_Command'],pos(1350,340));
        set_param(cmd,'VariableName',['F1_V14L_cmd_' id]);
        ps=add('nesl_utility/Simulink-PS Converter', ...
            [p 'Support_Force_Converter'],pos(1590,340));
        set_param(ps,'Unit','N');
        simwire(cmd,1,ps,1);physical(ps,port(ps,'output'),ext,fzPort);
        % Direct WORLD-ALIGNED chassis->wheel XYZ displacement sensor.
        sensor=add('sm_lib/Frames and Transforms/Transform Sensor', ...
            [p 'Wheel_Transform_Sensor'],pos(1820,810));
        set_param(sensor,'SenseXYZ','on');
        physical(chassis,'R',sensor,'B');physical(wheelFrame,'F',sensor,'F');
        positionPS=add('nesl_utility/PS-Simulink Converter', ...
            [p 'Position_Converter'],pos(2040,800));
        set_param(positionPS,'Unit','m');
        positionLog=add('simulink/Sinks/To Workspace', ...
            [p 'Position_Log'],pos(2260,800));
        set_param(positionLog,'VariableName',['F1_V14L_pos_' id], ...
            'SaveFormat','Timeseries');
        physical(sensor,port(sensor,'p_out'),positionPS,port(positionPS,'input'));
        simwire(positionPS,1,positionLog,1);
        % Default command in base workspace; runner uses SimulationInput override.
        t=(0:0.02:C.stop_s)';
        assignin('base',['F1_V14L_cmd_' id],timeseries(zeros(size(t)),t));
        fprintf('  [OK] %s: upper/lower, upright, toe, pushrod, rocker, coilover, wheel sensor, world-Z load.\n',id);
    end
    set_param(mdl,'Description',['V14L experimental shared fixed chassis with separate FL FR RL RR ' ...
        'closed-loop suspension branches. 4 independent coilovers and 4 wheel-center sensors. ' ...
        'Only FL V14K preload calibrated. No chassis dynamics, tire, road, or setup certification.']);
    save_system(mdl,file);
    fprintf('[V14L] BUILT: %s\n',file);
    fprintf('[V14L] Physical connected corners: %s. NO solver PASS claimed yet.\n',strjoin(ids,', '));
    R=struct('model',mdl,'modelFile',file,'corners',{ids}, ...
        'mechanicallySharedChassis',true,'sourcePreserved',true,'solverVerified',false);
catch ME
    try,close_system(mdl,0);catch,end
    fprintf(2,'[V14L] Build failed: %s\n',ME.message);
    fprintf(2,'[SAFE] Previous V14K/V14J/V13 source models untouched.\n');
    rethrow(ME);
end

    function s=geometry(id)
        g=@(label) point(id,label);
        s=struct();s.cg=[0 0 P.cgHeight_m];
        s.upperIn=(g('UpperInboardFront')+g('UpperInboardRear'))/2;
        s.lowerIn=(g('LowerInboardFront')+g('LowerInboardRear'))/2;
        s.upperBall=g('UpperBallJoint');s.lowerBall=g('LowerBallJoint');
        s.steerIn=g('SteeringLinkIn');s.steerOut=g('SteeringLinkOut');
        s.wheelCentre=g('WheelCentre');
        sg=sign(s.wheelCentre(2));
        s.lowerPush=s.lowerIn+.82*(s.lowerBall-s.lowerIn)+[0 0 .04];
        s.rockPivot=s.lowerIn+[0 -sg*.04 .410];
        s.rockPushTip=s.rockPivot+[0 sg*.170 .040];
        s.rockSpringTip=s.rockPivot+[0 -sg*.120 .080];
        s.chassisSpring=s.rockPivot+[0 -sg*.165 -.220];
        s.rodVector=s.rockPushTip-s.lowerPush;
        assert(abs(s.rodVector(1))<1e-9,'Pushrod assumes no X component.');
        assert(abs(norm(s.rockSpringTip-s.chassisSpring)-C.nominalCoilover_m)<1e-9);
    end
    function xyz=point(id,label)
        sel=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),label);
        assert(nnz(sel)==1,'Missing/duplicate hardpoint: %s/%s',id,label);
        xyz=[H.X_m(sel) H.Y_m(sel) H.Z_m(sel)];
    end
    function b=add(lib,name,xy)
        b=[mdl '/' name];
        add_block(lib,b,'Position',[xy xy+[110 65]]);
    end
    function b=offset(name,v,xy)
        b=add('sm_lib/Frames and Transforms/Rigid Transform',name,xy);
        set_param(b,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(v,14));
    end
    function b=rotate(name,ax,angle,xy)
        b=add('sm_lib/Frames and Transforms/Rigid Transform',name,xy);
        set_param(b,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis',ax,'RotationAngle',sprintf('%.15g',angle));
    end
    function solidBrick(b,dim,mass,color)
        set_param(b,'BrickDimensions',mat2str(dim,14), ...
            'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
            'Mass',sprintf('%.15g',mass), ...
            'GraphicDiffuseColor',mat2str(color,6));
    end
    function rockerArm(tip,stem,ref,xy,mass,color)
        r=offset([stem '_Center'],tip/2,xy);
        set_param(r,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis','+X', ...
            'RotationAngle',sprintf('%.15g',atan2d(tip(3),tip(2))));
        b=add('sm_lib/Body Elements/Brick Solid',[stem '_Solid'],xy+[145 0]);
        solidBrick(b,[.055 max(norm(tip),.11) .04],mass,color);
        physical(ref,'F',r,'B');physical(r,'F',b,'R');
    end
    function physical(b1,p1,b2,p2)
        simscape.addConnection(b1,char(p1),b2,char(p2),'autorouting','off');
    end
    function pp=port(block,key)
        names=string({simscape.connectionPortProperties(block).Name});
        ii=find(strcmpi(names,key),1);
        if isempty(ii)
            error('V14L:PhysicalPort','%s port %s not found. Actual: %s', ...
                block,key,strjoin(cellstr(names),', '));
        end
        pp=char(names(ii));
    end
    function rawFrame(a,ap,b,bp)
        pa=get_param(a,'PortHandles');pb=get_param(b,'PortHandles');
        assert(isfield(pa,ap)&&~isempty(pa.(ap)),'Missing %s on %s',ap,a);
        assert(isfield(pb,bp)&&~isempty(pb.(bp)),'Missing %s on %s',bp,b);
        add_line(mdl,pa.(ap)(1),pb.(bp)(1),'autorouting','off');
    end
    function simwire(b1,n1,b2,n2)
        a=get_param(b1,'PortHandles');b=get_param(b2,'PortHandles');
        assert(numel(a.Outport)>=n1 && numel(b.Inport)>=n2,'Simulink port missing');
        add_line(mdl,a.Outport(n1),b.Inport(n2),'autorouting','off');
    end
end
