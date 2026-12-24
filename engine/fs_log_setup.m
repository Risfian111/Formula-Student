function fs_log_setup(mdl,gp)
% Place telemetry on a branch of the existing buses. No actuation output.
[signals,names,driver]=fs_channels(gp); n=numel(signals);
s=[mdl '/Visualization'];
add_block('simulink/Signal Routing/Bus Selector',[s '/FS01 Channels'], ...
    'OutputSignals',strjoin(signals,','),'OutputAsBus','off','Position',[225 650 235 650+24*n]);
add_block('simulink/Signal Routing/Mux',[s '/FS01 Vector'],'Inputs',num2str(numel(names)), ...
    'Position',[560 650 570 650+24*numel(names)]);
add_block('simulink/Sinks/To Workspace',[s '/FS01 Record'],'VariableName','FS01Log', ...
    'SaveFormat','Timeseries','MaxDataPoints','inf','Position',[700 880 820 920]);
add_line(s,'VehBus/1','FS01 Channels/1','autorouting','on');
for k=1:n
    add_line(s,sprintf('FS01 Channels/%d',k),sprintf('FS01 Vector/%d',k),'autorouting','on');
end
add_line(s,'FS01 Vector/1','FS01 Record/1','autorouting','on');
if ~gp,return;end
add_block('simulink/Signal Routing/Bus Selector',[s '/FS01 Driver'], ...
    'OutputSignals',strjoin(driver,','),'OutputAsBus','off','Position',[225 1440 235 1518]);
add_line(s,'DrvBus/1','FS01 Driver/1','autorouting','on');
for j=1:numel(driver)
    add_line(s,sprintf('FS01 Driver/%d',j),sprintf('FS01 Vector/%d',n+j),'autorouting','on');
end
blk=[s '/GP Live Observer'];
% Some Simulink libraries wrap the display name with a newline.
load_system('simulink');
src='simulink/User-Defined Functions/Level-2 MATLAB S-Function';
if getSimulinkBlockHandle(src)<0
    blocks=find_system('simulink/User-Defined Functions','SearchDepth',1,'Type','Block');
    labels=cellfun(@(b)regexprep(get_param(b,'Name'),'\s+',' '),blocks,'UniformOutput',false);
    k=find(strcmpi(labels,'Level-2 MATLAB S-Function'),1);
    assert(~isempty(k),'Missing Level-2 MATLAB S-Function. Run CORE in a new session.');
    src=blocks{k};
end
add_block(src,blk,'FunctionName','fs_gp_sink','Position',[700 1050 889 1102]);
% Recording the observer clock keeps this branch observable during optimisation.
add_block('simulink/Sinks/To Workspace',[s '/GP Clock'],'VariableName','FS01GPClock', ...
    'SaveFormat','Timeseries','MaxDataPoints','inf','Position',[971 1055 1100 1097]);
add_line(s,'FS01 Vector/1','GP Live Observer/1','autorouting','on');
add_line(s,'GP Live Observer/1','GP Clock/1','autorouting','on');
end
