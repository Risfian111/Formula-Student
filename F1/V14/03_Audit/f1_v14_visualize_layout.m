function f=f1_v14_visualize_layout()
% Preview *hardpoint geometry only*. This is NOT a Simscape mechanism result.
P=f1_v14_params(); T=f1_v14_hardpoints(P);
f=figure('Name','F1 V14 - Mechanical hardpoint proposal (concept)', ...
    'Color','w','Position',[90 90 1120 680]);
ax=axes('Parent',f); hold(ax,'on');grid(ax,'on');axis(ax,'equal');
for i=1:4
    ids={'FL','FR','RL','RR'};
    ss=strcmp(T.Corner,ids{i}); K=T(ss,:);
    wc=K(strcmp(K.Hardpoint,'WheelCentre'),{'X_m','Y_m','Z_m'});
    wp=table2array(wc);
    plot3(ax,wp(1),wp(2),wp(3),'ko','MarkerSize',13,'MarkerFaceColor','k');
    segment(ax,K,'UpperInboardFront','UpperBallJoint',[.13 .39 .72]);
    segment(ax,K,'UpperInboardRear','UpperBallJoint',[.13 .39 .72]);
    segment(ax,K,'LowerInboardFront','LowerBallJoint',[.8 .23 .19]);
    segment(ax,K,'LowerInboardRear','LowerBallJoint',[.8 .23 .19]);
    segment(ax,K,'PushrodOutboard','RockerPivot',[.75 .56 .06]);
    text(wp(1),wp(2),wp(3)+.11,ids{i});
end
p=[P.frontAxleX_m P.rearAxleX_m];
plot3(ax,p,[0 0],[P.cgHeight_m P.cgHeight_m],'-k','LineWidth',3);
plot3(ax,0,0,P.cgHeight_m,'rp','MarkerFaceColor','r','MarkerSize',14);
view(ax,32,26);xlabel(ax,'X forward (m)');ylabel(ax,'Y left (m)');zlabel(ax,'Z up (m)');
title(ax,'V14 proposal: four corners and hardpoints (not closed-linkage kinematics)');
end
function segment(ax,K,a,b,col)
A=table2array(K(strcmp(K.Hardpoint,a),{'X_m','Y_m','Z_m'}));
B=table2array(K(strcmp(K.Hardpoint,b),{'X_m','Y_m','Z_m'}));
plot3(ax,[A(1) B(1)],[A(2) B(2)],[A(3) B(3)], ...
 '-','Color',col,'LineWidth',2.5);
end
