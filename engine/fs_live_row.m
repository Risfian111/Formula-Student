function q=fs_live_row(a)
% q = position(1:3), RPY(4:6), rad/s(7:10), toe(11:14), camber(15:18),
% km/h, SOC in percent, motor torque, V, A, accelerator, brake.
assert(size(a,2)==35,'Expected 35 raw FS01 GP channels.');
% The left and right suspension signs follow sm_car_sim_res_get.m
q=[a(:,1:10) deg2rad(a(:,25:32).*[-1 1 -1 1 -1 1 -1 1]) ...
    3.6*hypot(a(:,23),a(:,24)) a(:,22) a(:,19:21) a(:,34:35)];
end
