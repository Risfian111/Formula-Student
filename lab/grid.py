"""Eight independent FS01 simulations, coupled by perception and control only.
Python 3.10+, no add-on packages required. All measurements are simulated.
"""
import argparse, json, math, time
from pathlib import Path
from datetime import datetime
from math import cos,sin,sqrt,atan,hypot
from source import ROOT,config,write_csv,clamp
from circuit import Circuit
from race_astar import search,cubic,STEP,LANES,HORIZON
from geometry import sweep
from dynamics import Car
DT=.02
def delta(a,b,L):return (a-b+.5*L)%L-.5*L
def sat(a,b):
    # Separating-axis test on slightly enlarged F1 graphics envelopes (5.5 x 2.1 m).
    best=-1e9
    for p,q in ((a,b),(b,a)):
        x=q.x-p.x;y=q.y-p.y;c=cos(p.yaw);s=sin(p.yaw)
        u=abs(cos(p.yaw-q.yaw));v=abs(sin(p.yaw-q.yaw))
        best=max(best,abs(x*c+y*s)-2.75*(1+u)-1.05*v,abs(y*c-x*s)-1.05*(1+u)-2.75*v)
    return best
class Racer:
    def __init__(self,t,i,d,c,data,angles):
        self.t=t;self.i=i;self.d=d;self.no=d['no'];self.ai=d.get('planner')=='astar'
        self.s=-6-7.4*i;self.lane=2 if i%2==0 else 0
        self.target=self.lane;self.lat=LANES[self.lane];self.start=self.s-80
        self.car=Car(c,data,angles,0)
        self.car.x,self.car.y,self.car.yaw=t.at(self.s,self.lat)
        self.speed=t.speed_plan(d);self.finish=None;self.pass_count=0;self.swaps=0;self.nodes=0
        self.cool=0.;self.decision=0.;self.plans=[];self.rev=0;self.control=(0.,0.,0.)
        self.fallbacks=0;self.dijkstra=0;self.dijkstraNodes=0;self.slow=False;self.gap=999.;self.vref=0.;self.margin=100.
    def position(self):
        self.s,self.lat=self.t.locate(self.car.x,self.car.y,self.s)
        if self.s-self.start>=STEP:self.lane=self.target
        self.margin=min(self.margin,self.t.width[self.t.idx(self.s)]-abs(self.lat)-1.05)
    def path(self,s):
        a=LANES[self.lane];b=LANES[self.target]
        o=a+(b-a)*cubic((s-self.start)/STEP)
        # Each profile anticipates an apex by a different distance.
        shift=(self.d['look']-5)*8
        k=sum(self.t.curv[self.t.idx(s+shift+dd)] for dd in (-16,-8,0,8,16))/5
        return o+self.d['line']*.69*clamp(k*22,-1,1)
    def clear(self,j,others):
        if self.lane==j:return True
        # Reserve the destination corridor until the entire car has changed lanes.
        for g,q in others:
            if j not in (q.target,q.lane):continue
            rel=q.car.u-self.car.u
            if -12-max(0,rel)*3.0 < g < 13+max(0,-rel)*3.0:return False
        return True
    def plan(self,now,others):
        if self.target!=self.lane or now<self.decision or self.car.u<11:return
        self.decision=now+(.32 if self.ai else .6)
        t=self.t;v=self.car.u;j=self.lane
        if self.ai:
            steps=[t.idx(self.s+(m+.5)*STEP) for m in range(HORIZON)]
            pace=[min(self.speed[p],sqrt(v*v+2*3.5*(h+.5)*STEP)) for h,p in enumerate(steps)]
            traffic=[(g,q.lat,max(0,q.car.u),LANES[q.target],max(.05,(q.start+STEP-q.s)/max(2,q.car.u)))
                     for g,q in others if -130<g<225]
            route,cost,nodes=search(j,pace,traffic,[t.curv[p] for p in steps],self.d['limit'])
            # Offline audit only. The Dijkstra result never controls the car.
            if self.audit:
                other,best,expanded=search(j,pace,traffic,[t.curv[p] for p in steps],self.d['limit'],False)
                if bool(other)!=bool(route) or (route and abs(cost-best)>1.e-8):raise ArithmeticError('A* audit mismatch')
                self.dijkstra+=1;self.dijkstraNodes+=expanded
            self.nodes=nodes
            outcome='path'
            if not route:self.fallbacks+=1;outcome='follow'
            elif now>=self.cool and self.clear(route[1],others):j=route[1]
            elif route[1]!=j:outcome='hold'
            self.plans.append(dict(time_s=now,s_m=self.s,from_lane=self.lane,command=j,expanded=nodes,
               status=outcome,cost=cost if cost is not None else -1,**{'lane'+str(m):l for m,l in enumerate(route or [self.lane]*(HORIZON+1))}))
        elif now>=self.cool:
            # Reactive drivers compare the available gaps on the adjacent lines.
            attack=self.d['attack'];front=[(g,q) for g,q in others if g>0 and self.lane in (q.lane,q.target)]
            if front:
                g,q=min(front,key=lambda r:r[0])
                room=[u for u in range(3) if abs(u-self.lane)==1 and self.clear(u,others)]
                if room and g<16+24*attack and (v-q.car.u>.85 or self.d['limit']-q.d['limit']>1.25):
                    j=max(room,key=lambda u:min([a for a,o in others if a>0 and u in (o.lane,o.target)]+[110]))
        # Do not start a rapid transition at a tight apex.
        if j!=self.lane and max(abs(t.curv[t.idx(self.s+k)]) for k in range(0,76,5))>.004:
            j=self.lane
            if self.ai:self.plans[-1].update(command=j,status='corner')
        if j!=self.lane:
            self.start=self.s;self.target=j;self.swaps+=1;self.cool=now+1.72
    def drive(self,now,others):
        car=self.car;v=car.u;t=self.t;d=self.d
        look=clamp(d['look']*(.34+.062*v),3.05,10.5)
        x,y,_=t.at(self.s+look,self.path(self.s+look))
        b=car.L-car.g['cg_from_front_m']
        dx=x-car.x+b*cos(car.yaw);dy=y-car.y+b*sin(car.yaw)
        steer=atan(2*car.L*(dy*cos(car.yaw)-dx*sin(car.yaw))/max(.5,dx*dx+dy*dy))
        ref=min(self.speed[t.idx(self.s+dd)] for dd in (-2,0,v*.31))
        if self.target!=self.lane:ref=min(ref,26.5)
        self.slow=False;self.gap=999.
        for g,o in others:
            if not (0<g<80):continue
            if not ({o.lane,o.target}&{self.lane,self.target}) and abs(self.lat-o.lat)>2.7:continue
            self.gap=min(self.gap,g)
            target=max(0.,o.car.u);space=g-9.1-d['headway']*v
            follow=max(0.,min(target+.84*space,sqrt(max(0.,target**2+10*space))))
            if follow<ref:ref=follow;self.slow=True
        self.vref=ref
        pedal=.04+.34*(ref-v)
        th=clamp(pedal,0,d['pedal']);br=clamp(-.57*pedal,0,.86)
        if now<d['delay']:th=br=0.
        self.control=(th,br,steer)
    def record(self,row,t):
        keys=['x_m','y_m','z_m','yaw_deg','pitch_deg','roll_deg','speed_kmh','throttle','brake','motor_Nm','pack_V','pack_A','soc',
              'FL_deg','FR_deg','FL_rpm','FR_rpm','RL_rpm','RR_rpm','net_Wh']
        return dict(time_s=t,number=self.no,s_m=self.s,offset_m=self.lat,lane=self.lane,target=self.target,
              target_kmh=self.vref*3.6,following=int(self.slow),gap_m=self.gap,expanded=self.nodes,**{k:row[k] for k in keys})

def run(out,drivers=None,duration=325,verbose=True,audit=False):
    profiles=json.loads(Path(drivers or ROOT/'race/drivers.json').read_text(encoding='utf8'))
    assert 2<=len(profiles)<=12 and sum(d.get('planner')=='astar' for d in profiles)==1
    assert len(set(d['no'] for d in profiles))==len(profiles)
    t=Circuit();c,data=config();angles=sweep(c,data)[1];dt=c['screen']['dt_s'];sub=round(DT/dt)
    assert abs(sub*dt-DT)<1e-10
    cars=[Racer(t,i,d,c,data,angles) for i,d in enumerate(profiles)]
    ai=next(p for p in cars if p.ai)
    ai.audit=audit
    rows=[];best=1e6;contacts=0;events=[];near=None;ahead={(i,j):i for i in range(len(cars)) for j in range(i+1,len(cars))};pending={}
    for it in range(round(duration/DT)):
        now=it*DT
        def traffic(p):return [(delta(q.s,p.s,t.L),q) for q in cars if q!=p]
        # Serial reservations, simultaneous integration from the same measured state.
        for p in sorted(cars,key=lambda q:-q.s):p.plan(now,traffic(p))
        for p in cars:p.drive(now,traffic(p))
        tick=(it+1)*DT
        for p in cars:
            prev=p.s
            for substep in range(sub):
                r=p.car.step(dt,*p.control,log=substep==sub-1 and it%2==1)
            p.position()
            if p.s>=t.L and p.finish is None:p.finish=now+(t.L-prev)*DT/(p.s-prev)
            if r is not None:rows.append(p.record(r,tick))
        for i,p in enumerate(cars):
            for q in cars[i+1:]:
                if abs(delta(p.s,q.s,t.L))>15:continue
                sep=sat(p.car,q.car)
                if sep<best:best=sep;near=[tick,p.no,q.no]
                if sep<=0:contacts+=1
        order=sorted(cars,key=lambda p:(p.finish or 1e6,-p.s))
        # Debounce side-by-side timing jitter. Count a swap only after a sustained lead.
        for key,old in ahead.items():
            i,j=key;lead=i if order.index(cars[i])<order.index(cars[j]) else j
            if lead==old:
                pending.pop(key,None);continue
            p=cars[lead];q=cars[old];since=pending.setdefault(key,tick)
            if (abs(p.s-q.s)>1.8 and tick-since>=.4) or p.finish is not None:
                p.pass_count+=1;ahead[key]=lead;pending.pop(key,None)
                events.append(dict(time_s=tick,car=p.no,other=q.no,position=order.index(p)+1))
        if it%500==499 and verbose:print(round(tick),[(p.no,round(p.s),round(p.lat,1),round(p.car.u,1)) for p in order],round(best,2),flush=True)
        if it%2==1 and all(q.finish is not None for q in cars):break
    out=Path(out);out.mkdir(exist_ok=True,parents=True)
    info={'method':'FS01 numerical model, 8 independent states by default','length_m':t.L,'points':t.N,'duration_s':tick,'dt_s':dt,'sample_s':DT*2,
          'min_sat_m':best,'closest':near,'contact_samples':contacts,'min_center_margin_m':min(p.margin for p in cars),
          'planner':ai.no,'step_m':STEP,'lanes_m':LANES,'audit_dijkstra':ai.dijkstra,'audit_expanded':ai.dijkstraNodes,'plans':len(ai.plans),'fallbacks':ai.fallbacks,'events':events,'drivers':profiles,
          'results':[dict(no=p.no,finish_s=p.finish,net_Wh=p.car.P.wh,changes=p.swaps,passes=p.pass_count,peak_kmh=p.car.peaks['peak_speed_kmh'],
                front_Nm=p.car.peaks['front_drive_Nm'],rear_error_Nm=p.car.peaks['rear_mismatch_Nm'],soc_end=p.car.P.soc) for p in order]}
    write_csv(out/'grid.csv',rows)
    if ai.plans:write_csv(out/'plans.csv',ai.plans)
    (out/'race.json').write_text(json.dumps(info,indent=2)+'\n')
    (out/'settings.json').write_text(json.dumps(c,indent=2)+'\n')
    print('finish',[(p.no,p.finish,p.swaps,p.pass_count) for p in order], 'contact samples',contacts,'margin',min(p.margin for p in cars),'closest',near,best,flush=True)
    return info
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--out',type=Path);ap.add_argument('--drivers',type=Path)
    ap.add_argument('--audit',action='store_true')
    ap.add_argument('--seconds',type=float,default=325)
    a=ap.parse_args();folder=a.out or ROOT/'results'/('grid_'+datetime.now().strftime('%Y%m%d_%H%M%S_%f'))
    if (folder/'grid.csv').exists():raise FileExistsError('Choose a new folder for this run')
    print(folder,flush=True)
    r=run(folder,a.drivers,a.seconds,audit=a.audit)
    if r['contact_samples'] or r['min_center_margin_m']<0:raise SystemExit('Check trace: overlap or track limit')
    if a.seconds>=325 and any(v['finish_s'] is None for v in r['results']):raise SystemExit('Incomplete lap')
