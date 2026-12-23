function R=F1_V14Q3_build(root)
% F1_V14Q3_BUILD: NON-DESTRUCTIVE compound rear wheel-well candidate.
% Source: validated V14P closed-loop, four-corner model with sensors/stops.
% Only clone .slx is modified. Original V14P/V14M/... never saved.
if nargin<1||isempty(root),error('V14Q3:Root','Pass project root.');end
G=F1_V14Q3_design(root);
res=fullfile(char(root),'04_Results');
src=fullfile(res,[G.sourceModel '.slx']);
dst=fullfile(res,[G.candidateModel '.slx']);
mdl=G.candidateModel;
assert(isfile(src),'Missing source V14P SLX: %s',src);
assert(~bdIsLoaded(G.sourceModel) && ~bdIsLoaded(mdl), ...
    'Close V14P/V14Q3 models before copying; save changes separately.');
if isfile(dst)
    stamp=datestr(now,'yyyymmdd_HHMMSS_FFF');
    bk=fullfile(res,[mdl '_backup_' stamp '.slx']);
    [ok,msg]=copyfile(dst,bk);assert(ok,'Backup failed: %s',msg);
    fprintf('[V14Q3] Previous candidate backed up: %s\n',bk);
end
[ok,msg]=copyfile(src,dst,'f');assert(ok,'Copy failed: %s',msg);
load_system('sm_lib');load_system('nesl_utility');load_system(dst);
try
    ch=[mdl '/Fixed_Chassis'];
    assert(max(abs(str2num(get_param(ch,'BrickDimensions'))-G.chassisOriginalDims_m))<1e-6, ... %#ok<ST2NM>
        'Copied V14P chassis dimensions unexpected.');
    % Keep the main chassis R frame EXACTLY where it was so all existing
    % suspension hardpoint transforms and world connections remain intact.
    set_param(ch,'BrickDimensions',mat2str(G.boxes(1).dims_m,14), ...
        'Mass',sprintf('%.15g',G.segmentMass_kg(1)));
    segmentNames={'Left_Forward_Panel','Right_Forward_Panel'};
    for k=2:3
        tag=segmentNames{k-1};
        xf=[mdl '/V14Q3_' tag '_Transform'];
        solid=[mdl '/V14Q3_' tag '_Solid'];
        bx=G.boxes(k);
        ypos=600+(k-2)*110;
        add_block('sm_lib/Frames and Transforms/Rigid Transform',xf, ...
            'Position',[450 ypos 570 ypos+70]);
        set_param(xf,'TranslationMethod','Cartesian', ...
            'TranslationCartesianOffset',mat2str(bx.center_m,14));
        add_block('sm_lib/Body Elements/Brick Solid',solid, ...
            'Position',[675 ypos 830 ypos+70]);
        set_param(solid,'BrickDimensions',mat2str(bx.dims_m,14), ...
            'InertiaType','CalculateFromGeometry', ...
            'BasedOnType','Mass', ...
            'Mass',sprintf('%.15g',G.segmentMass_kg(k)), ...
            'GraphicDiffuseColor','[.13 .20 .29]');
        simscape.addConnection(ch,'R',xf,'B');
        simscape.addConnection(xf,'F',solid,'R');
    end
    set_param(mdl,'Description',[ ...
        'V14Q3: Non-destructive V14P fixed-chassis candidate with three rigidly ', ...
        'connected chassis Brick Solids for a local rear wheel-well. ', ...
        'Total sprung mass preserved, but compound CG/inertia changed. ', ...
        'No CAD, tire contact, true A-arms, free chassis, or collision forces.']);
    save_system(mdl,dst);
    close_system(mdl,0);
    fprintf('[V14Q3] BUILT: %s\n',dst);
    fprintf('[V14Q3] Shared chassis reference unchanged; three connected solids.\n');
    fprintf('[V14Q3] Total chassis mass retained %.3f kg. CG shifted +%.2f mm X.\n', ...
        G.totalSprungMass_kg,1000*G.compoundCG_Reference_m(1));
    fprintf('[V14Q3] NEXT: report=F1_V14Q3_run(root);\n');
    R=struct('model',mdl,'modelFile',dst,'sourcePreserved',true, ...
        'solverVerified',false,'geometry',G);
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[V14Q3] BUILD FAILED: %s\n',ME.message);
    fprintf(2,'[SAFE] Source V14P and older models untouched.\n');
    rethrow(ME);
end
end
