"""Run with blender -b --factory-startup -P lamp_cistern.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/lamp_cistern"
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
fire = material("Candle gold", "E0A84A", 6)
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
    if name == "oil_tank":
        for axis, length in enumerate((2,2)):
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


def relief(points,y,d,mat):
    # Counterclockwise XZ outline, viewed from -Y.
    solid((0,y,0),points,d,mat,Matrix.Rotation(pi/2,3,'X'))


def arch(x,y,z,r,width,depth,count):
    for i in range(count):
        a,b = (i+.06)*pi/count,(i+.986)*pi/count
        relief([(x+t*cos(u),z+t*sin(u)) for t,u in
                [(r,a),(r+width,a),(r+width,b),(r,b)]],
               y,depth,edge if i%3 else slate)


def skull(x,y,z):
    panel(x,y,z,.184,.168,.128,paper,.045)
    panel(x,y+.018,z-.09,.104,.058,.088,paper)
    for s in (-1,1):
        disc(x+s*.045,y+.065,z-.008,.033,.008,black,5)
    disc(x,y+.065,z-.048,.015,.008,black,3)




copper = material("Hammered copper", "A45638")
bronze = material("Old brass", "956133")
oil = material("Lamp oil", "21191A")
oil.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .18


def hoop(z, radius, width, h, mat, n=16, gap=0):
    for i in range(n):
        a,b = (i+gap)*2*pi/n,(i+1-gap)*2*pi/n
        solid((0,0,z),[(r*cos(t),r*sin(t)) for r,t in
              [(radius-width,a),(radius,a),(radius,b),(radius-width,b)]],
              h,mat[i%len(mat)])


def surface(z):
    disc(0,0,z-.01,.487,.02,oil,16,I)
    for i in range(6):
        t = i*.92
        r = .09+.052*i
        solid((0,0,z+.001),[(u*cos(a),u*sin(a)) for u,a in
              [(r,t),(r+.023,t+.21),(r+.021,t+.55),(r-.009,t+.23)]],.002,gold)


# The lower surface remains inside the vat when OilFull is visible.
surface(1.49)
part("OilFull")
surface(.49)
hoop(.91,.54,.063,1.38,[oak,dark,oak],16,.008)
disc(0,0,.235,.526,.06,dark,16,I)
for z in (.39,1.42):
    hoop(z,.565,.055,.125,[teal],16)
    for x,y in circle(1,16):
        rod((x*.553,y*.553,z),(x*.6,y*.6,z),.026,gold,4)
for i in range(4):
    start = len(verts)
    box(0,.524,.91,.211,.032,.78,copper)
    for s in (-1,1):
        for z in (.578,1.242):
            disc(s*.075,.546,z,.021,.02,gold,4)
    for j in range(start,len(verts)):
        verts[j] = Matrix.Rotation(pi/4+i*pi/2,3,'Z') @ verts[j]
    box(.31*(-1)**i,.31*(-1)**(i//2),.12,.18,.18,.24,dark,.024)
disc(0,.547,.61,.067,.044,bronze)
disc(0,.572,.61,.028,.056,gold,8)
disc(0,.574,.565,.026,.1,gold,8,I)
disc(0,.568,.685,.019,.14,bronze,6,I)
rod((-.086,.568,.755),(.086,.568,.755),.022,gold,6)
export("oil_tank",(-.73,.37,.1),.45)

# Cast pump with bent discharge and offset lever.
box(0,0,.042,.5,.5,.084,dark,.04)
box(0,0,.098,.46,.46,.031,teal,.032)
for x in (-.17,.17):
    for y in (-.17,.17):
        disc(x,y,.124,.028,.028,gold,6,I)
taper(0,0,.11,.167,.14,teal,.091,8)
disc(0,0,.603,.091,.76,teal,10,I)
for z in (.23,.61,.971):
    disc(0,0,z,.116,.051,bronze,10,I)
    disc(0,0,z+.021,.12,.019,gold,10,I)
panel(0,0,1.074,.133,.215,.084,teal,.031)
disc(0,0,1.13,.07,.12,teal)
disc(0,0,1.13,.032,.159,gold,8)
rod((0,0,1.13),(-.204,-.18,.647),.027,oak,8)
rod((-.158,-.14,.754),(-.21,-.186,.63),.04,dark,8)
rod((-.148,-.13,.78),(-.159,-.141,.752),.041,gold,8)
path = [(0,0,.79),(.138,.115,.79),(.18,.15,.77),(.2,.17,.73),(.2,.17,.636)]
for a,b in zip(path,path[1:]):
    rod(a,b,.041,teal,8)
    taper(*b,.043,.003,teal,.043,8)
disc(.2,.17,.639,.05,.028,gold,8,I)
disc(.2,.17,.624,.031,.005,black,8,I)
export("hand_pump",(.12,1.05,.1),.26)

for s in (-1,1):
    x = s*.21
    disc(x,-.024,.493,.186,.4,oak,12)
    for y in (-.17,.123):
        disc(x,y,.493,.2,.039,teal,12)
    disc(x,.18,.493,.162,.012,dark,12)
    for i in range(-2,3):
        panel(x+i*.059,.189,.493,.055,.3-.044*i*i,.012,oak)
    disc(x,.211,.44,.031,.075,gold,8)
    disc(x,.232,.41,.018,.06,bronze,8,I)
    for y in (-.19,.15):
        box(s*.451,y,.45,.089,.09,.9,oak)
        for z in (.245,.769):
            if s == 1:
                box(0,y,z,1,.12,.097,oak)
            disc(s*.45,y+.062,z,.023,.018,gold,6)
        for dx in (-.11,.11):
            box(x+dx,y,.308,.086,.09,.073,bronze)
    box(s*.446,-.02,.05,.108,.46,.1,dark)
export("oil_drum_rack",(1.003,.29,.1),pi/2)


def link(x,y,z,w,h,r,mat,turn=0):
    # Faceted oval tube with a square cross section.
    start = len(verts)
    rot = Matrix.Rotation(turn,3,'Z')
    for u,v in circle(1,8):
        for dr,dy in ((r,-r),(r,r),(-r,r),(-r,-r)):
            verts.append(Vector((x,y,z))+rot @ Vector(((w+dr)*u,dy,(h+dr)*v)))
    for i in range(8):
        a,b = start+4*i,start+4*((i+1)%8)
        for j in range(4):
            k = (j+1)%4
            face([a+j,a+k,b+k,b+j],mat)


lamps = [(x,.021,z) for x in (-.287,0,.287) for z in (.234,.798)]
for x,y,z in lamps:
    taper(x,y,z+.126,.012,.042,fire,.033)
    taper(x,y,z+.168,.033,.084,fire)
part("Flames")
for x,y,z in lamps:
    taper(x,y,z,.059,.065,bronze,.095,10)
    taper(x,y,z+.065,.098,.018,gold,.098,10)
    taper(x,y,z+.083,.075,.034,gold,.033,8)
    disc(x,y,z+.124,.012,.028,black,5,I)
    link(x-.092,y,z+.067,.036,.04,.008,gold)
    rod((x+.059,y,z+.044),(x+.118,y,z+.091),.021,gold)
for s in (-1,1):
    box(s*.454,-.087,.6,.085,.098,1.2,oak,.009)
    for z in (.065,1.14):
        box(s*.45,-.085,z,.1,.13,.12,dark)
        disc(s*.45,-.012,z,.022,.022,gold,6)
    for z in (.194,.758):
        rod((s*.45,-.095,z-.153),(s*.45,.104,z),.032,dark,4)
for z in (.194,.758):
    box(0,0,z,1,.296,.08,oak,.014)
    box(0,.144,z,.89,.012,.019,bronze)
export("lamp_rack",(1.22,.29,1.008),pi/2)

for s in (-1,1):
    box(s*.236,-.075,.97,.095,.11,1.94,oak,.01)
    box(s*.23,0,.075,.14,.4,.15,dark,.021)
    rod((s*.236,-.08,1.68),(s*.066,-.08,1.93),.04,dark,4)
    disc(s*.23,.045,1.93,.022,.025,gold,6)
box(0,-.055,1.93,.6,.18,.14,oak,.012)
disc(0,.053,1.66,.153,.077,bronze,12)
disc(0,.094,1.66,.131,.014,dark,12)
link(0,.106,1.66,.13,.13,.014,gold)
box(0,.126,1.808,.053,.042,.318,bronze)
disc(0,.15,1.66,.041,.05,gold,8)
for i in range(14):
    link(-.103,.05,1.554-i*.076,.031,.05,.01,gold,i%2*pi/2)
taper(-.103,.05,.145,.068,.063,edge,.108,8)
disc(-.103,.05,.34,.108,.266,slate,8,I)
taper(-.103,.05,.473,.108,.067,edge,.051,8)
disc(-.103,.05,.228,.112,.035,bronze,8,I)
export("counterweight",(-.57,-1.206,.1))


def paving(size):
    box(0,0,.02,size,size,.04,black)
    n = int(size*2)
    for i in range(n):
        for j in range(n):
            x,y = (i+.5)*.5-size/2,(j+.5)*.5-size/2
            if j == n-1:
                y -= .082
            box(x,y,.0695,.49,.326 if j==n-1 else .49,.059,
                [slate,black,edge,slate][(i*3+j*j+j)%4],.022)
    for y in (size/2-.155,size/2-.011):
        box(0,y,.067,size,.019,.06,bronze)
    for i in range(n*7):
        box((i+.5)/14-size/2,size/2-.083,.073,.032,.134,.038,edge)
    for x,y in [(-.77,.53),(.23,.34),(.65,-.32)]:
        for i in range(6):
            box(x+.031*sin(5*i),y+i*.026,.0995,.017+.074*abs(sin(i+x*5)),.013,.001,gold)


paving(2)
export("floor_2x2",(0,0,0))
# Show a wider installation to span the full pilot wall.
bpy.data.objects["floor_2x2"].hide_render = True
paving(3)
mesh = bpy.data.meshes.new("Preview paving")
mesh.from_pydata(verts,[],faces)
for m in dict.fromkeys(colors):
    mesh.materials.append(m)
for poly,m in zip(mesh.polygons,colors):
    poly.material_index = mesh.materials.find(m.name)
scene.collection.objects.link(bpy.data.objects.new("Preview paving",mesh))
verts.clear()
faces.clear()
colors.clear()

# Two perpendicular spans. The inner wall planes follow the tile perimeter.
for turn in range(2):
    start = len(verts)
    box(0,-1.57,1.29,3,.09,2.58,black)
    for row in range(7):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.562,.185+row*.369,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.357,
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
export("wall_corner",(.06,-.06,.1))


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
for pos,power in [((.91,.43,1.98),16),((.92,.41,1.48),14),((-.81,.83,1.98),22)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.48,.15),power,.16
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


