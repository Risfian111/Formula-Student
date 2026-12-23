"""Receding-horizon A* in progress/lateral coordinates.
An edge is a continuous smoothstep from one racing corridor to another.
The traffic model predicts distance at the estimated edge arrival times.
"""
from math import sqrt
from heapq import heappush,heappop
LANES=(-3.65,0.,3.65)
STEP=55.
HORIZON=6
def cubic(t):
    t=max(0.,min(1.,t))
    return t*t*(3-2*t)
def search(start,pace,traffic,curves,vmax,heuristic=True):
    """traffic = (initial signed distance, lateral, speed, target lateral, remaining time).
    Lower bound h = remaining distance / maximum speed; edge penalties non-negative.
    Setting heuristic=False gives Dijkstra over exactly the same graph.
    """
    n=len(pace)
    h=lambda i: (n-i)*STEP/vmax if heuristic else 0.
    times=[0.]
    for v in pace: times.append(times[-1]+STEP/max(.5,min(vmax,v)))
    def weight(i,k,q):
        dt=times[i+1]-times[i];cost=dt
        cost+=.235*(k!=q)+.035*abs(q-1)
        # Favour the inside near an apex, keep the preceding straight open.
        cost+=.12*abs((q-1)-max(-1,min(1,curves[i]*52)))
        for gap,lat,vel,goal,remain in traffic:
            for frac in (.0,.125,.25,.375,.5,.625,.75,.875,1.):
                t=times[i]+dt*frac
                dl=gap+vel*t-(i+frac)*STEP
                if abs(dl)>32:continue
                lo=lat+(goal-lat)*cubic(t/max(.1,remain))
                here=LANES[k]+(LANES[q]-LANES[k])*cubic(frac)
                diff=abs(here-lo)
                if diff<2.62 and abs(dl)<7.9:return None
                if diff<2.85 and 0<dl<30:cost+=.17*((30-dl)/14)**2
                elif diff<4.0 and abs(dl)<10:cost+=.016
        return cost
    best={(0,start):0.};queue=[(h(0),0.,0,start,(start,))];count=0
    while queue:
        _,g,i,k,path=heappop(queue)
        if g>best[i,k]+1e-10:continue
        count+=1
        if i==n:return path,g,count
        for q in range(max(0,k-1),min(3,k+2)):
            extra=weight(i,k,q)
            if extra is None:continue
            val=g+extra
            if val<best.get((i+1,q),float('inf'))-1e-10:
                best[i+1,q]=val
                heappush(queue,(val+h(i+1),val,i+1,q,path+(q,)))
    return (),None,count
