function pathOut=f1_v14d_build_FL_rig(root)
% F1 V14D: SINGLE-CORNER 3-D CLOSED-LOOP DOUBLE-WISHBONE TEST RIG.
% Chassis is WORLD-FIXED. Uses upper/lower arm revolutes, upright ball joints,
% a constant-length toe link (Distance Constraint), and a spinning wheel.
% Designed for MATLAB R2025b, NO changes to sm_car or Hybrid V13.
% WARNING: initial topology is untested in MATLAB; test assembly before expansion.
if nargin<1 || isempty(root)
    cfg=which('f1_v14_params');
    assert(~isempty(cfg),'Run INSTALL_V14D first to add V14 configuration.');
    root=fileparts(fileparts(cfg));
end
addpath(fullfile(root,'01_Config'));
P=f1_v14_params();
H=readtable(fullfile(root,'04_Results','V14C2_Candidate_Hardpoints.csv'));
pt=@(name) point(H,'FL',name);
upperIn=(pt('UpperInboardFront')+pt('UpperInboardRear'))/2;
lowerIn=(pt('LowerInboardFront')+pt('LowerInboardRear'))/2;
upperBall=pt('UpperBallJoint'); lowerBall=pt('LowerBallJoint');
steerIn=pt('SteeringLinkIn'); steerOut=pt('SteeringLinkOut');
wheelCentre=pt('WheelCentre');
cg=[0 0 P.cgHeight_m];
% --- Output location: never overwrite an existing test rig ---
outDir=fullfile(root,'04_Results');if ~isfolder(outDir),mkdir(outDir);end
mdl='F1_V14D_FL_ClosedLoop'; pathOut=fullfile(outDir,[mdl '.slx']);
if bdIsLoaded(mdl)
    error('F1V14D:ModelLoaded','Close %s before building a new copy. No changes made.',mdl);
end
if isfile(pathOut)
    % A timestamped backup of the prior prototype, not an overwrite.
    [ok,msg]=copyfile(pathOut,fullfile(outDir, ...
        ['F1_V14D_FL_ClosedLoop_backup_' datestr(now,'yyyymmdd_HHMMSS') '.slx']));
    assert(ok,'Could not backup previous model: %s',msg);
end
load_system('sm_lib'); load_system('nesl_utility');
new_system(mdl);
try
    set_param(mdl,'StopTime','.15','Solver','ode15s','SolverType','Variable-step');
    % World and reference chassis: 642 kg exists as fixed reference only.
    W=place('sm_lib/Frames and Transforms/World Frame','World',30,210);
    MC=place('sm_lib/Utilities/Mechanism Configuration','Gravity',30,335);
    SC=place('nesl_utility/Solver Configuration','Solver_Configuration',30,425);
    CH=rigid('CG_Offset',cg,180,205);
    CB=place('sm_lib/Body Elements/Brick Solid','Fixed_Chassis',320,205);
    configureBrick(CB,[P.bodyLength_m P.bodyWidth_m P.bodyHeight_m],P.massSprung_kg,[.10 .14 .22]);
    link(W,'RConn',CH,'LConn'); link(CH,'RConn',CB,'RConn');
    link(W,'RConn',MC,'RConn');link(W,'RConn',SC,'RConn');
    % Independent chassis pickup frames for upper and lower arm pivots.
    UF=rigid('Upper_Inboard_Location',upperIn-cg,505,55);
    LF=rigid('Lower_Inboard_Location',lowerIn-cg,505,345);
    link(CB,'RConn',UF,'LConn');link(CB,'RConn',LF,'LConn');
    % Each wishbone has 2 collinear inner pivot locations. Their midpoint
    % is represented by one Revolute Joint whose axis is chassis X.
    % We orient the joint Z axis to chassis X and restore global coords after.
    [upperBody,upperEnd]=arm('Upper',UF,upperIn,upperBall,635,50,4.5,[.12 .28 .72]);
    [lowerBody,lowerEnd]=arm('Lower',LF,lowerIn,lowerBall,635,365,5.5,[.67 .20 .18]);
    %#ok<NASGU> % upperBody/lowerBody are physical masses in the joint chain.
    % Upright reference at lower ball joint, with mass above that joint.
    LS=place('sm_lib/Joints/Spherical Joint','Lower_Ball_Joint',1110,375);
    link(lowerEnd,'RConn',LS,'LConn');
    Upr=rigid('Upright_Solid_Center',(upperBall-lowerBall)/2,1270,385);
    Ub=place('sm_lib/Body Elements/Brick Solid','Upright_Body',1450,385);
    configureBrick(Ub,[.12 .11 norm(upperBall-lowerBall)],9.0,[.24 .25 .30]);
    link(LS,'RConn',Upr,'LConn');link(Upr,'RConn',Ub,'RConn');
    US=place('sm_lib/Joints/Spherical Joint','Upper_Ball_Joint',1100,85);
    link(upperEnd,'RConn',US,'LConn');
    UprTop=rigid('Upright_Upper_Ball_Frame',upperBall-lowerBall,1275,75);
    link(LS,'RConn',UprTop,'LConn');link(UprTop,'RConn',US,'RConn');
    % Fixed-length toe link = Distance Constraint, tuned inner pickup.
    SI=rigid('Tuned_Rack_Pickup',steerIn-cg,595,550);
    SO=rigid('Upright_Steer_Arm_Frame',steerOut-lowerBall,1295,550);
    Toe=place('sm_lib/Constraints/Distance Constraint','Toe_Link_Fixed_Length',1015,550);
    set_param(Toe,'Distance',num2str(norm(steerOut-steerIn),'%.12g'));
    link(CB,'RConn',SI,'LConn');link(LS,'RConn',SO,'LConn');
    link(SI,'RConn',Toe,'LConn');link(SO,'RConn',Toe,'RConn');
    % Wheel attaches to upright via wheel-axis Revolute Joint.
    WC=rigid('Wheel_Center_Frame',wheelCentre-lowerBall,1520,545);
    WAxis=rotAxis('Wheel_Axis_Y','+X',-90,1690,555);
    WheelRev=place('sm_lib/Joints/Revolute Joint','Wheel_Spin',1815,550);
    WT=place('sm_lib/Body Elements/Cylindrical Solid','Wheel_FL',1950,545);
    set_param(WT,'CylinderRadius',num2str(P.tireRadius_m,'%.12g'), ...
        'CylinderLength',num2str(P.frontTireWidth_m,'%.12g'), ...
        'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
        'Mass','13','GraphicDiffuseColor','[.13 .13 .15]');
    link(LS,'RConn',WC,'LConn');link(WC,'RConn',WAxis,'LConn');
    link(WAxis,'RConn',WheelRev,'LConn');link(WheelRev,'RConn',WT,'RConn');
    % Do not attach a second mechanism or double-count solver configuration.
    set_param(mdl,'Description',[ ...
        'V14D front-left closed-loop concept rig. Fixed chassis; upper/lower ' ...
        'revolute A-arm equivalents; spherical upright; fixed-length toe constraint; ' ...
        'wheel spin. No tire-road contact, no pushrod/rocker, no entire vehicle.']);
    save_system(mdl,pathOut);
    fprintf('[V14D] Created CLOSED-LOOP single-corner test rig: %s\n',pathOut);
    fprintf('[V14D] 2 spherical joints + 2 revolute pivots + 1 fixed toe distance + wheel revolute.\n');
    fprintf('[V14D] NOT a complete F1 suspension; build/compile verification required.\n');
    open_system(mdl);
catch ME
    try,close_system(mdl,0);catch,end
    fprintf(2,'[V14D] Build failed: %s\n',ME.message);
    fprintf(2,'[SAFE] sm_car / Hybrid V13 and V14A remain unchanged.\n');
    rethrow(ME);
end

    function b=place(src,name,x,y)
        b=[mdl '/' name];
        add_block(src,b,'Position',[x y x+90 y+60]);
    end
    function b=rigid(name,offset,x,y)
        b=place('sm_lib/Frames and Transforms/Rigid Transform',name,x,y);
        set_param(b,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(offset,12));
    end
    function b=rotAxis(name,ax,angle,x,y)
        b=place('sm_lib/Frames and Transforms/Rigid Transform',name,x,y);
        set_param(b,'RotationMethod','StandardAxis', ...
            'RotationStandardAxis',ax,'RotationAngle',num2str(angle,'%.12g'));
    end
    function [solid,out]=arm(prefix,base,inner,outer,x,y,mass,color)
        inAxis=rotAxis([prefix '_Pivot_Axis_ZtoX'],'+Y',90,x,y);
        rev=place('sm_lib/Joints/Revolute Joint',[prefix '_Pivot_Revolute'],x+125,y);
        restore=rotAxis([prefix '_Frame_Back_To_XYZ'],'+Y',-90,x+260,y);
        out=rigid([prefix '_Outboard_Location'],outer-inner,x+420,y);
        solidRT=rigid([prefix '_Arm_Center_Offset'],(outer-inner)/2,x+410,y+105);
        solid=place('sm_lib/Body Elements/Brick Solid',[prefix '_Arm_Body'],x+570,y+105);
        v=outer-inner;
        configureBrick(solid,[.048 norm(v) .045],mass,color);
        link(base,'RConn',inAxis,'LConn');
        link(inAxis,'RConn',rev,'LConn');
        link(rev,'RConn',restore,'LConn');
        link(restore,'RConn',out,'LConn');
        link(restore,'RConn',solidRT,'LConn');
        link(solidRT,'RConn',solid,'RConn');
    end
    function link(from,a,to,b)
        pf=get_param(from,'PortHandles'); pt=get_param(to,'PortHandles');
        assert(isfield(pf,a)&&~isempty(pf.(a)),'Missing %s port on %s',a,from);
        assert(isfield(pt,b)&&~isempty(pt.(b)),'Missing %s port on %s',b,to);
        add_line(mdl,pf.(a)(1),pt.(b)(1),'autorouting','on');
    end
end
function configureBrick(b,dim,mass,color)
set_param(b,'BrickDimensions',mat2str(dim,12), ...
    'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
    'Mass',num2str(mass,'%.12g'),'GraphicDiffuseColor',mat2str(color,5));
end
function p=point(H,id,label)
k=strcmp(H.Corner,id)&strcmp(H.Hardpoint,label);
assert(nnz(k)==1,'Hardpoint %s %s not unique',id,label);
p=[H.X_m(k) H.Y_m(k) H.Z_m(k)];
end
