function info=F1_V14R1_build(root)
% V14R1: CLONE verified 9/9 V14Q3 geometry. Replace 8 simplistic
% wishbone bricks with 16 accurately-oriented rigid cylindrical branches.
% Retains original single ideal coaxial revolute per pair and all hardpoints.
% NO extra joints: avoids artificial mechanical over-constraint.
assert(nargin>=1&&isfolder(root),'Pass root.');root=char(root);
pre=F1_V14R1_preflight(root); %#ok<NASGU>
res=fullfile(root,'04_Results');H=readtable(fullfile(res,'V14C2_Candidate_Hardpoints.csv'));
source='F1_V14Q3_ALL_RearTaper'; mdl='F1_V14R1_ALL_DualBranchAArm';
src=fullfile(res,[source '.slx']);dest=fullfile(res,[mdl '.slx']);
assert(isfile(src),'Missing V14Q3 source: %s',src);
assert(~bdIsLoaded(source)&&~bdIsLoaded(mdl), ...
    'Close V14Q3 and V14R1 models before build; source SLX is read-only.');
if isfile(dest)
    b=fullfile(res,[mdl '_backup_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.slx']);
    [ok,msg]=copyfile(dest,b);assert(ok,'Backup failed: %s',msg);
    fprintf('[BACKUP] %s\n',b);
end
[ok,msg]=copyfile(src,dest,'f');assert(ok,'Clone failed: %s',msg);
load_system('sm_lib');load_system(dest);
try
    ids={'FL','FR','RL','RR'};changes=cell(8,5);ci=0;
    for k=1:4
        id=ids{k};
        for q=1:2
            if q==1,a='Upper';else,a='Lower';end
            A=point(id,[a 'InboardFront']);B=point(id,[a 'InboardRear']);
            O=point(id,[a 'BallJoint']);pivot=(A+B)/2;
            old=[mdl '/' id '_' a '_Arm_Body'];
            offset=[mdl '/' id '_' a '_Arm_Center_Offset'];
            attach=[mdl '/' id '_' a '_Frame_Back_To_XYZ'];
            rev=[mdl '/' id '_' a '_Pivot_Revolute'];
            assert(getSimulinkBlockHandle(old)>0&& ...
                getSimulinkBlockHandle(offset)>0&& ...
                getSimulinkBlockHandle(attach)>0&& ...
                getSimulinkBlockHandle(rev)>0, ...
                'Expected V14P/V14Q3 arm topology absent: %s/%s',id,a);
            m=str2double(get_param(old,'Mass'));
            assert(isfinite(m)&&m>.1&&m<20,'Unexpected arm mass %s/%s',id,a);
            % Removing only old visual+mass branch. NO constraints, revolutes,
            % coilovers, steering distance constraints, or hardpoints are touched.
            delete_block(old);delete_block(offset);
            for branch=1:2
                if branch==1,Pt=A;tag='Front';else,Pt=B;tag='Rear';end
                axisVec=O-Pt;ell=norm(axisVec);
                u=axisVec/ell; z=[0 0 1]; v=cross(z,u); nv=norm(v);
                ang=acosd(max(-1,min(1,dot(z,u))));
                if nv<1e-12
                    if dot(z,u)>0,rotAxis=[0 0 1];ang=0;
                    else,rotAxis=[1 0 0];ang=180;end
                else,rotAxis=v/nv;end
                tf=[mdl '/' id '_' a '_' tag '_Branch_Frame'];
                sol=[mdl '/' id '_' a '_' tag '_Branch_Tube'];
                ypos=6200+400*k+170*q+70*branch;
                add_block('sm_lib/Frames and Transforms/Rigid Transform',tf, ...
                    'Position',[800 ypos 930 ypos+65]);
                set_param(tf,'TranslationMethod','Cartesian', ...
                    'TranslationCartesianOffset',mat2str((Pt+O)/2-pivot,15), ...
                    'RotationMethod','ArbitraryAxis', ...
                    'RotationArbitraryAxis',mat2str(rotAxis,15), ...
                    'RotationAngle',sprintf('%.14g',ang));
                add_block('sm_lib/Body Elements/Cylindrical Solid',sol, ...
                    'Position',[1060 ypos 1210 ypos+65]);
                color=[.14 .35 .77]; if strcmp(a,'Lower'),color=[.73 .24 .20];end
                set_param(sol,'CylinderRadius','0.020', ...
                    'CylinderLength',sprintf('%.15g',ell), ...
                    'InertiaType','CalculateFromGeometry','BasedOnType','Mass', ...
                    'Mass',sprintf('%.15g',m/2), ...
                    'GraphicDiffuseColor',mat2str(color,6));
                simscape.addConnection(attach,'F',tf,'B');
                simscape.addConnection(tf,'F',sol,'R');
            end
            ci=ci+1;changes(ci,:)={string(id),string(a),m,norm(O-A),norm(O-B)};
        end
    end
    T=cell2table(changes,'VariableNames', ...
        {'Corner','Arm','OriginalAndNewMass_kg','FrontLength_m','RearLength_m'});
    set_param(mdl,'Description',[ ...
        'V14R1 NON-CERTIFIED: 4-corner 3D physical double-branch wishbone ' ...
        'prototype; one ideal revolute per coaxial inner pivot pair; ' ...
        '16 tube solids replace 8 block arm masses. Steering remains ' ...
        'fixed-distance toe link, not actual rack. Chassis fixed, no tire ' ...
        'ground contact, no bearing forces/CAD or collision validation.']);
    save_system(mdl,dest);close_system(mdl,0);
    info=struct('model',mdl,'modelPath',dest,'sourceUnchanged',true, ...
        'armsReplaced',8,'newStructuralBranches',16,'massPerArmRetained',true, ...
        'solverVerified',false,'table',T);
    fprintf('\n=== V14R1 A-ARM BUILD ===\n');disp(T);
    fprintf('[BUILT] %s\n',dest);
    fprintf('[SAFE] V14Q3/V14P original SLX left untouched.\n');
    fprintf('[LIMIT] Steering mechanism still ideal distance constraint.\n');
    fprintf('[NEXT] result=F1_V14R1_run(root);\n');
catch ME
    if bdIsLoaded(mdl),close_system(mdl,0);end
    fprintf(2,'[FAILED] New V14R1 copy only: %s\n',ME.message);
    rethrow(ME);
end
    function p=point(id,name)
        sel=strcmp(string(H.Corner),id)&strcmp(string(H.Hardpoint),name);
        assert(nnz(sel)==1,'Missing hardpoint %s/%s',id,name);
        p=[H.X_m(sel),H.Y_m(sel),H.Z_m(sel)];
    end
end
