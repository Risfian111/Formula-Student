function f1_v11_live_sink_sfun(block)
% Live graphics S-function, updated at 10 Hz in simulation time.
% Reads 17x1 vector: [14 states; throttle; brake; steer].
% Normal simulation only. Its scalar output is a diagnostics speed signal.
setup(block);
end
function setup(block)
block.NumDialogPrms=0;
block.NumInputPorts=1;
block.NumOutputPorts=1;
block.SetPreCompInpPortInfoToDynamic;
block.SetPreCompOutPortInfoToDynamic;
block.InputPort(1).Dimensions=17;
block.InputPort(1).DatatypeID=0;
block.InputPort(1).Complexity='Real';
block.InputPort(1).DirectFeedthrough=true;
block.OutputPort(1).Dimensions=1;
block.OutputPort(1).DatatypeID=0;
block.OutputPort(1).Complexity='Real';
block.SampleTimes=[0.1 0];
block.RegBlockMethod('Outputs',@Outputs);
block.RegBlockMethod('Terminate',@Terminate);
end
function Outputs(block)
u=double(block.InputPort(1).Data(:));
block.OutputPort(1).Data=3.6*hypot(u(4),u(5));
try
    f1_v11_viewer('update',double(block.CurrentTime),u(1:14),u(15:17));
catch ME
    % Graphics failure must NOT corrupt physical vehicle state simulation.
    persistent warnOnce
    if isempty(warnOnce)
        warning('F1V11:ViewerUpdate','3D drawing failed (physics continues): %s',ME.message);
        warnOnce=true;
    end
end
end
function Terminate(~)
% Viewer intentionally remains open at the last frame.
end
