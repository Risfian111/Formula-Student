function resultPath = save_F1_candidate_from_workspace()
% Legacy bridge: read Vehicle from active *working* Formula Student project,
% produce an independent .mat candidate; NEVER replace the original project.
if evalin('base','exist(''Vehicle'',''var'')~=1')
    error('F1:MissingVehicle', ...
        'Open original SSVT_FSAE.prj first so startup creates Vehicle in base workspace.');
end
V=evalin('base','Vehicle');
[VehicleF1,report]=prepare_F1_candidate_vehicle(V); %#ok<ASGLU>
root=fileparts(fileparts(mfilename('fullpath')));
resultPath=fullfile(root,'08_Results','F1_Candidate_Multibody_NotValidated.mat');
save(resultPath,'VehicleF1','report','V');
fprintf('Saved separate candidate: %s\n',resultPath);
fprintf('Do not apply until new tire radii and joint constraints are checked.\n');
end
