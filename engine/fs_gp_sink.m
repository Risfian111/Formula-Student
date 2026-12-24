function fs_gp_sink(block)
% One-way tap. A closed figure or renderer failure must not affect the drive.
block.NumDialogPrms=0;
block.NumInputPorts=1;block.NumOutputPorts=1;
block.SetPreCompInpPortInfoToDynamic;
block.SetPreCompOutPortInfoToDynamic;
block.InputPort(1).Dimensions=35;
block.InputPort(1).DatatypeID=0;
block.InputPort(1).Complexity='Real';
block.InputPort(1).DirectFeedthrough=true;
block.OutputPort(1).Dimensions=1;
block.OutputPort(1).DatatypeID=0;
block.OutputPort(1).Complexity='Real';
block.SampleTimes=[.05 0];
block.RegBlockMethod('Outputs',@sample);
end
function sample(block)
persistent reported
block.OutputPort(1).Data=double(block.CurrentTime);
try
    fs_viewer('sample',double(block.CurrentTime),double(block.InputPort(1).Data(:)));
catch err
    if isempty(reported) || block.CurrentTime==0
        warning('FS01:Observer','Rendering issue. CSV logging continues. %s',err.message);
        reported=true;
    end
end
end
