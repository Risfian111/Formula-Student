"""Small-angle sprung body + four vertical wheel masses + wheel spin.
V6 tyre, suspension and power substeps between measured planar states.
"""
from math import cos,sin,pi,atan,atan2,sqrt,exp,hypot,degrees,radians,tanh,isfinite
from power6 import Drive,interp
from source import clamp

CORNERS=('FL','FR','RL','RR')
def contact(t,vx,vy,omega,R,Fz,mu):
    # Reduced MF longitudinal / lateral curves with a combined friction ellipse.
    # Low speed regularisation avoids the singularity at launch.
    v=max(abs(vx),3.0)
    k=clamp((R*omega-vx)/v,-1.5,1.5);a=atan2(vy,v)
    if Fz<=0:return 0.,0.,k,a,0.
    n=t['FNOMIN'];df=(Fz-n)/n
    dx=mu*max(.1,t['PDX1']+df*t['PDX2'])*Fz
    dy=mu*max(.1,t['PDY1']+df*t['PDY2'])*Fz
    Kx=Fz*(t['PKX1']+t['PKX2']*df)*exp(t['PKX3']*df)
    Ky=t['PKY1']*n*sin(2*atan(Fz/(t['PKY2']*n)))
    def mf(z,C,D,K,E):
        q=K*z/(C*D)
        return D*sin(C*atan(q-min(1,E)*(q-atan(q))))
    fx=mf(k,t['PCX1'],dx,Kx,t['PEX1']+df*t['PEX2'])
    fy=mf(a,t['PCY1'],dy,Ky,t['PEY1']+df*t['PEY2'])
    g=hypot(fx/dx,fy/dy);fac=max(1.,g)
    return fx/fac,fy/fac,k,a,g/fac

class CoupledCar:
    def __init__(self,c,d,angles,speed=0):
        self.c=c;self.d=d;self.g=g=c['geometry'];self.s=c['screen']
        self.P=Drive(c,d);self.mass=m=self.s['total_kg'];self.mu=self.s['unsprung_kg_each']
        self.ms=m-4*self.mu;self.R=g['tire_radius_m'];self.L=g['wheelbase_m']
        a=g['cg_from_front_m'];b=self.L-a
        self.xx=[a,a,-b,-b];F,B=g['track_m'];self.yy=[F/2,-F/2,B/2,-B/2]
        self.airdrag=self.airload=1.
        self.impact=(0.,0.,0.)
        self.temps=[52.]*4; self.wear=[0.]*4; self.spin=[0.]*4
        self.static=[m*9.80665*x/(2*self.L) for x in [b,b,a,a]]
        self.u=speed;self.v=self.yaw=self.r=self.x=self.y=self.path=0.
        self.z=self.roll=self.pitch=self.w=self.p=self.q=0.
        self.wheel=[speed/self.R]*4;self.zu=[0.]*4;self.wu=[0.]*4;self.oldk=[0.]*4
        self.ar=[a['rack_mm'] for a in angles];self.left=[radians(a['FL_deg']) for a in angles]
        self.right=[radians(a['FR_deg']) for a in angles]
        self.ang=[radians(a['mean_deg']) for a in angles]
        self.rack=0.;self.tc=1.;self.t=0.;self.oldroad=[0.]*4
        self.zero_steps=[0]*4;self.longest=[0]*4;self.count_zero=[0]*4;self.first_zero=[None]*4
        self.drive=[0.]*4;self.brakes=[0.]*4;self.road=[0.]*4;self.request=0.;self.accel_requested=False
        self.when={k:0. for k in ('front_drive_Nm','rear_mismatch_Nm','peak_rear_Nm','peak_forward_Nm')}
        self.peaks=dict(peak_forward_Nm=0.,front_drive_Nm=0.,rear_mismatch_Nm=0.,max_util=0.,peak_discharge_A=0.,peak_charge_A=0.,
            peak_jounce_mm=0.,peak_rebound_mm=0.,min_contact_N=1e10,peak_roll_deg=0.,peak_motor_C=self.P.tm,
            peak_speed_kmh=0.,peak_batt_C=self.P.tb,peak_power_kW=0.,max_ay_g=0.,peak_rear_Nm=0.,energy_error_W=0.)
    def step(self,dt,throttle,brake,delta,road=None,grip=None,log=False):
        s,c,g=self.s,self.c,self.g
        S=c['suspension'];A=c['aero'];P=self.P;R=self.R;m=self.mass
        grip=grip or [1.]*4;road=road or [0.]*4
        rack_ref=interp(self.ang,self.ar,delta)
        self.rack+=clamp((rack_ref-self.rack)*dt/.055,-90*dt,90*dt)
        st=[interp(self.ar,self.left,self.rack),interp(self.ar,self.right,self.rack),0,0]
        # Force balances are deviations from a level static equilibrium.
        j=[];loads=[];spring=[]
        for i,(x,y) in enumerate(zip(self.xx,self.yy)):
            k=i//2;mr2=S['motion_ratio_proxy'][k]**2
            dis=self.zu[i]-self.z-self.roll*y+self.pitch*x
            vel=self.wu[i]-self.w-self.p*y+self.q*x
            over=dis-clamp(dis,-g['rebound_mm']*.001,g['bump_mm']*.001)
            j.append(dis)
            spring.append(mr2*(S['spring_N_m'][k]*dis+S['damper_Ns_m'][k]*vel)+S['bumpstop_N_m']*over)
            fr=s['tire_k']*(road[i]-self.zu[i])+s['tire_c']*((road[i]-self.oldroad[i])/dt-self.wu[i])
            loads.append(max(0,self.static[i]+fr))
        for i in (0,2):
            ar=S['arb_N_m'][i//2]*(j[i]-j[i+1])
            spring[i]+=ar;spring[i+1]-=ar
        self.oldroad=road[:]
        slip=max(self.oldk[2:])
        self.tc=clamp(self.tc+dt*clamp((s['target_slip']-slip)*70,-18,3),0.06,1.) if throttle>0 else 1.
        regen=brake*clamp((min(self.oldk[2:])+.22)/.10,0,1)
        drive=P.tick(*self.wheel[2:],(0 if brake>0 else throttle*self.tc),regen,dt)
        self.drive=list(drive);self.road=list(road)
        self.request=P.request
        self.accel_requested |= throttle>.03 and brake<=0.
        if not all(map(isfinite,drive)):raise ArithmeticError("Non-finite wheel torque")
        # Requested braking includes any regen. No double counting.
        rear_total=brake*s['max_brake_Nm']*(1-s['front_brake_bias'])
        hyd=[brake*s['max_brake_Nm']*s['front_brake_bias']/2]*2+[max(0,rear_total/2+min(0,drive[2]))]*2
        pressure=[b*clamp((k+.25)/.13,.1,1.) for b,k in zip(hyd,self.oldk)]
        self.brakes=pressure[:]
        fx=fy=mz=0.;oldomega=self.wheel[:];tire=[]
        for i,(x,y) in enumerate(zip(self.xx,self.yy)):
            co,si=cos(st[i]),sin(st[i]);u=self.u-y*self.r;v=self.v+x*self.r
            vx=co*u+si*v;vy=co*v-si*u
            X,Y,k,alpha,util=contact(self.d['tir'],vx,vy,self.wheel[i],R,loads[i],grip[i])
            self.oldk[i]=k
            # Dissipative work at the contact patch and a fraction of rolling and brake heat.
            T=self.temps[i];tp=self.tp
            loss=abs(X*(self.wheel[i]*R-vx))+abs(Y*vy)
            rr=s['rolling']*loads[i]*abs(vx)
            watts=.72*loss+.84*rr+.06*abs(pressure[i]*self.wheel[i])
            self.temps[i]+=dt*(watts-(4.+.32*abs(vx))*(T-tp['ambient_C']))/tp['capacity_J_K']
            thermal=1.+max(0.,T-tp['optimum_C'])*.032
            self.wear[i]=min(1.,self.wear[i]+dt*thermal*(loss+.36*rr)/tp['wear_J'])
            self.spin[i]+=dt*self.wheel[i]
            tire.append((X,Y,k,alpha,util))
            X-=s['rolling']*loads[i]*tanh(vx/1.3)
            xb=co*X-si*Y;yb=si*X+co*Y
            fx+=xb;fy+=yb;mz+=x*yb-y*xb
            w=self.wheel[i]+dt*(drive[i]-tire[-1][0]*R)/s['wheel_kgm2']
            self.wheel[i]=w-clamp(w,-dt*pressure[i]/s['wheel_kgm2'],dt*pressure[i]/s['wheel_kgm2'])
            self.wu[i]+=dt*(loads[i]-self.static[i]-spring[i])/self.mu
            self.zu[i]+=dt*self.wu[i]
        dyn=.5*A['rho']*A['area_m2']*self.u**2
        down=-A['Cl']*dyn*self.airload;drag=A['Cd']*dyn*tanh(self.u)*self.airdrag
        axw,ayw,mm=self.impact
        c0=cos(self.yaw);s0=sin(self.yaw)
        fx+=axw*c0+ayw*s0; fy+=ayw*c0-axw*s0; mz+=mm
        self.wrench=((fx-drag)*c0-fy*s0,(fx-drag)*s0+fy*c0,mz)
        self.angles=st[:2]; self.travel=j;self.load=loads
        self.drag=drag;self.down=down
        ax=(fx-drag)/m;ay=fy/m;h=g['cg_height_m']
        ix,iy,iz=s['inertia_kgm2'];xp=self.xx[0]-(1-A['front_balance'])*self.L
        self.w+=dt*(sum(spring)-down)/self.ms
        self.p+=dt*(sum(f*y for f,y in zip(spring,self.yy))+fy*h)/ix
        self.q+=dt*(-sum(f*x for f,x in zip(spring,self.xx))-fx*h+down*xp)/iy
        self.roll+=dt*self.p;self.pitch+=dt*self.q;self.z+=dt*self.w
        du=ax+self.r*self.v;dv=ay-self.r*self.u
        self.r+=dt*mz/iz;self.u+=dt*du;self.v+=dt*dv
        self.yaw+=dt*self.r;self.path+=dt*hypot(self.u,self.v)
        self.x+=dt*(self.u*cos(self.yaw)-self.v*sin(self.yaw))
        self.y+=dt*(self.u*sin(self.yaw)+self.v*cos(self.yaw))
        self.t+=dt
        if not isfinite(self.u+self.yaw+self.z+P.soc) or max(abs(self.roll),abs(self.pitch))>.4:
            raise ArithmeticError('Small-angle model outside its operating envelope')
        p=self.peaks
        for key,val in zip(('front_drive_Nm','rear_mismatch_Nm','peak_rear_Nm','peak_forward_Nm'),
                           (max(abs(drive[0]),abs(drive[1])),abs(drive[2]-drive[3]),max(abs(drive[2]),abs(drive[3])),min(drive[2:]))):
            if val>p[key]:
                p[key]=val;self.when[key]=round(self.t-dt,8)
        p['peak_speed_kmh']=max(p['peak_speed_kmh'],self.u*3.6)
        p['peak_discharge_A']=max(p['peak_discharge_A'],P.current);p['peak_charge_A']=max(p['peak_charge_A'],-P.current)
        p['peak_power_kW']=max(p['peak_power_kW'],P.p*.001)
        p['peak_jounce_mm']=max(p['peak_jounce_mm'],1000*max(j));p['peak_rebound_mm']=max(p['peak_rebound_mm'],-1000*min(j))
        p['min_contact_N']=min(p['min_contact_N'],min(loads))
        if min(loads)<=0. or any(self.zero_steps):
            for i,load in enumerate(loads):
                if load<=0.:
                    self.count_zero[i]+=1;self.zero_steps[i]+=1;self.longest[i]=max(self.longest[i],self.zero_steps[i])
                    if self.first_zero[i] is None:self.first_zero[i]=round(self.t-dt,8)
                else:self.zero_steps[i]=0
        p['max_util']=max(p['max_util'],max(w[4] for w in tire))
        p['peak_roll_deg']=max(p['peak_roll_deg'],abs(degrees(self.roll)))
        p['max_ay_g']=max(p['max_ay_g'],abs(ay)/9.80665)
        p['peak_motor_C']=max(p['peak_motor_C'],P.tm);p['peak_batt_C']=max(p['peak_batt_C'],P.tb)
        p['energy_error_W']=max(p['energy_error_W'],abs(P.current*P.volt-P.p))
        if not log:return None
        row=dict(time_s=self.t,x_m=self.x,y_m=self.y,z_m=self.z,path_m=self.path,
          speed_kmh=self.u*3.6,vy_mps=self.v,ax_g=ax/9.80665,ay_g=ay/9.80665,
          roll_deg=degrees(self.roll),pitch_deg=degrees(self.pitch),yaw_deg=degrees(self.yaw),
          yaw_rate_dps=degrees(self.r),throttle=throttle,brake=brake,tc=self.tc,rack_mm=self.rack,
          FL_deg=degrees(st[0]),FR_deg=degrees(st[1]),motor_Nm=P.motor,motor_rpm=P.rpm,eff=P.eff,
          pack_V=P.volt,pack_A=P.current,power_kW=P.p/1000,net_Wh=P.wh,regen_Wh=P.returned,
          soc=P.soc,battery_C=P.tb,motor_C=P.tm,downforce_N=down,drag_N=drag)
        for i,key in enumerate(CORNERS):
            for name,val in zip(('drive_Nm','brake_Nm','rpm','Fz_N','travel_mm','Fx_N','Fy_N','slip','alpha_deg','util'),
                (drive[i],pressure[i],oldomega[i]*30/pi,loads[i],j[i]*1000,*tire[i][:3],degrees(tire[i][3]),tire[i][4])):
                row[key+'_'+name]=val
        return row
