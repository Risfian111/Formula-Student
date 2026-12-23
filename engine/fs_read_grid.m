function g=fs_read_grid(root,folder)
% The time-major file has one row per car per timestamp.
g.info=jsondecode(fileread(fullfile(folder,'race.json')));
T=readtable(fullfile(folder,'grid.csv'),'VariableNamingRule','preserve');
P=readtable(fullfile(folder,'plans.csv'),'VariableNamingRule','preserve','TextType','string');
g.road=load(fullfile(root,'race','Circuit.mat'));
g.mesh=load(fullfile(root,'race','Fleet.mat'));
d=g.info.drivers;if isstruct(d),d=num2cell(d);end
n=numel(d);g.n=n;g.d=d;g.ai=0;g.p=P;
assert(n>=2 && mod(height(T),n)==0 && height(P)==g.info.plans,'Incomplete grid.');
g.t=T.time_s(1:n:end);g.finish=zeros(n,1);g.tags=cell(n,1);g.colors=zeros(n,9);
assert(all(diff(g.t)>0) && abs(g.t(end)-g.info.duration_s)<1e-4,'Incorrect time base.');
names={'s_m','offset_m','x_m','y_m','z_m','yaw_deg','pitch_deg','roll_deg', ...
    'speed_kmh','soc','motor_Nm','pack_V','pack_A','throttle','brake','FL_deg','FR_deg', ...
    'FL_rpm','FR_rpm','RL_rpm','RR_rpm','net_Wh','target_kmh','following','expanded'};
g.x=zeros(numel(g.t),29,n);
for i=1:n
    k=i:n:height(T);
    assert(all(T.time_s(k)==g.t) && all(T.number(k)==str2double(d{i}.no)),'Car order differs from configuration.');
    g.x(:,1:25,i)=T{k,names};
    g.x(:,26:29,i)=cumtrapz(g.t,g.x(:,18:21,i)*pi/30);
    g.tags{i}=sprintf('#%s   %s',d{i}.no,d{i}.name);
    for j=1:n
        if strcmp(g.info.results(j).no,d{i}.no),g.finish(i)=g.info.results(j).finish_s;end
    end
    if strcmp(d{i}.no,g.info.planner),g.ai=i;end
    for j=1:3
        fields={'base','accent','trim'};rgb=d{i}.(fields{j});
        g.colors(i,3*j-2:3*j)=hex2dec(reshape(rgb,2,3).').'/255;
    end
end
assert(g.ai>0 && all(isfinite(g.x(:))) && all(g.finish>0),'Invalid telemetry or incomplete race.');
assert(g.info.contact_samples==0 && g.info.min_center_margin_m>=0,'Inspect grid before replay.');
assert(size(g.road.xy,1)==g.info.points && numel(g.road.arena)>20,'Circuit mismatch.');
end
