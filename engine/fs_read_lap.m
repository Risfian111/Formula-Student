function lap=fs_read_lap(file)
% Read either the companion lap or a native SMOKE / RACE / other CSV.
assert(isfile(file),'No CSV at %s',file);
T=readtable(file,'VariableNamingRule','preserve');
t=T.time_s;N=numel(t);vars=T.Properties.VariableNames;
assert(N>1 && all(isfinite(t)) && all(diff(t)>0),'Timestamps must increase.');
xyz=T{:,{'x_m','y_m','z_m'}};q=zeros(N,25);q(:,1:3)=xyz;
if ismember('yaw_rad',vars)
    q(:,4:6)=T{:,{'roll_rad','pitch_rad','yaw_rad'}};
    q(:,7:10)=T{:,{'n_FL_raw','n_FR_raw','n_RL_raw','n_RR_raw'}};
    if ismember('aToe_FL_deg',vars)
        [~,names]=fs_channels(true);
        a=T{:,names};a(:,22)=T.soc_pct;
        q=fs_live_row(a);kind='SIMSCAPE  /  REPLAY';
        assert(max(abs(T.soc*100-T.soc_pct))<1e-4,'Inconsistent SOC columns.');
    else
        % Old CSV has no measured toe or throttle. Never invent those data.
        q(:,19)=3.6*hypot(gradient(T.x_m,t),gradient(T.y_m,t));
        if ismember('soc_pct',vars),q(:,20)=T.soc_pct;else,q(:,20)=T.soc;end
        q(:,21:23)=T{:,{'motor_Nm','pack_V','pack_A'}};
        kind='SIMSCAPE  /  22 CH  /  NO TOE';
    end
else
    q(:,4:6)=deg2rad(T{:,{'roll_deg','pitch_deg','yaw_deg'}});
    q(:,7:10)=T{:,{'FL_rpm','FR_rpm','RL_rpm','RR_rpm'}}*(pi/30);
    q(:,11:12)=deg2rad(T{:,{'FL_deg','FR_deg'}});
    q(:,19:25)=[T.speed_kmh T.soc*100 T.motor_Nm T.pack_V T.pack_A T.throttle T.brake];
    kind='DEMO  /  MODEL NUMERIK';
end
assert(all(isfinite(q),'all') && min(q(:,20))>=0 && max(q(:,20))<=100.1,'Invalid telemetry.');
[~,id]=fileparts(file);id=upper(id);
ang=cumtrapz(t,q(:,7:10));
dist=[0;cumsum(hypot(diff(T.x_m),diff(T.y_m)))];
lap=struct('time',t,'q',q,'spin',ang,'distance',dist,'kind',kind,'id',id,'file',file);
end
