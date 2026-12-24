"""Independently inspect the delayed Simulink inputs and the sampled sm_car bus."""
from pathlib import Path
import math, csv, json, argparse

def read(folder, name):
    return json.loads((folder/name).read_text(encoding='utf-8-sig'))

def table(path):
    with path.open(encoding='utf-8-sig',newline='') as f:
        yield from csv.DictReader(f)

def check(ok,msg):
    if not ok:raise ValueError(msg)

def dump(folder, filename, report):
    (folder/filename).write_text(json.dumps(report,indent=2,allow_nan=False),encoding='utf8')
    return report

def feedback(folder):
    cfg=read(folder,'configuration.json')
    meta=read(folder,'race.json')
    drivers=[p['no'] for p in cfg['drivers']]
    poses=cfg['geometry']['pose']
    dt=cfg['settings']['step_s']
    count=round(meta['duration_s']/dt)+2
    lo=[math.inf]*48;hi=[-math.inf]*48
    peaks=[0.]*5
    rows=iter(table(folder/'grid.csv'));row=next(rows,None)
    scanned=0;n=0
    name='feedback.csv' if (folder/'feedback.csv').exists() else 'controller.csv'
    with (folder/name).open(encoding='utf-8-sig',newline='') as f:
        for n,q in enumerate(csv.reader(f),1):
            check(len(q)==49,'Expected clock + 48 channels')
            t,*values=map(float,q)
            check(math.isfinite(t) and abs(t-dt*(n-1))<1e-7,'Irregular sensor clock at sample '+str(n))
            for j,x in enumerate(values):
                check(math.isfinite(x),'Nonfinite channel '+str(j+1))
                lo[j]=min(lo[j],x);hi[j]=max(hi[j],x)
            if n<=2:check(max(map(abs,values))<1e-6,'Unexpected initial offsets')
            if n<2 or not row or abs(float(row['time_s'])-t+dt)>1e-7:continue
            for i,no in enumerate(drivers):
                check(row and row['number']==no and abs(float(row['time_s'])-t+dt)<1e-7,'Clock or driver is out of order')
                x,y,yaw,u,v,r=values[6*i:6*i+6]
                a,b,c=poses[i];ang=c+yaw
                expected=(x+a,y+b,math.degrees(ang),3.6*(u*math.cos(ang)+v*math.sin(ang)),math.degrees(r))
                for j,(key,value) in enumerate(zip(('x_m','y_m','yaw_deg','speed_kmh','yaw_rate_dps'),expected)):
                    z=float(row[key]);check(math.isfinite(z),'Invalid telemetry')
                    peaks[j]=max(peaks[j],abs(z-value))
                row=next(rows,None);scanned+=1
    check(n==count and row is None and scanned==8*meta['frames'],'Missing terminal or intermediate samples')
    spans=[b-a for a,b in zip(lo,hi)]
    frozen=[drivers[i//6]+'/'+('dx','dy','yaw','vx','vy','yaw_rate')[i%6] for i,x in enumerate(spans) if x<=1.e-9]
    return dict(passed=not frozen and max(peaks)<=2e-5,channels=48,active=48-len(frozen),frozen=frozen,
                delay_s=dt,samples=n,rows_checked=scanned,spans=spans,peak_delta=dict(zip(('x_m','y_m','yaw_deg','speed_kmh','yaw_rate_dps'),peaks)),
                file=name,scope='Delayed controller input. The first sample is the initial condition.')

def hybrid(folder):
    cfg=read(folder,'configuration.json');m=read(folder,'race.json')
    dt=cfg['settings']['step_s'];hero=m['planner']
    actual=list(table(folder/'sm_car_log.csv'));cmd=list(table(folder/'commands.csv'))
    count=round(m['duration_s']/dt)+2
    check(len(actual)==len(cmd)==count and count>=3,'Incorrect HYBRID sample count')
    errors=[0.]*3;excursion=[0.]*3;peak=0.;total=0
    fields=['handwheel_rad','throttle','brake']
    for i,(z,q) in enumerate(zip(actual,cmd)):
        for item in (z,q):
            check(all(math.isfinite(float(x)) for x in item.values()),'Nonfinite hybrid log')
            check(abs(float(item['time_s'])-i*dt)<1e-7,'HYBRID sample clock mismatch')
        for j,name in enumerate(fields):
            sent=float(cmd[i-1][name]) if i else 0.
            errors[j]=max(errors[j],abs(float(z[name])-sent))
            excursion[j]=max(excursion[j],abs(sent))
    for row in table(folder/'grid.csv'):
        if row['number']!=hero:continue
        z=actual[round(float(row['time_s'])/dt)]
        for name in ('time_s','x_m','y_m','yaw_rate_dps','soc','speed_kmh','pack_V','pack_A','throttle','brake'):
            peak=max(peak,abs(float(row[name])-float(z[name])))
        total+=1
    check(total==m['frames'],'Incomplete hero trajectory')
    xyz=math.hypot(float(actual[-1]['x_m'])-float(actual[0]['x_m']),float(actual[-1]['y_m'])-float(actual[0]['y_m']))
    # The simulated position must respond to a nonzero command. This does not prove a hardware transfer function.
    active=excursion[1]>.03 and excursion[0]>1e-5 and xyz>1
    return dict(passed=active and max(errors)<1e-5 and peak<2e-5,channels=35,rows_checked=total,
                samples=count,delay_s=dt,driver_echo_max=dict(zip(fields,errors)),command_peak=dict(zip(fields,excursion)),
                position_change_m=xyz,peak_grid_log_delta=peak,actuation_observed=active,
                scope='Delayed Driver bus and logged sm_car channels. Check steering direction against physical data separately.')

def audit(folder,mode):
    try:result={'feedback':feedback,'hybrid':hybrid}[mode](folder)
    except (ValueError,KeyError,TypeError,IndexError,OSError,ArithmeticError,csv.Error) as exc:
        result=dict(passed=False,error=str(exc))
    return dump(folder,mode+'_check.json',result)

if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('mode',choices=['feedback','hybrid']);a.add_argument('folder',type=Path)
    q=a.parse_args();r=audit(q.folder,q.mode);print(json.dumps(r,allow_nan=False))

