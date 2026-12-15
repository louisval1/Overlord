"""Run with blender -b --factory-startup -P bone_bunks.py."""
import json
import struct
from math import atan2, cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/bone_bunks"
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


verts, faces, colors = [], [], []
# Blender +Y becomes glTF -Z. Work in local XY for panels.
I = Matrix.Identity(3)
front = Matrix.Rotation(-pi/2, 3, 'X')
side = Matrix.Rotation(pi/2, 3, 'Z')


def face(points, mat):
    faces.append(points)
    colors.append(mat)


def solid(p, outline, depth, mat, rot=I):
    start = len(verts)
    n = len(outline)
    for h in (-depth/2, depth/2):
        verts.extend(Vector(p) + rot @ Vector((x, y, h)) for x, y in outline)
    a = list(range(start, start+n))
    face(a[::-1], mat)
    face([i+n for i in a], mat)
    for i, j in zip(a, a[1:]+a[:1]):
        face([i, j, j+n, i+n], mat)


def box(x, y, z, w, d, h, mat, cut=0, rot=I):
    a, b, c = w/2, d/2, cut
    shape = [(-a,-b),(a,-b),(a,b),(-a,b)]
    if c:
        shape = [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),
                 (a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]
    solid((x,y,z), shape, h, mat, rot)


def panel(x,y,z,w,h,d,mat,c=0):
    box(x,y,z,w,h,d,mat,c,front)


def circle(r,n):
    return [(r*cos(i*2*pi/n), r*sin(i*2*pi/n)) for i in range(n)]


def disc(x,y,z,r,d,mat,n=12,rot=front):
    solid((x,y,z),circle(r,n),d,mat,rot)




slate = material("Wet slate", "2A2F36")
edge = material("Hewn slate", "2A2F36", shade=1.65)
black = material("Soot", "1A1A1F")
red = material("Brick", "8A3B2E")
rust = material("Fired brick", "8A3B2E", shade=.64)
gold = material("Brass", "E0A84A")
fire = material("Candle gold", "E0A84A", 14)
teal = material("Verdigris", "4F8A7B")
paper = material("Vellum", "C9B48A")
ink = material("Sepia", "C9B48A", shade=.48)
oak = material("Oak", "79503B")
dark = material("Heartwood", "513226")
parts = []


def rod(a, b, r, mat, n=5):
    a, b = Vector(a), Vector(b)
    disc(*((a+b)/2), r, (a-b).length, mat, n,
         (b-a).to_track_quat('Z', 'Y').to_matrix())


def taper(x,y,z,r,h,mat,tip=.002,n=6):
    start = len(verts)
    for radius, level in ((r,z),(tip,z+h)):
        verts.extend(Vector((x+a,y+b,level)) for a,b in circle(radius,n))
    base = list(range(start,start+n))
    face(base[::-1],mat)
    face([i+n for i in base],mat)
    for i,j in zip(base,base[1:]+base[:1]):
        face([i,j,j+n,i+n],mat)


def part(label):
    parts.append((label,verts.copy(),faces.copy(),colors.copy()))
    verts.clear()
    faces.clear()
    colors.clear()


def export(name, location, angle=0):
    part(name)
    points = [v for _,vs,_,_ in parts for v in vs]
    low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    # Grid footprint includes every hideable part. Preserve vertical scale.
    if name.startswith("bunk"):
        for axis, length in enumerate((1,2)):
            factor = length / (high[axis] - low[axis])
            for v in points:
                v[axis] *= factor
            low[axis] *= factor
            high[axis] *= factor
    origin = Vector(((low.x+high.x)/2,(low.y+high.y)/2,low.z))
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    for label,vs,fs,ms in reversed(parts):
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata([v-origin for v in vs],[],fs)
        mats = list(dict.fromkeys(ms))
        for m in mats:
            mesh.materials.append(m)
        for poly,m in zip(mesh.polygons,ms):
            poly.material_index = mats.index(m)
        mesh.update()
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        obj.parent = root
        root = root or obj
        obj.select_set(True)
    parts.clear()
    path = OUT / (name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                              export_format='GLB',export_texcoords=False)
    data = path.read_bytes()
    gltf = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    tris = sum(gltf['accessors'][p['indices']]['count']//3
               for m in gltf['meshes'] for p in m['primitives'])
    print(name,tris,tuple(round(t,4) for t in high-low),flush=True)
    assert tris < 1800, name
    for child in root.children:
        child.name = name + "_" + child.name
    root.location = location
    root.rotation_euler.z = angle
    return root


def relief(points,y,d,mat):
    # Counterclockwise XZ outline, viewed from -Y.
    solid((0,y,0),points,d,mat,Matrix.Rotation(pi/2,3,'X'))


def arch(x,y,z,r,width,depth,count):
    for i in range(count):
        a,b = (i+.014)*pi/count,(i+.986)*pi/count
        relief([(x+t*cos(u),z+t*sin(u)) for t,u in
                [(r,a),(r+width,a),(r+width,b),(r,b)]],
               y,depth,edge if i%3 else slate)


def skull(x,y,z):
    panel(x,y,z,.184,.168,.128,paper,.045)
    panel(x,y+.018,z-.09,.104,.058,.088,paper)
    for s in (-1,1):
        disc(x+s*.045,y+.065,z-.008,.033,.008,black,5)
    disc(x,y+.065,z-.048,.015,.008,black,3)


def candles(spec):
    for x,y,z,r,h in spec:
        taper(x,y,z+h-.075,.008,.03,fire,.019)
        taper(x,y,z+h-.045,.019,.045,fire)
    part("Flames")
    for x,y,z,r,h in spec:
        taper(x,y,z,r,h-.085,paper,r*.93,9)
        taper(x,y,z+h-.09,.006,.024,black,.006,4)
        for a in (0,1.8,3.6):
            taper(x+.91*r*cos(a),y+.91*r*sin(a),z+(h-.085)*.54,
                  .007,(h-.085)*.46,paper,r*.24,5)



rope = material("Hemp", "BD8B50")
fold = material("Deep folds", "4F8A7B", shade=.54)
signs = (-1, 1)


def quilt(z):
    # Cross-sections from feet to shoulders, with a trailing hem.
    last = None
    for i, (x, rise) in enumerate([(-.81,.03),(-.68,.09),(-.38,.065),
                                  (-.12,.15),(.16,.11),(.36,.16),(.5,.08)]):
        row = []
        for j, y in enumerate([-.36,-.31,-.19,0,.19,.31,.36]):
            h = rise * [0,.25,.85,1,.9,.4,0][j]
            if j in (0,6):
                h = -.09 + .05*cos(i*2)
            row.append(len(verts))
            verts.append(Vector((x,y-.04,z+h+.022+.013*sin(i+j))))
        if last:
            for a,b,c,d in zip(last,row,row[1:],last[1:]):
                face([a,b,c,d], fold if i == 6 else teal)
        last = row


def curtain(s):
    last = None
    for z,w in [(.12,.31),(.38,.26),(.75,.15),(1.18,.36),(1.61,.56)]:
        row = []
        for i in range(11):
            row.append(len(verts))
            verts.append(Vector((s*(.86-i*w/10),.399+.032*(i%2),z)))
        if last:
            for i in range(10):
                q = [last[i],last[i+1],row[i+1],row[i]]
                face(q if s>0 else q[::-1], teal if i%2 else fold)
        last = row
    for z in (.73,.77):
        rod((s*.69,.432,z+.02),(s*.88,.432,z-.02),.016,rope)


def bunk(state, pos, angle):
    for s in signs:
        for t in signs:
            x,y = s*.925,t*.3345-.035
            box(x,y,.82,.117,.115,1.64,oak,.012)
            box(x,y,1.635,.15,.14,.13,dark,.018)
            box(x,y,1.68,.14,.13,.04,oak)
            box(x,y,.276,.144,.14,.142,dark)
            disc(x,y+t*.072,.276,.026,.017,rope,6)
            for u in signs:
                rod((x-.06,y+t*.062,1.16+u*.08),
                    (x+.06,y+t*.062,1.16-u*.08),.017,rope)
        box(.22+s*.16,.416,.65,.058,.068,1.3,oak)
    for i in range(5):
        box(.22,.414,.17+i*.243,.284,.055,.043,oak)
    for z in (.33,1.22):
        box(0,-.035,z-.06,1.78,.76,.12,dark)
        for s in signs:
            box(0,s*.38-.035,z-.025,1.74,.035,.049,oak)
            box(s*.922,-.035,z-.052,.11,.61,.112,oak)
        box(0,-.035,z+.06,1.745,.737,.12,paper,.065)
        box(.657,-.035,z+.169,.36,.54,.105,paper,.081)
        if state == "occupied":
            quilt(z+.12)
        else:
            for i in range(2):
                box(-.51,-.035,z+.15+i*.047,.53,.69,.055,
                    fold if not i else teal,.039)
    if state == "private":
        box(0,.397,1.61,1.85,.08,.105,dark)
        for s in signs:
            curtain(s)
    # Model the broadside in X, then turn the foot towards Blender +Y.
    for i,v in enumerate(verts):
        verts[i] = side.transposed() @ v
    return export("bunk" if state == "empty" else "bunk_"+state, pos, angle)


if __name__ == "__main__":
    bunk("empty",(-.21,-.98,.1),pi/2)
    bunk("occupied",(.73,.49,.1),pi)
    bunk("private",(0,0,0),0).hide_render = True


    # Arched loculus with three courses above a masonry plinth.
    arch(0,0,1.5,.38,.12,.30,12)
    panel(0,-.125,.75,.89,1.5,.05,black)
    relief([(.41*cos(i*pi/12),1.5+.41*sin(i*pi/12)) for i in range(13)],-.125,.05,black)
    for s in signs:
        for i in range(6):
            box(s*.44,0,.125+i*.25,.12,.30,.246,slate if i%2 else edge)
    box(0,0,.117,.77,.28,.234,slate)
    for i in range(3):
        z = .27+i*.465
        box(0,0,z,.99,.30,.09,edge,.012)
        for x in (-.231,0,.231):
            skull(x,.038,z+.247)
        for s in signs:
            a,b = (-.17,.11+s*.018,z+.105+s*.036),(.17,.11+s*.018,z+.105-s*.036)
            rod(a,b,.017,paper,4)
            for p in (a,b):
                disc(*p,.028,.04,paper,5)
    export("bone_niche",(1.35,-.69,.1),pi/2)


    candles([(0,0,.068,.059,.256)])
    box(0,0,.035,.5,.2,.07,oak,.018)
    for s in signs:
        for t in signs:
            rod((s*.203,t*.085,.049),(0,-.065,.54),.013,rope)
        box(s*.203,0,.043,.036,.2,.084,dark)
    ring = [(x,-.068,.577+z) for x,z in circle(.049,10)]
    for a,b in zip(ring,ring[1:]+ring[:1]):
        rod(a,b,.013,gold)
    disc(0,-.083,.612,.021,.034,edge,8)
    export("candle_shelf",(-.24,-1.4,1.53))


    # Barrel lid and bent iron straps.
    lid = [(-.18,.285),(.18,.285),(.145,.35),(.08,.389),(-.08,.389),(-.145,.35)]
    solid((0,0,0),lid,.681,oak,side @ Matrix.Rotation(pi/2,3,'X'))
    for i in range(3):
        box(0,0,.076+.086*i,.68,.36,.082,oak if i%2 else dark,.013)
    for s in signs:
        box(0,0,.167+s*.12,.7,.39,.048,slate)
        x = s*.234
        for t in signs:
            box(x,t*.181,.165,.059,.038,.33,edge)
            for z in (.058,.23,.301):
                disc(x,t*.198,z,.012,.004,ink,6)
        for (y,z),(v,h) in zip(lid[1:],lid[2:]+lid[:1]):
            dy,dz = v-y,h-z
            box(x,(y+v)/2,(z+h)/2,.059,(dy*dy+dz*dz)**.5+.005,.022,
                edge,0,Matrix.Rotation(atan2(dz,dy),3,'X'))
    panel(0,.18,.234,.106,.141,.04,edge,.015)
    disc(0,.198,.249,.026,.004,gold,8)
    panel(0,.199,.218,.014,.046,.002,black)
    export("footlocker",(-1.03,.69,.1),.16)

    def floor(width):
        box(0,0,.02,width,3,.04,black)
        for i in range(width*2):
            for j in range(6):
                box((i-width+.5)*.5,(j-2.5)*.5,.0695,.49,.49,.059,
                    [slate,black,black,slate,edge][(i*7+j*j+3*j)%5],.021)
        for x,y in [(-.48,-.24),(-.107,.021),(.21,.58),(-.66,1.21)]:
            for i in range(6):
                box(x+.024*sin(5*i),y+i*.026,.0994,.017+.071*abs(sin(i+x*5)),.016,.0012,gold)


    floor(2)
    export("floor_2x3",(0,0,0)).hide_render = True
    # Stage the 3 m corner over a wider sample of the same paving.
    floor(3)
    mesh = bpy.data.meshes.new("Preview paving")
    mesh.from_pydata(verts,[],faces)
    for m in dict.fromkeys(colors):
        mesh.materials.append(m)
    for poly,m in zip(mesh.polygons,colors):
        poly.material_index = mesh.materials.find(m.name)
    scene.collection.objects.link(bpy.data.objects.new(mesh.name,mesh))
    verts.clear()
    faces.clear()
    colors.clear()


    def corner(low):
        # Two perpendicular spans. The inner wall planes follow the tile perimeter.
        for turn in range(2):
            start = len(verts)
            box(0,-1.57,1.29,3,.09,2.58,black)
            for row in range(9):
                for col in range(5):
                    x = (row%2)*.103 + col*.6-1.2

                    if col in (0,4) and row%2:
                        x -= .0515
                    box(x,-1.562,.144+row*.287,(.382 if col==4 and row%2 else .691 if not col and row%2 else .588),.116,.275,
                        rust if (row+col*3)%5<2 else red)
            for s in (-1,1):
                box(s*1.36,-1.55,1.28,.28,.14,2.56,rust)
                if turn and s<0:
                    continue
                for i in range(4):
                    box(s*1.391,-1.46,.152+i*.304,.218,.32,.3,slate)
                for z in (.12,1.18):
                    box(s*1.372,-1.44,z,.256,.36,.19,edge)
            arch(0,-1.459,1.2,1.245,.155,.32,9)
            box(0,-1.548,2.534,3,.144,.132,slate)
            if turn:
                for i in range(start,len(verts)):
                    verts[i] = side @ verts[i]
        # Ossuary on the exposed end pier.
        arch(-1.368,-1.254,.939,.093,.032,.055,6)
        panel(-1.368,-1.281,.843,.193,.224,.04,black)
        skull(-1.368,-1.242,.877)
        if low:
            for v in verts:
                v.z *= 2.10/2.60
        name = "wall_corner_low" if low else "wall_corner"
        export(name,(.06,-.06,.1)).hide_render = low


    corner(False)
    corner(True)


    def aim(obj,target):
        obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


    scene.world = bpy.data.worlds.new("Crypt")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.037,.033,.043,1)
    for pos,power,size,color in [
            ((-3,2,6),195,4,(1,.78,.59)),((1,4,4),107,3,(.78,.82,1)),
            ((-1,-3,5),260,3,(.74,.83,1))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
        lamp.data.color = color
        aim(lamp,(0,0,1))
    for pos,power in [((-.24,-1.25,1.84),22)]:
        bpy.ops.object.light_add(type='POINT',location=pos)
        lamp = bpy.context.object.data
        lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.345,.063),power,.16
    bpy.ops.object.camera_add(location=(-5,5,6.26))
    scene.camera = bpy.context.object
    aim(scene.camera,(0,0,1.26))
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 5.12
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(OUT / 'model-preview.png')
    bpy.ops.render.render(write_still=True)
