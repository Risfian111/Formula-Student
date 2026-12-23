function out = F1_V14Q2_tire_box(center, R, radius, width, chassisDims)
% F1_V14Q2_TIRE_BOX 3D sampled-surface intersection screening.
% Cylinder (Simscape proxy wheel, axis = local wheel-frame Y) versus
% axis-aligned chassis Brick Solid, both expressed in chassis frame [m].
%
% A NEGATIVE signed box distance for any sampled cylinder-boundary point
% is evidence of INTERSECTION BETWEEN THESE IDEALIZED PRIMITIVE SOLIDS.
% A positive sampled distance is NOT a rigorous global clearance guarantee.
% This is NOT an imported tire/chassis CAD collision test.
%
% Input center [1x3] metres, R [3x3] wheel-frame -> chassis rotation,
% radius and width [m], chassisDims [length width height] metres.
validateattributes(center,{'numeric'},{'real','finite','numel',3});
validateattributes(R,{'numeric'},{'real','finite','size',[3 3]});
validateattributes(radius,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(width,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(chassisDims,{'numeric'},{'real','finite','numel',3,'positive'});
assert(norm(R'*R-eye(3),'fro')<0.025,'Invalid wheel-frame rotation matrix.');
center=reshape(double(center),1,3);
% Sample cylinder lateral surface (including axial end rings).
nA=120; nY=13;
a=(0:nA-1)'*(2*pi/nA);
y=linspace(-width/2,width/2,nY);
[AA,YY]=ndgrid(a,y);
P=[radius*cos(AA(:)), YY(:), radius*sin(AA(:))];
% Sample disks at both axial end caps to catch cap-face intersections.
capRad=[0 .20 .40 .60 .80 1]*radius;
[AR,RR]=ndgrid(a,capRad);
xc=RR(:).*cos(AR(:)); zc=RR(:).*sin(AR(:));
P=[P; [xc, repmat(-width/2,numel(xc),1), zc]; ...
      [xc, repmat( width/2,numel(xc),1), zc]];
% The actual wheel spin has no effect on the solid cylinder shape.
P=(R*P.').'+center;
half=reshape(double(chassisDims),1,3)/2;
q=abs(P)-half;
d=sqrt(sum(max(q,0).^2,2))+min(max(q,[],2),0);
assert(all(isfinite(d)),'Non-finite box signed distance.');
out=struct();
out.minSampledSignedDistance_m=min(d);
out.numSurfacePointsInsideBox=nnz(d<-1e-8);
out.sampleCount=numel(d);
out.sampledPrimitiveOverlap=out.numSurfacePointsInsideBox>0;
out.innerMostAbsY_m=min(abs(P(:,2)));
out.outerMostAbsY_m=max(abs(P(:,2)));
out.nominalAxialSideGap_m=abs(center(2))-width/2-half(2);
end
