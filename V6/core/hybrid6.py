"""Experimental sm_car bridge. The 35-column FS01 vector is measured at 50 Hz.
The seven opponents use the numerical plant. No impact is applied to sm_car.
"""
import sys,math,csv,json
from pathlib import Path
from math import cos,sin,atan2,degrees,pi
from race6 import Session,apply_force,interp,DT
class Bridge:
    def __init__(self,out):
        self.s=s=Session(out,'HYBRID','Experimental sm_car + 7 numerical opponents')
        self.d=d=s.ai;self.c=c=d.car;self.i=d.i;s.hybrid=True
        self.prev=None;self.state=[[0.]*6 for p in s.cars];self.delay=self.state;self.wh=self.regen=0.
        self.file=(out/'sm_car_log.csv').open('x',newline='')
        self.commands=(out/'commands.csv').open('x',newline='')
        self.cw=csv.writer(self.commands);self.cw.writerow(['time_s','handwheel_rad','throttle','brake'])
        self.writer=csv.writer(self.file)
        self.writer.writerow(('time_s x_m y_m z_m roll_rad pitch_rad yaw_rad n_FL_raw n_FR_raw n_RL_raw n_RR_raw camber_FL_raw camber_FR_raw camber_RL_raw camber_RR_raw shaft_FL_Nm shaft_FR_Nm shaft_RL_Nm shaft_RR_Nm motor_Nm pack_V pack_A soc_pct vx_mps vy_mps aToe_FL_deg aToe_FR_deg aToe_RL_deg aToe_RR_deg aCamber_FL_deg aCamber_FR_deg aCamber_RL_deg aCamber_RR_deg handwheel_rad throttle brake soc speed_kmh yaw_rate_dps').split())
        (out/'hybrid_scope.json').write_text(json.dumps(dict(car=d.no,source='FS01 vector sampled at 20 ms. Other vehicles use 2 ms substeps.',
            unavailable='Zero placeholders for hero only in grid.csv: aero, wrench, tire temperature, wear, travel, grip, braking torque, requested torque, motor and pack temperatures, road height, rack and normal loads. Use sm_car_log.csv for measurements.',
            contact='Opponents react. Contact wrench not applied to sm_car.',sensors='Predictor residual checks exclude the external car.'),indent=2))
    def step(self,k,z):
        s=self.s;i=self.i;d=self.d;c=self.c
        if len(z)!=35 or not all(map(math.isfinite,z)):raise ValueError('Invalid 35-channel packet')
        if not 0<z[21]<=100.01 or z[19]<=0:raise ValueError('Unexpected raw pack range in FS01 bus')
        if not self.prev:
            self.base_z=z[2];self.yaw=z[5];rate=0.
            # Set the lap index from the track position, without changing the measured pose.
            near=min(range(s.t.N),key=lambda j:(s.t.xy[j][0]-z[0])**2+(s.t.xy[j][1]-z[1])**2)
            d.s=near*s.t.ds
            if d.s>s.t.L*.5:d.s-=s.t.L
            d.start=d.s-80.;s.prev[i]=d.s;d.lane=d.target=1
            if abs(d.s)>220:raise ValueError('Unexpected initial position. Check CRG Hockenheim F alignment.')
        else:
            diff=z[5]-self.prev[5];da=atan2(sin(diff),cos(diff));self.yaw+=da;rate=da/DT
            p=.5*(z[19]*z[20]+self.prev[19]*self.prev[20]);self.wh+=p*DT/3600;self.regen+=max(0.,-p)*DT/3600
        speed=math.hypot(z[22],z[23]);soc=z[21]/100
        self.writer.writerow([round(k*DT,5),*z,soc,3.6*speed,degrees(rate)])
        self.prev=z;front=max(map(abs,z[14:16]));rl,rr=z[16:18]
        c.accel_requested |= z[33]>.03
        for key,v in [('front_drive_Nm',front),('rear_mismatch_Nm',abs(rl-rr)),('peak_rear_Nm',max(abs(rl),abs(rr))),('peak_forward_Nm',min(rl,rr))]:
            if v>c.peaks[key]:c.peaks[key]=v;c.when[key]=round(k*DT,5)
        c.peaks['peak_speed_kmh']=max(c.peaks['peak_speed_kmh'],3.6*speed);c.P.soc=soc;c.P.wh=self.wh
        # Velocities on World.vx/vy are converted to speed. Heading gives the tangent approximation.
        q=[z[0]-d.origin[0],z[1]-d.origin[1],self.yaw-d.origin[2],speed*cos(self.yaw),speed*sin(self.yaw),rate]
        s.external_pose=q
        f=s.tick(k,self.delay)
        if s.done:
            self.cw.writerow([round(k*DT,5),0.,0.,0.])
            return [0.,0.,0.]
        r=s.cached[i]
        r[12:17]=[z[2]-self.base_z,degrees(self.yaw),degrees(z[4]),degrees(z[3]),3.6*speed]
        r[17:25]=[z[33],z[34],z[18],z[19],z[20],soc,-z[24],z[25]]
        r[25:30]=[*[v*30/pi for v in z[6:10]],self.wh]
        r[33:35]=[0.]*2;r[37:55]=[0.]*18;r[55:63]=[front,rl,rr,0.,0.,self.regen,*z[14:16]]
        r[63:69]=[0.]*6;r[69]=degrees(rate);r[70]=0.;r[72:]=[0.]*9
        self.delay=self.state;self.state=[apply_force(a,b,s.a['mass'],s.a['iz']) for a,b in zip(self.state,f)]
        # k+1 observes k. Only the seven integrated competitors use delayed plant states.
        self.delay[i]=q
        gas,brake,delta=d.control;hand=interp(c.ang,c.ar,delta)*.001/c.g['pinion_radius_m']
        self.cw.writerow([round(k*DT,5),hand,gas,brake])
        return [hand,gas,brake]
    def close(self):
        self.file.close();self.commands.close()
        for name in list(self.c.peaks):
            if name not in self.c.when and name!='peak_speed_kmh':self.c.peaks[name]=None
        return self.s.close('time_limit' if self.s.done else 'stopped')
def main(out):
    b=Bridge(out)
    try:
        print('READY 6 HYBRID 35 3',flush=True)
        for line in sys.stdin:
            if line.strip()=='END':break
            x=list(map(float,line.split()));k=int(x[0]);y=b.step(k,x[1:])
            packet=[k,*y]
            if (k%5==0 or b.s.done) and b.s.last_rows:
                packet.extend(float(u) for row in b.s.last_rows for u in row[:61])
                p=b.s.ai.plans[-1] if b.s.ai.plans else None
                packet.extend([p['s_m'],p['expanded'],int(p['status']=='path'),*[p['lane'+str(i)] for i in range(7)]] if p else [0.]*10)
            print(' '.join(format(v,'.17g') for v in packet),flush=True)
            if b.s.done:break
    finally:b.close()
    print('CLOSED',flush=True)
if __name__=='__main__':main(Path(sys.argv[1]))
