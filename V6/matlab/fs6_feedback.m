function fs6_feedback(sensors,folder)
% Preserve the actual To Workspace time vector including the controller delay.
assert(isa(sensors,'timeseries'),'FS6:Capture','Expected FS6sense timeseries.');
t=double(sensors.Time(:));x=squeeze(double(sensors.Data));
if size(x,1)~=numel(t) && size(x,2)==numel(t),x=x.';end
assert(isequal(size(x),[numel(t),48]) && numel(t)>2,'FS6:Capture','Need 48 channels.');
assert(all(isfinite(t)) && all(isfinite(x(:))) && all(diff(t)>0),'FS6:Clock','Invalid physical feedback.');
file=fullfile(folder,'feedback.csv');
fid=fopen(file,'wt');assert(fid>=0,'Cannot write %s',file);
done=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,[repmat('%.17g,',1,48) '%.17g\n'],[t x].');
end
