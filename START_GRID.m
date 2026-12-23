function report=START_GRID(action)
% FormulaLab Grid 08, R2025b. Run from the FormulaLab folder.
% START_GRID            load the recorded race in MATLAB
% START_GRID('WEB')     open the standalone player
% START_GRID('SIMGRID') compute a fresh run with Python then play it
if nargin==0,action='GRID';end
report=START_FS(action);
end
