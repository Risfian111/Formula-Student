"""Bounded triangle distance against a solid cylindrical tire envelope.
Uses only the packaged Achilles geometry in the FA reference frame.
"""
from source import ROOT,write_csv,config,clamp
from geometry import pose
from math import sqrt,dist,hypot
from zipfile import ZipFile
from heapq import heappush,heappop
from itertools import count
def mid(a,b):return tuple(.5*(x+y) for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def dot(a,b):return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def gap(a,b,c,d):
    # Closest points of two segments, including endpoints and parallel cases.
    u,v,w=sub(b,a),sub(d,c),sub(a,c)
    A,B,C,D,E=dot(u,u),dot(u,v),dot(v,v),dot(u,w),dot(v,w)
    det=A*C-B*B
    pairs=[(0,clamp(E/C,0,1)),(1,clamp((B+E)/C,0,1)),(clamp(-D/A,0,1),0),(clamp((B-D)/A,0,1),1)]
    if det>1e-15:
        x,y=(B*E-C*D)/det,(A*E-B*D)/det
        if 0<x<1 and 0<y<1:pairs.append((x,y))
    return min(sqrt(sum((w[i]+x*u[i]-y*v[i])**2 for i in range(3))) for x,y in pairs)

def mesh(revised=False):
    alltri=[]
    with ZipFile(ROOT/'source/FS_R2025b.zip') as z:
        for name in z.namelist():
            if '/FSAE_Achilles/Parts/' not in name or not name.endswith('.STL'):continue
            pts=[]
            raw=(ROOT/'source/FS01_Aero.STL').read_bytes() if revised and name.endswith('/FSAE_Aero_Surfaces.STL') else z.read(name)
            for line in raw.splitlines():
                if line.lstrip().startswith(b'vertex'):
                    x,y,h=map(float,line.split()[1:]);pts.append((x-.5375,y,h))
            assert len(pts)%3==0 and len(pts)>0
            label=name.split('/')[-1]
            alltri.extend((label,pts[i:i+3]) for i in range(0,len(pts),3))
    assert len(alltri)>10000
    return alltri
def bound(p):
    t=list(zip(*p));center=tuple((max(x)+min(x))*.5 for x in t)
    return center,max(dist(center,x) for x in p)
def tree(tris):
    ps=[p for _,a in tris for p in a]
    ctr,r=bound(ps)
    if len(tris)<=6:return (ctr,r,None,tris)
    i=max(range(3),key=lambda j:max(p[j] for p in ps)-min(p[j] for p in ps))
    tris.sort(key=lambda row:sum(p[i] for p in row[1]))
    k=len(tris)//2
    return (ctr,r,(tree(tris[:k]),tree(tris[k:])),None)
def distance(root,w,axis,R,b,eps=.002):
    def sdf(p):
        dx,dy,dz=p[0]-w[0],p[1]-w[1],p[2]-w[2]
        axial=abs(axis[0]*dx+axis[1]*dy+axis[2]*dz)
        dr=sqrt(max(0,dx*dx+dy*dy+dz*dz-axial*axial))-R;dy=axial-b
        return min(0,max(dr,dy))+hypot(max(0,dr),max(0,dy))
    q=[];counter=count();best=100;name=''
    def push(x,r,node,triangle):
        low=sdf(x)-r
        if low<best-eps:heappush(q,(low,next(counter),node,triangle))
    def add(label,tri):
        nonlocal best,name
        v=min(map(sdf,tri))
        if v<best:best,name=v,label
        x,r=bound(tri);push(x,r,None,(label,tri))
    push(*root[:2],root,None)
    while q and q[0][0]<best-eps:
        _,_,node,tri=heappop(q)
        if node:
            if node[2]:
                for child in node[2]:push(*child[:2],child,None)
            else:
                for label,v in node[3]:add(label,v)
        else:
            label,(p1,p2,p3)=tri
            a,b1,c=mid(p1,p2),mid(p2,p3),mid(p1,p3)
            for t in ((p1,a,c),(a,p2,b1),(b1,p3,c),(a,b1,c)):add(label,t)
    return best*1000,name
def check(c,d,out,revised=True):
    tri=mesh(revised);t=tree(tri);g=c['geometry'];rows=[]
    for i,h in enumerate(d['axles']):
        limit=g['study_rack_limit_mm']
        for rr in (range(-limit,limit+1,1) if not i else [0]):
            for zz in [-g['rebound_mm'],-20,-10,0,10,20,g['bump_mm']]:
                for j,sign in enumerate([1,-1]):
                    w,a,l,u,m,n=pose(h,zz*.001,rr*.001*sign,True)
                    x=(w[0]-i*g['wheelbase_m'],sign*w[1],w[2])
                    y=(a[0],sign*a[1],a[2])
                    upper,part=distance(t,x,y,g['tire_radius_m'],g['tire_width_m']*.5)
                    link=1000*min(gap(m,n,p,q) for p,q in [(l,h[0]),(l,h[1]),(u,h[3]),(u,h[4])])
                    rows.append(dict(corner=['FL','FR','RL','RR'][i*2+j],rack_mm=rr,wheel_z_mm=zz,part=part,
                       tire_STL_lower_mm=upper-2,tire_STL_upper_mm=upper,tierod_arm_center_mm=link,
                       link_gap_proxy_mm=link-16))
    write_csv(out/'clearance.csv',rows)
    return dict(triangles=len(tri),cases=len(rows),worst_stl=min(rows,key=lambda r:r['tire_STL_lower_mm']),
                worst_link=min(rows,key=lambda r:r['link_gap_proxy_mm']))
if __name__=='__main__':
    c,d=config();print(check(c,d,ROOT/'examples'))
