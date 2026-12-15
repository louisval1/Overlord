"""AR-048 by default. Append -- legacy to rebuild AR-030 only. Run with Blender 5.3 -b --factory-startup -P doors.py."""
import sys
from math import pi, sin, cos, sqrt
from pathlib import Path

import bpy
import bmesh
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


def preview(tiers=False):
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
        if tiers:
            lamp.location *= 1.8
            lamp.data.energy *= 4
            lamp.data.size *= 1.6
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
    if tiers:
        scene.camera.data.ortho_scale = 13.4
        scene.render.resolution_x,scene.render.resolution_y = 1440,1680
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(b.OUT/"model-preview.png")
    bpy.ops.render.render(write_still=True)


def place(name,column,row):
    x,y = column*2.21,row*2.68
    b.export(name,((y-x)/sqrt(2),(y+x)/sqrt(2),0))


def legacy():
    for col,state in enumerate(("closed","open","sealed")):
        door(state)
        place("door_"+state,col-1,-1)
    for col,closed in enumerate((True,False)):
        hidden(closed)
        place("hidden_door_frame_"+("closed" if closed else "open"),col-1,1)
    merrow()
    place("merrow_door",1,1)
    preview()


# AR-048. The left hinge is +X when seen from Blender +Y.
hemp = b.material("Frayed hemp", "B28C5D")
steel = b.material("Worn iron", "626262")
stone = b.material("Tintable stone", "999999")


def frame(tier):
    double = tier == "double"
    vault = tier == "vault"
    width = 2 if double else 1
    depth = .3 if vault else .2 if not double else .15
    trim = oxide if vault else wood if double else b.slate
    box(0,0,2.4,width,depth,.4,trim)
    box(0,0,2.51,width,depth+.032,.055,b.black)
    for x in ([-.95,0,.95] if double else [-.45,.45]):
        box(x,0,1.1,.1,depth,2.2,trim)
        for z in (.12,2.08):
            box(x,0,z,.1,depth+.04,.24,b.black)
        b.panel(x,0,2.35,.1,.29,depth+.052,b.black,.024)
        b.disc(x,0,2.36,.033,depth+.066,b.teal if vault else b.red,6)
    for x in ([-.5,.5] if double else [0]):
        b.panel(x,0,2.355,.58,.17,depth+.012,b.black,.06)
        for j in (-1,0,1):
            b.disc(x+j*.135,0,2.355,.049 if vault else .033,
                   depth+.026,b.teal if vault else bronze if double else b.red,6)


def timber(tier, state):
    secure = tier == "secure"
    broken = state == "broken"
    d = .126 if secure else .086
    for i in range(5):
        x = .315-i*.15
        if broken:
            # Long grain tears leave a hanging hinge stile and jagged crown.
            z = [.08,.52,1.51,1.89,2.04][i]
            b.relief([(x-.071,z+.12),(x-.028,z),(x+.012,z+.19),
                      (x+.052,z-.035),(x+.071,z+.06),(x+.071,2.18),
                      (x-.071,2.18)],0,d,(wood,b.dark,b.oak)[i%3])
        else:
            b.panel(x,0,1.1,.144,2.16,d,(wood,b.dark,b.oak)[i%3],.009)
        for f in signs:
            if not broken or i < 2:
                h = .71+i*.09
                b.relief([(x-.04,h),(x-.015,h+.08),(x-.02,h+.56)],
                         f*d/2,.003,wet)
    for z in ((1.99,) if broken else (.26,1.08,1.94)):
        w = .59 if broken else .77
        x = .39-w/2
        b.panel(x,0,z,w,.19 if secure else .109,d+.042,b.black,.035)
        for j in range(4 if secure else 2):
            u = .33-j*(w-.12)/(3 if secure else 1)
            b.disc(u,0,z,.042 if secure else .026,d+.062,b.red if secure else bronze,6)
    if secure:
        for x in ([.295] if broken else [-.265,.295]):
            b.panel(x,0,1.12 if broken else 1.1,.08,1.92 if broken else 2.14,.145,b.black,.02)
    else:
        for f in signs:
            for j in range(3):
                x = .19+j*.026
                b.rod((x,f*.044,1.85),(x+.052,f*.044,2.105),.016,hemp)
        if not broken:
            b.panel(-.295,0,1.08,.106,.29,.137,b.black,.03)
            b.disc(-.295,0,1.08,.045,.15,bronze,8)
    if broken:
        b.relief([(.155,1.07),(.385,1.21),(.385,1.4),(.155,1.23),
                  (.085,1.04),(.035,.77)],0,d+.04,b.black)
        b.disc(.3,0,1.25,.038,d+.063,b.red if secure else bronze,6)
    if state == "sealed":
        for f in signs:
            box(0,f*.137,1.31,1,.074,.194,b.edge,.014)
            for x in (-.31,.31):
                b.panel(x,f*.143,1.31,.119,.36,.102,b.black,.028)
                for z in (1.19,1.43):
                    b.disc(x,f*.194,z,.032,.018,b.red,6)
            b.panel(0,f*.18,1.31,.2,.197,.031,b.rust,.055)
            b.disc(0,f*.2,1.31,.059,.02,b.red,8)


def vault(broken):
    b.panel(0,0,1.1,.78,2.16,.244,b.black,.062)
    b.panel(0,0,1.1,.71,2.08,.27,oxide,.09)
    b.panel(0,0,1.1,.455,1.8,.284,b.slate,.085)
    for s in signs:
        for i in range(7):
            b.disc(s*.296,0,.25+i*.28,.036,.305,steel,6)
        for z in (.39,1.81):
            b.panel(s*.229,0,z,.32,.147,.303,b.edge,.032)
            b.disc(s*.18,0,z,.048,.322,b.teal,6)
    b.disc(0,0,1.1,.265,.304,b.black,12)
    b.disc(0,0,1.1,.224,.319,b.teal,12)
    b.disc(0,0,1.1,.17,.328,b.slate,12)
    for i in range(3):
        b.box(0,0,1.1,.44,.338,.034,steel,rot=b.Matrix.Rotation(i*pi/3,3,'Y'))
    b.disc(0,0,1.1,.085,.35,oxide,8)
    if broken:
        for z in (.42,1.75):
            b.rod((.31,0,z),(.46,.092,z+.06),.047,steel,6)


def tier_door(tier,state):
    if tier != "double":
        frame(tier)
    start = len(b.verts)
    if tier == "vault":
        vault(state == "broken")
    else:
        timber(tier,state)
    if state in ("open","broken"):
        for v in b.verts[start:]:
            if state == "broken" and tier == "vault":
                v.y -= .04*(2.18-v.z)
                v.z -= .02
            elif state == "broken":
                v.z -= (.39-v.x)*.28
            v.x,v.y = .21+v.y,.39-v.x
            if state == "broken":
                v.y += .14*(2.18-v.z) if tier == "vault" else .08
            if tier != "vault":
                v.x += .082 if tier == "secure" else .105
        if state == "open":
            for z in (.37,1.9):
                box(.38,0,z,.12,.092,.166,b.edge,.015)
        elif tier != "vault":
            box(.387,.055,2.06,.108,.19,.167,b.edge,.015)


    return start


def found():
    hidden(True)
    for f in signs:
        for x in (-.375,.375):
            box(x,f*.093,.86,.028,.012,1.72,b.black)
        for i in range(10):
            def point(j):
                return (.375*cos(j*pi/10),f*.094,1.71+.375*sin(j*pi/10))
            b.rod(point(i),point(i+1),.014,b.black,4)
        for i in range(3):
            x = -.24+i*.064
            b.relief([(x,1.22),(x+.034,1.27),(x+.093,1.53-i*.04)],
                     f*.098,.009,hemp)
        b.panel(-.253,f*.105,1.04,.142,.228,.04,b.black,.032)
        b.rod((-.253,f*.122,1.02),(-.133,f*.17,1.18),.026,bronze)
        b.disc(-.133,f*.17,1.18,.045,.058,b.teal,8)


def foundation():
    box(0,0,.075,1,.2,.15,stone,.022)
    for x in (-.415,.415):
        box(x,0,.325,.17,.18,.35,stone,.018)


def deliver(name,col,row,slab_start=None):
    # Preserve the grid pivot even for asymmetric, swung or detached leaves.
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(b.verts,[],b.faces)
    mats = list(dict.fromkeys(b.colors))
    for mat in mats:
        mesh.materials.append(mat)
    for poly,mat in zip(mesh.polygons,b.colors):
        poly.material_index = mats.index(mat)
    if name == "door_vault_broken":
        # Cut the slab and its trim together so the bent surfaces stay aligned.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        slab = set(list(bm.verts)[slab_start:])
        edges = [e for e in bm.edges if all(v in slab for v in e.verts)]
        faces = [f for f in bm.faces if all(v in slab for v in f.verts)]
        bmesh.ops.bisect_plane(bm, geom=list(slab)+edges+faces, plane_co=(0,0,.78),
                               plane_no=(0,0,1), dist=.00001)
        for v in bm.verts:
            if v.co.z < .78 and v in slab:
                v.co.x -= .22*(.78-v.co.z)
        bm.to_mesh(mesh)
        bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    print(name,len(mesh.loop_triangles),flush=True)
    assert len(mesh.loop_triangles) < 1800
    b.verts.clear()
    b.faces.clear()
    b.colors.clear()
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects.new(name,mesh)
    b.scene.collection.objects.link(obj)
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(b.OUT/(name+".glb")),use_selection=True,
                              export_yup=True,export_format='GLB',export_texcoords=False)
    x,y = col*2.53,row*5.22
    obj.location = ((y-x)/sqrt(2),(y+x)/sqrt(2),0)
    return obj


def tiers():
    for row,tier in enumerate(("secure","vault","double")):
        for col,state in enumerate(("closed","open","sealed","broken")):
            if tier == "vault" and state == "sealed":
                foundation()
                deliver("barrier_foundation_1m",col-1.5,row-1.5)
                continue
            start = tier_door(tier,state)
            prefix = "door_double_leaf_" if tier == "double" else "door_"+tier+"_"
            obj = deliver(prefix+state,col-1.5,row-1.5,start)
            if tier == "double":
                if col == 0:
                    frame("double")
                    shared = deliver("door_double_frame",-1.15,1.5)
                surround = shared.copy()
                b.scene.collection.objects.link(surround)
                surround.location = obj.location
                other = obj.copy()
                b.scene.collection.objects.link(other)
                obj.location.x += .5
                other.location.x -= .5
                other.scale.x = -1
    lintel()
    start = len(b.verts)
    timber("normal","broken")
    for v in b.verts[start:]:
        v.x,v.y = .425+v.y,.39-v.x
        v.z -= v.y*.29
        v.y += .14*(2.18-v.z)
    box(.425,0,2.178,.1,.1,.12,b.black)
    deliver("door_normal_broken",0,1.5)
    found()
    deliver("hidden_door_frame_found",1.15,1.5)
    preview(True)


if "legacy" in sys.argv:
    legacy()
else:
    tiers()
