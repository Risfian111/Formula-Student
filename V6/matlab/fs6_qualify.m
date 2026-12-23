function report=fs6_qualify(root)
% A single invocation for local MATLAB tests. Existing user models are never forcibly closed.
destination=fullfile(root,'results',['FS6_QUALIFY_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);mkdir(destination);
addpath(fullfile(root,'V6','tests'),'-begin');
old=pwd;back=onCleanup(@()cd(old)); %#ok<NASGU>
names={'VERIFY','CHECK','SELFTEST','COMPARE','SOLO','HYBRID'};
report=struct('folder',destination,'version',version,'passed',false,'stages',struct());
file=fullfile(destination,'qualification.json');fprintf('[V6] %s\n',file);
skipSolo=false;
if ~isempty(which('bdIsLoaded')),skipSolo=bdIsLoaded('sm_car');end
for i=1:numel(names)
    name=names{i};s=struct('status','PENDING','folder','','detail','');
    try
        switch name
            case 'COMPARE'
                s.folder=destination;table6=VERIFY_V6_ALL(destination);ok=all(table6.Pass);
            case 'SOLO'
                assert(~skipSolo && ~bdIsLoaded('sm_car'),'Close your existing sm_car and retry SOLO separately.');
                r=fs6_solo();ok=r.passed;s.folder=r.folder;
                if ok && bdIsLoaded('sm_car') && strcmpi(get_param('sm_car','FileName'),r.model)
                    % This temporary run was created by this call. It applied maneuvers only.
                    close_system('sm_car',0);
                end
            case 'HYBRID'
                if ~strcmp(report.stages.SOLO.status,'PASS')
                    s.status='SKIPPED';s.detail='SOLO not passed';ok=false;
                else
                    r=START_V6('HYBRID');s.folder=r.folder;ok=r.compiled && r.checks.passed;
                end
            otherwise
                r=START_V6(name);s.folder=r.folder;
                if strcmp(name,'CHECK')
                    ok=r.handshake && r.assets==32 && r.drivers==8 && r.readySL && r.readyMB;
                else
                    ok=r.passed;
                end
        end
        if ok,s.status='PASS';elseif strcmp(s.status,'PENDING'),s.status='FAIL';s.detail='Review the stage output.';end
    catch ME
        s.status='FAIL';s.detail=getReport(ME,'extended','hyperlinks','off');
    end
    report.stages.(name)=s;fs6_json(file,report);
    fprintf('[V6] %s %s\n',name,s.status);
end
report.passed=all(structfun(@(s)strcmp(s.status,'PASS'),report.stages));fs6_json(file,report);
if ~report.passed,warning('FS6:Qualification','Check %s',file);end
end
