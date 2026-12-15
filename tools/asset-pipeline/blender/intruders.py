"""Blender 5.3 -b --factory-startup --python-exit-code 1 -P intruders.py"""
import json
import struct
import sys
from pathlib import Path
from math import sin, cos, pi, radians
import bpy
from mathutils import Vector, Matrix, Euler

sys.path.insert(0, str(Path(__file__).resolve().parent))
from crew_rig import build_rig, SIDES

OUT = Path(__file__).resolve().parents[3] / 'assets/models/units/intruders'
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
rig = build_rig()
materials = {}
for key, rgb in dict(slate='2A2F36', soot='1A1A1F', fold='383F49', trim='505660',
                     red='8A3B2E', darkred='612924', gilt='E0A84A', rope='967047',
                     sack='C9B48A', buckle='4F8A7B', steel='96908A').items():
    mat = materials[key] = bpy.data.materials.new(key)
    mat.use_nodes = True
    shader = mat.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
    shader.inputs['Roughness'].default_value = .72

parts = []
verts, faces, colors = [], [], []
identity = Matrix.Identity(4)


def loft(rows, color, n=8, transform=identity):
    start = len(verts)
    for k, (z, rx, ry, x, y) in enumerate(rows):
        for i in range(n):
            a = (i+.5)*2*pi/n
            verts.append(transform @ Vector((x+rx*cos(a), y+ry*sin(a), z)))
            if k:
                j = start+(k-1)*n+i
                h = start+(k-1)*n+(i+1)%n
                faces.append((j,h,h+n,j+n))
    faces.extend([range(start+n-1,start-1,-1),range(len(verts)-n,len(verts))])
    colors.extend([color]*(len(faces)-len(colors)))


def bar(a,b,r,color,n=6,end=None):
    d = Vector(b)-Vector(a)
    m = Matrix.Translation(a) @ d.to_track_quat('Z','Y').to_matrix().to_4x4()
    loft([(0,r,r,0,0),(d.length,end or r,end or r,0,0)],color,n,m)


def finish(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    keys = list(dict.fromkeys(colors))
    for key in keys:
        mesh.materials.append(materials[key])
    for poly, color in zip(mesh.polygons,colors):
        poly.material_index = keys.index(color)
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    parts.append(obj)
    verts.clear()
    faces.clear()
    colors.clear()


def rotation(x=0,y=0,z=0):
    return Euler(tuple(map(radians,(x,y,z))), 'XYZ').to_matrix().to_4x4()


def pose(state):
    bound = state == 'bound'
    sling = state == 'carried'
    prone = state == 'downed'
    strike = state == 'strike'
    stride = dict(walk_a=1,walk_b=-1,strike=.85).get(state,0)
    for bone in rig.pose.bones:
        bone.matrix_basis = identity

    def turn(name,*angles):
        bone = rig.pose.bones[name]
        axes = bone.bone.matrix_local.to_quaternion().to_matrix().to_4x4()
        bone.matrix_basis = axes.transposed() @ rotation(*angles) @ axes

    if prone or sling:
        turn('root',-90,0,-90 if sling else 0)
    lean = -28 if bound else -26 if sling else -12 if strike else -4
    turn('spine',lean,0,-34 if strike else 0)
    turn('head',-18 if bound or sling else 5,0,62 if prone else 20 if strike else -5)
    for s, side in SIDES:
        step = s*stride
        thigh = 21 if bound else 58 if sling else 25 if prone else 27*step
        turn('thigh'+side,thigh,-s*6 if prone else 0)
        turn('shin'+side,-110 if bound else -20 if sling or prone else -5)
        turn('foot'+side,0 if bound else -40 if prone or sling else 5-thigh)
        arm = 40 if bound else 75 if sling else 10+s*10 if prone else -24*step
        if strike and s == 1:
            arm = 96
        turn('arm'+side,arm,0,s*(32 if bound else -16 if prone else 0))
        turn('forearm'+side,22 if bound else 5 if sling or prone else 12,
             0,s*26 if bound else 0)
    bpy.context.view_layer.update()
    return {b.name:b.matrix @ b.bone.matrix_local.inverted() for b in rig.pose.bones}


def figure(name,state,burglar):
    m = pose(state)
    bound = state == 'bound'
    chest = m['spine']
    head = m['head']
    compact = state in ('carried','downed','bound')
    loft([(.48,.28,.19,0,0),(.59,.29,.2,0,0),(.81,.22,.16,0,0)],'soot',8,m['hips'])
    loft([(.62,.24,.19,0,0),(.97,.3,.205,0,.02),(1.14,.18,.15,0,.04)],'slate',8,chest)
    loft([(.69,.26,.2,0,0),(.765,.25,.2,0,0)],'soot',8,chest)
    bar(chest @ Vector((0,.17,.73)),chest @ Vector((0,.211,.73)),.052,'buckle',4)
    # Split cloak panels, shortened over folded legs.
    for s in (-1,1):
        hem = (.55 if compact else .205)+s*.035
        loft([(hem,.17,.04,s*.16,-.283),(.71,.18,.064,s*.145,-.21),
              (1.04,.19,.114,s*.132,-.13),(1.13,.14,.09,s*.105,-.09)],'slate',6,chest)
    loft([(.91,.412,.253,0,-.03),(1.06,.373,.239,0,0),
          (1.15,.22,.183,0,.025)],'fold',10,chest)
    loft([(1.01,.18,.19,0,.1),(1.11,.34,.302,0,.057),
          (1.21,.266,.237,0,.045)],'red' if burglar else 'slate',10,chest)
    if burglar:
        loft([(1.04,.26,.245,0,.086),(1.09,.345,.315,0,.06)],'darkred',8,chest)
        for s in (-1,1):
            loft([(.73+s*.079,.035,.022,.1+s*.15,-.31),(.93,.067,.03,.1+s*.08,-.27),
                  (1.15,.055,.044,.1,-.2)],'red',5,chest)
    # AR-029's swept peak, or a narrower plain traveller's hood.
    loft([(1.12,.247,.23,0,.055),(1.31,.32,.302,0,.047),
          (1.5,.28,.254,0,.029),(1.61,.16,.158,.02,-.065),
          (1.7,.032,.037,.07,-.238) if burglar else (1.67,.102,.098,0,-.065)],'slate',10,head)
    front = head @ Matrix.Translation((0,.29,1.317)) @ rotation(-90)
    loft([(-.107,.299,.228,0,0),(.081,.252,.2,0,0),(.105,.221,.17,0,0)],'fold',10,front)
    loft([(.104,.222,.171,0,0),(.111,.191,.143,0,0)],'soot',10,front)
    for s, side in SIDES:
        loft([(.111,.043,.012,s*.078,.012),(.115,.04,.01,s*.078,.012)],'sack',5,front)
        x = s*.137
        def limb(key,a,b,r,color,end=None,n=6):
            bone = m[key+side]
            bar(bone @ Vector(a),bone @ Vector(b),r,color,n,end)
        limb('thigh',(x,0,.64),(x,.026,.33),.127,'fold',.102)
        limb('shin',(x,.024,.406),(x,0,.085),.11,'soot',.086)
        limb('shin',(x,.02,.278),(x,.023,.34),.117,'slate')
        loft([(0,.116,.177,x,.057),(.05,.126,.19,x,.057),(.169,.093,.09,x,0)],'soot',6,m['foot'+side])
        limb('arm',(s*.258,.023,1.068),(s*.35,.04,.758),.123,'slate',.093)
        limb('forearm',(s*.346,.035,.825),(s*.35,.12,.58),.099,'fold',.073)
        glove = 'gilt' if s==1 and not burglar else 'soot'
        limb('forearm',(s*.35,.095,.661),(s*.35,.113,.615),.09,glove)
        limb('hand',(s*.35,.112,.629),(s*.35,.164,.502),.086,glove,.068)
        limb('hand',(s*.303,.156,.593),(s*.284,.207,.544),.04,glove)
        if glove == 'gilt':
            limb('hand',(.284,.193,.561),(.28,.204,.55),.048,'gilt',n=8)
        if state == 'strike' and s==1:
            limb('hand',(.35,.01,.54),(.35,.268,.58),.029,'soot')
            limb('hand',(.35,.24,.575),(.35,.27,.58),.084,'buckle',n=4)
            limb('hand',(.35,.26,.58),(.35,.584,.64),.059,'steel',.003,4)
    finish(name)
    if burglar:
        for full in (True,False):
            depth = 1 if full else .32
            loft([(z,rx,ry*depth,.32,-.16-ry*depth*.72) for z,rx,ry in
                  [(.49,.113,.079),(.561,.232,.16),(.703,.211,.146),
                   (.77,.061,.052),(.84,.107,.084)]],'sack',8,chest)
            bar(chest @ Vector((.32,-.2,.75)),chest @ Vector((.32,-.2,.79)),.083,'rope')
            finish('sack_full' if full else 'sack_empty')
    points = [v.co for ob in parts for v in ob.data.vertices]
    lo,hi = [Vector([f(p[i] for p in points) for i in range(3)]) for f in (min,max)]
    center = (hi+lo)*.5
    center.z = lo.z
    size = hi-lo
    sx,sy,sz = .62,.76,dict(bound=1,downed=.4,carried=.4).get(state,1.7)/size.z
    if state == 'carried':
        sx,sy = 1.1/size.x,.4/size.y
    elif not compact:
        center.x = center.y = 0
        sx,sy = .57,.624
    scale = Matrix.Diagonal((sx,sy,sz,1)) @ Matrix.Translation(-center)
    for ob in parts:
        ob.data.transform(scale)
    if bound:
        def midpoint(key):
            return sum((scale @ rig.pose.bones[key+side].head for _,side in SIDES),Vector())*.5
        wrists, ankles = midpoint('hand'),midpoint('foot')
        print(name,wrists,ankles,flush=True)
        bindings(wrists,ankles)
        finish('ties')
        return wrists,ankles


def loop(center,rx,ry,r,color,n=10):
    pts = [center+Vector((rx*cos(i*2*pi/n),ry*sin(i*2*pi/n),0)) for i in range(n)]
    for a,b in zip(pts,pts[1:]+pts[:1]):
        bar(a,b,r,color,4)


def bindings(w,a):
    for p,rx,ry in [(w,.105,.059),(a,.145,.078)]:
        loop(p,rx,ry,.021,'rope',8)
        bar(p+Vector((0,ry,-.033)),p+Vector((0,ry,.033)),.026,'sack',5)


def export(name,x,y,angle):
    path = OUT / (name+'.glb')
    bpy.ops.object.select_all(action='DESELECT')
    for ob in parts:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,
                              use_selection=True,export_animations=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3 for mesh in data['meshes'] for p in mesh['primitives'])
    print('CHECK',name,tris,flush=True)
    assert tris < 1500 and 'skins' not in data and 'animations' not in data
    for ob in parts:
        ob.hide_render = ob.name.startswith('sack_empty')
        ob.location = (x,y,0)
        ob.rotation_euler.z = radians(angle)
        ob.name = name+'_'+ob.name
        ob.data.name = ob.name
    parts.clear()


for i,state in enumerate(['idle','walk_a','walk_b','strike','bound','downed','carried']):
    name = 'spy_'+state
    anchors = figure(name,state,False)
    if anchors:
        shared = anchors
    export(name,(i-1.5)*1.35 if i<4 else (i-5)*1.8,-3 if i<4 else 0,
           [35,135,-45,-33,35,-45,8][i])
for i,state in enumerate(['bound','downed','carried']):
    name = 'burglar_'+state
    figure(name,state,True)
    export(name,(i-1)*1.8,2.5,[35,-45,8][i])

bindings(*shared)
finish('overlay_rope_bind')
export('overlay_rope_bind',0,4.64,35)
# Alternating half steps make diamond mesh over a tapered crown.
rings = []
for k,r in enumerate([.49,.47,.43,.39,.353,.27,.025]):
    rings.append([Vector((r*cos((i+k*.5)*pi/5),r*sin((i+k*.5)*pi/5),.012+k*.162))
                  for i in range(10)])
    if k:
        for i,p in enumerate(rings[k]):
            for j in (i,(i+1)%10):
                bar(p,rings[k-1][j],.014,'sack',3)
loop(Vector((0,0,.014)),.49,.49,.016,'rope')
def fit_overlay(width,height,depth):
    for axis,target in enumerate((width,depth,height)):
        lo = min(v[axis] for v in verts)
        hi = max(v[axis] for v in verts)
        for v in verts:
            v[axis] = target*((v[axis]-lo)/(hi-lo)-(0 if axis == 2 else .5))


fit_overlay(1,1,1)
finish('overlay_net_wrap')
export('overlay_net_wrap',1.8,4.64,0)
loop(Vector((0,0,.077)),.18,.18,.008,'gilt',18)
for i in range(3):
    m = rotation(0,0,120*i) @ Matrix.Translation((0,.18,.077)) @ rotation(-69)
    for z in (-.012,.012):
        start = len(verts)
        for j in range(10):
            a = j*pi/5+pi/2
            r = .074 if j%2==0 else .034
            verts.append(m @ Vector((r*cos(a),r*sin(a),z)))
        face = list(range(start,start+10))
        faces.append(face if z>0 else face[::-1])
    for j in range(10):
        a,b = start+j,start+(j+1)%10
        faces.append((a-10,b-10,b,a))
    colors.extend(['gilt']*12)
# Ground the ring for a predictable above-head attachment.
fit_overlay(.5,.14,.5)
finish('overlay_dazed_stars')
export('overlay_dazed_stars',-1.8,4.64,30)
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.data.materials.append(bpy.data.materials['fold'])
scene.world = bpy.data.worlds.new('Vault')
scene.world.color = (.22,.21,.23)
for pos, power, tint in [((-3,4,5),500,(1,.78,.57)),((3,3,4),290,(.82,.89,1)),
                         ((0,-3,4),580,(1,.87,.69))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,4,tint
    lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,7.07,5))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 7.1
scene.render.engine = 'CYCLES'
scene.cycles.samples = 5
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1400,1400
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)
