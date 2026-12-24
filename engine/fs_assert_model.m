function fs_assert_model(mdl,gp)
p=[mdl '/Vehicle/Vehicle/Powertrain/Power/Electric L1 R1 L2 R2/'];
assert(getSimulinkBlockHandle([p 'FS01 Traction motor/Motor'])>0);
assert(getSimulinkBlockHandle([p 'FS01 Open differential'])>0);
for ch={'L1','R1','R2'}
    assert(getSimulinkBlockHandle([p 'Passive ' ch{1} '/Open boundary'])>0);
    assert(getSimulinkBlockHandle([p 'Motor ' ch{1}])<0);
end
assert(strcmp(get_param([mdl '/Controller'],'popup_control'),'Default'));
ctl=[mdl '/Controller/Default/Power Control'];
assert(strcmp(get_param(ctl,'trq_ratio_front'),'0'),'Front demand no longer zero.');
for k=1:4
    val=str2double(get_param([ctl '/Gain' num2str(k)],'Gain'));
    assert(val==double(k==1),'Unexpected demand routing in Gain%d',k);
end
assert(strcmp(get_param([mdl '/Vehicle/Vehicle'],'popup_BodyToWorld'),'Free'));
assert(strcmp(get_param([mdl '/Vehicle/Vehicle'],'popup_wheel_spin'),'Free'));
assert(getSimulinkBlockHandle([mdl '/Visualization/FS01 Record'])>0);
if gp
    assert(getSimulinkBlockHandle([mdl '/Visualization/GP Live Observer'])>0,'GP observer missing.');
    assert(getSimulinkBlockHandle([mdl '/Vehicle/Vehicle/Chassis/Body/Body Geometry/CAD FSAE Achilles/Body/RB F1 V5 Color 01'])>0,'GP shell missing.');
end
end
