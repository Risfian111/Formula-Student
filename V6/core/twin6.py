"""Read-only DAQ, grid CSV, virtual CAN and NDJSON. SOC + polarization EKF on the FS01 pack."""
import csv,sys,json,math,struct,argparse,statistics,itertools
from pathlib import Path
from bisect import bisect_left
V=Path(__file__).resolve().parents[1];ROOT=V.parent
sys.path.insert(0,str(ROOT/'lab'))
from source import config,clamp
from power import grid,interp
from can6 import frames as canrows
from quality6 import quality,compare_energy
CHANNELS={'speed_kmh':'Speed','yaw_rate_dps':'YawRate','pack_A':'Current','pack_V':'Voltage','soc':'SOC',
          'pack_C':'PackTemp','motor_C':'MotorTemp','FL_rpm':'FLSpeed'}
def number(x):
    v=float(x)
    if not math.isfinite(v):raise ValueError('Non-finite input')
    return v
def normalize(row,delay_ms=0):
    if row.get('state','OK')!='OK':raise ValueError('invalid status')
    t=number(row['time_s'])
    s=number(row['source_s']) if row.get('source_s') not in (None,'') else t-delay_ms*.001
    if s>t+.000001:raise ValueError('source time after reception')
    if t-s>.25+1e-7:raise ValueError('stale > 250 ms')
    r=dict(time_s=t,source_s=s,age_ms=round(1000*(t-s),6))
    for k,col in CHANNELS.items():
        if k in row and row[k]!='':r[k]=number(row[k])
        elif col in row and row[col]!='':r[k]=number(row[col])*(.01 if k=='soc' else 1.)
    if 'pack_C' not in r and row.get('battery_C') not in (None,''):r['pack_C']=number(row['battery_C'])
    if 'soc' not in r and row.get('soc_pct') not in (None,''):r['soc']=number(row['soc_pct'])/100
    if 'can_skew_ms' in row:r['can_skew_ms']=number(row['can_skew_ms'])
    if 'soc' in r and not 0<=r['soc']<=1:raise ValueError('soc outside 0 to 1')
    if r.get('pack_V',0)<=0 or 'pack_A' not in r:raise ValueError('Missing V or I')
    return r
class Observer:
    def __init__(self):
        self.cfg,self.data=config();self.b=self.cfg['battery']
        self.z=self.b['initial_soc'];self.vp=0.;self.p=.04**2;self.q=0.;self.r=.45**2
        self.wh=self.km=self.excluded=0.;self.prev=None;self.temp=self.b['ambient_C']
    def lookup(self,field,x,z,T):
        d=self.data;k='Battery.'+field+'.'
        return grid(d[k+'SOC'],d[k+'T'],d[k+x],z,T+273.15)
    def step(self,s):
        b=self.b;t=s['source_s'];i=s['pack_A'];u=s['pack_V'];prev=self.prev
        dt=t-prev['source_s'] if prev else 0.
        if prev and (dt<=0 or s['time_s']<=prev['time_s']):raise ValueError('time not increasing')
        if not prev:
            self.z=s.get('soc',self.z);self.temp=s.get('pack_C',self.temp)
        if dt>.25+1e-9:
            self.excluded+=dt;dt=0.;self.p+=.001;self.r+=.5
        T=s.get('pack_C',self.temp);d=self.data
        ah=interp(d['Battery.AhTable.T'],d['Battery.AhTable.Ah'],T+273.15)
        amp=.5*(prev['pack_A']+i) if prev else i
        if dt>0:
            self.wh+=.5*(u*i+prev['pack_A']*prev['pack_V'])*dt/3600
            if 'speed_kmh' in s and 'speed_kmh' in prev:self.km+=.5*(abs(s['speed_kmh'])+abs(prev['speed_kmh']))*dt/3600
        decay=math.exp(-dt/(b['R1_ohm']*b['C1_F']))
        self.z=clamp(self.z-dt*amp/(3600*ah),0,1)
        self.vp=self.vp*decay+(1-decay)*amp*b['R1_ohm']
        self.p+=1e-9*dt; self.q*=decay;self.r=self.r*decay**2+.0006*dt
        def voltage(x):return self.lookup('vNoLoad','V0',x,T)-i*self.lookup('rTerminal','R0',x,T)-self.vp
        lo=max(0.,self.z-.0002);hi=min(1.,self.z+.0002)
        h=(voltage(hi)-voltage(lo))/(hi-lo);pred=voltage(self.z);dv=u-pred
        a=self.p*h-self.q;c=self.q*h-self.r;var=max(.16,h*a-c+.4**2)
        accepted=abs(dv)<=max(3.,5*math.sqrt(var))
        if accepted:
            self.z=clamp(self.z+a*dv/var,0.,1.);self.vp+=c*dv/var
            self.p=max(1e-12,self.p-a*a/var);self.q-=a*c/var;self.r=max(1e-10,self.r-c*c/var)
        r0=self.lookup('rTerminal','R0',self.z,T)
        self.temp+=dt*(amp**2*r0+self.vp**2/b['R1_ohm']-b['cooling_W_K']*(self.temp-b['ambient_C']))/b['heat_capacity_J_K']
        self.prev=s
        return dict(**s,soc_ekf=self.z,pack_pred_V=pred,innovation_V=dv,ekf_update=int(accepted),
                    polarization_V=self.vp,thermal_C=self.temp,net_Wh=self.wh,sigma_soc=math.sqrt(self.p))
def source(path,mode,delay,no,skew=10.):
    with path.open(encoding='utf-8-sig',newline='') as f:
        rows=csv.DictReader(f)
        if mode in ('CAN','CAN_ASYNC'):yield from canrows(rows,delay,mode=='CAN_ASYNC',skew);return
        if mode!='DAQ':raise ValueError('Expected DAQ, CAN or CAN_ASYNC')
        if 'number' in (rows.fieldnames or []):
            meta=path.parent/'race.json'
            if meta.exists():
                q=json.loads(meta.read_text())
                if q.get('scenario')=='HYBRID' and no==q['planner']:raise ValueError('Use sm_car_log.csv to avoid channels absent from the hybrid car')
        for row in rows:
            if 'number' not in row or str(row['number']).zfill(2)==no:yield row
def analyze(valid,ref):
    ts=[x['source_s'] for x in ref]
    if len(ts)<2 or any(x>=y for x,y in zip(ts,ts[1:])):raise ValueError('Reference time is not increasing')
    stats={}
    for k in CHANNELS:
        err=[];raw=[]
        for s in valid:
            if k not in s:continue
            e=[]
            for t in (s['time_s'],s['source_s']):
                if not ts[0]<=t<=ts[-1]:break
                j=max(1,bisect_left(ts,t));x,y=ref[j-1:j+1]
                if abs(t-ts[j])<1.e-9 and k in y:e.append(s[k]-y[k]);continue
                if abs(t-ts[j-1])<1.e-9 and k in x:e.append(s[k]-x[k]);continue
                if k not in x or k not in y or ts[j]-ts[j-1]>.25+1e-9:break
                e.append(s[k]-(x[k]+(y[k]-x[k])*(t-ts[j-1])/(ts[j]-ts[j-1])))
            if len(e)==2:raw.append(e[0]);err.append(e[1])
        if err:
            rms=lambda vals:math.sqrt(sum(a*a for a in vals)/len(vals))
            stats[k]=dict(n=len(err),raw_rmse=rms(raw),aligned_rmse=rms(err),bias=statistics.mean(err),max_abs=max(map(abs,err)))
    if not stats:raise ValueError('No common channels within reference coverage')
    return stats
def process(path,out,reference=None,delay_ms=0.,mode='DAQ',no='01',skew_ms=10.):
    delay_ms=number(delay_ms)
    if delay_ms<0:raise ValueError('negative time delay')
    path=Path(path);out=Path(out);out.mkdir(exist_ok=True,parents=True)
    ekf=Observer();valid=[];rejected={};n=0
    discarded=[]
    for row in source(path,mode,delay_ms,no,skew_ms):
        n+=1
        try:valid.append(ekf.step(normalize(row,delay_ms)))
        except (KeyError,TypeError,ValueError) as exc:
            k=str(row.get('state')) if row.get('state','OK')!='OK' else str(exc)
            rejected[k]=rejected.get(k,0)+1
            discarded.append((n,row.get('time_s',''),row.get('source_s',''),k))
    with (out/'rejected.csv').open('x',newline='',encoding='utf-8') as f:
        w=csv.writer(f);w.writerow(['group','time_s','source_s','reason']);w.writerows(discarded)
    if len(valid)<2:raise ValueError('Need 2 valid rows with time_s, pack_V and pack_A. '+str(rejected))
    metrics={};matched=None
    if reference:
        if Path(reference).resolve()==path.resolve():raise ValueError('A reference must differ from the input')
        ref=[normalize(r) for r in source(Path(reference),'DAQ',0.,no) if r.get('state','OK')=='OK']
        metrics=analyze(valid,ref)
        matched=compare_energy(valid,ref)
    names=list(dict.fromkeys(key for row in valid for key in row))
    with (out/'estimate.csv').open('x',newline='') as f:
        writer=csv.DictWriter(f,names);writer.writeheader();writer.writerows(valid)
    summary=dict(source=path.name,vehicle=no,mode=mode,quality=quality(valid),matched_energy=matched,frames=n,valid=len(valid),rejected=rejected,delay_ms=round(statistics.median((a['time_s']-a['source_s'])*1000 for a in valid),6),excluded_s=ekf.excluded,
        energy_Wh=ekf.wh,km=ekf.km,Wh_km=ekf.wh/ekf.km if ekf.km>.001 else None,soc_end=ekf.z,
        voltage_outliers=sum(1-r['ekf_update'] for r in valid),metrics=metrics,
        scope='Read-only observer. Examples are synthetic. No calibration of a real car.')
    (out/'twin.json').write_text(json.dumps(summary,indent=2,allow_nan=False))
    stride=max(1,math.ceil(len(valid)/5000))
    select=set(range(0,len(valid),stride))
    for j in range(1,len(valid)):
        if valid[j]['source_s']-valid[j-1]['source_s']>.25+1e-9:
            select.update((j-1,j));valid[j]['break_before']=True
    sample=[valid[j] for j in sorted(select)]
    if sample[-1]!=valid[-1]:sample.append(valid[-1])
    raw=json.dumps([summary,sample],allow_nan=False,separators=(',',':')).replace('<','\\u003c')
    (out/'Twin.html').write_text((V/'web/twin.tpl').read_text(encoding='utf8').replace('DATA_HERE',raw),encoding='utf8')
    return summary
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('file',type=Path,nargs='?');ap.add_argument('out',type=Path,nargs='?')
    ap.add_argument('--reference',type=Path);ap.add_argument('--mode',choices=['CAN','DAQ','CAN_ASYNC'],default='DAQ');ap.add_argument('--delay',type=float,default=0.)
    ap.add_argument('--skew',type=float,default=10.)
    ap.add_argument('--stream',action='store_true');ap.add_argument('--number',default='01');o=ap.parse_args()
    if o.stream:
        obs=Observer()
        for row in sys.stdin:
            try:print(json.dumps(obs.step(normalize(json.loads(row),o.delay)),allow_nan=False),flush=True)
            except (ValueError,TypeError,KeyError,AttributeError) as err:print(json.dumps({'error':str(err)}),flush=True)
    else:
        if not o.file or not o.out:ap.error('missing file or output')
        print(json.dumps(process(o.file,o.out,o.reference,o.delay,o.mode,o.number.zfill(2),o.skew),indent=2))
