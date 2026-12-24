function file=fs_build(root,f)
gp=~strcmp(f.mode,'FS01_Core');
dest=fs_stage(root,f.mode);
fs_open(dest);
addpath(dest,'-begin');
file=fullfile(dest,'sm_car.slx');mdl='sm_car';
assert(strcmpi(which('sm_car'),file),'A different sm_car is earlier on the path.');
assert(evalin('base','exist(''Vehicle'',''var'') && exist(''Control'',''var'')'), ...
    'Template startup did not finish. Inspect the first project startup error.');
[V,C]=fs_apply(evalin('base','Vehicle'),evalin('base','Control'),f);
count=fs_guard(root,V);
fprintf('[FS01] %d original motor and battery data values matched.\n',count);
if gp
    S=evalin('base','Scene');
    S.CRG_Hockenheim_F.Geometry.clr=[.21 .22 .245];
    assignin('base','Scene',S);
    V.Chassis.Body.BodyGeometry.Color.Value=[.056 .10 .222];
    V.Chassis.Body.BodyGeometry.AeroColor.Value=[.048 .058 .08];
end
assignin('base','Vehicle',V);assignin('base','Control',C);
lib=fullfile(dest,'FSDrive_lib.slx');
if ~isfile(lib)
    pwd0=pwd; ret=onCleanup(@()cd(pwd0));cd(dest);
    [ok,msg]=copyfile(fullfile(root,'engine','+FSDrive'),fullfile(dest,'+FSDrive'));assert(ok,'%s',msg);
    sscbuild('FSDrive');rehash;clear ret
end
assert(isfile(lib),'FSDrive library build failed.');
if bdIsLoaded('FSDrive_lib')
    assert(strcmpi(get_param('FSDrive_lib','FileName'),lib),'Other FSDrive library loaded.');
else
    load_system(lib);
end
marker=fullfile(dest,'FS01.built');
if ~isfile(marker)
    assert(~bdIsLoaded(mdl),'Close the unconverted template in this working folder before first build.');
    load_system(file);
    try
        fs_topology(mdl,gp);
        sm_car_config_maneuver(mdl,'WOT Braking');
        if gp,fs_start_scene(mdl);end
        fs_assert_model(mdl,gp);
        set_param(mdl,'SimulationCommand','update');
        % Save only the generated work copy after a successful diagram update.
        save_system(mdl,file);
        fid=fopen(marker,'wt'); assert(fid>=0);fprintf(fid,'FS01 3.0\n');fclose(fid);
    catch err
        if bdIsLoaded(mdl),close_system(mdl,0);end
        rethrow(err)
    end
else
    if ~bdIsLoaded(mdl),load_system(file);end
    fs_assert_model(mdl,gp);
end
fprintf('[FS01] Single motor and differential checked. %s\n',file);
end
