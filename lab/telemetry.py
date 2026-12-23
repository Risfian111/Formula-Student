"""Virtual DAQ, CAN logger replay (offline only), UE transform export."""
import csv,random,math,struct
from source import write_csv,clamp
def read(path):
    with path.open(encoding='utf-8-sig') as f:return [{k:float(v) for k,v in x.items()} for x in csv.DictReader(f)]
# count, gain, unit. 4 signed, little-endian words per CAN frame.
LAYOUT={
  0x510:('Dynamics',[('Speed',.01,'km/h'),('Ax',.001,'g'),('Ay',.001,'g'),('YawRate',.01,'deg/s')]),
  0x511:('EV',[('Voltage',.01,'V'),('Current',.01,'A'),('SOC',.01,'%'),('MotorTemp',.01,'degC')]),
  0x512:('WheelSpeed',[(i+'Speed',1,'rpm') for i in ('FL','FR','RL','RR')]),
  0x513:('WheelTravel',[(i+'Travel',.01,'mm') for i in ('FL','FR','RL','RR')]),
  0x514:('Drive',[('Rack',.01,'mm'),('RearLeft',.01,'Nm'),('RearRight',.01,'Nm'),('PackTemp',.01,'degC')])}
def dbc(path):
    with path.open('w',encoding='ascii') as f:
        f.write('VERSION "FS01 Offline reference"\n\nNS_ :\n\nBS_:\n\nBU_: VirtualDAQ Analysis\n\n')
        for canid,(name,signals) in LAYOUT.items():
            f.write(f'BO_ {canid} {name}: 8 VirtualDAQ\n')
            for i,(field,scale,unit) in enumerate(signals):
                f.write(f' SG_ {field} : {16*i}|16@1- ({scale},0) [{-32768*scale:g}|{32767*scale:g}] "{unit}" Analysis\n')
            f.write('\n')
def export(rows,out,seed=2042,inject=False):
    rng=random.Random(seed);samples=[];frames=[];ue=[];delay=2
    for k,r in enumerate(rows):
        t=r['time_s'];a=rows[max(0,k-delay)]
        vals=[[a['speed_kmh'],a['ax_g'],a['ay_g'],a['yaw_rate_dps']],
              [a['pack_V'],a['pack_A'],100*a['soc'],a['motor_C']],
              [a[i+'_rpm'] for i in ('FL','FR','RL','RR')],
              [a[i+'_travel_mm'] for i in ('FL','FR','RL','RR')],
              [a['rack_mm'],a['RL_drive_Nm'],a['RR_drive_Nm'],a['battery_C']]]
        noise=[(.06,.004,.004,.12),(.08,.15,.01,.08),(1.,)*4,(.025,)*4,(.01,.1,.1,.08)]
        sample=dict(time_s=t,source_s=a['time_s'],state='WARMUP' if k<delay else 'OK')
        for i,(canid,(_,signals)) in enumerate(LAYOUT.items()):
            v=[]
            for j,(name,gain,unit) in enumerate(signals):
                code=round((vals[i][j]+rng.gauss(0,noise[i][j]))/gain)
                if abs(code)>32767:sample['state']='SATURATED'
                code=clamp(code,-32768,32767);v.append(code);sample[name]=code*gain
            if inject and canid==0x512 and 2<=t<2.3:
                sample['state']='DROPOUT_512'
                for name,_,_ in signals:sample[name]=''
                continue
            frames.append(dict(time_s=t,can_id=f'{canid:03X}',dlc=8,data_hex=struct.pack('<4h',*v).hex(' ').upper()))
        samples.append(sample)
        # X forward, Y right, Z up. Reflect across Y, then convert to Unreal Rotator.
        ue.append(dict(Name=f'Frame_{k:05}',Time_s=t,X_cm=100*r['x_m'],Y_cm=-100*r['y_m'],Z_cm=100*r['z_m'],
                       Roll_deg=r['roll_deg'],Pitch_deg=-r['pitch_deg'],Yaw_deg=-r['yaw_deg'],
                       SteerL_deg=-r['FL_deg'],SteerR_deg=-r['FR_deg'],
                       **{i+'_rpm':r[i+'_rpm'] for i in ('FL','FR','RL','RR')}))
    write_csv(out/'daq.csv',samples);write_csv(out/'can.csv',frames);dbc(out/'FS01.dbc');write_csv(out/'ReplayUE.csv',ue)
def correlate(sim,reference):
    """CSV on a common time origin. Interpolate only inside reference coverage."""
    from power import interp
    a,b=read(sim),read(reference)
    common=[k for k in a[0] if k in b[0] and k!='time_s']
    if not common:raise ValueError('No common units/column labels')
    for rows in (a,b):
        if len(rows)<2 or any(x['time_s']>=y['time_s'] for x,y in zip(rows,rows[1:])):raise ValueError('Need increasing timestamps')
        if any(not math.isfinite(v) for row in rows for v in row.values()):raise ValueError('Non-finite sample')
    t=[r['time_s'] for r in b]
    sel=[r for r in a if t[0]<=r['time_s']<=t[-1]]
    if len(sel)<2:raise ValueError('No usable overlap')
    result=[]
    for k in common:
        y=[r[k] for r in b]
        e=[r[k]-interp(t,y,r['time_s']) for r in sel]
        result.append(dict(channel=k,n=len(e),bias=sum(e)/len(e),rmse=math.sqrt(sum(q*q for q in e)/len(e)),max_abs=max(map(abs,e))))
    return result
