"""AR-035. blender -b --factory-startup -P tools/asset-pipeline/blender/long_table.py"""
import sys
from pathlib import Path
from math import pi, sin, cos

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/rooms/long_table"
b.OUT.mkdir(parents=True, exist_ok=True)
box, rod, disc = b.box, b.rod, b.disc
iron = b.material("Iron", "49454A")
metal = b.material("Old bronze", "A27550")
wood = b.material("Worn oak", "95674B")
cord = b.material("Flax", "AE895C")
brick = [b.material(f"Kiln {i}", "8A3B2E", shade=k)
         for i,k in enumerate((1,.71,.88,1.09))]
models = {}


def save(name):
    models[name] = b.export(name,(0,0,0))


def turn(angle):
    return Matrix.Rotation(angle,3,'Z')


def route(points, z, wall=False):
    # Octagonal counters joined by a cord on the board or ink on the map.
    for a,c in zip(points,points[1:]):
        rod((*a,z),(*c,z),.012,cord if wall else b.dark,4)
    for i,(x,y) in enumerate(points):
        disc(x,y,z+.005,.043,.053,b.red if i==0 else b.teal,8,b.I)
        disc(x,y,z+.034,.016,.007,metal,6,b.I)


def card(x,y,z,angle,mat):
    rot = turn(angle)
    box(x,y,z,.22,.29,.012,b.paper,.016,rot)
    box(x-.09*sin(angle),y+.09*cos(angle),z+.009,.218,.045,.007,mat,rot=rot)
    disc(x+.052*sin(angle),y-.052*cos(angle),z+.011,.04,.013,mat,6,b.I)


def table():
    for x in (-1.02,1.02):
        for z in (.065,.717):
            box(x,0,z,.22,.91,.13,b.dark,.035)
        box(x,0,.39,.17,.27,.62,b.oak,.021)
        for s in (-1,1):
            rod((x,.07*s,.31),(x,.37*s,.68),.067,wood,4)
            box(x,.327*s,.068,.226,.075,.136,iron)
    box(0,0,.28,2.45,.095,.133,b.dark)
    for s in (-1,1):
        box(s*1.15,0,.285,.045,.06,.229,wood)
        box(0,s*.405,.716,2.76,.081,.125,b.dark)
    for i in range(5):
        box(0,(i-2)*.201,.84,3,.196,.12,(b.oak,wood,b.oak)[i%3],.024)
    for s in (-1,1):
        box(s*1.347,0,.904,.083,.994,.014,iron)
        for y in (-.399,0,.399):
            disc(s*1.347,y,.916,.023,.013,metal,6,b.I)
    box(-.14,0,.91,1.32,.724,.018,b.paper,.041,turn(.04))
    for s in (-1,1):
        x = -.14+s*.629
        rod((x+.015,-.374+s*.025,.948),(x-.015,.374+s*.025,.948),.043,b.ink,8)
    route([(-.61,-.18),(-.33,.125),(-.074,.034),(.075,.22),(.333,-.11)],.93)
    for i,(x,y,a) in enumerate([(.78,.165,.14),(1.07,.119,-.17),(.88,-.177,.24)]):
        card(x,y,.91,a,(b.teal,b.red,b.dark)[i])
    for i,(x,y,h) in enumerate([(-1.14,-.18,.22),(-1.02,-.07,.13)]):
        disc(x,y,.915,.101,.03,iron,8,b.I)
        disc(x,y,.93+h/2,.055,h,b.paper,8,b.I)
        b.taper(x,y,.93+h,.026,.09,b.fire)
    save("long_table")


def chair():
    for s in (-1,1):
        for t in (-1,1):
            h = 1.063 if t<0 else .43
            box(s*.227,t*.215,h/2,.076,.08,h,b.dark,.009)
        box(s*.227,0,.213,.048,.44,.065,b.oak)
        box(0,s*.215,.392,.535,.067,.091,b.dark)
        disc(s*.227,-.169,.934,.024,.018,metal,6)
    box(0,0,.213,.454,.049,.063,b.dark)
    for i in (-1,0,1):
        box(i*.191,0,.475,.186,.565,.082,b.oak if i else wood,.012)
    b.panel(0,-.215,.934,.55,.182,.09,b.oak,.032)
    b.panel(0,-.215,.715,.397,.096,.066,wood)
    save("chair_plain")


def board():
    # Construct flat, then lift the card surface to face +Y.
    for i in range(5):
        box(0,(i-2)*.176,0,1.92,.17,.053,b.dark if i%2 else b.oak)
    for s in (-1,1):
        box(0,s*.465,.016,2,.092,.099,wood,.014)
        box(s*.951,0,.016,.098,.85,.099,wood)
        for t in (-1,1):
            box(s*.883,t*.465,.071,.083,.094,.019,iron)
            disc(s*.883,t*.465,.087,.021,.017,metal,6,b.I)
    points = [(-.69,.096),(-.353,-.066),(.014,.052),(.365,-.089),(.69,.082)]
    route(points,.051,True)
    for i,(x,y) in enumerate(points):
        s = 1 if y>0 else -1
        card(x,y+s*.165,.032,(i-2)*.071,b.red if i==0 else b.teal)
    for v in b.verts:
        v[:] = b.front @ v
    save("run_board")


def lantern():
    b.taper(0,0,0,.292,.103,b.slate,.235,8)
    b.taper(0,0,.103,.21,.135,iron,.094,8)
    b.taper(0,0,.223,.081,1.59,b.dark,.058,8)
    for z in (.25,1.48,1.79):
        disc(0,0,z,.089,.069,metal,8,b.I)
    for i in range(5):
        disc(0,0,1.528+i*.026,.083,.021,cord,8,b.I)
    box(0,.141,1.717,.09,.527,.089,b.oak,.012)
    rod((0,.015,1.427),(0,.246,1.689),.031,iron)
    y = .32
    rod((0,y,1.678),(0,y,1.535),.019,iron)
    b.taper(0,y,1.415,.156,.131,iron,.038)
    for z in (1.112,1.405):
        disc(0,y,z,.151,.045,metal,6,b.I)
    for x,dy in b.circle(.125,6):
        rod((x,y+dy,1.13),(x,y+dy,1.39),.014,iron,4)
    disc(0,y,1.196,.059,.14,b.paper,8,b.I)
    b.taper(0,y,1.266,.042,.115,b.fire)
    # Keep the post centred on its tile despite the overhanging light.
    box(0,-.32,.043,.124,.2702,.086,b.slate,.025)
    save("lantern_stand")


def floor():
    box(0,0,.036,1,1,.072,b.black)
    for i,k in enumerate((1.42,1.22,1.55,1.31)):
        stone = b.material(f"Flagstone {i}","1A1A1F",shade=k)
        x,y = (turn(i*pi/2) @ Vector((.25,.25,0)))[:2]
        box(x,y,.0859,.489,.489,.0278,stone,.026+.006*i)
        if i%2:
            b.solid((x,y,.0995),[(-.065,-.025),(.05,.007),(.063,.026)],.001,b.ink)
    save("floor_tile")


# Same span and corner joints as zone_walls.py, clear for mounted boards.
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


table()
chair()
board()
lantern()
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


for x in range(5):
    for y in range(3):
        place("floor_tile",x+.5,y+.5,0,(x+y)*pi/2)
    if x:
        place("wall_straight",x+.5,-.06)
place("wall_corner_outer",.44,.44)
for y in (1,2):
    place("wall_straight",-.06,y+.5,.1,-pi/2)
place("run_board",2.5,.063,1.19)
place("long_table",2.5,1.62)
place("chair_plain",2.5,.671)
for x in (1.59,3.41):
    place("chair_plain",x,2.55,.1,pi)
place("lantern_stand",.52,1.26,.1,-pi/2)
for obj in models.values():
    obj.hide_render = obj.hide_viewport = True

scene = b.scene
scene.world = bpy.data.worlds.new("Undercroft")
scene.world.color = (.02,.017,.022)
for pos,power in [((.95,1.26,1.42),54),((1.41,1.46,1.33),32)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.energy,lamp.color,lamp.shadow_soft_size = power,(1,.55,.22),.22
target = Vector((2.5,1.5,1.32))
for pos,power,color in [((5,6,6),710,(1,.85,.72)),((0,0,6),360,(.76,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy,lamp.data.size,lamp.data.color = power,5,color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target+Vector((5,5,5)))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((-5,-5,-5)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 6.75
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x,scene.render.resolution_y = 1120,960
scene.render.resolution_percentage = 100
scene.render.filepath = str(b.OUT/"model-preview.png")
bpy.ops.render.render(write_still=True)
