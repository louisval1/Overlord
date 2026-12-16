"""AR-073. blender -b --factory-startup --python-exit-code 1 -P lair_dressing.py"""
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
out = b.ROOT / "assets/models/dressing"
thumbs = b.ROOT / "assets/ui/furniture_thumbs"
for folder in (out, thumbs):
    folder.mkdir(exist_ok=True, parents=True)
iron = b.material("Pitted iron", "58575A")
stone = b.material("River stone", "736D63")
bronze = b.material("Old copper", "A37043")
water = b.material("Canal", "275052")
glint = b.material("Reflected arch", "79A397")
leaf = b.material("Lichen", "81905B")
peat = b.material("Bog moss", "415538")
rope = b.material("Hemp", "B38855")
sides = (-1,1)
rng = random.Random(73)
rand = rng.uniform
turn = lambda a: Matrix.Rotation(a,3,'Z')
def loft(profile, materials, n=10, x=0, y=0, depth=1):
    """Connect (height, radius, optional lateral drift) sections."""
    prev = None
    for j, (z, r, *shift) in enumerate(profile):
        ring = list(range(len(b.verts), len(b.verts)+n))
        b.verts.extend(Vector((x+u+sum(shift), y+v*depth, z)) for u,v in b.circle(r,n))
        if prev is None:
            b.face(ring[::-1], materials[0])
        else:
            for i in range(n):
                b.face([prev[i-1],prev[i],ring[i],ring[i-1]], materials[j-1])
        prev = ring
    b.face(prev, materials[-1])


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
view = Vector((-.62,1,.91)).normalized()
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
                              export_format='GLB', export_texcoords=False)
    raw = path.read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    acc = doc["accessors"]
    prim = [p for m in doc["meshes"] for p in m["primitives"]]
    count = sum(acc[p["indices"]]["count"]//3 for p in prim)
    coords = [acc[p["attributes"]["POSITION"]] for p in prim]
    lo, hi = [Vector(f(c[k][i] for c in coords) for i in range(3))
              for f,k in [(min,"min"),(max,"max")]]
    print("CHECK",name,count,lo,hi,flush=True)
    assert count < 1500 and abs(lo.y)<1e-5
    assert hi.x-lo.x<=1.00001 and hi.z-lo.z<=depth+.00001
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


def patch(x,y,z,r,h,m,stretch=1):
    pts = [(a*k,c*k*stretch) for (a,c),k in
           zip(b.circle(r,16),[rand(.72,1) for _ in range(16)])]
    b.solid((x,y,z+h/2),pts,h,m)


def ripple(x,y,z,r):
    for i in (0,1,2,5,6,7):
        a = i*pi/5
        rod((x+r*cos(a),y+r*sin(a),z),
            (x+r*cos(a+.62),y+r*sin(a+.62),z),.005,glint,4)


for alt in range(2):
    suffix = "_b" if alt else "_a"
    pools = [(-.18,.12,.31),(.22,-.18,.24),(.29,.16,.07)] if alt else [(0,0,.46)]
    for x,y,r in pools:
        patch(x,y,0,r,.012,water,.78)
        ripple(x,y,.014,r*.41)
        ripple(x,y,.014,r*.24)
        for i in range(3):
            taper(x+r*.93,y+i*.06,0,.042-i*.01,.009,water,.04-i*.01)
    save("puddle"+suffix)

    for i in range(19):
        a = i*2.4
        r = .08*i**.5
        x,y = r*cos(a),r*sin(a)*(.56 if alt else 1)
        s = (.162-.006*i)*rand(.7,1.04)
        if alt and i%3==0:
            box(x,y,s*.5,s*1.83,s,s,red if i else rust,.023,turn(a))
        else:
            loft([(0,s),(s*.68,s*.87),(s*rand(1,1.85),s*.46,.024)],
                 [slate,iron,stone][i%3:]+[edge,stone],5,x,y,.84)
    save("rubble"+suffix)

    for x,y,r in ([(0,0,.41)] if not alt else [(-.22,-.2,.24),(.04,0,.2),(.28,.24,.19)]):
        patch(x,y,0,r,.022,peat)
        taper(x,y,.018,r*.48,.035,peat,r*.34,9)
        for i in range(13 if not alt else 6):
            a = i*2.4
            u,v = x+r*.63*cos(a),y+r*.63*sin(a)
            taper(u,v,.014,r*.33,rand(.028,.072),leaf if i%3 else b.teal,r*.21)
            for j in sides:
                rod((u,v,.04),(u+j*.032,v+.02,rand(.09,.15)),.013,leaf,4)
    save("moss"+suffix)

patch(0,0,0,.34,.04,peat)
for x,y,h in [(0,-.1,.42),(-.17,.08,.26),(.17,.12,.18),(.21,-.09,.29),(-.05,.23,.12)]:
    taper(x,y,.02,h*.17,h*.78,ink,h*.094,8)
    loft([(h*.73,.04),(h*.77,h*.5),(h,h*.37),(h*1.1,h*.13)],
         [paper,rust,red],9,x,y)
    for a in (1,3,5):
        taper(x+h*.25*cos(a),y+h*.25*sin(a),h,h*.052,.013,paper,.008)
save("mushrooms")


def tube(points,r,m,n=5,closed=False):
    axis = Vector((0,0,1))
    rings = []
    for i,p in enumerate(points):
        tangent = (points[(i+1)%len(points)]-points[i-1] if closed else
                   points[min(i+1,len(points)-1)]-points[max(0,i-1)])
        u = tangent.cross(axis).normalized()
        v = tangent.normalized().cross(u)
        rings.append(list(range(len(b.verts),len(b.verts)+n)))
        b.verts.extend(p+u*x+v*y for x,y in b.circle(r,n))
    if not closed:
        b.face(rings[0][::-1],m)
        b.face(rings[-1],m)
    for a,c in zip(rings,rings[1:]+rings[:int(closed)]):
        for j in range(n):
            b.face([a[j-1],a[j],c[j],c[j-1]],m)


points = []
for i in range(101):
    a,r = i*pi/10,.085+i*.003
    points.append(Vector((r*cos(a),r*sin(a),.031+.006*sin(3*a))))
points.extend(map(Vector,[(.39,.19,.03),(.32,.34,.03),(.18,.41,.03),(-.12,.43,.03)]))
tube(points,.03,rope,6)
for x in (.16,.19,.22):
    box(x,0,.064,.018,.116,.024,dark,.006)
save("rope_coil")

for x,num in [(-.18,10),(.18,7)]:
    box(x,0,1.49,.19,.19,.07,iron,.032)
    for i in range(num):
        a = .22+i*pi/2
        tube([Vector((x+u*cos(a),u*sin(a),1.39-i*.142+v*1.67))
              for u,v in b.circle(.056,10)],.015,iron if i%3 else bronze,4,True)
save("hanging_chains")

for i in range(8):
    y = .875-.25*i
    box(0,y,.077*(i+1),.94,.25,.154*(i+1),slate,.018)
    for s in sides:
        box(s*.244,y,.154*(i+1),.48,.248,.068,iron if (i+s)%3 else stone,.024)
save("stone_stairs",2)

box(0,0,.066,.99,2,.132,slate)
box(0,0,.136,.68,2,.026,water)
for s in sides:
    for i in range(5):
        box(s*.41,i*.4-.8,.142,.18,.396,.284,edge if i%2 else iron,.028)
for i in range(3):
    ripple(.117*cos(i*3),i*.61-.6,.15,.134)
save("water_channel",2)

for s in sides:
    box(s*.28,0,1.08,.088,.09,2.16,oak,.013)
for i in range(8):
    z = .17+i*.252
    rod((-.336,0,z),(.336,0,z),.036,rope,8)
    if i in (0,7):
        for s in sides:
            for j in sides:
                box(s*.28,0,z+j*.053,.099,.102,.033,dark,.01)
save("ladder")

box(0,0,.07,.98,.66,.14,iron,.04)
box(0,0,.148,.68,.66,.024,water)
for s in sides:
    for i in range(4):
        box(s*.404,0,.24+i*.202,.19,.44,.198,edge if i%2 else iron,.024)
for i in range(6):
    box((i-2.5)*.108,0,.63,.104,.086,.79,oak if i%2 else dark)
for z in (.34,.88):
    box(0,.06,z,.67,.056,.076,iron)
    for s in sides:
        disc(s*.25,.095,z,.019,.026,bronze,6)
box(0,0,1.06,.99,.32,.125,stone,.032)
ripple(.02,.19,.161,.12)
save("sluice")


# Ossuary masonry and votives.
def skull(x,y,z):
    loft([(z,.064),(z+.09,.11),(z+.175,.094),(z+.204,.055)],
         [ink,paper,paper],8,x,y,.86)
    box(x,y+.058,z+.024,.111,.074,.048,paper,.012)
    for s in sides:
        disc(x+s*.043,y+.083,z+.101,.032,.03,black,6)
    disc(x,y+.094,z+.061,.015,.012,black,3)


def arch(h):
    for s in sides:
        for i in range(4):
            box(s*.417,0,(i+.5)*h/4,.154,.39,h/4-.005,
                iron if i%2 else edge,.018)
    for i in range(11):
        a = pi*(i+.5)/11
        box(.41*cos(a),0,h+.41*sin(a),.164,.402,.111,
            stone if i==5 else (iron if i%2 else edge),.014,
            Matrix.Rotation(-a,3,'Y'))


arch(.76)
panel(0,-.13,.382,.74,.764,.095,black)
disc(0,-.13,.76,.37,.095,black,22)
box(0,0,.075,.99,.49,.15,stone,.034)
for i in range(4):
    rod((-.28,.08,.185+i*.045),(.26,.1,.212+i*.036),.029,ink,6)
    for s in sides:
        taper(s*.26,.093,.154+i*.04,.048,.081,paper,.037)
skull(0,.043,.355)
save("bone_niche")

box(0,-.104,.55,.97,.17,1.1,slate,.03)
for i in range(4):
    box(0,0,i*.338+.045,.99,.43,.09,iron,.022)
    if i<3:
        for x in (-.296,0,.296):
            skull(x,.079,i*.338+.09)
save("skull_wall")


def figure():
    box(0,0,.094,.69,.59,.188,edge,.07)
    box(0,0,.212,.61,.53,.068,stone,.046)
    loft([(.24,.27),(.34,.29),(.86,.162),(1.06,.244),(1.15,.117)],
         [iron,stone,iron,stone],9,depth=.81)
    for x in (-.16,0,.16):
        rod((x,.157,.29),(x*.54,.111,.89),.052,iron)
    loft([(1.085,.19),(1.32,.173),(1.46,.09),(1.49,.026)],
         [stone,iron,stone],8)
    disc(0,.165,1.262,.118,.058,slate,8)
    for s in sides:
        rod((s*.198,.033,1.02),(s*.133,.229,.816),.087,stone,7)
        rod((s*.133,.229,.816),(s*.041,.25,.915),.066,iron)


figure()
save("hooded_statue")


def candles(x,y,z,h):
    taper(x,y,z,.057,h,paper,.05,9)
    for a in (0,1,2.6):
        rod((x+.05*cos(a),y+.05*sin(a),z+h),
            (x+.052*cos(a),y+.052*sin(a),z+h*.52),.012,paper)
    taper(x,y,z+h,.008,.027,black,.006)
    loft([(z+h+.016,.012),(z+h+.05,.031),(z+h+.132,.002,.018)],
         [fire,b.gold],6,x,y)


figure()
disc(0,-.123,1.29,.31,.055,bronze,16)
disc(0,-.09,1.29,.269,.022,b.teal,16)
for s in sides:
    box(s*.405,0,.149,.183,.41,.298,iron,.025)
    candles(s*.405,.089,.298,.168)
    rod((s*.081,.311,.684),(s*.081,.311,.875),.014,bronze)
box(0,.31,.777,.139,.132,.168,b.gold,.014)
for z in (.686,.88):
    box(0,.31,z,.202,.179,.033,bronze,.022)
save("saint_merrow_shrine")

loft([(0,.28),(.056,.295),(.102,.181),(.163,.168),(.27,.378),
      (.34,.409),(.36,.36),(.227,.17)],
     [bronze,iron,b.teal,bronze,b.teal,bronze,dark],14)
taper(0,0,.231,.194,.039,water,.223,14)
for i in range(8):
    a = pi*i/4
    taper(.146*cos(a),.146*sin(a),.268,.049,.013,bronze if i%2 else ink,.048,8)
    taper(.365*cos(a),.365*sin(a),.344,.039,.076,bronze)
save("drowned_court_bowl")

patch(0,0,0,.356,.021,ink)
for x,y,h in [(-.14,0,.206),(.057,-.08,.314),(.088,.12,.112)]:
    patch(x,y,.02,.122,.022+.01*h,paper)
    candles(x,y,.043,h)
save("candle_puddle")

# Horizontal coopered casks nested in a timber cradle.
for x in (-.443,.443):
    box(x,0,.065,.11,.69,.13,dark,.019)
for x,z in [(-.232,.227),(.232,.227),(0,.621)]:
    start = len(b.verts)
    loft([(-.36,.18),(-.29,.198),(0,.226),(.29,.198),(.36,.18)],
         [dark,oak,oak,dark],10)
    for i in range(10):
        a = 2*pi*i/10
        for s in sides:
            rod((.224*cos(a),.224*sin(a),0),(.18*cos(a),.18*sin(a),s*.355),.007,dark,3)
    for s in sides:
        for d,r in [(.299,.207),(.104,.228)]:
            taper(0,0,s*d-.023,r,.046,iron,r,10)
        taper(0,0,s*.362-.008,.151,.016,oak,.151,10)
    for j in range(start,len(b.verts)):
        b.verts[j] = Vector((x,0,z))+b.front @ b.verts[j]
save("barrel_stack")

# Five closed entrances. No raised handles, switches or moving components.
box(0,0,.035,.96,.96,.07,slate,.05)
for i in range(7):
    box((i-3)*.118,0,.081,.114,.827,.059,oak if i%3 else dark,.006)
for s in sides:
    box(0,s*.296,.122,.86,.082,.026,iron,.011)
    for x in (-.36,-.12,.12,.36):
        taper(x,s*.296,.135,.021,.012,bronze,.016)
save("trapdoor")

taper(0,0,0,.49,.097,iron,.477,16)
taper(0,0,.096,.408,.009,black,.408,16)
for i in range(-4,5):
    x = i*.085
    box(x,0,.117,.041,2*(.415**2-x**2)**.5,.044,iron,.008)
for x,y in b.circle(.445,8):
    taper(x,y,.097,.024,.015,bronze,.02)
save("sewer_grate")

box(0,0,.07,.73,.997,.14,edge,.081)
box(0,0,.155,.65,.933,.069,stone,.079)
box(0,0,.197,.536,.816,.022,iron,.062)
for s in sides:
    rod((0,-.24,.233),(.195*s,.121,.233),.037,ink)
    rod((.195*s,.121,.233),(0,.266,.233),.037,ink)
taper(0,0,.211,.076,.041,bronze,.07,8)
save("crypt_slab")

for s in sides:
    box(s*.43,0,.771,.132,.28,1.542,edge,.02)
    for i in range(3):
        box(s*(.064+i*.119),0,.731,.115,.105,1.449,oak if i!=1 else dark)
    for z in (.285,1.185):
        box(s*.221,.082,z,.348,.067,.091,iron,.01)
        for x in (.091,.311):
            disc(s*x,.122,z,.021,.016,bronze,7)
box(0,0,1.527,.995,.312,.164,iron,.026)
save("cellar_door")

arch(1.15)
for i in range(-3,4):
    x = i*.095
    h = 1.16+(.36**2-x**2)**.5
    box(x,0,h/2,.046,.072,h,iron,.009)
for z in (.191,.932):
    box(0,.045,z,.81,.07,.09,b.teal,.009)
    for i in (-3,0,3):
        disc(i*.095,.088,z,.023,.032,bronze,6)
box(0,0,.04,.98,.46,.08,slate,.029)
save("canal_gate")
