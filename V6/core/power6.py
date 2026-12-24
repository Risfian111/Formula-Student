"""Single shaft screening model. All electrical lookups come from MotorL2/Battery."""
from math import exp,pi,sqrt
from bisect import bisect_right
from source import clamp

def span(xs,x):
    i=clamp(bisect_right(xs,x)-1,0,len(xs)-2)
    return i,clamp((x-xs[i])/(xs[i+1]-xs[i]),0,1)
def interp(xs,ys,x):
    i,u=span(xs,x);return (1-u)*ys[i]+u*ys[i+1]
def grid(xs,ys,z,x,y):
    i,u=span(xs,x);j,v=span(ys,y)
    return (1-u)*((1-v)*z[i][j]+v*z[i][j+1])+u*((1-v)*z[i+1][j]+v*z[i+1][j+1])
class Drive:
    def __init__(self,c,d):
        self.c=c;self.d=d;self.b=c['battery'];self.m=c['motor']
        self.tm=d['MotorL2.ThermalLoss.Tinit']-273.15
        self.tb=self.b['ambient_C'];self.soc=self.b['initial_soc'];self.rc=0
        self.wh=self.returned=self.discharge=self.current=0
        self.engaged=0
    def tick(self,wL,wR,throttle,brake,dt):
        m,b,d=self.m,self.b,self.d
        w=m['gear']*.5*(wL+wR);rpm=abs(w)*30/pi
        z=self.soc;T=self.tb+273.15
        v0=grid(d['Battery.vNoLoad.SOC'],d['Battery.vNoLoad.T'],d['Battery.vNoLoad.V0'],z,T)
        r=grid(d['Battery.rTerminal.SOC'],d['Battery.rTerminal.T'],d['Battery.rTerminal.R0'],z,T)
        ah=interp(d['Battery.AhTable.T'],d['Battery.AhTable.Ah'],T)
        oc=v0-self.rc
        limits=d['MotorL2.TorqueSpd.w']
        peak=interp(limits,d['MotorL2.TorqueSpd.trq'],rpm) if rpm<=limits[-1] else 0.
        thermal=min(clamp((110-self.tm)/15,0,1),clamp((60-self.tb)/10,0,1))
        request=peak*clamp(throttle,0,1) if z>b['min_soc'] else 0.
        if brake>0:
            request=-min(peak,brake*m['regen_Nm'])*clamp((w-6)/30,0,1) if z<b['max_soc'] else 0.
        self.request=request
        trq=request*thermal
        wx=d['MotorL2.LossTable.w'];tx=d['MotorL2.LossTable.trq']
        a=grid(wx,tx,d['MotorL2.LossTable.efficiency'],rpm,abs(trq))
        h=grid(wx,tx,d['MotorL2.ThermalLoss.efficiency'],rpm,abs(trq))
        s=clamp((self.tm-d['MotorL2.ThermalLoss.T1'])/(d['MotorL2.ThermalLoss.T2']-d['MotorL2.ThermalLoss.T1']),0,1)
        eff=((1-s)*a+s*h)/100
        mech=trq*w
        ask=mech/eff if mech>=0 else mech*eff
        cap=min(b['limit_A'],oc/(2*r))
        low=-b['charge_A'] if z<b['max_soc'] else 0
        p=clamp(ask,low*(oc-low*r),cap*(oc-cap*r))
        if abs(ask)>1e-9:trq*=p/ask
        self.current=I=2*p/(oc+sqrt(max(0,oc**2-4*r*p)))
        self.volt=oc-r*I;self.v0=v0;self.p=p;self.eff=eff
        self.motor=trq;self.rpm=rpm
        self.soc-=dt*I/(3600*ah)
        self.wh+=dt*p/3600;self.returned+=dt*max(0,-p)/3600;self.discharge+=dt*max(0,p)/3600
        self.tb+=dt*(r*I**2+self.rc**2/b['R1_ohm']-b['cooling_W_K']*(self.tb-b['ambient_C']))/b['heat_capacity_J_K']
        decay=exp(-dt/(b['R1_ohm']*b['C1_F']))
        self.rc=self.rc*decay+b['R1_ohm']*I*(1-decay)
        self.tm+=dt*(max(0,p-trq*w)-m['cooling_W_K']*(self.tm-b['ambient_C']))/d['MotorL2.ThermalLoss.mThermal']
        per=trq*m['gear']*.5*(m['gear_eff'] if trq*w>=0 else 1/m['gear_eff'])
        return [0.,0.,per,per]
