function folder=fs_grid_compute(root)
% Recalculate using the same motor maps, geometry and Python vehicle as the release.
% Paths for both input and output belong to this extracted project.
py='';
if ispc,candidates={'py -3','python','python3'};else,candidates={'python3','python'};end
for k=1:numel(candidates)
    [status,~]=system([candidates{k} ' -c "import sys; sys.exit(sys.version_info[:2] < (3,10))"']);
    if status==0,py=candidates{k};break;end
end
assert(~isempty(py),'Python 3.10+ not found. GRID and WEB work with the supplied recording.');
here=pwd;restore=onCleanup(@()cd(here));cd(root); %#ok<NASGU>
name=['grid_' datestr(now,'yyyymmdd_HHMMSS_FFF')];
folder=fullfile(root,'results',name);
assert(~isfolder(folder),'Choose a new run folder.');
fprintf('[GRID 08] Computing a full lap, 8 separate vehicle states. Please wait.\n');
% Relative literals and a numeric timestamp keep user-controlled text out of the command.
cmd=[py ' -B -u lab/grid.py --audit --out results/' name];
[status,log]=system(cmd,'-echo');
if ~isfolder(folder),mkdir(folder);end
fid=fopen(fullfile(folder,'simulation.txt'),'wt');
if fid>=0,fprintf(fid,'%s',log);fclose(fid);end
assert(status==0,'Grid failed validation or execution. See simulation.txt in %s.',folder);
[status,log]=system([py ' -B tools/build_grid.py results/' name]);
if status~=0,warning('FS01:Offline','CSV ready, HTML could not be built. %s',log);end
fprintf('Grid output: %s\n',folder);
end
