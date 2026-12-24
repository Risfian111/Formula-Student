function file = F1_V14Q3_plot_layout(G,res)
% Schematic TOP VIEW of primitive, three-brick chassis, NOT CAD inspection.
if nargin<2||isempty(res),res=fullfile(G.root,'04_Results');end
fig=figure('Visible','off','Color','w', 'Position',[150 150 1100 540]);
ax=axes(fig);hold(ax,'on');axis(ax,'equal');grid(ax,'on');
for k=1:3
    b=G.boxes(k);c=b.center_m;d=b.dims_m;
    xp=[c(1)-d(1)/2,c(1)+d(1)/2,c(1)+d(1)/2,c(1)-d(1)/2];
    yp=[c(2)-d(2)/2,c(2)-d(2)/2,c(2)+d(2)/2,c(2)+d(2)/2];
    patch(ax,xp,yp,[.14+.15*k .22+.09*k .32+.08*k], ...
        'FaceAlpha',.76,'EdgeColor',[.15 .2 .3],'LineWidth',1);
end
P=f1_v14_params();
centers=[P.frontAxleX_m, P.frontTrack_m/2; ...
    P.frontAxleX_m,-P.frontTrack_m/2; ...
    P.rearAxleX_m,P.rearTrack_m/2; ...
    P.rearAxleX_m,-P.rearTrack_m/2];
cornerNames={'FL','FR','RL','RR'};
for k=1:4
    w=P.frontTireWidth_m;
    if k>2,w=P.rearTireWidth_m;end
    x=centers(k,1);y=centers(k,2);r=P.tireRadius_m;
    xp=[x-r,x+r,x+r,x-r];
    yp=[y-w/2,y-w/2,y+w/2,y+w/2];
    patch(ax,xp,yp,[.12 .12 .12],'FaceAlpha',.22, ...
        'EdgeColor',[.2 .2 .2],'LineStyle','--');
    text(ax,x,y,sprintf('  %s',cornerNames{k}), ...
        'Color',[.10 .10 .10],'FontWeight','bold'); %#ok<CCAT>
end
xlabel(ax,'Vehicle X [m] (forward)');ylabel(ax,'Vehicle Y [m] (left)');
title(ax,'V14Q3: compound chassis rear wheel-well candidate (TOP VIEW; NOT CAD)');
set(ax,'XLim',[-2.1 2.45],'YLim',[-1.25 1.25]);
file=fullfile(res,'F1_V14Q3_CompoundRear_TopView.png');
exportgraphics(fig,file,'Resolution',180);
close(fig);
end
