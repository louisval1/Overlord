"""Run after furniture and floors with blender -b --factory-startup -P zone_walls.py."""
import sys
from pathlib import Path
from math import pi, cos, sin

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

import bpy
from mathutils import Vector

zones = b.ROOT / "assets/models/zones"
brick = [b.material("Cellar brick "+str(i),"843B35",shade=k)
         for i,k in enumerate((1,.71,.88,1.09))]
metal = b.material("Antique bronze","946B47")


def detail(zone):
    if zone == "dug":
        return
    b.panel(0,.098,1.46,.206,.34,.018,b.slate,.03)
    if zone == "table":
        b.panel(0,.109,1.46,.122,.16,.01,b.paper,.012)
        b.disc(0,.116,1.526,.019,.008,metal,6)
    elif zone == "bunks":
        b.panel(0,.11,1.48,.135,.125,.01,b.paper,.028)
        b.panel(0,.11,1.404,.072,.037,.01,b.paper)
        for x in (-.032,.032):
            b.disc(x,.117,1.48,.024,.006,b.black,5)
    elif zone == "kitchen":
        b.box(0,.105,1.55,.33,.03,.042,b.dark)
        for x in (-.06,.06):
            b.box(x,.111,1.46,.023,.011,.15,metal)
            b.box(x+.019,.111,1.39,.059,.011,.022,metal)
    elif zone == "cistern":
        b.relief([(-.06,1.425),(0,1.39),(.06,1.425),(0,1.56)],.112,.01,metal)
    else:
        b.disc(0,.111,1.46,.082,.012,metal,8)
        b.disc(0,.118,1.48,.025,.004,b.black,6)
        b.box(0,.118,1.441,.024,.004,.057,b.black)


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


def place(path,x,y,z=0,angle=0):
    bpy.ops.import_scene.gltf(filepath=str(path.with_suffix(".glb")))
    for obj in bpy.context.selected_objects:
        if obj.parent is None:
            obj.location = (x,y,z)
            obj.rotation_mode = 'XYZ'
            obj.rotation_euler.z = angle*pi/2


def preview(zone,props):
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
    bpy.ops.object.light_add(type='POINT',location=(1.5,1.25,2))
    light = bpy.context.object.data
    light.energy,light.color,light.shadow_soft_size = 48,(1,.42,.12),.22
    bpy.ops.object.camera_add(location=(7,7,6.15))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((-5,-5,-5)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 6.45
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 896
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(b.OUT/"model-preview.png")
    bpy.ops.render.render(write_still=True)


samples = {
    "kitchen":[("cellar_kitchen/hearth",2,.5,0),("cellar_kitchen/trestle_table",2,2.5,0),
               ("cellar_kitchen/bench",2,3.5,0),("cellar_kitchen/stool",.5,2.5,0)],
    "bunks":[("bone_bunks/bunk",.5,2,0),("bone_bunks/bunk_b",2.5,2,0)],
    "table":[("guildmasters_table/map_table",2,2.5,0),("guildmasters_table/chair",1.5,1.5,0)],
    "cistern":[("lamp_cistern/oil_tank",1,1,0),("lamp_cistern/oil_tank_small",3.5,1.5,0)],
    "hoard":[("fences_hoard/appraisal_cage",2,.5,0),("fences_hoard/crate_sacks",.5,2.5,0)],
    "dug":[]
}
for zone in samples:
    b.OUT = zones / zone
    b.OUT.mkdir(parents=True,exist_ok=True)
    span(zone)
    b.export("wall_straight",(0,0,0))
    for inner in (False,True):
        corner(zone,inner)
        b.export("wall_corner_inner" if inner else "wall_corner_outer",(0,0,0))

for zone,props in samples.items():
    b.OUT = zones / zone
    preview(zone,props)
