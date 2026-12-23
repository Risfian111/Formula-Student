function report=fs6_finish(v,folder,py,displayWeb)
report=jsondecode(fileread(fullfile(folder,'race.json')));
fprintf('[V6] %s | %.2f s | %d contacts | %d plans\n',report.method,report.duration_s,report.contact_samples,report.plans);
if report.contact_samples>0 || report.min_center_margin_m<0
    warning('FS6:Contact','Review contact and road margins before interpreting the run.');
end
if report.maxSensorPredictionDifference>.05
    warning('FS6:Residual','Inspect sensor scaling and units. Predictor residual %.4g.',report.maxSensorPredictionDifference);
end
if report.frames>=2
    dest=fullfile(folder,'Grid06.html');
    fs6_exec('run',{py,'-B',fullfile(v,'web','build6.py'),folder},v,fullfile(folder,'viewer.log'));
    fprintf('[V6] Replay %s\n',dest);
    if displayWeb,web(dest,'-browser');end
end
end
