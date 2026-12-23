"""Build a detailed, original GP environment around the project's existing surveyed-style path.
All geometry in metres. Rebuild with numpy, scipy. No external image textures.
"""
import math,random,sys,json,zlib,struct
from math import tan,cos,sin,pi,floor,hypot
from collections import defaultdict
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from scipy.io import savemat,loadmat
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'lab'))
from circuit import Circuit
from source import clamp
from functools import lru_cache
dst=ROOT/'race';T=Circuit();rng=random.Random(510);rand=rng.uniform
tree=cKDTree(np.array(T.xy));L=T.L;N=T.N
SECTORS=64
white='e8e8df';black='131924';navy='122239';ruby='ce1b38';aqua='10a58a';grey='8b9298';gold='fbc539'
sponsors=[('FORMULA LAB','e42a40','ffffff'),('HOCKENHEIM','15273f','ffffff'),('APEX   /   EV','03ab87','102433'),('VOLT    RACING','f7cd1a','171d30'),('PIT   LANE','131f37','ffffff'),('GRAND PRIX','132538','ffffff'),('MOTORSPORT','244784','ffffff'),('RACING    01','bd0e29','ffffff'),('150','f8f8ef','172032'),('100','f8f8ef','172032'),('50','f8f8ef','172032'),('FS  /  01','15273f','f6d129'),('DRS','fafafa','22292e'),('FORMULA   STUDENT','102440','e5faf6')]
parts=defaultdict(list);native=defaultdict(list);sec=level=0
counts=defaultdict(int)
def sector(s):
    global sec,level
    sec=int((s%L)*SECTORS/L);level=0
def detail(l):
    global level
    level=l
@lru_cache(None)
def rgb(h):return tuple(bytes.fromhex(h))
def emit(v,c,m=0,uv=None):
    a=parts[sec,level];color=(*rgb(c),m)
    if uv is None:uv=((0,0),(1,0),(1,1),(0,1))
    for i in ((0,1,2) if len(v)==3 else (0,1,2,0,2,3)):
        a.append((*v[i],*uv[i],*color))
        if level<2 and m!=6:native[c].append(v[i])
def p(s,l,z):
    x,y,_=T.at(s,l);return x,y,z
def basis(s,l):
    x,y,ang=T.at(s,l)
    a,b=cos(ang),sin(ang)
    def f(u,v,z):return x+u*a-v*b,y+u*b+v*a,z
    return f
def block(f,x,y,z,w,d,h,c,m=0,bottom=False):
    l=x-w/2;r=x+w/2;a=y-d/2;b=y+d/2
    low=[f(l,a,z),f(r,a,z),f(r,b,z),f(l,b,z)];high=[(j,k,z+h) for j,k,_ in low]
    for i in range(4):emit((low[i-1],low[i],high[i],high[i-1]),c,m)
    emit(high,c,m)
    if bottom:emit(low,c,m)
def panel(f,x,y,z,w,h,side,sign,c=None):
    q=x-side*w/2;k=x+side*w/2
    emit([f(q,y,z),f(k,y,z),f(k,y,z+h),f(q,y,z+h)],c or sponsors[sign][1],20+sign)
def cross(f,x,y,z,w,h,sign):
    emit([f(x,y+w/2,z),f(x,y-w/2,z),f(x,y-w/2,z+h),f(x,y+w/2,z+h)],sponsors[sign][1],20+sign)
def strip(s,a,b,e,c,d,z,h,col,m=0,v=1):
    emit([p(s,a,z),p(e,c,z),p(e,d,h),p(s,b,h)],col,m,[(s,0),(e,0),(e,v),(s,v)])
def stamp(f,x,y,w,d,z,c):
    emit([f(x-w/2,y-d/2,z),f(x+w/2,y-d/2,z),f(x+w/2,y+d/2,z),f(x-w/2,y+d/2,z)],c)
# Smooth widths plus extra outside safety apron in braking areas.
def wall(s,o):
    u=(s+L*.5)%L-L*.5
    if -145<u<290:
        v=clamp(min((u+145)/55,(290-u)/65),0,1)
    else:v=0
    i=T.idx(s);k=T.curv[i]
    target=12.8+4.7*clamp(-k*o*30,0,1)
    if k*o>.06:target=min(target,max(T.width[i]+1.1,.84/abs(k)))
    return target*(1-v)+v*(9.65 if o>0 else 11.)
def road():
    for i in range(0,N,3):
        a=i*T.ds;b=min(N,i+3)*T.ds;sector(a)
        w=T.width[i];v=T.width[T.idx(b)]
        emit([p(a,-w,0),p(b,-v,0),p(b,v,0),p(a,w,0)],'4d5054',1,[(a,-w),(b,-v),(b,v),(a,w)])
        for o in (-1,1):
            l=o*w;r=o*v;u=o*wall(a,o);j=o*wall(b,o)
            strip(a,l-o*.19,l,b,r-o*.19,r,.009,.009,white)
            k=T.curv[i];curved=abs(k)>.004 or (0.012<max(abs(T.curv[T.idx(a+q)]) for q in (-19,19)))
            if curved:
                cc=ruby if i//3%2 else white
                strip(a,l,l+.57*o,b,r,r+.57*o,.006,.048,cc)
                strip(a,l+.57*o,l+.95*o,b,r+.57*o,r+.95*o,.048,.009,cc)
                strip(a,l+.95*o,l+1.14*o,b,r+.95*o,r+1.14*o,.008,.008,white)
                strip(a,l+o,l+1.41*o,b,r+o,r+1.41*o,.005,.005,aqua)
                if k*o<0:
                    strip(a,l+1.4*o,u,b,r+1.4*o,j,.001,.001,'b5a387' if abs(k)>.012 else '69858c',3)
                    strip(a,l+1.4*o,l+2.1*o,b,r+1.4*o,r+2.1*o,.004,.004,'1886ae')
            else:
                strip(a,l,l+.73*o,b,r,r+.73*o,.001,.001,'737778',1)
            strip(a,l,u+o*.2,b,r,j+o*.2,-.013,-.013,'518040',2)
    for i in range(0,N,9):
        a=i*T.ds;b=min(i+9,N)*T.ds;sector(a)
        for o in [-1,1]:
            u=wall(a,o)*o;v=wall(b,o)*o;pit=o==1 and (a<195 or a>L-112)
            sign=(i//216+(0 if o>0 else 3))%8
            if pit:sign=1 if i//36%2==0 else 0
            detail(0)
            strip(a,u,u,b,v,v,-.12,1.04,navy if pit else 'a6abb0')
            strip(a,u,u+.47*o,b,v,v+.47*o,1.04,1.055,grey)
            detail(1)
            if (pit or (i//72)%4!=2) and abs(T.curv[i])<.036:
                xa,xb=(a,b) if o==1 else (b,a);ya,yb=(u,v) if o==1 else (v,u)
                # Each sign spans two sections, with a continuous UV seam.
                q=(i//9)%2
                if o<0:q=1-q
                uv=[(q*.5,0),(.5+q*.5,0),(.5+q*.5,1),(.5*q,1)]
                emit([p(xa,ya-.035*o,.08),p(xb,yb-.035*o,.08),p(xb,yb-.035*o,.982),p(xa,ya-.035*o,.982)],sponsors[sign][1],20+sign,uv)
            else:
                for h in (.24,.58,.92):strip(a,u-.05*o,u-.05*o,b,v-.05*o,v-.05*o,h,h+.10,'49505b')
            if not pit:
                strip(a,u+.25*o,u+.25*o,b,v+.25*o,v+.25*o,1.04,3.75,'606673',6,2.72)
                strip(a,u+.25*o,u+.25*o,b,v+.25*o,v+.25*o,3.70,3.79,'474e57')
                f=basis(a,u+.265*o)
                block(f,0,0,.98,.094,.095,3.18,'414851')
                detail(2)
                strip(a,u+.25*o,u-.28*o,b,v+.25*o,v-.28*o,3.79,4.34,'606673',6,.77)
                strip(a,u-.28*o,u-.28*o,b,v-.28*o,v-.28*o,4.33,4.39,'555d60')
            detail(0)
            if i%63==0 and abs(T.curv[i])<.028:
                f=basis(a,u+.55*o)
                block(f,0,0,0,.16,.18,9.2,'838994')
                block(f,0,-.58*o,9.2,.30,1.4,.2,'535963')
                block(f,0,-1.28*o,8.95,1.7,.37,.45,navy)
                block(f,0,-1.49*o,8.99,1.65,.08,.31,'fdf5cd',7)
    for peak in [263,832,960,2111,2543,2831,2975,3423,3783,3958,4135,4278]:
        o=-1 if T.curv[T.idx(peak)]>0 else 1
        for j in range(3):
            s=peak-150+50*j;sector(s);f=basis(s,o*(T.width[T.idx(s)]+1.82))
            block(f,0,0,.18,.17,1.43,1.12,black)
            cross(f,-.093,0,.215,1.38,1.05,j+8);counts['boards']+=1
    for s in (594,1352,1710,2300,3090,4000):
        sector(s);f=basis(s,9.1);block(f,0,0,0,.12,.14,2.1,black);cross(f,-.08,0,1.05,1.8,.93,12)
def gantry(s,main,sign):
    sector(s);f=basis(s,0)
    for o in (-1,1):
        block(f,0,o*8.7,0,.84,.8,7.5,'555d69')
        block(f,0,o*8.7,.08,1.18,1.18,1.35,ruby)
        for j in range(7):block(f,-.44,o*8.7,j*.8+1.6,.10,.84,.077,'a6afbb')
    block(f,0,0,6.1,1.15,18.6,2.,navy,bottom=True);block(f,0,0,8.12,1.27,18.8,.11,ruby)
    cross(f,-.586,0,6.20,14.7,1.82,sign)
    for side in (-1,1):
        cross(f,-.594,side*8.25,6.23,1.56,1.7,11)
    if main:
        block(f,-.61,0,4.7,.31,4.96,1.42,'10151d')
        for j in range(5):
            for k in range(2):
                y=(j-2)*.94;z=5.04+k*.616
                for a in range(16):
                    def pt(n):return f(-.781,y+.241*cos(n*pi/8),z+.241*sin(n*pi/8))
                    emit([pt(a),pt(a+1),f(-.781,y,z)],'592029',40+j)
        for j in (-1,1):block(f,0,j*5.5,5.8,.23,3.5,.26,'f9efd3',7)
    counts['gantry']+=1
def pit():
    # Drawing the grid backwards places the pole car 6 metres behind the stripe.
    for j in range(20):
        s=-6-j*7.4;side=1 if j%2==0 else -1;sector(s)
        f=basis(s,3.65*side)
        stamp(f,2.8,0,.15,3.1,.018,white)
        for o in (-1,1):stamp(f,1.85,1.48*o,1.89,.12,.017,white)
        stamp(f,1.8,0,.13,1.1,.021,gold)
    sector(0);f=basis(0,0)
    for i in range(32):
        for j in range(3):stamp(f,.48*j-.47,(i-15.5)*.474,.48,.474,.022,white if (i+j)%2 else black)
    for s in range(-123,209,3):
        sector(s);a=9.87;b=26.
        strip(s,a,b,s+3,a,b,.005,.005,'5a5d61',1)
        for l in (10.9,15.95,21.7):strip(s,l,l+.12,s+3,l,l+.12,.014,.014,white)
        strip(s,16.1,17.1,s+3,16.1,17.1,.012,.012,'147da4')
        if s%6==0:
            f=basis(s,0);stamp(f,0,13.1,1.2,.11,.016,gold)
    teams=['00594e','b61427','143fa2','ef6315','8937a8','102554','009eaa','b2bdcd']
    for j in range(30):
        s=-95+j*9.3;sector(s);f=basis(s,0);col=teams[(j//2)%8]
        block(f,0,31,0,9.36,15,10.65,'b0b2b6')
        block(f,0,23.45,.05,8.7,.65,3.78,'161e28')
        block(f,0,23,3.64,9.29,.25,.73,col)
        block(f,0,21.98,4.38,9.3,4,.28,'d5d5d1',bottom=True)
        block(f,0,23.22,4.65,9.23,.93,5.43,'427185',4)
        block(f,0,22.4,7.21,9.31,1.73,.37,navy)
        block(f,0,22.9,10.1,9.31,2.1,.57,navy)
        block(f,0,28,10.66,9.5,16,.28,white,bottom=True)
        detail(1)
        for u in (-4.59,-2.3,0,2.3,4.59):
            block(f,u,22.68,4.58,.107,.19,5.62,'b9c3c8')
        panel(f,0,22.82,3.68,6.4,.612,1,j%8)
        stamp(f,0,19.52,5.9,3.08,.016,col)
        block(f,3.4,21.8,0,1.43,.81,1.38,col);block(f,-3.4,21.8,0,1.34,.71,1.54,black)
        for u in (-3.4,0,3.4):
            block(f,u,22.57,3.49,1.41,.14,.12,'f4fad9',7)
        if j%2==1:
            block(f,0,10.33,1.11,7.8,.68,1.02,navy)
            block(f,0,10.33,2.6,8.35,1.84,.18,col,bottom=True)
            for u in (-3.65,3.65):block(f,u,10.4,1,.105,.105,1.65,black)
            panel(f,0,9.95,1.18,6.,.76,1,(j+2)%8)
        detail(2)
        for i in range(7):
            x=rand(-3.9,3.9);y=rand(18.1,22.3)
            block(f,x,y,.01,.28,.29,.81,black)
            block(f,x,y,.82,.44,.36,.65,col)
            block(f,x,y,1.47,.25,.25,.26,white if i%2==0 else black)
            counts['crew']+=1
        counts['garages']+=1
    for s in (-83,121):
        sector(s);f=basis(s,38)
        block(f,0,0,8,11,13,16,navy)
        for j in range(5):
            block(f,0,-.55,11+2.66*j,11.6,13.52,2.3,'436b80',4)
            block(f,0,-.55,13.31+2.66*j,12.6,14.1,.30,'abb2b8')
        panel(f,0,-7.63,21.86,10.7,1.55,1,1)
        block(f,0,0,24,.24,.24,8,white)
def stands():
    sites=[(s,-1) for s in range(-128,203,33)]+[(s,1) for s in (254,291,326,794,832,875,2078,2118,2152,2805,2840,3428,3475,4104,4146,4190,4254,4295,4336)]+[(s,-1) for s in (916,970,1977,2528,2603,3740,3785,3820,3943,3980,4022)]
    jerseys=['cc2433','154977','f6b83f','cddfe4','151c29','247d8b','f6741a','fef7e4','39244f']
    for idx,(s,o) in enumerate(sites):
        sector(s);f=basis(s,o*(19.5 if s<215 else 24))
        if min(tree.query(f(u,v*o,0)[:2])[0] for u in (-16,0,16) for v in (0,9,16))<15:continue
        counts['stands']+=1
        block(f,0,o*5.6,0,32.9,13,2.15,'58646c')
        for j in range(10):
            z=2.2+j*.79;l=j*1.26*o
            detail(0)
            block(f,0,l,z-.88,32.86,1.35,.88,('214987','bd3145','365976','9b9fab')[idx%4])
            for k in range(36):
                if k in (11,24) or rng.random()<.085:continue
                detail(1 if k%3==0 else 2)
                x=(k-17.5)*.874+rand(-.09,.09)
                y=l+o*rand(-.15,.09)
                h=rand(.52,1.02);c=rng.choice(jerseys);r=rand(.18,.29)
                # Torso, shoulders and head. Inconsistent heights break up rows.
                emit([f(x-r*.74,y,z),f(x+r*.74,y,z),f(x+r,y,z+h),f(x-r,y,z+h)],c)
                shade=rng.choice(['a06b4b','c4865e','efbc8d','764735','e0a47f'])
                emit([f(x-.135,y,z+h),f(x+.135,y,z+h),f(x+.119,y,z+h+.266),f(x-.119,y,z+h+.266)],shade)
                counts['spectators']+=1
        detail(0)
        for u in (-15.,-8,0,8,15):
            block(f,u,12.5*o,1,.48,.6,12.8,'57636e')
            block(f,u,-.86*o,0,.23,.25,12.69,'8a9ca0')
            block(f,u,5*o,12.32,.26,16.8,.41,'536271')
        block(f,0,5.9*o,12.72,33,19,.33,'dbe5df',bottom=True)
        block(f,0,-3.48*o,12.47,33,.25,.91,navy)
        for u in (-11,0,11):panel(f,u,-3.64*o,12.485,10.85,.84,o,idx%8)
        for i in (-1,1):
            block(f,13*i,6*o,13,.092,.092,4.0,'aabac5')
            for j in range(6):
                def ff(h,z):return f(13*i+h*.49,6*o+.25*sin(h*1.6+idx),z-.048*h)
                emit((ff(j,15.6),ff(j+1,15.6),ff(j+1,17),ff(j,17)),jerseys[(idx+i)%len(jerseys)])
        panel(f,0,-.94*o,.5,19,1.4,o,(idx+1)%8)
def grove():
    # Positions are checked against the entire centreline to avoid trees on returning bends.
    for k in range(2050):
        s=rand(0,L);o=rng.choice([-1,1]);d=rand(20,96)
        if (s<360 or s>L-340) and d<51:continue
        sector(s);x,y,_=T.at(s,o*d)
        if tree.query([x,y])[0]<19:continue
        f=basis(s,d*o)
        height=rand(6.5,17.4);rad=rand(2.3,5.5);q=rng.random()
        dark,light=rng.choice([('163f2b','41703b'),('28452b','5c7639'),('244232','3b6331'),('243e29','6a843f'),('164a39','388857')])
        detail(1)
        block(f,0,0,-.2,.47,.47,height*.53,'594938')
        detail(0 if k%2==0 else 1)
        prev=[(x,y,height*.29)]*7
        for j,(z,r) in enumerate(((.47,1),(.82,.76),(1.0,0))):
            circle=[]
            for i in range(7):
                angle=2*pi*i/7+.31*j
                rr=rad*r*rand(.73,1.15)
                circle.append((x+cos(angle)*rr,y+sin(angle)*rr,height*(z+(rand(-.06,.06) if r else 0))))
            for i in range(7):
                c=light if j==2 or (j>0 and rng.random()>.62) else dark
                if j==0:emit([prev[0],circle[i-1],circle[i]],c,5)
                elif j==2:emit([circle[0],prev[i-1],prev[i]],c,5)
                else:emit([prev[i-1],prev[i],circle[i],circle[i-1]],c,5)
            prev=circle
        counts['trees']+=1
def generate():
    road();pit();stands();grove()
    for i,s in enumerate((19,178,622,1070,1520,1970,2400,2690,3200,3570,3870,4180,4410)):gantry(s,i==0,[1,0,3,1,2,5,0,6,5,7,1,3,0][i])
    output=bytearray();spec=[];group=[];dtype=np.dtype([('v','<5f4'),('c','4u1')])
    for (n,m),seq in sorted(parts.items()):
        a=np.asarray(seq,dtype='f4');assert np.isfinite(a).all()
        # GPU data under each sector use one format. No fetches at playback.
        buff=np.empty(len(a),dtype=dtype);buff['v']=a[:,:5];buff['c']=a[:,5:]
        u,ix=np.unique(buff.view('V24'),return_inverse=True)
        spec.append([n,m,len(u),len(ix)])
        output.extend(u.tobytes());output.extend(ix.astype('<u4').tobytes())
    for c,pts in native.items():
        pos=np.asarray(pts,dtype='f4')
        if len(pos)<3:continue
        v,i=np.unique(pos,axis=0,return_inverse=True)
        group.append(dict(name=c,vertices=v,faces=i.reshape(-1,3).astype('i4')+1,color=np.array(rgb(c))/255))
    mat=np.empty((1,len(group)),dtype=object)
    for i,item in enumerate(group):mat[0,i]=item
    coords=np.array(T.xy)
    savemat(dst/'Circuit.mat',dict(arena=mat,xy=coords,width=np.array(T.width)),do_compression=True)
    desc=dict(counts=dict(counts),bounds=[min(T.width),max(T.width)],samples=T.N,sectors=SECTORS,batches=spec,
        tris=sum(len(x)//3 for x in parts.values()),signs=sponsors,length=T.L,
        route=np.round(np.column_stack((coords,T.vec,T.width))[::4],5).tolist(),ds=T.ds*4)
    (dst/'arena.json').write_text(json.dumps(desc,separators=(',',':')))
    (dst/'arena.deflate').write_bytes(zlib.compress(output,7))
    print(T.L,T.N,counts,desc['tris'],len(group),len(output),flush=True)
if __name__=='__main__':generate()
