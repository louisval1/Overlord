"""Run with blender -b --factory-startup -P cellar_kitchen.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/cellar_kitchen"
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
    if name == "hearth":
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

def vessel(x,y,profile,mats,n=10):
    """Turn a bottom-to-rim profile, including any inward lip."""
    start = len(verts)
    for z,r in profile:
        verts.extend(Vector((x+a,y+b,z)) for a,b in circle(r,n))
    face(list(reversed(range(start,start+n))),mats[0])
    for mat in mats:
        for j in range(n):
            a,b = start+j,start+(j+1)%n
            face([a,b,b+n,a+n],mat)
        start += n
    face(list(range(start,start+n)),mats[-1])


leaf = material("Sage","848448")
broth = material("Stew","B35421")
grain = material("Cut oak","956344")
ember = material("Embers","E0A84A",3)

# Fire and mantel candle tips share one switch.
for i in range(7):
    x = (i-3)*.108
    taper(x,.14,.16,.082,.16+.08*(i%3),fire,.005,5)
    box(x,.21,.132,.084,.075,.034,ember)
for x,h in [(-.61,.27),(-.49,.19),(.57,.24)]:
    taper(x,.16,1.53+h-.08,.025,.08,fire,.002,5)
part("Flames")
for x,h in [(-.61,.27),(-.49,.19),(.57,.24)]:
    taper(x,.16,1.53,.05,h-.08,paper,.045,7)
    taper(x,.2,1.53+h-.15,.009,.07,paper,.015,4)

box(0,0,.055,1.6,.8,.11,slate,.045)
box(0,-.34,.77,1.48,.12,1.32,black)
for j in range(7):
    for i in range(4):
        box((i-1.5)*.29,-.272,.205+j*.185,.281,.035,.175,rust if (i+j)%3 else red)
for s in (-1,1):
    for i in range(4):
        box(.632*s,-.036,.21+i*.207,.224,.7,.201,red if i%2 else rust)
    box(.632*s,0,.125,.29,.77,.23,edge)
    box(.632*s,-.03,1.17,.23,.7,.49,rust)
    box(.42*s,.291,.238,.055,.055,.26,black)
    taper(.42*s,.291,.36,.054,.074,edge,.004,4)
arch(0,-.026,.82,.52,.155,.7,11)
box(0,0,1.47,1.6,.8,.12,edge,.04)
box(0,.29,.22,.88,.05,.05,black)
for y in (.02,.19):
    rod((-.38,y,.176),(.38,y,.176),.067,dark,7)
vessel(0,.055,[(.39,.135),(.48,.26),(.6,.305),(.68,.305),(.77,.238),
                (.8,.26),(.83,.26),(.83,.218),(.785,.21)],
       [black,slate,teal,black,edge,slate,edge,black],12)
disc(0,.055,.793,.211,.01,broth,12,I)
for x,y in circle(.306,8):
    disc(x,y+.055,.64,.023,.026,gold,5,Vector((x,y,0)).to_track_quat('Z','Y').to_matrix())
bail = [(.28*cos(i*pi/8),.055,.69+.38*sin(i*pi/8)) for i in range(9)]
for a,b in zip(bail,bail[1:]):
    rod(a,b,.021,edge,5)
rod((0,.055,1.05),(0,.055,1.42),.027,black)
export("hearth",(1.08,-.45,.1),pi/2)


def trestle(bench=False):
    length,width,height = (2,1,.45) if bench else (2,1,.85)
    count = 4
    for i in range(count):
        box(0,(i-(count-1)/2)*(width+.004)/count,height-.05,length,(width+.004)/count-.004,.1,
            [oak,grain,oak,dark][i])
    span = length/2-.22
    box(0,0,height*.34,length-.2,.084,.084,dark)
    for s in (-1,1):
        x = s*span
        box(x,0,.05,.19,width-.02,.1,dark,.018)
        box(x,0,height-.155,.18,width-.02,.11,oak)
        for t in (-1,1):
            box(x,t*width*.245,height/2,.12,width*.21,height-.16,oak,.013)
        box(0,s*width*.35,height-.14,length-.26,.07,.08,dark)
        for i in range(4):
            for t in (-1,1):
                x0 = (i-1.5)*span/2
                rod((x0+t*span/4,s*width*.35,height-.24),
                    (x0+t*.055,s*width*.35,height-.16),.036,oak,4)


for x in (-.705,-.235,.235,.705):
    for y in (-.204,.204):
        vessel(x,y,[(.85,.075),(.906,.128),(.974,.144),(.974,.123),(.95,.115)],
               [dark,oak,grain,broth],10)
        for i in range(3):
            box(x+.048*cos(i*2),y+.042*sin(i*2),.956,.036,.029,.023,[gold,leaf,leaf][i])
part("Bowls")
trestle()
export("trestle_table",(-.47,.64,.1))
trestle(True)
export("bench",(-.47,1.64,.1))
other = scene.objects["bench"].copy()
scene.collection.objects.link(other)
other.location.y = -.01

# Wall rail with four bent hooks, links, herbs and a shallow iron pan.
box(0,-.12,.81,1.2,.16,.14,oak,.015)
for s in (-1,1):
    box(.535*s,-.099,.73,.11,.202,.34,dark)
    disc(.535*s,.01,.81,.032,.024,gold,6)
for x in (-.39,-.116,.111,.37):
    rod((x,-.1,.885),(x,.091,.885),.019,edge)
    rod((x,.091,.885),(x,.091,.67),.019,black)
    rod((x,.091,.67),(x,.174,.725),.019,edge)
    rod((x,.1,.7),(x,.1,.56),.012,gold)
for i in range(5):
    x = -.39+.045*(-1)**i
    z = .61-i*.108
    vessel(x,.1,[(z-.112,.014),(z-.073,.049),(z+.056,.052),(z+.106,.016)],
           [rust,red,rust],7)
for x in (-.116,.111):
    for i in range(7):
        a = 2*pi*i/7
        end = (x+.08*cos(a),.1+.064*sin(a),.22+.075*sin(i*4))
        rod((x,.1,.58),end,.009,leaf,4)
        taper(*end,.036,.17,leaf if i%2 else ink,.003,5)
        taper(end[0],end[1],end[2]-.092,.003,.092,leaf,.036,5)
    disc(x,.1,.543,.045,.036,gold,7,I)
rod((.37,.1,.62),(.37,.1,.31),.028,black)
start = len(verts)
vessel(0,0,[(0,.125),(.067,.162),(.067,.14),(.019,.116)],[slate,edge,black],12)
for i in range(start,len(verts)):
    verts[i] = Vector((.37,.076,.162)) + front @ verts[i]
export("pot_rack",(-.46,-1.29,1.32))

# Bowed coopered staves with raised hoops.
for i in range(14):
    a,b = (i+.02)*pi/7,(i+.98)*pi/7
    start = len(verts)
    for z,r in [(0,.226),(.395,.267),(.79,.226)]:
        for t in (a,b):
            verts.append(Vector((-.132+r*cos(t),-.132+r*sin(t),z)))
    for k in (start,start+2):
        face([k,k+1,k+3,k+2],[oak,dark,grain,oak][i%4])
disc(-.132,-.132,.395,.223,.79,dark,14,I)
for z,r in [(.04,.24),(.185,.256),(.605,.256),(.75,.24)]:
    disc(-.132,-.132,z,r,.053,edge,14,I)
    for i in range(6):
        a = i*pi/3
        rod((-.132+r*.94*cos(a),-.132+r*.94*sin(a),z),
            (-.132+r*1.025*cos(a),-.132+r*1.025*sin(a),z),.016,slate)
for x,y,z,r,h in [(.222,.03,0,.178,.67),(-.114,.244,0,.156,.47),(-.132,-.132,.79,.138,.21)]:
    vessel(x,y,[(z+h*t,r*w) for t,w in [(0,.79),(.29,1),(.61,.84),(.79,.31),
            (.98,.61),(1,.47),(.85,.27)]],[ink,paper,paper,ink,paper,dark],8)
    disc(x,y,z+.79*h,r*.39,.028,gold,8,I)
    for s in (-1,1):
        rod((x,y+r*.34,z+.79*h),(x+s*r*.31,y+r*.89,z+.59*h),.012,oak)
export("barrel_sacks",(-.86,-1.035,.1))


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
    box(0,-1.57,1.29,3,.1,2.58,black)
    for row in range(9):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.556,.144+row*.287,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.275,
                rust if (row+col*3)%5<2 else red)
            # Rear face is embedded in the continuous mortar backing.
            del faces[-4], colors[-4]
    for s in (-1,1):
        box(s*1.36,-1.55,1.28,.28,.132,2.56,rust)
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
        ((-3,2,6),195,4,(1,.83,.77)),((1,4,4),107,3,(.78,.82,1)),
        ((-1,-3,5),260,3,(.74,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
    lamp.data.color = color
    aim(lamp,(0,0,1))
for pos,power in [((.71,-.45,.48),52),((.76,-.45,1.99),42)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.42,.11),power,.16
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
