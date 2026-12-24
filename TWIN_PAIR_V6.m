function report=TWIN_PAIR_V6(training,test,reference,number)
% Use two independent DAQ sessions. Optional argument 3 is a simulation aligned to session B.
% TWIN_PAIR_V6('A.csv','B.csv','model_B.csv','01')
root=fileparts(mfilename('fullpath'));v=fullfile(root,'V6');addpath(fullfile(v,'matlab'),'-begin');
if nargin==0,report=START_V6('HOLDOUT');return;end
assert(nargin>=2,'Supply independent A and B files.');
if nargin<3,reference='';end
if nargin<4,number='01';end
[ok,a]=fileattrib(char(training));assert(ok && ~a.directory,'Training CSV not found.');
[ok,b]=fileattrib(char(test));assert(ok && ~b.directory,'Test CSV not found.');
folder=fullfile(root,'results',['FS6_PAIR_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
assert(~isfolder(folder));mkdir(folder);
py=fs6_exec('python');id=char(string(number));
fs6_exec('run',{py,'-B',fullfile(v,'core','holdout6.py'),folder,'--train',a.Name,'--test',b.Name,'--number',id},v,fullfile(folder,'pair.log'));
report=jsondecode(fileread(fullfile(folder,'holdout.json')));report.folder=folder;
args={py,'-B',fullfile(v,'core','twin6.py'),b.Name,folder,'--number',id};
if strlength(string(reference))>0
    [ok,r]=fileattrib(char(reference));assert(ok && ~r.directory,'Reference CSV not found.');
    args=[args {'--reference',r.Name}];
end
fs6_exec('run',args,v,fullfile(folder,'twin.log'));
report.testObserver=jsondecode(fileread(fullfile(folder,'twin.json')));
fprintf('[V6] Session B RMSE nominal %.5f V | fitted %.5f V | %s\n',report.baseline_rmse_V,report.holdout_rmse_V,folder);
web(fullfile(folder,'Twin.html'),'-browser');
end
