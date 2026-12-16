"""Blender 5.3 -b --factory-startup -P interrogation_chair.py"""
import sys
from math import pi, sin, cos
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

b.OUT = b.ROOT / "assets/models/rooms/holding_cells"
box = b.box
iron = b.material("Forged iron", "505058")
wear = b.material("Burnished edges", "87817A")
hide = b.material("Oxblood leather", "76332B")
grain = b.material("Split oak", "66412F")
glow = b.material("Candle gold", "E0A84A", 1.6)

# Seat and rails. Local +Y is the front.
for i, wood in enumerate((grain, b.oak, grain, b.oak)):
    box(0, (i-1.5)*.162, .47, .60, .156, .08, wood, .012)
for s in (-1, 1):
    x = s*.345
    box(0, s*.285, .39, .61, .075, .10, b.dark)
    box(x, 0, .425, .11, .60, .15, grain)
    box(x, 0, .18, .065, .55, .065, b.dark)
    for y, h in ((-.29, 1.38), (.29, .705)):
        box(x, y, h/2, .115, .115, h-.02, b.dark, .012)
        box(x, y, .05, .128, .128, .10, iron, .014)
        box(x, y, h-.035, .127, .127, .08, iron, .012)
        b.disc(x, y+.06, h-.04, .022, .024, wear, 6)
    b.taper(x, -.29, 1.383, .09, .055, iron, .008, 4)
    box(x, .045, .75, .18, .736, .10, b.oak, .032)
    # A continuous faceted leather arch, extruded along the arm.
    arc = [i*pi/8 for i in range(9)]
    outline = [(r*cos(a), r*sin(a)) for r, angles in
               ((.096, arc), (.067, reversed(arc))) for a in angles]
    b.solid((x, .226, .797), outline, .11, hide, Matrix.Rotation(pi/2, 3, 'X'))
    box(x, .226, .75, .194, .11, .106, hide, .009)
    b.rod((s*.438, .226, .75), (s*.451, .226, .75), .027, wear, 6)

# Uneven crown and split in the centre stave.
for s in (-1, 1):
    b.panel(s*.199, -.29, .943, .189, .902+s*.019, .085, grain, .034)
    box(0, -.345, .624 if s < 0 else 1.263, .69, .061, .083, b.dark)
b.solid((0, -.29, 0), [(-.099,.49), (.099,.49), (.099,1.452),
        (.032,1.5), (.015,1.402), (.01,1.516), (-.099,1.467)],
        .092, b.oak, Matrix.Rotation(pi/2, 3, 'X'))
for s in (-1, 1):
    y = -.29+s*.068
    box(0, y, 1.032, .836, .036, .14, hide, .012)
    box(s*.406, -.29, 1.032, .03, .148, .136, hide)
    for x in (-.347, .347):
        b.disc(x, y+s*.018, 1.032, .025, .015, wear, 6)
    b.panel(0, y+s*.022, 1.032, .192, .18, .036, iron, .033)
    b.panel(0, y+s*.043, 1.032, .137, .125, .012, b.black, .019)
    b.disc(0, y+s*.052, 1.032, .055, .014, glow, 4)

chair = b.export("interrogation_chair", (0, 0, 0))
scene = b.scene
scene.world = bpy.data.worlds.new("Undercroft")
scene.world.color = (.035, .031, .04)
target = Vector((0, 0, .72))
for pos, power, color in [((2, 3, 4), 345, (1,.8,.62)), ((-2,-2,3), 280, (.82,.86,1))]:
    bpy.ops.object.light_add(type='AREA', location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power, 3, color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target+Vector((4,4,4)))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((-4,-4,-4)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 4.2
for i in range(4):
    obj = chair if not i else chair.copy()
    if i:
        scene.collection.objects.link(obj)
    obj.rotation_euler.z = i*pi/2
    obj.location = scene.camera.rotation_euler.to_matrix() @ Vector(
        ((i%2-.5)*1.85, (.5-i//2)*2, 0))
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 768
scene.render.resolution_percentage = 100
scene.render.filepath = str(b.OUT/"interrogation_chair-preview.png")
bpy.ops.render.render(write_still=True)
