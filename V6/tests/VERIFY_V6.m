function report=VERIFY_V6(backend)
% From FormulaLab run addpath(fullfile(pwd,'V6','tests')); report=VERIFY_V6;
% Optional VERIFY_V6('SL') or VERIFY_V6('LITE').
if nargin<1,backend='MB';end
assert(ismember(upper(char(backend)),{'MB','SL','LITE'}));
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root,'-begin');rehash;
probe=START_V6('CHECK');
assert(probe.handshake && probe.drivers==8 && probe.assets==32);
report=START_V6('START',backend);
assert(report.compiled && isfile(report.model));
assert(report.checks.sampled && report.checks.passed);
assert(report.race.duration_s>=24.99 && report.race.plans>0);
assert(isfile(fullfile(report.folder,'Grid06.html')));
raw=load(fullfile(report.folder,'sensors.mat'),'sensors');
q=raw.sensors.Data;
assert(all(isfinite(q(:))) && any(size(q)==48),'Unexpected sensor dimensions.');
ev=report.checks.evidence;
assert(ev.passed && ev.active==48 && ev.samples==1252 && ev.rows_checked==2008 && strcmp(ev.file,'feedback.csv'), ...
    'FS6:Compare','Review feedback_check.json for channel excursions and synchronisation.');
assert(report.race.contact_samples==0 && report.race.min_center_margin_m>=0);
fprintf('[V6] PASS %s | %d rows | Min progress %.2f m | %s\n', ...
    report.backend,report.checks.rows,min(report.checks.progress_m),report.folder);
end
