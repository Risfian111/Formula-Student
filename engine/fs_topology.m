function fs_topology(mdl,gp)
% Convert the local unpacked 25.2.4.12 vehicle, keeping the upstream bus API.
% Do not use this on a user-edited or already converted model.
v=[mdl '/Vehicle/Vehicle/Powertrain'];
p=[v '/Power/Electric L1 R1 L2 R2'];
assert(getSimulinkBlockHandle([p '/Motor L2/Motor'])>0,'Unsupported project structure.');
members=get_param([p '/Simscape Bus'],'HierarchyStrings');
if iscell(members) || (isstring(members) && ~isscalar(members)),members=strjoin(members,';');end
assert(strcmp(members,'ShaftL1;ShaftR1;ShaftL2;ShaftR2'), ...
    'Power bus member order changed. Conversion stopped.');
load_system('FSDrive_lib');
for suffix={'L1','R1','R2'}
    old=[p '/Motor ' suffix{1}];
    assert(getSimulinkBlockHandle([old '/Motor'])>0,'Motor already modified.');
    % Keep the same port blocks, bus elements and mask. Destroy only internals
    % in the new working copy. No unconnected electrical or heat source remains.
    lines=find_system(old,'FindAll','on','LookUnderMasks','all','SearchDepth',1,'Type','line');
    while ~isempty(lines)
        delete_line(lines(1));
        lines=find_system(old,'FindAll','on','LookUnderMasks','all','SearchDepth',1,'Type','line');
    end
    blks=find_system(old,'SearchDepth',1,'LookUnderMasks','all','Type','Block');
    for k=1:numel(blks)
        name=blks{k};
        if strcmp(name,old),continue;end
        if ~ismember(get_param(name,'BlockType'),{'Inport','Outport','PMIOPort'})
            delete_block(name);
        end
    end
    passive=[old '/Open boundary'];
    insertSSC(passive,'PassivePort',[146 75 212 190]);
    ph=get_param(passive,'PortHandles');
    assert(numel(ph.LConn)==3 && numel(ph.RConn)==1,'Invalid boundary ports.');
    ports={'+','-','H','R'};
    terminals=[ph.LConn(:);ph.RConn(:)];
    for k=1:4
        a=get_param([old '/' ports{k}],'PortHandles');
        b=[a.LConn(:);a.RConn(:)];
        assert(numel(b)==1);
        add_line(old,b,terminals(k),'autorouting','on');
    end
    add_block('simulink/Sinks/Terminator',[old '/No demand'],'Position',[190 18 215 42]);
    add_line(old,'Tr/1','No demand/1','autorouting','on');
    add_block('simulink/Sources/Constant',[old '/Inactive'],'Value','0','Position',[45 145 75 169]);
    for s={'','1','2'}
        add_line(old,'Inactive/1',['Out Bus Element' s{1} '/1'],'autorouting','on');
    end
    set_param(old,'BackgroundColor','[0.85 0.85 0.85]','Name',['Passive ' suffix{1}]);
end
% Keep the signal label MotorL2 because it is consumed by the upstream template.
% Physically the only motor now turns the carrier, not the left wheel.
a=get_param([p '/Motor L2'],'PortHandles'); z=get_param([p '/Passive R2'],'PortHandles');
bus=get_param([p '/Simscape Bus'],'PortHandles');
assert(numel(bus.LConn)==4);
for k=3:4
    h=get_param(bus.LConn(k),'Line');
    assert(h>0,'Missing rear shaft line');delete_line(h);
end
set_param([p '/Simscape Bus'],'Position',[1210 290 1265 409]);
diff=[p '/FS01 Open differential'];
insertSSC(diff,'OpenDiff',[1005 313 1120 401]);
d=get_param(diff,'PortHandles');
assert(numel(d.LConn)==1 && numel(d.RConn)==2);
add_line(p,a.RConn(1),d.LConn(1),'autorouting','on');
add_line(p,d.RConn(1),bus.LConn(3),'autorouting','on');
add_line(p,d.RConn(2),bus.LConn(4),'autorouting','on');
% Isolated unused port only, never connected to the drive bus.
ref=[p '/Unused port reference'];
add_block('fl_lib/Mechanical/Rotational Elements/Mechanical Rotational Reference', ...
    ref,'Position',[970 485 1000 515]);
rr=get_param(ref,'PortHandles');
add_line(p,z.RConn(1),rr.LConn(1),'autorouting','on');
set_param([p '/Motor L2'],'BackgroundColor','[0.65 0.93 0.6]','Name','FS01 Traction motor');
set_param([mdl '/Controller'],'popup_control','Default');
controller=[mdl '/Controller/Default/Power Control'];
set_param(controller,'trq_ratio_front','0','trq_max','Control.Default.maxTrqRequest');
% Routing checked against MMotorL2Demand, MMotorR2Demand, MMotorL1Demand, MMotorR1Demand.
for k=1:4
    set_param([controller '/Gain' num2str(k)],'Gain',num2str(double(k==1)));
end
set_param(mdl,'Description',sprintf(['FS01 single traction motor / open differential / RWD.\n' ...
    'Legacy class names retained only for bus and variant compatibility.\n' ...
    'Run START_FS from FormulaLab to apply parameters.']));
fs_log_setup(mdl,gp);
end

function insertSSC(dest,kind,box)
% SSC blocks may use the first comment or the component identifier.
a=find_system('FSDrive_lib','SearchDepth',1,'Type','Block');
hit=a(strcmp(cellfun(@(b)get_param(b,'Name'),a,'UniformOutput',false),kind));
if isempty(hit)
    hit={};
    for k=1:numel(a)
        if isfield(get_param(a{k},'ObjectParameters'),'ComponentPath') && ...
               endsWith(get_param(a{k},'ComponentPath'),['.' kind])
            hit{end+1}=a{k}; %#ok<AGROW>
        end
    end
end
assert(numel(hit)==1,'Missing generated Simscape block %s',kind);
add_block(hit{1},dest,'Position',box);
end
