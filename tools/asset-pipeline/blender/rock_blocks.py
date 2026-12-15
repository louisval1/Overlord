"""Run with blender -b --factory-startup -P rock_blocks.py."""
import json
import struct
from random import Random
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/tiles"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


def material(name, rgb, glow=0, shade=1):
    mat = bpy.data.materials.new(name)
    if not mat.use_nodes:
        mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    color = [((v / 255 + .055) / 1.055) ** 2.4 * shade for v in bytes.fromhex(rgb)] + [1]
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = .48
    if glow:
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = glow
    return mat

slate = [material("Shale", "2A2F36", shade=s) for s in (.56,.85,1.15,1.52,1.93)]
black = [material("Basalt", "1A1A1F", shade=s) for s in (.41,.68,.9,1.18,1.42)]
green = [material("Verdigris", "4F8A7B", shade=s) for s in (.31,.65,1,1.28)]
gold = [material("Gold", "1A1A1F") for i in range(4)]
for mat, strength in zip(gold, (.23,.67,1.25,2.2)):
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Emission Color"].default_value = (0.7454,.3916,.0685,1)
    shader.inputs["Emission Strength"].default_value = strength


def build(name, seed):
    rng = Random(seed)
    h = .3 if name == "rock_stub" else 1.5
    dense = name == "bedrock"
    vein = {"ore_vein": gold, "hard_rock": green}.get(name)
    stone = black if dense else slate
    vertices, faces, colors = [], [], []

    def face(points, color):
        start = len(vertices)
        vertices.extend(points)
        faces.append(tuple(range(start, len(vertices))))
        colors.append(color)

    def panel(origin, u, v, length, rows):
        # Local axes run left to right and bottom to top as seen from outside.
        normal = u.cross(v)

        def point(x, y, depth=0):
            return origin + x*u + y*v - normal*depth

        def shard(poly, mineral=False):
            center = sum(poly, Vector()) / len(poly)
            palette = vein if mineral else stone
            index = rng.choice((1,2,2,3)) if mineral else (
                rng.choice((1,2)) if vein or dense else rng.choice((2,3,3,4)))
            # Keep every outside edge exactly on the tile envelope. Cut the
            # fracture into the surface, leaving an unbroken square perimeter.
            trough = [p.lerp(center,.045) - normal*.016 for p in poly]
            rim = [p.lerp(center,rng.uniform(.13,.27)) for p in poly]
            for i, p in enumerate(poly):
                face([poly[i-1],p,trough[i],trough[i-1]],black[0])
                face([trough[i-1],trough[i],rim[i]],palette[0])
                face([trough[i-1],rim[i],rim[i-1]],palette[max(0,index-1)])
            peak = center - normal*rng.uniform(.002,.018)
            for i, p in enumerate(rim):
                face([rim[i-1],p,peak],palette[index if i != 1 else index-1])

        # A wandering mineral seam splits successive beds of shale.
        lines = []
        for j in range(rows+1):
            y = length*j/rows
            mid = .5 + .32*(j/rows-.5) + (-1)**j*rng.uniform(.06,.17)
            if name == "soft_rock_b":
                mid = 1 - mid
            width = rng.uniform(.09,.21) if vein else 0
            xs = [0,mid-width/2,mid+width/2,1] if vein else [0,mid,1]
            lines.append([point(x,y+(rng.uniform(-.075,.075)*length/rows
                          if 0 < j < rows else 0)) for x in xs])
        for bottom, top in zip(lines,lines[1:]):
            for k in range(len(bottom)-1):
                a,b,c,d = bottom[k],bottom[k+1],top[k+1],top[k]
                if vein and k == 1:
                    shard([a,b,c,d],True)
                elif rng.random() < (.18 if dense else .37):
                    t = rng.uniform(.31,.69)
                    p,q = a.lerp(b,t),d.lerp(c,1-t)
                    # Oblique split; occasionally expose a mineral inclusion.
                    shard([a,p,q,d], bool(vein and k==2 and rng.random()<.23))
                    shard([p,b,c,q], bool(vein and k==0 and rng.random()<.23))
                else:
                    shard([a,b,c,d])

    x,y,z = Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
    for u in (x,y,-x,-y):
        panel(-.5*u-.5*z.cross(u),u,z,h,1 if h<1 else 3 if dense else (3 if name == "soft_rock_b" else 4))
    panel(-.5*(x+y)+h*z,x,y,1,2 if dense else 3)
    face([.5*p for p in (-x-y,-x+y,x+y,x-y)],black[0])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mats = list(dict.fromkeys(colors))
    for mat in mats:
        mesh.materials.append(mat)
    for poly, mat in zip(mesh.polygons,colors):
        poly.material_index = mats.index(mat)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    path = OUT / (name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                              export_format='GLB',export_texcoords=False)
    data = path.read_bytes()
    gltf = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    primitives = gltf['meshes'][0]['primitives']
    access = gltf['accessors']
    tris = sum(access[p['indices']]['count']//3 for p in primitives)
    bounds = [access[p['attributes']['POSITION']] for p in primitives]
    print(name,tris,flush=True)
    assert tris < 1800
    for key, fn, expected in [('min',min,(-.5,0,-.5)),('max',max,(.5,h,.5))]:
        assert all(abs(fn(b[key][i] for b in bounds)-val)<1e-6
                   for i,val in enumerate(expected))
    return obj


for i,name in enumerate(('soft_rock_a','soft_rock_b','rock_stub','hard_rock','bedrock','ore_vein')):
    obj = build(name,42+i)
    across = (i%3-1)*1.38
    back = (1-2*(i//3))*1.32
    obj.location = (across+back,across-back,0)

def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


scene.world = bpy.data.worlds.new("Crypt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.037,.033,.043,1)
for pos,power,size,color in [
        ((-5,-1,2),115,4,(.8,.86,1)),((-3,2,6),490,4,(1,.78,.59)),((1,4,4),320,3,(.78,.82,1)),
        ((-1,-3,5),510,3,(.74,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
    lamp.data.color = color
    aim(lamp,(0,0,1))
bpy.ops.object.camera_add(location=(-5,5,5.75))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,.75))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.95
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)



