"""AR-050. blender -b --factory-startup --python-exit-code 1 -P hallway_furniture.py"""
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

out = b.ROOT / "assets/models/hallway"
out.mkdir(exist_ok=True)
bronze = b.material("Antique bronze", "946B47")
iron = b.material("Burnished iron", "626167")
stone = b.material("Worn limestone", "918879")
wool = b.material("Madder wool", "933F3C")
fold = b.material("Madder folds", "602933")
sides = (-1, 1)
view = Vector((-.55, 1, .8)).normalized()
right = Vector((-view.y, view.x, 0)).normalized()
back = Vector((-right.y, right.x, 0))
models = {}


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


def save(name, size, position, base=0, wall=False, flame=None):
    root = mesh(name)
    models[name] = root
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    if flame:
        flame.parent = root
        flame.select_set(True)
        flame.name = flame.data.name = "flame"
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
    print("CHECK",name,count,lo,hi)
    w,d,h = size
    assert count < 1500 and (hi-lo-Vector((w,h,d))).length < .0001
    assert abs(lo.y-base)<.0001 and abs(hi.z if wall else hi.z+lo.z)<.0001
    assert abs(hi.x+lo.x)<.0001
    if flame:
        assert "flame" in {m["name"] for m in doc["meshes"]}
        flame.name = flame.data.name = name+"_fire"
    # Only the contact sheet uses enlarged small props.
    u,v,s = position
    root.scale = (s,)*3
    root.location = right*u + back*(v/view.z) - Vector((0,0,base*s))


def link(y,z,r,h,mat):
    pts = [(0,y,z+h),(r,y,z),(0,y,z-h),(-r,y,z)]
    for a,c in zip(pts,pts[1:]+pts[:1]):
        rod(a,c,.008,mat,5)


loft([(.959,.035), (1.03,.068), (1.092,.033,.015), (1.157,.002,-.022)], [fire]*3,7)
flame = mesh("flame")
loft([(.9,.08),(.93,.145),(.956,.145),(.97,.107)], [slate,bronze,edge],8)
loft([(1.148,.175),(1.167,.175),(1.228,.058),(1.25,.034)], [bronze,slate,iron],8)
for x,y in b.circle(.119,6):
    rod((x,y,.948),(x,y,1.16),.012,edge)
link(0,1.282,.035,.042,bronze)
for z in (1.332,1.37):
    bpy.ops.mesh.primitive_torus_add(major_segments=8,minor_segments=4,major_radius=.023,
                                    minor_radius=.007,location=(0,0,z),
                                    rotation=(pi/2,0,0 if z<1.35 else pi/2))
    obj = bpy.context.object
    start = len(b.verts)
    b.verts.extend(obj.matrix_world @ v.co for v in obj.data.vertices)
    for p in obj.data.polygons:
        b.face([start+i for i in p.vertices],edge)
    bpy.data.objects.remove(obj,do_unlink=True)
save("hanging_lantern",(.35,.35,.5),(-3,1.08,2),.9,flame=flame)

for x,h in [(-.13,.85),(.13,.91),(0,1)]:
    loft([(.602,.061),(.709,.107),(.77,.06,.023),(h,.002,-.04)], [fire]*3,7,x)
flame = mesh("flame")
loft([(.39,.117),(.437,.19),(.59,.33),(.61,.35),(.65,.35),(.65,.303),(.565,.25)],
     [bronze,edge,black,iron,bronze,slate],12)
taper(0,0,.562,.25,.046,rust,.27,12)
for x,y in b.circle(1,3):
    taper(.276*x,.276*y,0,.045,.05,edge,.036)
    rod((.276*x,.276*y,.032),(.138*x,.138*y,.427),.036,slate,6)
    rod((.145*x,.145*y,.277),(.285*x,.285*y,.55),.022,bronze)
    rod((.31*x,.31*y,.613),(.32*x,.32*y,.699),.02,edge)
save("brazier",(.7,.7,1),(-2.85,-.52,1.16),flame=flame)

for i in (-1,0,1):
    box(0,.152*i,.46,2,.146,.08,oak if i else bronze,.025)
box(0,0,.214,1.78,.077,.093,dark,.015)
for s in sides:
    x = .753*s
    box(x,0,.396,.18,.436,.064,dark,.02)
    box(x,0,.04,.212,.44,.08,edge,.033)
    for t in sides:
        rod((x,t*.14,.056),(x,t*.067,.38),.071,oak,6)
        for y in (-.15,0,.15):
            taper(x+.045*t,y,.492,.016,.008,black,.013)
    box(x,0,.159,.17,.312,.04,bronze,.02)
save("bench",(2,.45,.5),(-.92,-.53,1))

for guild in (False,True):
    rod((-.27,.025,1.325),(.27,.025,1.325),.014,dark,8)
    for s in sides:
        disc(s*.275,.025,1.325,.025,.05,bronze,8)
        panel(s*.188,.026,1.268,.061,.135,.033,ink)
    for i in range(-3,4):
        x = i*.07
        hem = lambda u: .45+abs(u)*.62
        y = .019+.005*(i%2)
        relief([(x-.035,hem(x-.035)),(x,hem(x)),(x+.035,hem(x+.035)),
                (x+.035,1.262),(x-.035,1.262)],y,.014,wool if i%2 else red)
        relief([(x-.035,hem(x-.035)+.04),(x,hem(x)+.04),(x+.035,hem(x+.035)+.04),
                (x+.035,hem(x+.035)+.065),(x,hem(x)+.065),(x-.035,hem(x-.035)+.065)],y+.008,.004,ink)
    for s in sides:
        panel(s*.223,.032,.94,.017,.637,.005,ink)
    if guild:
        # Split lozenge enclosing a suspended ember.
        for s in sides:
            pts = [(.012,.707),(.192,.914),(.036,1.122),(.081,.935)]
            relief([(x*s,z) for x,z in pts[::s]],.035,.006,paper)
        relief([(0,.862),(.048,.924),(0,1.064),(-.048,.924)],.036,.006,paper)
    save("banner_guild" if guild else "banner_plain",(.6,.05,.9),
         (-.48 if guild else -1.62,1.05,1.32),.45,True)

# Segmented arch with a projecting keystone and a shadowed hood.
panel(0,.025,.65,.84,.86,.05,black)
disc(0,.026,.9,.374,.052,black,16)
for i in range(9):
    a,c = i*pi/9+.009,(i+1)*pi/9-.009
    r = .45/sin(a) if i==4 else .427
    relief([(q*cos(t),.9+q*sin(t)) for q,t in [(.306,a),(r,a),(r,c),(.306,c)]],
           .115,.23 if i==4 else .2,stone if i==4 else [edge,iron][i%2])
for s in sides:
    for i in range(3):
        panel(.367*s,.105,.357+i*.211,.13,.206,.21,[edge,iron,edge][i],.012)
    box(.367*s,.128,.892,.166,.256,.045,stone,.014)
box(0,.15,.2,.9,.3,.1,iron,.034)
box(0,.143,.281,.54,.26,.07,stone,.025)
loft([(.314,.22),(.59,.146),(.786,.194),(.85,.093)], [iron,edge,stone],10,0,.141,.59)
loft([(.785,.155),(.976,.14),(1.08,.087),(1.12,.018,-.028)], [stone]*3,9,0,.142,.82)
relief([(-.08,.873),(0,.812),(.08,.873),(.061,.964),(0,1.013),(-.061,.964)],.267,.026,black)
for s in sides:
    rod((s*.15,.156,.742),(s*.047,.245,.625),.052,stone,7)
    rod((s*.047,.245,.625),(s*.008,.254,.68),.03,ink)
    relief([(s*x,z) for x,z in [(.04,.345),(.118,.345),(.057,.604)][::s]],.227,.031,stone)
save("statue_niche",(.9,.3,1.2),(.9,1,1.13),.15,True)

for end in (False,True):
    finish = .42 if end else .5
    def stripe(x,width,z,mat):
        box(x,(finish-.5)/2,z,width,finish+.5,.004,mat)
    box(0,(finish-.5)/2,.007,1,finish+.5,.014,fold)
    stripe(0,.703,.015,red)
    for s in sides:
        stripe(.463*s,.015,.016,ink)
        stripe(.372*s,.033,.016,ink)
        for i in range(8):
            b.solid((.417*s,i/8-.4375,.018),[(0,-.04),(.022,0),(0,.04),(-.022,0)],.004,wool)
    for y in (-.25,.25):
        for r,z,mat in [(.174,.0174,fold),(.134,.018,ink),(.097,.0185,rust),(.054,.019,paper)]:
            b.solid((0,y,z),b.circle(r,4),.002,mat)
    if end:
        box(0,.395,.019,.916,.028,.002,ink)
        for i in range(37):
            length = .08-.006*((i*7)%5)
            box((i-18)*.026,.417+length/2,.008,.018,length+.006,.009,ink if i%3 else paper)
    save("rug_runner_end" if end else "rug_runner_mid",(1,1,.02),
         (2.12 if end else .65,-2.13,1.17))

box(0,0,.04,.6,.6,.08,black,.08)
box(0,0,.087,.575,.575,.052,edge,.075)
# Flush cap around a recessed slot.
b.solid((0,0,.116),[(-.2125,-.2875),(.2125,-.2875),(.2875,-.2125),
                    (.2875,.115),(-.2875,.115),(-.2875,-.2125)],.008,edge)
b.solid((0,0,.116),[(-.2735,.2265),(.2735,.2265),(.2125,.2875),
                    (-.2125,.2875)],.008,edge)
for sign in sides:
    pts = [(.17,.115),(.2875,.115),(.2875,.2125),(.2735,.2265),(.17,.2265)]
    b.solid((0,0,.116),[(sign*x,y) for x,y in pts[::sign]],.008,edge)
box(0,.171,.113,.339,.111,.002,black)
for i in range(9):
    rod((-.124+i*.03,.143,.114),(-.11+i*.03,.197,.114),.006,ink,6)

save("trap_mount",(.6,.6,.12),(-1.96,-2.13,1.75))

# Sentry station with a shallow stone tread and a crook.
box(0,0,.028,.7,.7,.056,edge,.114)
box(0,.052,.058,.525,.486,.012,slate,.095)
box(.113,-.205,.604,.147,.147,1.1,oak,.016)
for z in (.12,.77,1.15):
    box(.113,-.205,z,.184,.184,.1,iron,.025)
for z in (.172,.75):
    box(-.074,-.123,z,.474,.089,.085,dark,.012)
    for x in (-.237,-.095):
        box(x,-.062,z,.099,.069,.064,bronze,.019)
for x,h in [(-.237,1.2),(-.095,1.104)]:
    taper(x,-.066,.055,.022,h-.243,oak,.022)
    taper(x,-.066,h-.19,.034,.041,bronze,.031)
    taper(x,-.066,h-.15,.045,.15,iron,.002,4)
hook = [(.11,1.05),(.278,1.05),(.31,.998),(.279,.947),(.242,.97)]
for (x,z),(u,v) in zip(hook,hook[1:]):
    rod((x,-.185,z),(u,-.185,v),.018,iron)
for s in sides:
    box(.087*s,.094,.066,.088,.202,.006,ink,.03)
save("guard_post",(.7,.7,1.2),(.97,-.6,1.02))

for ringing in (False,True):
    loft([( .841,.09),(.855,.09),(.873,.074),(.94,.058),(1.015,.049),(1.046,.018)],
         [bronze,ink,bronze,bronze,ink],12,0,.16)
    taper(0,.16,.822,.012,.248,edge,.012)
    taper(0,.16,.8,.014,.032,bronze,.025)
    if ringing:
        pivot = Vector((0,.16,1.07))
        for v in b.verts:
            v[:] = pivot+Matrix.Rotation(.355,3,'Y') @ (v-pivot)
        for i in range(7):
            a,c = -.6+i*.12,-.6+(i+1)*.12
            relief([(r*sin(t),1.07-r*cos(t)) for r,t in
                    [(.257,a),(.27,a),(.27,c),(.257,c)]],.233,.006,paper)
    panel(0,.018,1.156,.35,.288,.036,edge,.067)
    for s in sides:
        disc(.123*s,.04,1.155,.019,.014,bronze,6)
    box(0,.11,1.169,.049,.21,.043,dark)
    rod((0,.028,1.048),(0,.131,1.165),.018,bronze)
    link(.16,1.096,.036,.055,iron)
    save("signal_bell_ringing" if ringing else "signal_bell_idle",(.35,.25,.5),
         (3.04 if ringing else 2.13,1.15,1.97),.8,True)

for x,y,z,w,d in [(0,0,0,.9,.9),(.128,-.112,.45,.584,.607)]:
    box(x,y,z+.225,w-.064,d-.064,.401,dark)
    for s in sides:
        for i in range(4):
            box(x+(i-1.5)*(w-.1)/4,y+s*(d/2-.033),z+.224,(w-.11)/4,.028,.34,oak if i%2 else bronze)
            box(x+s*(w/2-.033),y+(i-1.5)*(d-.1)/4,z+.224,.028,(d-.11)/4,.34,oak)
            if s == 1:
                box(x+(i-1.5)*(w-.1)/4,y,z+.421,(w-.11)/4,d-.1,.029,oak if i%2 else dark)
        for t in sides:
            box(x+s*(w/2-.035),y+t*(d/2-.035),z+.225,.07,.07,.43,oak)
            disc(x+s*(w/2-.04),y+d/2-.004,z+.225+t*.18,.014,.006,black,6)
        for level in (.034,.416):
            box(x,y+s*(d/2-.029),z+level,w,.052,.068,oak)
            box(x+s*(w/2-.029),y,z+level,.058,d-.111,.068,oak)
        box(x,y+s*(d/2-.012),z+.225,((w-.123)**2+.285**2)**.5,.023,.059,dark,
            rot=Matrix.Rotation(-b.atan2(.285,w-.123),3,'Y'))
loft([(.45,.097),(.517,.142),(.643,.135),(.748,.047,.031),(.802,.074,.023)],
     [ink,paper,ink,paper],9,-.297,.188,1.26)
taper(-.266,.188,.739,.058,.029,dark,.054,9)
save("crate_stack",(.9,.9,.9),(2.74,-.58,1.06))

box(0,0,-.052,40,40,.1,slate)
mesh("Backdrop")
scene.world = bpy.data.worlds.new("Vault")
scene.world.color = (.23,.21,.22)
for pos,power,size,color in [((-4,3,7),970,5,(1,.81,.65)),((4,-2,5),690,4,(.81,.85,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,size,color
    lamp.rotation_euler = (-lamp.location).to_track_quat('-Z','Y').to_euler()
target = Vector((0,0,.06))
bpy.ops.object.camera_add(location=target+view*15)
scene.camera = bpy.context.object
scene.camera.rotation_euler = (-view).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 7.65
scene.render.engine = 'CYCLES'
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1920,1440
scene.render.resolution_percentage = 100
scene.render.filepath = str(out/'model-preview.png')
bpy.ops.render.render(write_still=True)

