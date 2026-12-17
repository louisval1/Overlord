"""AR-121. blender -b -t 4 --factory-startup -P s2_floors.py
Pass -- --revision to rebuild walkable surfaces only. Use -- --preview to render sheets only, -- --preview --patch for the temp-dir zoom proof.
Use the original geometry from the pre-delivery git tree on every rebuild.
"""
import json
import zlib
from functools import lru_cache
import os
import struct
import subprocess
import tempfile
import sys
from math import radians
from pathlib import Path

import numpy as np
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
MODELS = ROOT / "assets/models"
MAPS = ROOT / "assets/textures/s2"
BASE = "2c0e0c6f02bcc589fa08d8b4b128929defaf53ca"
scene = bpy.context.scene


def unpack(data):
    end = 20 + struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:end]), data[end:]


REFERENCE = "49b1abf55f75433e14994e677843f8f5af2f98b2"


@lru_cache(None)
def swatch(key, polished=False, slate=False):
    # Lift luminance before multiplying by room colours. glTF vertex colours
    # are normalised integers, so brightening them after tinting clips hues.
    im=bpy.data.images.load(str(MAPS/(key+"_albedo.png")))
    pixels=np.empty(1024*1024*4,dtype=np.float32)
    im.pixels.foreach_get(pixels)
    bpy.data.images.remove(im)
    grey=pixels.reshape(1024,1024,4)[:,:,:3] @ np.array([.4,.5,.1])
    value=np.clip(.55*(grey/grey.mean())**.85,.04,1)
    if polished:
        # Broken, grazing strokes carried across the stone, never a point bloom.
        y,x=np.mgrid[0:1024,0:1024]/1024
        phase=2*np.pi*(2*y-x+.035*np.sin(2*np.pi*(3*x+y)))
        sweep=np.maximum(0,np.cos(phase))**8
        wear=np.clip((grey/grey.mean()-.8)*2,0,1)
        value=np.clip(.50*(grey/grey.mean())**1.45 + .16*sweep*wear,.025,1)
    if slate:
        # Store the slate colour in the atlas. Leave headroom for lit lips.
        value = (.25+1.5*value)[:,:,None] * [.051,.052,.108]
    return paint_png(value)


def paint_png(value):
    # Preserve compact greyscale for the non-floor assets.
    def chunk(tag, data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
    pixels=(np.round(value[::-1]**(1/2.2)*63)*4).astype("uint8")
    kind=2 if pixels.ndim==3 else 0
    rows=np.pad(pixels.reshape(1024,-1),((0,0),(1,0))).tobytes()
    return (b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",1024,1024,8,kind,0,0,0))
            +chunk(b"sRGB",bytes(1))+chunk(b"IDAT",zlib.compress(rows))+chunk(b"IEND",b""))


def make_atlas(tmp):
    # Neutral painted swatches tinted per component. Bottom left for wood,
    # bottom right for cloth, top left for metal, top right for stone.
    canvas = np.ones((1024, 1024, 4), dtype=np.float32)
    for i, key in enumerate(("timber_a", "cloth_a", "metal_a", "brick_mortar_a")):
        im = bpy.data.images.load(str(MAPS / (key+"_albedo.png")))
        im.scale(512, 512)
        pixels = np.empty(512*512*4, dtype=np.float32)
        im.pixels.foreach_get(pixels)
        grey = pixels.reshape(512,512,4)[:,:,:3] @ np.array([.4,.5,.1])
        x, y = i%2*512, i//2*512
        tone = np.clip(.57*(grey/grey.mean())**.68, .14, 1)
        canvas[y:y+512,x:x+512,:3] = tone[:,:,None]
        bpy.data.images.remove(im)
    canvas[960:,960:,:3] = 1
    mask = np.zeros((32,32,4), dtype=np.float32)
    mask[:,:,3] = 1
    mask[30:,30:,:3] = 1
    def png(array):
        n = len(array)
        im = bpy.data.images.new("paint", n, n, alpha=False)
        im.pixels.foreach_set(array.ravel())
        im.filepath_raw = str(tmp/"paint.png")
        im.file_format = "PNG"
        im.save()
        bpy.data.images.remove(im)
        return (tmp/"paint.png").read_bytes()
    return paint_png(canvas[:,:,0]), png(mask)


def finish(path, original, texture, roughness, destination):
    doc, binary = unpack(path.read_bytes())
    blob = bytearray(binary[8:])
    doc["images"], doc["textures"] = [], []

    def link(file):
        index = len(doc["images"])
        if isinstance(file, bytes):
            image = dict(bufferView=len(doc["bufferViews"]), mimeType="image/png")
            doc["bufferViews"].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(file)))
            blob.extend(file)
            blob.extend(bytes(-len(blob)%4))
        else:
            image = dict(uri=Path(os.path.relpath(file, destination.parent)).as_posix())
        doc["images"].append(image)
        doc["textures"].append({"source": index})
        return {"index": index}

    mat, = doc["materials"]
    pbr = mat["pbrMetallicRoughness"]
    pbr.update(baseColorTexture=link(swatch(texture, is_floor(destination), MODELS/'floors' in destination.parents) if texture else atlas[0]),
               metallicFactor=0, roughnessFactor=roughness)
    if destination.stem != "floor_ghost":
        pbr.pop("baseColorFactor", None)
    if texture and (MAPS/(texture+"_normal.png")).exists():
        mat["normalTexture"] = dict(link(MAPS/(texture+"_normal.png")), scale=.42)
    if any(node["name"]=="flame" for node in original["nodes"]):
        mat.update(emissiveTexture=link(atlas[1]), emissiveFactor=[1,.36,.035],
                   extensions={"KHR_materials_emissive_strength":{"emissiveStrength":10}})
        doc.setdefault("extensionsUsed", []).append("KHR_materials_emissive_strength")
    for kind in ("nodes","meshes"):
        for item, old in zip(doc[kind],original[kind],strict=True):
            assert item["name"].split(".")[0]==old["name"].split(".")[0]
            item["name"]=old["name"]
    doc["buffers"][0]["byteLength"]=len(blob)
    raw=json.dumps(doc,separators=(",",":")).encode()
    raw+=b" "*(-len(raw)%4)
    path.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(raw)+len(blob),len(raw),b"JSON")
                     +raw+struct.pack("<I4s",len(blob),b"BIN\0")+blob)


def verify(path, data):
    old,_ = unpack(subprocess.check_output(["git","show",REFERENCE+":"+path.relative_to(ROOT).as_posix()],cwd=ROOT))
    doc, binary = unpack(data)
    assert doc["nodes"]==old["nodes"], path
    def geometry(d):
        for mesh in d["meshes"]:
            p, = mesh["primitives"]
            a = d["accessors"][p["attributes"]["POSITION"]]
            yield mesh["name"], a["min"], a["max"], d["accessors"][p["indices"]]["count"]
    assert list(geometry(doc))==list(geometry(old)), path
    assert sum(item[-1] for item in geometry(doc)) < 6000, path
    mat, = doc["materials"]
    assert mat.get("alphaMode")==old["materials"][-1].get("alphaMode")
    pbr=mat["pbrMetallicRoughness"]
    assert pbr["metallicFactor"]==0 and 0<pbr["roughnessFactor"]<1
    for i,im in enumerate(doc["images"]):
        if "uri" in im:
            png=(path.parent/im["uri"]).read_bytes()
        else:
            v=doc["bufferViews"][im["bufferView"]]
            png=binary[8+v["byteOffset"]:]
        n=32 if mat.get("emissiveTexture",{}).get("index")==i else 1024
        assert struct.unpack_from(">II",png,16)==(n,n), path


PALETTE = {
    "Gold fleck":"ffad38","Chaff":"e5a768","Seep":"4d6279",
    "Soot":"38263d","Mortar":"46394e","Heartwood":"975138","Oak":"eb9956",
    "Sepia":"c37d34","Antique bronze":"f79429","Hewn slate":"a094aa",
    "Wet slate":"5c526c","Burnished iron":"79728b","Fired brick":"c52c22",
    "Madder wool":"c42024","Madder folds":"881537","Brick":"b52030",
    "Vellum":"ffdd86","Worn limestone":"ebc798","Candle gold":"ffad29",
    "Gold leaf":"ffbe40","Char":"543445","Verdigris":"69d7bb","Timber dust":"e8a766",
    "Nail":"614653","Lime inclusions":"f9ce8c","Barge timber":"c17742",
}
ZONES = dict(bunks="432835",cistern="193943",dug="302945",flooded_trench="1d3051",
             hoard="45331f",holding_cells="2d3241",kennel="3d3029",kitchen="492625",
             ossuary_niche="383341",table="402447",crown_and_rat="492d20")


def is_floor(path):
    return path.stem.startswith(("floor_tile","rug_runner"))


def floor_color(group,key,normal):
    if group=="hallway":
        return {"Madder wool":"64253a","Madder folds":"241833","Brick":"392042",
                "Sepia":"91512c","Fired brick":"592535","Vellum":"ad7034"}[key]
    if key=="Mortar":
        return "171323"
    if key=="Soot":
        return "141122" if normal.z<.85 else "433b59"
    if key.startswith("Flagstone"):
        return ZONES.get(group,"302945")
    if key=="Shale":
        return {"bone_cobble":"383049","wet_slate":"21294b"}.get(group,"252038")
    return {"Barge oak":"462c26","Wet slate":"251c2c","Barge timber":"452a21",
            "Nail":"261b29","Seep":"293d58","Clay":"512f2a","Loam":"3a2928",
            "Glaze":"514359","Fired clay":"4b272b","Lime inclusions":"82654f",
            "Chaff":"795337","Gold fleck":"af722f","Gold leaf":"aa6a28",
            "Verdigris":"38716c","Sepia":"654330","Char":"231627",
            "Vellum":"866d5d","Timber dust":"865437"}[key]


MEAN = dict(flagstone_a="63587b",flagstone_b="63587b",rock_a="493e54",rock_b="493e54",
            timber_a="a56736",timber_b="a56736",brick_mortar_a="90696c",brick_mortar_b="90696c")


def linear(hexcode):
    return np.array([(int(hexcode[i:i+2],16)/255)**2.2 for i in (0,2,4)])


def surface(path):
    group=path.parent.name
    if group=="hallway":
        return None, .68 if path.stem.startswith(("banner","rug")) else .39
    if path.stem.startswith("wall"):
        return ("timber_b" if group=="crown_and_rat" else "brick_mortar_a"), .54
    return {"packed_earth":("flagstone_b",.71),"barge_plank":("timber_a",.39),
            "herringbone_brick":("brick_mortar_b",.42),"wet_slate":("flagstone_b",.19),
            "crown_and_rat":("timber_a",.41),"bone_cobble":("flagstone_a",.39),
            "cistern":("flagstone_b",.25),"flooded_trench":("flagstone_b",.22)
            }.get(group,("flagstone_a",.27))


def build(path,tmp):
    data=subprocess.check_output(["git","show",BASE+":"+path.relative_to(ROOT).as_posix()],cwd=ROOT)
    original,_=unpack(data)
    source=tmp/path.name
    source.write_bytes(data)
    bpy.ops.import_scene.gltf(filepath=str(source))
    texture,rough=surface(path)
    if is_floor(path) and texture in ("flagstone_a","flagstone_b") and path.parent.name!="packed_earth":
        rough=min(rough,.245)
    group=path.parent.name
    wall=path.stem.startswith("wall")
    variant={"b":1,"c":2}.get(path.stem[-1],0)
    mat=bpy.data.materials.new("S2 "+group)
    mat.use_backface_culling=False
    for obj in bpy.context.selected_objects:
        mesh=obj.data
        uv=mesh.uv_layers.new()
        paint=mesh.color_attributes.new(name="Wear",type="FLOAT_COLOR",domain="CORNER")
        for face in mesh.polygons:
            name=mesh.materials[face.material_index].name
            key=name.split(".")[0]
            axis=max(range(3),key=lambda i:abs(face.normal[i]))
            color=PALETTE.get(key)
            if is_floor(path):
                color=floor_color(group,key,face.normal)
            elif key.startswith("Cellar"):
                color="ad8987"
            elif key.startswith("Salvage"):
                color="bd7540"
            elif key=="Foundation":
                color=MEAN[texture]
            assert color, name
            tint=linear(color)/(.55 if texture else .74)
            if MODELS/'floors' in path.parents and is_floor(path):
                # Keep seams, mineral flecks and subtle surface-specific hues.
                tint = {"Mortar":(.21,.17,.26), "Char":(.27,.21,.29),
                        "Soot":(1.4,1.4,1.45) if face.normal.z>.85 else (.32,.31,.4),
                        "Gold fleck":(3.8,1.9,.23), "Gold leaf":(3.8,1.9,.23),
                        "Seep":(.52,1.05,1.2)}.get(key, np.clip(
                            linear(color)/linear("302945"),.62,1.25)*.36+.64)
                tint = np.array(tint)
            if name[-1].isdigit():
                tint*= (.97,1.07,.91,1.03,1.11,.89)[int(name[-1])%6]
            for i in face.loop_indices:
                x,y,z=mesh.vertices[mesh.loops[i].vertex_index].co
                u,v=((y,z),(x,z),(x,y))[axis]
                if not texture:
                    slot=0 if key in ("Oak","Heartwood","Sepia") else 1 if key.startswith(("Madder","Brick","Vellum")) else 3 if "slate" in key or key=="Worn limestone" else 2
                    coords=((slot%2+.41+u*.32)*.5,(slot//2+.11+v*.32)*.5)
                    if obj.name=="flame":
                        coords=(.969,.969)
                    else:
                        coords=tuple(min(.86,max(.01,c)) for c in coords)
                elif texture.startswith("flagstone") and group not in ("wet_slate","packed_earth","bone_cobble","chequer_tile"):
                    for _ in range(variant):
                        u,v=-v,u
                    coords=(u+.375,v+.625)
                else:
                    if wall:
                        coords=(.45+.32*u,.47+.32*v)
                    elif texture.startswith("timber"):
                        coords=(.22+u*.34+variant*.13,.51+v*.145)
                    elif group=="herringbone_brick":
                        coords=(.23+u*.19+variant*.04,.53+v*.10)
                    else:
                        coords=(.62+.42*u,.38+.42*v)
                        if variant:
                            coords=(coords[0]-.5,coords[1]+.5*(variant-1))
                uv.data[i].uv=coords
                shade=.53+.47*min(1,max(0,z*2)) if wall or not texture else 1
                if is_floor(path) and key=="Soot" and face.normal.z>.85:
                    # Narrow lit lip opposite a shaded bevel.
                    shade=.72+.48*np.tanh(9*(face.normal.x-face.normal.y))
                paint.data[i].color=(*tint*shade,1)
        if path.stem!="floor_ghost":
            mesh.materials.clear()
            mesh.materials.append(mat)

    bpy.ops.export_scene.gltf(filepath=str(source), use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_normals=True)
    finish(source, original, texture, rough, path)
    doc, _ = unpack(source.read_bytes())
    for mesh in doc["meshes"]:
        p, = mesh["primitives"]
        assert {"COLOR_0", "TEXCOORD_0"} <= p["attributes"].keys()
    assert doc["nodes"] == original["nodes"]
    assert [m["name"] for m in doc["meshes"]] == [m["name"] for m in original["meshes"]]
    assert all((path.parent/image["uri"]).is_file() for image in doc["images"] if "uri" in image)
    verify(path, source.read_bytes())
    path.write_bytes(source.read_bytes())
    bpy.ops.object.delete()
    bpy.ops.outliner.orphans_purge(do_recursive=True)


paths = [p for folder in ("floors", "zones", "hallway")
         for p in sorted((MODELS/folder).rglob("*.glb"))]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
if "--preview" not in sys.argv:
    with tempfile.TemporaryDirectory() as directory:
        if "--floors-only" in sys.argv:
            paths = [p for p in paths if MODELS/"floors" in p.parents]
        else:
            atlas = make_atlas(Path(directory))
        for path in paths:
            if "--revision" in sys.argv and not is_floor(path):
                continue
            if "--hallway" not in sys.argv or path.parent.name=="hallway":
                build(path, Path(directory))


if "--export-only" in sys.argv:
    sys.exit(0)

# Proof the shipped files, including external image resolution.
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 3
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
    rows = (len(groups)+cols-1)//cols
    width = cols*5
    height = rows*3.6
    cam.data.ortho_scale = max(width,height)
    pixels = min(148,960/width)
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
            key.data.energy, key.data.size, key.data.color = 78, 2.8, (1,.82,.65)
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


if "--patch" in sys.argv:
    # AR-120 stone proxy, deliberately lit identically to the walkable surface.
    rock=bpy.data.materials.new("Rock sample")
    rock.use_nodes=True
    nodes=rock.node_tree.nodes
    tex=nodes.new("ShaderNodeTexImage")
    tex.image=bpy.data.images.load(str(MAPS/"rock_a_albedo.png"))
    rock.node_tree.links.new(tex.outputs[0],nodes["Principled BSDF"].inputs[0])
    for j in range(-1,7):
        for i in range(-1,10):
            loc=Vector((i-3.5,j-2.5,0))
            if (0<=i<6 and 0<=j<6) or (i>=6 and j==3):
                variant="abc"[(i*7+j*5+i*j*j)%3]
                path=MODELS/"floors/dug_flagstone"/("floor_tile_"+variant+".glb")
                bpy.ops.import_scene.gltf(filepath=str(path))
                bpy.context.object.location+=loc
            else:
                bpy.ops.mesh.primitive_cube_add(size=1,location=loc+Vector((0,0,-.32)))
                obj=bpy.context.object
                obj.data.materials.append(rock)
                bevel=obj.modifiers.new("Lip","BEVEL")
                bevel.width=.025
    bpy.ops.object.light_add(type="SUN",rotation=(.4,-.3,-.5))
    bpy.context.object.data.energy=2.45
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.17,.17,.17,1)
    for x,y in ([] if "--unlit" in sys.argv else [(-2,2),(2,1),(4,1.5)]):
        bpy.ops.object.light_add(type="POINT",location=(x,y,.85))
        lamp=bpy.context.object.data
        lamp.energy,lamp.color,lamp.shadow_soft_size=46,(1,.27,.035),.09
    cam.data.ortho_scale=15.5
    scene.render.resolution_x,scene.render.resolution_y=896,552
    scene.render.filepath=str(Path(tempfile.gettempdir())/"AR121-s2-patch.png")
    bpy.ops.render.render(write_still=True)
    sys.exit(0)


for root in ("floors","zones","hallway"):
    if "--hallway" in sys.argv and root!="hallway":
        continue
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
