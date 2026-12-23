function root=INSTALL_V14L(root)
% Install only M-files. Never changes source SLX or source hardpoints.
if nargin<1 || isempty(root)
    root=uigetdir(pwd,'Select ORIGINAL F1_V14_Multibody_Engineering_R2025b');
    if isequal(root,0),error('V14L:Canceled','No project selected.');end
end
root=char(root); assert(isfolder(fullfile(root,'04_Results')),'Invalid V14 project root.');
src=fileparts(mfilename('fullpath'));
dst=fullfile(root,'15_V14L_FourCorner');
if ~isfolder(dst),mkdir(dst);end
files={'INSTALL_V14L.m','F1_V14L_config.m','F1_V14L_preflight.m', ...
    'F1_V14L_build.m','F1_V14L_run.m','README_MULAI.md'};
for i=1:numel(files)
    from=fullfile(src,files{i}); to=fullfile(dst,files{i});
    assert(isfile(from),'Package missing file: %s',from);
    if ~strcmpi(from,to)
        if isfile(to)
            stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
            copyfile(to,[to '.backup_' stamp]);
        end
        [ok,msg]=copyfile(from,to,'f');assert(ok,'Copy failed: %s',msg);
    end
end
folders={'01_Config','09_V14F_Physical','13_V14J_WorldZ_DirectWheel', ...
    '14_V14K_StaticPreload','15_V14L_FourCorner'};
for i=1:numel(folders)
    p=fullfile(root,folders{i});
    if isfolder(p),addpath(p,'-begin');end
end
rehash;
assert(~isempty(which('f1_v14_params')),'01_Config missing on MATLAB path.');
C=F1_V14L_config(root);
fprintf('[V14L] Installed to: %s\n',dst);
fprintf('[V14L] FL calibrated natural length: %.4f mm\n',1000*C.flNaturalLength_m);
fprintf('[SAFE] Source V14K/V14J/Hybrid and 48 original points NOT modified.\n');
fprintf('NEXT: F1_V14L_preflight(root); F1_V14L_build(root,''ALL''); F1_V14L_run(root,''ALL'');\n');
end
