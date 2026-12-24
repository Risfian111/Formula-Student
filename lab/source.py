"""Read-only adapter for the MATLAB project data. No evaluation of MATLAB code."""
import csv, json, math, re, zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
def read_preset():
    with zipfile.ZipFile(ROOT/'source/FS_R2025b.zip') as z:
        def get(s):
            names=[n for n in z.namelist() if n.endswith('/'+s)]
            assert len(names)==1, s
            return z.read(names[0]).decode('utf-8-sig')
        text=get('Vehicle_data_dwishbone.m').replace('...','')
        tire=get('fsae190_50R10.tir')
    def val(key):
        r=re.search(r'Vehicle\.'+re.escape(key)+r'\.Value\s*=\s*(\[[^\]]+\]|[^;]+);',text)
        if not r: raise KeyError(key)
        raw=r[1].strip()
        if not raw.startswith('['):return float(raw)
        arr=[list(map(float,x.split())) for x in raw[1:-1].split(';')]
        return arr[0] if len(arr)==1 else arr
    data={}
    for s in ('MotorL2.TorqueSpd.w','MotorL2.TorqueSpd.trq','MotorL2.LossTable.w',
            'MotorL2.LossTable.trq','MotorL2.LossTable.efficiency','MotorL2.ThermalLoss.efficiency',
            'MotorL2.ThermalLoss.T1','MotorL2.ThermalLoss.T2','MotorL2.ThermalLoss.Tinit',
            'MotorL2.ThermalLoss.mThermal','MotorL2.J','Battery.vNoLoad.SOC','Battery.vNoLoad.T',
            'Battery.vNoLoad.V0','Battery.rTerminal.R0','Battery.rTerminal.SOC','Battery.rTerminal.T',
            'Battery.AhTable.T','Battery.AhTable.Ah'):
        data[s]=val('Powertrain.Power.'+s)
    data['axles']=[]
    keys=('LowerWishbone.sInboardF','LowerWishbone.sInboardR','LowerWishbone.sOutboard',
          'UpperWishbone.sInboardF','UpperWishbone.sInboardR','UpperWishbone.sOutboard',
          'TrackRod.sInboard','TrackRod.sOutboard','Upright.sWheelCentre','Shock.sTop','Shock.sBottom')
    for i in [1,2]:
        data['axles'].append([val(f'Chassis.SuspA{i}.Linkage.'+k) for k in keys])
    data['tir']={k:float(v) for k,v in re.findall(r'^\s*([A-Z0-9_]+)\s*=\s*([+\-0-9.eE]+)(?=\s|$)',tire,re.M)}
    data['wheelbase']=abs(val('Chassis.Body.sAxle2')[0])
    return data

def config():
    c=json.loads((ROOT/'FS01.json').read_text())
    d=read_preset()
    g=c['geometry'];b=c['battery'];m=c['motor']
    if not (c['drive']=='RWD_1M_OPEN' and m['units']==1 and m['gear']>0 and
            b['min_soc']<b['initial_soc']<b['max_soc'] and c['vehicle']=='FS01' and
            m['data']=='Power.MotorL2' and b['data']=='Power.Battery'):
        raise ValueError('Invalid FS01 drivetrain configuration')
    assert all(q==230 for q in d['Battery.AhTable.Ah']) and max(d['MotorL2.TorqueSpd.trq'])==200
    assert g['wheelbase_m']==d['wheelbase'] and g['tire_radius_m']==d['tir']['UNLOADED_RADIUS']
    assert g['track_m']==[2*a[8][1] for a in d['axles']]
    d['axles'][0][7][1]=g['front_outer_rod_Y_m']
    d['axles'][1][6][0]=g['rear_inner_rod_X_m']
    d['axles'][1][6][2]=g['rear_inner_rod_Z_m']
    return c,d

def write_csv(path,rows):
    with path.open('w',newline='',encoding='utf8') as f:
        w=csv.DictWriter(f,fieldnames=rows[0].keys())
        w.writeheader()
        for row in rows:
            w.writerow({k:format(v,'.10g') if isinstance(v,float) else v for k,v in row.items()})
def clamp(x,lo,hi):return max(lo,min(x,hi))
