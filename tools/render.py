import bpy,math,bmesh,numpy as np,os,sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=int(os.getenv("NS","182"));s.cycles.max_bounces=3;s.cycles.use_denoising=False
s.render.resolution_x=int(os.getenv("WIDTH","1680"));s.render.resolution_y=round(s.render.resolution_x*9/16);s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
s.world=bpy.data.worlds.new("sky");s.world.use_nodes=True
nodes=s.world.node_tree.nodes;sky=nodes.new('ShaderNodeTexSky');sky.sky_type='NISHITA';sky.sun_elevation=.71;sky.sun_rotation=.64;sky.sun_size=.13;sky.sun_intensity=.75
s.world.node_tree.links.new(sky.outputs[0],nodes['Background'].inputs[0]);nodes['Background'].inputs[1].default_value=.20
s.view_settings.exposure=-.06
d=np.load('gp.npz')
def shader(name,c):
 m=bpy.data.materials.new(name);m.use_nodes=True
 n=m.node_tree.nodes['Principled BSDF'];rgb=np.power(np.array(c),2.15)
 n.inputs['Base Color'].default_value=(*rgb,1)
 n.inputs['Roughness'].default_value=.74 if 'scene' in name else .52 if 'Slick' in name else .28
 n.inputs['Metallic'].default_value=.1 if name.startswith('wheel') else .29 if name.startswith('body') else .0
 if name.endswith('Navy'):n.inputs['Coat Weight'].default_value=.38
 if 'AsphaltRoad' in name or 'Slick' in name:
  nodes=m.node_tree.nodes;l=m.node_tree.links
  pos=nodes.new('ShaderNodeNewGeometry');tex=nodes.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=80 if 'Slick' in name else 55
  l.new(pos.outputs['Position'],tex.inputs['Vector'])
  bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.19;bump.inputs['Distance'].default_value=.004
  l.new(tex.outputs[0],bump.inputs['Height']);l.new(bump.outputs[0],n.inputs['Normal'])
  a=nodes.new('ShaderNodeValToRGB');a.color_ramp.elements[0].color=(*(rgb*.12),1);a.color_ramp.elements[1].color=(*(rgb*1.9),1)
  l.new(tex.outputs[0],a.inputs[0]);l.new(a.outputs[0],n.inputs['Base Color'])
 return m
def object_for(name,v,c):
 m=bpy.data.meshes.new(name)
 m.from_pydata(v.tolist(),[],np.arange(len(v)).reshape(-1,3).tolist())
 m.update()
 if not name.startswith('scene'):
  bm=bmesh.new();bm.from_mesh(m)
  bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.00001)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
  for f in bm.faces:f.smooth=True
  for e in bm.edges:
   if e.is_manifold and e.calc_face_angle()>.51:e.smooth=False
  bm.to_mesh(m);bm.free()
 ob=bpy.data.objects.new(name,m);s.collection.objects.link(ob)
 ob.data.materials.append(shader(name,c));return ob
p=float(os.getenv('AT','14'));y=-.32;z=.013
for key in d.files:
 if not key.endswith('_v'):continue
 name=key[:-2];v=d[key];c=d[name+'_c']
 ob=object_for(name,v,c)
 if key.startswith('body'):ob.location=(p,y,z)
 if key.startswith('wheel'):
  for j,(a,b) in enumerate([(1.52,.80),(1.52,-.80),(-1.88,.78),(-1.88,-.78)]):
   o=ob if j==0 else ob.copy()
   if j:s.collection.objects.link(o)
   o.location=(p+a,y+b,.355+z);o.rotation_euler.y=.34 if j<2 else -.42
bpy.ops.mesh.primitive_plane_add(size=5000,location=(0,0,-.16))
bpy.context.object.data.materials.append(shader('scene_grass',(.26,.40,.19)))
cam=bpy.data.cameras.new('camera');co=bpy.data.objects.new('camera',cam);s.collection.objects.link(co);s.camera=co
co.location=(p+5.28,y-5.68,1.80)
co.rotation_euler=(Vector((p+.1,y,.49))-co.location).to_track_quat('-Z','Y').to_euler();cam.lens=47
cam.dof.use_dof=True;cam.dof.focus_distance=7.38;cam.dof.aperture_fstop=4.5
s.render.filepath=os.path.abspath(os.getenv('FILE','FS01_GrandPrix.png'))
bpy.ops.render.render(write_still=True)
