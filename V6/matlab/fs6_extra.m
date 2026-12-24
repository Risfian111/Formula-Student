function report=fs6_extra(root,work,py,action)
v=fullfile(root,'V6');folder=fullfile(root,'results',['FS6_' action '_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);
assert(~isfolder(folder));mkdir(folder);
switch action
    case 'MATRIX'
        args={fullfile(v,'core','matrix6.py'),folder};file='matrix.csv';
    case 'GEOMETRY'
        args={fullfile(v,'core','engineering6.py'),folder};file='engineering.json';
    case 'LAB'
        args={fullfile(v,'core','lab6.py'),folder};file='lab.json';
    case 'AB'
        args={fullfile(v,'core','study6.py'),folder};file='paired.csv';
    case 'HOLDOUT'
        args={fullfile(v,'core','holdout6.py'),folder};file='holdout.json';
    case 'GEARS'
        args={fullfile(v,'core','gears6.py'),folder};file='ratios.csv';
    case 'VERIFY'
        args={fullfile(v,'tests','verify6.py')};file='';
    case 'SELFTEST'
        args={fullfile(v,'tests','all6.py')};file='';
    otherwise
        error('FS6:Action','Unknown action');
end
log=fullfile(folder,'test.log');
fprintf('[V6] %s | %s\n',action,folder);
fs6_exec('run',[{py,'-B','-u'} args],v,log);
report=struct('folder',folder,'work',work,'passed',true);
if endsWith(file,'.json')
    report.results=jsondecode(fileread(fullfile(folder,file)));disp(report.results);
elseif ~isempty(file),report.results=readtable(fullfile(folder,file));disp(report.results);
else,disp(fileread(log));disp(fileread([log '.out']));end
end
