"""Build a 2026-style wheelbase-correct visual concept from V8 CAD layers.
The project must NOT claim this is a team-supplied authentic F1 CAD mesh.
Run with Python + trimesh; final GLB is already bundled.
"""
from pathlib import Path
import numpy as np
import trimesh

OUT=Path(__file__).parent
reference=OUT/'F1_RedBull_V8_Reference.glb'
sc=trimesh.load(reference,force='scene')
new=trimesh.Scene()
wb_old=1.53
wb_new=3.40
for name, geom in sc.geometry.items():
    gm=geom.copy()
    v=gm.vertices.copy()
    x=v[:,0].copy()
    v[:,0]=np.where(x>=0, x*.58, np.where(x>=-wb_old,x*(wb_new/wb_old), x-(wb_new-wb_old)))
    v[:,1]*=.88
    gm.vertices=v
    new.add_geometry(gm,geom_name=f'Body_{name}',node_name=f'Body_{name}')

wheel_specs=[('FL',0.,+.80,.355,.29),('FR',0.,-.80,.355,.29),
             ('RL',-3.40,+.78,.355,.33),('RR',-3.40,-.78,.355,.33)]
for name,x,y,R,width in wheel_specs:
    tire=trimesh.creation.cylinder(radius=R,height=width,sections=64)
    tire.apply_transform(trimesh.transformations.rotation_matrix(np.pi/2,[1,0,0]))
    tire.apply_translation([x,y,R])
    tire.visual.face_colors=[24,25,29,255]
    new.add_geometry(tire,geom_name=f'Wheel_{name}_Tire',node_name=f'Wheel_{name}_Tire')
    # yellow side ring (small cylinder disc edge), a low-poly indicator only
    for side in [-1,1]:
        face=trimesh.creation.cylinder(radius=R*.83,height=.009,sections=64)
        face.apply_transform(trimesh.transformations.rotation_matrix(np.pi/2,[1,0,0]))
        face.apply_translation([x,y+side*(width/2-.010),R])
        face.visual.face_colors=[209,179,50,255]
        new.add_geometry(face,geom_name=f'Wheel_{name}_GoldMark_{side:+d}',node_name=f'Wheel_{name}_GoldMark_{side:+d}')
        hub=trimesh.creation.cylinder(radius=R*.37,height=.013,sections=40)
        hub.apply_transform(trimesh.transformations.rotation_matrix(np.pi/2,[1,0,0]))
        hub.apply_translation([x,y+side*(width/2-.004),R])
        hub.visual.face_colors=[51,57,64,255]
        new.add_geometry(hub,geom_name=f'Wheel_{name}_Hub_{side:+d}',node_name=f'Wheel_{name}_Hub_{side:+d}')
new.export(OUT/'F1_2026_3p40m_Concept.glb')
print('Exported 2026-style concept (body mesh warped V8, not authentic CAD):',new.bounds)
