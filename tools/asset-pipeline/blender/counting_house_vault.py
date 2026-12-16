"""Run with blender -b --factory-startup -P counting_house_vault.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/counting_house_vault"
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
    if name.startswith("vault_door"):
        origin.y = 0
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

import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from finale_preview import sheet

mint = material("Illuminated gilt","E0A84A",.55)
cells = []


def save(name):
    export(name,(0,0,0))
    obj = scene.objects[name]
    cells.append([obj.data])
    bpy.data.objects.remove(obj,do_unlink=True)


def crown(y,z):
    shape = [(-.21,-.12),(.21,-.12),(.26,.14),(.115,.035),
             (0,.21),(-.115,.035),(-.26,.14)]
    solid((0,y,z),shape,.015,black,Matrix.Rotation(pi/2,3,'X'))
    panel(0,y,z-.155,.42,.038,.016,black)


for closed in (True,False):
    for i in range(16):
        a = i*pi/8
        for r,d,w,m in [(.899,.41,.174,edge if i%2 else slate),(.822,.43,.027,gold)]:
            box(r*cos(a),0,1+r*sin(a),w,d,r*.39,m,0,Matrix.Rotation(-a,3,'Y'))
        disc(.91*cos(a),.212,1+.91*sin(a),.032,.03,mint,6)
    for x in (-.84,.84):
        box(x,0,.23,.32,.48,.46,slate,.035)
        box(x,0,.064,.32,.52,.12,edge,.04)
    if closed:
        for r,y,d,m in [(.815,0,.32,black),(.76,.16,.042,edge),(.69,.19,.03,gold),
                        (.66,.21,.03,slate),(.34,.24,.065,black),(.29,.28,.04,mint)]:
            disc(0,y,1,r,d,m,24)
        for a,b in circle(.5,8):
            rod((a*.6,.246,1+b*.6),(a*1.29,.246,1+b*1.29),.046,gold)
        for a,b in circle(.49,3):
            disc(a,.285,1+b,.097,.06,mint,8)
            disc(a,.32,1+b,.037,.016,black,6)
            panel(a,.32,.958+b,.033,.058,.02,black)
        crown(.309,1)
    save('vault_door_'+('closed' if closed else 'open'))

for present in (True,False):
    for z,r,h,m in [(0,.49,.12,edge),(.12,.43,.045,gold),(.165,.37,.66,slate),
                    (.825,.41,.05,gold),(.875,.48,.105,edge),(.98,.44,.028,black)]:
        disc(0,0,z+h/2,r,h,m,8,I)
    for x,y in circle(.36,8):
        taper(x,y,.165,.052,.66,edge,.034)
    if present:
        tilt = Matrix.Rotation(.74,3,'X')
        pivot = Vector((0,0,1.35))
        for y,w,h,d,m in [(0,.68,.8,.18,paper),(-.105,.74,.86,.042,gold),
                          (.105,.74,.86,.042,mint),(.13,.626,.75,.014,dark),
                          (.145,.587,.71,.022,mint)]:
            box(*(pivot+tilt@Vector((0,y,0))),w,d,h,m,0,tilt)
        start = len(verts)
        crown(.166,0)
        box(.14,0,-.48,.085,.032,.21,red)
        box(.33,0,0,.085,.258,.86,gold)
        for v in verts[start:]:
            v.xyz = pivot+tilt@v
    save('ledger_plinth_'+('present' if present else 'taken'))

box(0,0,.074,1,.96,.148,slate,.06)
for k in range(5):
    for j in range(5-k):
        for x in (-.23,.23):
            box(x,(j-(4-k)/2)*.177,.21+k*.123,.443,.17,.118,
                mint if (j+k)%3 else gold,.027)
save('gold_bar_stacks')

for tall in (False,True):
    h = .89 if tall else .49
    box(0,0,h/2,.96,.74,h,slate,.058)
    for z in (.055,h-.17,h-.034):
        box(0,0,z,1,.78,.066,edge,.06)
    for x in (-.36,.36):
        box(x,0,h/2,.083,.8,h+.022,gold,.018)
    panel(0,.4,h-.18,.2,.24,.045,mint,.04)
    disc(0,.43,h-.18,.05,.03,black,6)
    if tall:
        for z in (.22,.48):
            panel(0,.38,z,.58,.21,.04,black,.024)
            panel(0,.42,z,.18,.038,.05,gold)
    save('strongbox_'+('tall' if tall else 'low'))

for x in (-.72,.72):
    box(x,0,.44,.32,.74,.88,dark,.05)
    for z in (.09,.77):
        box(x,0,z,.37,.79,.092,gold,.04)
box(0,0,.89,2,.94,.14,oak,.05)
box(0,0,.965,1.26,.73,.015,teal)
for i in range(4):
    box(.14,0,.985+i*.021,.55,.48,.02,paper,0,Matrix.Rotation(i*.053,3,'Z'))
for x in (-.72,-.53,-.34):
    taper(x,0,.96,.074,.16+x*.12,mint,.074,10)
taper(.74,0,.96,.105,.16,black,.063)
rod((.74,0,1.1),(.93,0,1.49),.024,paper)
save('counting_desk')

for i in range(-5,6):
    box(i*.187,0,1,.063,.083,2,edge)
    for z in (.38,1.62):
        disc(i*.187,.088,z,.048,.046,gold,4)
for z in (.07,.38,1.62,1.93):
    box(0,0,z,2,.16,.103,slate)
save('iron_grille')

taper(0,0,0,.035,.24,gold,.168)
taper(0,0,.24,.074,.89,edge,.033)
for x,y in circle(.405,7):
    rod((0,0,.18),(x,y,.28),.032,gold)
    rod((x,y,.28),(0,0,.87),.012,edge)
    taper(x,y,.25,.041,.085,gold,.088)
    taper(x,y,.335,.043,.18,paper,.041)
    taper(x,y,.515,.036,.103,fire)
save('chandelier')

solid((0,0,0),[(-.425,1.85),(-.425,.34),(0,0),(.425,.34),(.425,1.85)],.046,slate,Matrix.Rotation(pi/2,3,'X'))
rod((-.5,0,1.85),(.5,0,1.85),.045,gold)
for x in (-.372,.372):
    panel(x,.028,1.1,.029,1.47,.017,gold)
    rod((x,.034,.37),(0,.034,.086),.018,gold)
disc(0,.04,1.13,.315,.034,mint,7)
crown(.066,1.13)
for x,y in circle(.24,7):
    disc(x,.045,.573+y*.57,.027,.03,gold,6)
save('counting_house_banner')
sheet(OUT/'vault-preview.png',cells,4,2.68)

# Assembly proof only. The floor indicates the 5 by 5 placement grid.
for x in range(-2,3):
    for y in range(-2,3):
        box(x,y,-.068,.985,.985,.136,slate if (x+y)%2 else black,.036)
floor = bpy.data.meshes.new('Layout')
floor.from_pydata(verts,[],faces)
floor.materials.append(slate)
floor.materials.append(black)
for poly, mat in zip(floor.polygons,colors):
    poly.material_index = int(mat==black)
arrangement = [
    ([floor],0,0,0,0), (cells[0],.5,-2,0,0), (cells[2],0,0,0,0),
    (cells[4],2,0,0,0), (cells[5],2,-1,0,0), (cells[6],2,-2,0,0),
    (cells[7],-1.5,2,0,0), (cells[8],-1.5,-2,0,0),
    (cells[9],-1.6,.25,1.55,0), (cells[10],-2,-1.8,.06,0)]
sheet(OUT/'vault-layout.png',[a[0] for a in arrangement],4,
      layout=[a[1:] for a in arrangement])
