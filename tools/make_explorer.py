"""Build the GP presentation input, without modifying either source archive.
Only five graphic subsystem entries are drawn from the matching R2025b model.
The MATLAB launcher must still convert the powertrain and update the diagram.
Rebuild in a *copy* before using the release. Dependencies numpy and scipy.
"""
from pathlib import Path
from zipfile import ZipFile
from io import BytesIO
from xml.etree import ElementTree as E
import numpy as np,struct,re
from scipy.io import loadmat
R=Path(__file__).resolve().parents[1]
H=R/'F1/Hybrid';GP=R/'source/GP'
SYSTEMS=['84_5294_5428_62','84_5294_5428_62_200','84_5294_5428_62_191','84_5294_5428_62_45','343_8172']
KEYS={'simulink/systems/system_'+s+'.xml' for s in SYSTEMS}
def adapt(v):
    # Front axle is x=0 in the chassis. CAD is installed behind a -0.5375 m offset.
    # Map both axles exactly, allow overhangs to extend to clear the FS tyre envelope.
    x,y,z=np.array(v,dtype=float).T
    t=np.clip((x+1.88)/3.40,0,1)
    lateral=(1-t)*(.575/.78)+t*(.619/.8)
    xx=(x-1.52)*.45+.5375+.24*(np.minimum(0,x+1.88)+np.maximum(0,x-1.52))
    return np.column_stack([xx,lateral*y,z*(.23323/.355)])
def write_stl(file,tri,shell=True):
    v=adapt(tri.reshape(-1,3)).reshape(-1,3,3) if shell else tri
    assert np.isfinite(v).all()
    # Test degeneracy at the same precision as the delivered STL.
    v=v.astype('<f4').astype(float)
    n=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]);size=np.linalg.norm(n,axis=1)
    keep=size>1.e-13;v=v[keep];n=n[keep]/size[keep,None]
    rows=np.zeros(len(v),dtype=[('norm','<f4',3),('points','<f4',(3,3)),('attr','<u2')])
    rows['norm']=n;rows['points']=v
    assert np.isfinite(v).all()
    file.write_bytes(b'FormulaLab GP | Visual geometry | metre'.ljust(80,b' ')+struct.pack('<I',len(rows))+rows.tobytes())
def edit(n,raw):
    s=raw.decode()
    if '343_8172' in n:
        def scenery(m):
            block=m[0]
            if 'RB_GP_' not in block:return block
            # Fixed scene parts are purely graphical.
            return block.replace('Name="InertiaType">Custom<','Name="InertiaType">PointMass<').replace('Name="Mass">1<','Name="Mass">0<')
        s=re.sub(r'<Block\s.*?</Block>',scenery,s,flags=re.S)
    else:
        s=re.sub('Name="GraphicOpacity">opc_emblem_(aero|hood)<','Name="GraphicOpacity">0<',s)
    return s.encode()
def main():
    out=GP/'Body';out.mkdir(parents=True,exist_ok=True)
    mat=loadmat(R/'F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat',simplify_cells=True)
    extras=loadmat(R/'race/Trim.mat',simplify_cells=True)['extras']
    names=['FSAE_Body.STL','FSAE_Aero_Surfaces.STL','FSAE_Aero_Brackets.STL','FSAE_Rollbar.STL','FSAE_Seat.STL']
    names+=[f'RBV5_{i+1:02}_'+part['name'].split('_',1)[1]+'.stl' for i,part in enumerate(mat['bodyParts']) if i>=5]
    for i,(nm,a) in enumerate(zip(names,mat['bodyParts'])):
        ts=[a['vertices'][a['faces']-1]]
        for e in extras:
            colour={'YellowCap':2,'Mirror':0,'MirrorStrip':2,'MirrorStem':3,'Helmet':2,'Crown':9,'Visor':3,
                'MarkBYBIT':6,'MarkORACLE':6,'MarkFS01':6}.get(e['name'],5)
            if colour==i:ts.append(e['vertices'][e['faces']-1])
        write_stl(out/nm,np.concatenate(ts))
    with ZipFile(R/'source/FS_R2025b.zip') as template:
        stock=template.read(next(n for n in template.namelist() if n.endswith('/sm_car.slx')))
        # The original ASCII files each have twenty zero-area triangles and
        # non-finite normals. Keep the road coordinates. Do not touch .crg data.
        scenery=GP/'Road';scenery.mkdir(exist_ok=True)
        for fname in ['CRG_Hockenheim_f.stl','CRG_Hockenheim_f_centerline.stl']:
            data=template.read(next(n for n in template.namelist() if n.endswith('/'+fname)))
            rows=[r.split()[1:] for r in data.splitlines() if r.lstrip().startswith(b'vertex ')]
            tri=np.asarray(rows,dtype=float).reshape(-1,3,3)
            write_stl(scenery/fname,tri,False)
    with ZipFile(BytesIO(stock)) as base,ZipFile(H/'sm_car.slx') as visual,ZipFile(GP/'sm_car.slx','w') as target:
        for n in base.namelist():
            b=base.read(n)
            if n in KEYS:
                new=edit(n,visual.read(n))
                before={k.get('SID'):k for k in E.fromstring(b).findall('Block')}
                after={k.get('SID'):k for k in E.fromstring(new).findall('Block')}
                assert before.keys()<=after.keys()
                for sid in after.keys()-before.keys():
                    block=after[sid]
                    assert block.findtext('P[@Name="SourceBlock"]').endswith('/File Solid')
                    assert block.findtext('.//P[@Name="Mass"]')=='0'
                b=new
            target.writestr(base.getinfo(n),b)
if __name__=='__main__':main()
