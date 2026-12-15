"""Run with blender -b --factory-startup -P fences_hoard.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/fences_hoard"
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
iron = material("Forged iron","484650")
coin = material("Mint gold","E0A84A",.74)
ruby = material("Garnet","AF2336")
silk = material("Velvet","8A3B2E",shade=.55)


def jewel(x,y,z,r,m):
    taper(x,y,z,r*.42,r*.62,m,r)
    taper(x,y,z+r*.62,r,r*.58,m,r*.45)


def ring(x,y,z,r,width,m,n=12):
    loop = [(x+a,y,z+b) for a,b in circle(r,n)]
    for a,b in zip(loop,loop[1:]+loop[:1]):
        rod(a,b,width,m,4)


def loot(z,w,d,h,count):
    # Distribute the coins along the slope of a faceted mound.
    start = len(verts)
    taper(0,0,z,1,h,gold,.14,12)
    for v in verts[start:]:
        v.x *= w
        v.y *= d
    for i in range(count):
        a = i*2.4
        t = (i/count)**.58
        x,y = w*t*cos(a),d*t*sin(a)
        level = z+h*min(1,(1-t)/.86)
        if i%9 == 3:
            jewel(x,y,level-.022,.064,ruby if i%2 else teal)
        else:
            normal = Vector((h*cos(a)/w,h*sin(a)/d,.86)).normalized()
            disc(x,y,level,.043,.018,coin if i%3 else gold,7,
                 normal.to_track_quat('Z','Y').to_matrix())


for opened in (False,True):
    if opened:
        loot(.343,.39,.20,.161,25)
        part("Treasure")
    for i in range(3):
        box(0,0,.07+i*.099,.84,.435,.097,oak if i!=1 else dark)
    for z in (.034,.307):
        box(0,0,z,.89,.46,.068,edge,.014)
    for x in (-.31,0,.31):
        box(x,0,.17,.072,.47,.34,iron)
        for z in (.04,.305):
            disc(x,.236,z,.018,.012,gold,6)
    for s in (-1,1):
        box(s*.411,0,.205,.078,.104,.068,iron)
        for a,b in zip(circle(.066,8),circle(.066,8)[1:]+[(.066,0)]):
            rod((s*.434,a[0],.154+a[1]),(s*.434,b[0],.154+b[1]),.014,gold,4)
    disc(0,.239,.257,.082,.014,gold,4)
    disc(0,.247,.27,.021,.006,black,8)
    panel(0,.247,.246,.018,.042,.006,black)
    hinge = Vector((0,-.23,.34))
    start = len(verts)
    for i in range(8):
        a,b = i*pi/8,(i+1)*pi/8
        for x,length,r,m in [(0,.85,.228,oak if i%3 else dark)]+[
                (u,.073,.25,iron) for u in (-.31,0,.31)]:
            outline = [(t*cos(k),.34+.84*t*sin(k))
                       for t,k in ((.19,a),(r,a),(r,b),(.19,b))]
            if m == iron:
                outline[0] = (.226*cos(a),.34+.84*.226*sin(a))
                outline[3] = (.226*cos(b),.34+.84*.226*sin(b))
            solid((x,0,0),outline,length,m,side @ front.inverted())
    for s in (-1,1):
        solid((s*.414,0,0),[(.212*cos(i*pi/8),.34+.17*sin(i*pi/8))
                            for i in range(9)],.026,dark,side @ front.inverted())
    if opened:
        for i in range(start,len(verts)):
            verts[i] = hinge + Matrix.Rotation(1.43,3,'X') @ (verts[i]-hinge)
        for x in (-.24,.25):
            for j in range(4):
                panel(x+j*.033,.233+.008*(j%2),.206,.034,.29,.04,
                      red if j%2 else silk)
        export("chest_open",(-.19,.39,.1),.35)
    else:
        export("chest_closed",(-.94,-.48,.1),.13)


for state,w,h,n in [('sparse',.19,.034,12),('half',.28,.13,33),('full',.36,.26,60)]:
    loot(0,w,w,h,n)
    export("coin_heap_"+state,(-.79,.94,.1),size=(.8,.8,.3) if state == "full" else None)
    bpy.context.scene.objects["coin_heap_"+state].hide_render = state != 'full'


def crate(x,y,size):
    start = len(verts)
    box(0,0,.5,.86,.86,.96,dark)
    for s in (-1,1):
        for t in (-1,1):
            box(s*.416,t*.416,.5,.144,.144,.96,oak)
            for z in (.07,.93):
                disc(s*.416,t*.491,z,.036,.018,gold,6)
        for k in (-1,1):
            rod((-.36,s*(.45+k*.018),.5-k*.36),(.36,s*(.45+k*.018),.5+k*.36),.069,oak,4)
            rod((s*(.45+k*.018),-.36,.5-k*.36),(s*(.45+k*.018),.36,.5+k*.36),.069,oak,4)
        box(0,0,.5+s*.43,1,.978,.14,oak)
    for i in range(start,len(verts)):
        verts[i] = verts[i]*size+Vector((x,y,0))


def sack(x,y,z,h):
    for a,b,r,t,m in [(0,.28,.36,.46,ink),(.28,.71,.46,.16,ink),
                      (.71,.79,.17,.17,gold),(.79,1,.13,.31,ink)]:
        taper(x,y,z+a*h,r*h,(b-a)*h,m,t*h,9)
    for s in (-1,1):
        rod((x,y+.16*h,z+.75*h),(x+s*.1*h,y+.43*h,z+.32*h),.011,gold)
    disc(x,y+.332*h,z+.57*h,.11*h,.032,red,8)
    disc(x,y+.332*h+.018,z+.57*h,.061*h,.01,ruby,4)


crate(-.18,-.18,.54)
crate(.234,.23,.42)
sack(-.18,-.18,.54,.46)
sack(.234,.23,.42,.34)
sack(.26,-.245,0,.39)
export("crate_sacks",(.96,1.01,.1),pi/2,(.9,.9,1))

# Trophy cabinet
candles([(s*.505,.02,1.56,.041,.24) for s in (-1,1)])
for i in range(8):
    panel((i-3.5)*.135,-.168,.85,.132,1.4,.055,dark)
for s in (-1,1):
    box(s*.53,0,.77,.104,.33,1.54,oak,.012)
    for z in (.09,1.45):
        box(s*.53,0,z,.14,.38,.15,dark,.01)
        disc(s*.53,.19,z,.027,.014,gold,4)
    rod((s*.41,.05,1.55),(0,.05,1.761),.038,oak,4)

for z in (.215,.982,1.52):
    box(0,0,z,1.2,.4,.08,oak,.015)
    box(0,.195,z-.024,1.14,.01,.014,gold)
for i,x in enumerate((-.34,-.115,.115,.34)):
    taper(x,0,1.022,.081,.046,gold,.024)
    taper(x,0,1.068,.021,.098,gold,.029)
    taper(x,0,1.166,.046,.137,coin,.093,8)
    taper(x,0,1.303,.095,.01,dark,.095,8)
    disc(x,.081,1.25,.037,.024,teal if i%2 else ruby,4)
for x,m in zip((-.314,0,.314),(teal,ruby,teal)):
    box(x,0,.29,.19,.179,.07,dark)
    relief([(x,.32),(x+.044,.399),(x+.051,.694),(x-.051,.694),(x-.044,.399)],0,.045,paper)
    panel(x,.024,.54,.015,.298,.006,gold)
    taper(x,0,.69,.023,.16,red,.023)
    disc(x,0,.86,.047,.062,gold,4)
    for s in (-1,1):
        rod((x,0,.7),(x+s*.119,0,.66),.027,gold)
    disc(x,.026,.699,.065,.04,gold,4)
    disc(x,.052,.699,.037,.017,m,4)
export("trophy_shelf",(-.54,-1.27,.1))

# Arched door and wheel
panel(0,-.025,.75,.87,1.5,.085,black)
disc(0,-.025,1.5,.43,.085,black,20)
arch(0,0,1.5,.38,.12,.146,11)
for s in (-1,1):
    panel(s*.44,0,.75,.12,1.5,.146,edge)
    for i in range(5):
        disc(s*.44,.075,.16+i*.293,.027,.018,ink,6)
for i in range(-2,3):
    h = 1.5+(.38**2-(abs(i)*.15+.07)**2)**.5
    panel(i*.15,.03,h/2,.143,h,.04,slate if i else iron)
for z in (.23,1.42):
    panel(-.27,.067,z,.43,.114,.05,iron,.027)
    for x in (-.415,-.14):
        disc(x,.095,z,.028,.02,gold,6)
ring(0,.102,.91,.243,.025,gold,16)
for x,z in circle(.24,6):
    rod((0,.102,.91),(x,.102,.91+z),.016,gold)
disc(0,.088,.91,.08,.078,gold,8)
disc(0,.125,.91,.046,.004,teal,6)
export("vault_door",(1.39,.165,.1),pi/2,(1,.2,2))

# Appraisal cage with a balance visible through the central opening.
box(0,0,.06,1.196,1.196,.12,edge,.021)
box(0,0,.06,1.2,1.2,.019,gold,.025)
for s in (-1,1):
    for width,h,m in [(1.196,.12,edge),(1.2,.019,gold)]:
        box(0,s*(width/2-.05),1.94,width,.1,h,m)
        box(s*(width/2-.05),0,1.94,.1,width-.2,h,m)
for i in range(-3,4):
    box(i*.134,0,1.94,.036,1.03,.044,iron)
box(0,0,1.958,1.03,.059,.047,edge,.01)
disc(0,0,1.974,.117,.042,gold,4,I)
disc(0,0,1.991,.072,.018,teal,4,I)
for s in (-1,1):
    for t in (-1,1):
        box(s*.542,t*.542,1,.105,.105,1.8,iron,.014)
        for z in (.22,1.77):
            box(s*.542,t*.542,z,.114,.114,.081,gold)
    for i in range(-3,4):
        box(s*.55,i*.134,1,.032,.032,1.8,slate)
        if s<0 or abs(i)>1:
            box(i*.134,s*.55,1,.032,.032,1.8,slate)
    box(0,s*.55,.77,1.1,.069,.089,iron)
    box(s*.55,0,.77,.069,1.1,.089,iron)
box(0,0,.429,.52,.46,.62,dark,.05)
box(0,0,.76,.91,.61,.074,red,.04)
taper(0,0,.797,.165,.114,gold,.041,8)
taper(0,0,.91,.03,.63,gold,.019)
jewel(0,0,1.53,.081,coin)
for s in (-1,1):
    x = s*.325
    rod((0,0,1.433),(x,0,1.4),.024,coin)
    taper(x,0,1.004,.06,.076,coin,.157,9)
    for a,b in circle(.15,3):
        rod((x+a,b,1.08),(x,0,1.4),.009,gold,4)
export("appraisal_cage",(.68,-.79,.1),.06)

# Export the two-tile module, extend the preview to the pilot's three-tile span.
box(0,0,.02,2,2,.04,black)
for i in range(4):
    for j in range(4):
        box((i-1.5)*.5,(j-1.5)*.5,.07,.49,.49,.06,
            [slate,black,black,slate,edge][(i*7+j*j+3*j)%5],.021)
export("floor_2x2",(0,0,0))
scene.objects["floor_2x2"].scale = (1.5,1.5,1)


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
for pos,power in [((.69,-.76,1.81),9),((-1.2,-.78,1.39),26),((-.26,.57,1.04),28),((-.54,-1,1.96),21)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.55,.24),power,.16
bpy.ops.object.camera_add(location=(-5,5,6.26))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.26))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.12
scene.view_settings.view_transform = "Khronos PBR Neutral"
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)
