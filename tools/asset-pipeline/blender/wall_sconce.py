"""Build with Blender 5.3 -b --factory-startup -P wall_sconce.py."""
import json
import struct
import sys
from pathlib import Path
from math import cos, sin

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

scene = b.scene
out = b.ROOT / "assets/models/lamps"
out.mkdir(parents=True, exist_ok=True)
axis = .165
# AR-019 centre candle, with staggered wax caps to avoid coplanar faces.
b.taper(0,axis,1.7,.008,.03,b.fire,.019)
b.taper(0,axis,1.73,.019,.045,b.fire)
b.part("flame")
b.taper(0,axis,1.545,.033,.145,b.paper,.033*.93,9)
b.taper(0,axis,1.685,.006,.024,b.black,.006,4)
for angle,length in [(0,.052),(1.8,.074),(3.6,.042)]:
    x,y = .03*cos(angle),axis+.03*sin(angle)
    b.taper(x,y,1.692-length,.006,length,b.paper,.008,5)
    b.taper(x,y,1.692,.008,.003,b.paper,.005,5)

# Forged escutcheon with pointed ends and a raised spine.
outline = [(0,-.175),(.05,-.121),(.05,-.058),(.128,-.04),
           (.15,0),(.128,.04),(.05,.058),(.05,.087),(0,.137)]
outline += [(-x,z) for x,z in outline[-2:0:-1]]
for scale,y,d,mat in [(1,.009,.018,b.black),(.92,.02,.008,b.slate)]:
    b.relief([(x*scale,1.6+z*scale) for x,z in outline],y,d,mat)
b.panel(0,.027,1.584,.067,.223,.012,b.black,.03)
for x,z in [(-.109,1.6),(.109,1.6),(0,1.695),(0,1.464)]:
    b.disc(x,.032,z,.019,.008,b.black,8)
    b.disc(x,.039,z,.012,.009,b.edge,6)

# Bent strap, extruded across the width of the lamp.
strap = [(.025,1.48),(.065,1.48),(.139,1.511),(.183,1.511),
         (.183,1.532),(.134,1.532),(.06,1.501),(.025,1.501)]
b.solid((0,0,0),strap,.04,b.slate,Matrix(((0,0,1),(1,0,0),(0,1,0))))
b.taper(0,axis,1.49,.012,.026,b.black,.029,8)
# Continuous faceted bowl, rolled lip and recessed drip tray.
profile = [(.033,1.523),(.074,1.542),(.085,1.561),(.085,1.571),
           (.076,1.571),(.066,1.553),(.039,1.545)]
rings = []
for radius,z in profile:
    start = len(b.verts)
    rings.append(list(range(start,start+12)))
    b.verts.extend(Vector((x,axis+y,z)) for x,y in b.circle(radius,12))
b.face(rings[0][::-1],b.black)
for lower,upper,mat in zip(rings,rings[1:],[b.black,b.slate,b.edge,b.edge,b.slate,b.black]):
    for i in range(12):
        b.face([lower[i-1],lower[i],upper[i],upper[i-1]],mat)
b.face(rings[-1],b.black)
b.taper(0,axis,1.54,.041,.021,b.slate,.039,12)
b.part("wall_sconce")


def mesh_object(batch, name, pivot=(0,0,0)):
    _,vertices,faces,colors = batch
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([v-Vector(pivot) for v in vertices],[],faces)
    materials = list(dict.fromkeys(colors))
    for mat in materials:
        mesh.materials.append(mat)
    for poly,mat in zip(mesh.polygons,colors):
        poly.material_index = materials.index(mat)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    obj.location = pivot
    return obj


root = mesh_object(b.parts[1],"wall_sconce")
flame = mesh_object(b.parts[0],"flame",(0,axis,1.7))
flame.parent = root
for obj in (root,flame):
    obj.select_set(True)
path = out / "wall_sconce.glb"
bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                          export_format='GLB',export_texcoords=False)
data = path.read_bytes()
gltf = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
counts = {m['name']:sum(gltf['accessors'][p['indices']]['count']//3
                        for p in m['primitives']) for m in gltf['meshes']}
print("triangles",counts)
assert set(counts) == {"wall_sconce","flame"} and sum(counts.values()) < 1800

# Preview only. Staggered cellar courses behind the wall plane.
bricks = [b.material("Cellar brick "+str(i),"8A3B2E",shade=k)
          for i,k in enumerate((1,.79,.91,1.08,.85))]
b.box(0,-.065,1.6,2,.08,2,b.black)
for row in range(-5,6):
    for col in range(-4,5):
        x = col*.32 + (row%2)*.16 - .072
        mat = bricks[(row*3+col*2+row*row)%5]
        b.panel(x,-.028,1.6+row*.138,.313,.131,.056,mat,.009)
b.part("wall")
mesh_object(b.parts[-1],"wall")
scene.world = bpy.data.worlds.new("Crypt")
scene.world.color = (.037,.033,.043)
target = Vector((0,.083,1.596))
for pos,power,size,color in [
        ((-.6,.7,2.5),14,.8,(1,.81,.63)),
        ((.7,.45,2),9,.55,(.78,.82,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,size,color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='POINT',location=(0,axis,1.74))
lamp = bpy.context.object.data
lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.345,.063),3,.045
bpy.ops.object.camera_add(location=target+Vector((-1,1,1)))
scene.camera = bpy.context.object
scene.camera.rotation_euler = (target-scene.camera.location).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = .55
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(out / 'model-preview.png')
bpy.ops.render.render(write_still=True)
