function result=fs_selftest(root,f)
% Exercise actual processing and file I/O on fabricated telemetry, without sim().
% Expected negative tests are captured locally to avoid false FAIL messages.
folder=tempname;mkdir(folder);
clean=onCleanup(@()rmdir(folder,'s')); %#ok<NASGU>
[veh,names,drv]=fs_channels(true);[old,prev]=fs_channels(false);
assert(numel(veh)==32 && numel(drv)==3 && numel(names)==35);
assert(isequal(veh(1:22),old) && isequal(names(1:22),prev));
tables=jsondecode(fileread(fullfile(root,'source','template_tables.json')));
assert(numel(tables)==19 && sum(arrayfun(@(x)numel(x.value),tables))==490);
% Keep the regression fixture independent of user-selected initial SOC.
f.battery.initial_soc=.8;
t=linspace(0,4,491).';a=zeros(numel(t),35);
a(:,1)=7.9443*(t/4).^2;a(:,3)=.30;
a(:,7:10)=repmat(t*3,1,4);a(:,17:19)=86;
a(:,20)=290;a(:,21)=5.88;a(:,22)=80-.0029*t/4;
a(:,23)=3;a(:,24)=4;a(:,25)=-5;a(:,26)=4;a(:,29)=-1;
a(:,34)=.43;
for n=[22 35]
    r=fs_case('SMOKE',f,folder,timeseries(a(:,1:n),t));
    assert(r.driveChecks && isempty(r.failedChecks) && r.samples==491 && r.channels==n);
    assert(abs(r.socStart-.80)<1e-10 && abs(r.socEnd-.799971)<1e-10);
    assert(abs(r.socEnd_pct-79.9971)<1e-9 && abs(r.travel_m-7.9443)<1e-8);
    lap=fs_read_lap(r.csv);assert(abs(lap.q(end,20)-79.9971)<1e-7);
    assert(abs(lap.spin(end,1)-24)<1e-7);
    if n==35
        assert(abs(lap.q(1,19)-18)<1e-7 && abs(lap.q(1,24)-.43)<1e-7);
        assert(max(abs(rad2deg(lap.q(1,[11 12 15]))-[5 4 1]))<1e-7);
    end
    S=load(fullfile(folder,'SMOKE.mat'),'log');
    assert(max(abs(S.log.Data(:,22)-a(:,22)))==0);
end
names={'frontZero','rearMatch','rearEngaged','motorEngaged','voltagePositive', ...
    'socRange','socScale','motion','duration'};
for j=1:numel(names)
    x=a;time=t;
    switch j
        case 1,x(:,15)=8;
        case 2,x(:,17)=70;
        case 3,x(:,17:18)=0;
        case 4,x(:,19)=0;
        case 5,x(50,20)=-1;
        case 6,x(50,22)=105;
        case 7,x(:,22)=x(:,22)/100;
        case 8,x(:,1)=0;
        case 9,time=t/2;
    end
    evalc('bad=fs_case(''SMOKE'',f,folder,timeseries(x,time));');
    assert(~bad.driveChecks && isequal(bad.failedChecks,{names{j}}),'Check %s failed',names{j});
end
demo=fs_read_lap(fullfile(root,'examples','GrandPrix.csv'));
assert(numel(demo.time)>5000 && demo.distance(end)>4500);
a=load(fullfile(root,'F1','Viewer','10_Phase3','assets','f1_v10_visual_assets.mat'));
d=load(fullfile(root,'race','Trim.mat'));
assert(numel(a.bodyParts)==12 && numel(a.sceneParts)==40 && size(a.centerlineXY,1)==572);
parts=[a.bodyParts(:);a.roadParts(:);a.sceneParts(:);d.wheels(:);d.extras(:);d.paint(:)];
for idx=1:numel(parts)
    v=parts{idx}.vertices;faces=parts{idx}.faces;
    assert(size(v,2)==3 && all(isfinite(v(:))) && all(faces(:)>=1 & faces(:)<=size(v,1)));
end
result=struct('syntheticLogs',[22 35],'negativeChecks',numel(names),'demoSamples',numel(demo.time), ...
    'passed',true,'solverRun',false);
fprintf('[FS01] PASS | synthetic logs, SOC, GP assets and replay. No Simulink simulation.\n');
end
