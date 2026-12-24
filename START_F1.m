function out=START_F1(action)
% Standalone F1 bench or historical graphics. No FS01 powertrain is used.
if nargin==0,action='ZERO';end
root=fileparts(mfilename('fullpath'));addpath(fullfile(root,'engine'),'-begin');
if strcmpi(action,'HYBRID')
    dest=fs_stage(root,'Hybrid');fs_open(dest);
    addpath(fullfile(root,'F1','Viewer','10_Phase3'),dest,'-begin');
    scene=f1_v12_check();assert(scene.ready,'Missing viewer assets.');
    out=F1_HYBRID_CHECK();
    assert(out.viewer && out.bridgeBlockExists && out.connectedPorts==1);
    F1_HYBRID_RUN('StopTime',20,'Scenery',true);
else
    out=fs_bench(root,upper(char(action)));
end
end
