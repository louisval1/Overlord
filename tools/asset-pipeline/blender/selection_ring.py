"""Run with blender -b --factory-startup -P selection_ring.py."""
from math import cos, sin, tau, radians
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/ui/command"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'

# Counterclockwise quads face +Z in Blender and +Y after export.
segments = 96
angles = [tau * i / segments for i in range(segments)]
verts = [(r*cos(a), r*sin(a), 0) for a in angles for r in (.5, .42)]
faces = [(i-2, i, i+1, i-1) for i in range(2, len(verts), 2)]
faces.append((len(verts)-2, 0, 1, len(verts)-1))
mesh = bpy.data.meshes.new("SelectionRing")
mesh.from_pydata(verts, [], faces)
ring = bpy.data.objects.new(mesh.name, mesh)
scene.collection.objects.link(ring)
ring.select_set(True)
bpy.context.view_layer.objects.active = ring

# Unlit so the team tint stays readable in shadow.
bone = tuple(((c/255 + .055)/1.055)**2.4 for c in (232, 224, 204)) + (1,)
mat = bpy.data.materials.new("Bone chalk")
mat.use_nodes = True
tree = mat.node_tree
background = tree.nodes.new("ShaderNodeBackground")
background.inputs[0].default_value = bone
tree.links.new(background.outputs[0], tree.nodes["Material Output"].inputs[0])
mesh.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=str(OUT / "selection_ring.glb"), use_selection=True,
                          export_yup=True, export_format='GLB', export_texcoords=False)

scene.world = bpy.data.worlds.new("Slate")
scene.world.color = (.023, .028, .037)
scene.view_settings.view_transform = 'Standard'
bpy.ops.object.camera_add(location=(0, -2, 2), rotation=(radians(45), 0, 0))
scene.camera = bpy.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 1.2
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = False
scene.render.resolution_x = 768
scene.render.resolution_y = 576
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / "model-preview.png")
bpy.ops.render.render(write_still=True)

