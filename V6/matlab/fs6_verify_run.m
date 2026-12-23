function check=fs6_verify_run(folder,meta)
% Independent CSV and substep checks from the same snapshot, shared by all backends.
f=fullfile(folder,'checks.json');
if ~isfile(f)
    check=struct('sampled',false,'passed',false,'rows',0,'reason','No checks.json. See worker.log.');
else
    check=jsondecode(fileread(f));
end
if ~check.passed
    warning('FS6:Checks','%s stopped or failed. Review checks.json and worker.log in %s.',meta.scenario,folder);
end
save(fullfile(folder,'checks.mat'),'check');
end
