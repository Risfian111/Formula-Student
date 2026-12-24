function outFile=F1_V14Q2_plot_nominal(info,summary,res)
% Optional visual explanation (nominal illustration, NOT CAD mesh).
% Does not touch physics models.
f=figure('Visible','off','Color','w','Position',[100 100 1120 650]);
ax=axes(f);hold(ax,'on');grid(ax,'on');axis(ax,'equal');
xlabel(ax,'X forward (m)');ylabel(ax,'Y left (m)');zlabel(ax,'Z up relative to chassis (m)');
title(ax,'V14Q2 — Simscape chassis BRICK vs wheel CYLINDER proxies (nominal)');
d=info.chassisDims_m;h=d/2;
verts=[-1 -1 -1;1 -1 -1;1 1 -1;-1 1 -1; ...
       -1 -1  1;1 -1  1;1 1 1;-1 1 1].*h;
faces=[1 2 3 4;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
patch(ax,'Vertices',verts,'Faces',faces,'FaceColor',[.33 .42 .53],...
    'FaceAlpha',.25,'EdgeColor',[.22 .28 .34],'LineWidth',1.1);
ids={'FL','FR','RL','RR'};
th=linspace(0,2*pi,65);along=linspace(-1,1,8);
[aa,yy]=meshgrid(th,along);
for i=1:4
    id=ids{i};g=info.corners.(id);c=g.nominalCenter_Chassis_m;
    xx=c(1)+g.radius_m*cos(aa);
    zz=c(3)+g.radius_m*sin(aa);
    yWorld=c(2)+g.width_m/2*yy;
    row=summary(summary.Corner==string(id),:);
    if row.WorstSampledSurfaceDistance_mm(1)<0
        fc=[.92 .38 .25];
    else
        fc=[.17 .60 .57];
    end
    surf(ax,xx,yWorld,zz,'FaceColor',fc,'FaceAlpha',.55,'EdgeColor','none');
    plot3(ax,c(1),c(2),c(3),'.','Color',[.10 .10 .10],'MarkerSize',22);
    text(ax,c(1),c(2),c(3)+.41,[id ' wheel'],...
        'HorizontalAlignment','center','FontWeight','bold');
end
view(ax,[-44 22]);camlight(ax,'headlight');lighting(ax,'gouraud');
xlim(ax,[-2.25,2.45]);ylim(ax,[-1.1,1.1]);zlim(ax,[-.65,.75]);
text(ax,0,0,.55,'BOX/CYLINDER PROXIES — NOT REAL F1 CAD',...
    'HorizontalAlignment','center','FontWeight','bold','Color',[.18 .22 .27]);
outFile=fullfile(res,'F1_V14Q2_Nominal_ProxyGeometry.png');
try
    if isprop(ax,'Toolbar')&&~isempty(ax.Toolbar)
        ax.Toolbar.Visible='off';
    end
catch
end
exportgraphics(f,outFile,'Resolution',170);
close(f);
fprintf('[PLOT] %s\n',outFile);
end
