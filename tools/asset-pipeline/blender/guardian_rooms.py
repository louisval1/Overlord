"""Blender -b --factory-startup -P guardian_rooms.py -- first | second"""
import sys
from pathlib import Path
from math import pi, cos, sin
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import (box, rod, taper, disc, panel, black, slate, edge,
                        dark, oak, paper, ink, gold, teal, red)
from zone_floors import floor_tile

assets = b.ROOT / "assets"
thumbs = assets / "ui/furniture_thumbs"
thumbs.mkdir(exist_ok=True, parents=True)
s = b.scene
s.render.engine = 'CYCLES'
s.cycles.samples = 6
s.cycles.use_denoising = True
s.render.film_transparent = True
s.world = bpy.data.worlds.new("Ambient")
s.world.color = (.46,.44,.43)
bpy.ops.object.camera_add()
s.camera = bpy.context.object
s.camera.data.type = 'ORTHO'
for pos, power, tint in [((3,2,5),540,(1,.81,.59)),((-2,-3,3),420,(.68,.85,1))]:
    bpy.ops.object.light_add(type='AREA', location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power, 4, tint
    lamp.rotation_euler = (-Vector(pos)).to_track_quat('-Z','Y').to_euler()

water = b.material("Still water","367E79")
water.surface_render_method = 'BLENDED'
water.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = .71
stone = b.material("Worn limestone","77726A")
iron = b.material("Iron","535762")
sides = (-1,1)
pieces = {}


def render(objects, path, size, direction=(-.65,1,.84)):
    s.view_layers[0].update()
    cam = s.camera
    cam.rotation_euler = (-Vector(direction)).to_track_quat('-Z','Y').to_euler()
    rot = cam.rotation_euler.to_matrix()
    points = []
    for obj in s.objects:
        if obj.type == 'MESH':
            obj.hide_render = obj not in objects
            if not obj.hide_render:
                points.extend(rot.transposed() @ (obj.matrix_world @ v.co) for v in obj.data.vertices)
    lo, hi = [Vector(f(p[i] for p in points) for i in range(3)) for f in (min,max)]
    cam.location = rot @ ((lo+hi)/2 + Vector((0,0,10)))
    cam.data.ortho_scale = max((hi-lo)[:2])*1.13
    s.render.resolution_x = s.render.resolution_y = size
    s.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def room(name, accent):
    pieces.clear()
    pieces['tile'] = floor_tile(name, accent)
    b.OUT = assets / "models/rooms" / name
    b.OUT.mkdir(parents=True, exist_ok=True)


def save(name):
    obj = pieces[name] = b.export(name,(0,0,0))
    render([obj,*obj.children], thumbs/(name+'.png'),128)


def place(name,x,y,z=.1,angle=0):
    obj = pieces[name].copy()
    s.collection.objects.link(obj)
    obj.location = (x,y,z)
    obj.rotation_euler.z = angle
    visible.append(obj)
    for child in pieces[name].children:
        copy = child.copy()
        s.collection.objects.link(copy)
        copy.parent = obj
        visible.append(copy)


def floor(w,d):
    visible.clear()
    for x in range(w):
        for y in range(d):
            place('tile',x-(w-1)/2,y-(d-1)/2,0)


visible = []


def bowl(offering=False):
    taper(0,0,0,.17,.04,slate,.15,12)
    taper(0,0,.04,.14,.1,teal if offering else oak,.237,12)
    taper(0,0,.14,.23,.01,black,.23,12)
    for i,(x,y) in enumerate(b.circle(.223,12)):
        box(x,y,.17,.04,.124,.08,gold if offering else dark,0,
            Matrix.Rotation(i*pi/6,3,'Z'))
    if offering:
        for i,(x,y) in enumerate(b.circle(.107,7)):
            taper(x,y,.15,.05,.012*(1+i%4),gold,.05,8)
        taper(0,0,.15,.059,.09,red,.02)
    else:
        disc(0,0,.178,.21,.002,water,12,b.I)
        rod((-.12,.08,.18),(-.035,.08,.18),.006,paper)
    save("offering_bowl" if offering else "water_bowl")


def bone(x,y,z,a):
    u = Vector((cos(a),sin(a),0))
    v = Vector((-sin(a),cos(a),0))
    p = Vector((x,y,z))
    rod(p-u*.21,p+u*.21,.026,paper,6)
    for sign in sides:
        for side in sides:
            box(*(p+sign*.203*u+side*.041*v),.088,.081,.082,paper,.024)


def kennel():
    room("kennel",ink)
    for i in range(7):
        box(0,(i-3)*.126,.043,1.39,.121,.086,oak if i%2 else dark,.018)
    box(0,0,.135,1.29,.77,.105,ink,.14)
    box(0,0,.175,1.22,.713,.075,paper,.13)
    for sign in sides:
        box(sign*.666,0,.14,.093,.89,.22,oak,.02)
        box(0,sign*.407,.126,1.24,.08,.108,dark,.015)
        for x in (-.56,-.48,.48,.56):
            box(x,sign*.404,.133,.026,.112,.119,ink)
    box(.32,.08,.218,.34,.754,.027,red,.02)
    for x in (.2,.44):
        box(x,.08,.234,.019,.75,.008,ink)
    save("dog_bed")
    bowl()
    for args in [(0,-.11,.041,.19),(.01,.095,.041,-.25),(-.04,0,.127,1.2),(.09,0,.13,1.4)]:
        bone(*args)
    save("bone_pile")
    taper(0,0,0,.17,.12,edge,.132,8)
    box(0,0,.392,.143,.143,.65,oak,.02)
    for z in (.16,.57,.701):
        box(0,0,z,.17,.17,.064,iron,.02)
    disc(0,.09,.57,.043,.06,gold)
    for i in range(7):
        u = Vector((1,0,0) if i%2 else (0,1,0))
        p = Vector((0,.147+.006*i,.56-.074*i))
        ring = [p+u*x+Vector((0,0,y*1.55)) for x,y in b.circle(.036,8)]
        for j in range(8):
            rod(ring[j-1],ring[j],.012,iron,4)
    save("chain_post")
    for opened in (False,True):
        for sign in sides:
            x = sign*.92
            box(x,0,.52,.16,.18,1.04,oak,.022)
            for z in (.085,.89,1.03):
                box(x,0,z,.16,.2,.08,edge,.012)
                disc(x,.105,z,.024,.019,gold,6)
            for i in range(1 if opened else 5):
                box(sign*(.756-.168*i),0,.47,.071,.074,.89,iron,.014)
            length = .16 if opened else .834
            for z in (.154,.798):
                box(sign*(.84-length/2),0,z,length,.12,.102,dark,.01)
            disc(sign*(.89-length),.07,.8,.034,.039,gold,6)
        save("kennel_gate_"+("open" if opened else "closed"))
    floor(2,2)
    place("dog_bed",-.18,-.46)
    place("chain_post",.745,-.55)
    place("water_bowl",.692,.37)
    place("bone_pile",-.08,.39)
    place("kennel_gate_open",0,.89)
    bpy.ops.import_scene.gltf(filepath=str(assets/"models/guardians/cellar_mastiff_idle.glb"))
    dog = bpy.context.selected_objects[0]
    dog.rotation_mode = "XYZ"
    dog.rotation_euler.z = pi/2
    dog.location = (-.18,-.46,.333)
    visible.append(dog)
    render(visible,b.OUT/"model-preview.png",768)


def ossuary():
    room("ossuary_niche",paper)
    box(0,-.117,.699,.82,.112,1.398,black,.04)
    disc(0,-.118,1.39,.39,.11,black,20)
    b.arch(0,0,1.38,.326,.161,.36,11)
    for sign in sides:
        for i in range(6):
            box(sign*.407,0,.115+i*.23,.155,.36,.225,edge if i%2 else slate,.018)
        for z in (.12,1.36):
            box(sign*.406,0,z,.184,.408,.091,stone,.017)
    for z in (.069,.554,1.039):
        box(0,.025,z,.746,.396,.118,edge,.02)
        for x in (-.187,0,.187):
            b.skull(x,.063,z+.178)
    panel(0,.196,1.78,.157,.233,.064,stone,.03)
    disc(0,.237,1.78,.052,.03,teal,4)
    save("carved_niche")
    for sign in sides:
        box(sign*.414,0,.466,.088,.414,.932,dark,.015)
    for z in (.064,.465,.871):
        box(0,0,z,.97,.476,.083,oak,.018)
        for x in (-.41,.41):
            disc(x,.24,z,.022,.025,gold,6)
        bone(0,.08,z+.083,.08)
        bone(.031,-.105,z+.083,-.12)
        bone(-.043,0,z+.17,.29)
    save("bone_shelf")
    bowl(True)
    b.candles([(x,.03,.216,.054,h) for x,h in zip((-.32,-.173,0,.15,.31),(.27,.385,.502,.29,.357))])
    for sign in sides:
        box(sign*.308,0,.083,.128,.251,.166,slate,.02)
    box(0,0,.169,.967,.369,.099,stone,.048)
    box(0,.18,.168,.78,.021,.031,teal)
    save("candle_ledge")
    box(0,0,.061,.589,.382,.122,slate,.06)
    panel(0,0,.462,.496,.789,.231,stone,.105)
    panel(0,.115,.477,.395,.652,.033,slate,.09)
    for sign in sides:
        for z in (.277,.696):
            rod((0,.145,z),(sign*.139,.145,.5),.022,teal)
    rod((0,.145,.202),(0,.145,.751),.017,teal)
    disc(0,.163,.497,.054,.03,gold,4)
    save("warding_rune_stone")
    floor(1,3)
    place("carved_niche",0,-1.27)
    place("bone_shelf",.25,-.51,angle=pi/2)
    place("candle_ledge",0,.212)
    place("offering_bowl",-.2,.712)
    place("warding_rune_stone",.198,1.17)
    render(visible,b.OUT/"model-preview.png",768,(-1,.57,.84))


if "first" in sys.argv:
    kennel()
    ossuary()


def trench():
    room("flooded_trench",teal)
    box(0,0,.021,2,1,.042,black)
    for sign in sides:
        box(sign*.87,0,.131,.26,1,.262,slate)
        for i in range(3):
            box(sign*.87,(i-1)/3,.277,.26,.331,.096,
                edge if i%2 else iron,.021)
        for i in range(5):
            taper(sign*(.52+.137*cos(i)),i*.18-.37,.042,.092,.075,edge,.052,6)
        for i in range(3):
            x = sign*(.434+.073*i)
            y = sign*(.21-.095*i)
            rod((x,y,.245),(x-.123,y+.024,.245),.007,teal,4)
    start = len(b.verts)
    b.verts.extend(Vector((x,y,.244)) for x,y in
                   [(-.74,-.5),(.74,-.5),(.74,.5),(-.74,.5)])
    b.face(list(range(start,start+4)),water)
    save("water_channel_segment")

    for opened in (False,True):
        for sign in sides:
            x = sign*.851
            box(x,0,.734,.194,.21,1.468,oak,.018)
            for z in (.09,.96,1.397):
                box(x,0,z,.247,.264,.133,edge,.02)
                disc(x,.14,z,.034,.022,gold,6)
        box(0,0,1.375,1.99,.19,.139,dark,.023)
        lift = .609 if opened else 0
        for i in range(5):
            box(0,0,lift+.072+.137*i,1.515,.09,.133,oak if i%2 else dark,.01)
        for sign in sides:
            x = sign*.543
            box(x,.06,lift+.35,.086,.05,.69,iron,.01)
            for z in (.072,.618):
                disc(x,.091,z+lift,.024,.018,gold,6)
            rod((x,0,lift+.68),(x,0,1.36),.021,ink)
        disc(0,.128,1.376,.075,.166,gold,8)
        ring = b.circle(.224,10)
        for i,(x,z) in enumerate(ring):
            u,v = ring[i-1]
            rod((x,.21,1.376+z),(u,.21,1.376+v),.026,teal)
            if i%2:
                rod((0,.21,1.376),(x,.21,1.376+z),.018,iron)
        save("sluice_gate_"+("open" if opened else "closed"))

    taper(0,0,0,.323,.302,slate,.283,7)
    panel(0,0,.498,.512,.575,.31,edge,.114)
    panel(0,.15,.502,.428,.516,.046,black,.089)
    last = None
    for i in range(15):
        point = (.111*sin(i*pi/7),.18,.285+i*.029)
        if last:
            rod(last,point,.013+i*.002,teal,7)
        last = point
    panel(-.038,.192,.7,.164,.079,.071,teal,.032)
    disc(-.055,.23,.71,.016,.01,gold,6)
    save("eel_stone")

    for i,x in enumerate((-.48,0,.48)):
        y = .105 if i%2 else -.091
        h = .293+.019*i
        taper(x,y,0,.225,h,edge,.191,7)
        taper(x,y,h,.202,.061,stone,.223,7)
        taper(x,y,h+.061,.223,.021,iron,.194,7)
    save("stepping_stones")

    for sign in sides:
        x = sign*.416
        taper(x,0,0,.076,.765,oak,.063,8)
        for z in (.041,.354,.694):
            taper(x,0,z,.083,.056,edge if z<.1 else ink,.083,8)
    for z in (.38,.721):
        for i in range(9):
            x = (i-4)*.104
            p = (x,0,z-.133+.133*((i-4)/4)**2)
            if i:
                rod(last,p,.023,paper,6)
            last = p
    save("rope_rail")
    floor(2,3)
    for y in (-1,0,1):
        place("water_channel_segment",0,y)
    place("sluice_gate_open",0,-1.27,.142)
    place("eel_stone",.365,-.55,.142)
    place("stepping_stones",0,.794,.142)
    for y in (-.425,.57):
        place("rope_rail",.87,y,.425,pi/2)
    render(visible,b.OUT/"model-preview.png",768)


if "second" in sys.argv:
    trench()
