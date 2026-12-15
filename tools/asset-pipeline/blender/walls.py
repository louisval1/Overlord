"""AR-048 walls. Blender 5.3 -b --factory-startup -P walls.py"""
import sys
from pathlib import Path
from math import pi

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/walls"
b.OUT.mkdir(parents=True, exist_ok=True)
box = b.box
sides = (-1, 1)
wood = [b.oak, b.material("Split oak", "69412F"), b.dark]
rope = b.material("Flax", "B18B61")
brick = [b.red, b.material("Kiln shadow", "8A3B2E", shade=.8), b.red,
         b.material("Dry clay", "8A3B2E", shade=1.1)]
stone = [b.material("Ashlar "+str(i), "64636A", shade=k)
         for i,k in enumerate((1,.74,.88,1.09))]
iron = b.material("Forged iron", "454951")
stud = b.material("Peened iron", "888688")
patina = b.material("Oxidised plate", "34584F")


def lashing(z):
    for s in sides:
        box(0,s*.033,z,1,.018,.155,wood[1])
        for x in (-.31,.31):
            for sign in sides:
                for shift in (-.015,.015):
                    box(x+shift,s*.045,z,.024,.01,.265,rope,
                        rot=Matrix.Rotation(sign*.63,3,'Y'))


def timber():
    box(0,0,1.27,.986,.04,2.52,b.dark)
    for i in range(5):
        x = (i-2)*.2
        h = (2.58,2.55,2.6,2.57,2.59)[i]
        b.panel(x,0,h/2,.2 if i in (0,4) else .19,h,.052,wood[i%2],.023)
        for s in sides:
            for j in range(3):
                z = .45+j*.6+.09*((i+j)%3)
                a = x+(-.06,.026,-.018)[(i+j)%3]
                b.relief([(a,z),(a+.014,z+.12),(a+.008,z+.47)],s*.026,.002,b.dark)
    for z in (.32,2.22):
        lashing(z)


def masonry(red):
    count,depth,mats = (10,.12,brick) if red else (6,.16,stone)
    pitch = 2.48/count
    box(0,0,1.24,.996,depth-.028,2.48,b.black)
    for row in range(count):
        cuts = [-.5,-.25,.25,.5] if row%2 else [-.5,0,.5]
        for i,(a,c) in enumerate(zip(cuts,cuts[1:])):
            b.panel((a+c)/2,0,(row+.5)*pitch,c-a-.012,pitch-.016,
                    depth-.003*((row+i)%3),mats[(row*3+i)%4],.018)
    box(0,0,2.54,1,depth,.12,b.edge if red else stone[2],.012)
    if not red:
        for z in (.41,2.065):
            box(0,0,z,1,.178,.096,b.black)
            for x in (-.29,.29):
                b.panel(x,0,z,.146,.32,.186,iron,.045)
                for offset in (-.088,.088):
                    b.disc(x,0,z+offset,.031,.2,stud,6)


def vault():
    box(0,0,1.3,.994,.238,2.59,b.slate)
    for i in range(3):
        z = .5+.8*i
        b.panel(0,0,z,.96,.774,.252,iron,.088)
        b.panel(0,0,z,.78,.608,.264,patina,.11)
        b.panel(0,0,z,.706,.54,.27,b.edge,.095)
        b.panel(0,0,z,.31,.31,.284,b.black,.11)
        b.disc(0,0,z,.113,.294,b.teal,8)
        b.disc(0,0,z,.064,.3,iron,6)
    for s in sides:
        box(s*.438,0,1.3,.124,.28,2.595,b.black,.014)
        for i in range(6):
            b.disc(s*.438,0,.256+i*.417,.042,.3,stud,8)
    for z in (.064,.9,1.7,2.536):
        box(0,0,z,1,.292,.128,b.slate,.02)
        box(0,0,z,.754,.3,.042,patina)


def post(tier):
    if tier == "timber":
        box(0,0,1.3,.25,.25,2.6,wood[1],.028)
        for z in (.32,2.22):
            for i in range(-2,3):
                box(0,0,z+i*.043,.3,.3,.037,rope,.05)
        return
    red = tier == "brick"
    heavy = tier == "vault"
    n = 9 if red else 6
    width = .306 if heavy else .26
    box(0,0,1.3,width-.04,width-.04,2.56,b.black)
    for i in range(n):
        box(0,0,.16+(i+.5)*2.28/n,width,width,2.28/n-.014,
            (brick if red else stone)[i%4],.026)
    if heavy:
        for x in sides:
            for y in sides:
                box(x*.128,y*.128,1.3,.074,.074,2.48,b.slate,.013)
    size = .35 if heavy else .3
    for z in (.08,2.52):
        box(0,0,z,size,size,.16,b.edge,.027)
    if not red:
        for z in ((.31,.9,1.7,2.29) if heavy else (.41,2.065)):
            box(0,0,z,size,size,.158,b.black,.024)
            for rot in (b.front,b.side @ b.front):
                b.disc(0,0,z,.052,size+.012,b.teal if heavy else stud,8,rot)


def rubble(tier,depth):
    if tier == "timber":
        for i,h in enumerate((.52,.24,.13,.19,.36)):
            x = -.5+i*.2
            right = .5 if i == 4 else x+.19
            b.relief([(x,0),(right,0),(right,h*.68),(x+.13,h*.46),
                      (x+.09,h),(x+.055,h*.63),(x,h*.88)],0,.052,wood[i%2])
        for s in sides:
            box(0,s*.036,.117,.99,.022,.097,wood[2],rot=Matrix.Rotation(.13,3,'Y'))
            for x in (-.4,-.36):
                box(x,s*.047,.17,.026,.006,.15,rope)
        return
    red = tier == "brick"
    heavy = tier == "vault"
    mats = brick if red else stone
    for i,(x,w,h) in enumerate(((-.5,.29,.23),(-.2,.34,.092),(.15,.35,.15))):
        b.relief([(x,0),(x+w,0),(x+w,h*.66),(x+w*.56,h),(x,h*.9)],
                 0,depth*.8,mats[i])
    for i,(x,z,w,h,angle) in enumerate(((-.375,.292,.218,.186,.15),
                                        (-.139,.146,.184,.135,.55),
                                        (.13,.113,.126,.11,-.46),
                                        (.385,.203,.173,.177,-.31))):
        box(x,0,z,w,depth if red else depth*.92,h,mats[(i+1)%4],.022,Matrix.Rotation(angle,3,'Y'))
    if not red:
        for s in sides:
            box(-.232,s*depth*.45,.194,.49,depth*.1,.21 if heavy else .095,
                patina if heavy else b.black,.008,Matrix.Rotation(.47,3,'Y'))
        b.disc(-.36,0,.26,.037,depth,stud,6)


def preview():
    scene = b.scene
    scene.world = bpy.data.worlds.new("Cellar")
    scene.world.color = (.08,.075,.084)
    bpy.ops.mesh.primitive_plane_add(size=80,location=(0,0,-.002))
    bpy.context.object.data.materials.append(b.black)
    for p,power,size,color in [((3,5,6),950,5,(1,.91,.83)),
                               ((-5,3,4),600,5,(.88,.92,1)),
                               ((0,-4,5),640,4,(1,.78,.61))]:
        bpy.ops.object.light_add(type='AREA',location=p)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power*.69,size,color
        lamp.rotation_euler = (Vector((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,10,7.85))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((0,-10,-7)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 8
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = 'Standard'
    scene.render.resolution_x,scene.render.resolution_y = 1920,960
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(b.OUT/"model-preview.png")
    bpy.ops.render.render(write_still=True)


for col,(tier,depth) in enumerate(zip(("timber","brick","reinforced","vault"),(.1,.12,.2,.3))):
    x = (1.5-col)*1.94
    prefix = "wall_"+tier+"_"
    if tier == "timber":
        timber()
    elif tier == "vault":
        vault()
    else:
        masonry(tier == "brick")
    b.export(prefix+"straight",(x+.25,0,0),pi/6)
    post(tier)
    b.export(prefix+"post",(x-.59,0,0),pi/6)
    rubble(tier,depth)
    b.export(prefix+"rubble",(x,1.23,0),pi/6)

preview()
