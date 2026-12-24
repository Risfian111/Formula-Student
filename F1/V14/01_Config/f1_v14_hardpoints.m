function T = f1_v14_hardpoints(P,outputCSV)
% Geometry proposal for a future full double-wishbone layout.
% Hardpoints are design INPUTS only: no linkage/joint closure validated.
if nargin<1 || isempty(P), P=f1_v14_params; end
if nargin<2, outputCSV=''; end
corner={};point={};x=[];y=[];z=[];
for i=1:4
    isFront=i<=2;
    if isFront
        axialX=P.frontAxleX_m; halfT=P.frontTrack_m/2;
    else
        axialX=P.rearAxleX_m; halfT=P.rearTrack_m/2;
    end
    if mod(i,2)==1,sgn=1;LR='L';else,sgn=-1;LR='R';end
    if isFront,ax='F';else,ax='R';end
    c=[ax LR];
    spec={
        'WheelCentre',       [axialX, sgn*halfT, .355];
        'UpperInboardFront', [axialX+.14,sgn*.31,.56];
        'UpperInboardRear',  [axialX-.14,sgn*.31,.56];
        'UpperBallJoint',    [axialX-.02,sgn*(halfT-.075),.52];
        'LowerInboardFront', [axialX+.18,sgn*.28,.22];
        'LowerInboardRear',  [axialX-.18,sgn*.28,.22];
        'LowerBallJoint',    [axialX+.00,sgn*(halfT-.055),.20];
        'PushrodOutboard',   [axialX-.035,sgn*(halfT-.08),.235];
        'RockerPivot',      [axialX-.16,sgn*.34,.68];
        'DamperUpperMount',  [axialX-.28,sgn*.23,.62];
        'SteeringLinkIn',    [axialX-.19,sgn*.26,.34];
        'SteeringLinkOut',   [axialX-.15,sgn*(halfT-.095),.34]
    };
    for j=1:size(spec,1)
        corner{end+1,1}=c; %#ok<AGROW>
        point{end+1,1}=spec{j,1}; %#ok<AGROW>
        xyz=spec{j,2};
        x(end+1,1)=xyz(1);y(end+1,1)=xyz(2);z(end+1,1)=xyz(3); %#ok<AGROW>
    end
end
T=table(corner,point,x,y,z,'VariableNames',{'Corner','Hardpoint','X_m','Y_m','Z_m'});
if ~isempty(outputCSV), writetable(T,outputCSV);end
end
