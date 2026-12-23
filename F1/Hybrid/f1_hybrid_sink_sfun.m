function f1_hybrid_sink_sfun(block)
% V13.3 passive Multibody observer. 15x1 input, one dummy output.
% [XYZ (3); RPY (3); wheel rates (4); wheel camber (4); steer (1)]
setup(block);
end

function setup(block)
block.NumDialogPrms=0;
block.NumInputPorts=1;
block.NumOutputPorts=1;
block.SetPreCompInpPortInfoToDynamic;
block.SetPreCompOutPortInfoToDynamic;
block.InputPort(1).Dimensions=15;
block.InputPort(1).DatatypeID=0;
block.InputPort(1).Complexity='Real';
block.InputPort(1).DirectFeedthrough=true;
block.OutputPort(1).Dimensions=1;
block.OutputPort(1).DatatypeID=0;
block.OutputPort(1).Complexity='Real';
block.SampleTimes=[0.1 0];
block.RegBlockMethod('Start',@Start);
block.RegBlockMethod('Outputs',@Outputs);
block.RegBlockMethod('Terminate',@Terminate);
end

function Start(~)
key='F1_HYBRID_V132_STATUS'; % compatibility with V13.2 checker
if isappdata(0,key), rmappdata(0,key); end
S=struct('samples',0,'viewerSamples',0,'badSamples',0, ...
    'lastTime_s',nan,'firstXYZ',nan(3,1),'lastXYZ',nan(3,1), ...
    'lastSpeed_kph',nan,'lastError','', ...
    'viewerUpdated',false,'lastSteer',nan,'version','V13.3');
setappdata(0,key,S);
try
    f1_hybrid_bridge('create');
catch ME
    S.lastError=describeError(ME);
    setappdata(0,key,S);
    warning('F1HybridV133:ViewerInit','Viewer init failed; physics unaffected: %s',S.lastError);
end
end

function Outputs(block)
block.OutputPort(1).Data=0;
key='F1_HYBRID_V132_STATUS';
try
    sig=double(block.InputPort(1).Data(:));
    if numel(sig)~=15 || any(~isfinite(sig))
        if isappdata(0,key)
            S=getappdata(0,key);
            S.badSamples=S.badSamples+1;
            S.lastError='Invalid signal: expected finite 15x1 numeric vector.';
            setappdata(0,key,S);
        end
        return;
    end
    t=double(block.CurrentTime);
    % Count physical input independently of whether the viewer renders it.
    if isappdata(0,key)
        S=getappdata(0,key);
        if S.samples==0
            S.firstXYZ=sig(1:3);
            S.lastSpeed_kph=0;
        else
            dt=t-S.lastTime_s;
            if isfinite(dt) && dt>1e-8
                S.lastSpeed_kph=3.6*hypot(sig(1)-S.lastXYZ(1),sig(2)-S.lastXYZ(2))/dt;
            end
        end
        S.samples=S.samples+1;
        S.lastTime_s=t;
        S.lastXYZ=sig(1:3);
        S.lastSteer=sig(15);
        setappdata(0,key,S);
    end
    % This can fail without implying that the physical input was absent.
    f1_hybrid_bridge('update',t,sig(1:3),sig(4:6),sig(7:10),sig(11:14),sig(15));
    if isappdata(0,key)
        S=getappdata(0,key);
        S.viewerSamples=S.viewerSamples+1;
        S.viewerUpdated=true;
        S.lastError='';
        setappdata(0,key,S);
    end
catch ME
    persistent lastWarning
    err=describeError(ME);
    if isappdata(0,key)
        S=getappdata(0,key);
        S.lastError=err;
        setappdata(0,key,S);
    end
    if isempty(lastWarning) || block.CurrentTime<lastWarning || block.CurrentTime-lastWarning>15
        warning('F1HybridV133:ViewerUpdate','Hybrid receiver warning: %s',err);
        lastWarning=double(block.CurrentTime);
    end
end
end

function Terminate(~)
% Leave status and final frame accessible to the user.
end

function s=describeError(ME)
s=ME.message;
if ~isempty(ME.stack)
    s=sprintf('%s [at %s:%d]',s,ME.stack(1).name,ME.stack(1).line);
end
end
