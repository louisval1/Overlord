"""Run with blender -b --factory-startup -P rock_variants.py."""
import json
from math import pi, sin, cos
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
earth = [material("Silt", "403933", shade=s) for s in (.5,.7,.86,1,1.15)]
wet = [material("Seep", "4F8A7B", shade=s) for s in (.13,.21,.34,.48)]
for mat in wet:
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .29


def fractures(rng, length, count, stretch, slope):
    # Clip the rectangle to each seed's nearest region in tilted bedding space.
    sites = []
    while len(sites) < count:
        p = Vector((rng.random(), rng.random()*length))
        if all((p-q).length > .145 for q in sites):
            sites.append(p)
    for p in sites:
        poly = [Vector(xy) for xy in ((0,0),(1,0),(1,length),(0,length))]
        for q in sites:
            if p == q:
                continue
            mid = (p+q)*.5
            dx, dy = q-p
            weight = (dy-slope*dx)*stretch**2
            normal = Vector((dx-slope*weight, weight))
            clipped = []
            for i, b in enumerate(poly):
                a = poly[i-1]
                da, db = (a-mid).dot(normal), (b-mid).dot(normal)
                if (da < 0) != (db < 0):
                    clipped.append(a.lerp(b, da/(da-db)))
                if db < 0:
                    clipped.append(b)
            poly = clipped
        yield poly


def build(name, seed):
    rng = Random(seed)
    h = 1.5
    vertices, faces, colors = [], [], []
    hard = name == "hard_rock_b"
    damp = name == "soft_rock_dripping"
    bedded = name == "soft_rock_d"

    def face(points, color):
        start = len(vertices)
        vertices.extend(points)
        faces.append(tuple(range(start, len(vertices))))
        colors.append(color)

    def panel(origin, u, v, length):
        normal = u.cross(v)

        def shard(poly, palette, seep=False):
            points = [origin+x*u+y*v for x,y in poly]
            center = sum(points, Vector())/len(points)
            level = rng.choice((1,2,2,3) if hard else (2,3,3,4))
            # Recess the broken edges while keeping the perimeter flush.
            trench = [p.lerp(center,.055)-normal*.021 for p in points]
            rim = [p.lerp(center,rng.uniform(.15,.29)) for p in points]
            peak = center-normal*rng.uniform(.002,.017)
            for i,p in enumerate(points):
                a,b = rim[i-1],rim[i]
                face([points[i-1],p,trench[i],trench[i-1]],black[0])
                face([trench[i-1],trench[i],b],palette[0])
                face([trench[i-1],b,a],palette[level-1])
                if hard and len(poly)==3:
                    if i==0:
                        face(rim,palette[level])
                    continue
                if not seep:
                    face([a,b,peak],palette[level-(i%3==1)])
                    continue
                # A tapered wet trail runs through a recessed pocket.
                edge = (a+b)*.5-center
                tint = wet[1] if abs(edge.dot(u)) < abs(edge.dot(v))*.62 else slate[2]
                hollow = center-normal*.084
                if tint == wet[1]:
                    face([a,a.lerp(b,.37),hollow],wet[1])
                    face([a.lerp(b,.37),a.lerp(b,.56),hollow],wet[3])
                    face([a.lerp(b,.56),b,hollow],wet[0])
                else:
                    face([a,b,hollow],tint)

            if seep:
                # Suspended limestone teeth, tucked inside the tile envelope.
                for offset,radius,height in ((-.024,.026,.082),(.022,.017,.056)):
                    root = center+offset*u+.064*v-.079*normal
                    tip = root-height*v+.073*normal
                    ring = [root+radius*(cos(i*2*pi/5)*u+.38*sin(i*2*pi/5)*normal)
                            for i in range(5)]
                    face(ring[::-1],slate[1])
                    for i,p in enumerate(ring):
                        face([ring[i-1],p,tip],wet[(1,2,3,2,1)[i]])

        if hard:
            # A forked lode with a tapering spur through the upper beds.
            rows = []
            for j,(left,right,spur) in enumerate((
                    (.61,.72,.83),(.43,.55,.74),(.49,.65,.79),
                    (.27,.39,.74),(.20,.29,.85))):
                y = j*length/4
                rows.append([(x,y+(rng.uniform(-.055,.055) if 0<j<4 else 0))
                             for x in (0,left,right,spur,1)])
            for j,(low,high) in enumerate(zip(rows,rows[1:])):
                for k in range(4):
                    a,b,c,d = low[k],low[k+1],high[k+1],high[k]
                    if k==2 and j==3:
                        p = tuple(.38*x+.62*y for x,y in zip(a,b))
                        q = tuple(.2*x+.8*y for x,y in zip(d,c))
                        shard([a,p,q,d],slate)
                        shard([p,b,c,q],green)
                    elif k==2 and j==2:
                        shard([a,b,c],slate)
                        p = tuple(.38*x+.62*y for x,y in zip(d,c))
                        shard([a,c,p],green)
                        shard([a,p,d],slate)
                    else:
                        shard([a,b,c,d],green if k==1 else slate)
            return

        cells = list(fractures(rng,length,10 if length==1 else 13,
                               2.25 if bedded else .72 if damp else 1.08,
                               -.28 if bedded else .16))
        def clearance(poly):
            c = sum(poly,Vector((0,0)))/len(poly)
            return min(abs((b-poly[i-1]).cross(c-b))/(b-poly[i-1]).length
                       for i,b in enumerate(poly))
        pockets = sorted(cells,key=clearance)[-2:] if damp else []
        for poly in cells:
            palette = earth if not damp and rng.random()<(.32 if bedded else .15) else slate
            shard(poly,palette,poly in pockets)

    x,y,z = Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
    for u in (x,y,-x,-y):
        panel(-.5*u-.5*z.cross(u),u,z,h)
    panel(-.5*(x+y)+h*z,x,y,1)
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


models = [build(name,510+i) for i,name in enumerate(
    ("soft_rock_c","soft_rock_d","soft_rock_dripping","hard_rock_b"))]
for suffix in ("a","b"):
    bpy.ops.import_scene.gltf(filepath=str(OUT/f"soft_rock_{suffix}.glb"))
    models.append(bpy.context.selected_objects[0])

# Mixed cutaway with exposed corners and both original neighbours.
rng = Random(51)
for row, pattern in enumerate((" 102 ","34015","12530"," 0213","  10 ")):
    for col, digit in enumerate(pattern):
        if digit == " ":
            continue
        tile = models[int(digit)].copy()
        scene.collection.objects.link(tile)
        tile.location = (col-2,2-row,0)
        tile.rotation_euler.z = rng.randrange(4)*pi/2
for model in models:
    model.hide_render = True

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
scene.camera.data.ortho_scale = 6.6
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'rock_variants' / 'model-preview.png')
bpy.ops.render.render(write_still=True)



