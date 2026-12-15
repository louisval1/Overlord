"""AR-030. Run with Blender 5.3 -b --factory-startup -P doors.py."""
import sys
from math import pi, sin, cos, sqrt
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/doors"
b.OUT.mkdir(exist_ok=True, parents=True)
bronze = b.material("Worn bronze", "AF8054")
wood = b.material("Split oak", "69412F")
wet = b.material("Waterlogged oak", "392B27")
oxide = b.material("Deep patina", "4F8A7B", shade=.42)
brick = [b.material("Cellar brick "+str(i), "843B35", shade=k)
         for i,k in enumerate((1,.71,.88,1.09))]
box = b.box
signs = (-1,1)


def lintel():
    box(0,0,2.393,1,.118,.386,b.black)
    for s in signs:

        box(s*.252,0,2.346,.496,.164,.272,brick[s+1])

    box(0,0,2.542,1,.24,.116,b.slate)
    box(0,0,2.465,1,.206,.04,b.edge)
    box(0,0,2.31,.115,.208,.198,b.edge)


def hidden(closed):
    # AR-025 dug wall, with the same bond and blind arch on both sides.
    if closed:
        box(0,0,1.242,1,.112,2.484,b.black)
    else:
        box(0,0,2.362,1,.112,.244,b.black)
    for row in range(0 if closed else 8,9):
        cuts = [-.5,-.25,.25,.5] if row%2 else [-.5,0,.5]
        for j,(left,right) in enumerate(zip(cuts,cuts[1:])):
            a = left + (.006 if left>-.5 else 0)
            c = right - (.006 if right<.5 else 0)
            for s in signs:
                box((a+c)/2,s*.069,.138+row*.276,c-a,.042,.264,brick[(3*row+j%2)%4])
    for s in signs:
        for z,h,w,m in [(.09,.18,.107,b.edge),(.89,1.42,.079,b.slate),
                        (1.67,.14,.11,b.edge)]:
            box(s*(.5-w/2),0,z,w,.24,h,m)
        b.arch(0,s*.102,1.74,.395,.104,.036,9)
    if not closed:
        b.arch(0,0,1.74,.397,.1,.17,9)
        # Fill the haunches above the curved opening.
        for i in range(10):
            x = -.5+i*.1
            z = 1.74+sqrt(.45**2-min(.45,abs(x+.05))**2)
            box(x+.05,0,(2.23+z)/2,.1,.15,2.23-z,brick[i%4])
    box(0,0,2.31,.115,.242,.198,b.edge)
    box(0,0,2.542,1,.24,.116,b.slate)
    box(0,0,2.464,1,.239,.04,b.edge)


def door(state):
    lintel()
    for s in signs:
        start = len(b.verts)
        box(s*.25,0,1.1,.498,.084,2.19,b.black)
        for i in range(3):
            x = s*(i+.5)/6
            b.panel(x,0,1.1,.159,2.2,.11,(wood,b.oak,b.dark)[(i+s)%3],.014)
            for f in signs:
                z = .52+.34*((i+f)%3)
                b.relief([(x-.036,z),(x-.021,z+.08),(x-.03,z+.43)],f*.055,.003,b.dark)
        for z in (.28,1.88):
            b.panel(s*.284,0,z,.432,.126,.134,b.slate,.034)
            for x in (.145,.424):
                b.disc(s*x,0,z,.026,.15,bronze,6)
        b.panel(s*.088,0,1.07,.114,.26,.128,b.black,.044)
        b.disc(s*.088,0,1.07,.044,.15,bronze,8)
        if state == "open":
            # Opposing pivots keep the edge origin fixed when exporting.
            for v in b.verts[start:]:
                v.x,v.y = s*.425-v.y, v.x-s*.5
    if state == "sealed":
        for f in signs:
            box(0,f*.117,1.23,1,.092,.185,b.oak,.014)
            for s in signs:
                box(s*.355,f*.115,1.23,.105,.144,.34,b.black)
                for z in (1.108,1.352):
                    b.disc(s*.355,f*.19,z,.029,.018,bronze,6)
            b.panel(0,f*.17,1.23,.194,.17,.024,b.slate,.044)
            b.disc(0,f*.188,1.23,.057,.018,b.red,8)


def merrow():
    # Paired flood gates with iron straps, tide marks and drop-ring pulls.
    b.arch(0,0,1.6,.7,.29,.42,13)
    b.arch(0,0,1.6,.62,.082,.32,13)
    box(0,0,2.44,.19,.47,.32,b.edge)
    for s in signs:
        for i in range(5):
            box(s*.81,0,.16+.32*i,.36,.41,.314,
                (oxide,b.slate,b.edge,b.slate,b.edge)[i])
        for z in (.12,1.5):
            box(s*.81,0,z,.38,.49,.2,b.edge,.035)
        for i in range(5):
            a = -.63+(i+(5 if s>0 else 0))*.126+.004
            c = a+.118
            def crown(x):
                return 1.6+sqrt(.645**2-x*x)
            b.relief([(a,0),(c,0),(c,crown(c)),(a,crown(a))],0,.19,
                     (wood,b.dark,wet)[i%3])
            box((a+c)/2,0,.17,.119,.2,.28+.03*(i%3),wet)
        for z in (.32,1.56):
            b.panel(s*.34,0,z,.62,.14,.23,oxide,.028)
            for x in (.11,.51):
                b.disc(s*x,0,z,.032,.25,bronze,6)
        b.panel(s*.167,0,1.19,.224,.33,.24,oxide,.084)
        b.disc(s*.167,0,1.24,.065,.31,bronze,8)
        for f in signs:
            for i in range(8):
                def ring(j):
                    return (s*.167+.102*cos(j*pi/4),f*.149,1.135+.102*sin(j*pi/4))
                b.rod(ring(i),ring(i+1),.021,bronze,3)
            for x,z,length in [(.75,1.4,.29),(.86,1.4,.16),(.48,1.49,.24),(.18,.25,.17)]:
                u = s*x
                b.relief([(u-.037,z),(u,z-length),(u+.019,z)],f*(.206 if x>.7 else .098),
                         .009,b.teal)
    for f in signs:
        b.relief([(-.052,2.44),(0,2.35),(.052,2.44),(0,2.53)],f*.235,.015,b.teal)
    box(0,0,.8,1.26,.14,1.6,b.black)
    b.disc(0,0,1.6,.645,.14,b.black,24)
    box(0,0,.038,1.28,.48,.076,oxide)


def preview():
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("Cellar")
    scene.world.color = (.055,.049,.058)
    bpy.ops.mesh.primitive_plane_add(size=80)
    bpy.context.object.data.materials.append(b.black)
    for p,power,size,color in [((3,4,7),1050,5,(1,.78,.59)),
                               ((-4,1,5),650,5,(.86,.91,1)),
                               ((0,-5,5),900,4,(1,.66,.42))]:
        bpy.ops.object.light_add(type='AREA',location=p)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power,size,color
        lamp.rotation_euler = (Vector((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(8,8,9.25))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((-1,-1,-1)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 7.55
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 1344,1152
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(b.OUT/"model-preview.png")
    bpy.ops.render.render(write_still=True)


def place(name,column,row):
    x,y = column*2.21,row*2.68
    b.export(name,((y-x)/sqrt(2),(y+x)/sqrt(2),0))


for col,state in enumerate(("closed","open","sealed")):
    door(state)
    place("door_"+state,col-1,-1)
for col,closed in enumerate((True,False)):
    hidden(closed)
    place("hidden_door_frame_"+("closed" if closed else "open"),col-1,1)
merrow()
place("merrow_door",1,1)
preview()
