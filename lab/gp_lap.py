"""Offline drive around the user's V12 Hockenheim centreline, planar surface.
Simulation results for preview, independent of Simscape. Standard Python 3.10+.
"""
import sys,math,csv,json
from pathlib import Path
from datetime import datetime
from source import ROOT,config,write_csv,clamp
from geometry import sweep
from dynamics import Car
from events import Track

def route():
    with (ROOT/'race/centerline.csv').open() as f:
        xy=[(float(r['x_m']),float(r['y_m'])) for r in csv.DictReader(f)]
    dense=[]
    for (x,y),(ex,ey) in zip(xy,xy[1:]+xy[:1]):
        m=round(math.hypot(ex-x,ey-y)/.2)
        for j in range(m):dense.append((x+(ex-x)*j/m,y+(ey-y)*j/m))
    n=len(dense);limits=[]
    for j,(x,y) in enumerate(dense):
        x0,y0=dense[(j-58)%n];x1,y1=dense[(j+58)%n]
        delta=math.atan2((x-x0)*(y1-y)-(y-y0)*(x1-x),(x-x0)*(x1-x)+(y-y0)*(y1-y))
        limits.append(min(26.,(6.8*11.6/max(.0001,abs(delta)))**.5))
    for j in reversed(range(n)):
        limits[j]=min(limits[j],math.sqrt(limits[(j+1)%n]**2+2*3.6*.2))
    t=Track('autocross',9.125)
    t.p=[(*a,s) for a,s in zip(dense,limits)]+[(*dense[0],limits[0])]
    return t
def run(out):
    c,d=config()
    car=Car(c,d,sweep(c,d)[1],12);track=route();dt=c['screen']['dt_s']
    peak=0;rows=[];ok=False
    for j in range(int(360/dt)):
        v,delta,end=track.follow(car)
        peak=max(peak,track.err);k=.035+.29*(v-car.u)
        row=car.step(dt,clamp(k,0,1),clamp(-.52*k,0,.7),delta,log=(j%round(.04/dt)==0 or end))
        if row:
            wr=['FL','FR','RL','RR']
            r={k:row[k] for k in ('time_s','x_m','y_m','z_m','roll_deg','pitch_deg','yaw_deg','speed_kmh','soc','motor_Nm','pack_A','pack_V','FL_deg','FR_deg','throttle','brake','path_m')}
            for a in wr:r[a+'_rpm']=row[a+'_rpm']
            r['lateral_error_m']=track.err;rows.append(r)
        if end:ok=True;break
        if track.err>5:break
    result=dict(source='FS01 Python | V12 centerline | no measured lap',reached=ok,length_m=car.path,seconds=car.t,
        max_error_m=peak,net_Wh=car.P.wh,soc_end=car.P.soc,**car.peaks)
    print(result)
    if not ok or peak>3:raise ValueError('Route not completed inside study bounds')
    out.mkdir(parents=True,exist_ok=True)
    write_csv(out/'GrandPrix.csv',rows)
    (out/'GrandPrix.json').write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':run(ROOT/'results'/('gp_'+datetime.now().strftime('%Y%m%d_%H%M%S_%f')))
