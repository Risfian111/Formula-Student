function s=f1_v14d_check(root)
% Checks geometry and saved block topology; not equivalent to simulation.
if nargin<1 || isempty(root)
    f=which('f1_v14_params');
    assert(~isempty(f),'Run INSTALL_V14D first.');
    root=fileparts(fileparts(f));
end
s=struct('candidateExists',false,'modelExists',false,'numSpherical',0, ...
    'numRevolute',0,'numDistanceConstraint',0,'geometryPass',false);
hp=fullfile(root,'04_Results','V14C2_Candidate_Hardpoints.csv');
s.candidateExists=isfile(hp);
assert(s.candidateExists,'V14C2 candidate missing. Run f1_v14c2_evaluate first.');
r=f1_v14d_geometry_check(root);
s.geometryPass=isfinite(r.tieRodLength_m)&&r.tieRodLength_m>.1;
modelFile=fullfile(root,'04_Results','F1_V14D_FL_ClosedLoop.slx');
s.modelExists=isfile(modelFile);
if s.modelExists
    name='F1_V14D_FL_ClosedLoop';
    if ~bdIsLoaded(name),load_system(modelFile);end
    allBlocks=find_system(name,'SearchDepth',1,'Type','Block');
    s.numSpherical=sum(contains(allBlocks,'Ball_Joint'));
    s.numRevolute=sum(contains(allBlocks,'Pivot_Revolute'))+sum(contains(allBlocks,'Wheel_Spin'));
    s.numDistanceConstraint=sum(contains(allBlocks,'Toe_Link_Fixed_Length'));
end
fprintf('Candidate hardpoints: %d\n',s.candidateExists);
fprintf('Geometry sanity check: %d\n',s.geometryPass);
fprintf('V14D new model exists: %d\n',s.modelExists);
fprintf('Spherical joints / Revolute joints / Distance constraints: %d / %d / %d\n', ...
    s.numSpherical,s.numRevolute,s.numDistanceConstraint);
if s.modelExists && s.numSpherical==2 && s.numRevolute==3 && s.numDistanceConstraint==1
    fprintf('[PASS] V14D expected blocks present (not proof of assembly).\n');
else
    fprintf('[NEXT] Build with f1_v14d_build_FL_rig, then run f1_v14d_run_FL_rig.\n');
end
end
