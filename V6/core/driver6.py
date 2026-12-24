"""Driver profiles and geometry for eight FS01 vehicles."""
import argparse, json, math, time
from pathlib import Path
from datetime import datetime
from math import cos,sin,sqrt,atan,hypot
from source import ROOT,config,write_csv,clamp
from circuit import Circuit
from path6 import search,cubic,STEP,LANES,HORIZON
from geometry import sweep
from dynamics import Car
DT=.02
def delta(a,b,L):return (a-b+.5*L)%L-.5*L
def sat(a,b):
    # Separating-axis test on the FS01 engineering envelopes.
    best=-1e9
    for p,q in ((a,b),(b,a)):
        x=q.x-p.x;y=q.y-p.y;c=cos(p.yaw);s=sin(p.yaw)
        u=abs(cos(p.yaw-q.yaw));v=abs(sin(p.yaw-q.yaw))
        best=max(best,abs(x*c+y*s)-a.half_length*(1+u)-a.half_width*v,abs(y*c-x*s)-a.half_width*(1+u)-a.half_length*v)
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
        self.decision=now+(self.cfg['ego']['sample_s'] if self.ai else .6)
        t=self.t;v=self.car.u;j=self.lane
        active=self.ai and self.cfg['ego']['policy']=='astar'
        if active:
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
            if active:self.plans[-1].update(command=j,status='corner')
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
