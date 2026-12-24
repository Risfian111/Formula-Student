function [signals,names,driver]=fs_channels(gp)
% First 22 inputs are the exact v1 order. The input SOC signal is percent.
if nargin==0,gp=true;end
signals={'World.x','World.y','World.z','World.aRoll','World.aPitch','World.aYaw', ...
    'Chassis.WhlL1.n','Chassis.WhlR1.n','Chassis.WhlL2.n','Chassis.WhlR2.n', ...
    'Chassis.WhlL1.aCamber','Chassis.WhlR1.aCamber','Chassis.WhlL2.aCamber','Chassis.WhlR2.aCamber', ...
    'Driveline.MDriveshaftL1','Driveline.MDriveshaftR1','Driveline.MDriveshaftL2','Driveline.MDriveshaftR2', ...
    'Power.MotorL2.trq','Power.Battery.v','Power.Battery.i','Power.Battery.SOC'};
names={'x_m','y_m','z_m','roll_rad','pitch_rad','yaw_rad', ...
    'n_FL_raw','n_FR_raw','n_RL_raw','n_RR_raw','camber_FL_raw','camber_FR_raw','camber_RL_raw','camber_RR_raw', ...
    'shaft_FL_Nm','shaft_FR_Nm','shaft_RL_Nm','shaft_RR_Nm','motor_Nm','pack_V','pack_A','soc'};
driver={};
if gp
    signals=[signals {'World.vx','World.vy'}];
    names=[names {'vx_mps','vy_mps'}];
    locations={'SuspA1.WhlL','SuspA1.WhlR','SuspA2.WhlL','SuspA2.WhlR'};
    corner={'FL','FR','RL','RR'};
    for field={'aToe','aCamber'}
        for j=1:4
            signals{end+1}=['Chassis.' locations{j} '.' field{1}]; %#ok<AGROW>
            names{end+1}=[field{1} '_' corner{j} '_deg']; %#ok<AGROW>
        end
    end
    driver={'aSteerWheel','rAccelPedal','rBrakePedal'};
    names=[names {'handwheel_rad','throttle','brake'}];
end
end
