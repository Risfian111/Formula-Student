function cmd = f1_driver_track(t,s)
% F1_DRIVER_TRACK: waypoint pursuit around Hockenheim F, simplified controller.
% Returns [throttle; brake; steerRad] based on vehicle x,y,heading,speed.
% Must be tuned; centerline is approximate CAD/CRG representation.
P=f1_parameters_2026();
path=f1_hockenheim_xy();
N=size(path,1);
s=s(:);
xx=s(1); yy=s(2); psi=s(3); vx=s(4);vy=s(5);
% Compute nearest centerline point. N=572 small enough for direct search.
dx=path(:,1)-xx;
dy=path(:,2)-yy;
[~,nearest]=min(dx.*dx+dy.*dy);
spd=hypot(vx,vy);
lookahead=max(15,min(40,12+spd*0.65));
count=max(2,min(7,round(lookahead/8)));
idx=mod(nearest+count-1,N)+1;
tgt=path(idx,:);
angle=atan2(tgt(2)-yy,tgt(1)-xx)-psi;
angle=atan2(sin(angle),cos(angle));
Ldist=max(5,hypot(tgt(1)-xx,tgt(2)-yy));
steer=atan2(2*P.wheelbase*sin(angle),Ldist);
steer=max(-P.steerMax,min(P.steerMax,steer));
% Path curvature estimate using a nearby three-point stencil.
a=path(mod(nearest+count-2,N)+1,:);
b=tgt;
c=path(mod(nearest+count+6-1,N)+1,:);
AB=hypot(b(1)-a(1),b(2)-a(2));
BC=hypot(c(1)-b(1),c(2)-b(2));
AC=hypot(c(1)-a(1),c(2)-a(2));
area2=abs((b(1)-a(1))*(c(2)-a(2))-(b(2)-a(2))*(c(1)-a(1)));
curv=2*area2/max(1,AB*BC*AC);
% Conservative speed envelope for uncalibrated tires and aero.
targetSpeed=max(15,min(32,sqrt(0.48*P.tireMu*P.g/max(0.0005,curv))));
% At start give the controller a short acceleration ramp.
if t<5, targetSpeed=min(targetSpeed,25);end
err=targetSpeed-spd;
throttle=max(0,min(.8,err/12+.07));
brake=max(0,min(.5,-err/12));
cmd=[throttle;brake;steer];
end
