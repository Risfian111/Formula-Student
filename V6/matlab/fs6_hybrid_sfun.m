function fs6_hybrid_sfun(b)
b.NumDialogPrms=0;b.NumInputPorts=1;b.NumOutputPorts=1;
b.SetPreCompInpPortInfoToDynamic;b.SetPreCompOutPortInfoToDynamic;
b.InputPort(1).Dimensions=35;b.InputPort(1).DatatypeID=0;
b.InputPort(1).Complexity='Real';b.InputPort(1).DirectFeedthrough=true;
b.OutputPort(1).Dimensions=3;b.OutputPort(1).DatatypeID=0;b.OutputPort(1).Complexity='Real';
b.SampleTimes=[.02 0];
b.RegBlockMethod('Start',@(x)dispatch('open',x));
b.RegBlockMethod('Outputs',@(x)dispatch('step',x));
b.RegBlockMethod('Terminate',@(x)dispatch('close',x));
end
function dispatch(action,b)
persistent proc last y
if strcmp(action,'close')
    if ~isempty(proc),fs6_exec('end',proc);proc=[];end
    return
end
try
    if strcmp(action,'open')
        if ~isempty(proc),fs6_exec('end',proc);proc=[];end
        opt=get_param(b.BlockHandle,'UserData');last=-1;y=zeros(3,1);
        proc=fs6_exec('spawn',{opt.py,'-B','-u',fullfile(opt.v,'core','hybrid6.py'),opt.folder}, ...
            opt.v,fullfile(opt.folder,'hybrid.log'));
        assert(strcmp(fs6_exec('receive',proc),'READY 6 HYBRID 35 3'),'Hybrid handshake failed.');
    else
        k=round(double(b.CurrentTime)/.02);
        if k~=last
            assert(k==last+1,'Hybrid step skipped.');
            v=double(b.InputPort(1).Data(:));assert(numel(v)==35 && all(isfinite(v)));
            proc.tx.println(java.lang.String([num2str(k) sprintf(' %.17g',v)]));
            row=sscanf(fs6_exec('receive',proc),'%f');
            assert(ismember(numel(row),[4 502]) && row(1)==k && all(isfinite(row)),'Bad packet');
            y=row(2:4);last=k;
            assert(all(y(2:3)>=0 & y(2:3)<=1) && abs(y(1))<1.5,'Control outside study envelope.');
        end
        b.OutputPort(1).Data=y;
    end
catch ME
    if ~isempty(proc),fs6_exec('end',proc);proc=[];end
    rethrow(ME)
end
end
