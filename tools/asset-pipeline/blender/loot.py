"""Run with blender -b --factory-startup -P loot.py (append -- piles for batch one)."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/loot"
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
    if name in ("Mint gold", "Brass"):
        shader.inputs["Metallic"].default_value = .48
        shader.inputs["Roughness"].default_value = .3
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


def export(name, location, angle=0, size=None):
    part(name)
    points = [v for _,vs,_,_ in parts for v in vs]
    low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    if size:
        for v in points:
            for i, length in enumerate(size):
                v[i] *= length/(high[i]-low[i])
        low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    # Grid footprint includes every hideable part. Preserve vertical scale.
    if name == "appraisal_cage":
        for axis, length in enumerate((2,1)):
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
    assert tris < 1500, name
    if name.startswith('carry'):
        assert max(high-low) < .5, name
    else:
        assert high.x-low.x <= (2 if name.endswith('skiff') else 1), name
        assert high.y-low.y <= 1, name
    for child in root.children:
        child.name = name + "_" + child.name
    root.location = location
    root.rotation_euler.z = angle

    return root, high-low


import sys
from math import sqrt
base = OUT
silver = material("Pewter", "B9B5A7")
honey = material("Mint gold", "FFCC65")
rope = material("Hemp", "B48955")
items = []


def save(name):
    obj, dim = export(name, (0,0,0))
    items.append((obj, dim))


def stack(x,y,z,r,h,m,n=10):
    disc(x,y,z+h/2,r,h,m,n,I)


def turn(start,x,y,a):
    pivot = Vector((x,y,0))
    for i in range(start,len(verts)):
        verts[i] = pivot + Matrix.Rotation(a,3,'Z') @ (verts[i]-pivot)


def volume(x,y,z,j,book,top):
    start = len(verts)
    m = [teal,red,dark,slate][j%4]
    if book:
        box(x,y,z+.06,.4,.27,.094 if top else .12,paper)
        for t in ((.007,.113) if top else (.007,)):
            box(x,y,z+t,.43,.29,.014,m)
        box(x,y+.136,z+.06,.43,.026,.11,m)
        for dx in (-.15,.15):
            box(x+dx,y+.15,z+.06,.025,.007,.11,gold)
        if top: box(x,y,z+.121,.105,.105,.006,gold,rot=Matrix.Rotation(.785,3,'Z'))
    else:
        box(x,y,z+.075,.44,.32,.15,m,.045)
        box(x,y+.148,z+.078,.375,.035,.017,black)
        for dx in (-.123,.123):
            box(x+dx,y,z+.075,.032,.342,.154,rope)
    turn(start,x,y,(-1)**j*.105)


def piles(level,kind):
    for i,(x,y) in enumerate([(0,0),(.23,.18),(-.23,.18),(0,-.22)][:level+1]):
        if level and i==0:
            x,y = .23,-.2
        if i==3:
            x = -.23
        count = level+1+(i==0)
        if kind==0:
            h = .065*count
            taper(x,y,0,.218,h,gold,.115,10)
            for j,(dx,dy) in enumerate(circle(.143,5)):
                stack(x+dx,y+dy,h*.43,.065,h*(.39+.12*(j%3)),[honey,gold,honey][j%3],7)
            if i%2:
                for j in range(3):
                    stack(x,y,h+j*.024,.09,.024,[honey,gold,honey][j],8)
            else:
                stack(x,y,h,.158,.025,silver)
                stack(x,y,h+.025,.118,.008,gold)
                stack(x,y,h+.033,.096,.006,silver)
        else:
            for j in range(count):
                volume(x,y,j*(.12 if kind==2 else .15),j+i,kind==2,j==count-1)
            if kind==2 and i%2==0:
                z = count*.12+.004
                stack(x,y,z,.11,.026,gold,8)
                taper(x,y,z+.026,.047,.085,gold,.078)
                taper(x,y,z+.111,.078,.066,teal,.114)
                taper(x,y,z+.177,.114,.066,teal,.03)
                stack(x,y,z+.243,.04,.033,honey,6)


for k,folder in enumerate(('coin_and_plate','goods_and_cloth','relics_and_books')):
    OUT = base / folder
    OUT.mkdir(exist_ok=True)
    for level,label in enumerate(('small','medium','large','vault')):
        piles(level,k)
        save('pile_'+label)
OUT = base


def preview(filename):
    rows = (len(items)+3)//4
    bpy.ops.object.camera_add(location=(-4,7,6))
    cam = scene.camera = bpy.context.object
    cam.rotation_euler = (-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(rows,4)*1.8
    for i,(obj,dim) in enumerate(items):
        scale = 1 if i<12 else 1.18/max(dim.x+dim.y*.5,dim.z)
        obj.scale *= scale
        obj.location = cam.rotation_euler.to_matrix() @ Vector(((i%4-1.5)*1.8,((rows-1)/2-i//4)*1.8,0))
        obj.location.z -= scale*dim.z/2
    scene.world = bpy.data.worlds.new("Crypt")
    scene.world.color = (.035,.032,.04)
    for pos,power,color in [((-4,3,7),3.6,(1,.83,.65)),((3,4,3),1.5,(.85,.9,1)),((1,-4,3),2,(1,.89,.7))]:
        bpy.ops.object.light_add(type='SUN',location=pos)
        light = bpy.context.object
        light.rotation_euler = (-light.location).to_track_quat('-Z','Y').to_euler()
        light.data.energy,light.data.color,light.data.angle = power,color,.24
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 1440,360*rows
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(base / filename)
    bpy.ops.render.render(write_still=True)


if 'piles' in sys.argv:
    preview('piles.png')
    sys.exit(0)



def ring(x,y,z,r,t,m,rotation=I,n=16):
    start = len(verts)
    for a,b in circle(1,n):
        for u,v in circle(t,6):
            verts.append(Vector((x,y,z))+rotation @ Vector(((r+u)*a,(r+u)*b,v)))
    for i in range(n):
        for j in range(6):
            face([start+6*(k%n)+l%6 for k,l in
                  [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]],m)


for z,a,b,h in [(0,.13,.195,.08),(.08,.195,.176,.15),(.23,.176,.067,.103),(.333,.067,.124,.089)]:
    taper(0,0,z,a,h,rope,b,11)
for x,y in circle(.088,7):
    taper(x,y,.36,.009,.07,rope,.041,5)
stack(0,0,.422,.058,.003,dark,9)
for z in (.33,.352):
    ring(0,0,z,.079,.014,dark,n=10)
rod((0,.08,.35),(.047,.145,.24),.012,dark)
rod((0,.08,.35),(-.04,.127,.27),.012,dark)
save('carry_sack')

axle = Matrix.Rotation(pi/2,3,'Y')
box(0,0,.095,.44,.26,.19,dark,.012)
disc(0,0,.18,.131,.44,oak,12,axle)
for x in (-.164,.164):
    disc(x,0,.18,.138,.044,slate,12,axle)
    box(x,0,.093,.044,.276,.186,slate)
    for z in (.04,.15,.22):
        disc(x,.139,z,.012,.009,gold,6)
box(0,0,.18,.45,.28,.025,gold)
panel(0,.15,.17,.08,.103,.021,honey,.014)
disc(0,.163,.17,.014,.01,black,7)
save('carry_chest_small')

panel(0,0,.18,.46,.36,.044,dark)
panel(0,.023,.18,.448,.348,.018,gold)
panel(0,.034,.18,.402,.302,.01,teal)
disc(-.104,.041,.244,.047,.005,honey)
for x,y,w,h,m in [(.056,.048,.26,.188,slate),(-.085,.055,.22,.124,edge)]:
    solid((x,y,.036),[(-w/2,0),(w/2,0),(0,h)],.01,m,Matrix.Rotation(pi/2,3,'X'))
for x in (-.204,.204):
    for z in (.026,.334):
        disc(x,.04,z,.023,.02,honey,4)
save('carry_painting')

for x,h in [(-.098,.39),(.098,.29)]:
    taper(x,0,0,.095,.044,gold,.044,10)
    stack(x,0,.044,.022,h-.15,gold)
    for z in (.074,h-.17):
        stack(x,0,z,.04,.023,honey)
    taper(x,0,h-.106,.035,.044,gold,.077,10)
    stack(x,0,h-.062,.037,.062,paper)
    stack(x,0,h,.005,.016,black,5)
save('carry_candlesticks')

box(0,0,.18,.396,.337,.344,dark)
for s in (-1,1):
    for j in range(4):
        box(0,s*.17,.052+j*.085,.4,.02,.079,oak)
        box(s*.2,0,.052+j*.085,.02,.32,.079,oak)
    for z in (.025,.335):
        box(0,0,z,.44,.386,.05,rope,.02)
    box(0,s*.185,.18,.427,.024,.045,rope,rot=Matrix.Rotation(.64,3,'Y'))
    for x in (-.19,.19):
        box(x,s*.166,.18,.051,.048,.352,rope)
        for z in (.025,.335):
            disc(x,s*.194,z,.012,.006,slate,6)
for i in range(5):
    box((i-2)*.08,0,.366,.076,.35,.014,oak)
save('carry_crate')

for y,z,length in [(-.052,.052,.43),(.052,.052,.469),(0,.14,.385)]:
    disc(0,y,z,.052,length,paper,10,axle)
    disc(0,y,z,.031,length+.004,dark,10,axle)
    disc(0,y,z,.02,length+.006,ink,10,axle)
for x in (-.085,.085):
    disc(x,0,.082,.116,.04,red,10,axle)
disc(0,0,.082,.11,.023,rope,10,axle)
save('carry_bundle_of_rolled_maps')

for j in range(4):
    ring(0,0,.024+j*.046,.166,.025,rope if j%2 else ink)
for y in (-.166,.166):
    box(0,y,.093,.069,.066,.202,dark,.012)
    box(0,y,.093,.025,.071,.209,rope)
save('carry_rope_coil')

amber = material("Lamp glass","E0A84A",1.3)
stack(0,0,0,.126,.046,slate,8)
stack(0,0,.046,.099,.207,amber,8)
for x,y in circle(.1,8):
    rod((x,y,.04),(x,y,.254),.012,slate)
for z in (.042,.246):
    stack(0,0,z,.12,.018,gold,8)
taper(0,0,.264,.134,.084,slate,.046,8)
ring(0,0,.394,.064,.012,gold,front,12)
save('carry_lantern')

for x in (-.25,.25):
    rod((x,0,0),(x,0,1.88),.021,rope,7)
    ring(x,0,1.93,.06,.018,slate,front,10)
for j in range(7):
    z = .12+j*.269
    box(0,0,z,.62,.078,.058,oak,.012)
    for x in (-.25,.25):
        stack(x,0,z-.046,.049,.092,rope,7)
save('run_rope_ladder')

box(0,-.14,.31,.604,.636,.058,dark)
for s in (-1,1):
    for j in range(3):
        z = .39+j*.105
        box(s*.286,-.14,z,.035,.632,.096,oak)
        box(0,-.14+s*.296,z,.534,.034,.096,oak)
    for y in (-.41,.129):
        box(s*.3,y,.48,.046,.06,.407,teal)
        disc(s*.325,y,.61,.017,.012,gold,6,axle)
    box(s*.21,.018,.273,.051,.958,.054,oak)
    box(s*.21,.124,.126,.047,.049,.252,dark)
    x = s*.384
    ring(x,-.177,.246,.214,.032,oak,axle)
    ring(x,-.177,.246,.242,.012,slate,axle)
    for a,b in circle(.208,8):
        rod((x,-.177,.246),(x,a-.177,b+.246),.014,rope)
disc(0,-.177,.246,.053,.891,slate,8,axle)
save('run_cart_handcart')

# Bow to starboard in the sheet, long axis along the two-tile span.
outline = [(-.92,-.25),(-.47,-.392),(.37,-.392),(.76,-.245),(.985,0),
           (.76,.245),(.37,.392),(-.47,.392),(-.92,.25)]
solid((0,0,.029),outline,.058,dark)
for i,(x,y) in enumerate(outline):
    u,v = outline[(i+1)%len(outline)]
    rot = (Vector((u-x,v-y,0))).to_track_quat('X','Z').to_matrix()
    for j,m in enumerate((oak,teal,oak,rope)):
        box((x+u)/2,(y+v)/2,.084+.085*j,sqrt((u-x)**2+(v-y)**2)+.019,
            .066 if j==3 else .044,.081 if j<3 else .056,m,rot=rot)
    box(x,y,.188,.054,.054,.376,dark,.009)
for x in (-.46,.35):
    box(x,0,.254,.198,.773,.046,rope)
    for y in (-.32,.32):
        stack(x,y,.277,.015,.006,slate,6)
save('run_boat_skiff')
preview('model-preview.png')
