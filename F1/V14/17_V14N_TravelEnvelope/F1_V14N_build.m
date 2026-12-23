function result=F1_V14N_build(root)
% F1_V14N_BUILD - Clone the VALIDATED V14M model without changing physics.
N=F1_V14N_config(root);
F1_V14N_preflight(root);
assert(~bdIsLoaded(N.testModel), ...
    'Close V14N model before rebuilding (save any edits separately).');
assert(~bdIsLoaded(N.sourceModel), ...
    'Close V14M model before cloning to avoid ambiguity/unsaved edits.');
if isfile(N.testFile)
    backup=fullfile(N.results,[N.testModel '_backup_' ...
        datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(N.testFile,backup);
    assert(ok,'V14N backup failed: %s',msg);
    fprintf('[V14N] Previous experiment backed up: %s\n',backup);
end
[ok,msg]=copyfile(N.sourceFile,N.testFile,'f');
assert(ok,'Could not clone calibrated V14M: %s',msg);
load_system(N.testFile);
try
    assert(bdIsLoaded(N.testModel),'Cloned SLX loaded under an unexpected name.');
    set_param(N.testModel,'Description',[ ...
        'V14N fixed-chassis four-corner travel envelope experiment. ' ...
        'Physics and calibrated NaturalLength copied unchanged from V14M. ' ...
        'External vertical force varied around assumed corner supports. ' ...
        'No physical mechanical stops, tire contact, chassis freedom, or ' ...
        'validated F1 travel limits.']);
    save_system(N.testModel,N.testFile);
    close_system(N.testModel,0);
catch ME
    if bdIsLoaded(N.testModel),close_system(N.testModel,0);end
    rethrow(ME);
end
fprintf('[V14N] BUILT calibrated clone: %s\n',N.testFile);
fprintf('[SAFE] V14M source model untouched. No physical end stops added.\n');
fprintf('[NEXT] report = F1_V14N_run(root);\n');
result=struct('model',N.testModel,'modelFile',N.testFile, ...
    'sourcePreserved',true,'solverVerified',false, ...
    'physicalStopsInstalled',false);
end
