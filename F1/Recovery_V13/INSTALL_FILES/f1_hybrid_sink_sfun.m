function f1_hybrid_sink_sfun(block)
% Passive data sink for Simscape Multibody --> F1 V12 live renderer.
% Port 1: fixed 14x1 vector extracted with Bus Selector and Mux:
%   xyz(1:3), rpy(4:6), wheelRate(7:10), camber(11:14)
% Port 2: steering wheel angle scalar from Driver bus.
% One scalar diagnostics output goes to a Terminator (physics unaffected).
setup(block);
end
function setup(block)
block.NumDialogPrms=0;
block.NumInputPorts=2;
block.NumOutputPorts=1;
block.SetPreCompOutPortInfoToDynamic;
block.OutputPort(1).Dimensions=1;
block.OutputPort(1).DatatypeID=0;
block.OutputPort(1).Complexity='Real';
block.SetPreCompInpPortInfoToDynamic;
block.InputPort(1).Dimensions=14;
block.InputPort(2).Dimensions=1;
for i=1:2
    block.InputPort(i).DatatypeID=0;
    block.InputPort(i).Complexity='Real';
    block.InputPort(i).DirectFeedthrough=true;
end
block.SampleTimes=[0.1 0];
block.RegBlockMethod('Start',@Start);
block.RegBlockMethod('Outputs',@Outputs);
block.RegBlockMethod('Terminate',@Terminate);
end
function Start(~)
try
    f1_hybrid_bridge('create');
catch ME
    warning('F1Hybrid:ViewerInit', ...
        'Live viewer initialization failed, but physical simulation continues: %s',ME.message);
end
end
function Outputs(block)
try
    sig=double(block.InputPort(1).Data(:));
    block.OutputPort(1).Data=0; % diagnostic stub; terminated downstream
    steer=double(block.InputPort(2).Data);
    f1_hybrid_bridge('update',double(block.CurrentTime), ...
        sig(1:3),sig(4:6),sig(7:10),sig(11:14),steer);
catch ME
    persistent lastWarning
    if isempty(lastWarning) || block.CurrentTime-lastWarning>15
        warning('F1Hybrid:ViewerUpdate', ...
            'Live viewer update skipped; Multibody physics continues: %s',ME.message);
        lastWarning=block.CurrentTime;
    end
end
end
function Terminate(~)
% Preserve last frame in the viewer window.
end
