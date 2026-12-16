"""AR-053. Run Blender 5.3 -b --factory-startup -P crown_and_rat.py."""
import sys
import json
import struct
from pathlib import Path
from math import pi, cos, sin
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import (box, disc, rod, taper, panel, material, part, relief,
                        black, slate, edge, teal, paper, ink, fire, gold, I)

room = b.ROOT / "assets/models/rooms/crown_and_rat"
zone = b.ROOT / "assets/models/zones/crown_and_rat"
for folder in (room, zone):
    folder.mkdir(parents=True, exist_ok=True)
scene = b.scene
oak, dark, light, red = brick = [
    material("Salvage "+str(i), "854D42", shade=k)
    for i,k in enumerate((1,.54,1.38,.78))]
dust = material("Sawdust","C9B48A",shade=.104)
plank = material("Barge timber","854D42",shade=.104)
for mat in (plank, black, dust, oak, dark, light, red):
    mat.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = .9
S = (-1,1)
roots = {}


def export(name,w,d,h,folder=room):
    part(name)
    points = [v for _,vs,_,_ in b.parts for v in vs]
    for i,length in enumerate((w,d,h)):
        lo,hi = min(v[i] for v in points),max(v[i] for v in points)
        for v in points:
            v[i] = (v[i]-lo)*length/(hi-lo) - (length/2 if i<2 else 0)
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    for label,vs,fs,ms in reversed(b.parts):
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(vs,[],fs)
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
    b.parts.clear()
    path = folder/(name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                              export_format='GLB',export_texcoords=False)
    data = path.read_bytes()
    gltf = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    tris = sum(gltf['accessors'][p['indices']]['count']//3
               for m in gltf['meshes'] for p in m['primitives'])
    print("CHECK",name,tris,flush=True)
    assert tris <= (2500 if name=="rat_pit" else 1499),name
    for obj in [root,*root.children]:
        obj.hide_render = True
        obj.name = obj.data.name = name+"_"+obj.name
    roots[name] = root


def disk(x,y,z,r,h,m,n=12):
    disc(x,y,z,r,h,m,n,I)


def ring(x,y,z,r,t,m,n=24):
    for i in range(n):
        a,c = i*2*pi/n,(i+1)*2*pi/n
        j = len(b.verts)
        b.verts.extend(Vector((x+l*cos(u),y+l*sin(u),z))
                       for l,u in [(r,a),(r,c),(r-t,c),(r-t,a)])
        b.face([j,j+1,j+2,j+3],m)


def ember(x,y,z,h):
    taper(x,y,z,h*.12,h*.35,fire,h*.25)
    taper(x,y,z+h*.35,h*.25,h*.65,fire)


# Crowns and Rats
for x,y in [(-.12,.07),(.11,-.06)]:
    box(x,y,.795,.11,.11,.11,paper,.012)
    for i in (-1,0,1):
        disk(x+i*.027,y+i*.027,.85,.011,.001,black,6)
    disc(x,y+.055,.795,.012,.002,black,6)
part("dice")
for s in S:
    for i in range(4):
        box(.68*s,i*.055-.08,.743,.105,.012,.004,paper,rot=Matrix.Rotation(.23,3,'Z'))
part("stake_chalk")
for i in range(3):
    x,y=.41+i*.065,.12-i*.085
    rod((x,y,.77),(x+.08,y+.04,.77),.019,ink)
    for a in (0,1):
        disk(x+.08*a,y+.04*a,.77,.034,.06,paper,6)
part("knucklebones")
box(0,0,.65,2,1,.14,dark,.17)
box(0,0,.729,1.99,.99,.022,light,.17)
ring(0,0,.742,.37,.018,paper)
ring(0,0,.742,.326,.007,ink)
for s in S:
    box(.69*s,0,.31,.15,.52,.62,oak,.04)
    box(.69*s,0,.06,.24,.82,.12,dark,.05)
    for t in S:
        disk(.78*s,.38*t,.742,.023,.005,slate,8)
box(0,0,.24,1.77,.11,.11,oak)
export("dice_table",2,1,.85)

# The inner square occupies exactly two tiles. Leave the gate on +Y.
for z in (.49,.93):
    for a,c in [((-1,-1),(1,-1)),((1,-1),(1,1)),((-1,-1),(-1,1)),
                ((-1,1),(-.43,1)),((.43,1),(1,1))]:
        pts = [(*a,z),((a[0]+c[0])/2,(a[1]+c[1])/2,z-.075),(*c,z)]
        for u,v in zip(pts,pts[1:]):
            rod(u,v,.026,ink,5)
    for s in S:
        rod((s*.43,1,z),(s*.48,1,z-.17),.021,ink)
        for t in S:
            disk(s,t,z,.144,.079,ink,8)
            disk(s,t,z+.015,.146,.013,paper,6)
for s in S:
    disk(.43*s,1,.48,.038,.96,dark,6)
    disk(.43*s,1,.06,.083,.12,slate,6)
part("rope")
for s in S:
    for t in S:
        for i in range(4):
            rod((s-.06+i*.034,t+.112,.62),(s-.05+i*.034,t+.112,.79-i*.008),.009,paper,3)
part("chalk_tallies")
x,y=1.58,-1.58
disk(x,y,.06,.31,.12,dark)
disk(x,y,.6,.071,1.2,oak,8)
taper(x,y,.39,.19,.48,ink,.255,9)
for z,r in [(.46,.21),(.78,.26),(.91,.116)]:
    disk(x,y,z,r,.055,red,9)
rod((x-.4,y,.73),(x+.4,y,.73),.077,ink,8)
taper(x,y,.92,.11,.21,paper,.15,8)
taper(x,y,1.13,.15,.07,ink,.07,8)
for s in S:
    disk(x+s*.057,y+.114,1.055,.023,.038,black,5)
    rod((x+.32*s,y,.73),(x+.38*s,y,.73),.084,red)
    for i in range(4):
        rod((x+.1*s,y,.49),(x+.17*s,y+.045*i,.31+.017*i),.021,paper)
part("straw_dummy")
for i in range(19):
    box(.71*sin(i*5),.75*cos(i*3),.021,.07+.02*(i%4),.018,.002,
        dark if i%3 else ink,rot=Matrix.Rotation(i,3,'Z'))
part("scuffs")
rod((-1,1,.96),(-1,1.19,.81),.019,ink)
taper(-1,1.19,.54,.088,.12,red,.15,8)
taper(-1,1.19,.66,.15,.15,light,.061,8)
disk(-1,1.19,.8,.078,.04,gold,8)
part("purse_pouch")
box(0,0,.006,2,2,.012,black)
box(0,0,.016,2,2,.008,dust,.04)
for s in S:
    for t in S:
        box(s,t,.55,.22,.22,1.1,light,.034)
        for z in (.11,1.04):
            box(s,t,z,.242,.242,.079,slate,.039)
        disk(s,t,1.096,.077,.008,oak,8)
# Keep the grid pivot centred on the mat, including the empty watcher cells.
for s in S:
    for t in S:
        disk(1.98*s,1.98*t,.003,.02,.006,edge,8)
export("rat_pit",4,4,1.2)

def mug(x,y,z,full=True):
    disk(x,y,z+.09,.077,.18,oak,9)
    for h in (.026,.16):
        disk(x,y,z+h,.082,.022,edge,9)
    disk(x,y,z+.181,.061,.003,gold if full else black,9)
    for h in (.05,.14):
        box(x+.094,y,z+h,.061,.024,.021,ink)
    box(x+.12,y,z+.095,.021,.024,.104,ink)


# Plume board faces along the lane.
axis = Matrix.Rotation(pi/2,3,'Y')
for y,z in [(-.11,.74),(.06,.59),(.12,.82)]:
    rod((-1.21,y,z),(-.96,y,z+.04),.013,ink)
    disc(-.98,y,z+.04,.041,.079,red,4,axis)
part("darts")
for i in range(9):
    disc(-1.246,.21*sin(i*4),.66+.18*cos(i),.016,.009,black,5,axis)
part("board_hit_marks")
box(-1.32,0,.055,.36,.9,.11,dark,.04)
b.solid((-1.395,0,0),[(-.24,0),(.24,0),(.414,.84),(.252,1.2),
                         (-.252,1.2),(-.414,.84)],.136,oak,
        Matrix.Rotation(pi/2,3,'Z')@Matrix.Rotation(pi/2,3,'X'))
for x,r,m in [(-1.307,.385,black),(-1.28,.361,ink),(-1.261,.317,slate),
              (-1.24,.104,edge),(-1.217,.057,ink)]:
    disc(x,0,.66,r,.027,m,16,axis)
for y,z in b.circle(.34,10):
    disc(-1.26,y,z+.66,.014,.02,black,6,axis)
for i in range(5):
    rod((-1.22,0,.84),(-1.22,.022*i*i-.08,1.16-.014*i*i),.039,red if i else paper)
box(1.29,0,.21,.42,.49,.42,oak)
for h in (.055,.38):
    box(1.29,0,h,.44,.51,.052,dark)
rod((1.1,.25,.08),(1.47,.25,.37),.034,light,4)
mug(1.27,0,.42)
for i in range(3):
    box(.78+i*.023,0,.004,.013,.77-i*.09,.008,ink,rot=Matrix.Rotation(i*.03,3,'Z'))
export("dart_lane",3,.9,1.2)


def barrel(low):
    for x in (-.24,.19):
        mug(x,.29,.24,not low)
    part("mugs")
    taper(0,.248 if low else .35,.218 if low else .287,.012,.057,gold,.003)
    part("drip")
    # Turn the keg and its tap together about the rack.
    start = len(b.verts)
    for y,r,d,m in [(0,.34,.36,oak),(-.226,.323,.15,light),(.226,.323,.15,light),
                    (0,.354,.048,slate),(-.263,.337,.056,slate),(.263,.337,.056,slate),
                    (.305,.289,.018,dark),(.316,.261,.018,oak)]:
        disc(0,y,0,r,d,m,14)
    for x in (-.16,-.08,0,.08,.16):
        h=(.258**2-x*x)**.5
        box(x,.326,0,.008,.006,2*h,dark)
    disc(0,.331,-.133,.069,.04,slate)
    disc(0,.385,-.133,.031,.10,teal,8)
    disk(0,.42,-.16,.029,.092,edge,8)
    box(0,.393,-.08,.142,.027,.033,ink)
    for v in b.verts[start:]:
        v.rotate(Matrix.Rotation(-.37 if low else 0,3,'X'))
        v += Vector((0,-.07,.652))
    for s in S:
        box(.27*s,-.08,.192,.109,.58,.384,dark,.021)
        box(.27*s,-.08,.38,.15,.63,.085,light)
    box(0,.281,.202,.8,.238,.076,oak,.032)
    box(0,0,.136,.55,.14,.091,oak)
    export("ale_barrel_low" if low else "ale_barrel",.8,.8,1)


barrel(False)
barrel(True)

# Dumb-show theatre
for s in S:
    x=.17*s
    taper(x,-.506,.655,.14 if s<0 else .085,.226,red if s<0 else edge,.071,8)
    disk(x,-.506,.955,.087,.15,paper,8)
    disk(x,-.506,.884,.108,.035,ink,8)
    for t in S:
        disc(x+t*.034,-.424,.968,.012,.015,black,6)
        rod((x+t*.081,-.506,.85),(x+t*.125,-.43,.76),.034,oak)
    if s<0:
        disk(x,-.506,1.035,.104,.051,dark,8)
        panel(x,-.388,.79,.185,.14,.05,teal,.013)
        panel(x,-.359,.79,.136,.105,.01,paper)
    else:
        taper(x,-.506,1,.108,.088,slate,.035,8)
        disk(x,-.506,1,.118,.027,edge,8)
        rod((x,-.506,1.072),(x+.041,-.506,1.204),.036,red)
        rod((x+.041,-.506,1.204),(x+.146,-.506,1.158),.04,red)
part("puppets")
for s in S:
    for i in range(3):
        rod((s*.427,-.399,.69),(s*(.43-.073*i),-.399,1.278),.045,red if i%2 else light)
    disk(s*.424,-.392,.824,.068,.043,ink,8)
part("curtain_open")
box(0,-.7,.034,1,.6,.068,dark)
box(0,-.95,.666,.98,.07,1.332,black)
for s in S:
    box(s*.449,-.608,.65,.102,.4,1.3,oak)
box(0,-.49,.367,.905,.119,.602,red)
for i in range(7):
    box(.12*(i-3),-.423,.36,.046,.026,.56,oak,.009)
for h in (.655,1.297):
    box(0,-.604,h,1,.586,.106,light,.026)
for i in range(7):
    disc(.13*(i-3),-.311,1.259,.071,.035,ink if i%2 else red,6)
for x in (-.685,.685):
    for y in (.066,.737):
        box(x,y,.063,.62,.515,.126,red,.103)
        box(x,y,.071,.63,.526,.022,ink,.104)
        box(x,y,.133,.556,.457,.068,light,.104)
        disk(x,y,.168,.027,.006,dark,6)
export("puppet_booth",2,2,1.35)

candles=[(0,0,.46),(.137,0,.28),(-.106,.097,.35),(-.06,-.13,.224)]
for x,y,h in candles:
    ember(x,y,h,.14)
part("flame")
disk(0,0,.015,1,.03,red,32)
for r in (.958,.846,.342):
    ring(0,0,.031,r,.031,ink,32)
for x,y in b.circle(.681,4):
    for u,v in b.circle(.143,3):
        rod((x+u*1.27,y+v*1.27,.033),(x+u,y+v,.344),.044,dark)
    disk(x,y,.342,.239,.083,oak)
    disk(x,y,.391,.226,.025,light)
disk(0,0,.066,.27,.073,slate)
for x,y,h in candles:
    disk(x,y,(h+.1)/2,.059,h-.1,paper,8)
    disk(x+.05,y,h-.046,.015,.089,ink,6)
export("candle_stools",2,2,.6)

# Cobbler's bench
box(-.53,0,.679,.49,.218,.057,black,.064)
box(-.53,0,.736,.462,.207,.103,oak,.061)
box(-.659,0,.8,.209,.226,.2,dark,.04)
box(-.659,0,.873,.232,.245,.049,light,.04)
for i in range(3):
    box(-.532+i*.033,0,.79,.015,.142,.012,ink)
part("boot")
box(.224,.15,.583,.25,.061,.049,dark,.021)
b.solid((.34,.15,.585),[(0,-.042),(.341,-.042),(.497,.039),(0,.039)],.021,edge)
box(.35,.15,.589,.028,.147,.061,ink)
part("blade")
for s in S:
    box(s*.765,0,.23,.151,.606,.46,dark,.032)
    box(0,s*.174,.504,2,.345,.108,light,.033)
box(0,0,.193,1.84,.119,.106,oak)
disk(-.572,0,.607,.083,.104,edge)
box(.61,-.127,.607,.339,.164,.098,slate,.034)
rod((-.082,-.217,.586),(.113,-.134,.586),.037,oak)
rod((.113,-.134,.586),(.281,-.062,.586),.011,edge)
export("mending_bench",2,.7,.9)

def lantern(x,y,z,r):
    for h in (0,1.43):
        disk(x,y,z+h*r,r,.22*r,edge,8)
    for u,v in b.circle(.77*r,4):
        disk(x+u,y+v,z+.7*r,.092*r,1.39*r,ink,6)
    taper(x,y,z+1.52*r,1.13*r,.65*r,slate,.25*r,8)
    disk(x,y,z+2.21*r,.244*r,.18*r,teal,8)


ember(0,-.107,.753,.21)
part("flame")
stubs=[(-.227,.036,.145),(.218,.074,.113),(.226,-.052,.184)]
for x,y,h in stubs:
    ember(x,y,h,.074)
part("stubs_lit")
for x,y,h in stubs:
    disk(x,y,h/2,.05,h,paper,8)
for z,w,h,m in [(.056,.391,.112,edge),(.35,.299,.494,slate),
                (.578,.361,.076,edge),(.646,.396,.068,slate)]:
    box(0,-.102,z,w,w,h,m,.048)
box(0,.209,.049,.376,.182,.098,edge,.038)
disc(0,.055,.383,.077,.022,teal,4)
lantern(0,-.107,.702,.216)
export("lamp_niche",.6,.6,1.2)

for s in S:
    ember(.256*s,.256*s,.065,.216)
    part("flame" if s<0 else "flame_2")
for s in S:
    lantern(.256*s,.256*s,.02,.15)
    rod((.256*s,.256*s,.36),(.256*s,.256*s,.444),.016,black)
    rod((0,0,.382),(.49*s,.49*s,.49),.016,ink)
export("string_lanterns",1,1,.5)

# Barge planks within a continuous soot border.
box(0,0,.045,1,1,.09,black)
for i in range(5):
    y=(i-2)*.197
    box(0,y,.095,.98,.19,.01,plank if i%2 else black)
    for s in S:
        disk(.424*s,y,.099,.014,.002,slate,6)
    box(.18*sin(i),y+.053,.099,.195,.009,.002,slate)
export("floor_tile",1,1,.1,zone)


# Match the arch profiles and corner returns in zone_walls.py.
def detail(zone):
    panel(0,.099,1.47,.213,.213,.032,ink,.033)
    for i in (-1,0,1):
        disc(.053*i,.115,1.47+.053*i,.022,.009,black,8)

def span(zone):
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
    detail(zone)


def corner(zone,inner):
    # One square return plus two full spans. Rotate both faces out for a recess.
    b.box(.06,.06,1.3,.12,.12,2.6,b.slate)
    for leg in range(2):
        start = len(b.verts)
        span(zone)
        for v in b.verts[start:]:
            x,y = v.x,v.y
            if inner:
                x,y = -x,.12-y
            v.x,v.y = (.62+x,y) if not leg else (y,.62-x)






span(zone)
export("wall_straight",1,.12,2.6,zone)
for inner in (False,True):
    corner(zone,inner)
    export("wall_corner_inner" if inner else "wall_corner_outer",1.12,1.12,2.6,zone)


def place(name,x,y,z=.1,angle=0):
    src = roots[name]
    obj = src.copy()
    scene.collection.objects.link(obj)
    obj.hide_render = False
    for child in src.children:
        clone = child.copy()
        scene.collection.objects.link(clone)
        clone.parent = obj
        clone.hide_render = False
    obj.location = (x,y,z)
    obj.rotation_euler.z = angle*pi/2


def glow(x,y,z,power):
    bpy.ops.object.light_add(type='POINT',location=(x,y,z))
    lamp = bpy.context.object.data
    lamp.energy,lamp.color,lamp.shadow_soft_size = power,(1,.51,.19),.23


def preview(folder,n,m):
    for i in range(n):
        for j in range(m):
            place("floor_tile",i+.5,j+.5,0)
    place("wall_corner_outer",.44,.44)
    for i in range(1,n):
        place("wall_straight",i+.5,-.06)
    for i in range(1,m):
        place("wall_straight",-.06,i+.5,angle=-1)
    target = Vector((n/2,m/2,1.34))
    scene.world = bpy.data.worlds.new("Cellar")
    scene.world.color = (.025,.023,.028)
    for pos,power,color in [((n*.83,m*.92,n),19,(1,.88,.78)),
                            ((.5,.7,n*.81),11,(1,.83,.73))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power*n*n,n*.82,color
        lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=target+Vector((9,10,9.5)))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = (target-scene.camera.location).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = (n+m)*(.82 if folder==room else .86)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1600 if folder==room else 960
    scene.render.resolution_y = 1200 if folder==room else 960
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(folder/"model-preview.png")
    bpy.ops.render.render(write_still=True)
    for obj in scene.objects:
        obj.hide_render = True


glow(1.6,1.3,1.6,55)
preview(zone,4,4)
place("puppet_booth",1,1)
place("dart_lane",3.5,.5)
place("ale_barrel",5.5,.55)
place("mending_bench",7,.55)
place("candle_stools",1,3.3)
place("lamp_niche",.55,5.55,angle=-1)
place("dice_table",2.5,5.44)
place("string_lanterns",2.5,5.44,1,1)
place("rat_pit",6,4)
for x in (2,3):
    for y in (4.73,6.15):
        bpy.ops.import_scene.gltf(filepath=str(room.parent/"cellar_kitchen/stool.glb"))
        for obj in bpy.context.selected_objects:
            if obj.parent is None:
                obj.location=(x,y,.1)
                obj.scale.x *= .68
                obj.scale.y *= .68
for point in [(1,3.3,.87,34),(.55,5.55,1,17),(2.5,5.44,1.29,35),
              (4.9,3.52,1.8,23),(1,1.45,1.5,26)]:
    glow(*point)
preview(room,8,7)
