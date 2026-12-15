"""Blender 5.3 -b --factory-startup -P cartographers_crypt.py (AR-033)."""
import sys
from pathlib import Path
from math import pi, cos, sin

import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import box, disc, rod, taper, panel, dark, oak, paper, teal, slate, edge, black

b.OUT = b.ROOT / "assets/models/rooms/cartographers_crypt"
b.OUT.mkdir(parents=True, exist_ok=True)
bronze = b.material("Burnished bronze","B78851")
metal = b.material("Antique bronze","946B47")
brick = [b.material("Crypt brick "+str(i),"8A3B2E",shade=k)
         for i,k in enumerate((1,.71,.88,1.09))]
signs = (-1,1)


def compass(x,y,z,r,rot=b.I):
    for i in range(8):
        turn = rot @ Matrix.Rotation(i*pi/4,3,'Z')
        length = r if i%2 == 0 else r*.56
        b.solid((x,y,z),[(0,0),(length,-r*.003),(.18*r,.155*r)],.004,teal,turn)
        b.solid((x,y,z),[(0,0),(.18*r,-.155*r),(length,-r*.003)],.004,metal,turn)
    disc(x,y,z,r*.108,.012,bronze,8,rot)


# AR-025 profiles adapted locally because the zone scripts export on import.
def detail():
    b.panel(0,.098,1.46,.206,.34,.018,b.slate,.03)
    compass(0,.11,1.46,.09,b.front)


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
    detail()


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


def place(path,x,y,z=0,angle=0):
    bpy.ops.import_scene.gltf(filepath=str(path.with_suffix(".glb")))
    for obj in bpy.context.selected_objects:
        if obj.parent is None:
            obj.location = (x,y,z)
            obj.rotation_mode = 'XYZ'
            obj.rotation_euler.z = angle*pi/2


def preview(props):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for i in range(4):
        for j in range(4):
            place(b.OUT/"floor_tile",i+.5,j+.5,0,(i+j)%4)
    place(b.OUT/"wall_corner_outer",.44,.44,.1)
    for i in range(1,4):
        place(b.OUT/"wall_straight",i+.5,-.06,.1)
        place(b.OUT/"wall_straight",-.06,i+.5,.1,-1)
    for path,x,y,angle in props:
        place(b.ROOT/"assets/models/rooms"/path,x,y,.1,angle)
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("Undercroft")
    scene.world.color = (.021,.019,.025)
    for pos,power,size,color in [((4,5,6),480,5,(1,.84,.74)),((0,1,6),240,4,(.72,.8,1))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power,size,color
        lamp.rotation_euler = (Vector((2,2,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.light_add(type='POINT',location=(1.21,2.28,1.65))
    light = bpy.context.object.data
    light.energy,light.color,light.shadow_soft_size = 30,(1,.42,.12),.22
    bpy.ops.object.camera_add(location=(7,7,6.15))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((-5,-5,-5)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 6.45
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 20
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(b.OUT/"model-preview.png")
    bpy.ops.render.render(write_still=True)


stones = [b.material("Flagstone "+str(i),"1A1A1F",shade=k)
          for i,k in enumerate((1.42,1.22,1.55,1.31))]
joint = b.material("Mortar","101015")


def ring(points, z):
    indices = []
    for x,y in points:
        indices.append(len(b.verts))
        b.verts.append(Vector((x,y,z)))
    return indices


def bridge(a,c,mat):
    for i in range(len(a)):
        b.face([a[i-1],a[i],c[i],c[i-1]],mat)


def floor_tile():
    # Continuous border, identical midpoints on all sides. All relief is inset.
    outline = [(-.5,-.5),(0,-.5),(.5,-.5),(.5,0),(.5,.5),(0,.5),(-.5,.5),(-.5,0)]
    base = ring(outline,0)
    b.face(base[::-1],b.black)
    bridge(base,ring(outline,.1),b.black)
    for i in range(4):
        def orient(points,z):
            for _ in range(i):
                points = [(-y,x) for x,y in points]
            return ring(points,z)

        outer = orient([(-.5,-.5),(0,-.5),(0,0),(-.5,0)],.1)
        inset = orient([(-.488,-.49),(-.009,-.486),(-.007,-.008),(-.49,-.006)],.096)
        bridge(outer,inset,joint)
        top = orient([(-.46+i*.006,-.478),(-.021,-.463),(-.016-i*.007,-.019),
                      (-.473,-.022-i*.005)],.1)
        bridge(inset,top,b.black)
        chip = orient([(-.354,-.31),(-.25,-.28),(-.222,-.243),(-.332,-.285)],.1)
        bridge(top,chip,stones[i])
        b.face(chip,teal if i in (0,2) else stones[i])


def drafting_desk():
    b.candles([(-.815,-.22,.94,.052,.37),(-.72,-.125,.94,.037,.24)])
    for s in signs:
        x = s*.77
        box(x,0,.065,.24,.95,.13,dark,.055)
        for t in signs:
            rod((x,.35*t,.1),(x,-.32*t,.82),.083,oak,4)
        disc(x,.02,.47,.09,.29,metal,8,b.side @ b.front)
        box(x,0,.785,.17,.96,.13,dark)
    box(0,0,.32,1.73,.105,.13,dark)
    for i in range(5):
        box(0,.2005*(i-2),.89,2,.198,.1,oak if i%2 else dark,.022)
    disc(-.785,-.18,.947,.161,.024,metal,10,b.I)
    for x in (-.44,.62):
        b.solid((x,0,.94),[(-.38,0),(.38,0),(-.38,.26)],.08,dark,
                Matrix.Rotation(2*pi/3,3,(1,1,1)))
    start = len(b.verts)
    box(0,0,0,1.46,.87,.065,oak,.032)
    box(0,0,.036,1.245,.73,.01,paper,.025)
    for s in signs:
        x = s*.625
        rod((x,-.385,.075),(x,.385,.075),.047,paper,9)
        for t in signs:
            disc(x,.351*t,.075,.049,.034,metal,8)
    compass(-.26,-.015,.044,.287)
    points = [(.02,-.32),(.21,-.17),(.17,-.06),(.39,.05),(.31,.21),(.52,.32)]
    for a,c in zip(points,points[1:]):
        rod((*a,.044),(*c,.044),.014,teal,4)
    for x,y in points[1:-1]:
        disc(x,y,.051,.027,.015,b.red,6,b.I)
    box(0,.407,.067,1.39,.04,.08,dark)
    for v in b.verts[start:]:
        v.xyz = Matrix.Rotation(-.317,3,'X') @ v + Vector((.105,0,1.108))
    disc(.918,.21,.99,.067,.1,slate,8,b.I)
    rod((.918,.21,1.02),(.862,.13,1.35),.012,bronze)
    b.relief([(.86,1.24),(.8,1.48),(.878,1.4),(.9,1.28)],.143,.03,teal)


def cabinet(h):
    for z in (.07,h-.07):
        box(0,0,z,1,1,.14,dark,.07)
        box(0,0,z+.01,.99,.99,.039,metal,.07)
    for s in signs:
        for t in signs:
            box(s*.404,t*.403,h/2,.127,.128,h-.10,oak,.018)
            for z in (.195,h-.183):
                box(s*.404,t*.403,z,.14,.14,.074,slate,.022)
        box(s*.412,0,h/2,.079,.776,h-.28,dark)
    for i in range(5):
        box((i-2)*.175,-.409,h/2,.172,.062,h-.28,oak if i%2 else dark)


def map_chest():
    cabinet(.98)
    box(0,0,.49,.712,.776,.71,black)
    for i in range(4):
        z = .24+i*.171
        panel(0,.409,z,.67,.158,.075,oak,.018)
        panel(0,.451,z,.227,.092,.018,metal,.012)
        panel(0,.464,z,.17,.052,.012,teal if i==3 else paper)
        for s in signs:
            disc(.239*s,.46,z,.045,.055,bronze,8)
    for i in range(3):
        y = -.172+i*.157
        length = .43-i*.045
        rod((-length,y,1.052),(length,y,1.052),.074,paper,10)
        for s in signs:
            x = length*s
            rod((x,y,1.052),(x+s*.004,y,1.052),.044,b.ink,8)
            rod((s*.137,y,1.052),(s*.19,y,1.052),.079,teal,8)


def hoop(center,r,w,rot,mat,n=24):
    # Closed rectangular section, shared vertices at each joint.
    loops = []
    for i in range(n):
        turn = rot @ Matrix.Rotation(2*pi*i/n,3,'Z')
        loops.append(list(range(len(b.verts),len(b.verts)+4)))
        for dr,dz in ((-1,-1),(-1,1),(1,1),(1,-1)):
            b.verts.append(Vector(center)+turn @ Vector((r+dr*w,0,dz*w)))
    for i,loop in enumerate(loops):
        bridge(loops[i-1],loop,mat)


def instrument_shelf():
    cabinet(2.04)
    for z in (.61,1.19):
        box(0,0,z,.86,.904,.06,oak)
    for i in range(6):
        x = -.28+i*.11
        h = [.33,.37,.31,.29,.39,.38][i]
        box(x,.107,.14+h/2,.101,.54,h,[teal,dark,b.rust][i%3])
        for z in (.204,.104+h):
            box(x,.38,z,.1,.016,.025,metal)
    for i in range(3):
        x = -.22+.22*i
        disc(x,.23,.86,.083,.44,metal if i==1 else dark,8,b.I)
        for z in (.706,1.032):
            disc(x,.23,z,.091,.047,bronze,8,b.I)
        disc(x,.23,1.09,.059,.033,teal,8,b.I)
    # Suspended astrolabe and plumb line.
    rod((0,.25,1.58),(0,.25,1.91),.018,metal)
    hoop((0,.25,1.55),.274,.022,b.front,bronze,20)
    hoop((0,.25,1.55),.175,.013,b.front,teal,16)
    for s in signs:
        rod((-.202,.25,1.55+s*.197),(.202,.25,1.55-s*.197),.018,metal)
    disc(0,.28,1.55,.055,.075,bronze,8)
    rod((.26,.33,1.9),(.26,.33,1.4),.008,paper)
    taper(.26,.33,1.28,.003,.12,bronze,.058)


def planet(x,y,z,r,mat):
    for i in range(4):
        a,c = i*pi/4,(i+1)*pi/4
        taper(x,y,z-r*cos(a),max(.001,r*sin(a)),r*(cos(a)-cos(c)),mat,
              max(.001,r*sin(c)),9)


def orrery():
    box(0,0,.078,1,1,.156,slate,.27)
    for z,r,h,m in ((.18,.436,.067,metal),(.244,.37,.07,oak),(.31,.298,.075,teal),
                    (.714,.27,.085,dark),(.785,.33,.068,bronze)):
        disc(0,0,z,r,h,m,12,b.I)
    taper(0,0,.34,.227,.36,dark,.143,10)
    disc(0,0,.53,.206,.08,metal,10,b.I)
    rod((0,0,.816),(0,0,1.862),.023,bronze,8)
    center = (0,0,1.33)
    planet(*center,.162,bronze)
    hoop(center,.472,.02,Matrix.Rotation(1.26,3,'X'),metal,32)
    hoop(center,.401,.014,Matrix.Rotation(-.44,3,'Y'),teal)
    hoop(center,.29,.012,b.I,bronze)
    for pos,r,m in [((.285,.055,1.33),.068,paper),((-.33,.178,1.174),.083,teal),
                    ((.06,-.14, .887),.059,b.red)]:
        rod(center,pos,.013,metal)
        planet(*pos,r,m)
    planet(0,0,1.862,.048,teal)


if __name__ == "__main__":
    for build in (drafting_desk,map_chest,instrument_shelf,orrery,floor_tile):
        build()
        b.export(build.__name__,(0,0,0))
    span()
    b.export("wall_straight",(0,0,0))
    for inner in (False,True):
        corner(inner)
        b.export("wall_corner_inner" if inner else "wall_corner_outer",(0,0,0))
    preview([("cartographers_crypt/"+name,x,y,a) for name,x,y,a in [
        ("instrument_shelf",.5,.5,0),("map_chest",.5,3.5,-1),
        ("drafting_desk",2,2.5,0),("orrery",3.5,.5,0)]])
