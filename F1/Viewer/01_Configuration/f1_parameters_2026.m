function P = f1_parameters_2026()
% F1_PARAMETERS_2026  Representative 2026-style F1 geometry, NOT team data.
% These are starting engineering assumptions and must be calibrated.
% SAE-style planar coordinates: x forward, y to left, z up.
P.wheelbase = 3.40;            % m, 2026 regulatory upper bound
P.vehicleWidthMax = 1.90;      % m, nominal car width limit
P.trackFront = 1.60;          % m, wheel-center track ASSUMPTION
P.trackRear = 1.56;           % m, ASSUMPTION
P.mass = 770;                 % kg, representative total vehicle + driver
P.lf = 1.52;                  % m, front axle -> CG
P.lr = P.wheelbase-P.lf;      % m, CG -> rear axle
P.cgHeight = 0.32;            % m
P.Ixx = 400;                  % kg.m^2, estimated sprung/body roll inertia
P.Iyy = 1200;                 % kg.m^2, estimated pitch inertia
P.Izz = 1350;                 % kg.m^2, estimated yaw inertia
P.g = 9.81;
P.rho = 1.225;
P.CdA = 1.10;               % m^2, illustrative effective drag area
P.ClA = 3.00;               % m^2, illustrative total downforce area
P.aeroFrontFraction = 0.46;
P.tireMu = 1.70;            % illustrative dry-race-tire peak coefficient
P.slipStiffness = 9.0;      % nondimensional wheel slip slope
P.cornerStiffness = 10.0;   % nondimensional slip-angle slope
P.rollingResistance = 0.012;
P.wheelRadius = [0.355;0.355;0.355;0.355]; % FL FR RL RR (m)
P.wheelInertia = [2.1;2.1;2.4;2.4];        % kg.m^2
P.wheelMass = [17;17;20;20];               % kg/assembly, assumption
P.maxDriveTorquePerRearWheel = 1700;       % Nm, at wheel, assumption
P.maxPower = 600e3;                        % W, model parameter, not OEM claim
P.maxBrakeTorqueTotal = 11000;            % Nm all four wheels
P.brakeFrontShare = 0.56;
P.frontSpringPerWheel = 140e3;             % N/m
P.rearSpringPerWheel = 165e3;              % N/m
P.frontDamperPerWheel = 13000;             % N.s/m
P.rearDamperPerWheel = 15000;              % N.s/m
P.rollK = 220e3;                         % Nm/rad equivalent roll stiffness
P.rollC = 16500;                         % Nms/rad equivalent roll damping
P.pitchK = 285e3;                        % Nm/rad equivalent pitch stiffness
P.pitchC = 23000;                        % Nms/rad equivalent pitch damping
P.steerMax = 15*pi/180;                 % road-wheel angle limit
P.initialSpeed = 10;                      % m/s: initialized rolling for stability
P.roadMu = 1.0;                           % scenery grip factor
end
