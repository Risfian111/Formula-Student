function report=TWIN_V6(file,reference,delay_ms,mode,number,skew_ms)
% TWIN_V6(file,reference,delay_ms,'DAQ','01'). Use '' for no reference.
root=fileparts(mfilename('fullpath'));v=fullfile(root,'V6');addpath(fullfile(v,'matlab'),'-begin');
if nargin==0
    file=fullfile(root,'examples','daq.csv');reference=fullfile(root,'examples','skidpad.csv');
elseif nargin<2
    reference='';
end
if nargin<3,delay_ms=0;end
if nargin<4,mode='DAQ';end
if nargin<5,number='01';end
if nargin<6,skew_ms=10;end
validateattributes(skew_ms,{'numeric'},{'nonnegative','scalar','finite','real','<=',250});
validateattributes(delay_ms,{'numeric'},{'nonnegative','scalar','finite','real'});
[ok,src]=fileattrib(char(file));assert(ok && ~src.directory,'Input CSV not found.');
folder=fullfile(root,'results',['FS6_TWIN_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
assert(~isfolder(folder));mkdir(folder);
args={fs6_exec('python'),'-B',fullfile(v,'core','twin6.py'),src.Name,folder, ...
    '--mode',upper(char(mode)),'--skew',num2str(skew_ms,16),'--delay',num2str(delay_ms,16),'--number',char(string(number))};
if strlength(string(reference))>0
    [ok,ref]=fileattrib(char(reference));assert(ok && ~ref.directory,'Reference CSV not found.');
    args=[args {'--reference',ref.Name}];
end
fs6_exec('run',args,v,fullfile(folder,'twin.log'));
report=jsondecode(fileread(fullfile(folder,'twin.json')));report.folder=folder;
fprintf('[V6] %d/%d valid | %.2f ms | %.3f Wh | %s\n',report.valid,report.frames,report.delay_ms,report.energy_Wh,folder);
web(fullfile(folder,'Twin.html'),'-browser');
end
