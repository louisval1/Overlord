"""blender -b --factory-startup --python-exit-code 1 -P crew_runner.py"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from crew_rig import build_rig, animate, CLIPS, SIDES

OUT = Path(__file__).resolve().parents[3] / 'assets/models/crew'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
verts, faces, colors, groups = [], [], [], {}
palette = dict(wool='75665A', hood='897969', seam='AB9679', pants='39383A',
               leather='50342B', boot='342627', brass='AB7950', sack='A98359',
               cord='D3B489', iron='657079', edge='94938A', slate='2A2F36',
               teal='4F8A7B', fold='326257', shadow='1A1A1F', eyes='ECD6A8')


def loft(rows, mat, n=8, transform=Matrix.Identity(4)):
    """Closed elliptical sections (height, radii, centre x/y)."""
    start = len(verts)
    for k, (z, rx, ry, x, y) in enumerate(rows):
        for i in range(n):
            a = (i+.5)*2*pi/n
            verts.append(transform @ Vector((x+rx*cos(a), y+ry*sin(a), z)))
        if k:
            for i in range(n):
                a = start+(k-1)*n+i
                b = start+(k-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
    faces.extend([range(start+n-1,start-1,-1),range(len(verts)-n,len(verts))])
    colors.extend([mat]*(len(faces)-len(colors)))
    groups.setdefault(joint, []).extend(range(start,len(verts)))


def bar(a,b,r,mat,n=6,end=None):
    d = Vector(b)-Vector(a)
    m = Matrix.Translation(a) @ d.to_track_quat('Z','Y').to_matrix().to_4x4()
    loft([(0,r,r,0,0),(d.length,end or r,end or r,0,0)],mat,n,m)


joint = 'hips'
loft([(.49,.32,.235,0,0),(.55,.33,.24,0,0),(.79,.236,.19,0,0)],'wool',10)
loft([(.51,.33,.24,0,0),(.54,.335,.245,0,0)],'seam',10)
joint = 'spine'
loft([(.68,.26,.21,0,0),(.93,.326,.237,0,.024),(1.08,.29,.21,0,.04),
      (1.14,.18,.15,0,.04)],'wool',10)
loft([(.69,.273,.22,0,0),(.78,.272,.222,0,0)],'leather',10)
bar((0,.21,.736),(0,.237,.736),.062,'brass',4)
bar((0,.235,.736),(0,.24,.736),.034,'boot',4)
bar((-.22,.19,1.06),(-.05,.254,.938),.038,'leather',5)
bar((-.056,.254,.942),(.158,.177,.765),.038,'leather',5)
# Drawstring bag at the right hip
loft([(.49,.087,.085,.32,-.12),(.56,.153,.143,.35,-.13),
      (.72,.14,.13,.34,-.13),(.8,.059,.06,.31,-.11),(.87,.105,.087,.31,-.1)],'sack')
bar((.31,-.11,.775),(.31,-.11,.82),.083,'cord')
for s, side in SIDES:
    x = .137*s
    joint = 'thigh'+side
    bar((x,0,.6),(x,.026,.34),.127,'pants',8,.095)
    joint = 'shin'+side
    bar((x,.024,.4),(x,0,.09),.106,'boot',8,.09)
    bar((x,.02,.29),(x,.024,.35),.119,'leather',8)
    bar((x,.01,.205),(x,.012,.23),.104,'brass',8)
    joint = 'foot'+side
    loft([(0,.122,.18,x,.057),(.047,.126,.188,x,.057),(.126,.112,.16,x,.047),
          (.176,.093,.088,x,0)],'boot')
    joint = 'arm'+side
    bar((s*.258,.023,1.067),(s*.35,.04,.76),.139,'wool',8,.105)
    bar((s*.333,.034,.845),(s*.35,.04,.78),.121,'seam',8)
    joint = 'forearm'+side
    bar((s*.346,.035,.808),(s*.35,.12,.59),.09,'leather',8,.075)
    bar((s*.35,.09,.665),(s*.35,.107,.62),.089,'brass')
    joint = 'hand'+side
    bar((s*.35,.112,.625),(s*.35,.164,.507),.093,'boot',8,.079)
    bar((s*.303,.16,.594),(s*.287,.203,.548),.042,'leather')
# Layered scarf and wind-swept end
joint = 'spine'
loft([(1.005,.185,.189,0,.106),(1.09,.342,.31,0,.064),
      (1.18,.294,.261,0,.04)],'fold',10)
loft([(1.078,.313,.288,0,.079),(1.131,.35,.304,0,.079),
      (1.205,.279,.257,0,.06)],'teal',10)
loft([(.797,.04,.023,-.237,.234),(.92,.079,.032,-.155,.27),
      (1.14,.059,.029,-.122,.327)],'teal',5)
joint = 'head'
loft([(1.129,.267,.263,0,.055),(1.305,.343,.333,0,.047),
      (1.49,.294,.281,0,.029),(1.595,.166,.175,0,-.031),
      (1.618,.065,.075,0,-.097)],'hood',12)
# Projecting peaked hood rim around a dark face
front = Matrix.Translation((0,.30,1.313)) @ Matrix.Rotation(-pi/2,4,'X')
loft([(-.089,.308,.22,0,0),(.092,.268,.204,0,0),(.115,.233,.178,0,0)],'seam',10,front)
loft([(.114,.235,.18,0,0),(.12,.209,.156,0,0)],'shadow',10,front)
for s in (-1,1):
    loft([(.12,.021,.041,s*.083,.015),(.126,.019,.038,s*.083,.015)],'eyes',6,front)
# Back-mounted pick
joint = 'tool'
mount = Matrix.Translation((0,-.29,1)) @ Matrix.Rotation(radians(-57),4,'Y')
def pick(a,b,r,m,end=None):
    bar(mount @ Vector(a),mount @ Vector(b),r,m,6,end)


pick((-.52,0,0),(.49,0,0),.037,'leather')
pick((-.49,0,0),(-.33,0,0),.042,'sack')
pick((.42,0,-.075),(.42,0,.075),.079,'slate')
for s in (-1,1):
    pick((.42,0,s*.04),(.395,0,s*.176),.061,'iron',.044)
    pick((.395,0,s*.176),(.337,0,s*.29),.045,'edge',.005)

mesh = bpy.data.meshes.new('Runner')
mesh.from_pydata(verts,[],faces)
obj = bpy.data.objects.new('Runner',mesh)
scene.collection.objects.link(obj)
for name, rgb in palette.items():
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
    shader.inputs['Roughness'].default_value = .76
    mesh.materials.append(mat)
for poly, color in zip(mesh.polygons,colors):
    poly.material_index = list(palette).index(color)


def export(name, animated):
    path = OUT / (name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,
                              export_animations=animated,export_animation_mode='ACTIONS',
                              export_frame_range=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3 for p in data['meshes'][0]['primitives'])
    clips = {a['name']:data['accessors'][a['samplers'][0]['input']]['max'][0] for a in data.get('animations',[])}
    print(name,tris,clips,len(data.get('skins',[{'joints':[]}])[0]['joints']),flush=True)
    assert tris < 1800 and bool(data.get('skins')) == animated
    assert set(clips) == (set(CLIPS) if animated else set())
    assert all(abs(duration-CLIPS[k]/24)<.001 for k,duration in clips.items())


export('runner_mesh_only',False)
rig = build_rig()
obj.parent = rig
obj.modifiers.new('Crew','ARMATURE').object = rig
for name, indices in groups.items():
    obj.vertex_groups.new(name=name).add(indices,1,'REPLACE')
animate(rig, obj)
export('runner',True)

# Four quarter turns, shared floor and lighting. Preview geometry stays out of GLBs.
obj.hide_render = True
for i in range(4):
    view = bpy.data.objects.new('Turn',mesh)
    scene.collection.objects.link(view)
    view.location.x = (i-1.5)*1.29
    view.rotation_euler.z = radians(45+90*i)
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.data.materials.append(bpy.data.materials['shadow'])
scene.world = bpy.data.worlds.new('Vault')
scene.world.color = (.22,.21,.23)
for pos, power, tint in [((-3,4,5),500,(1,.78,.57)),((3,3,4),290,(.82,.89,1)),
                         ((0,-3,4),580,(1,.87,.69))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,4,tint
    lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,6,5))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.35
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1600,600
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)

