"""blender -b --factory-startup --python-exit-code 1 -P intruder_burglar.py"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from crew_rig import build_rig, animate, CLIPS, SIDES

OUT = Path(__file__).resolve().parents[3] / 'assets/models/intruders'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
verts, faces, colors, groups = [], [], [], {}
palette = dict(wool='242129', hood='2A2F36', seam='47434A', pants='39383A',
               leather='50342B', boot='342627', brass='956B50', sack='744934',
               cord='D3B489', iron='657079', edge='94938A', slate='2A2F36',
               red='8A3B2E', fold='612924', shadow='1A1A1F', eyes='F0A07F')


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
    for i in range(3):
        bar((s*.35,.09+i*.009,.665-i*.022),
            (s*.35,.098+i*.009,.645-i*.022),.102,'cord' if i!=1 else 'sack',8)
    joint = 'hand'+side
    bar((s*.35,.112,.625),(s*.35,.164,.507),.093,'boot',8,.079)
    bar((s*.303,.16,.594),(s*.287,.203,.548),.042,'leather')
# Layered scarf and wind-swept end
joint = 'spine'
loft([(1.005,.185,.189,0,.106),(1.09,.342,.31,0,.064),
      (1.18,.294,.261,0,.04)],'fold',10)
loft([(1.078,.313,.288,0,.079),(1.131,.35,.304,0,.079),
      (1.205,.279,.257,0,.06)],'red',10)
loft([(.797,.04,.023,-.237,.234),(.92,.079,.032,-.155,.27),
      (1.14,.059,.029,-.122,.327)],'red',5)
joint = 'head'
loft([(1.129,.267,.263,0,.055),(1.305,.343,.333,0,.047),
      (1.49,.294,.281,0,.029),(1.595,.166,.175,.02,-.085),
      (1.704,.033,.037,.07,-.238)],'hood',12)
# Projecting peaked hood rim around a dark face
front = Matrix.Translation((0,.30,1.313)) @ Matrix.Rotation(-pi/2,4,'X')
loft([(-.089,.308,.22,0,0),(.092,.268,.204,0,0),(.115,.233,.178,0,0)],'seam',10,front)
loft([(.114,.235,.18,0,0),(.12,.209,.156,0,0)],'shadow',10,front)
for s in (-1,1):
    loft([(.12,.051,.018,s*.083,.015),(.126,.048,.015,s*.083,.015)],'eyes',6,front)
# Split mantle, with two uneven points below the belt
joint = 'spine'
for s in (-1,1):
    loft([(.39+s*.05,.042,.024,s*.24,-.32),(.57,.213,.057,s*.18,-.28),
          (.96,.215,.117,s*.145,-.181),(1.105,.16,.09,s*.12,-.124)],'hood',6)
loft([(.94,.465,.305,0,-.036),(1.06,.407,.285,0,0),
      (1.14,.27,.22,0,0)],'hood',10)
# Scarf knot and trailing ends
for s in (-1,1):
    loft([(.71+s*.08,.037,.02,.12+s*.15,-.356),(.92,.068,.034,.12+s*.08,-.31),
          (1.14,.054,.042,.12,-.239)],'red',5)

mesh = bpy.data.meshes.new('Rival Burglar')
mesh.from_pydata(verts,[],faces)
obj = bpy.data.objects.new('Rival Burglar',mesh)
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



rig = build_rig()
obj.parent = rig
obj.modifiers.new('Crew','ARMATURE').object = rig
for name, indices in groups.items():
    obj.vertex_groups.new(name=name).add(indices,1,'REPLACE')
animate(rig, obj)
def extra_clip(name, length):
    action = bpy.data.actions.new(name)
    rig.animation_data.action = action
    for frame in range(length+1):
        scene.frame_set(frame)
        phase = 2*pi*frame/length
        wave = sin(phase)
        bound = name == 'captured'

        def pose(key, x=0, z=0, height=0):
            p = rig.pose.bones[key]
            basis = p.bone.matrix_local.to_3x3()
            rot = Matrix.Rotation(radians(z),3,'Z') @ Matrix.Rotation(radians(x),3,'X')
            p.rotation_quaternion = (basis.transposed() @ rot @ basis).to_quaternion()
            p.location = basis.transposed() @ Vector((0,0,height))
            for prop in ('location','rotation_quaternion'):
                p.keyframe_insert(prop,frame=frame,group=key)

        pose('root')
        pose('hips')
        pose('spine', -14+wave if bound else -27, 0 if bound else 6*wave)
        pose('head', -19+2*wave if bound else 20, 0 if bound else -10*wave)
        pose('tool')
        for s, side in SIDES:
            step = s*wave
            lift = max(0,s*cos(phase))
            pose('thigh'+side, 12 if bound else 28+21*step+10*lift)
            pose('shin'+side, -96 if bound else -56-21*lift)
            pose('foot'+side, 0 if bound else 28-21*step+11*lift)
            pose('arm'+side, 28 if bound else 19-28*step, s*49 if bound else 0)
            pose('forearm'+side, 57 if bound else 54)
            pose('hand'+side)
        bpy.context.view_layer.update()
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        pose('root',height=-min(v.co.z for v in evaluated.data.vertices))
    rig.animation_data.action = None


CLIPS = dict(CLIPS, sneak=32, captured=48)
extra_clip('sneak',32)
extra_clip('captured',48)
export('rival_burglar',True)

# Four quarter turns, shared floor and lighting. Preview geometry stays out of GLBs.
obj.hide_render = True
for i in range(4):
    rig.animation_data.action = bpy.data.actions[['idle','sneak','idle','captured'][i]]
    scene.frame_set(7)
    posed = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    view = bpy.data.objects.new('Turn',bpy.data.meshes.new_from_object(posed))
    scene.collection.objects.link(view)
    view.location.x = (i-1.5)*1.29
    view.rotation_euler.z = radians([45,135,225,315][i])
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
