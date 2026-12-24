"""Rebuild optional Explorer visual solids from the project's own body parts and wheel assemblies."""
import sys,json,struct
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.io import loadmat
V=Path(__file__).resolve().parents[1];R=V.parent
sys.path.insert(0,str(R/'tools'))
from fleet import A,D,mat,geometry
from make_explorer import write_stl
M=V/'assets'/'cad';M.mkdir(exist_ok=True)
c=json.loads((R/'FS01.json').read_text())['geometry']
def fit(p):
    x,y,z=p.reshape(-1,3).T
    u=np.clip((x+1.88)/3.40,0,1)
    # One common map for every body colour. Local origin is the physical CG projection.
    xx=(x-1.52)*c['wheelbase_m']/3.40+c['cg_from_front_m']+.18*(np.minimum(0,x+1.88)+np.maximum(0,x-1.52))
    return np.column_stack([xx,y*((1-u)*.575/.78+u*.619/.8),z*(c['tire_radius_m']/.355)]).reshape(-1,3,3)
def tube(a,b,r,n=10):
    a=np.array(a);b=np.array(b);d=b-a;d/=np.linalg.norm(d);ref=[0.,0.,1.] if abs(d[2])<.9 else [1.,0.,0.]
    x=np.cross(d,ref);x/=np.linalg.norm(x);y=np.cross(d,x)
    v=[r*(np.cos(p)*x+np.sin(p)*y) for p in np.arange(n+1)*2*np.pi/n]
    return np.asarray([tri for i,j in zip(v,v[1:]) for tri in ((a+i,a+j,b+j),(a+i,b+j,b+i),(a,a+j,a+i),(b,b+i,b+j))])
body=defaultdict(list);wheel=defaultdict(list)
for a in A['bodyParts']+D['extras']:
    k={10:'paint',11:'accent',12:'livery',15:'metal',17:'white'}.get(mat(a['name']),'carbon')
    v,f=geometry(a,0 if 'Mark' in a['name'] or k=='white' else .009)
    body[k].append(fit(v[f]))
for a in D['wheels']:
    k={'Slick':'rubber','Rim':'rim','CarbonBlades':'spoke','RimMetal':'spoke','CentreLock':'spoke','Hub':'rim','Redline':'band'}.get(a['name'],'letter')
    v,f=geometry(a,.0025)
    wheel[k].append(v[f]*np.array([c['tire_radius_m']/.355,c['tire_width_m']/.324,c['tire_radius_m']/.355]))
# Twin wishbones, steering link, rocker and pushrod terminate behind each rim.
for i,(a,b) in enumerate(zip((.8,-.73),(.619,.575))):
    for side in (-1,1):
        for h in (.16,.294):
            for sgn in (-1,1):
                body['carbon'].append(tube([a+.175*sgn,side*.165,h+.02],[a,side*(b-.084),h],.012))
        body['metal'].append(tube([a,side*(b-.084),.143],[a,side*(b-.084),.317],.016))
        body['metal'].append(tube([a-.065,side*.165,.32],[a,side*(b-.088),.158],.009))
        body['carbon'].append(tube([a-.092,side*.16,.236],[a-.053,side*(b-.081),.253],.009))
        body['livery'].append(tube([a-.08,side*.175,.348],[a+.012,side*.282,.335],.022))
colors={'paint':'182947','accent':'f9bc1d','livery':'ea2148','metal':'85929d','white':'eeeeeb','carbon':'161b23','rubber':'191c22','rim':'292e39','spoke':'777e8b','band':'e62236','letter':'ffd047'}
desc=[]
def save(group,k,v,color):
    out=f'G5_{group}_{k}.stl';write_stl(M/out,np.asarray(v),False)
    desc.append(dict(group=group,name=k,file=out,color=color))
for group,parts in [('body',body),('wheel',wheel)]:
    for k,tri in parts.items():save(group,k,np.concatenate(tri),colors[k])
data=loadmat(V/'assets/Circuit.mat',simplify_cells=True)['arena']
palette=['4d5054','518040','163f2b','e8e8df','131924','ce1b38','fbc539','122239','1886ae','427185','10a58a','8b9298','b5a387','efbc8d','594938','f6741a','58646c','dbe5df','626669','bd3145','214987']
parks=defaultdict(list)
for a in data:
    tri=a['vertices'][a['faces']-1]
    # One colour per visual solid, keep the visible material count modest.
    key=min(palette,key=lambda h: np.linalg.norm(np.array(tuple(bytes.fromhex(h)))/255-a['color']))
    parks[key].append(tri)
for k,v in parks.items():save('venue',k,np.concatenate(v),k)
(M/'manifest.json').write_text(json.dumps(desc,indent=2))
print(len(desc),'Explorer materials',sum(x.stat().st_size for x in M.glob('*.stl')))
