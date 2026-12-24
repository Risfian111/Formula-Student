function dx = f1_rhs_core(s, cmd, P)
% F1_RHS_CORE - nonlinear research/prototype model (14 continuous states)
% State: [X Y psi vx vy yawRate roll rollRate pitch pitchRate wFL wFR wRL wRR]'
% Input: [throttle brake steeringAngle]'; body axes x forward, y left.
% Includes: 4 tire forces with friction circle, aero, 4 wheel rotations,
% axle load transfer, and equivalent roll/pitch spring-damper modes.
% NOT a full kinematic wishbone / heave / F1 power-unit / Pacejka model.

s = s(:);cmd = cmd(:);
dx = zeros(14,1);
X = s(1); %#ok<NASGU>
Y = s(2); %#ok<NASGU>
psi = s(3); vx = s(4); vy = s(5); r = s(6);
phi = s(7); p = s(8); theta = s(9); q = s(10);
w = s(11:14);
throttle = min(max(cmd(1),0),1);
brake = min(max(cmd(2),0),1);
delta = min(max(cmd(3),-P.steerMax),P.steerMax);

L = P.wheelbase;
xx = [P.lf; P.lf; -P.lr; -P.lr];
yy = [P.trackFront/2; -P.trackFront/2; P.trackRear/2; -P.trackRear/2];
D = 0.5*P.rho*P.CdA*vx*abs(vx);
Fdown = 0.5*P.rho*P.ClA*(vx*vx+vy*vy);
Ffront = P.mass*P.g*P.lr/L + P.aeroFrontFraction*Fdown;
Frear  = P.mass*P.g*P.lf/L + (1-P.aeroFrontFraction)*Fdown;
% Quasistatic load transfer estimated from commanded acceleration/curvature;
% the roll and pitch states describe equivalent spring-damper modes.
axEstimate = (throttle*max(2000, 2*P.maxDriveTorquePerRearWheel/P.wheelRadius(3)) ...
              - brake*P.maxBrakeTorqueTotal/P.wheelRadius(1) - D)/P.mass;
axEstimate = max(-3.0*P.g,min(1.8*P.g,axEstimate));
ayEstimate = vx*vx*tan(delta)/L;
ayEstimate = max(-2.7*P.g,min(2.7*P.g,ayEstimate));
transferX = P.mass*axEstimate*P.cgHeight/L;
transferY1 = 0.50*P.mass*ayEstimate*P.cgHeight/P.trackFront;
transferY2 = 0.50*P.mass*ayEstimate*P.cgHeight/P.trackRear;
Fz = [Ffront/2-transferX/2-transferY1; ...
      Ffront/2-transferX/2+transferY1; ...
      Frear/2+transferX/2-transferY2; ...
      Frear/2+transferX/2+transferY2];
Fz = max(Fz, 50);

% Rear-wheel drive; total demanded power is limited by wheel angular speed.
omDrive = max(25,abs(w(3))+abs(w(4)));
TdEach = min(P.maxDriveTorquePerRearWheel, P.maxPower/omDrive)*throttle;
Td = [0;0;TdEach;TdEach];
TbF = brake*P.maxBrakeTorqueTotal*P.brakeFrontShare/2;
TbR = brake*P.maxBrakeTorqueTotal*(1-P.brakeFrontShare)/2;
Tb = [TbF;TbF;TbR;TbR];
FxBody = 0;FyBody = 0;Mz = 0;
for i = 1:4
    d = 0;
    if i <= 2, d = delta; end
    c = cos(d); ss = sin(d);
    uxBody = vx-r*yy(i);
    uyBody = vy+r*xx(i);
    uxWheel = c*uxBody+ss*uyBody;
    uyWheel = -ss*uxBody+c*uyBody;
    alpha = atan2(uyWheel,max(1.0,abs(uxWheel)));
    kappa = (P.wheelRadius(i)*w(i)-uxWheel)/max(5.0,abs(uxWheel));
    Fpeak = P.tireMu*P.roadMu*Fz(i);
    fxi = Fpeak*tanh(P.slipStiffness*kappa);
    fyi = -Fpeak*tanh(P.cornerStiffness*alpha);
    % Combined force saturation (friction circle)
    mag = sqrt(fxi*fxi+fyi*fyi);
    if mag>Fpeak
        fxi = fxi*Fpeak/mag;
        fyi = fyi*Fpeak/mag;
    end
    fxb = c*fxi-ss*fyi;
    fyb = ss*fxi+c*fyi;
    FxBody = FxBody+fxb;
    FyBody = FyBody+fyb;
    Mz = Mz+xx(i)*fyb-yy(i)*fxb;
    % Brake opposing rotational motion; smooth sign at standstill.
    brakeSign = tanh(0.30*w(i));
    dx(10+i) = (Td(i)-Tb(i)*brakeSign-P.wheelRadius(i)*fxi)/P.wheelInertia(i);
end
Droll = P.rollingResistance*P.mass*P.g*tanh(vx/2.0);
FxNet = FxBody-D-Droll;
ax = FxNet/P.mass + r*vy;
ay = FyBody/P.mass - r*vx;

% Cartesian trajectory and vehicle planar dynamics.
dx(1) = vx*cos(psi)-vy*sin(psi);
dx(2) = vx*sin(psi)+vy*cos(psi);
dx(3) = r;
dx(4) = ax;
dx(5) = ay;
dx(6) = Mz/P.Izz;
% Equivalent suspension compliance modes (roll and pitch)
dx(7) = p;
dx(8) = (P.mass*P.cgHeight*(FyBody/P.mass) ...
         -P.rollK*phi-P.rollC*p)/P.Ixx;
dx(9) = q;
dx(10) = (-P.mass*P.cgHeight*(FxNet/P.mass) ...
          -P.pitchK*theta-P.pitchC*q)/P.Iyy;
end
