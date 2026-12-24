function reports=fs_bench(root,mode)
assert(ismember(mode,{'ZERO','SHORT','FULL','ALL'}));
base=fullfile(root,'F1','V14');p=fullfile(base,'26_V14R2C_ForceRack');
addpath(p,'-begin');F1_V14R2C_setup(base);
assert(strcmpi(which('F1_V14R2C_build'),fullfile(p,'F1_V14R2C_build.m')));
mdl='F1_V14R2C_ALL_ForceRack';
file=fullfile(base,'04_Results',[mdl '.slx']);
folder=fullfile(root,'results',['F1_' datestr(now,'yyyymmdd_HHMMSS_FFF')]);mkdir(folder);
fprintf('Folder hasil V14: %s\n',folder);
try
    src=fullfile(base,'04_Results','F1_V14R2B_ALL_PhysicalRack.slx');
    if ~isfile(file) || (~bdIsLoaded(mdl) && isequal(bytesOf(file),bytesOf(src)))
        F1_V14R2C_build(base); % builder archives an unchanged failed clone
    end
    if ~bdIsLoaded(mdl),load_system(file);end
    assert(strcmpi(get_param(mdl,'FileName'),file),'A different R2C is loaded.');
    j=[mdl '/V14R2B_Rack_Prismatic'];
    assert(strcmp(get_param(j,'MotionActuationMode'),'ComputedMotion') && ...
        strcmp(get_param(j,'TorqueActuationMode'),'InputTorque') && ...
        getSimulinkBlockHandle([mdl '/R2C_Force_Input_PS'])>0,'This is not a valid R2C build.');
    cases={'ZERO','SHORT','FULL'};
    if strcmp(mode,'ALL'),n=3;else,n=find(strcmp(cases,mode));end
    reports=struct();
    for k=1:n
        id=cases{k};
        a=F1_V14R2C_run(base,id,folder);reports.(id)=a;
        if ~a.reviewPass,warning('V14:CHECK','%s failed one or more checks. Stopped.',id);break;end
    end
    copyfile(file,folder);
catch ME
    fid=fopen(fullfile(folder,'ERROR.txt'),'wt');
    if fid>=0,fprintf(fid,'%s',getReport(ME,'extended','hyperlinks','off'));fclose(fid);end
    rethrow(ME)
end
end
function data=bytesOf(file)
fid=fopen(file,'rb');assert(fid>=0,'Cannot open %s',file);
done=onCleanup(@()fclose(fid));data=fread(fid,inf,'*uint8');
end
