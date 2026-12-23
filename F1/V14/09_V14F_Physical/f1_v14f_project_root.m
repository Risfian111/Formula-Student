function root=f1_v14f_project_root(root)
% Finds V14 project from original config. Does not auto-select unrelated folder.
if nargin>0 && ~isempty(root)
    root=char(root);
else
    cfg=which('f1_v14_params');
    if ~isempty(cfg)
        root=fileparts(fileparts(cfg));
    else
        root=uigetdir(pwd,'Select F1_V14_Multibody_Engineering_R2025b project root');
        if isequal(root,0),error('F1V14F:Canceled','No V14 project selected.');end
    end
end
assert(isfolder(fullfile(root,'04_Results')),'Expected V14 project with 04_Results: %s',root);
assert(isfile(fullfile(root,'04_Results','V14C2_Candidate_Hardpoints.csv')), ...
    'V14C2_Candidate_Hardpoints.csv not found in 04_Results.');
end
