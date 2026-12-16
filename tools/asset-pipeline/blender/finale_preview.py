"""Orthographic proof sheets, one mesh per cell, ordered left to right."""
import bpy
from mathutils import Vector
from math import radians, sin, tan


def sheet(path, cells, cols, pitch=2.45, layout=None):
    scene = bpy.context.scene
    rows = (len(cells)+cols-1)//cols
    angle = radians(29)
    for i, meshes in enumerate(cells):
        for mesh in meshes:
            obj = bpy.data.objects.new('Proof',mesh)
            scene.collection.objects.link(obj)
            if layout:
                x,y,z,turn = layout[i]
                obj.location = (x,y,z)
                obj.rotation_euler.z = radians(turn)
                continue
            obj.rotation_euler.z = radians(28)
            obj.location = (((cols-1)/2-i%cols)*pitch,
                            (i//cols-(rows-1)/2)*pitch/sin(angle),0)
    scene.world = bpy.data.worlds.new('Slate')
    scene.world.color = (.044,.049,.065)
    for direction, energy, color in [((-4,5,7),2.9,(1,.87,.72)),
                                     ((4,2,3),1.4,(.69,.81,1)),
                                     ((0,-4,5),3.3,(.82,.9,1))]:
        bpy.ops.object.light_add(type='SUN')
        lamp = bpy.context.object
        lamp.data.energy, lamp.data.color, lamp.data.angle = energy,color,.3
        lamp.rotation_euler = Vector(direction).to_track_quat('Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,15,.92+15*tan(angle)))
    cam = scene.camera = bpy.context.object
    cam.rotation_euler = (Vector((0,0,.92))-cam.location).to_track_quat('-Z','Y').to_euler()
    if layout:
        cam.location = (-5,10,9)
        cam.rotation_euler = (Vector((0,0,.88))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(rows,cols)*pitch
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 380*cols,380*rows
    if layout:
        cam.data.ortho_scale = 7.45
        scene.render.resolution_x = scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj,do_unlink=True)

