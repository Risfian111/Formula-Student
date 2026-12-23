"""Recolour visual-only GP solids for Multibody Explorer's existing File Solid blocks."""
import numpy as np, re
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree as ET
from scipy.io import loadmat
from make_explorer import write_stl,R,GP
def build():
    dest=GP/'GridScenery';dest.mkdir(exist_ok=True)
    objects=loadmat(R/'race/Circuit.mat',simplify_cells=True)['arena']
    with ZipFile(GP/'sm_car.slx') as f:
        system=ET.fromstring(f.read('simulink/systems/system_343_8172.xml'))
    palette={}
    for b in system.findall('Block'):
        name=b.findtext('.//P[@Name="ExtGeomFileName"]','')
        if not name.startswith('RB_GP_'):continue
        color=np.fromstring(b.findtext('.//P[@Name="GraphicDiffuseColor"]').strip('[]'),sep=' ')
        palette[name]=color
    assert len(palette)==16
    explicit={'518040':'Grass','10a58a':'Lawn_Bright','4d5054':'road','efbc8d':'Crowd_Color','b5a387':'Gravel_Sand',
      'f6741a':'Safety_Orange','e8e8df':'Curbs_White','ce1b38':'Curbs_Red','163f2b':'Foliage_Dark',
      '122239':'Grandstands_Pits','1886ae':'Sponsor_Blue','427185':'Glass_Teal','fdf5cd':'LED_Light','fbc539':'Yellow_Signs',
      '8b9298':'Barriers','a6abb0':'Seats_Silver','131924':'Rubber_Black'}
    sets={k:[] for k in palette}
    for a in objects:
        tri=a['vertices'][a['faces']-1]
        key=explicit.get(a['name'])
        if key=='road':
            write_stl(dest/'CRG_Hockenheim_f.stl',tri,False)
            continue
        name='RB_GP_'+key+'.stl' if key else min(palette,key=lambda n:np.linalg.norm(a['color']-palette[n]))
        sets[name].append(tri)
    for n,v in sets.items():
        assert v,n
        write_stl(dest/n,np.concatenate(v),False)
    print('GP scene',len(sets),'visual solids + 1 road. No changes to the CRG physics data.')
if __name__=='__main__':build()
