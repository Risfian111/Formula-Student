function R=F1_V14O_build(root)
% V14O: clone V14M, add per-corner progressive SOFT travel-stop forces.
% Stop law is world-Z based on the direct chassis-to-wheel Transform Sensor.
% Action on wheel and opposite reaction on fixed chassis are equal in Z.
% Does NOT model actual contact geometries, impact friction, joint limits.
O=F1_V14O_config(root);F1_V14O_preflight(root);
assert(~bdIsLoaded(O.model)&&~bdIsLoaded(O.sourceModel), ...
    'Close V14M and previous V14O before rebuilding. Save edits if needed.');
if isfile(O.modelFile)
    bk=fullfile(O.results,[O.model '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(O.modelFile,bk);assert(ok,'V14O backup failed: %s',msg);
    fprintf('[V14O] Previous experiment backed up: %s\n',bk);
end
[ok,msg]=copyfile(O.sourceFile,O.modelFile,'f');
assert(ok,'Could not copy calibrated V14M: %s',msg);
load_system('sm_lib');load_system('nesl_utility');load_system(O.modelFile);
mdl=O.model;
try
    for k=1:4
        id=O.ids{k}; P=[id '_V14O_']; y=10000+(k-1)*700;
        z0=O.expectedStaticZ_m(k);
        zMin=z0-O.reboundLimit_mm/1000;
        zMax=z0+O.bumpLimit_mm/1000;
        positionConv=[mdl '/' id '_Position_Converter'];
        wheelFrame=[mdl '/' id '_Wheel_Center_Frame'];
        chassis=[mdl '/Fixed_Chassis'];
        % Branch the existing direct XYZ position signal to a Demux.
        demux=block('simulink/Signal Routing/Demux','Position_Demux',100,y);
        set_param(demux,'Outputs','3');
        dead=block('simulink/Discontinuities/Dead Zone','Soft_Stop_Deadzone',310,y);
        set_param(dead,'LowerValue',sprintf('%.15g',zMin), ...
            'UpperValue',sprintf('%.15g',zMax));
        linear=block('simulink/Math Operations/Gain','Stop_Linear_Gain',550,y-100);
        set_param(linear,'Gain',sprintf('%.15g',-O.kLinear_Npm));
        cubicProduct=block('simulink/Math Operations/Product','Penetration_Cube',560,y+50);
        set_param(cubicProduct,'Inputs','3');
        cubic=block('simulink/Math Operations/Gain','Stop_Cubic_Gain',760,y+50);
        set_param(cubic,'Gain',sprintf('%.15g',-O.kCubic_Npm3));
        sumForce=block('simulink/Math Operations/Sum','Stop_Force_Sum',970,y);
        set_param(sumForce,'Inputs','++');
        log=block('simulink/Sinks/To Workspace','Stop_Force_Log',1210,y-130);
        set_param(log,'VariableName',['F1_V14O_stop_' id], ...
            'SaveFormat','Timeseries');
        psWheel=block('nesl_utility/Simulink-PS Converter','Stop_Force_PS_Wheel',1250,y+50);
        set_param(psWheel,'Unit','N');
        forceWheel=block('sm_lib/Forces and Torques/External Force and Torque', ...
            'Stop_Force_On_Wheel',1530,y);
        set_param(forceWheel,'ForceResolutionFrame','World', ...
            'EnableForceZ','on','EnableForce','off');
        % Equal and opposite chassis force. Chassis is fixed in V14O.
        opposite=block('simulink/Math Operations/Gain','Opposite_Chassis_Gain', ...
            1200,y+225);
        set_param(opposite,'Gain','-1');
        psChassis=block('nesl_utility/Simulink-PS Converter', ...
            'Stop_Force_PS_Chassis',1470,y+225);
        set_param(psChassis,'Unit','N');
        forceChassis=block('sm_lib/Forces and Torques/External Force and Torque', ...
            'Stop_Reaction_On_Chassis',1730,y+225);
        set_param(forceChassis,'ForceResolutionFrame','World', ...
            'EnableForceZ','on','EnableForce','off');
        % Existing output 1 is XYZ vector in metres (branch is supported).
        wire(positionConv,1,demux,1);
        wire(demux,3,dead,1);
        wire(dead,1,linear,1);
        for n=1:3,wire(dead,1,cubicProduct,n);end
        wire(cubicProduct,1,cubic,1);
        wire(linear,1,sumForce,1);wire(cubic,1,sumForce,2);
        wire(sumForce,1,log,1);wire(sumForce,1,psWheel,1);
        wire(sumForce,1,opposite,1);wire(opposite,1,psChassis,1);
        simscape.addConnection(wheelFrame,'F',forceWheel,'F','autorouting','off');
        simscape.addConnection(chassis,'R',forceChassis,'F','autorouting','off');
        simscape.addConnection(psWheel,port(psWheel,'output'), ...
            forceWheel,port(forceWheel,'fz_in'),'autorouting','off');
        simscape.addConnection(psChassis,port(psChassis,'output'), ...
            forceChassis,port(forceChassis,'fz_in'),'autorouting','off');
        fprintf('[V14O] %s: soft bump/rebound stops at Z %.3f / %.3f mm.\n', ...
            id,1000*zMin,1000*zMax);
    end
    set_param(mdl,'Description', ...
        ['V14O cloned calibrated V14M. Four world-Z nonlinear SOFT travel-stop ' ...
        'forces (equal/opposite action-reaction) with wheel position feedback. ' ...
        'Geometry-based collision clearance NOT modeled. No tire/road/free chassis.']);
    save_system(mdl,O.modelFile);
    close_system(mdl,0);
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14O] Build unsuccessful: %s\n',ME.message);
    fprintf(2,'[SAFE] V14M/V14N originals not modified.\n');
    rethrow(ME);
end
fprintf('[V14O] BUILT: %s\n',O.modelFile);
fprintf('[V14O] NEXT: report=F1_V14O_run(root);\n');
R=struct('model',mdl,'modelFile',O.modelFile,'solverVerified',false, ...
    'softStopsPresent',true,'mechanicalClearanceCertified',false);
    function b=block(lib,suffix,x,y0)
        b=[mdl '/' P suffix];
        add_block(lib,b,'Position',[x y0 x+125 y0+55]);
    end
    function wire(a,pa,b,pb)
        hA=get_param(a,'PortHandles');hB=get_param(b,'PortHandles');
        assert(numel(hA.Outport)>=pa && numel(hB.Inport)>=pb, ...
            'Simulink port missing: %s -> %s',a,b);
        add_line(mdl,hA.Outport(pa),hB.Inport(pb),'autorouting','off');
    end
    function p=port(b,name)
        pp=string({simscape.connectionPortProperties(b).Name});
        idx=find(strcmpi(pp,name),1);
        assert(~isempty(idx),'Missing physical port %s on %s. Actual: %s', ...
            name,b,strjoin(cellstr(pp),', '));
        p=char(pp(idx));
    end
end
