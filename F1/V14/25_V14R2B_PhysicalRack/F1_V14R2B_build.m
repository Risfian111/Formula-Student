function info = F1_V14R2B_build(root)
% V14R2B candidate physically TRANSLATING FRONT RACK, MATLAB R2025b.
% Clone verified V14R1; replace FL/FR fixed chassis pickups by ONE rack
% with Prismatic Joint and two motion-coupled pickup frames. Keep ideal
% Distance Constraints as toe rods; no independent forced wheel yaw.
% No edits to baseline V14R1, Q3, hardpoint CSV, or calibration parameters.
assert(nargin==1&&isfolder(root),'Pass valid project root.');root=char(root);
pre=F1_V14R2B_preflight(root);
res=fullfile(root,'04_Results');
srcName='F1_V14R1_ALL_DualBranchAArm';
mdl='F1_V14R2B_ALL_PhysicalRack';
src=fullfile(res,[srcName '.slx']);dest=fullfile(res,[mdl '.slx']);
assert(~bdIsLoaded(srcName)&&~bdIsLoaded(mdl), ...
    'Close V14R1 and V14R2B models before build. Source remains read-only.');
if isfile(dest)
    backup=fullfile(res,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(dest,backup);assert(ok,'Cannot back up old V14R2B: %s',msg);
    fprintf('[V14R2B] Backup: %s\n',backup);
end
[ok,msg]=copyfile(src,dest,'f');assert(ok,'Cannot clone V14R1: %s',msg);
load_system('sm_lib');load_system('nesl_utility');load_system(dest);
try
    C=F1_V14L_config(root);
    chassis=[mdl '/Fixed_Chassis'];
    assert(getSimulinkBlockHandle(chassis)>0,'Missing Fixed_Chassis');
    center=pre.rackCenter_m;
    cg=[0 0 C.baseParams.cgHeight_m];
    mount=block('sm_lib/Frames and Transforms/Rigid Transform', ...
        'V14R2B_Rack_Center_Mount',[390 10100 520 10165]);
    set_param(mount,'TranslationMethod','Cartesian', ...
        'TranslationCartesianOffset',mat2str(center-cg,15));
    z2y=block('sm_lib/Frames and Transforms/Rigid Transform', ...
        'V14R2B_Axis_Z_to_Y',[590 10100 720 10165]);
    set_param(z2y,'RotationMethod','StandardAxis', ...
        'RotationStandardAxis','+X','RotationAngle','-90');
    j=block('sm_lib/Joints/Prismatic Joint', ...
        'V14R2B_Rack_Prismatic',[790 10100 940 10165]);
    y2z=block('sm_lib/Frames and Transforms/Rigid Transform', ...
        'V14R2B_Rack_Follower_XYZ',[990 10100 1140 10165]);
    set_param(y2z,'RotationMethod','StandardAxis', ...
        'RotationStandardAxis','+X','RotationAngle','90');
    connect(chassis,'R',mount,'B');connect(mount,'F',z2y,'B');
    connect(z2y,'F',j,'B');connect(j,'F',y2z,'B');
    % Add a preliminary rack mass / visual bar. This changes total rig mass.
    barFrame=block('sm_lib/Frames and Transforms/Rigid Transform', ...
        'V14R2B_Rack_Tube_Along_Y',[1210 10100 1350 10165]);
    set_param(barFrame,'RotationMethod','StandardAxis', ...
        'RotationStandardAxis','+X','RotationAngle','-90');
    bar=block('sm_lib/Body Elements/Cylindrical Solid', ...
        'V14R2B_Rack_Bar',[1440 10100 1600 10165]);
    set_param(bar,'CylinderRadius','0.012', 'CylinderLength','0.600', ...
        'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
        'Mass','2.5', 'GraphicDiffuseColor','[0.71 0.72 0.73]');
    connect(y2z,'F',barFrame,'B');connect(barFrame,'F',bar,'R');
    % Preserve FL/FR existing distance constraints and all upright joints.
    for k=1:2
        id={'FL','FR'};id=id{k};
        old=[mdl '/' id '_Tuned_Rack_Pickup'];
        toe=[mdl '/' id '_Toe_Link_Fixed_Length'];
        assert(getSimulinkBlockHandle(old)>0 && getSimulinkBlockHandle(toe)>0, ...
            'Missing original pickup or toe-link for %s',id);
        if strcmp(id,'FL'),P=pre.FLPickup_m;else,P=pre.FRPickup_m;end
        move=block('sm_lib/Frames and Transforms/Rigid Transform', ...
            [id '_V14R2B_Moving_Rack_Pickup'],[1210 10250+200*k 1420 10315+200*k]);
        set_param(move,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(P-center,15));
        % Deleting the OLD pickup drops its two frame connection lines.
        % The toe constraint itself and upright-side connection are retained.
        delete_block(old);
        connect(y2z,'F',move,'B');
        connect(move,'F',toe,'B');
        fprintf('[V14R2B] %s distance constraint now follows moving front rack.\n',id);
    end
    % Motion input mirrors R2025b V14E proven mask field/PS converter setup.
    dp=get_param(j,'DialogParameters');fields=fieldnames(dp);
    mf=fields(contains(fields,'MotionActuationMode'));
    assert(numel(mf)==1,'Expected one Prismatic MotionActuationMode. Found: %s',strjoin(mf,', '));
    ports0=simscape.connectionPortProperties(j);
    names0=string({ports0.Name});
    set_param(j,mf{1},'InputMotion');
    ports1=simscape.connectionPortProperties(j);
    names1=string({ports1.Name});
    new=setdiff(names1,names0,'stable');
    sig=new(contains(lower(new),'p'));
    if numel(sig)~=1
        sig=names1(strcmpi(names1,'p_in'));
    end
    assert(numel(sig)==1,'Prismatic motion port ambiguous. Before=%s, after=%s', ...
        strjoin(cellstr(names0),','),strjoin(cellstr(names1),','));
    cmd=block('simulink/Sources/From Workspace', ...
        'V14R2B_Rack_Command',[390 10800 550 10850]);
    set_param(cmd,'VariableName','F1_V14R2B_rack_cmd');
    ps=block('nesl_utility/Simulink-PS Converter', ...
        'V14R2B_Rack_Command_PS',[640 10800 810 10850]);
    set_param(ps,'Unit','m','FilteringAndDerivatives','filter', ...
        'SimscapeFilterOrder','2','InputFilterTimeConstant','0.02');
    add_line(mdl,'V14R2B_Rack_Command/1','V14R2B_Rack_Command_PS/1', ...
        'autorouting','off');
    props=simscape.connectionPortProperties(ps);pnames=string({props.Name});
    assert(numel(pnames)==1,'Unexpected rack command PS converter ports.');
    connect(ps,char(pnames(1)),j,char(sig(1)));
    % Independent measurement of rack movement relative to chassis.
    sensor=block('sm_lib/Frames and Transforms/Transform Sensor', ...
        'V14R2B_Rack_Transform_Sensor',[1750 10400 1890 10465]);
    set_param(sensor,'SenseXYZ','on');
    connect(chassis,'R',sensor,'B');connect(y2z,'F',sensor,'F');
    xyzPS=block('nesl_utility/PS-Simulink Converter', ...
        'V14R2B_Rack_Position_PS',[2030 10400 2180 10465]);
    set_param(xyzPS,'Unit','m');
    log=block('simulink/Sinks/To Workspace', ...
        'V14R2B_Rack_Position_Log',[2320 10400 2490 10465]);
    set_param(log,'VariableName','F1_V14R2B_rack_pos','SaveFormat','Timeseries');
    pr=simscape.connectionPortProperties(sensor);sn=string({pr.Name});
    idx=find(strcmpi(sn,'p_out'),1);
    assert(numel(idx)==1,'Rack sensor p_out missing. Ports: %s',strjoin(cellstr(sn),','));
    psr=simscape.connectionPortProperties(xyzPS);cn=string({psr.Name});
    ci=find(strcmpi(cn,'input'),1);assert(numel(ci)==1,'Sensor converter input missing.');
    connect(sensor,char(sn(idx)),xyzPS,char(cn(ci)));
    add_line(mdl,'V14R2B_Rack_Position_PS/1','V14R2B_Rack_Position_Log/1', ...
        'autorouting','off');
    t=(0:.02:12)';assignin('base','F1_V14R2B_rack_cmd', ...
        timeseries(zeros(size(t)),t));
    set_param(mdl,'StopTime','12','SolverType','Variable-step','Solver','ode15s');
    set_param(mdl,'Description',[ ...
        'V14R2B experimental fixed-chassis FOUR-CORNER physical prismatic front rack; ' ...
        'rack commanded in Y via prismatic Pz axis rotated -90 deg about X; ' ...
        'two moving front pickup frames drive ideal FL/FR distance constraints. ' ...
        'V14R1 dual-branch A-arms preserved. Rack mass 2.5 kg added. ' ...
        'Rear toe links remain static. No two-spherical physical tie-rods, ' ...
        'steering wheel/column or forces certification. No CAD/collision validation.']);
    save_system(mdl,dest);
    info=struct('model',mdl,'file',dest,'sourceModel',srcName, ...
        'frontMovingRackPickups',2,'rearTieLinksUnchanged',true, ...
        'nominalRackMass_kg',2.5, 'physicalPrismaticJoint',true, ...
        'rackMotionPort',char(sig(1)),'solverVerified',false, ...
        'sourceModelPreserved',true);
    fprintf('\n=== V14R2B RACK BUILT ===\n');
    fprintf('[BUILT] %s\n',dest);
    fprintf('[INFO] Motion port %s, front moving tie-link pickups FL/FR.\n',char(sig(1)));
    fprintf('[LIMIT] Motion input needs actual solver run to validate 0/+-2/+-4mm.\n');
    fprintf('[SAFE] No source baseline SLX or parameter modified.\n');
    fprintf('[NEXT] report=F1_V14R2B_run(root);\n');
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14R2B] Build failed in cloned model: %s\n',ME.message);
    fprintf(2,'[SAFE] Original V14R1 model preserved.\n');
    rethrow(ME);
end
    function path=block(lib,name,pos)
        path=[mdl '/' name];add_block(lib,path,'Position',pos);
    end
    function connect(a,ap,b,bp)
        simscape.addConnection(a,char(ap),b,char(bp),'autorouting','off');
    end
end
