from pathlib import Path
from scipy.io import loadmat
import numpy as np
root=Path(__file__).resolve().parents[1]
A=loadmat(root/'F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat',simplify_cells=True)
T=loadmat(root/'race/Trim.mat',simplify_cells=True)
d={}
def export(group,parts):
 for i,p in enumerate(parts):
  k=f"{group}_{i:02}_{p['name']}"
  d[k+'_v']=p['vertices'][p['faces'].astype(int)-1].reshape(-1,3)
  d[k+'_c']=p['color']
export('body',A['bodyParts']+T.get('extras',[]))
export('wheel',T['wheels']);export('scene',A['sceneParts']+A['roadParts']+T['paint'])
np.savez('gp.npz',**d)
