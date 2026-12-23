function result=F1_HYBRID_RUNTIME_STATUS()
% V13.3: distinguish valid Multibody input samples from rendered frames.
key='F1_HYBRID_V132_STATUS';
if isappdata(0,key)
    result=getappdata(0,key);
else
    result=struct('samples',0,'viewerSamples',0,'badSamples',0, ...
        'lastTime_s',nan,'firstXYZ',nan(3,1),'lastXYZ',nan(3,1), ...
        'lastSpeed_kph',nan,'lastError','Not started. Run F1_HYBRID_RUN first.', ...
        'viewerUpdated',false,'lastSteer',nan,'version','V13.3');
end
if ~isfield(result,'viewerSamples'),result.viewerSamples=0;end
if ~isfield(result,'badSamples'),result.badSamples=0;end
fprintf('\n=== F1 HYBRID V13.3 RUNTIME STATUS ===\n');
fprintf('Valid physical samples  : %d\n',result.samples);
fprintf('Viewer frames updated   : %d\n',result.viewerSamples);
fprintf('Invalid physical samples: %d\n',result.badSamples);
fprintf('Last sample timestamp   : %.3f s\n',result.lastTime_s);
fprintf('Viewer update succeeded : %d\n',logical(result.viewerUpdated));
if result.samples>0
    fprintf('First XYZ -> Last XYZ  : [%.2f %.2f %.2f] -> [%.2f %.2f %.2f] m\n', ...
        result.firstXYZ,result.lastXYZ);
    fprintf('Estimated speed from XYZ: %.1f km/h\n',result.lastSpeed_kph);
end
if ~isempty(result.lastError)
    fprintf('Latest receiver error   : %s\n',result.lastError);
end
if result.samples>=5 && result.viewerSamples>=5 && result.viewerUpdated && isempty(result.lastError)
    fprintf('[PASS] Simscape physical samples AND live 3D viewer updates verified.\n');
elseif result.samples>=5
    fprintf('[PARTIAL] Simscape samples arrived, but live rendering not yet verified.\n');
else
    fprintf('[NOT VERIFIED] Physical sample stream not established.\n');
end
fprintf('This does not validate F1 dynamics, wheelbase, or suspension geometry.\n');
end
