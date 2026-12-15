"""Blender 5.3 -b --factory-startup -P watchers_nook.py"""
import sys
from pathlib import Path
from math import pi, sin, cos

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/rooms/watchers_nook"
b.OUT.mkdir(parents=True, exist_ok=True)
box, rod, disc = b.box, b.rod, b.disc
bronze = b.material("Cast bronze","A16B42")
rim = b.material("Polished lip","D69A60")
rope = b.material("Hemp","B49970")
cloth = b.material("Deep green canvas","28584F")
brick = [b.material(f"Kiln {i}","8A3B2E",shade=k)
         for i,k in enumerate((1,.82,.94,1.06))]
models = {}


def save(name):
    models[name] = b.export(name,(0,0,0))


def collar(x,y,z,r,h,m):
    disc(x,y,z,r,h,m,10,b.I)


def stool():
    for x in (-1,1):
        for y in (-1,1):
            rod((x*.272,y*.272,.02),(x*.192,y*.192,.745),.057,b.oak,6)
            collar(x*.27,y*.27,.045,.065,.09,b.slate)
            collar(x*.202,y*.202,.648,.069,.065,rope)
        box(0,x*.25,.228,.52,.057,.062,b.dark)
        box(x*.25,0,.228,.057,.52,.062,b.dark)
        box(0,x*.19,.704,.56,.085,.099,b.dark)
    for i,w in enumerate((.48,.68,.72,.68,.48)):
        box((i-2)*.14,0,.796,.137,w,.098,b.oak if i%2 else b.dark,.019)
    for x in (-.14,.14):
        for y in (-.19,.19):
            collar(x,y,.846,.022,.009,bronze)
    save("lookout_stool")


def tripod():
    for i in range(3):
        a = (i*2/3+.5)*pi
        def point(r,z):
            return (r*cos(a),r*sin(a),z)
        rod(point(.44,.04),point(.073,1.28),.053,b.oak,6)
        rod(point(.45,.019),point(.41,.16),.062,b.slate,6)
        rod(point(.424,.107),point(.411,.15),.066,bronze,6)
        rod(point(.314,.46),point(0,.38),.022,b.dark)
    collar(0,0,1.24,.157,.122,b.dark)
    collar(0,0,1.31,.16,.04,bronze)
    for x in (-.142,.142):
        box(x,0,1.444,.049,.115,.34,b.slate,.012)
    rod((-.19,0,1.55),(.19,0,1.55),.052,rim,10)
    start = len(b.verts)
    for y,r,d,m in [(-.39,.065,.16,b.dark),(-.46,.083,.043,bronze),
                    (-.248,.088,.18,bronze),(-.17,.108,.04,rim),
                    (.083,.126,.48,b.dark),(.03,.131,.16,b.teal),
                    (.31,.151,.19,bronze),(.215,.157,.034,rim),
                    (.407,.177,.091,rim),(.454,.151,.011,b.black),
                    (.461,.127,.008,cloth)]:
        disc(0,y,0,r,d,m,12)
    disc(.05,.467,.055,.029,.006,b.teal,6)
    for v in b.verts[start:]:
        v.rotate(Matrix.Rotation(.19,3,'X'))
        v.z += 1.55
    save("spyglass_stand")


def bell():
    for x in (-.369,.369):
        box(x,0,.91,.119,.15,1.82,b.oak,.014)
        box(x,0,.082,.21,.72,.164,b.dark,.037)
        for s in (-1,1):
            rod((x,s*.29,.141),(x,0,.55),.044,b.oak)
        for z in (.57,1.68):
            box(x,0,z,.143,.173,.088,b.slate,.01)
            disc(x,0,z,.028,.186,rim,8)
    box(0,0,1.816,.97,.19,.144,b.dark,.021)
    for x in (-.37,.37):
        for i in (-1,0,1):
            box(x+.036*i,0,1.816,.031,.208,.17,rope)
    collar(0,0,1.65,.048,.245,b.slate)
    profile = [(1.065,.288,rim),(1.12,.288,bronze),(1.2,.214,bronze),
               (1.47,.163,bronze),(1.553,.098,rim),(1.592,.08,rim)]
    for (z,r,m),(top,t,_) in zip(profile,profile[1:]):
        b.taper(0,0,z,r,top-z,m,t,14)
    collar(0,0,1.23,.218,.038,b.teal)
    collar(0,0,1.452,.18,.023,rim)
    collar(0,0,1.02,.062,.123,b.slate)
    rod((0,0,1),(.045,.14,.58),.021,rope,7)
    collar(.045,.14,.577,.048,.084,b.red)
    b.taper(.045,.14,.407,.066,.135,rope,.024)
    save("bell_post")


def flag():
    for z,r,h,m in [(.065,.31,.13,b.slate),(.152,.235,.044,b.edge),
                    (.224,.128,.11,bronze),(1.22,.049,2.1,b.oak),
                    (2.23,.075,.085,bronze)]:
        collar(0,0,z,r,h,m)
    b.taper(0,0,2.27,.088,.16,rim)
    rod((-.46,0,2.119),(.46,0,2.119),.041,b.dark,8)
    for s in (-1,1):
        disc(s*.422,0,2.119,.064,.058,bronze,8,b.side @ b.front)
        for x in (.13,.32):
            box(s*x,0,2.084,.061,.222,.16,rope,.009)
    # Double-sided swallowtail with a stitched eye on both sides.
    for s in (-1,1):
        start = len(b.verts)
        y = s*.094
        b.relief([(-.39,1.03),(0,1.312),(.39,1.03),(.39,2.05),(-.39,2.05)],y,.027,cloth)
        for x in (-.35,.35):
            box(x,y,1.596,.062,.034,.905,b.teal)
        for z in (1.955,1.902):
            box(0,y,z,.77,.035,.023,rope)
        for k,m in [(1,b.paper),(.71,cloth)]:
            b.relief([(-.29*k,1.627),(0,1.627-.174*k),(.29*k,1.627),
                      (0,1.627+.174*k)],y+s*(.019 if k==1 else .028),.012,m)
        disc(0,y+s*.038,1.627,.08,.013,b.teal,10)
        disc(0,y+s*.047,1.627,.043,.01,b.black,8)
        for v in b.verts[start:]:
            v.y += .012*v.x
    save("rally_flag")


def floor():
    box(0,0,.038,1,1,.076,b.black)
    for j,cut in enumerate((-.175,.165,-.175)):
        for a,c in ((-.5,cut),(cut,.5)):
            box((a+c)/2,(j-1)/3,.088,c-a-.009,.324,.024,
                b.edge if (a==cut)==(j==1) else b.slate,.016)
    save("floor_tile")

def span():
    # Backing reaches both end planes. Split alternating courses at the joint.
    b.box(0,.028,1.3,1,.056,2.6,b.black)
    for row in range(9):
        cuts = [-.5,-.25,.25,.5] if row%2 else [-.5,0,.5]
        for j,(a,c) in enumerate(zip(cuts,cuts[1:])):
            trim = .006 if abs(a)<.5 else 0
            end = .006 if abs(c)<.5 else 0
            shade = (row*3+(j%2))%4
            b.box((a+c+trim-end)/2,.069,.138+row*.276,c-a-trim-end,.042,.264,brick[shade])
    for s in (-1,1):
        for z,h,w,m in [(.09,.18,.107,b.edge),(.89,1.42,.079,b.slate),
                        (1.67,.14,.11,b.edge)]:
            b.box(s*(.5-w/2),.102,z,w,.036,h,m)
    b.arch(0,.102,1.74,.395,.104,.036,9)
    b.box(0,.103,2.31,.115,.034,.198,b.edge)
    b.box(0,.088,2.542,1,.064,.116,b.slate)
    b.box(0,.104,2.465,1,.032,.04,b.edge)
    b.panel(0,.098,1.496,.18,.54,.02,b.edge,.042)
    b.panel(0,.11,1.496,.084,.422,.016,b.black,.018)


def corner(inner):
    # One square return plus two full spans. Rotate both faces out for a recess.
    b.box(.06,.06,1.3,.12,.12,2.6,b.slate)
    for leg in range(2):
        start = len(b.verts)
        span()
        for v in b.verts[start:]:
            x,y = v.x,v.y
            if inner:
                x,y = -x,.12-y
            v.x,v.y = (.62+x,y) if not leg else (y,.62-x)


stool()
tripod()
bell()
flag()
floor()
span()
save("wall_straight")
for inner in (False,True):
    corner(inner)
    save("wall_corner_inner" if inner else "wall_corner_outer")

def place(name,x,y,z=.1,angle=0):
    obj = models[name].copy()
    b.scene.collection.objects.link(obj)
    obj.location = (x,y,z)
    obj.rotation_euler.z = angle


for obj in models.values():
    obj.hide_render = True
    obj.hide_viewport = True

for i in range(3):
    for j in range(3):
        place("floor_tile",i+.5,j+.5,0,(i+j)*pi/2)
place("wall_corner_outer",.44,.44)
for i in (1,2):
    place("wall_straight",i+.5,-.06)
    place("wall_straight",-.06,i+.5,.1,-pi/2)
place("bell_post",2.43,.59)
place("rally_flag",.56,2.36,.1,-pi/2)
place("spyglass_stand",1.48,1.48)
place("lookout_stool",2.43,2.39)
bpy.ops.object.light_add(type='POINT',location=(1,1,1.92))
lamp = bpy.context.object.data
lamp.energy,lamp.color,lamp.shadow_soft_size = 62,(1,.53,.26),.34
for obj in b.scene.objects:
    if obj not in models.values():
        obj.hide_render = obj.hide_viewport = False

scene = b.scene
scene.world = bpy.data.worlds.new("Undercroft")
scene.world.color = (.02,.017,.022)
target = Vector((1.5,1.5,1.35))
for pos,power,color in [((5,6,6),610,(1,.85,.72)),((0,0,6),320,(.76,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy,lamp.data.size,lamp.data.color = power,5,color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target+Vector((5,5,5)))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((-5,-5,-5)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.75
scene.render.engine = 'CYCLES'
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.render.resolution_x,scene.render.resolution_y = 1024,1024
scene.render.resolution_percentage = 100
scene.render.filepath = str(b.OUT/"model-preview.png")
bpy.ops.render.render(write_still=True)
