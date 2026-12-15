"""Run with blender -b --factory-startup -P guildmasters_table.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/guildmasters_table"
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
    if name == "map_table":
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
    assert tris < 2000, name
    for child in root.children:
        child.name = name + "_" + child.name
    root.location = location
    root.rotation_euler.z = angle


def chart(w,h,wall):
    # Draw the chart flat, then lift it onto the wall.
    start = len(verts)
    z = 0 if wall else .895
    box(0,0,z-.004,w,h,.024,paper,.028)
    for row in range(5):
        for col in range(8):
            x = (col-3.5)*.118
            y = (row-2)*.183
            box(x*w,y*h,z+.009,.099*w,(.12+.023*((row+col)%3))*h,
                .003,ink,0,Matrix.Rotation(.14*sin(col*2+row),3,'Z'))
    river = [(-.31,.5),(-.18,.23),(.02,.14),(.09,-.1),(.32,-.25),(.4,-.5)]
    for (a,b),(c,d) in zip(river,river[1:]):
        solid((0,0,z+.013),[(a*w-.04,b*h),(c*w-.04,d*h),
                            (c*w+.04,d*h),(a*w+.04,b*h)],.006,teal)
    if wall:
        for i in range(start,len(verts)):
            verts[i] = front @ verts[i] + Vector((0,0,.65))


for x,y in [(-.38,.14),(.05,-.22),(.31,.24)]:
    taper(x,y,.911,.052,.086,red,.017)
    taper(x,y,.997,.018,.03,red,.034)
    taper(x,y,1.027,.034,.026,red,.012)
part("HeistMarkers")
chart(1.32,.82,False)
for i in range(5):
    box(0,(i-2)*.201,.85,2,.196,.1,oak if i%2 else dark,.015)
box(0,0,.21,1.65,.12,.11,oak)
for s in (-1,1):
    x = s*.78
    box(x,0,.065,.23,.92,.13,oak,.035)
    box(x,0,.185,.18,.7,.11,dark,.02)
    for t in (-1,1):
        box(x,t*.32,.5,.13,.13,.64,oak,.015)
        box(x,t*.32,.7,.16,.16,.09,dark)
    box(0,s*.36,.75,1.85,.09,.105,dark)
    for j in range(4):
        for t in (-1,1):
            a = (j-1.5)*.35
            rod((a,s*.402,.788),(a+t*.175,s*.402,.616),.034,oak,4)
export("map_table",(0,.18,.1))

pins = [(-.66,.66),(-.18,.99),(.02,.45),(.45,.27),(.75,.63)]
for a,b in zip(pins,pins[1:]+pins[:1]):
    rod((a[0],.032,a[1]),(b[0],.032,b[1]),.014,red)
for x,z in pins:
    disc(x,.029,z,.041,.07,gold,8)
part("StringPins")
chart(2,1.3,True)
for x in (-.93,.93):
    for z in (.07,1.23):
        disc(x,.025,z,.04,.055,gold,8)
export("wall_map",(0,-1.445,.546))


def relief(points,y,d,mat):
    # Counterclockwise XZ outline, viewed from -Y.
    solid((0,y,0),points,d,mat,Matrix.Rotation(pi/2,3,'X'))


panel(0,0,.85,.8,.9,.07,dark)
for s in (-1,1):
    panel(s*.368,.041,.85,.064,.9,.06,gold)
    panel(0,.041,.432 if s<0 else 1.268,.68,.064,.06,gold)
    panel(s*.33,.055,.85,.012,.78,.04,ink)
relief([(-.14,1.27),(0,1.22),(.14,1.27),(0,1.4)],.05,.07,gold)
relief([(-.27,.47),(.27,.47),(.29,.74),(.19,.82),(.12,1.06),
        (0,1.15),(-.12,1.06),(-.19,.82),(-.29,.74)],.044,.025,red)
relief([(-.15,.83),(0,.665),(.15,.83),(0,1.0)],.062,.016,black)
for s in (-1,1):
    rod((s*.25,.07,.785),(0,.07,.63),.024,rust)
loop = [(x*.089*(1-y*.48),.05,.1500+y*.1332) for x,y in circle(1,16)]
for a,b in zip(loop,loop[1:]+loop[:1]):
    rod(a,b,.018,oak)
rod((0,.05,.27),(0,.05,.425),.022,oak)
for i in range(4):
    disc(0,.05,.28+i*.026,.042,.02,gold,8,I)
export("portrait",(1.422,-.617,.63),pi/2)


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


arch(0,0,1.1,.38,.12,.35,12)
panel(0,-.15,.55,.89,1.1,.05,black)
relief([(.41*cos(i*pi/12),1.1+.41*sin(i*pi/12)) for i in range(13)],-.15,.05,black)
for s in (-1,1):
    for i in range(5):
        box(s*.44,0,.11+i*.22,.12,.35,.216,slate if i%2 else edge)
for i in range(3):
    z = .055+i*.394
    box(0,0,z,.99,.35,.09,edge,.012)
    for x in (-.231,0,.231):
        skull(x,.038,z+.244)
    for s in (-1,1):
        a,b = (-.17,.128+s*.018,z+.105+s*.036),(.17,.128+s*.018,z+.105-s*.036)
        rod(a,b,.017,paper,4)
        for p in (a,b):
            disc(*p,.028,.04,paper,5)
export("skull_niche",(1.31,.614,.52),pi/2)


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


candles([(0,-.035,0,.068,.5),(-.091,.051,0,.054,.32),(.091,.054,0,.054,.29)])
export("candle_cluster",(.825,.19,1))
candles([(0,0,.97,.033,.23)]+[(x,y,.86,.028,.2) for x,y in circle(.112,4)])
taper(0,0,0,.034,.97,black,.026,8)
for z in (.14,.42,.74,.95):
    taper(0,0,z,.045,.02,edge,.052,8)
for x,y in circle(.112,4):
    rod((0,0,.141),(x,y,.025),.026,black)
    taper(x,y,0,.038,.052,slate,.03)
    rod((0,0,.795),(x,y,.855),.018,black)
    taper(x,y,.83,.018,.03,slate,.038)
export("candle_stand",(-1.245,-.97,.1))


def chair():
    box(0,0,.393,.56,.54,.087,dark,.025)
    box(0,.008,.46,.483,.448,.067,teal,.044)
    box(0,-.25,.65,.49,.08,.46,dark)
    relief([(-.18,.497),(.18,.497),(.18,.795),(0,.94),(-.18,.795)],-.202,.044,teal)
    for s in (-1,1):
        x = s*.256
        box(x,-.256,.501,.088,.088,1.002,oak,.009)
        box(x,.25,.29,.081,.082,.58,oak,.009)
        box(x,0,.588,.088,.6,.072,oak,.009)
        box(x,0,.16,.05,.485,.054,dark)
        for z in (.056,.94):
            box(x,-.25,z,.088,.1,.081,dark)
        taper(x,-.25,1,.044,.1,oak,.002,4)
        rod((x,-.25,.852),(0,-.25,1.05),.047,oak,4)
    box(0,.25,.154,.476,.057,.063,dark)


chair()
export("chair",(-.39,-.631,.1),-.19)
chair()
# Pleated cloak falls over both sides of the chair crest.
rows = [(-.3,.17,.19),(-.3,.83,.155),(-.25,1.058,.13),
        (-.132,.96,.15),(-.053,.68,.17),(.042,.536,.203),
        (.262,.523,.205),(.265,.175,.21),(.27,.042,.24)]
start = len(verts)
for j,(y,z,w) in enumerate(rows):
    for i in range(9):
        fold = .029*(i%2)
        verts.append(Vector(((i-4)*w/4+.024*sin(j),y+(fold*.02 if j<2 else fold),z+fold+.015*sin(i+j))))
for j in range(len(rows)-1):
    for i in range(8):
        k = start+j*9+i
        face([k,k+1,k+10,k+9],red if i%3 else rust)
export("chair_cloaked",(.61,1.075,.1),pi-.69)


box(0,0,.02,3,3,.04,black)
for i in range(6):
    for j in range(6):
        box((i-2.5)*.502,(j-2.5)*.502,.0695,.49,.49,.059,
            [slate,black,black,slate,edge][(i*7+j*j+3*j)%5],.021)
for x,y in [(-1.19,-.52),(-1.107,.021),(.97,.58),(-.66,1.21)]:
    for i in range(6):
        box(x+.024*sin(5*i),y+i*.026,.0994,.017+.071*abs(sin(i+x*5)),.016,.0012,gold)
export("floor_3x3",(0,0,0))

# Two perpendicular spans. The inner wall planes follow the tile perimeter.
for turn in range(2):
    start = len(verts)
    box(0,-1.57,1.29,3,.09,2.58,black)
    for row in range(9):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.562,.144+row*.287,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.275,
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
for pos,power in [((-1.24,-.94,1.38),64),((.81,.18,1.57),48)]:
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

