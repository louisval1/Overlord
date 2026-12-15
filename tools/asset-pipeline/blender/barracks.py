"""Run with blender -b --factory-startup -P barracks.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/barracks"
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
linen = material("Linen", "C2BAB6")
stripe = material("Berth stripe", "2EC4B6", .16, .46)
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



# Berths run along local X with the guard facing +Y (Godot -Z).
end = side @ front
for x in (-1.04,1.04):
    for y in (-.4,.4):
        box(x,y,.96,.112,.112,1.92,body,.014)
        box(x,y,.055,.14,.14,.11,rim,.014)
        box(x,y,1.92,.119,.119,.03,rim,.01)
        for z in (.31,1.29,1.81):
            disc(x,y*1.14,z,.024,.016,rim,8)
    box(x,0,1.8,.08,.74,.1,rim)
for z in (.31,1.29):
    box(0,0,z,2,.84,.14,body,.03)
    box(0,.423,z,1.98,.02,.12,rim)
    for x in (-.88,-.44,0,.44,.88):
        disc(x,.438,z,.019,.015,body,8)
    box(-.755,0,z+.154,.45,.78,.17,linen,.04)
    box(.225,0,z+.16,1.51,.8,.18,blue,.035)
    box(-.334,0,z+.16,.135,.806,.186,stripe)
    panel(-.76,0,z+.31,.385,.145,.59,linen,.045)
# End ladder and tubular guard with bracket plates.
for z in (.32,.63,.94,1.25,1.56):
    box(1.04,0,z,.084,.71,.075,rim)
    for y in (-.4,.4):
        disc(1.1,y,z,.02,.016,rim,8,end)
disc(0,.416,1.66,.032,1.69,rim,10,end)
for x in (-.815,-.33,.33,.815):
    disc(x,.416,1.48,.03,.36,rim,8,I)
    panel(x,.449,1.32,.08,.155,.028,body,.012)
    disc(x,.468,1.31,.019,.015,rim,8)
export("bunk_bed",(.44,-.15,.15),pi/2)

# Chamfered trunk with raised straps and two snap clasps.
box(0,0,.218,.9,.46,.34,body,.032)
panel(0,0,.42,.9,.176,.454,body,.06)
for z in (.087,.362):
    box(0,0,z,.924,.48,.065,rim,.028)
    for x in (-.393,0,.393):
        disc(x,.244,z,.012,.012,body,8)
    for s in (-1,1):
        for y in (-.149,.149):
            disc(s*.465,y,z,.012,.012,body,8,end)
for s in (-1,1):
    x = s*.22
    for y in (-.161,.161):
        box(s*.34,y,.027,.116,.098,.054,dark,.01)
        disc(x,y,.52,.012,.012,body,8,I)
    box(x,0,.45,.47,.13,.078,rim,.035,end)
    panel(x,.25,.322,.076,.156,.035,amber,.016)
    panel(x,.267,.36,.109,.062,.032,amber,.009)
    disc(x,.27,.276,.011,.01,body,8)
export("footlocker",(-.48,-.925,.15))

panel(0,0,.19,.47,.38,.085,body,.088)
panel(0,.051,.19,.374,.328,.04,rim,.085)
panel(0,.103,.19,.335,.291,.095,amber,.071)
for s in (-1,1):
    disc(s*.207,.045,.19,.014,.015,rim,8)
    box(s*.075,.155,.19,.016,.019,.32,body)
    box(0,.155,.19+s*.057,.366,.018,.016,body)
    for t in (-1,1):
        box(s*.177,.107,.19+t*.057,.014,.104,.016,body)
        box(s*.075,.107,.19+t*.155,.016,.108,.014,body)
export("wall_lamp",(-.52,-1.39,1.86))

box(0,0,.068,1.998,2.998,.136)
for x in (-.5,.5):
    for y in (-1,0,1):
        box(x,y,.143,.99,.99,.014,blue)
for i in range(7):
    for s in (-1,1):
        disc(s*.998,(i-3)*.43,.071,.023,.004,rim,8,end)
for i in range(5):
    for s in (-1,1):
        disc((i-2)*.43,s*1.498,.071,.023,.004,rim,8)
export("floor_2x3",(0,0,0))

# Rotate the longer wall onto +X. Clear interior spans x +/-1, y +/-1.5.
for length,offset in ((2,1.5),(3,1)):
    start = len(verts)
    a = length/2
    y = -offset
    box(0,y-.08,1.5,length+.16,.16,3 if length==2 else 2.997)
    for i in range(length):
        panel(i+.5-a,y,1.49,.985,2.81,.012)
    panel(0,y+.026,2.935 if length==2 else 2.933,length+.16,.125,.11,rim)
    for x in (-a,a):
        panel(x,y+.02,1.44,.159,2.88,.104,rim)
        for i in range(6):
            disc(x,y+.073,.22+i*.49,.023,.016,body,6)
    for i in range(length*2):
        disc((i+.5-length)*.49,y+.083,2.94,.023,.016,body,6)
    for i in range(3):
        z = 2.68+i*.067
        disc(0,y+.049,z,.031,length-.36,rim,8,end)
        x = (.86 if length==3 else -.86)*(a-.21)
        disc(x+i*.067,y+.049,z/2,.031,z,rim,8,I)
    for x in (-a+.46,a-.46):
        panel(x,y+.056,2.75,.094,.31,.112,body,.012)
        for z in (2.64,2.85):
            disc(x,y+.114,z,.017,.012,rim,6)
    if length==3:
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
for pos,color,power in [((-.52,-1.16,2.05),(1,.4,.08),12)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = color,power,.25
bpy.ops.object.camera_add(location=(-6,6,7.4))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.45))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.1
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(ROOT / 'assets/concept/rooms/barracks/model-preview.png')
bpy.ops.render.render(write_still=True)
