"""Periodic C1 interpolation in metres. Same reference for driving, projection and mesh."""
import math,csv
from source import ROOT,clamp
from bisect import bisect_right
from math import hypot,atan2,cos,sin,sqrt
class Circuit:
    def __init__(self):
        with (ROOT/'race/centerline.csv').open() as f:
            pts=[(float(p['x_m']),float(p['y_m'])) for p in csv.DictReader(f)]
        src=pts+[pts[0]]
        def distances(ps):
            r=[0.]
            for a,b in zip(ps,ps[1:]):r.append(r[-1]+math.dist(a,b))
            return r
        arc=distances(src);fine=[]
        for i,p in enumerate(pts):
            u=pts[i-1];q=src[i+1];v=pts[(i+2)%len(pts)]
            d=math.dist(p,q);a=d/(d+math.dist(p,u));b=d/(d+math.dist(q,v))
            count=max(4,round(d*6))
            for j in range(count):
                t=j/count;m=t*t*(3-2*t)
                fine.append(tuple(p[k]*(1-m)+q[k]*m+a*(q[k]-u[k])*t*(1-t)**2-b*(v[k]-p[k])*t*t*(1-t) for k in (0,1)))
        fine.append(pts[0]);arc=distances(fine)
        self.L=arc[-1];self.N=n=round(self.L*2);self.ds=self.L/n;xy=[]
        for j in range(n):
            s=j*self.ds;i=bisect_right(arc,s)-1;t=(s-arc[i])/(arc[i+1]-arc[i])
            xy.append(tuple(a+t*(b-a) for a,b in zip(fine[i],fine[i+1])))
        self.xy=xy
        yaw=[atan2(xy[(j+1)%n][1]-xy[j-1][1],xy[(j+1)%n][0]-xy[j-1][0]) for j in range(n)]
        self.curv=[];self.vec=[]
        for j,o in enumerate(yaw):
            # Eight-metre moving chord reduces sensitivity to small point noise.
            da=yaw[(j+8)%n]-yaw[j-8]
            k=atan2(sin(da),cos(da))/(16*self.ds)
            self.curv.append(k);self.vec.append((cos(o),sin(o)))
        self.width=[]
        for j in range(n):
            s=j*self.ds
            bend=min(1,max(abs(self.curv[(j+i)%n]) for i in range(-44,45,8))/.035)
            start=clamp((245-min(s,self.L-s))/85,0,1)
            self.width.append(6.5+max(start*1.15,.88*bend))
    def at(self,s,lateral=0):
        r=s/self.ds;i=math.floor(r);t=r-i;i%=self.N;j=(i+1)%self.N
        x,y=self.xy[i];a,b=self.xy[j];c,d=self.vec[i];u,v=self.vec[j]
        c+=(u-c)*t;d+=(v-d)*t
        return x+t*(a-x)-lateral*d,y+t*(b-y)+lateral*c,atan2(d,c)
    def idx(self,s):return round(s/self.ds)%self.N
    def locate(self,x,y,old):
        # Interval projection around previous progress, keeping unwrapped lap position.
        f=old
        for _ in range(3):
            j=round(f/self.ds);i=j%self.N
            dx=x-self.xy[i][0];dy=y-self.xy[i][1];a,b=self.vec[i]
            f=j*self.ds+dx*a+dy*b
        return f,dy*a-dx*b
    def speed_plan(self,driver):
        n=self.N;d=self.ds
        v=[min(driver['limit'],sqrt(max(3.,.78*driver['ay'])*max(5,1/max(.0001,abs(k))-4.15))) for k in self.curv]
        # Limit lateral jerk near quick reversals, including entry and recovery.
        # d(a_y)/dt roughly equals v^3 times dk/ds at constant speed.
        jerk=4.75+driver['attack']
        for j in range(n):
            dk=abs(self.curv[(j+12)%n]-self.curv[j-12])/(24*d)
            v[j]=min(v[j],(jerk/max(1.e-8,dk))**(1/3))
        v=[min(v[(j+k)%n] for k in (-24,-16,-8,0,8)) for j in range(n)]
        for i in range(n*2-1,-1,-1):
            k=i%n
            v[k]=min(v[k],sqrt(v[(k+1)%n]**2+1.52*d*driver['braking']))
        return v
