"""Run with blender -b --factory-startup -P command_center.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/command_center"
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


body = material("Charcoal", "2B2D31")
rim = material("Brushed trim", "2B2D31", shade=2.2)
dark = material("Recess", "2B2D31", shade=.29)
blue = material("Navy", "16213A")
amber = material("Amber", "F2A541", 1.2)
glass = material("CRT glass", "2EC4B6", .45, .055)
line = material("Radar", "2EC4B6", 2)
verts, faces, colors = [], [], []
# Blender +Y becomes glTF -Z. Work in local XY for panels and dials.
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


def box(x, y, z, w, d, h, mat=body, cut=0, rot=I):
    a, b, c = w/2, d/2, cut
    shape = [(-a,-b),(a,-b),(a,b),(-a,b)]
    if c:
        shape = [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),
                 (a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]
    solid((x,y,z), shape, h, mat, rot)


def panel(x,y,z,w,h,d,mat=body,c=0):
    box(x,y,z,w,h,d,mat,c,front)


def circle(r,n):
    return [(r*cos(i*2*pi/n), r*sin(i*2*pi/n)) for i in range(n)]


def disc(x,y,z,r,d,mat,n=12,rot=front):
    solid((x,y,z),circle(r,n),d,mat,rot)


def orbit(x,y,z,r,b,stroke,angle=0,n=32):
    start = len(verts)
    for t in (0,stroke):
        for u,v in circle(1,n):
            a, h = u*(r-t), v*(b-t)
            verts.append((x+a*cos(angle)-h*sin(angle),y,z+a*sin(angle)+h*cos(angle)))
    for i in range(start,start+n):
        j = start+(i-start+1)%n
        face([i,i+n,j+n,j],line)


def export(name, location, angle=0):
    lo = [min(v[i] for v in verts) for i in range(3)]
    hi = [max(v[i] for v in verts) for i in range(3)]
    origin = Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([Vector(v)-origin for v in verts],[],faces)
    mats = list(dict.fromkeys(colors))
    for m in mats:
        mesh.materials.append(m)
    for f,m in zip(mesh.polygons,colors):
        f.material_index = mats.index(m)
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
    parts = gltf["meshes"][0]["primitives"]
    triangles = sum(gltf["accessors"][p["indices"]]["count"] for p in parts)//3
    print(name, triangles, "triangles", [round(h-l,4) for h,l in zip(hi,lo)])
    assert triangles < 2000
    obj.location = location
    obj.rotation_euler.z = angle
    verts.clear()
    faces.clear()
    colors.clear()


# Twin cabinets and a recessed knee well.
box(0,-.36,.38,1.4,.24,.72,dark)
box(0,0,.68,2,.72,.14,body,.055)
panel(0,-.235,.99,1.95,.68,.47,body,.09)
panel(0,-.235,1.31,.94,.18,.46,body,.07)
for x,r in [(0,.335),(-.6,.204),(.6,.204)]:
    disc(x,.02,1.05,r,.09,rim,20)
    disc(x,.07,1.05,r-.024,.025,dark,20)
    disc(x,.086,1.05,r-.048,.012,glass,20)
    orbit(x,.094,1.05,r*.6,r*.6,.008,n=16)
    panel(x,.095,1.05,r*1.52,.006,.002,line)
    panel(x,.095,1.05,.006,r*1.52,.002,line)
    disc(x,.098,1.05,.017,.006,line,8)
for i in range(4):
    box((i-1.5)*.145,.235,.765,.115,.093,.03,amber)
slope = Matrix.Rotation(-.91,3,'X')
for s in (-1,1):
    x = s*1.075
    box(x,0,.045,.8,.94,.09,dark,.055)
    box(x,-.008,.35,.85,.984,.56,body,.08)
    panel(x,.49,.35,.65,.48,.006,rim)
    for a in (-.27,.27):
        for z in (.16,.54):
            disc(x+a,.496,z,.022,.008,body,6)
    # Side profile extruded along X.
    x = s*1.16
    solid((x,0,0),[(-.5,.63),(.5,.63),(.5,.71),(.265,.8),
          (-.04,1.19),(-.4,1.19),(-.5,1.08)],.68,body,side @ front.transposed())
    box(x,.117,1,.62,.43,.034,dark,0,slope)
    for i in range(4):
        u = x+(i-1.5)*.155
        box(u,.055,1.114,.126,.09,.03,amber,0,slope)
        box(u,.185,.949,.08,.19,.026,rim,0,slope)
        box(u,.209,.998,.032,.032,.14,rim,0,Matrix.Rotation(-.35,3,"X"))
        box(u,.235,1.066,.047,.048,.073,amber,0,Matrix.Rotation(-.35,3,"X"))
    for a in (-.115,.115):
        disc(x+a,.38,.763,.061,.044,amber,10,I)
export("console",(0,-1,.15))

panel(0,0,.6,2,1.2,.14,body,.18)
panel(0,.078,.6,1.82,1.02,.03,dark,.135)
panel(0,.094,.6,1.75,.95,.012,glass,.115)
for x in (-.65,-.325,0,.325,.65):
    panel(x,.101,.6,.004,.938,.001,glass)
for r in (.135,.27,.404):
    orbit(0,.104,.6,r,r,.008)
panel(0,.105,.6,1.74,.006,.002,line)
panel(0,.105,.6,.006,.94,.002,line)
orbit(0,.107,.6,.78,.226,.008,.33,48)
for x,z in [(0,.6),(.64,.94),(-.45,.29),(-.75,.43),(.52,.34)]:
    disc(x,.11,z,.027,.006,line)
for s in (-1,1):
    for x in (-.75,-.25,.25,.75):
        disc(x,.075,.6+s*.55,.019,.016,rim,8)
    for z in (.28,.6,.92):
        disc(.95*s,.075,z,.019,.016,rim,8)
export("wall_screen",(0,-1.4,1.65))

for i in range(5):
    a = 2*pi*i/5
    rot = Matrix.Rotation(a,3,'Z')
    box(.147*cos(a),.147*sin(a),.084,.31,.079,.056,rim,.015,rot)
    disc(.284*cos(a),.284*sin(a),.033,.047,.066,dark,8,I)
disc(0,0,.23,.067,.29,rim,12,I)
disc(0,0,.356,.12,.065,dark,12,I)
box(0,0,.435,.56,.52,.125,blue,.06)
box(0,0,.498,.53,.49,.03,blue,.052)
lean = Matrix.Rotation(-pi/2+.16,3,'X')
box(0,-.235,.735,.55,.56,.11,blue,.07,lean)
for s in (-1,1):
    box(s*.088,-.292,.74,.009,.55,.01,dark,0,lean)
    box(s*.31,0,.448,.06,.42,.06)
    for y in (-.18,.18):
        box(s*.31,y,.55,.056,.055,.22)
    box(s*.31,0,.67,.08,.49,.076,rim,.02)
export("chair",(.14,.48,.15),pi-.28)

box(0,0,.068,3,3,.136,body)
for x in range(-1,2):
    for y in range(-1,2):
        box(x,y,.143,.99,.99,.014,blue)
for i in range(7):
    u = (i-3)*.43
    disc(u,1.498,.071,.023,.004,rim,8)
    disc(-1.498,u,.071,.023,.004,rim,8,side @ front)
export("floor_3x3",(0,0,0))

# Wall interior planes align to the edges of the clear 3 m floor.
for turn in (False,True):
    start = len(verts)
    box(0,-1.58,1.5,3.16,.16,3 if not turn else 2.999)
    for x in (-1,0,1):
        panel(x,-1.5,1.49,.985,2.81,.012,body)
    panel(0,-1.474,2.935,3.16,.125,.11,rim)
    for x in (-1.5,1.5):
        panel(x,-1.48,1.44,.16,2.88,.1,rim)
        for i in range(6):
            disc(x,-1.427,.22+i*.49,.023,.016,body,6)
    for i in range(6):
        disc((i-2.5)*.49,-1.417,2.94,.023,.016,body,6)
    for i in range(3):
        z = 2.68+i*.067
        disc(0,-1.451,z,.031,2.5,rim,6,side @ front)
        for x in ((-1.22,1.22) if not turn else (1.22,)):
            disc(x,-1.451,(z+1.56)/2,.031,z-1.56,rim,6,I)
    for x in ((-1.22,1.22) if not turn else (1.22,)):
        for z in (1.59,2.42):
            panel(x,-1.437,z,.18,.062,.115,body)
        panel(x,-1.385,2,.26,.38,.14,dark,.06)
        panel(x,-1.31,2,.19,.296,.083,amber,.047)
        for z in (1.94,2.06):
            panel(x,-1.27,z,.205,.016,.025,body)
        panel(x,-1.26,2,.016,.32,.02,body)
    if turn:
        panel(.76,-1.37,.83,.59,1.42,.25,body,.065)
        for i in range(6):
            panel(.76,-1.23,.49+i*.076,.39,.034,.05,rim)
        for i in (-1,0,1):
            panel(.76+i*.14,-1.236,1.21,.068,.22,.025,amber)
        for i in range(start,len(verts)):
            verts[i] = side @ verts[i]
export("wall_corner",(.04,-.04,0))


def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


scene.world = bpy.data.worlds.new("Studio")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.062,.076,.115,1)
for pos,power,size,color in [
        ((-3,2,6),560,4,(1,.85,.74)),((1,4,4),260,3,(.7,.8,1)),
        ((-1,-3,5),400,3,(.74,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
    lamp.data.color = color
    aim(lamp,(0,0,1))
for pos,color,power in [((0,-1.13,2.05),(.04,1,.86),7),
                        ((1.1,.81,2),(1,.4,.08),9),((-1.22,-1.13,2),(1,.4,.08),8)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = color,power,.25
bpy.ops.object.camera_add(location=(-5,6,6.7))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.45))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.55
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(ROOT / 'assets/concept/rooms/command_center/model-preview.png')
bpy.ops.render.render(write_still=True)
