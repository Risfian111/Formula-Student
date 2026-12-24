"""FS01 V6 | closed-loop 8-car force service. Standard library, no network I/O.
Commands are net world-frame N, N, Nm plus 10 visual joint coordinates per car.
Sensor packets: 8 x [dx dy dyaw vx vy yawRate], SI, relative to supplied anchors.
"""
from pathlib import Path
import csv,sys,json,math,os,time,argparse,traceback
from math import sin,cos,sqrt,hypot,exp,radians,degrees,pi
V=Path(__file__).resolve().parents[1];ROOT=V.parent
sys.path.insert(0,str(ROOT/'lab'))
from controls6 import surface,wetness,speed_mpc
from driver6 import Racer, Circuit, delta, sat, STEP, LANES, cubic
from source import config,clamp
from power6 import interp
from geometry import sweep
from contact6 import CoupledCar
DT=.02
PITS=('TRACK','ENTRY','LANE','BOX','RELEASE','EXIT')
CORNERS=('FL','FR','RL','RR')
def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))
CONDITIONS=('base','reverse','wet','cold')
def args_for(mode,condition='base'):
    settings=read(V/'settings.json')
    profiles=read(V/'drivers.json')
    if len(profiles)!=8 or len({p['no'] for p in profiles})!=8 or sum(p.get('planner')=='astar' for p in profiles)!=1:
        raise ValueError('Expected eight unique drivers and one A* planner')
    assert all(p['no'].isdigit() and len(p['no'])==2 and 0<p['limit']<=45 and p['headway']>=0 for p in profiles)
    assert all(len(p[k])==6 and int(p[k],16)>=0 for p in profiles for k in ('base','trim','accent'))
    assert settings['step_s']==DT and 1<=settings['laps']<=20 and settings['duration_s']>1
    if mode in ('WET','HYBRID'):settings.update(laps=1,duration_s=360. if mode=='WET' else 25.)
    if mode=='DUEL':settings.update(laps=1,duration_s=75.)
    if mode=='ATTACK':settings['ego']['mpc']=False
    if mode=='REACTIVE':settings['ego']['policy']='reactive'
    settings['wet']=mode=='WET'
    if mode=='START':settings.update(laps=1,duration_s=25.)
    if mode=='PIT':
        settings.update(laps=1,duration_s=64.)
        settings['pit']['scheduled']={'01':0,'33':0}
    if mode=='LAP':settings.update(laps=1,duration_s=320.)
    if condition not in CONDITIONS: raise ValueError('Invalid study condition')
    if condition!='base' and mode not in ('RACE','ATTACK','REACTIVE'):
        raise ValueError('Use matched conditions with full race strategies only')
    settings['condition']=condition
    settings['pit']['boxes_m']={p['no']:-74+8*i for i,p in enumerate(profiles)}
    if condition=='reverse':profiles.reverse()
    if condition=='wet':settings['wet']=True
    if condition=='cold':settings['tyres']['start_C']=35.
    if not all(math.isfinite(settings[k]) and settings[k]>0 and abs(round(settings[k]/DT)*DT-settings[k])<1e-8 for k in ('duration_s','record_s')):
        raise ValueError('Duration and CSV sampling must be multiples of 20 ms')
    return settings,profiles

def setup(mode,c,t,profiles):
    back=310 if mode=='PIT' else 0
    grid=[[-6.-7.4*i-back,LANES[2 if i%2==0 else 0]] for i in range(8)]
    if mode=='HYBRID':grid=[[(-6. if p.get('planner') else (63.-7.4*i)),0. if p.get('planner') else grid[i][1]] for i,p in enumerate(profiles)]
    anchors=[t.at(*p) for p in grid]
    return dict(grid=grid,pose=anchors,mass=c['screen']['total_kg'],iz=c['screen']['inertia_kgm2'][2],
                drivers=profiles,length_m=t.L,radius=c['geometry']['tire_radius_m'],track=c['geometry']['track_m'],
                front=c['geometry']['cg_from_front_m'],base=c['geometry']['wheelbase_m'])
def apply_force(q,F,m,I):
    # Exact displacement for one held net wrench, used by the reference plant and
    # the one-sample predictor. The Simscape plant supplies measured coordinates.
    u=[q[3]+DT*F[0]/m,q[4]+DT*F[1]/m,q[5]+DT*F[2]/I]
    return [q[j]+.5*DT*(u[j]+q[j+3]) for j in range(3)]+u
def place(car,O,q):
    car.x,car.y,car.yaw=O[0]+q[0],O[1]+q[1],O[2]+q[2]
    a,b=cos(car.yaw),sin(car.yaw)
    car.u=q[3]*a+q[4]*b;car.v=q[4]*a-q[3]*b;car.r=q[5]
def wake(prof,others,w):
    strongest=0.
    for gap,o in others:
        if 3<gap<w['length_m'] and o.car.u>5 and prof.inpit==o.inpit:
            width=w['width_m']+.018*gap
            strength=exp(-gap/(.48*w['length_m'])-((o.lat-prof.lat)/width)**2)*min(1.,o.car.u/18.)
            strongest=max(strongest,strength)
    prof.car.airdrag=1-w['drag_cut']*strongest
    prof.car.airload=1-w['downforce_cut']*strongest
    prof.wake=strongest
def impact(a,b,cfg):
    # Penalty contact along the minimum-translation SAT axis. Equal/opposite
    # world forces at the common centre of the contact approximation.
    dx=b.x-a.x;dy=b.y-a.y;best=-1e8;nx=ny=0.
    for angle in (a.yaw,b.yaw,a.yaw+pi/2,b.yaw+pi/2):
        x=cos(angle);y=sin(angle);sep=dx*x+dy*y
        q=abs(sep)-sum(k.half_length*abs(cos(angle-k.yaw))+k.half_width*abs(sin(angle-k.yaw)) for k in (a,b))
        if q>best:best=q;nx=x if sep>=0 else -x;ny=y if sep>=0 else -y
    if best>0 or not cfg['response']:return best
    def velocity(k):
        return (k.u*cos(k.yaw)-k.v*sin(k.yaw))*nx+(k.u*sin(k.yaw)+k.v*cos(k.yaw))*ny
    mag=clamp(-best*cfg['stiffness_N_m']+(velocity(a)-velocity(b))*cfg['damping_Ns_m'],0,5800.)
    for k,sign in ((a,-1),(b,1)):
        x,y,M=k.impact
        k.impact=(x+sign*nx*mag,y+sign*ny*mag,M-.5*mag*(dx*ny-dy*nx))
    return best
def rubber(car):
    q=car.tp
    return [clamp(1.03-.000055*(t-q['optimum_C'])**2-q['max_grip_loss']*w**1.35,.57,1.03) for t,w in zip(car.temps,car.wear)]
class Driver(Racer):
    def __init__(self,t,i,d,c,data,angles,cfg,O,p0):
        super().__init__(t,i,d,c,data,angles)
        self.cfg=cfg;self.car=CoupledCar(c,data,angles,0);a=self.car
        a.half_length=cfg['envelope']['length_m']/2;a.half_width=cfg['envelope']['width_m']/2
        self.ttc=999.;self.road_mu=1.;self.ref_before=0.;self.vcommand=0.
        self.origin=O;self.s,self.lat=p0;self.start=self.s-80
        place(a,O,[0]*6);a.tp=cfg['tyres'];a.temps=[a.tp['start_C']]*4
        self.pit=0;self.planned=None;self.done_stops=0;self.box=cfg['pit']['boxes_m'][self.no]
        self.service=0;self.finish=None;self.pitlog=[];self.reasons=[]
        self.wake=0;self.avoid=0;self.hot=0;self.vref=0;self.gap=999.;self.slow=False
        self.inpit=False;self.pitOrigin=0.;self.minmargin=99;self.lastbox=-1
        self.adherence=1.;self.audit=cfg['audit'];self.on_start=self.s
        self.limit=cfg['pit']['speed_mps']
        # Initialise the four contact patches and the sprung mass on the local road plane.
        levels=[surface(t,self.s+x,self.lat+y,cfg['surface']) for x,y in zip(a.xx,a.yy)]
        a.road=a.oldroad=levels[:];a.zu=levels[:]
        front=.5*(levels[0]+levels[1]);rear=.5*(levels[2]+levels[3])
        a.pitch=(rear-front)/a.L;a.z=front+a.pitch*a.xx[0]
        a.roll=.5*((levels[0]-levels[1])/(2*a.yy[0])+(levels[2]-levels[3])/(2*a.yy[2]))
        a.travel=[h-a.z-a.roll*y+a.pitch*x for x,y,h in zip(a.xx,a.yy,levels)]
        self.visible=[0.]*10;self.pic=None;self.proximity=100.;self.laps=[]
    def path(self,s):
        if self.pit:
            # Service lane left of the start straight. No teleport to or from a pit box.
            u=s-self.planned*self.t.L
            if u<-112:return self.pitOrigin+(13.45-self.pitOrigin)*cubic((u+207)/95)
            if u>132:return 13.45+(LANES[2]-13.45)*cubic((u-132)/89)
            return 13.45
        return super().path(s)
    def change(self,state,now):
        self.pitlog.append(dict(t=round(now,3),event=PITS[state],s=round(self.s,3),wear=max(self.car.wear),
                                 temp=max(self.car.temps),speed=self.car.u*3.6))
        self.pit=state
    def strategy(self,now):
        p=self.cfg['pit'];c=self.car;L=self.t.L
        k=math.floor((self.s+320)/L)
        if not self.pit and -224<=self.s-k*L<-208 and k!=self.lastbox and k<self.cfg['laps']:
            cause='schedule' if p['scheduled'].get(self.no,-2)==k else ('wear' if max(c.wear)>=p['wear_limit'] else ('heat' if max(c.temps)>p['hot_C'] else ''))
            if cause:
                self.planned=k;self.lastbox=k;self.reasons.append(cause);self.pitOrigin=self.lat
                self.change(1,now)
        if self.pit:
            u=self.s-self.planned*L
            if self.pit==1 and u>=-111:self.change(2,now)
            if self.pit==2 and u>=self.box-.52 and abs(c.u)<.035:
                self.change(3,now);self.service=now
            if self.pit==3 and now-self.service>=p['service_s']-1.e-7:
                c.temps=[c.tp['start_C']]*4;c.wear=[0.]*4;self.done_stops+=1;self.change(4,now)
            if self.pit==4 and u>=132:self.change(5,now)
            if self.pit==5 and u>=221:
                self.lane=self.target=2;self.start=self.s-80;self.change(0,now)
        self.inpit=bool(self.pit and self.lat>8.4)
    def position(self):
        self.s,self.lat=self.t.locate(self.car.x,self.car.y,self.s)
        if self.s-self.start>=STEP:self.lane=self.target
        r=self.s-(self.planned or 0)*self.t.L
        upper=self.t.width[self.t.idx(self.s)]
        low=-upper
        if self.pit:
            if -212<r<228:upper=16.
            if -103<r<130:low=10.1
        u,v=self.t.vec[self.t.idx(self.s)];a=self.car
        # Support of the rotated rectangle along the local normal.
        extent=abs(u*cos(a.yaw)+v*sin(a.yaw))*a.half_width+abs(u*sin(a.yaw)-v*cos(a.yaw))*a.half_length
        margin=min(upper-self.lat,self.lat-low)-extent
        self.minmargin=min(self.minmargin,margin)
    def track(self,others):
        return [(g,q) for g,q in others if (not q.inpit and not self.inpit) or abs(q.lat-self.lat)<4.6]
    def plan4(self,now,others):
        if self.pit:return
        self.block_left=any(o.pit in (1,5) and -36<g<20 for g,o in others)
        super().plan(now,self.track(others))
    def clear(self,j,others):
        if getattr(self,'block_left',False) and j!=self.lane:return False
        return super().clear(j,others)
    def drive4(self,now,others):
        c=self.car;v=c.u;self.avoid=0
        wake(self,others,self.cfg['wake'])
        super().drive(now,self.track(others))
        th,br,steer=self.control;ref=self.vref
        surf=self.cfg['surface']
        self.road_mu=wetness(self.t,self.s,surf,self.cfg['wet'])
        self.mu=[g*self.road_mu for g in rubber(c)]
        if self.cfg['wet']:ref*=sqrt(min(wetness(self.t,self.s+ds,surf,True) for ds in (0,15,30,48)))
        # Scale corner target (not straight-line motor limit) by available lateral force.
        bend=max(abs(self.t.curv[self.t.idx(self.s+j)]) for j in (0,10,20,32))
        if bend>.003:ref*=min(1.,sqrt(max(.46,min(self.mu))*(.76+.24*c.airload)))
        if self.pit:
            u=self.s-self.planned*self.t.L
            ref=min(18.,sqrt((self.limit-.26)**2+2*3.1*max(0.,-128-u)))
            if self.pit==1:
                # Yield to anyone already in the swept part of the road. Reserve
                # that corridor before either car can initiate an opposite move.
                for g,o in others:
                    if o.lat>self.lat+1.4 and -6.8<g<11.5 and not o.inpit:
                        ref=min(ref,max(5.,o.car.u-.70*(12.-g)))
                        self.avoid=1
            if self.pit==2:
                gap=max(0.,self.box-u-.82)
                ref=min(ref,sqrt(5*gap),gap*1.48)
            if self.pit==3:ref=0.
            if self.pit==5:ref=min(17.,self.speed[self.t.idx(self.s)])
            self.slow=False;self.gap=999.
        # Forecast closing distance and lateral intersection, including pit merge.
        for g,q in others:
            if not 0<g<58:continue
            ahead=max(0.,q.car.u)
            match=abs(q.lat-self.lat)<2.5
            conflicts=match or (abs(q.path(q.s+ahead*.65)-self.path(self.s+v*.65))<2.6)
            if not conflicts:continue
            self.gap=min(self.gap,g)
            if v>ahead+.05:self.ttc=min(self.ttc,max(0.,g-2*c.half_length)/(v-ahead))
            s=g-self.cfg['contact']['emergency_gap_m']-self.d['headway']*max(v,0)
            safe=max(0.,min(ahead+.85*s,sqrt(max(0.,ahead**2+9*s))))
            if safe<ref:ref=safe;self.slow=True
            if g<6.9+max(0.,v-ahead)*.72 or (g-5.5)<max(0.,v-ahead)**2/10:
                self.avoid=1;ref=min(ref,max(0.,ahead-.6))
        self.ref_before=ref
        if self.ai and self.cfg['ego']['mpc']:ref=speed_mpc(self,ref)
        self.vref=ref
        pedal=.04+.34*(ref-v)
        th=clamp(pedal,0,self.d['pedal']);br=clamp(-.57*pedal,0,.86)
        if self.avoid and v>ref+.1:th=0;br=max(br,.46)
        if self.pit==3 or (ref<.04 and v<.12):th=0;br=.55
        if now<self.d['delay']:th=br=0.
        self.control=th,br,steer
    def force(self,nsub,dt):
        c=self.car;fx=fy=mz=0.
        surf=self.cfg['surface']
        start=c.oldroad[:]
        end=[surface(self.t,self.s+x+c.u*DT,self.lat+y+c.v*DT,surf,self.inpit) for x,y in zip(c.xx,c.yy)]
        for idx in range(nsub):
            road=[a+(b-a)*((idx+1)/nsub) for a,b in zip(start,end)]
            c.step(dt,*self.control,road=road,grip=self.mu)
            a,b,m=c.wrench;fx+=a;fy+=b;mz+=m
        # Command the measured chassis with the time-average wrench. The temporary
        # substep pose is always discarded on receipt of the next measurement.
        self.visible=[*c.angles,*c.spin,*c.travel]
        return [fx/nsub,fy/nsub,mz/nsub]+self.visible
FIRST='time_s number s_m offset_m lane target target_kmh following gap_m expanded x_m y_m z_m yaw_deg pitch_deg roll_deg speed_kmh throttle brake motor_Nm pack_V pack_A soc FL_deg FR_deg FL_rpm FR_rpm RL_rpm RR_rpm net_Wh'
EXTRA='lap pit stops dragCut_pct dirtyAir_pct avoid nearestSAT_m Fx_N Fy_N Mz_Nm drag_N down_N FL_C FR_C RL_C RR_C FL_wear FR_wear RL_wear RR_wear FL_mm FR_mm RL_mm RR_mm grip front_Nm RL_Nm RR_Nm motor_C pack_C regen_Wh'
TAIL='FL_Nm FR_Nm FL_brake_Nm FR_brake_Nm RL_brake_Nm RR_brake_Nm req_Nm regen_Nm yaw_rate_dps road_grip speed_cap_kmh rack_mm FL_road_mm FR_road_mm RL_road_mm RR_road_mm FL_Fz_N FR_Fz_N RL_Fz_N RR_Fz_N'
KEYS=(FIRST+' '+EXTRA+' '+TAIL).split()
def saved(row):return [format(v,'.10g') if isinstance(v,float) else v for v in row]
def snapshot(d,t,F):
    a=d.car;w=a.P;st=getattr(a,'angles',[0.,0.])
    fl,fr,rl,rr=a.drive
    return [t,d.no,d.s,d.lat,d.lane,d.target,d.vref*3.6,int(d.slow),d.gap,d.nodes,
        a.x,a.y,a.z,degrees(a.yaw),degrees(a.pitch),degrees(a.roll),a.u*3.6,*d.control[:2],
        getattr(w,'motor',0.),getattr(w,'volt',0.),w.current,w.soc,*[degrees(o) for o in st],
        *[v*30/pi for v in a.wheel],w.wh,max(1,min(d.cfg['laps'],1+int(d.s/d.t.L))),d.pit,d.done_stops,
        (1-a.airdrag)*100,(1-a.airload)*100,d.avoid,d.proximity,*F[:3],getattr(a,'drag',0.),getattr(a,'down',0.),
        *a.temps,*a.wear,*[h*1000 for h in getattr(a,'travel',[0.]*4)],min(d.mu),max(abs(fl),abs(fr)),rl,rr,w.tm,w.tb,w.returned,
        fl,fr,*a.brakes,a.request,max(0.,-w.motor),degrees(a.r),d.road_mu,d.ref_before*3.6,a.rack,*[1000*v for v in a.road],*getattr(a,'load',a.static)]
def corrected(row,d,q):
    dx,dy,yaw,vx,vy,w=q
    a=d.origin[2]+yaw
    x=dx+d.origin[0];y=dy+d.origin[1];s,l=d.t.locate(x,y,row[2])
    row[2:4]=s,l;row[10:12]=x,y;row[13]=degrees(a);row[16]=3.6*(vx*cos(a)+vy*sin(a))
    row[69]=degrees(w)
    return row
class Session:
    def __init__(self,out,mode,source,seconds=None,condition='base'):
        self.residual=[0.]*6; self.hybrid=False
        self.mode=mode;self.source=source;self.out=out
        cfg,profiles=args_for(mode,condition);self.cfg=cfg
        if seconds is not None:cfg['duration_s']=seconds
        c,data=config();self.c=c;self.profiles=profiles
        t=self.t=Circuit();anchors=self.a=setup(mode,c,t,profiles)
        ang=sweep(c,data)[1];self.dt=c['screen']['dt_s'];self.sub=round(DT/self.dt)
        assert abs(self.sub*self.dt-DT)<1e-10
        self.cars=[Driver(t,i,d,c,data,ang,cfg,anchors['pose'][i],anchors['grid'][i]) for i,d in enumerate(profiles)]
        self.ai=next(d for d in self.cars if d.ai)
        self.evs=[];self.pending={};self.ahead={(i,j):i for i in range(8) for j in range(i+1,8)}
        self.count=0;self.worst=99.;self.err=0.;self.at=None;self.mxAir=0.;self.emergencies=0
        self.held=[[0.]*13 for _ in self.cars];self.pred=[[0.]*6 for _ in self.cars]
        self.done=False;self.cached=None;self.iter=0;self.end=0.;self.frames=0
        self.tick_ms=[];self.started=time.perf_counter()
        self.stop=round(cfg['duration_s']/DT)
        self.every=max(1,round(cfg['record_s']/DT))
        self.hot=0.;self.worn=0.;self.passes=0
        self.prev=[d.s for d in self.cars];self.last_rows=None
        out.mkdir(parents=True,exist_ok=True)
        self.file=(out/'grid.csv').open('x',newline='',encoding='utf8');self.writer=csv.writer(self.file);self.writer.writerow(KEYS)
        (out/'configuration.json').write_text(json.dumps(dict(settings=cfg,drivers=profiles,fs01=c,geometry=anchors),indent=2))
        self.planfile=(out/'plans.csv').open('x',newline='',encoding='utf8')
        self.pw=csv.writer(self.planfile);self.pw.writerow('time_s s_m from_lane command expanded status cost lane0 lane1 lane2 lane3 lane4 lane5 lane6'.split());self.np=0
        self.dead=False
    def observe(self,k,states):
        t=(k-1)*DT;cars=self.cars
        if self.cached is None:return
        rows=[corrected(r,d,q) for r,d,q in zip(self.cached,cars,states)]
        for i,(d,r) in enumerate(zip(cars,rows)):
            if not (self.hybrid and d is self.ai):
                self.residual=[max(old,abs(v-u)) for old,v,u in zip(self.residual,states[i],self.pred[i])]
                self.err=max(self.residual)
            s=r[2];n=len(d.laps)+1
            if n<=self.cfg['laps'] and s>=self.t.L*n and self.prev[i]<self.t.L*n:
                when=t-DT+DT*(n*self.t.L-self.prev[i])/(s-self.prev[i])
                d.laps.append(when)
                if n==self.cfg['laps']:
                    d.finish=when
                    alpha=(n*self.t.L-self.prev[i])/(s-self.prev[i])
                    last=self.last_rows[i] if self.last_rows else r
                    d.finishWh=last[29]+alpha*(r[29]-last[29])
                    d.finishSoc=last[22]+alpha*(r[22]-last[22])
            self.prev[i]=s
        order=sorted(range(8),key=lambda i:(cars[i].finish or 1e10,-rows[i][2]))
        for key,old in self.ahead.items():
            i,j=key;winner=i if order.index(i)<order.index(j) else j
            if winner==old:self.pending.pop(key,None);continue
            since=self.pending.setdefault(key,t)
            if (abs(rows[winner][2]-rows[old][2])>1.8 and t-since>=.4) or cars[winner].finish is not None:
                cars[winner].pass_count+=1;self.ahead[key]=winner;self.pending.pop(key,None)
                self.evs.append(dict(time_s=t,car=cars[winner].no,other=cars[old].no,position=order.index(winner)+1,context='pit' if rows[winner][31] or rows[old][31] else 'track'))
        self.done=all(d.finish is not None for d in cars) or k>=self.stop+1
        if (k-1)%self.every==0 or self.done:
            for row in rows:self.writer.writerow(saved(row))
            self.frames+=1;self.end=t
            if self.frames%50==0:self.file.flush();self.planfile.flush()
        self.last_rows=rows
    def tick(self,k,states):
        assert self.iter==k and len(states)==8 and all(len(v)==6 and all(math.isfinite(x) for x in v) for v in states),'Invalid simulator packet'
        begin=time.perf_counter()
        self.iter+=1
        self.observe(k,states)
        if self.done:return self.held
        now=k*DT;cars=self.cars;L=self.t.L
        for i,d in enumerate(cars):
            q=apply_force(states[i],self.held[i],self.a['mass'],self.a['iz']) if k else states[i][:]
            if self.hybrid and d is self.ai:q=self.external_pose
            self.pred[i]=q
            place(d.car,d.origin,q);d.position();d.strategy(now)
            d.proximity=100.;d.car.impact=(0.,0.,0.)
        for i,d in enumerate(cars):
            for j in range(i+1,8):
                b=cars[j]
                if hypot(b.car.x-d.car.x,b.car.y-d.car.y)>18:continue
                gap=sat(d.car,b.car)
                d.proximity=min(d.proximity,gap);b.proximity=min(b.proximity,gap)
                if gap<self.worst:self.worst=gap;self.at=[now,d.no,b.no]
                if gap<=0:
                    self.count+=1;impact(d.car,b.car,self.cfg['contact'])
        def traffic(p):return [(delta(q.s,p.s,L),q) for q in cars if q!=p]
        for p in sorted(cars,key=lambda q:-q.s):p.plan4(now,traffic(p))
        for d in cars:d.drive4(now,traffic(d))
        if len(self.ai.plans)>self.np:
            self.pw.writerow(saved(self.ai.plans[-1].values()));self.np+=1
        self.cached=[]
        for i,d in enumerate(cars):
            if k==0:
                d.car.P.tick(0,0,0,0,0)
            r=snapshot(d,now,self.held[i]);self.cached.append(r)
            assert len(r)==len(KEYS)
            self.mxAir=max(self.mxAir,r[33]);self.emergencies+=d.avoid
            self.worn=max(self.worn,max(d.car.wear));self.hot=max(self.hot,max(d.car.temps))
        if k<self.stop:
            self.held=[[0.]*13 if self.hybrid and d is self.ai else d.force(self.sub,self.dt) for d in cars]
        else:
            self.held=[[0.]*13 for d in cars]
        self.tick_ms.append((time.perf_counter()-begin)*1e3)
        return self.held
    def close(self,status='stopped'):
        if self.dead:return
        self.dead=True;self.file.close();self.planfile.close()
        a=self.ai;order=sorted(self.cars,key=lambda p:(p.finish or 1e8,-p.s))
        latency=sorted(self.tick_ms) or [0.]
        perf=dict(steps=len(self.tick_ms),wall_s=time.perf_counter()-self.started,
                  mean_ms=sum(latency)/len(latency),p95_ms=latency[math.ceil(.95*len(latency))-1],
                  max_ms=latency[-1],over_20ms=sum(t>20 for t in latency),
                  scope='Python controller and tyre computation. Excludes pipe wait and external solver.')
        info=dict(method=self.source,scenario=self.mode,status=status,condition=self.cfg['condition'],timing=perf,frames=self.frames,duration_s=self.end,
          sample_s=self.every*DT,dt_s=self.dt,step_m=STEP,lanes_m=LANES,points=self.t.N,length_m=self.t.L,laps=self.cfg['laps'],
          contact_samples=self.count,min_sat_m=self.worst,closest=self.at,min_center_margin_m=min(d.minmargin for d in self.cars),
          residual=dict(zip(('x_m','y_m','yaw_rad','vx_mps','vy_mps','yaw_rate_radps'),self.residual)),
          maxSensorPredictionDifference=self.err,maxDragReduction_pct=self.mxAir,maxTyre_C=self.hot,maxWear=self.worn,
          avoidanceSamples=self.emergencies,drivers=self.profiles,planner=a.no,plans=len(a.plans),fallbacks=a.fallbacks,
          audit_dijkstra=a.dijkstra,audit_expanded=a.dijkstraNodes,events=self.evs,all_finished=all(d.finish is not None for d in self.cars),
          results=[dict(no=d.no,finish_s=d.finish,lap_crossings=d.laps,net_Wh=getattr(d,'finishWh',self.last_rows[d.i][29] if self.last_rows else d.car.P.wh),
            changes=d.swaps,passes=d.pass_count,track_passes=sum(e['car']==d.no and e['context']=='track' for e in self.evs),
            pit_passes=sum(e['car']==d.no and e['context']=='pit' for e in self.evs),peak_kmh=d.car.peaks['peak_speed_kmh'],front_Nm=d.car.peaks['front_drive_Nm'],
            wheel_unload=dict(zip(CORNERS,[dict(count=n,longest_ms=round(longest*self.dt*1000,6),first_s=first) for n,longest,first in zip(d.car.count_zero,d.car.longest,d.car.first_zero)])) if not (self.hybrid and d is self.ai) else None,
            ttc_s=d.ttc if d.ttc<999 else None,peaks=d.car.peaks,peak_time_s=d.car.when,accel_requested=d.car.accel_requested,
            rear_error_Nm=d.car.peaks['rear_mismatch_Nm'],soc_end=getattr(d,'finishSoc',self.last_rows[d.i][22] if self.last_rows else d.car.P.soc),stops=d.done_stops) for d in order])
        (self.out/'pit.json').write_text(json.dumps({p.no:dict(reasons=p.reasons,box_m=p.box,events=p.pitlog) for p in self.cars},indent=2))
        (self.out/'race.json').write_text(json.dumps(info,indent=2,allow_nan=False))
        return info

def reference(sess,trace=None,verbose=True):
    state=[[0.]*6 for _ in range(8)];delay=state
    while not sess.done:
        k=sess.iter
        f=sess.tick(k,delay)
        if trace:trace(k,delay,f)
        if verbose and not k%500:
            print('%.1f'%(k*DT),[(p.no,round(p.s),round(p.lat,1),round(p.car.u,1),p.pit) for p in sess.cars],round(sess.worst,3),round(min(d.minmargin for d in sess.cars),2),flush=True)
        delay,state=state,[apply_force(q,y,sess.a['mass'],sess.a['iz']) for q,y in zip(state,f)]
    return sess.close('finished' if all(d.finish for d in sess.cars) else 'time_limit')
def pipe(sess):
    feedback=(sess.out/'controller.csv').open('x',newline='')
    fb=csv.writer(feedback)
    print('READY 6 48 104',flush=True)
    for line in sys.stdin:
        if line.strip()=='END':break
        vals=[float(x) for x in line.split()];k=int(vals.pop(0))
        assert len(vals)==48
        fb.writerow([round(k*DT,8),*vals])
        force=sess.tick(k,[vals[j:j+6] for j in range(0,48,6)])
        packet=[k,int(sess.done),*(v for f in force for v in f)]
        if (k%5==0 or sess.done) and sess.last_rows:
            packet.extend(float(v) for row in sess.last_rows for v in row[:61])
            pl=sess.ai.plans[-1] if sess.ai.plans else None
            packet.extend([pl['s_m'],pl['expanded'],int(pl['status']=='path'),*[pl['lane'+str(i)] for i in range(7)]] if pl else [0.]*10)
        print(' '.join(format(n,'.17g') for n in packet),flush=True)
        if sess.done:break
    feedback.close()
    sess.close('finished' if all(d.finish for d in sess.cars) else ('time_limit' if sess.done else 'stopped'))
    if sess.frames>1:
        from validate6 import write
        write(sess.out)
    print('CLOSED',flush=True)
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('action',choices=['prepare','pipe','run']);ap.add_argument('out',type=Path)
    ap.add_argument('mode',choices=['RACE','START','PIT','LAP','WET','ATTACK','REACTIVE','DUEL']);ap.add_argument('--seconds',type=float)
    ap.add_argument('--source',default='Simscape Multibody')
    a=ap.parse_args()
    if a.action=='prepare':
        t=Circuit();c,data=config();params,drivers=args_for(a.mode)
        pose=setup(a.mode,c,t,drivers);pose.update(settings=params,channels=KEYS)
        a.out.write_text(json.dumps(pose,indent=2))
        return
    m=Session(a.out,a.mode,a.source if a.action=='pipe' else 'Numerical reference | Python',a.seconds)
    try:
        if a.action=='pipe':pipe(m)
        else:
            r=reference(m)
            print(json.dumps(r['results'],indent=1),flush=True)
            from validate6 import write
            if not write(a.out)['passed']:raise SystemExit('Validation failed. Inspect checks.json')
            if a.mode in ['RACE','LAP'] and not r['all_finished']:raise SystemExit('Incomplete run')
    finally:
        if not m.dead:m.close('interrupted')
if __name__=='__main__':main()
