function r=fs_case(id,f,folder,savedLog)
% FS01_SOC_101. Only raw FS01Log contains SOC in percentage points.
if nargin==4
    assert(strcmp(id,'SMOKE'));
    log=savedLog;stop=4;isStraight=false;
    gp=(numel(log.Data)==35*numel(log.Time));
    observer=struct('mode','MAT replay','frames',0);
else
mdl='sm_car';isStraight=false;gp=strcmp(f.mode,'FS01_GP');
observer=struct('mode','disabled','frames',0);
switch id
    case 'SKIDPAD'
        sm_car_config_maneuver(mdl,'Skidpad');stop=100;
    case 'RACE'
        sm_car_config_maneuver(mdl,'CRG Hockenheim F');stop=20;
    case 'HOCKENHEIM'
        sm_car_config_maneuver(mdl,'CRG Hockenheim F');stop=400;
    otherwise
        sm_car_config_maneuver(mdl,'WOT Braking');
        u=evalin('base','Maneuver');initial=evalin('base','Init');
        initial.Chassis.vChassis.Value=[0 0 0];
        initial.Axle1.nWheel.Value(1:2)=0; initial.Axle2.nWheel.Value(1:2)=0;
        assignin('base','Init',initial);
        u.Accel.t.Value=[0 .1 .65 6 6.2 200];
        u.Accel.rPedal.Value=[0 0 .43 .43 0 0];
        u.Brake.rPedal.Value=zeros(size(u.Brake.t.Value));
        stop=9;
        switch id
            case 'SMOKE'
                stop=4;
                if gp,fs_start_scene(mdl);end
            case 'ACCEL'
                isStraight=true;u.Accel.rPedal.Value=[0 0 .77 .77 0 0];
                set_param([mdl '/Check'],'start_check_time_max_dist','0.5', ...
                    'max_dist_threshold',num2str(initial.Chassis.sChassis.Value(1)+75));
            case {'BRAKE','COAST'}
                u.Accel.t.Value=[0 .1 .65 3.8 4 200];
                if strcmp(id,'BRAKE')
                    u.Brake.t.Value=[0 4 4.4 15 16 200];u.Brake.rPedal.Value=[0 0 .45 .45 0 0];
                end
                stop=12;
            case 'STEP'
                u.Steer.t.Value=[0 2.5 2.7 4 4.2 200];
                u.Steer.aWheel.Value=[0 0 .22 .22 0 0];stop=6;
            case 'SLALOM'
                u.Accel.rPedal.Value=[0 0 .26 .26 0 0];
                t=0:.02:8; u.Steer.t.Value=[t 200];
                u.Steer.aWheel.Value=[.30*sin(2*pi*.65*max(0,t-2)).*min(1,max(0,8-t)) 0];
        end
        assignin('base','Maneuver',u);
end
fs_assert_model(mdl,gp);
scene=get_param([mdl '/World'],'popup_scene');
if gp && ismember(id,{'SMOKE','RACE','HOCKENHEIM'})
    assert(strcmp(scene,'CRG Hockenheim F'),'Unexpected World scene.');
end
if gp
    root=fileparts(fileparts(mfilename('fullpath')));
    fs_viewer('arm',root,id,f.viewer);
end
in=Simulink.SimulationInput(mdl);
in=in.setModelParameter('StopTime',num2str(stop),'SimulationMode','normal');
out=sim(in);log=out.get('FS01Log');
if gp
    observer=fs_viewer('finish');
    % A missing optional clock diagnostic must not prevent saving FS01Log.
    try
        recordedTime=out.get('FS01GPClock');
        observer.clockSamples=numel(recordedTime.Time);
    catch clockErr
        observer.clockIssue=clockErr.message;
    end
end
end
assert(isa(log,'timeseries'),'Expected a Timeseries at FS01Log.');
[~,names]=fs_channels(gp);tt=double(log.Time(:));a=double(squeeze(log.Data));
if size(a,1)==numel(names) && size(a,2)==numel(tt) && (numel(tt)~=numel(names) || ~log.IsTimeFirst),a=a.';end
assert(isequal(size(a),[numel(tt) numel(names)]) && numel(tt)>2,'Telemetry dimension error.');
assert(all(isfinite(tt)) && all(diff(tt)>=0),'Invalid time base.');
[tt,k]=unique(tt,'last');a=a(k,:);
assert(numel(tt)>2,'Insufficient distinct timestamps.');
T=array2table([tt a],'VariableNames',[{'time_s'} names]);
% Battery/Gain2 converts fraction to percent before VehBus.
T.soc_pct=T.soc; T.soc=T.soc_pct/100;
if gp
    T.speed_kmh=3.6*hypot(T.vx_mps,T.vy_mps);
    T.path_m=[0;cumsum(hypot(diff(T.x_m),diff(T.y_m)))];
    T.power_kW=T.pack_A.*T.pack_V/1000;
end
base=fullfile(folder,id);writetable(T,[base '.csv']); save([base '.mat'],'log','f','id');
assert(all(isfinite(a),'all') && tt(end)>0,'Non-finite or empty simulation.');
rear=[T.shaft_RL_Nm T.shaft_RR_Nm];
r=struct('caseName',id,'samples',height(T),'end_s',tt(end), ...
 'frontPeak_Nm',max(abs([T.shaft_FL_Nm;T.shaft_FR_Nm])), ...
 'rearMismatch_Nm',max(abs(rear(:,1)-rear(:,2))), ...
 'rearPeak_Nm',max(abs(rear),[],'all'),'peakMotor_Nm',max(abs(T.motor_Nm)), ...
 'socStart',T.soc(1),'socEnd',T.soc(end),'travel_m',sum(hypot(diff(T.x_m),diff(T.y_m))), ...
 'terminalSigned_Wh',trapz(tt,T.pack_V.*T.pack_A)/3600);
r.observer=observer;r.channels=size(a,2);
if nargin~=4,r.visualScene=scene;end
r.csv=[base '.csv'];g=f.gates;
r.socStart_pct=T.soc_pct(1); r.socEnd_pct=T.soc_pct(end);
r.minPack_V=min(T.pack_V); r.socRange_pct=[min(T.soc_pct) max(T.soc_pct)];
c=struct();
c.frontZero=r.frontPeak_Nm<g.front_zero_Nm;
c.rearMatch=r.rearMismatch_Nm<g.rear_match_Nm;
c.rearEngaged=r.rearPeak_Nm>g.min_rear_peak_Nm;
c.motorEngaged=r.peakMotor_Nm>1;
c.voltagePositive=r.minPack_V>0;
c.socRange=min(T.soc)>=0 && max(T.soc)<=1.001;
c.socScale=abs(T.soc(1)-f.battery.initial_soc)<0.01;
c.motion=r.travel_m>0.2;
if ismember(id,{'SMOKE','RACE'}),c.duration=tt(end)>=stop-1e-5;end
if strcmp(id,'HOCKENHEIM')
    r.requestedLimit_s=stop;r.limitReached=tt(end)>=stop-1e-5;
    r.lapCertified=false; % a timed simulation is not a finish-line detector
end
if isStraight
    x=T.x_m-T.x_m(1);j=find(x>=75-1e-5,1);r.reached75m=~isempty(j);
    if ~isempty(j) && j>1
        r.crossing75_s=interp1(x(j-1:j),tt(j-1:j),75,'linear','extrap');
    end
    c.reached75m=r.reached75m;
end
if strcmp(id,'SKIDPAD')
    rad=g.target_skid_radius_m;
    e=min(abs(hypot(T.x_m,T.y_m-rad)-rad),abs(hypot(T.x_m,T.y_m+rad)-rad));
    r.onCircleSampleFraction=mean(e<g.path_halfwidth_m); % includes entry and exit
end
if strcmp(id,'BRAKE')
    i=find(tt>=4,1);if ~isempty(i),r.travelAfterBrake_m=T.x_m(end)-T.x_m(i);end
end
r.checks=c; names=fieldnames(c); passed=structfun(@(v)logical(v),c);
r.failedChecks=names(~passed);r.driveChecks=all(passed);
if ~r.driveChecks,fprintf(2,'[FS01] FAIL: %s\n',strjoin(r.failedChecks,', '));end
r.note='Shaft checks only. Event completion, safety, competition and measured correlation are separate checks.';
end
