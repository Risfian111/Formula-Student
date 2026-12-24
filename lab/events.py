"""Scripted bench inputs and geometric path follower. No official scoring."""
from math import pi,sin,cos,atan2,atan,hypot,radians,ceil
from dynamics import Car
from source import clamp
from bisect import bisect_left
EVENTS=('accel','brake','coast','step','bump','split','slalom','skidpad','autocross')
class Track:
    def __init__(self,kind,R):
        self.p=[];self.n=0;self.err=0.;self.cross=[];self.timed=[]
        def push(x,y,v):
            self.p.append((x,y,v))
        if kind=='skidpad':
            for k in range(50):push(k/5,0,7)
            for sign in [-1,1]:
                for k in range(576):
                    a=k*2*pi/288;push(10+R*sin(a),sign*R*(1-cos(a)),7.6)
            for k in range(51):push(10+k/5,0,7)
            self.timed=[50,338,626,914,1202]
        elif kind=='slalom':
            for k in range(501):
                x=k*.2
                y=1.05*sin((x-10)*pi/11)*min(1,max(0,(x-10)/10),max(0,(90-x)/10))
                push(x,y,8.0)
        elif kind=='autocross':
            # Locally generated training circuit. Two hairpins and an S bend.
            for k in range(301):
                x=k*.2;push(x,1.55*sin(4*pi*x/60)*sin(pi*x/60)**2,9+2.8*sin(pi*x/60)**2)
            for k in range(1,190):
                a=k*pi/189;push(60+12*sin(a),12-12*cos(a),8.7)
            for k in range(301):
                x=60-.2*k;push(x,24,8.7+7.5*sin(pi*x/60)**2)
            for k in range(1,190):
                a=k*pi/189;push(-12*sin(a),12+12*cos(a),8.7)
        else:raise ValueError(kind)
    def follow(self,car):
        n=self.n;last=len(self.p)-1
        # Forward-only local search avoids jumping to another lap at the crossover.
        self.n=min(range(n,min(last,n+12)+1),key=lambda i:(self.p[i][0]-car.x)**2+(self.p[i][1]-car.y)**2)
        x,y,v=self.p[self.n];self.err=hypot(x-car.x,y-car.y)
        if len(self.cross)<len(self.timed) and self.n>=self.timed[len(self.cross)]:self.cross.append(car.t)
        look=max(2.5,min(5.2,.38*car.u))
        j=min(last,self.n+round(look/.20))
        tx,ty,_=self.p[j]
        b=car.L-car.g['cg_from_front_m']
        dx=tx-car.x+b*cos(car.yaw);dy=ty-car.y+b*sin(car.yaw)
        lateral=dy*cos(car.yaw)-dx*sin(car.yaw)
        delta=atan(2*car.L*lateral/max(.5,dx*dx+dy*dy))
        return v,delta,self.n>=last-1

def simulate(c,d,angles,case,step=None,keep=True):
    dt=step or c['screen']['dt_s'];interval=round(1/(c['screen']['logging_Hz']*dt))
    if interval<1:raise ValueError('Insufficient integration rate for telemetry')
    secs=dict(accel=12,brake=8,coast=12,step=6,bump=4,split=5,skidpad=55,autocross=42,slalom=25,static=1)
    init={'brake':60/3.6,'coast':60/3.6,'step':10.,'bump':8.,'skidpad':5.,'slalom':5.,'autocross':5.}
    car=Car(c,d,angles,init.get(case,0.))
    track=Track(case,c['gates']['target_skid_radius_m']) if case in ('slalom','skidpad','autocross') else None
    rows=[];end=False;err=0.;err2=0.;duration=secs[case];ix=0
    if case=='static':duration=1
    for i in range(round(duration/dt)):
        t=i*dt;th=br=steer=0.;road=grip=None
        if track:
            vref,steer,end=track.follow(car)
            a=.045+.5*(vref-car.u)
            th=clamp(a,0,1);br=clamp(-a*.52,0,.8)
            err=max(err,track.err);err2+=track.err**2
        elif case in ('accel','split'):
            th=min(1,t/.16)
            if case=='split':grip=[1.,1.,.48,1.]
        elif case=='brake':br=.87*min(1,t/.16)
        elif case=='step':th=.074;steer=radians(3.5)*clamp((t-1)*10,0,1)*clamp((4.1-t)*10,0,1)
        elif case=='bump':
            road=[.014*sin(pi*clamp((car.x+xx-8)/1.3,0,1))**2 if k%2==0 else 0. for k,xx in enumerate(car.xx)]
        elif case not in ('static','coast'):raise ValueError(case)
        oldx=car.x
        row=car.step(dt,th,br,steer,road,grip,keep and (i%interval==0 or end))
        if row:
            if track:
                x,y,_=track.p[track.n];row.update(target_x_m=x,target_y_m=y,track_error_m=track.err)
            rows.append(row)
        ix=i+1
        if case=='accel' and car.x>=75:end=True;break
        if case=='brake' and car.u<=.1:end=True;break
        if track and end:break
    stop=car.t
    if case=='accel' and end:stop-=dt*(car.x-75)/(car.x-oldx)
    peak=car.peaks;B=c['battery']
    checks={'no_front_drive':peak['front_drive_Nm']<1e-9,'equal_rear_torque':peak['rear_mismatch_Nm']<1e-9,
            'ellipse':peak['max_util']<=1+1e-9,'pack_balance':peak['energy_error_W']<1e-6,
            'battery_limits':peak['peak_discharge_A']<=B['limit_A']+1e-5 and peak['peak_charge_A']<=B['charge_A']+1e-5
                and B['min_soc']<=car.P.soc<=B['max_soc'],
            'reached_end':end if track or case in ('accel','brake') else ix==round(duration/dt)}
    if case in ('accel','split'):checks['drive_engaged']=peak['peak_rear_Nm']>5
    if case=='brake':checks['regen']=car.P.returned>0
    if case=='accel':checks['straight']=abs(car.y)<.02
    if track:checks['centerline']=err<=c['gates']['path_halfwidth_m']
    if case=='skidpad':checks['sequence']=len(track.cross)==5
    info=dict(case=case,seconds=stop,distance_m=75 if case=='accel' and end else car.path,
              final_speed_kmh=car.u*3.6,final_soc=car.P.soc,net_Wh=car.P.wh,regen_Wh=car.P.returned,
              max_track_error_m=err,rms_track_error_m=(err2/ix)**.5,**peak)
    if case=='skidpad' and len(track.cross)==5:
        info['right_s']=track.cross[2]-track.cross[1];info['left_s']=track.cross[4]-track.cross[3]
    info['checks']=checks;info['screen_ok']=all(checks.values())
    info['flags']=[]
    if peak['peak_jounce_mm']>c['geometry']['bump_mm'] or peak['peak_rebound_mm']>c['geometry']['rebound_mm']:info['flags'].append('soft stop')
    if peak['min_contact_N']<=0:info['flags'].append('wheel lift')
    if peak['peak_motor_C']>95:info['flags'].append('thermal derate')
    return info,rows
