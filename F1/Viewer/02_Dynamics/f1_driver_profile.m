function cmd = f1_driver_profile(t)
% Open-loop test exercise, NOT autonomous Hockenheim lap control.
% [throttle; brake; steeringRad]. Small steering input to limit instability.
cmd=zeros(3,1);
if t < 3
    cmd(1)=0.35;
elseif t < 18
    cmd(1)=0.60;
elseif t < 26
    cmd(1)=0.40;
    cmd(3)=0.027*sin(pi*(t-18)/8);
elseif t < 35
    cmd(1)=0.45;
    cmd(3)=-0.021*sin(pi*(t-26)/9);
elseif t < 43
    cmd(1)=0.10;
    cmd(2)=0.17;
elseif t < 54
    cmd(1)=0.35;
    cmd(3)=0.018*sin(pi*(t-43)/11);
else
    cmd(1)=0.23;
end
end
