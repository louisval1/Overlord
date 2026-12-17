"""AR-101. blender -b --factory-startup -P style_d_floors.py
Use the original geometry from the pre-delivery git tree on every rebuild.
"""
import json
import os
import struct
import subprocess
import tempfile
import sys
from math import radians
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
MODELS = ROOT / "assets/models"
MAPS = ROOT / "assets/textures/style_d"
BASE = "2c0e0c6f02bcc589fa08d8b4b128929defaf53ca"
scene = bpy.context.scene


def unpack(data):
    end = 20 + struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:end]), data[end:]


def finish(path, original, texture, roughness, destination):
    # Keep the binary geometry chunk intact. No exporter-generated image blobs.
    doc, binary = unpack(path.read_bytes())
    assert not doc.get("images")
    doc["images"], doc["textures"] = [], []

    def link(file):
        uri = Path(os.path.relpath(file, destination.parent)).as_posix()
        index = len(doc["images"])
        doc["images"].append({"uri": uri})
        doc["textures"].append({"source": index})
        return {"index": index}

    for material in doc["materials"]:
        if "emissiveFactor" in material:
            continue
        pbr = material["pbrMetallicRoughness"]
        pbr.update(baseColorTexture=link(MAPS / (texture+"_albedo.png")),
                   metallicFactor=0, roughnessFactor=roughness)
        normal = MAPS / (texture+"_normal.png")
        if normal.exists():
            material["normalTexture"] = dict(link(normal), scale=.68)
    # Blender may suffix names when several source files share a scene.
    for kind in ("nodes", "meshes"):
        assert len(doc[kind]) == len(original[kind])
        for item in doc[kind]:
            matches = [v for v in original[kind] if item["name"].startswith(v["name"].split(".")[0])]
            item["name"] = matches[0]["name"]
    raw = json.dumps(doc, separators=(",", ":")).encode()
    raw += b" " * (-len(raw) % 4)
    path.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 20+len(raw)+len(binary),
                                 len(raw), b"JSON") + raw + binary)


def surface(path):
    group, name = path.parent.name, path.stem
    if name.startswith("wall"):
        return ("timber_b" if group == "crown_and_rat" else "brick_mortar_a"), .52
    if group == "hallway":
        if name.startswith(("banner", "rug")):
            return "cloth_b", .76
        if name in ("bench", "crate_stack", "guard_post"):
            return "timber_b", .49
        return ("rock_a" if name == "statue_niche" else "metal_a"), .4
    return {
        "packed_earth": ("rock_a", .63), "barge_plank": ("timber_a", .36),
        "herringbone_brick": ("brick_mortar_b", .35), "wet_slate": ("flagstone_b", .22),
        "crown_and_rat": ("timber_a", .38), "bone_cobble": ("rock_b", .34),
        "cistern": ("flagstone_b", .26), "flooded_trench": ("flagstone_b", .23),
    }.get(group, ("flagstone_a", .29))


def tint(mat, wall, prop):
    name = mat.name
    rgb = mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value[:3]
    if name.startswith("Foundation"):
        return (1, 1, 1, 1)
    if name.startswith(("Soot", "Mortar")):
        return (.145, .132, .14, 1)
    if name.startswith("Cellar brick"):
        return tuple(x*rgb[0]/.21 for x in (.92, .87, .91)) + (1,)
    if name.startswith("Fired clay"):
        return tuple(x*rgb[0]/.14 for x in (.96, .86, .81)) + (1,)
    if name.startswith("Flagstone"):
        return tuple(x*rgb[0]/.015 for x in (.66, .69, .76)) + (1,)
    if name.startswith("Shale"):
        return tuple(x*rgb[0]/.023 for x in (.59, .61, .65)) + (1,)
    if name.startswith("Seep"):
        return tuple(x*rgb[1]/.05 for x in (.36, .43, .48)) + (1,)
    scale = 10 if prop else 16 if wall else 23
    return tuple(min(1, x*scale) for x in rgb) + (1,)


def build(path, tmp):
    data = subprocess.check_output(["git", "show", BASE+":"+path.relative_to(ROOT).as_posix()], cwd=ROOT)
    original, _ = unpack(data)
    source = tmp / path.name
    source.write_bytes(data)
    bpy.ops.import_scene.gltf(filepath=str(source))
    texture, rough = surface(path)
    wall = path.stem.startswith("wall")
    prop = path.parent.name == "hallway"
    variant = {"b": 1, "c": 2}.get(path.stem[-1], 0)
    if path.parent.parent.name == "zones":
        variant = sorted(p.parent for p in paths if p.name=="floor_tile.glb").index(path.parent)
    for obj in bpy.context.selected_objects:
        if obj.name == "flame":
            continue
        mesh = obj.data
        colors = [tint(m, wall, prop) for m in mesh.materials]
        uv = mesh.uv_layers.new()
        paint = mesh.color_attributes.new(name="Wear", type="FLOAT_COLOR", domain="CORNER")
        for face in mesh.polygons:
            axis = max(range(3), key=lambda i: abs(face.normal[i]))
            for i in face.loop_indices:
                x, y, z = mesh.vertices[mesh.loops[i].vertex_index].co
                u, v = ((y, z), (x, z), (x, y))[axis]
                if texture.startswith("timber") and axis == 2:
                    u, v = v, -u
                uv.data[i].uv = ((u+.5+variant)/4, (v+.5+variant*2+variant//4)/4)
                color = colors[face.material_index]
                if wall:
                    shade = .48+.52*min(1, max(0, z*2))
                    color = tuple(x*shade for x in color[:3]) + (1,)
                paint.data[i].color = color
        if path.stem != "floor_ghost":
            mesh.materials.clear()
            mat = bpy.data.materials.new("Weathered "+path.parent.name)
            mat.diffuse_color = (1, 1, 1, 1)
            mat.use_backface_culling = False
            mesh.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=str(source), use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_normals=True)
    finish(source, original, texture, rough, path)
    doc, _ = unpack(source.read_bytes())
    for mesh in doc["meshes"]:
        p, = mesh["primitives"]
        if mesh["name"] != "flame":
            assert {"COLOR_0", "TEXCOORD_0"} <= p["attributes"].keys()
    assert doc["nodes"] == original["nodes"]
    assert [m["name"] for m in doc["meshes"]] == [m["name"] for m in original["meshes"]]
    assert all((path.parent/image["uri"]).is_file() for image in doc["images"])
    path.write_bytes(source.read_bytes())
    bpy.ops.object.delete()
    bpy.ops.outliner.orphans_purge(do_recursive=True)


paths = [p for folder in ("floors", "zones", "hallway")
         for p in sorted((MODELS/folder).rglob("*.glb"))]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
if "--preview" not in sys.argv and "--uprights" not in sys.argv:
    with tempfile.TemporaryDirectory(dir=ROOT) as directory:
        for path in paths:
            build(path, Path(directory))


# Proof the shipped files, including external image resolution.
scene.render.engine = "CYCLES"
scene.cycles.samples = 5
scene.cycles.use_denoising = True
scene.render.resolution_percentage = 100
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.021,.017,.018,1)
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
bpy.ops.object.camera_add(location=(0,0,0), rotation=(radians(55),0,radians(45)))
cam = scene.camera = bpy.context.object
cam.data.type = "ORTHO"
basis = cam.rotation_euler.to_matrix()
cam.location = basis @ Vector((0,0,40))
ink = bpy.data.materials.new("Lettering")
ink.use_nodes = True
nodes = ink.node_tree.nodes
em = nodes.new("ShaderNodeEmission")
em.inputs[0].default_value = (.84,.57,.29,1)
ink.node_tree.links.new(em.outputs[0], nodes["Material Output"].inputs[0])


def sheet(folder, groups, cols):
    if "--uprights" in sys.argv and not any("wall" in title or folder.name=="hallway" for title,_ in groups):
        return
    rows = (len(groups)+cols-1)//cols
    width = cols*5
    height = rows*3.6
    cam.data.ortho_scale = max(width,height)
    pixels = 180 if len(groups)<=4 else 104
    scene.render.resolution_x = round(width*pixels)
    scene.render.resolution_y = round(height*pixels)
    for n,(title,files) in enumerate(groups):
        x = (n%cols+.5)*5-width/2
        y = height/2-(n//cols+.5)*3.6
        center = basis @ Vector((x,y+.19,0))
        pieces = []
        for i,path in enumerate(files):
            bpy.ops.import_scene.gltf(filepath=str(path))
            for obj in bpy.context.selected_objects:
                if not obj.parent and (path.stem.startswith("wall") or folder.name=="hallway"):
                    obj.rotation_mode = "XYZ"
                    obj.rotation_euler.z -= radians(90)
                if len(files)==9:
                    obj.location += Vector((i%3-1,i//3-1,0))
                pieces.append(obj)
        bpy.context.view_layer.update()
        points = [basis.transposed() @ (o.matrix_world @ Vector(p)) for o in pieces for p in o.bound_box]
        lo,hi = [Vector([fn(v[k] for v in points) for k in range(3)]) for fn in (min,max)]
        scale = min(4.42/(hi.x-lo.x),2.82/(hi.y-lo.y))
        for obj in pieces:
            if not obj.parent:
                obj.scale *= scale
                obj.location = center + (obj.location-basis @ ((hi+lo)/2))*scale
        if folder.name=="hallway" or "wall" in title:
            bpy.ops.object.light_add(type="AREA",location=center+Vector((2,-1,1.6)))
            key = bpy.context.object
            key.rotation_euler = (center-key.location).to_track_quat("-Z","Y").to_euler()
            key.data.energy, key.data.size, key.data.color = 205, 2.8, (1,.82,.65)
        bpy.ops.object.text_add(location=basis @ Vector((x,y-1.46,6)), rotation=cam.rotation_euler)
        label = bpy.context.object.data
        label.body = title.replace("_"," ").upper()
        label.align_x = "CENTER"
        label.size = .19
        label.space_character = 1.13
        label.materials.append(ink)
        bpy.ops.object.light_add(type="POINT",location=center+Vector((-1.46,1.27,.93)))
        light = bpy.context.object.data
        light.energy, light.shadow_soft_size, light.color = 39,.14,(1,.39,.09)
    for pos,power,size,color in [((-3,-4,7),850,5,(1,.86,.74)),((4,2,6),480,5,(.82,.85,1))]:
        k = max(cols,rows)*.8
        bpy.ops.object.light_add(type="AREA",location=Vector(pos)*k)
        lamp = bpy.context.object
        lamp.rotation_euler = (-lamp.location).to_track_quat("-Z","Y").to_euler()
        lamp.data.energy,lamp.data.size,lamp.data.color = power*k*k,size*k,color
    scene.render.filepath = str(folder/"model-preview.png")
    bpy.ops.render.render(write_still=True)
    for obj in list(scene.objects):
        if obj != cam:
            bpy.data.objects.remove(obj,do_unlink=True)


for root in ("floors","zones","hallway"):
    folder = MODELS/root
    overview = []
    for sub in sorted({p.parent for p in paths if folder in p.parents}):
        files = [p for p in paths if p.parent==sub]
        if root=="floors" and sub!=folder:
            groups = [(sub.name+"   /   A   B   C",[files[i] for i in (0,1,2,1,2,0,2,0,1)])]
        else:
            groups = [(p.stem if sub==folder else sub.name+"   /   "+p.stem,[p]) for p in files]
        if sub!=folder:
            sheet(sub,groups,min(2,len(groups)))
        overview.extend(groups if root!="zones" else groups[:1])
    sheet(folder,overview,4)
