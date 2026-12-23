function fs6_sfun(b)
% Explicit sensor delay lives on the diagram, never in the tyre model.
b.NumDialogPrms=0;b.NumInputPorts=1;b.NumOutputPorts=1;
b.SetPreCompInpPortInfoToDynamic;b.SetPreCompOutPortInfoToDynamic;
b.InputPort(1).Dimensions=48;b.InputPort(1).DatatypeID=0;
b.InputPort(1).Complexity='Real';b.InputPort(1).DirectFeedthrough=true;
b.OutputPort(1).Dimensions=105;b.OutputPort(1).DatatypeID=0;b.OutputPort(1).Complexity='Real';
b.SampleTimes=[.02 0];
b.RegBlockMethod('Start',@initialise);b.RegBlockMethod('Outputs',@outputs);
b.RegBlockMethod('Terminate',@release);
end
function initialise(b)
fs6_session('open',b);
end
function outputs(b)
b.OutputPort(1).Data=fs6_session('step',b);
end
function release(b)
fs6_session('close',b);
end
