"""Additional wheel assemblies, pit markings and route metadata for FormulaLab.
Optional rebuild with numpy, scipy and matplotlib. Source coordinates in metres.
"""
from pathlib import Path
from scipy.io import loadmat,savemat
from scipy.spatial import Delaunay
import numpy as np,math
from matplotlib.textpath import TextPath
from matplotlib.path import Path as MPath
from matplotlib.font_manager import FontProperties
from collections import defaultdict
R=Path(__file__).resolve().parents[1]
asset=R/'F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat'
def tesselate(label,italic='oblique'):
    font=FontProperties(family='DejaVu Sans',style=italic,weight='bold')
    paths=TextPath((0,0),label,prop=font,size=1).to_polygons()
    grid=[]
    for poly in paths:
        for l,r in zip(poly,poly[1:]):
            grid.extend(np.linspace(l,r,max(1,int(np.ceil(np.linalg.norm(l-r)/.038))),endpoint=False))
    vertices=np.unique(np.round(grid,6),axis=0)
    # Each stroke, including counters, has an even-odd boundary.
    tr=vertices[Delaunay(vertices).simplices];q=tr.mean(1)
    mask=np.zeros(len(tr),bool)
    for poly in paths:mask^=MPath(poly).contains_points(q)
    return (tr[mask]-(vertices.min(0)+vertices.max(0))/2)/np.ptp(vertices,axis=0)
def record(name,v,col):
    v=np.array(v).reshape(-1,3)
    return dict(name=name,color=np.array(col,dtype=np.float64),vertices=v.astype(np.float32),faces=np.arange(1,len(v)+1,dtype=np.int32).reshape(-1,3))
def revolved(name,profile,col,n=80):
    v=[]
    for r0,y0,r1,y1 in [(*a,*b) for a,b in zip(profile,profile[1:])]:
        for k in range(n):
            p,q=2*np.pi*k/n,2*np.pi*(k+1)/n
            a,b,c,d=[(r*np.cos(t),y,r*np.sin(t)) for r,y,t in ((r0,y0,p),(r1,y1,p),(r1,y1,q),(r0,y0,q))]
            v.extend([a,b,c,a,c,d])
    return record(name,v,col)
def wheels():
    v=[];profile=[(.234,.158),(.242,.161),(.265,.162),(.314,.161),(.331,.155),(.342,.146),(.351,.133),(.355,.117)]
    v.append(revolved('Slick',[(r,-y) for r,y in profile]+profile[::-1],(.078,.086,.099)))
    for name,pts,color in [
        ('Rim',[(.001,.160),(.063,.160),(.080,.152),(.198,.146),(.217,.152),(.226,.162),(.238,.162),(.242,.153),(.242,.00)],(.115,.126,.148)),
        ('CentreLock',[(.001,.166),(.03,.166),(.036,.175),(.044,.175),(.051,.167),(.053,.157)],(.63,.67,.71)),
        ('RimMetal',[(.202,.149),(.211,.151),(.214,.153)],(.34,.37,.40)),
        ('Redline',[(.244,.162),(.248,.163),(.252,.163)],(.88,.035,.06)),
        ('Tyreband',[(.319,.160),(.325,.1585)],(.99,.68,.032)),
        ('Hub',[(.001,.174),(.030,.174)],(.18,.2,.22))]:
        for d in [-1,1]:v.append(revolved(name,[(r,y*d) for r,y in pts][::d],color))
    caps=[]
    for j in range(15):
        t=j*2*np.pi/15
        for k in [-1,1]:
            a,b,c,d=[(r*np.cos(t+dt),k*y,r*np.sin(t+dt)) for r,y,dt in [(.073,.159,-.050),(.204,.150,.06),(.204,.150,.17),(.073,.159,.085)]]
            caps.extend([a,b,c,a,c,d])
    v.append(record('CarbonBlades',caps,(.20,.21,.235)))
    for label,offset in [('PIRELLI',0),('P  ZERO',np.pi)]:
        tri=tesselate(label,'normal')
        for d in [-1,1]:
            ang=offset+tri[:,:,0]*1.13;radius=.287+tri[:,:,1]*.037
            v.append(record('YellowLetter',np.stack((-d*np.sin(ang)*radius, np.full_like(ang,.164*d),np.cos(ang)*radius),axis=2),(.99,.77,.045)))
    return merge(v)
def merge(ts):
    parts=defaultdict(list)
    for t in ts:parts[(t['name'],tuple(t['color']))].append(t['vertices'])
    return [record(n,np.vstack(v),c) for (n,c),v in parts.items()]
def paint(xy):
    pts=[]
    def add(name,x,y,w,h,c,angle=0,z=.009):
        sn,cs=np.sin(angle),np.cos(angle)
        u=np.array([cs,sn])*w*.5;v=np.array([-sn,cs])*h*.5;o=np.array([x,y])
        a,b,g,d=o+u+v,o-u+v,o-u-v,o+u-v
        pts.append(record(name,np.column_stack([[a,b,g,a,g,d],np.full(6,z)]),c))
    white=(.93,.93,.90);dark=(.075,.084,.093)
    for i,(p,q) in enumerate(zip(xy,np.roll(xy,-1,axis=0))):
        L=np.linalg.norm(q-p);dx,dy=(q-p)/L;a=np.arctan2(dy,dx)
        for k in (-1,1):
            origin=(p+q)/2+k*5.98*np.array([-dy,dx])
            add('TrackEdge',*origin,L+.15,.14,white,a)
            if i%2==0:
                add('ApexKerb',*(origin+k*.58*np.array([-dy,dx])),L,.83,(.87,.065,.10),a,.011)
            else:add('ApexWhite',*(origin+k*.58*np.array([-dy,dx])),L,.83,white,a,.011)
        if 0<=p[0]<215 and abs(p[1])<2:
            origin=(p+q)/2+3.3*np.array([-dy,dx])
            add('PitLine',*origin,L+.1,.105,white,a)
    for ix in range(20):
        x=8-7.35*ix;y=(-1)**ix*1.77
        add('Grid',x,y,.095,2.54,white)
        for k in (-1,1): add('Grid',x-.46,y+1.23*k,.98,.083,white)
        add('GridYellow',x-2.2,y,1.5,.076,(1,.65,.09))
    for i in range(34):
        for j in range(3):add('FlagWhite' if (i+j)%2 else 'FlagBlack',13.5+.34*j,(i-16.5)*.34,.34,.34,white if (i+j)%2 else dark)
    # Pit wall, main straight. Keep the lane clear and put ink towards the circuit.
    ink=(.95,.97,.99);blue=(.025,.053,.125);accent=(.88,.037,.087)
    for j in range(-4,13):
        xc=2.5+14.*j;yc=8.3
        if j%3==0:label='ORACLE';side='Red Bull Racing'
        elif j%3==1:label='HOCKENHEIM';side='FS01'
        else:label='FORMULALAB';side='ELECTRIC'
        a,b,c,d=(xc-7,yc,0),(xc+7,yc,0),(xc+7,yc,1.22),(xc-7,yc,1.22)
        pts.append(record('PitBanner',[a,b,c,a,c,d],blue))
        a,b,c,d=(xc-7,yc-.006,1.18),(xc+7,yc-.006,1.18),(xc+7,yc-.006,1.22),(xc-7,yc-.006,1.22)
        pts.append(record('PitLip',[a,b,c,a,c,d],accent))
        for text,ofs,width,col in [(label,-3.20,5.85,ink),(side,3.17,5.52 if len(side)>5 else 3.75,accent)]:
            u,v=tesselate(text).reshape(-1,2).T
            pts.append(record('Ink'+str(col[0]),np.column_stack([xc+ofs+u*width,np.full_like(u,yc-.009),.62+v*.55]),col))
    return merge(pts)
def group(d):
    return np.array(d,dtype=object).reshape(1,-1)
def panels():
    parts=[];red=(.93,.041,.078);gold=(1,.705,.035);white=(.985,.988,1.)
    def shell(name,slices,col):
        v=[]
        for i in range(len(slices)-1):
            for j in range(len(slices[i])-1):
                a,b,c,d=slices[i][j],slices[i+1][j],slices[i+1][j+1],slices[i][j+1]
                v.extend((a,b,c,a,c,d))
        parts.append(record(name,v,col))
    def ellipse(name,org,size,c):
        t=np.linspace(-np.pi*.5,np.pi*.5,21);a=np.linspace(0,2*np.pi,45)
        shell(name,[[np.array(org)+size*np.array([np.cos(q)*np.cos(b),np.cos(q)*np.sin(b),np.sin(q)]) for b in a] for q in t],c)
    def line(name,a,b,r,c):
        a,b=np.array(a),np.array(b);w=b-a;w/=np.linalg.norm(w)
        u=np.cross(w,[1.,0,0]);u/=np.linalg.norm(u);v=np.cross(w,u)
        shell(name,[[org+r*(np.cos(j)*u+np.sin(j)*v) for j in np.linspace(0,2*np.pi,12)] for org in [a,b]],c)
    def badge(label,fn,color,reg='normal'):
        x,y=tesselate(label,reg).reshape(-1,2).T
        parts.append(record('Mark'+label,np.column_stack(fn(x,y)),color))
    def top(x):
        return np.interp(x,[1.15,1.35,1.45,1.5,1.6,1.7,1.8,1.9,2.02,2.11,2.2,2.25],[.464,.457,.445,.431,.396,.37,.348,.336,.335,.342,.337,.318])
    tip=[]
    for x,w,b in [(1.53,.07,.36),(1.60,.126,.329),(1.78,.133,.253),(1.94,.132,.217),(2.10,.126,.236),(2.18,.105,.256),(2.23,.079,.263),(2.25,.028,.27),(2.253,0,.28)]:
        tip.append([(x,w*np.sin(t),b+(top(x)-b)*np.cos(t)) for t in np.linspace(-np.pi,np.pi,41)])
    shell('YellowCap',tip,gold)
    for d in [-1,1]:
        shell('RedFlash',[[(x,d*w,top(x)-.003) for w in (a,b)] for x,a,b in [(1.25,.175,.174),(1.40,.15,.18),(1.49,.13,.165),(1.62,.09,.112),(1.79,.045,.064),(1.9,.0,.012)]],red)
        line('MirrorStem',[.59,d*.163,.55],[.55,d*.44,.677],.013,(.05,.06,.09))
        ellipse('Mirror',[.55,d*.468,.68],[.063,.116,.043],(.041,.075,.15))
        ellipse('MirrorStrip',[.545,d*.47,.706],[.044,.098,.019],(.99,.76,.055))
        badge('BYBIT',lambda u,v:(2.232-v*.055,d*.64+u*.32,.328+v*.008+d*.035*u*.32),white)
        badge('RedBull',lambda u,v:(2.177-v*.070,d*.302+u*.335,.316+np.maximum(0,d*u)*.037),red)
        for x,z in [(2.32,.223),(2.295,.281)]:
            line('FlapTrim',[x,d*.41,z],[x,d*.893,z+.018],.0063,red)
    badge('1',lambda u,v:(1.342-v*.24,u*.128,top(1.342-v*.24)+.008),red,'oblique')
    badge('FS01',lambda u,v:(1.123-v*.074,u*.202,.468+v*.002),white)
    badge('ORACLE',lambda u,v:(-2.423+.131*v,-.99*u,1.204+.025*(.99*u)**2-.35*(.131*v)**2),white)
    ellipse('Helmet',[.265,0,.723],[.192,.134,.155],(.958,.41,.022))
    ellipse('Crown',[.265,0,.753],[.174,.126,.129],(.104,.25,.745))
    ellipse('Visor',[.328,0,.758],[.157,.147,.062],(.035,.074,.105))
    return merge(parts)

def main():
    A=loadmat(asset,simplify_cells=True)
    xy=A['centerlineXY']
    np.savetxt(R/'race/centerline.csv',xy,delimiter=',',header='x_m,y_m',fmt='%.9f',comments='')
    savemat(R/'race/Trim.mat',dict(extras=group(panels()),wheels=group(wheels()),paint=group(paint(xy))),do_compression=True)
if __name__=='__main__':main()
