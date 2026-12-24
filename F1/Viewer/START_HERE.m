% START_HERE - F1 Grand Project for MATLAB R2025b
% Creates a NEW physics model; V8 / original FSAE project remains unchanged.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'01_Configuration'),fullfile(root,'02_Dynamics'), ...
    fullfile(root,'03_Simulink_Builder'),fullfile(root,'04_Unreal_Bridge'), ...
    fullfile(root,'05_Validation'),fullfile(root,'06_Legacy_Simscape'));
fprintf('\n=== F1 GRAND PROJECT V9 / MATLAB R2025b ===\n');
fprintf('Release: %s\n',version('-release'));
if ~strcmp(version('-release'),'2025b')
    warning('F1:Release','Written for MATLAB R2025b; other releases are untested.');
end
check_Unreal_Toolboxes();
test_F1_geometry_and_rhs();
fprintf('\nTo build nonlinear Simulink physics: build_F1_Simulink_R2025b\n');
fprintf('To run numerical test and plot: run_F1_demo\n');
fprintf('For Hockenheim closed-loop track: run_F1_full_lap\n');
fprintf('To add Unreal 3D blocks: f1_connect_unreal_R2025b\n');
fprintf('To prepare a legacy Simscape parameter candidate: save_F1_candidate_from_workspace\n');
