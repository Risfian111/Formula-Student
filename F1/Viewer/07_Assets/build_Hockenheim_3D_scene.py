"""Export CRG road plus V8 spectator scenery as scene geometry, not Unreal level.
Sources: user-provided MathWorks FS Vehicle Simscape and custom V8 derivatives.
"""
from pathlib import Path
import io
import zipfile
import trimesh
root=Path(__file__).parent
fs=zipfile.ZipFile('/mnt/data/Formula-Student-Vehicle-Simscape-master.zip')
v8=zipfile.ZipFile('/mnt/data/F1_RedBull_V8_FINAL_All_In_One_R2025b.zip')
scene=trimesh.Scene()
roadfile=next(n for n in fs.namelist() if n.endswith('/CRG_Hockenheim_f.stl'))
road=trimesh.load(io.BytesIO(fs.read(roadfile)),file_type='stl')
road.visual.face_colors=[48,49,54,255]
scene.add_geometry(road,geom_name='Hockenheim_F_Asphalt',node_name='Hockenheim_F_Asphalt')
colors={
 'Grass':[34,75,36,255], 'Curbs_Red':[187,27,35,255], 'Curbs_White':[218,221,218,255],
 'Barriers':[133,138,146,255], 'Grandstands_Pits':[18,30,51,255], 'Yellow_Signs':[219,185,42,255],
 'Rubber_Black':[24,25,29,255], 'Safety_Orange':[218,91,28,255], 'Sponsor_Blue':[32,65,116,255],
 'Lawn_Bright':[53,103,48,255], 'Foliage_Dark':[29,75,38,255], 'Gravel_Sand':[143,126,92,255],
 'Glass_Teal':[56,99,116,255], 'Seats_Silver':[174,177,180,255], 'Crowd_Color':[195,82,52,255],
 'LED_Light':[229,225,189,255]
}
for name in [n for n in v8.namelist() if '/CIRCUIT_16_Assets/' in n and n.endswith('.stl')]:
    stl=trimesh.load(io.BytesIO(v8.read(name)),file_type='stl')
    short=Path(name).stem
    col=next((v for key,v in colors.items() if key in short),[100,100,100,255])
    stl.visual.face_colors=col
    scene.add_geometry(stl,geom_name=short,node_name=short)
out=root/'Hockenheim_F_V8_Decor_Concept.glb'
scene.export(out)
print('Exported scenery',out, 'mesh count',len(scene.geometry),'bounds',scene.bounds)
