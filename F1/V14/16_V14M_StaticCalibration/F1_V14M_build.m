function result=F1_V14M_build(root)
% Make an isolated clone of VERIFIED V14L ALL. Never overwrite original.
assert(nargin>=1 && ~isempty(root),'Pass project root: F1_V14M_build(root)');
C=F1_V14L_config(root);
src=fullfile(C.results,'F1_V14L_ALL_FixedChassis.slx');
mdl='F1_V14M_ALL_StaticCalibrated';
dst=fullfile(C.results,[mdl '.slx']);
assert(isfile(src),'Missing V14L source ALL model: %s',src);
assert(~bdIsLoaded(mdl),'Close %s before rebuilding to avoid losing unsaved edits.',mdl);
if isfile(dst)
    backup=fullfile(C.results,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(dst,backup);assert(ok,'Backup failed: %s',msg);
    fprintf('[V14M] Existing V14M model backed up: %s\n',backup);
end
[ok,msg]=copyfile(src,dst,'f');assert(ok,'Clone failed: %s',msg);
load_system(dst);
try
    assert(bdIsLoaded(mdl),'Clone opened with unexpected name.');
    for k=1:4
        id=C.ids{k};
        assert(getSimulinkBlockHandle([mdl '/' id '_Coilover_Spring_Damper'])>0, ...
            'Missing coilover at %s in copied model.',id);
    end
    set_param(mdl,'Description',[ ...
        'V14M prototype: cloned from validated V14L ALL fixed-chassis rig. ' ...
        'Preload optimized against 4 independent nominal wheel-Z targets ' ...
        'under assumed world-Z support loads. No tires, road or free chassis.']);
    save_system(mdl,dst);
    fprintf('[V14M] BUILT independent four-corner calibration copy: %s\n',dst);
    fprintf('[V14M] NEXT: report=F1_V14M_run(root);\n');
    result=struct('model',mdl,'modelFile',dst,'solverVerified',false, ...
        'originalV14LPreserved',true);
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    rethrow(ME);
end
end
