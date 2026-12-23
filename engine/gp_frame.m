function gp_frame(h,q,spin,t,way,z0)
% All transforms are reconstructed from absolute pose, not accumulated.
if ~isgraphics(h),return;end
u=getappdata(h,'ui');setappdata(h,'lastPose',{q,spin,t,way,z0});
xy=q(1:2).';yaw=q(6);d=[cos(yaw);sin(yaw)];n=[-d(2);d(1)];
R=rz(yaw)*ry(q(5))*rx(q(4));
% Presentation on a planar circuit. Limit heave in the scenic view only.
z=max(-.054,min(.115,q(3)-z0));origin=[xy;.013+z]+[0;0;.33]-R*[0;0;.33];
u.car.Matrix=[R origin;0 0 0 1];
u.shadow.Matrix=[rz(yaw) [xy;0];0 0 0 1];
wh=[1.52 .80 .355;1.52 -.80 .355;-1.88 .78 .355;-1.88 -.78 .355];
for j=1:4
    centre=wh(j,:).';
    % Keep tyres in contact with the planar visual surface as the chassis rolls.
    centre(3)=(.368-origin(3)-R(3,1:2)*centre(1:2))/max(.4,R(3,3));
    W=rz(q(10+j))*rx(q(14+j))*ry(mod(spin(j),2*pi));
    u.wheel(j).Matrix=[W centre;0 0 0 1];
end
switch u.cam.Value
    case 1
        eyePos=[xy+5.28*d-5.68*n;1.80];target=[xy+.05*d;.52];va=28;
    case 2
        eyePos=[xy-8.9*d+.6*n;3.4];target=[xy+3.4*d;.53];va=38;
    case 3
        eyePos=origin+R*[.60;0;1.12];target=origin+R*[26;0;.55];va=58;
    case 4
        eyePos=[xy-.02*d;43];target=[xy;0];va=43;
    case 5
        % Trackside camera in short fixed-distance sectors.
        anchor=floor(way/28)*28+14-way;
        eyePos=[xy+anchor*d+5.55*n;1.42];target=[xy;.57];
        va=2*atand(2.22/norm(eyePos-target));
    otherwise
        theta=.42*t-.72;eyePos=[xy+7.3*(cos(theta)*d+sin(theta)*n);2.18];
        target=[xy;.54];va=31;
end
if u.cam.Value==4,up=[d;0];else,up=[0;0;1];end
set(u.ax,'CameraPosition',eyePos.','CameraTarget',target.','CameraUpVector',up.', ...
    'CameraViewAngle',va,'Projection','perspective');
set(u.pin,'XData',xy(1),'YData',xy(2));
set(u.speed,'String',sprintf('%03.0f',q(19)));
set(u.clock,'String',sprintf('%02d:%06.3f',floor(t/60),mod(t,60)));
set(u.trip,'String',sprintf('%8.1f m',way));
set(u.motor,'String',sprintf('Motor   %+.1f Nm',q(21)));
set(u.dc,'String',sprintf('%5.1f V    %+.1f A',q(22),q(23)));
if isfinite(q(20))
    set(u.soc,'String',sprintf('SOC     %.3f %%',q(20)));
    u.charge.Position=[.8 .419 max(.0001,.167*min(1,q(20)/100)) .009];
else
    set(u.soc,'String','Menunggu sensor');u.charge.Position=[.8 .419 .0001 .009];
end
if all(isfinite(q(24:25))) && ~u.legacy
    set(u.gas,'String',sprintf('Gas       %5.1f %%',q(24)*100));
    set(u.brake,'String',sprintf('Rem      %5.1f %%',q(25)*100));
    set(u.steer,'String',sprintf('FL  %+.1f    FR  %+.1f deg',rad2deg(q(11)),rad2deg(q(12))));
else
    set(u.gas,'String','Gas       -');set(u.brake,'String','Rem      -');set(u.steer,'String','FL  -     FR  -');
end
set(u.wheeltext,'String',sprintf('RL / RR   %.0f / %.0f rpm',q(9)*30/pi,q(10)*30/pi));
end
function r=rx(a)
r=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
end
function r=ry(a)
r=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
end
function r=rz(a)
r=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
end
