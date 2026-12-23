"""Compile the offline player. No third-party JS; requires numpy and scipy at build time only."""
import csv,json,base64
import numpy as np
from pathlib import Path
from scipy.io import loadmat
ROOT=Path(__file__).resolve().parents[1]
def enc(blob):return base64.b64encode(blob).decode()
def add(g,parts):
    items=[]
    for p in parts:
        v=np.array(p['vertices'],np.float32)
        idx=(np.asarray(p['faces']).astype(np.int32)-1).ravel()
        assert idx.min()>=0 and idx.max()<len(v)
        unique,back=np.unique(v,return_inverse=True,axis=0)
        idx=back.reshape(-1)[idx]
        t='<u2' if len(unique)<65536 else '<u4'
        items.append([str(p['name']),np.round(p['color'],5).tolist(),enc(unique.astype('<f4').tobytes()),enc(idx.astype(t).tobytes()),t=='<u4'])
    g.append(items)
def main():
    race=ROOT/'race';v=loadmat(ROOT/'F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat',simplify_cells=True)
    t=loadmat(race/'Trim.mat',simplify_cells=True)
    g=[]
    add(g,v['roadParts']+v['sceneParts']+t['paint'])
    add(g,v['bodyParts']+t['extras'])
    add(g,t['wheels'])
    html=(ROOT/'tools/web.tpl').read_text(encoding='utf8')
    csv=(ROOT/'examples/GrandPrix.csv').read_text(encoding='utf8')
    xy=np.round(v['centerlineXY'].astype(float),5).tolist()
    html=html.replace('__TRACK_DATA__',json.dumps(xy,separators=(',',':'))).replace('__PACK__',json.dumps(g,separators=(',',':'))).replace('__SAMPLES__',json.dumps(csv))
    license_text=(ROOT/'source/LICENSE.md').read_text(encoding='utf8')
    html=html.replace('</html>','<!-- FormulaLab FS01, MATLAB / Simscape companion.\n'+license_text+'-->\n</html>')
    (race/'GrandPrix.html').write_text(html,encoding='utf8')
if __name__=='__main__':main()
