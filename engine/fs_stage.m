function dest=fs_stage(root,mode)
% A unique project for each visual variant. The engineering fallback never
% inherits donor models, and neither FS project reads V14 vehicle parameters.
assert(ismember(mode,{'FS01_GP','FS01_Core','Hybrid'}));
dest=fullfile(root,'work',mode);
if isfolder(dest)
    tag=fullfile(dest,'FormulaLab.stage');
    assert(isfile(tag) && strcmp(strtrim(fileread(tag)),mode) && ...
        isfile(fullfile(dest,'SSVT_FSAE.prj')),'Unexpected working copy. Check the path.');
    return
end
w=fullfile(root,'work');if ~isfolder(w),mkdir(w);end
tmp=tempname(w);mkdir(tmp);
unzip(fullfile(root,'source','FS_R2025b.zip'),tmp);
src=fullfile(tmp,'Formula-Student-Vehicle-Simscape-25.2.4.12');
assert(isfile(fullfile(src,'sm_car.slx')),'Pinned template missing.');
if strcmp(mode,'Hybrid')
    put(fullfile(root,'F1','Hybrid','*'),src);
else
    parts=fullfile(src,'Libraries','Vehicle','Body','CAD','FSAE_Achilles','Parts');
    if strcmp(mode,'FS01_GP')
        gp=fullfile(root,'source','GP');
        put(fullfile(gp,'sm_car.slx'),fullfile(src,'sm_car.slx'));
        put(fullfile(gp,'Body','*'),parts);
        rel=fullfile('Libraries','Event','Scene','CRG_Hockenheim');
        put(fullfile(gp,'Road','*.stl'),fullfile(src,rel));
        % 16 anchored art layers, plus the visual asphalt, in existing File Solid slots.
        % Physical road files (.crg) are left untouched.
        put(fullfile(gp,'GridScenery','*.stl'),fullfile(src,rel));
        assert(numel(dir(fullfile(src,rel,'RB_GP_*.stl')))==16,'Missing GP scenery.');
    else
        put(fullfile(root,'source','FS01_Aero.STL'),fullfile(parts,'FSAE_Aero_Surfaces.STL'));
    end
    put(fullfile(root,'source','startup','startup_sm_car.m'),fullfile(src,'Scripts_Data','startup_sm_car.m'));
end
fid=fopen(fullfile(src,'FormulaLab.stage'),'wt');assert(fid>=0);
fprintf(fid,'%s\n',mode);fclose(fid);
[ok,msg]=movefile(src,dest);assert(ok,'%s',msg);
rmdir(tmp);
end
function put(from,to)
[ok,msg]=copyfile(from,to,'f');assert(ok,'%s',msg);
end
