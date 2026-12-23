"""Indexed multi-level car meshes shared by the race views."""
import sys, numpy as np
from pathlib import Path
from scipy.io import savemat,loadmat
from collections import defaultdict
import json,zlib
R=Path(__file__).resolve().parents[1]
A=loadmat(R/'F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat',simplify_cells=True)
D=loadmat(R/'race/Trim.mat',simplify_cells=True)
def geometry(p,eps):
    v=p['vertices'].astype('f4');f=p['faces'].astype(int)-1
    if eps:
        bins,k,ids=np.unique(np.round(v/eps),axis=0,return_index=True,return_inverse=True)
        ids=ids.ravel();v=np.column_stack([np.bincount(ids,weights=c)/np.bincount(ids) for c in v.T]).astype('f4')
        f=ids[f];f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]
        _,k=np.unique(np.sort(f,axis=1),axis=0,return_index=True);f=f[k]
    else:
        v,ids=np.unique(v,axis=0,return_inverse=True);f=ids.ravel()[f]
    return v,f
def mat(name):
    if name in ('Body_Navy','Body_BrightBlue','Mirror','Crown'):return 10
    if name in ('Body_Yellow','YellowCap','Body_Gold','MirrorStrip','Helmet'):return 11
    if name in ('Body_Red','RedFlash','Mark1','FlapTrim','MarkRedBull','Redline'):return 12
    if name in ('Slick','Rim','CarbonBlades'):return 14
    if name in ('Body_Silver','RimMetal','CentreLock','Hub'):return 15
    if name=='Visor':return 16
    if name=='Body_White' or name.startswith('Mark'):return 17
    return 13
def main():
    native={};buf=bytearray();spec=[]
    for lod,eps in enumerate([.0,.022,.064,.108]):
        for group,parts in [('body',A['bodyParts']+D['extras']),('wheel',D['wheels'])]:
            objs=[];os=[];offset=0;simple=defaultdict(list)
            for a in parts:
                name=str(a['name']);material=mat(name)
                if lod>0 and (name.startswith('Mark') or name=='YellowLetter' or name=='Body_White'):continue
                if lod>1 and name in ('Body_Driver','MirrorStrip','MirrorStem','RedFlash','FlapTrim','CarbonBlades','RimMetal','Body_Silver'):continue
                v,f=geometry(a,eps*(.58 if group=='wheel' else 1))
                if not len(f):continue
                c=np.rint(np.asarray(a['color'])*255).astype('u1')
                q=np.zeros(len(v),dtype=np.dtype([('v','<5f4'),('c','4u1')]))
                q['v'][:,:3]=v;q['c'][:,:3]=c;q['c'][:,3]=material
                objs.append(q);os.append(f+offset);offset+=len(v)
                if lod==1:
                    simple[(material,tuple(c))].append(v[f])
            raw=np.concatenate(objs);faces=np.concatenate(os).astype('<u4')
            buf.extend(raw.tobytes());buf.extend(faces.tobytes())
            spec.append([group,lod,len(raw),faces.size])
            if lod==1:
                cell=np.empty((1,len(simple)),object)
                for i,((m,c),vv) in enumerate(simple.items()):
                    pts,inv=np.unique(np.concatenate(vv).reshape(-1,3),return_inverse=True,axis=0)
                    cell[0,i]=dict(material=m,vertices=pts,faces=inv.reshape(-1,3).astype('i4')+1,color=np.asarray(c).astype(float)/255.)
                native[group]=cell
    savemat(R/'race/Fleet.mat',native,do_compression=True)
    (R/'race/fleet.json').write_text(json.dumps(spec))
    (R/'race/fleet.deflate').write_bytes(zlib.compress(buf,8))
    print(spec)
if __name__=='__main__':main()
