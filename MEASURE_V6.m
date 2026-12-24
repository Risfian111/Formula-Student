function report=MEASURE_V6(directory)
% Compare optional measured curves. Headers and SI units are in V6/inputs.
if nargin==0,report=START_V6('GEOMETRY');return;end
root=fileparts(mfilename('fullpath'));v=fullfile(root,'V6');addpath(fullfile(v,'matlab'),'-begin');
[ok,f]=fileattrib(char(directory));assert(ok && f.directory,'Supply one directory containing measurement CSVs.');
out=fullfile(root,'results',['FS6_MEASURE_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);assert(~isfolder(out));mkdir(out);
fs6_exec('run',{fs6_exec('python'),'-B',fullfile(v,'core','engineering6.py'),out,'--measured',f.Name},v,fullfile(out,'compare.log'));
report=jsondecode(fileread(fullfile(out,'engineering.json')));report.folder=out;
disp(report.comparisons);
end
