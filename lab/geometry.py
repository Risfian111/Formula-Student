"""Double wishbone closure. Left-hand data, reflected right side. SI internally."""
from math import sin,cos,sqrt,dist,atan2,atan,pi,degrees
from source import config,write_csv,clamp

def linear(A,b):
    m=[list(row)+[rhs] for row,rhs in zip(A,b)]
    n=len(b)
    for j in range(n):
        k=max(range(j,n),key=lambda i:abs(m[i][j]))
        m[j],m[k]=m[k],m[j]
        if abs(m[j][j])<1e-11:raise ArithmeticError('Singular linkage Jacobian')
        y=m[j][j];m[j]=[a/y for a in m[j]]
        for i in range(n):
            if i!=j:m[i]=[x-m[i][j]*y for x,y in zip(m[i],m[j])]
    return [row[-1] for row in m]
def rot(q):
    r,p,a=q[2:]
    c,s=cos(a),sin(a);u,v=cos(p),sin(p);h,j=cos(r),sin(r)
    return ((c*u,c*v*j-s*h,c*v*h+s*j),(s*u,s*v*j+c*h,s*v*h-c*j),(-v,u*j,u*h))

def pose(h,dz,rack,raw=False):
    lf,lr,lo,uf,ur,uo,ti,to,w,_,_=h
    fixed=[lf,lr,uf,ur,(ti[0],ti[1]+rack,ti[2])]
    lengths=[dist(lo,lf),dist(lo,lr),dist(uo,uf),dist(uo,ur),dist(ti,to)]
    rel=[tuple(a-b for a,b in zip(x,w)) for x in (lo,uo,to)]
    def joints(q):
        R=rot(q);x=w[0]+q[0];y=w[1]+q[1];z=w[2]+dz
        return [(x+R[0][0]*a+R[0][1]*b+R[0][2]*c,
                 y+R[1][0]*a+R[1][1]*b+R[1][2]*c,
                 z+R[2][0]*a+R[2][1]*b+R[2][2]*c) for a,b,c in rel]
    def res(q):
        l,u,t=joints(q)
        return [dist(i,j)-k for i,j,k in zip(fixed,[l,l,u,u,t],lengths)]
    q=[0.,0.,0.,0.,0.]
    for _ in range(18):
        r=res(q);norm=max(map(abs,r))
        if norm<1e-10: break
        jac=[]
        for i in range(5):
            x=q.copy();x[i]+=1e-7
            jac.append([(a-b)*1e7 for a,b in zip(res(x),r)])
        step=linear(zip(*jac),[-x for x in r])
        q=[x+y for x,y in zip(q,step)]
    else: raise ArithmeticError(f'No closure at dz={dz}, rack={rack}')
    R=rot(q);l,u,t=joints(q)
    if raw:
        return ((q[0]+w[0],q[1]+w[1],w[2]+dz),tuple(r[1] for r in R),l,u,fixed[4],t)
    return dict(toe_deg=degrees(atan2(-R[0][1],R[1][1])),
                camber_deg=-degrees(atan2(R[2][1],sqrt(R[1][1]**2+R[0][1]**2))),
                residual_m=norm,track_shift_mm=q[1]*1000,fore_mm=q[0]*1000,
                tie_length_mm=dist(t,fixed[4])*1000)
def sweep(c,d):
    g=c['geometry'];limit=g['study_rack_limit_mm'];out=[]
    for i,ax in enumerate(d['axles']):
        for rack in (range(-limit,limit+1) if i==0 else [0]):
            for z in [-g['rebound_mm'],-20,-10,0,10,20,g['bump_mm']]:
                r=pose(ax,z*.001,rack*.001)
                if r['residual_m']>c['gates']['kc_residual_m']:raise ArithmeticError('Large constraint residual')
                out.append(dict(axle=['front','rear'][i],rack_mm=rack,wheel_z_mm=z,**r))
    steer=[];table={x['rack_mm']:x['toe_deg'] for x in out if x['wheel_z_mm']==0 and x['axle']=='front'}
    for r,fl in table.items():
        fr=-table[-r]; angle=(fl+fr)/2
        if abs(angle)>1e-6:
            rad=g['wheelbase_m']/abs(__import__('math').tan(angle*pi/180))
            di=degrees(atan(g['wheelbase_m']/(rad-g['track_m'][0]/2)))
            do=degrees(atan(g['wheelbase_m']/(rad+g['track_m'][0]/2)))
        else:rad=0;di=do=0
        steer.append(dict(rack_mm=r,handwheel_deg=degrees(r*.001/g['pinion_radius_m']),
                          FL_deg=fl,FR_deg=fr,mean_deg=angle,radius_proxy_m=rad,
                          inner_minus_outer_deg=(fl-fr),ideal_split_deg=di-do))
    return out,steer

def report(c,d,out):
    rows,angles=sweep(c,d)
    write_csv(out/'geometry.csv',rows);write_csv(out/'steering.csv',angles)
    g=c['geometry'];a=atan(g['wheelbase_m']/c['gates']['target_skid_radius_m'])
    nearest=min(angles,key=lambda x:abs(x['mean_deg']-degrees(a)))
    return dict(solved=len(rows),max_residual_m=max(r['residual_m'] for r in rows),
        wheel_travel_screen_mm=g['bump_mm']+g['rebound_mm'],target_steer_deg=degrees(a),
        nearest_rack_mm=nearest['rack_mm'],nearest_mean_deg=nearest['mean_deg'],
        front_bump_toe_deg=max(abs(x['toe_deg']) for x in rows if x['axle']=='front' and x['rack_mm']==0),
        rear_bump_toe_deg=max(abs(x['toe_deg']) for x in rows if x['axle']=='rear'),
        range_covers_target=max(x['mean_deg'] for x in angles)>=degrees(a),
        physical_clearance_verified=False),angles
