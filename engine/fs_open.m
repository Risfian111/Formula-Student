function project=fs_open(dest)
active=matlab.project.rootProject;
if ~isempty(active)
    assert(strcmpi(char(active.RootFolder),dest), ...
        'Another project is open. Use a fresh MATLAB session to isolate sm_car.');
    project=active;
else
    assert(~bdIsLoaded('sm_car'),'Another sm_car is loaded. Use a fresh session.');
    project=openProject(fullfile(dest,'SSVT_FSAE.prj'));
end
assert(strcmpi(char(project.RootFolder),dest),'Project root mismatch.');
assert(strcmpi(which('Vehicle_data_dwishbone'),fullfile(dest,'Scripts_Data','Data_Vehicle','Vehicle_data_dwishbone.m')), ...
    'Another template shadows this vehicle data.');
if bdIsLoaded('sm_car')
    assert(strcmpi(get_param('sm_car','FileName'),fullfile(dest,'sm_car.slx')),'Wrong loaded model.');
end
end
