function report = F1_V14F_preflight(projectRoot)
% Check candidate geometry and approximate motion ratio before Simscape build.
if nargin<1,projectRoot=[];end
P=f1_v14f_config(f1_v14f_project_root(projectRoot));
q=linspace(-deg2rad(P.excursion_deg),deg2rad(P.excursion_deg),81);
phi=zeros(size(q));
L=zeros(size(q)); dz=zeros(size(q));
for k=1:numel(q)
    Lb=P.lowerIn+rx(P.lowerPush-P.lowerIn,q(k));
    d0=P.pushrodLength_m;
    fun=@(a) norm((P.rockerPivot+rx(P.rockerPushTip-P.rockerPivot,a))-Lb)-d0;
    phi(k)=fzero(fun,[q(k)*1.2-.30,q(k)*1.2+.30]);
    S=P.rockerPivot+rx(P.rockerSpringTip-P.rockerPivot,phi(k));
    L(k)=norm(S-P.chassisSpringMount);
    B=P.lowerIn+rx(P.lowerBall-P.lowerIn,q(k));
    dz(k)=B(3)-P.lowerBall(3);
end
MR=abs((dz(:)-mean(dz(:)))\(L(:)-mean(L(:))));
assert(isfinite(MR)&&MR>.05&&MR<2,'Motion ratio estimate unexpected. Inspect geometry.');
fprintf('\n=== F1 V14F ENGINEERING GEOMETRY CHECK ===\n');
fprintf('Pushrod eye-to-eye       : %.1f mm\n',1000*P.pushrodLength_m);
fprintf('Coilover nominal length  : %.1f mm\n',1000*P.coiloverNominalLength_m);
fprintf('Coilover spring rate     : %.0f N/m (assumed)\n',P.springStiffness_Npm);
fprintf('Coilover damping         : %.0f N*s/m (assumed)\n',P.damping_NsPm);
fprintf('Motion ratio |dL/dz|     : %.3f (approximate, geometric)\n',MR);
fprintf('Effective wheel rate     : %.0f N/m (approximate)\n',P.springStiffness_Npm*MR^2);
fprintf('Wheel travel +/-2deg     : [%.1f, %.1f] mm (lower ball)\n',1000*min(dz),1000*max(dz));
fprintf('Coilover delta +/-2deg   : [%.1f, %.1f] mm\n',1000*(min(L)-P.coiloverNominalLength_m),1000*(max(L)-P.coiloverNominalLength_m));
fprintf('[LIMIT] Planar geometric estimate only; compile full closed loop in Simscape.\n');
report=struct('parameters',P,'approxMotionRatio',MR, ...
    'lowerBallTravel_mm',1000*[min(dz) max(dz)], ...
    'coiloverTravel_mm',1000*[min(L)-P.coiloverNominalLength_m max(L)-P.coiloverNominalLength_m]);
end
function v=rx(p,a)
c=cos(a);s=sin(a);v=[p(1),c*p(2)-s*p(3),s*p(2)+c*p(3)];
end
