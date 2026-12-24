"""Synthetic road inputs and a constrained, short-horizon longitudinal controller."""
from math import pi,sin,radians,tan,sqrt
def wetness(t,s,g,wet):
    if not wet:return 1.
    u=s%t.L
    strength=max(0.,min(1.,(u-g['wet_start_m'])/24.,(g['wet_end_m']-u)/24.))
    return 1.-(1.-g['wet_grip'])*strength
def surface(t,s,y,g,pit=False):
    # Effective elevation of the contact patch, relative to the centre of the road.
    # Smooth entries avoid a step at the timing line. Pit lane and race merge are flat.
    u=s%t.L; dist=min(u,t.L-u)
    if pit or dist<230:return 0.
    w=min(1.,(dist-230)/100.);i=t.idx(s)
    # Low-pass the design bank over ~20 m instead of reproducing chord noise
    # as vertical velocity. Linear interpolation keeps the inputs continuous.
    if not hasattr(t,'road_bank'):
        t.road_bank=[sum((21-abs(n))*t.curv[(j+n)%t.N] for n in range(-20,21))/441. for j in range(t.N)]
    r=(s/t.ds)%t.N;j=int(r);a=r-j
    k=(1.-a)*t.road_bank[j]+a*t.road_bank[(j+1)%t.N]
    tilt=-tan(radians(g['crossfall_deg']))*max(-1.,min(1.,k*50.))
    ripple=g['ripple_mm']*.001*(.63*sin(.46*u+.12*y)+.37*sin(1.23*u-.8*y))
    outside=abs(y)-((1-a)*t.width[j]+a*t.width[(j+1)%t.N])
    bump=0.
    if 0.<outside<1.14 and abs(k)>.003:
        bump=g['kerb_mm']*.001*sin(pi*outside/1.14)**2*(.86+.14*sin(2*pi*u/2.))
    return w*(y*tilt+ripple+bump)
def speed_mpc(d,cap):
    # Eight 0.2 s stages, finite candidate accelerations. Only the first command is applied.
    # Hard caps, pit state and emergency braking are enforced by the low level regulator.
    if d.avoid or d.pit or d.car.u<6:return cap
    now=d.s;v0=d.car.u;best=1e15;pick=cap
    last=getattr(d,'prev_a',0.)
    for a in (-4.,-2.4,-1.15,-.35,0.,.6,1.35,2.5,4.):
        cost=.06*(a-last)**2
        x=now;v=v0
        for h in range(8):
            x+=max(0.,v*.2+.02*a);v=max(0.,v+.2*a)
            target=min(cap,d.speed[d.t.idx(x)])
            delta=v-target
            cost+=delta**2*(1.+2.6*(delta>0))+.10*max(0.,a)**2+.025*a*a
        if cost<best:pick=min(cap,max(0.,v0+.72*a+.14));best=cost;d.prev_a=a
    return pick
