"""Blender 5.3 -b --factory-startup -P holding_cells.py"""
import sys
from pathlib import Path
from math import pi, sin, cos
from random import Random

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/rooms/holding_cells"
b.OUT.mkdir(parents=True, exist_ok=True)
box, panel, rod = b.box, b.panel, b.rod
iron = b.material("Forged iron", "505058")
wear = b.material("Burnished edges", "87817A")
cloth = b.material("Sacking", "A18966")
blanket = b.material("Faded madder", "72332E")
brick = [b.material(f"Kiln {i}", "8A3B2E", shade=k)
         for i,k in enumerate((1,.71,.88,1.09))]
models = {}


def save(name):
    models[name] = b.export(name,(0,0,0))


def bars(door=False, opened=False):
    for x in (-.46,.46):
        box(x,0,1,.078,.11,1.98,b.slate,.012)
        for z in (.07,1.93):
            box(x,0,z,.08,.14,.14,iron)
    box(0,0,1.95,.88,.1,.1,b.slate)
    if door:
        for z in (.34,1.62):
            b.disc(-.42,0,z,.055,.21,wear,8,b.I)
    start = len(b.verts)
    for i in range(-2,3):
        x = i*.144
        b.disc(x,0,.98,.031,1.8,iron,8,b.I)
        for z in (.49,1.46):
            b.disc(x,0,z,.046,.06,b.edge,8,b.I)
    for z in (.12,.98,1.84):
        box(0,0,z,.84,.088,.105,b.slate)
        for x in (-.36,0,.36):
            b.disc(x,0,z,.022,.11,wear,6)
    if door:
        for x in (-.386,.386):
            box(x,0,.98,.064,.082,1.8,iron)
        panel(.276,0,.98,.246,.298,.116,wear,.05)
        b.disc(.276,0,1.018,.044,.126,b.black,8)
        box(.276,0,.962,.043,.127,.092,b.black)
        for z in (.34,1.62):
            panel(-.29,0,z,.29,.089,.096,iron,.025)
            b.disc(-.21,0,z,.022,.106,wear,6)
    if opened:
        # Swing inward into the aisle. Both jambs remain on the wall line.
        for v in b.verts[start:]:
            v.x,v.y = -.42+v.y,-(v.x+.42)
    offset = (min(v.y for v in b.verts)+max(v.y for v in b.verts))/2
    save(("cell_door_open" if opened else "cell_door_closed") if door else "cell_bars")
    return offset


def cot():
    for s in (-1,1):
        for t in (-1,1):
            box(s*.437,t*.933,.224,.122,.13,.448,b.dark,.014)
            for z in (.296,.33):
                box(s*.437,t*.933,z,.126,.134,.025,b.ink,.007)
        box(s*.43,0,.242,.103,1.83,.142,b.oak)
        box(0,s*.933,.27,.8,.1,.125,b.oak)
    for i in range(9):
        box(0,(i-4)*.2,.329,.91,.184,.045,b.dark if i%3 else b.oak)
    box(0,0,.403,.862,1.83,.124,cloth,.084)
    box(-.04,-.666,.513,.627,.363,.124,b.paper,.074,Matrix.Rotation(.09,3,'Z'))
    # Rumpled cover with a hanging hem and stitched border.
    for i in range(6):
        z = (.502,.506,.494,.489,.495,.487)[i]
        box(0,-.205+i*.196,z,.904,.203,.072,blanket if i%2 else b.rust,.023)
    box(0,-.25,.55,.92,.174,.063,blanket,.028)
    for s in (-1,1):
        box(s*.455,.34,.373,.048,1.246,.266,blanket,.018)
        box(s*.456,.34,.282,.05,1.21,.022,b.ink)
    save("cot")


def bucket():
    for i in range(12):
        a = i*pi/6
        b.solid((0,0,.148),[(r*cos(a+t),r*sin(a+t)) for r,t in
                ((.15,-.25),(.18,-.25),(.18,.25),(.15,.25))],
                .296,b.dark if i%3 else b.oak)
    b.disc(0,0,.028,.165,.045,b.black,12,b.I)
    for z in (.056,.25):
        for i in range(12):
            a = i*pi/6
            b.solid((0,0,z),[(r*cos(a+t),r*sin(a+t)) for r,t in
                    ((.16,-pi/12),(.19,-pi/12),(.19,pi/12),(.16,pi/12))],.038,iron)

    for s in (-1,1):
        rod((s*.2,0,.25),(s*.16,0,.25),.026,wear,8)
        rod((s*.185,0,.25),(s*.09,0,.384),.011,wear)
    rod((-.098,0,.384),(.098,0,.384),.016,b.oak,8)
    save("bucket")


def loop(x,y,z,w,h,r,angle):
    pts = [Vector((x,y,z))+Matrix.Rotation(angle,3,'Z') @ Vector(
           (w*cos(i*pi/4),0,h*sin(i*pi/4))) for i in range(8)]
    for a,c in zip(pts,pts[1:]+pts[:1]):
        rod(a,c,r,iron if r<.02 else wear,4)


def shackles():
    for s in (-1,1):
        x = s*.236
        panel(x,0,.646,.193,.218,.041,b.slate,.044)
        for t in (-1,1):
            b.disc(x,.021,.646+t*.071,.019,.032,wear,6)
        rod((x,0,.646),(x,.112,.646),.032,wear,8)
        n = 5 if s==1 else 4
        for i in range(n):
            loop(x,.081,.606-.087*i,.034,.064,.013,.27+i*pi/2)
        z = .606-.087*n-.05
        loop(x,.081,z,.094,.092,.032,.24*s)
        box(x+s*.095,.102,z,.068,.066,.068,b.slate,.012)
    save("shackles")


def floor():
    rng = Random(27)
    box(0,0,.038,1,1,.076,b.black)
    for j in range(3):
        cuts = (-.5,-.16,.5) if j!=1 else (-.5,.18,.5)
        for a,c in zip(cuts,cuts[1:]):
            box((a+c)/2,(j-1)/3,.086,c-a-.009,.324,.024,
                rng.choice((b.slate,b.edge)),.016)
    for x,y in ((.24,-.26),(-.32,.15),(.08,.32)):
        for i in range(8):
            box(x+rng.uniform(-.1,.1),y+rng.uniform(-.1,.1),.099,
                rng.uniform(.048,.148),.009,.002,cloth if i%3 else b.ink,
                rot=Matrix.Rotation(rng.random()*pi,3,'Z'))
    save("floor_tile")


def span():
    # Same courses, spring line and return as AR-025.
    box(0,.028,1.3,1,.056,2.6,b.black)
    for row in range(9):
        cuts = [-.5,-.25,.25,.5] if row%2 else [-.5,0,.5]
        for j,(a,c) in enumerate(zip(cuts,cuts[1:])):
            lo,hi = a+.006*(a>-.5),c-.006*(c<.5)
            box((lo+hi)/2,.069,.138+row*.276,hi-lo,.042,.264,brick[(row*3+j%2)%4])
    for s in (-1,1):
        for z,h,w,m in [(.09,.18,.107,b.edge),(.89,1.42,.079,b.slate),(1.67,.14,.11,b.edge)]:
            box(s*(.5-w/2),.102,z,w,.036,h,m)
    b.arch(0,.102,1.74,.395,.104,.036,9)
    box(0,.103,2.31,.115,.034,.198,b.edge)
    box(0,.088,2.542,1,.064,.116,b.slate)
    box(0,.104,2.465,1,.032,.04,b.edge)


def walls():
    span()
    save("wall_straight")
    for inner in (False,True):
        box(.06,.06,1.3,.12,.12,2.6,b.slate)
        for leg in range(2):
            start = len(b.verts)
            span()
            for v in b.verts[start:]:
                x,y = v.x,v.y
                if inner:
                    x,y = -x,.12-y
                v.x,v.y = (y,.62-x) if leg else (.62+x,y)
        save("wall_corner_inner" if inner else "wall_corner_outer")


open_y = bars(True,True)
bars(True)
bars()
cot()
bucket()
shackles()
floor()
walls()


def place(name,x,y,z=.1,angle=0):
    obj = models[name].copy()
    b.scene.collection.objects.link(obj)
    obj.location = (x,y,z)
    obj.rotation_euler.z = angle


for obj in models.values():
    obj.hide_render = True
    obj.hide_viewport = True

for x in (0,2.55):
    for i in range(2):
        for j in range(3):
            place("floor_tile",x+i+.5,j+.5,0,(i+j)*pi/2)
    place("wall_corner_outer",x+.44,.44)
    place("wall_straight",x+1.5,-.06)
    for j in (1,2):
        place("wall_straight",x-.06,j+.5,.1,-pi/2)
    place("shackles",x+.5,.105,1.03)
    place("cell_bars",x+1.5,2.94)
    if not x:
        place("cell_door_open",x+.5,2.94+open_y)
    else:
        place("cell_door_closed",x+.5,2.94)
        place("cot",x+1.48,1.07)
        place("bucket",x+.54,1.39)
    bpy.ops.object.light_add(type='POINT',location=(x+.84,1.2,1.65))
    lamp = bpy.context.object.data
    lamp.energy,lamp.color,lamp.shadow_soft_size = 68,(1,.61,.36),.36

for obj in b.scene.objects:
    if obj not in models.values():
        obj.hide_render = obj.hide_viewport = False

scene = b.scene
scene.world = bpy.data.worlds.new("Undercroft")
scene.world.color = (.02,.017,.022)
target = Vector((2.27,1.46,1.19))
for pos,power,color in [((5,6,6),610,(1,.85,.72)),((0,0,6),320,(.76,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy,lamp.data.size,lamp.data.color = power,5,color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target+Vector((5,5,5)))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((-5,-5,-5)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 6.65
scene.render.engine = 'CYCLES'
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.render.resolution_x,scene.render.resolution_y = 1120,960
scene.render.resolution_percentage = 100
scene.render.filepath = str(b.OUT/"model-preview.png")
bpy.ops.render.render(write_still=True)
