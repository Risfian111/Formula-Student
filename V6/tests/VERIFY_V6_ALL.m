function summary=VERIFY_V6_ALL(folder)
% Preserve partial results. Compare the recorded plant as well as the derived CSV.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin==0
    folder=fullfile(root,'results',['FS6_COMPARE_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);mkdir(folder);
end
modes={'SL','LITE','MB'};
summary=table(string(modes(:)),zeros(3,1),nan(3,1),nan(3,1),nan(3,1),nan(3,1),nan(3,1),nan(3,1),false(3,1),strings(3,1),strings(3,1), ...
    'VariableNames',{'Backend','Active','Position_m','Speed_kmh','YawRate_dps','Energy_Wh','Yaw_deg','Velocity_mps','Pass','Folder','Detail'});
file=fullfile(folder,'backends.csv');fprintf('[V6] Comparison %s\n',file);
baselineReady=false;
for k=1:3
    try
        r=VERIFY_V6(modes{k});
        summary.Folder(k)=string(r.folder);summary.Active(k)=r.checks.evidence.active;
        b=readtable(fullfile(r.folder,'grid.csv'),'TextType','string');
        measured=readmatrix(fullfile(r.folder,'feedback.csv'));
        if k==1,a=b;baseline=measured;baselineReady=true;end
        assert(baselineReady,'SL baseline unavailable.');
        assert(isequal(a.number,b.number) && isequal(a.time_s,b.time_s) && ...
            isequal(size(baseline),size(measured)) && max(abs(baseline(:,1)-measured(:,1)))<1e-8,'Clock or grid mismatch.');
        d=measured(:,2:end)-baseline(:,2:end);
        assert(all(isfinite(d(:))),'NaN/Inf in measured channels.');
        summary.Position_m(k)=max([max(hypot(d(:,1:6:end),d(:,2:6:end)),[],'all') max(hypot(b.x_m-a.x_m,b.y_m-a.y_m))]);
        summary.Speed_kmh(k)=max(abs(b.speed_kmh-a.speed_kmh));
        summary.YawRate_dps(k)=max([max(abs(rad2deg(d(:,6:6:end))),[],'all') max(abs(b.yaw_rate_dps-a.yaw_rate_dps))]);
        summary.Energy_Wh(k)=max(abs(b.net_Wh-a.net_Wh));
        summary.Yaw_deg(k)=max(abs(rad2deg(d(:,3:6:end))),[],'all');
        summary.Velocity_mps(k)=max(hypot(d(:,4:6:end),d(:,5:6:end)),[],'all');
        summary.Pass(k)=summary.Active(k)==48 && all(summary{k,3:8}<=[.50 1 3 2 1 1/3.6]);
        if ~summary.Pass(k),summary.Detail(k)="Study tolerance exceeded";end
    catch ME
        summary.Detail(k)=string(ME.message);
        fs6_json(fullfile(folder,[modes{k} '_error.json']),struct('message',getReport(ME,'extended','hyperlinks','off')));
    end
    writetable(summary,file);disp(summary(k,:));
end
assert(all(summary.Pass),'FS6:Comparison','One or more backends failed. Review %s',file);
end
