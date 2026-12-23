function f1_v11_driver_sfun(block)
% Directly selects controller command while Simulink executes.
% Port input = [simulation time; 14 vehicle states] (15x1).
% Port output = [throttle; brake; road wheel steering angle] (3x1).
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
block.OutputPort(1).Dimensions=3;
block.OutputPort(1).DatatypeID=0;
block.OutputPort(1).Complexity='Real';
block.SampleTimes=[0 0];
block.RegBlockMethod('Outputs',@Outputs);
end
function Outputs(block)
y=double(block.InputPort(1).Data(:));
cmd=f1_driver_track(y(1),y(2:15));
if isappdata(0,'F1_V11_CONTROL')
    C=getappdata(0,'F1_V11_CONTROL');
    if isstruct(C) && isfield(C,'manual') && C.manual
        P=f1_parameters_2026();
        cmd=[min(1,max(0,C.throttle)); ...
             min(1,max(0,C.brake)); ...
             P.steerMax*min(1,max(-1,C.steer))];
    end
end
assert(numel(cmd)==3 && all(isfinite(cmd)),'F1V11:DriverInvalid');
block.OutputPort(1).Data=reshape(cmd,3,1);
end
