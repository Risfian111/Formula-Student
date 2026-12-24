function report=fs6_solo()
% Supplement the V3 shaft checks with event-level evidence, without changing the source model.
report=START_FS('ALL');
ids={'SMOKE','ACCEL','BRAKE','COAST','STEP','SLALOM','SKIDPAD'};
cases=struct();
for k=1:numel(ids)
    key=ids{k};q=struct('ran',false,'passed',false);
    if isfield(report.runs,key)
        r=report.runs.(key);x=readtable(r.csv);q.ran=true;q.shaft=r.driveChecks;
        q.duration_s=r.end_s;q.travel_m=r.travel_m;q.Wh=r.terminalSigned_Wh;
        q.event=false;v=x.speed_kmh;t=x.time_s;
        switch key
            case 'SMOKE'
                q.event=r.end_s>=3.999 && v(end)>0;
            case 'ACCEL'
                q.event=r.reached75m && isfield(r,'crossing75_s');
            case {'BRAKE','COAST'}
                a=find(t>=4,1);
                if ~isempty(a)
                    q.loss_kmh=v(a)-v(end);q.event=q.loss_kmh>0;
                    if strcmp(key,'BRAKE'),q.event=q.event && max(x.brake)>.03;end
                end
            case 'STEP'
                q.yawExcursion_deg=rad2deg(max(x.yaw_rad)-min(x.yaw_rad));
                q.event=max(abs(x.handwheel_rad))>.05 && q.yawExcursion_deg>.1;
            case 'SLALOM'
                q.event=max(x.handwheel_rad)>.05 && min(x.handwheel_rad)<-.05 && rangeLocal(x.yaw_rad)>.005;
            case 'SKIDPAD'
                q.fraction=r.onCircleSampleFraction;
                q.event=q.fraction>.50 && r.travel_m>2*pi*9.125;
        end
        q.passed=q.shaft && q.event;
    end
    cases.(key)=q;
end
report.events=cases;
report.passed=report.originalValuesMatched==490 && all(structfun(@(v)v.passed,cases));
fs6_json(fullfile(report.folder,'events6.json'),struct('passed',report.passed,'events',cases));
end
function x=rangeLocal(v)
x=max(v)-min(v);
end
