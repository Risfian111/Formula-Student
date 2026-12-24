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
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'lab'))
from circuit import Circuit
from source import clamp
from functools import lru_cache
dst=ROOT/'V6/assets';T=Circuit();rng=random.Random(510);rand=rng.uniform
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
from controls6 import surface
base_surface=json.loads((ROOT/'V6/settings.json').read_text())['surface']
visual_surface={**base_surface,'ripple_mm':0.,'kerb_mm':0.}
@lru_cache(None)
def bank(s):return surface(T,s,1.,visual_surface)
def p(s,l,z):
    x,y,_=T.at(s,l)
    width=T.width[T.idx(s)]
    # Smoothly return to level outside the paved apron. The same bank is fed to the wheel model.
    weight=clamp((width+3.-abs(l))/1.5,0.,1.)
    return x,y,z+weight*l*bank(s)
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
            if o==1 and (-214<a-L<0 or a<230):continue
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
            if o==1 and (-217<a-L<-104 or 126<a<234):continue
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
            if not pit and i%63==0 and abs(T.curv[i])<.028:
                f=basis(a,u+.55*o)
                block(f,0,0,0,.16,.18,9.2,'838994')
                block(f,0,-.58*o,9.2,.30,1.4,.2,'535963')
                block(f,0,-1.28*o,8.95,1.7,.37,.45,navy)
                block(f,0,-1.49*o,8.99,1.65,.08,.31,'fdf5cd',7)
    for peak in [263,832,960,2111,2543,2831,2975,3423,3783,3958,4135,4278]:
        o=-1 if T.curv[T.idx(peak)]>0 else 1
        for j in range(3):
            s=peak-150+50*j;sector(s);f=basis(s,(-1 if s<235 else o)*(T.width[T.idx(s)]+1.82))
            block(f,0,0,.18,.17,1.43,1.12,black)
            cross(f,-.093,0,.215,1.38,1.05,j+8);counts['boards']+=1
    for s in (594,1352,1710,2300,3090,4000):
        sector(s);f=basis(s,9.1);block(f,0,0,0,.12,.14,2.1,black);cross(f,-.08,0,1.05,1.8,.93,12)
def gantry(s,main,sign):
    sector(s);f=basis(s,0)
    for o in (-1,1):
        if o==1 and (130<s<236 or -215<s-L<-103):continue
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
        if j%2==1 and -98<s<121:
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
stand_xy=[]
def stands():
    sites=[(s,-1) for s in range(-128,203,33)]+[(s,1) for s in (254,291,326,794,832,875,2078,2118,2152,2805,2840,3428,3475,4104,4146,4190,4254,4295,4336)]+[(s,-1) for s in (916,970,1977,2528,2603,3740,3785,3820,3943,3980,4022)]
    sites.extend((s,side) for s,side in [(384,1),(428,1),(555,-1),(601,-1),(702,1),(749,1),(1060,-1),(1105,-1),(1250,1),(1350,1),(1530,-1),(1640,1),(1730,1),(1810,-1),(1920,-1),(2230,1),(2310,1),(2410,-1),(2660,-1),(2890,1),(3020,-1),(3110,1),(3220,-1),(3300,1),(3550,-1),(3640,1),(4080,-1)])
    jerseys=['cc2433','154977','f6b83f','cddfe4','151c29','247d8b','f6741a','fef7e4','39244f']
    for idx,(s,o) in enumerate(sites):
        sector(s);f=basis(s,o*(19.5 if s<215 else 24))
        if min(tree.query(f(u,v*o,0)[:2])[0] for u in (-16,0,16) for v in (0,9,16))<15:continue
        stand_xy.append(f(0,6*o,0)[:2]);counts['stands']+=1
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
    for k in range(3250):
        s=rand(0,L);o=rng.choice([-1,1]);d=rand(20,96)
        if (s<360 or s>L-340) and d<51:continue
        sector(s);x,y,_=T.at(s,o*d)
        if tree.query([x,y])[0]<19:continue
        if any((x-a)**2+(y-b)**2<23**2 for a,b in stand_xy):continue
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
def pit_extension():
    # Two broad mouths, continuous shoulder and service strip. The pit wall only
    # protects the region where the two streams are already completely separate.
    for s in range(-214,230,2):
        sector(s)
        outside=17.8
        w=T.width[T.idx(s)]
        strip(s,w-.1,outside,s+2,T.width[T.idx(s+2)]-.1,outside,.0065,.0065,'626669',1)
        if -106<=s<130:
            for d in (11.1,15.88):strip(s,d,d+.14,s+2,d,d+.14,.022,.022,white)
            strip(s,16.1,17.3,s+2,16.1,17.3,.023,.023,'1164bb')
        else:
            for x,D in ((s,0),):
                v=clamp((x+210)/103 if x<0 else (224-x)/94,0,1)
                q=clamp((x+212)/103 if x<0 else (222-x)/94,0,1)
                l=7.75+v*v*(3-2*v)*3.32;r=7.75+q*q*(3-2*q)*3.32
                if s%6!=0:strip(s,l,l+.15,s+2,r,r+.15,.022,.022,gold)
        strip(s,17.65,17.9,s+2,17.65,17.9,.019,.019,white)
    for s in (-111,132):
        f=basis(s,0);sector(s)
        for k in range(3):stamp(f,k*.5,13.45,.25,4.8,.027,white)
    for s in (-105,129):
        f=basis(s,0);sector(s)
        for z in range(3):block(f,0,9.67,.05+z*.27,1.16,.82,.24,gold if z!=1 else black)
        block(f,0.,9.67,.8,.19,.21,2.5,black)
        block(f,0.,9.67,2.15,.31,.84,1.13,navy)
        for k in range(2):block(f,-.17,9.67,2.29+k*.51,.04,.39,.37,'17e69f' if s>0 else gold,7)
    teams=['00594e','b61427','143fa2','ef6315','8937a8','102554','009eaa','b2bdcd']
    for k,col in enumerate(teams):
        s=-74+8*k;sector(s);f=basis(s,13.45)
        for side in (-1,1):
            stamp(f,0,1.44*side,6.45,.115,.036,col)
            stamp(f,-2.91,1.2*side,.143,.61,.036,white)
            stamp(f,2.91,1.2*side,.143,.61,.036,white)
        for j in (-1,1):
            block(f,j*2.8,3.72,0,.13,.13,3.1,black);block(f,j*2.8,2.01,3.1,.14,3.5,.138,col)
            block(f,j*2.8,.29,2.65,.39,.37,.51,black)
            block(f,j*2.8-.21,.29,2.82,.056,.29,.16,'49eca5',7)
        block(f,0,3.88,.0,3.88,.8,.82,col)
        for j in range(4):block(f,-1.55+j,3.41,.31,.53,.09,.28,'232837')
        for j in (-1,1):
            for n in range(3):
                x=j*(1.55+.35*(n%2));y=1.9+n*.44
                block(f,x,y,0,.33,.26,.56,'202637');block(f,x,y,.56,.44,.36,.60,col)
                block(f,x,y,1.16,.31,.30,.29,white);block(f,x,y-.155,1.23,.29,.03,.12,navy)
                counts['mechanics']+=1
        counts['service_boxes']+=1
    # Elevated race control walkway, placed clear of the pit lane.
    for s in (-96,97):
        sector(s);f=basis(s,0)
        for y in (-13.6,20.7):
            block(f,0,y,0,1.25,1.1,8.6,'8a939e')
            block(f,0,y,0,1.35,1.2,1.4,navy)
        block(f,0,3.65,7.5,3.8,35,.54,'414957',bottom=True)
        block(f,0,3.65,8.05,3.7,35,2.44,'27445b',4)
        block(f,0,3.65,10.5,4.15,35.6,.31,'e2e4de')
        for i in range(16):block(f,-1.885,-13.15+i*2.18,8,.115,.10,2.53,'8999a7')
        cross(f,-1.965,0,7.85,15.8,1.65,5)
        counts['walkways']+=1
    # Trackside tyre stacks at the outside of the principal braking zones.
    for s in (295,865,2098,2844,3430,3803,4010,4310):
        outside=-1 if T.curv[T.idx(s)]>0 else 1
        for n in range(14):
            x=s-10+n*1.65;sector(x);d=wall(x,outside);f=basis(x,(d-.56)*outside)
            for j in range(3):
                block(f,0,0,.025+j*.284,1.61,.82,.266,ruby if (n//3)%2 else white)
            counts['stacks']+=1
    # Equipment shelters, paddock and wind flags beyond the garages.
    for k in range(33):
        x=-109+k*9;sector(x);f=basis(x,49)
        col=teams[k%8]
        block(f,0,0,0,6.32,12.4,3.45,white)
        block(f,0,-6.29,1.05,6.43,.19,1.86,col)
        block(f,0,0,3.45,6.91,13,.33,navy)
        block(f,-2.51,-6.54,3.55,.15,.15,8.1,'8c9099')
        block(f,-1.37,-6.54,10.06,2.26,.08,1.55,col)
        counts['paddock']+=1

def stations():
    # Distance boards, marshal posts and timing towers on the outer verge.
    for j,s in enumerate(range(372,4430,147)):
        o=1 if j%2 else -1
        sector(s);d=abs(wall(s,o))+3.1
        f=basis(s,o*d)
        if tree.query(f(0,0,0)[:2])[0]<12 or any(hypot(f(0,0,0)[0]-a,f(0,0,0)[1]-b)<19 for a,b in stand_xy):continue
        block(f,0,0,0,4,2.2,1.65,'f47328')
        block(f,0,0,1.65,3.95,2.16,1.55,'44667b',4)
        block(f,0,0,3.2,4.4,2.6,.23,white)
        for i in (-1,1):block(f,i*1.89,-o*1.09,1.6,.135,.135,1.8,navy)
        counts['marshal']+=1
        if j%4==0:
            block(f,0,0,3.4,.37,.37,7,grey)
            block(f,0,0,6.45,2.45,.63,6.51,navy)
            for i,col in enumerate([ruby,gold,aqua,white,'3080d2']):
                block(f,-.81,-o*.338,11.68-i*1.01,.42,.08,.62,col)
                block(f,.23,-o*.338,11.88-i*1.01,1.18,.08,.18,white)
            counts['timing_tower']+=1
def turn_markers():
    # Red and white flexible bollards beyond the kerbs at isolated apexes.
    cand=sorted(range(300,N-300),key=lambda i:-abs(T.curv[i]))
    selected=[]
    for i in cand:
        if abs(T.curv[i])<.011 or any(abs(k-i)*T.ds<105 for k in selected):continue
        s=i*T.ds;side=1 if T.curv[i]>0 else -1; lat=side*(T.width[i]+1.85)
        if abs(lat)>wall(s,side)-.65:continue
        selected.append(i);sector(s)
        for d in (-2.,0.,2.):
            f=basis(s+d,lat);level0=p(s+d,lat,0)[2]
            for j,c in enumerate([black,white,ruby,white]):
                block(f,0,0,level0+j*.13,.11,.11,.13,c)
            counts['bollards']+=1
def generate():
    road();pit();stands();stations();grove();pit_extension();turn_markers()
    for i,s in enumerate((19,115,622,1070,1520,1970,2400,2690,3200,3570,3870,4180,4305)):gantry(s,i==0,[1,0,3,1,2,5,0,6,5,7,1,3,0][i])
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
    desc=dict(crossfall_deg=base_surface['crossfall_deg'],max_bank_deg=max(abs(math.degrees(math.atan(bank(i*T.ds)))) for i in range(N)),counts=dict(counts),bounds=[min(T.width),max(T.width)],samples=T.N,sectors=SECTORS,batches=spec,
        tris=sum(len(x)//3 for x in parts.values()),signs=sponsors,length=T.L,
        route=np.round(np.column_stack((coords,T.vec,T.width))[::4],5).tolist(),ds=T.ds*4)
    (dst/'arena.json').write_text(json.dumps(desc,separators=(',',':')))
    (dst/'arena.deflate').write_bytes(zlib.compress(output,7))
    print(T.L,T.N,counts,desc['tris'],len(group),len(output),flush=True)
if __name__=='__main__':generate()
