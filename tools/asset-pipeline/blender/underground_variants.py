"""Run with blender -b --factory-startup -P underground_variants.py."""
import json
import struct
from random import Random
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/tiles/underground"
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
from math import sin, cos, tau

soil = [material("Loam","211F20",shade=s) for s in (.69,.88,1,1.09,1.22,1.48)]
bone = [material("Old ivory","948670",shade=s) for s in (.22,.42,.65)]
water = [material("Seep","4F8A7B",shade=s) for s in (.087,.12,.19,.37)]
for mat in soil+[black[0]]:
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .93
for mat in water:
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .38
X,Y,Z = Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))


def face(points, mat):
    start = len(vertices)
    vertices.extend(points)
    faces.append(tuple(range(start,len(vertices))))
    colors.append(mat)


def bridge(a,b,mat):
    for i in range(len(a)):
        face([a[i-1],a[i],b[i],b[i-1]],mat)


def oval(center,u,v,n=7,jitter=.15):
    return [center+(u*cos(tau*i/n)+v*sin(tau*i/n))*rng.uniform(1-jitter,1+jitter)
            for i in range(n)]


def pebble(p,r,height,palette):
    a = rng.random()*tau
    u = (X*cos(a)+Y*sin(a))*r
    rim = oval(p,u,Z.cross(u)*rng.uniform(.46,.88),rng.choice([5,6,7]))
    cap = [q.lerp(p,.36)+Z*height*.74 for q in rim]
    bridge(rim,cap,palette[0])
    peak = p+Z*height+u*.18
    for i,q in enumerate(cap):
        face([cap[i-1],q,peak],rng.choice(palette[1:]))


def relics(p):
    for dx,dy,a,r in [(-.14,-.09,.48,.133),(-.18,.035,-.22,.087),(.16,-.14,1.3,.074)]:
        c = p+X*dx+Y*dy
        u = X*cos(a)+Y*sin(a)
        v = Z.cross(u)
        last = None
        for t,w in [(-1,.018),(-.87,.026),(-.65,.012),(.72,.01),(.91,.021),(1,.016)]:
            m = c+u*r*t+v*.009*t*t
            row = [m-v*w,m-v*w*.57+Z*.012,m+v*w*.54+Z*.015,m+v*w]
            if last:
                for j,k in enumerate([0,2,1]):
                    face([last[j],row[j],row[j+1],last[j+1]],bone[k])
            else:
                face(row,bone[0])
            last = row
        face(last[::-1],bone[0])
    # Broken calvarium, with a jagged cheek and two dark sockets.
    c = p+X*.107+Y*.084
    rim = [c+x*X+y*Y for x,y in [(-.093,0),(-.07,-.058),(-.032,-.063),
           (-.022,-.089),(.017,-.071),(.05,-.083),(.088,-.018),(.074,.052),
           (.027,.084),(-.053,.071)]]
    cap = [q.lerp(c,.2)+Z*.016 for q in rim]
    bridge(rim,cap,bone[0])
    face(cap,bone[1])
    for x,y,r in [(-.036,-.014,.023),(.03,-.017,.026),(0,-.042,.008)]:
        face(oval(c+X*x+Y*y+Z*.0162,X*r,Y*r*.84),black[1])


def scatter(triangle):
    a,b,c = triangle
    for _ in range(2):
        t = rng.uniform(.15,.8)
        center = a.lerp(b,t).lerp(c,rng.uniform(.12,.68))
        scale = rng.uniform(.03,.105)
        chip = [center.lerp(q,scale)+Z*.00015 for q in triangle]
        face(chip,rng.choice([soil[0],soil[4],soil[5],slate[1]]))


def floor(kind):
    outline = [x*X+y*Y for x,y in [(-.5,-.5),(0,-.5),(.5,-.5),(.5,0),
                                     (.5,.5),(0,.5),(-.5,.5),(-.5,0)]]
    face(outline[::-1],black[2])
    edge = [q+Z*.1 for q in outline]
    bridge(outline,edge,black[2])
    p = X*rng.uniform(-.073,.073)+Y*rng.uniform(-.06,.06)+Z*.083
    bed = [p+Vector((q.x,q.y,0))*rng.uniform(.49,.72) for q in outline]
    for i,q in enumerate(edge):
        scatter([edge[i-1],q,bed[i]])
        scatter([edge[i-1],bed[i],bed[i-1]])
        face([edge[i-1],q,bed[i]],soil[2])
        face([edge[i-1],bed[i],bed[i-1]],rng.choice(soil[2:4]))
    face(bed,soil[2])
    if kind == 'wet':
        # Water fills the low spot. Short broken highlights follow the bank.
        c = p+Z*.008
        pool = oval(c,X*.326,Y*.191,15,.31)
        inner = [q.lerp(c,.15) for q in pool]
        bridge(pool,inner,water[0])
        face(inner,water[1])
        for i in (2,3,7,10,11,12):
            a,b = inner[i-1]+Z*.0002,inner[i]+Z*.0002
            face([a,b,b.lerp(c+Z*.0002,.049)],water[3])
    elif kind == 'bones':
        relics(p)
    elif kind == 'b':
        for poly in [[(-.24,-.19),(.023,-.2),(-.037,-.061),(.01,.033),(-.217,.106)],
                     [(.042,-.201),(.208,-.158),(.22,.005),(.025,.028),(-.021,-.063)],
                     [(-.204,.125),(.011,.048),(.116,.21),(-.146,.226)],
                     [(.034,.044),(.218,.021),(.192,.169),(.14,.202)]]:
            rim = [p+X*x+Y*y for x,y in poly]
            center = sum(rim,Vector())/len(rim)
            cap = [q.lerp(center,.096)+Z*rng.uniform(.011,.017) for q in rim]
            bridge(rim,cap,slate[0])
            face(cap,rng.choice(slate[1:3]))
    occupied = []
    count = dict(a=19,b=9,c=30,wet=8,rubble=15,bones=7)[kind]
    for i in range(count):
        r = rng.uniform(.012,.042)
        if kind == 'rubble' and i<7:
            r = .105-i*.009
        if kind == 'c':
            r *= .69
        for _ in range(100):
            offset = X*rng.uniform(-.28,.28)+Y*rng.uniform(-.28,.28)
            if kind in ('wet','bones','b') and offset.length < .237+r:
                continue
            if all((offset-q).length > (s+r)*.94 for q,s in occupied):
                occupied.append((offset,r))
                pebble(p+offset,r,min(.017,r*.48),rng.choice([slate[:3],soil[2:],slate[:4]]))
                break
    if kind == 'c':
        for _ in range(42):
            q = p+X*rng.uniform(-.23,.23)+Y*rng.uniform(-.21,.21)+Z*.0003
            face(oval(q,X*.012,Y*.006,4),soil[5])


def rock(kind):
    damp = kind == 'soft_rock_dripping'
    hard = kind == 'hard_rock_b'

    def panel(origin,u,v,height):
        normal = u.cross(v)
        def point(x,y,d=0):
            return origin+u*x+v*y-normal*d

        # Clip each fracture to its neighbours, stretching the beds for shale.
        rows = (4 if kind=='soft_rock_d' else 3) if height>1 else 2
        sites = [Vector(((i+rng.uniform(.12,.88))/3,(j+rng.uniform(.1,.9))*height/rows))
                 for j in range(rows) for i in range(3)]
        for index,site in enumerate(sites):
            poly = [Vector(t) for t in [(0,0),(1,0),(1,height),(0,height)]]
            for other in sites:
                if other == site:
                    continue
                mid = (other+site)/2
                axis = other-site
                if kind=='soft_rock_d':
                    axis.y *= 3
                clipped = []
                for i,b in enumerate(poly):
                    a = poly[i-1]
                    s,t = (a-mid).dot(axis),(b-mid).dot(axis)
                    if (s<0)!=(t<0):
                        clipped.append(a.lerp(b,s/(s-t)))
                    if t<0:
                        clipped.append(b)
                poly = clipped
            c = sum(poly,Vector((0,0)))/len(poly)
            edge = [point(*q) for q in poly]
            trough = [point(*q.lerp(c,.055),.034) for q in poly]
            depth = .032 if damp else rng.uniform(.001,.014)
            rim = [point(*q.lerp(c,.21),depth) for q in poly]
            bridge(edge,trough,black[0])
            bridge(trough,rim,slate[0])
            shade = rng.choice([1,2] if hard else [2,3,3,4])
            peak = point(*c,depth)
            for i,b in enumerate(rim):
                face([rim[i-1],b,peak],slate[shade-(i%3==0)])
            if hard or (damp and index%3==1):
                # Forked mineral threads run across individual facets.
                k = max(range(len(poly)),key=lambda j: poly[j].y)
                a = rim[k]
                b = min(rim,key=lambda q:q.dot(v))
                lift = normal*.0006
                m = peak+lift
                for layer,(tip,w) in enumerate([(a,.041 if hard else .02),(b,.025),(rim[k-2],.012)]):
                    side = normal.cross(tip-peak).normalized()*w
                    offset = normal*layer*.0002
                    face([m-side+offset,tip+lift+offset,m+side+offset],
                         green[2] if hard else water[3])
            if damp and index%3==1:
                for shift,size in [(0,.024),(.042,.017)]:
                    root = peak+u*shift+v*.045+normal*.004
                    ring = oval(root,u*size,normal*size*.95,5,.08)
                    tip = root-v*size*4.5+normal*.02
                    face(ring[::-1],slate[3])
                    for i,q in enumerate(ring):
                        face([ring[i-1],q,tip],rng.choice([slate[2],slate[3],water[2]]))

    for u in (X,Y,-X,-Y):
        panel(-.5*u-.5*Z.cross(u),u,Z,1.5)
    panel(-.5*(X+Y)+Z*1.5,X,Y,1)
    face([.5*q for q in (-X-Y,-X+Y,X+Y,X-Y)],black[0])


def export(name,h):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mats = list(dict.fromkeys(colors))
    for mat in mats:
        mesh.materials.append(mat)
    for poly, mat in zip(mesh.polygons,colors):
        poly.material_index = mats.index(mat)
    mesh.update()
    if h == .1:
        # Identical upward normals along all edges, even after quarter turns.
        normals = []
        for poly,mat in zip(mesh.polygons,colors):
            ground = mat in soil and poly.normal.z > .98
            poly.use_smooth = ground
            normals.extend([Z if ground else poly.normal]*len(poly.vertices))
        mesh.normals_split_custom_set(normals)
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
    assert tris < (800 if h == .1 else 1800)
    for key, fn, expected in [('min',min,(-.5,0,-.5)),('max',max,(.5,h,.5))]:
        assert all(abs(fn(b[key][i] for b in bounds)-val)<1e-6
                   for i,val in enumerate(expected))
    return obj




floors = ['dug_floor_'+s for s in ('a','b','c','wet','rubble','bones')]
rocks = ['soft_rock_c','soft_rock_d','soft_rock_dripping','hard_rock_b']
models = {}
for i,name in enumerate(floors+rocks):
    vertices,faces,colors = [],[],[]
    rng = Random(4900+i)
    if name in floors:
        floor(name[10:])
        models[name] = export(name,.1)
    else:
        rock(name)
        models[name] = export(name,1.5)

rng = Random(49)
for y,row in enumerate(['201043','140210','032154','412302','203041','152420',
                        '012103','320210']):
    for x,key in enumerate(row):
        name = (floors if y<6 else rocks)[int(key)]
        obj = bpy.data.objects.new(name,models[name].data)
        scene.collection.objects.link(obj)
        obj.location = (x-2.5,y-3.5,0)
        obj.rotation_euler.z = rng.randrange(4)*tau/4
for obj in models.values():
    bpy.data.objects.remove(obj,do_unlink=True)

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
bpy.ops.object.camera_add(location=(10,-10,10.8))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,.8))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 10.7
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1440
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)
