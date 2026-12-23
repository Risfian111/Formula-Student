function out = F1_V14Q3_tire_compound(center,R,radius,width,boxes)
% Sample 3D tire cylinder surface against union of THREE brick segments.
% Coordinates: wheel cylinder axis along local Y, all in chassis frame.
% Negative signed distance is a sampled proxy solid overlap.
% Positive is NOT continuous collision clearance certification.
validateattributes(center,{'numeric'},{'real','finite','numel',3});
validateattributes(R,{'numeric'},{'real','finite','size',[3 3]});
validateattributes(radius,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(width,{'numeric'},{'real','finite','scalar','positive'});
assert(numel(boxes)==3,'Expected three rigid body segments.');
assert(norm(R'*R-eye(3),'fro')<.025, ...
    'Invalid wheel frame rotation matrix.');
center=reshape(double(center),1,3);
nA=120;nY=13;
a=(0:nA-1)'*(2*pi/nA);
y=linspace(-width/2,width/2,nY);
[AA,YY]=ndgrid(a,y);
P=[radius*cos(AA(:)),YY(:),radius*sin(AA(:))];
capR=[0 .20 .40 .60 .80 1]*radius;
[AR,RR]=ndgrid(a,capR);
xc=RR(:).*cos(AR(:));zc=RR(:).*sin(AR(:));
P=[P;[xc,repmat(-width/2,numel(xc),1),zc]; ...
    [xc,repmat(width/2,numel(xc),1),zc]];
P=(double(R)*P.').'+center;
allD=inf(size(P,1),1);
for k=1:numel(boxes)
    bc=reshape(double(boxes(k).center_m),1,3);
    half=reshape(double(boxes(k).dims_m),1,3)/2;
    q=abs(P-bc)-half;
    d=sqrt(sum(max(q,0).^2,2))+min(max(q,[],2),0);
    allD=min(allD,d);
end
assert(all(isfinite(allD)),'Non-finite proxy distance.');
out=struct('minSampledSignedDistance_m',min(allD), ...
    'sampledPrimitiveOverlap',any(allD< -1e-8), ...
    'numSurfaceSamplesInside',nnz(allD< -1e-8), ...
    'sampleCount',numel(allD), ...
    'innerMostAbsY_m',min(abs(P(:,2))));
end
