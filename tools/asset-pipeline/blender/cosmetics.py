"""AR-084. blender -b --factory-startup --python-exit-code 1 -P cosmetics.py -- banners|decor"""
# Built-in image generation prompt for the sliced 64 px icon inputs:
# One cohesive original guild sigil texture atlas, landscape aspect ratio 2:1. Strict invisible grid FOUR columns TWO rows equal square cells. Transparent background. A single bold flat candle gold #E0A84A woodcut stencil silhouette centered in each cell, negative space cuts, chunky graphic shapes, medieval thieves guild, consistent scale, generous margins, no frames shadows or text. Top row left to right: dripping lit candle, cage lantern with loop, ornate diagonal skeleton key, crouching rat profile with curling tail. Bottom row: upright open five-finger palm, interwoven rope knot, three-point crown split by jagged crack, tilted church bell half submerged in wavy water. Exactly eight symbols.
import random
import json
import struct
import sys
from math import sin, cos, pi
from pathlib import Path

import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import (box, panel, rod, taper, disc, relief, black, slate, edge,
                         oak, dark, rust, red, paper, ink, fire, scene)
out = b.ROOT / "assets/models/cosmetics"
thumbs = b.ROOT / "assets/ui/furniture_thumbs"
for folder in (out, thumbs):
    folder.mkdir(exist_ok=True, parents=True)

def mesh(name):
    b.part(name)
    _, vs, fs, ms = b.parts.pop()
    data = bpy.data.meshes.new(name)
    data.from_pydata(vs, [], fs)
    mats = list(dict.fromkeys(ms))
    for mat in mats:
        data.materials.append(mat)
    for face, mat in zip(data.polygons, ms):
        face.material_index = mats.index(mat)
    if name.startswith("banner_"):
        uv = data.uv_layers.new()
        for idx, pair in zip(data.polygons[-1].loop_indices,[(0,0),(1,0),(1,1),(0,1)]):
            uv.data[idx].uv = pair
    data.update()
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    return obj


scene.world = bpy.data.worlds.new("Vault")
scene.world.color = (.36,.32,.31)
for pos,power,size,color in [((-3,3,5),660,4,(1,.84,.67)),((3,-2,4),490,3,(.78,.92,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,size,color
    lamp.rotation_euler = (-lamp.location).to_track_quat('-Z','Y').to_euler()
view = Vector((-.36,1,.38)).normalized()
bpy.ops.object.camera_add()
cam = scene.camera = bpy.context.object
cam.rotation_euler = (-view).to_track_quat('-Z','Y').to_euler()
cam.data.type = 'ORTHO'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 6
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 256
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'


def save(name, depth=1):
    coords = list(zip(*b.verts))
    offset = Vector([(min(a)+max(a))/2 for a in coords[:2]]+[min(coords[2])])
    for v in b.verts:
        v -= offset
    root = mesh(name)
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    path = out / (name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_yup=True,
                              export_format='GLB', export_texcoords=True)
    raw = path.read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    acc = doc["accessors"]
    prim = [p for m in doc["meshes"] for p in m["primitives"]]
    count = sum(acc[p["indices"]]["count"]//3 for p in prim)
    coords = [acc[p["attributes"]["POSITION"]] for p in prim]
    lo, hi = [Vector(f(c[k][i] for c in coords) for i in range(3))
              for f,k in [(min,"min"),(max,"max")]]
    print("CHECK",name,count,lo,hi,flush=True)
    assert count < 2000 and abs(lo.y)<1e-5
    assert hi.x-lo.x<=depth+.00001 and hi.z-lo.z<=depth+.00001
    assert hi.y <= depth+.00001
    inv = cam.rotation_euler.to_matrix().transposed()
    axes = list(zip(*(inv @ v.co for v in root.data.vertices)))
    center = Vector([(min(a)+max(a))/2 for a in axes])
    cam.location = inv.transposed() @ center + view*8
    cam.data.ortho_scale = 1.15*max(max(a)-min(a) for a in axes)
    path = thumbs/(name+".png")
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(str(path))
    img.scale(128,128)
    img.save()
    bpy.data.images.remove(img)
    bpy.data.objects.remove(root,do_unlink=True)


from bone_bunks import gold, teal, fold, rope
icons = b.ROOT / "assets/ui/icons/sigils"
names = "candle lantern key rat hand rope_knot cracked_crown drowned_bell".split()


def banner(i, name):
    cloth = [fold, slate, dark, black, rust, fold, slate, black][i]
    trim = [gold, teal, ink, teal, ink, paper, gold, teal][i]
    rod((-.48,0,1.93),(.48,0,1.93),.032,oak,8)
    for s in (-1,1):
        rod((s*.44,0,1.93),(s*.5,0,1.93),.05,gold,8)
        for x in (.17,.35):
            panel(s*x,0,1.89,.096,.22,.083,cloth,.012)
            disc(s*x,.048,1.864,.021,.018,gold,8)
    # Faceted hanging canvas, alternating pointed and swallowtail hems.
    def point(j,t,layer=0):
        x = (j-6)*.07
        hem = abs(x)*.85 if i%2==0 else (.42-abs(x))*.66
        return Vector((x,.017*cos(j*pi/3)+.025*sin(t*pi)+layer,hem+(1.84-hem)*t))
    for j in range(12):
        for low,high,mat in [(0,.024,trim),(.024,.05,cloth),(.05,.062,trim),
                             (.062,.92,cloth),(.92,.94,trim),(.94,1,cloth)]:
            k=len(b.verts)
            b.verts.extend([point(j,low),point(j,high),point(j+1,high),point(j+1,low)])
            b.face(list(range(k,k+4)),mat)
            # glTF exports this canvas double-sided.
    for s in (-1,1):
        rod((s*.393,.04,.38),(s*.393,.04,1.73),.009,trim)
    for z,r in [(.51,.044),(.63,.021),(1.57,.034)]:
        disc(0,.052,z,r,.015,trim,4)
    emblem=b.material(name,"E0A84A")
    tree=emblem.node_tree
    tex=tree.nodes.new("ShaderNodeTexImage")
    tex.image=bpy.data.images.load(str(icons/(name+".png")))
    tree.links.new(tex.outputs["Alpha"],tree.nodes["Principled BSDF"].inputs["Alpha"])
    k=len(b.verts)
    b.verts.extend(Vector((x,.055,z)) for x,z in [(.38,.71),(-.38,.71),(-.38,1.47),(.38,1.47)])
    b.face(list(range(k,k+4)),emblem)
    save("banner_"+name,2)


if sys.argv[-1]=="banners":
    for i,name in enumerate(names):
        banner(i,name)



def rug(i,name,w):
    rng=random.Random(84)
    blue=b.material("Canal dye","26505A")
    base,trim,accent=[(dark,ink,oak),(fold,rope,slate),(red,gold,rust),(blue,teal,ink)][i]
    box(0,0,.012,w,1.84,.024,base,.025)
    for s in (-1,1):
        for d,width,m in [(.055,.048,trim),(.12,.019,accent)]:
            box(s*(w/2-d),0,.026,width,1.84-2*d,.004,m)
            box(0,s*(.92-d),.026,w-2*d+width,width,.004,m)
        for j in range(16*w):
            length=.08 if j==0 or i else rng.uniform(.012,.08)
            box((j+.5)/16-w/2,s*(.92+length/2),.011,.037,length,.012,trim if j%3 else accent)
    if i<2:
        for j in range(6 if i else 3):
            x=rng.uniform(-.24,.24)*w
            y=-.62+j*(.25 if i else .62)
            box(x,y,.03,.27,.19,.007,[oak,accent,ink][j%3],.02)
            for s in (-1,1):
                for k in range(-2,3):
                    box(x+k*.05,y+s*.09,.035,.012,.046,.005,rope)
        if not i:
            for j in range(22):
                box(rng.uniform(-.35,.35)*w,rng.uniform(-.72,.72),.025,.014,rng.uniform(.04,.18),.002,oak)
    else:
        for j in range(-2,3):
            for k,r in enumerate([.20,.155,.092,.051]):
                taper(0,j*.307,.029+k*.002,r if not j else r*.63,.002,
                      [trim,accent,trim,base][k],r if not j else r*.63,4)
        for s in (-1,1):
            for j in range(-4,5):
                taper(s*(w/2-.23),j*.165,.025,.052,.004,trim,.052,4)
    save("rug_"+name,2)


def chain(points,r,m):
    for a,c in zip(points,points[1:]):
        rod(a,c,r,m)


def decor():
    amber=b.material("Lit amber","E0A84A",1.2)
    cord=[(j*.118,0,.28+.011*j*j) for j in range(-4,5)]
    chain(cord,.014,rope)
    for x,y,z in cord[1::2]:
        rod((x,0,z),(x,0,z-.07),.009,black)
        taper(x,0,z-.12,.089,.067,fold,.025)
        taper(x,0,z-.24,.055,.12,amber,.068)
        for dx,dy in b.circle(.064,6):
            rod((x+dx,dy,z-.24),(x+dx,dy,z-.12),.009,black,4)
        taper(x,0,z-.27,.052,.03,slate,.079)
    save("lantern_string")

    ring=[Vector((x,0,z)) for x,z in b.circle(.32,12)]
    chain(ring+[ring[0]],.048,dark)
    for j,p in enumerate(ring):
        v=ring[(j+1)%12]-p
        a=p+Vector((0,.05,0))-.12*v
        c=a+1.23*v+Vector((p.x*.22,0,p.z*.22))
        rod(a,c,.024,paper)
        for end in (a,c):
            disc(*end,.04,.067,ink if j%3==0 else paper,6)
    for s in (-1,1):
        rod((s*.11,0,.31),(0,0,.45),.016,rope)
        rod((0,.05,-.3),(.09*s,.06,-.46),.044,red,4)
    disc(0,.105,-.305,.074,.048,gold,8)
    save("bone_wreath")

    box(0,0,.22,.94,.34,.078,oak,.03)
    panel(0,-.13,.41,.76,.41,.055,dark,.07)
    disc(0,-.086,.528,.158,.04,fold)
    disc(0,-.057,.528,.118,.025,gold,8)
    for s in (-1,1):
        rod((s*.32,-.12,0),(s*.32,.105,.2),.046,dark,4)
        disc(s*.32,.17,.22,.022,.017,gold)
    for j,h in enumerate([.16,.28,.19,.36,.15,.23,.12]):
        x=(j-3)*.119
        y=.036+.043*sin(j*4)
        taper(x,y,.26,.047,h,paper,.043,8)
        taper(x,y,.26+h,.006,.032,black,.005)
        taper(x,y,.28+h,.021,.072,fire)
        taper(x,y+.043,.26+h*.53,.009,h*.47,paper,.015)
    save("shrine_candle_shelf")

    panel(0,-.15,.32,.4,.64,.088,oak,.079)
    panel(0,-.1,.32,.32,.55,.022,dark,.051)
    for z in (.12,.52):
        disc(0,-.069,z,.045,.035,gold,6)
    disc(0,-.061,.34,.133,.066,fold,8)
    chain([(0,-.05,.34),(0,.09,.19),(0,.235,.19),(0,.31,.31)],.042,edge)
    disc(0,.31,.32,.056,.093,gold,8)
    save("trophy_hook")

    for s in (-1,1):
        rod((0,0,.87),(s*.37,0,.66),.012,rope)
    rod((-.46,0,.64),(.46,0,.64),.022,oak)
    for j in range(-2,3):
        x=.182*j
        z=[.38,.22,.12,.29,.42][j+2]
        rod((x,0,.64),(x,0,z),.008,rope)
        for dz,m in [(.126,teal),(.174,gold)]:
            disc(x,0,z+dz,.028,.045,m,6)
        disc(x,0,z,.084,.129,paper,8)
        for s in (-1,1):
            disc(x+s*.046,.065,z,.029,.012,black,7)
            rod((x+s*.014,.138,z-.06),(x+s*.011,.158,z-.103),.011,ink)
        rod((x,.043,z-.016),(x,.144,z-.054),.04,paper,5)
        disc(x,.144,z-.053,.018,.02,black,5)
    save("rat_skull_mobile")


if sys.argv[-1]=="decor":
    view=Vector((-.64,1,1.45)).normalized()
    cam.rotation_euler=(-view).to_track_quat('-Z','Y').to_euler()
    for i,name in enumerate(["threadbare","patched","red_wool","canal_blue"]):
        rug(i,name,1 if i in (0,3) else 2)
    view=Vector((-.52,1,.45)).normalized()
    cam.rotation_euler=(-view).to_track_quat('-Z','Y').to_euler()
    decor()
