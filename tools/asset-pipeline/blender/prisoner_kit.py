"""Blender 5.3 -b --factory-startup -P prisoner_kit.py -- first | second.
Uses the guardian_rooms camera setup and AR-025 floor geometry.
"""
import shutil
import sys
from pathlib import Path
from math import pi, cos, sin
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import (box, rod, taper, disc, panel, black, slate, edge,
                        dark, oak, paper, ink, gold, teal, red)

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


def floor_tile(zone,accent):
    b.OUT = zones / zone
    b.OUT.mkdir(parents=True,exist_ok=True)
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
        b.face(chip,accent if accent and i in (0,2) else stones[i])
    return b.export("floor_tile",(0,0,0))

room = assets/'models/rooms/holding_cells'
units = assets/'models/units/prisoners'
zones = assets/'models/zones'
zone = zones/'holding_cells'
for folder in (room, units, zone):
    folder.mkdir(exist_ok=True,parents=True)


def save(name):
    obj = pieces[name] = b.export(name,(0,0,0))
    render([obj], (thumbs if b.OUT==room else b.OUT)/(name+'.png'),
           128 if b.OUT==room else 384, (-.56,1,.56))


def loop(x,y,z,r,mat=iron,stretch=1):
    points = [(x+a,y,z+c*stretch) for a,c in b.circle(r,8)]
    for i,p in enumerate(points):
        rod(points[i-1],p,.011,mat,4)


def furniture():
    tile = floor_tile('holding_cells',ink)
    render([tile],zone/'floor_tile.png',256)
    # Shared skull cartouche and masonry from the bone bunks.
    for path in sorted((zones/'bunks').glob('wall_*.glb')):
        shutil.copyfile(path,zone/path.name)
        bpy.ops.import_scene.gltf(filepath=str(zone/path.name))
        wall = pieces[path.stem] = bpy.context.selected_objects[0]
        render([wall],zone/(path.stem+'.png'),256)
    b.OUT = room
    for name in ('cell_bars_straight','cell_door','cell_door_open'):
        gate = name!='cell_bars_straight'
        for sign in sides:
            x = sign*.45
            box(x,0,1.1,.1,.14,2.2,slate,.012)
            for z in (.09,1,2.09):
                box(x,0,z,.1,.18,.135,iron,.01)
                disc(x,.096,z,.03,.02,black,6)
        box(0,0,2.14,.9,.14,.12,edge)
        if gate:
            panel(0,.08,2.14,.24,.15,.04,teal,.04)
            for x in (-.05,0,.05):
                panel(x,.105,2.14,.022,.09,.012,black)
        if name!='cell_door_open':
            for i in range(-3,4):
                x = i*.12
                taper(x,0,0,.028,2.09,edge,.028,8)
                for z in (.27,1.83):
                    taper(x,0,z,.039,.06,iron,.039)
            for z in (.09,1,2):
                box(0,0,z,.8,.085,.084,iron,.01)
                for x in (-.36,0,.36):
                    disc(x,.047,z,.019,.02,black,6)
            if gate:
                panel(-.3,.06,1,.192,.242,.055,dark,.03)
                disc(-.3,.1,1,.077,.04,gold,8)
                disc(-.3,.125,1.02,.023,.016,black,8)
                panel(-.3,.126,.983,.029,.055,.014,black)
        else:
            for z in (.18,1.93):
                taper(.405,.079,z,.04,.13,iron,.04)
        save(name)

    for i in range(7):
        box(0,(i-3)*.136,.05,.81,.13,.1,dark if i%2 else oak,.02)
    box(0,0,.145,.745,.91,.105,ink,.09)
    for i in range(38):
        x,y = .308*sin(i*4),.37*cos(i*1.6)
        rod((x-.075,y-.06,.194),(x+.072,y+.074,.209),.012,paper if i%3 else oak)
    box(0,-.316,.248,.58,.231,.112,paper,.071)
    box(0,.172,.216,.768,.333,.061,teal,.022)
    for y in (.05,.29):
        box(0,y,.247,.77,.021,.008,ink)
    save('straw_pallet')

    for i in range(12):
        a = i*pi/6
        box(.204*cos(a),.204*sin(a),.19,.036,.105,.38+.014*sin(i),oak if i%3 else dark,
            rot=Matrix.Rotation(a,3,'Z'))
    taper(0,0,0,.19,.176,slate,.19,12)
    for z in (.05,.306):
        for i,(x,y) in enumerate(b.circle(.233,12)):
            u,v = b.circle(.233,12)[i-1]
            rod((x,y,z),(u,v,z),.023,edge,6)
    for sign in sides:
        rod((sign*.228,0,.29),(sign*.13,0,.58),.017,iron)
    rod((-.14,0,.58),(.14,0,.58),.027,dark)
    save('slop_bucket')

    for z in (1.34,1.51):
        box(0,0,z,.941,.1,.16,dark if z>1.4 else oak,.018)
    for sign in sides:
        x = sign*.31
        panel(x,.06,1.42,.155,.38,.042,edge,.031)
        disc(x,.1,1.43,.052,.067,iron,8)
        for i in range(5):
            loop(x,.13,1.37-i*.082,.032,iron if i%2 else edge,1.6)
        loop(x,.13,.894,.087)
        box(x,.13,.807,.069,.047,.047,teal)
    save('shackle_wall')

    for name in ('interrogation_chair','interrogation_table','ransom_ledger_desk'):
        chair = name.endswith('chair')
        w,d,h = (.63,.57,.49) if chair else (.97,.71,.78)
        for sign in sides:
            x = sign*(w/2-.066)
            for y in (-d/2+.06,d/2-.06):
                height = 1.24 if chair and y<0 else .75 if chair else h
                box(x,y,height/2,.093,.096,height,dark,.01)
                box(x,y,.047,.107,.11,.094,edge,.012)
            box(x,0,.21,.063,d-.08,.071,oak)
            box(0,sign*(d/2-.06),h-.112,w-.12,.066,.123,dark)
        for i in range(5):
            box(0,(i-2)*d/5,h-.039,w,d/5-.006,.078,oak if i%2 else dark,.01)
        if chair:
            for z in (.85,1.03,1.21):
                panel(0,-.208,z,w,.17,.082,oak,.024)
            for sign in sides:
                x = sign*.247
                box(x,0,.759,.132,.594,.063,oak,.02)
                for y in (-.1,.18):
                    box(x,y,.77,.145,.06,.083,iron,.01)
                for z in (.85,1.21):
                    disc(x,-.16,z,.028,.027,iron,6)
            panel(0,-.151,1.04,.26,.27,.045,dark,.035)
        elif name.endswith('table'):
            for sign in sides:
                x = sign*.324
                box(x,0,.787,.071,.719,.028,edge)
                for y in (-.29,.29):
                    taper(x,y,.8,.019,.012,iron,.019)
                loop(x,.168,.852,.065)
            taper(0,-.18,h,.094,.03,iron,.094,9)
            taper(0,-.18,.81,.041,.152,paper,.036)
            taper(0,-.18,.962,.023,.081,gold)
        else:
            box(0,0,.791,.51,.72,.025,teal)
            box(0,.045,.827,.47,.329,.05,red,.02)
            for sign in sides:
                box(sign*.11,.045,.867,.212,.302,.044,paper,.012)
                for i in range(5):
                    box(sign*.11,.13-i*.047,.891,.148,.011,.005,ink)
            taper(-.149,.129,.895,.04,.019,gold,.04,8)
            taper(.344,-.176,h,.082,.106,black,.048,8)
            rod((.344,-.176,.88),(.429,-.21,1.12),.012,ink)
            rod((.383,-.19,1),(.453,-.224,1.19),.036,paper)
            for i in range(3):
                taper(-.361,.15-i*.158,h,.072,.12+.04*i,ink,.045,8)
                taper(-.361,.15-i*.158,h+.12+.04*i,.046,.029,dark,.054)
        save(name)

    visible = []
    def place(obj,x,y,z=.1):
        copy = obj.copy()
        s.collection.objects.link(copy)
        copy.location = x,y,z
        visible.append(copy)
    for i in range(4):
        for j in range(3):
            place(tile,i,j,0)
        place(pieces['wall_straight'],i,-.44)
    for key,x,y in [('cell_bars_straight',2,1.46),('cell_door',3,1.46),
                    ('straw_pallet',2,.26),('slop_bucket',3,.22),
                    ('interrogation_chair',0,.2),('interrogation_table',0,1),
                    ('ransom_ledger_desk',1,2)]:
        place(pieces[key],x,y)
    place(pieces['shackle_wall'],1,-.25,.91)
    render(visible,room/'model-preview.png',960)


skin = b.material('Clay','B87959')
cloth = b.material('Faded sea green','36635C')


uniforms = {'burglar':cloth,'watchman':b.material('Watch blue','354763'),
            'visitor':b.material('Travel russet','904637')}
watch = b.material('Watch light','CFE3F0')


def prisoner(role,state):
    cloth = uniforms[role]
    b.OUT = units
    seated = state=='interrogated'
    chained = state=='chained'
    hip = .565 if seated else .906
    for sign in sides:
        x = sign*.119
        knee = (x,.318 if seated else .054,.495)
        ankle = (x,knee[1]-.035,.132)
        rod((x*.78,0,hip),knee,.112,dark,7)
        rod(knee,ankle,.087,slate,7)
        taper(x,ankle[1],.11,.092,.174,dark,.102,7)
        box(x,ankle[1]+.055,.071,.19,.296,.142,dark,.056)
    taper(0,0,hip-.108,.248,.235,cloth,.186,8)
    taper(0,0,hip+.11,.184,.344,cloth,.253,8)
    taper(0,0,hip+.102,.206,.079,dark,.203,8)
    panel(0,.205,hip+.14,.096,.069,.025,iron,.01)
    for sign in sides:
        elbow = (sign*(.205 if seated else .273),.092,hip+(.31 if seated else .176))
        hand = (sign*(.326 if chained else .067),.267 if chained else .343,
                hip+(.047 if chained else .248 if seated else .186))
        rod((sign*.186,0,hip+.401),elbow,.107,cloth,7)
        rod(elbow,hand,.073,ink,7)
        box(*hand,.132,.148,.134,skin,.04)
        if chained:
            taper(hand[0],hand[1]-.041,hand[2]+.04,.089,.069,iron,.089,8)
        else:
            rod((hand[0],.243,hand[2]),(hand[0],.306,hand[2]),.086,
                dark if seated else ink,8)
    if chained:
        for i in range(-4,5):
            loop(i*.075,.323,hip-.133+.013*i*i,.047,iron if i%2 else edge)
    z = hip+.647
    y = .134 if seated else .061
    taper(0,0,z-.243,.126,.21,skin,.124)
    box(0,y,z-.022,.314,.316,.276,skin,.079)
    for sign in sides:
        panel(sign*.076,y+.16,z+.002,.051,.027,.016,black,.008)
    box(0,y+.165,z-.03,.062,.064,.077,skin,.016)
    if role=='burglar':
        taper(0,y-.052,z-.16,.232,.277,slate,.224,9)
        taper(0,y-.034,z+.117,.224,.126,slate,.089,9)
        panel(0,y+.057,z+.096,.384,.104,.233,edge,.039)
        taper(0,y,z-.161,.221,.113,teal,.189,8)
        panel(0,y+.161,z-.101,.272,.108,.063,cloth,.026)
    elif role=='watchman':
        taper(0,y,z+.062,.204,.129,iron,.098,8)
        taper(0,y,z+.049,.216,.04,edge,.212,8)
        rod((0,y,z+.172),(0,y-.12,z+.244),.041,watch)
        rod((0,y-.12,z+.244),(0,y-.239,z+.175),.037,watch)
        for sign in sides:
            box(sign*.165,y,z-.011,.047,.19,.178,iron,.016)
            taper(sign*.215,0,hip+.347,.136,.123,iron,.092,7)
        panel(0,.237,hip+.35,.101,.13,.032,watch,.038)
        panel(0,y+.142,z-.097,.262,.117,.069,dark,.04)
    else:
        taper(0,y,z+.047,.277,.034,dark,.278,10)
        taper(0,y,z+.08,.186,.151,oak,.128,8)
        taper(0,y,z+.092,.189,.054,teal,.169,8)
        taper(0,y-.081,z-.179,.166,.24,dark,.191,8)
        taper(0,.012,hip+.351,.307,.148,ink,.16,8)
        disc(0,.27,hip+.388,.05,.053,teal,8)
        panel(0,y+.161,z-.052,.188,.044,.042,dark,.019)
    save(role+'_'+state)


if 'first' in sys.argv:
    furniture()
    for pose in ('held','chained','interrogated'):
        prisoner('burglar',pose)


elif 'second' in sys.argv:
    for role in ('watchman','visitor'):
        for pose in ('held','chained','interrogated'):
            prisoner(role,pose)
