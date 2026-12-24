function info = F1_V14Q2_preflight(root)
% READ-ONLY preflight based on actual V14P .slx primitive dimensions.
if nargin<1||isempty(root),error('V14Q2:Root','Pass project root explicitly.');end
root=char(root);
res=fullfile(root,'04_Results');
assert(isfolder(res),'Missing 04_Results: %s',res);
mdl='F1_V14P_ALL_3D_Kinematics';
file=fullfile(res,[mdl '.slx']);
assert(isfile(file),'V14P source model not found: %s',file);
assert(exist('F1_V14O_config','file')==2,'Install/add the original V14O scripts to MATLAB path.');
O=F1_V14O_config(root);
wasLoaded=bdIsLoaded(mdl);
if ~wasLoaded,load_system(file);end
try
    chassis=[mdl '/Fixed_Chassis'];
    dims=str2num(get_param(chassis,'BrickDimensions')); %#ok<ST2NM>
    assert(numel(dims)==3 && all(isfinite(dims)) && all(dims>0), ...
        'Cannot evaluate chassis BrickDimensions parameter.');
    dims=reshape(dims,1,3);
    ids=O.ids;
    row=table();geom=struct();
    for k=1:4
        id=ids{k};
        wheel=[mdl '/' id '_Wheel'];
        r=str2double(get_param(wheel,'CylinderRadius'));
        w=str2double(get_param(wheel,'CylinderLength'));
        assert(isfinite(r)&&r>0&&isfinite(w)&&w>0, ...
            'Wheel cylinder dimensions must be literal numeric values: %s',id);
        axisRT=[mdl '/' id '_Wheel_Axis_Y'];
        ax=get_param(axisRT,'RotationStandardAxis');
        angle=str2double(get_param(axisRT,'RotationAngle'));
        assert(strcmp(ax,'+X') && abs(angle+90)<1e-5,...
            'Wheel cylinder axis is not the expected local Y: %s',id);
        H=O.C.hardpoints;
        pick=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),'WheelCentre');
        assert(nnz(pick)==1,'WheelCentre hardpoint missing for %s',id);
        % Chassis Brick Solid R frame is at [0 0 cgHeight] world.
        p=[H.X_m(pick),H.Y_m(pick),H.Z_m(pick)-O.C.baseParams.cgHeight_m];
        raw=F1_V14Q2_tire_box(p,eye(3),r,w,dims);
        label="NO SAMPLED OVERLAP; NOT CAD CLEARED";
        if raw.sampledPrimitiveOverlap
            label="PROXY CYLINDER/BRICK OVERLAP";
        end
        row=[row; table(string(id),1000*p(1),1000*abs(p(2)),1000*w, ...
            1000*raw.nominalAxialSideGap_m, ...
            1000*raw.minSampledSignedDistance_m,string(label), ...
            'VariableNames',{'Corner','WheelCenterX_mm','AbsWheelY_mm', ...
            'TireWidth_mm','NominalAABBSideGap_mm', ...
            'NominalSampledSurfaceDistance_mm','ProxyFlag'})]; %#ok<AGROW>
        geom.(id)=struct('radius_m',r,'width_m',w,'nominalCenter_Chassis_m',p);
    end
    info=struct('projectRoot',root,'modelFile',file,'chassisDims_m',dims,...
        'corners',geom,'table',row,'usesCAD',false,...
        'method','Cylinder surface samples versus chassis Brick Solid, not CAD collision');
    fprintf('\n=== V14Q2 3D NOMINAL PRIMITIVE GEOMETRY PREFLIGHT ===\n');
    fprintf('Chassis brick [L W H] = %.1f / %.1f / %.1f mm\n',dims*1000);
    disp(row);
    fprintf('[LIMIT] 3D primitive solids only. Reference rotation uses nominal identity.\n');
    fprintf('[NEXT] report=F1_V14Q2_run(root); to use actual V14P positions and rotations.\n');
catch ME
    if ~wasLoaded,close_system(mdl,0);end
    rethrow(ME);
end
if ~wasLoaded,close_system(mdl,0);end
end
