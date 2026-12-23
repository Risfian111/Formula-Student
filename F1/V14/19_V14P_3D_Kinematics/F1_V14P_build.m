function result=F1_V14P_build(root)
% F1_V14P_BUILD Add wheel-frame orientation sensing to a COPIED V14O rig.
% Source model and prior hardpoints are not modified. MATLAB R2025b.
if nargin<1||isempty(root),error('Pass explicit project root to avoid Symbolic root() ambiguity.');end
root=char(root); res=fullfile(root,'04_Results');
sourceName='F1_V14O_ALL_SoftTravelStops';
name='F1_V14P_ALL_3D_Kinematics';
source=fullfile(res,[sourceName '.slx']);
target=fullfile(res,[name '.slx']);
assert(isfile(source),'Source V14O missing: %s',source);
assert(~bdIsLoaded(name)&&~bdIsLoaded(sourceName),...
    'Close V14O and V14P first; do not discard unsaved work.');
if isfile(target)
    backup=fullfile(res,[name '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(target,backup);assert(ok,'Backup failed: %s',msg);
    fprintf('[V14P] Old V14P backed up: %s\n',backup);
end
[ok,msg]=copyfile(source,target,'f');assert(ok,'Cannot clone source: %s',msg);
load_system(target);load_system('nesl_utility');
try
    ids={'FL','FR','RL','RR'};
    for k=1:numel(ids)
        id=ids{k};
        sensor=[name '/' id '_Wheel_Transform_Sensor'];
        assert(getSimulinkBlockHandle(sensor)>0,'Missing sensor for %s',id);
        dp=get_param(sensor,'DialogParameters');
        assert(isfield(dp,'SenseR'), 'SenseR is absent on %s',sensor);
        set_param(sensor,'SenseR','on');
        properties=simscape.connectionPortProperties(sensor);
        n=string({properties.Name});
        idx=find(strcmpi(n,'R_out') | strcmpi(n,'R'),1);
        assert(~isempty(idx),'No physical rotation matrix output for %s. Ports: %s',...
            id,strjoin(cellstr(n),', '));
        pName=char(n(idx));
        converter=[name '/' id '_V14P_Rotation_Converter'];
        recorder=[name '/' id '_V14P_Rotation_Log'];
        pos=[1900 750+(k-1)*2350];
        add_block('nesl_utility/PS-Simulink Converter',converter,...
            'Unit','1','Position',[pos pos+[150 55]]);
        add_block('simulink/Sinks/To Workspace',recorder,...
            'VariableName',['F1_V14P_R_' id],'SaveFormat','Timeseries',...
            'Position',[pos+[210 0] pos+[360 55]]);
        pn=string({simscape.connectionPortProperties(converter).Name});
        ii=find(strcmpi(pn,'input'),1);
        assert(~isempty(ii),'Physical converter input missing for %s',id);
        simscape.addConnection(sensor,pName,converter,char(pn(ii)),...
            'autorouting','off');
        add_line(name,[id '_V14P_Rotation_Converter/1'],...
            [id '_V14P_Rotation_Log/1'],'autorouting','off');
        fprintf('[V14P] %s: rotation matrix sensor enabled: %s -> converter.\n',id,pName);
    end
    set_param(name,'Description',['V14P non-destructive V14O clone. ' ...
        'Direct chassis-to-upright wheel-frame rotation matrix sensors. ' ...
        'Not a real tire or steering-system kinematics certification.']);
    save_system(name,target);
    fprintf('[V14P] BUILT %s\n',target);
    result=struct('model',name,'file',target,'sourcePreserved',true,...
        'solverVerified',false);
catch ME
    if bdIsLoaded(name),close_system(name,0);end
    fprintf(2,'[V14P] Build failed: %s\n[SAFE] V14O not edited.\n',ME.message);
    rethrow(ME);
end
end
