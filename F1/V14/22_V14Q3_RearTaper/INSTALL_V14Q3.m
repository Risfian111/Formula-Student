function root = INSTALL_V14Q3(root)
% F1 V14Q3 non-destructive script installation, MATLAB R2025b.
% Usage: INSTALL_V14Q3(root)
if nargin<1 || isempty(root)
    error('V14Q3:MissingRoot', ...
        'Pass project root explicitly: INSTALL_V14Q3(root).');
end
root=char(root);
assert(isfolder(fullfile(root,'04_Results')), ...
    'The project root must contain 04_Results: %s',root);
srcFolder=fileparts(mfilename('fullpath'));
dstFolder=fullfile(root,'22_V14Q3_RearTaper');
if ~isfolder(dstFolder),mkdir(dstFolder);end
sources=dir(fullfile(srcFolder,'*.m'));
assert(numel(sources)>=4,'Incomplete V14Q3 package.');
backups={};
for k=1:numel(sources)
    from=fullfile(srcFolder,sources(k).name);
    to=fullfile(dstFolder,sources(k).name);
    if strcmpi(from,to),continue;end
    if isfile(to)
        old=fileread(to);new=fileread(from);
        if strcmp(old,new),continue;end
        if isempty(backups)
            stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
            backupDir=fullfile(dstFolder,['SCRIPT_BACKUP_' stamp]);
            mkdir(backupDir);backups={backupDir};
        end
        copyfile(to,fullfile(backups{1},sources(k).name));
    end
    [ok,msg]=copyfile(from,to,'f');
    assert(ok,'Failed to install %s: %s',sources(k).name,msg);
end
readme=fullfile(srcFolder,'README_MULAI.md');
if isfile(readme),copyfile(readme,fullfile(dstFolder,'README_MULAI.md'),'f');end
addpath(dstFolder,'-begin');
rehash;
fprintf('[V14Q3] Installed to: %s\n',dstFolder);
fprintf('[SAFE] Source V14P and original V14M/V14N/V14O models unchanged.\n');
fprintf('[NEXT] design=F1_V14Q3_design(root);\n');
fprintf('       F1_V14Q3_build(root); report=F1_V14Q3_run(root);\n');
end
