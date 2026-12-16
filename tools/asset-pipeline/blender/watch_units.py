"""blender -b --factory-startup --python-exit-code 1 -P watch_units.py"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from crew_rig import build_rig, SIDES

OUT = Path(__file__).resolve().parents[3] / 'assets/models/units/watch'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
verts, faces, colors, groups = [], [], [], {}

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



palette = dict(slate='2A2F36', soot='1A1A1F', steel='536272', rim='91A6B6',
               cold='CFE3F0', glow='CFE3F0', red='8A3B2E', gold='E0A84A',
               shadow='0B1019', cloth='374250')
materials = {}
for key, rgb in palette.items():
    mat = materials[key] = bpy.data.materials.new(key)
    mat.use_nodes = True
    shader = mat.node_tree.nodes['Principled BSDF']
    rgba = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
    shader.inputs['Base Color'].default_value = rgba
    if key == 'glow':
        shader.inputs['Emission Color'].default_value = rgba
        shader.inputs['Emission Strength'].default_value = 5

T = Matrix.Translation
def rot(angle, axis='X'):
    return Matrix.Rotation(radians(angle),4,axis)


def part(name, matrix):
    global joint, mount
    joint, mount = name, matrix
    frames[name] = matrix


def shell(color, *rows, n=8):
    loft([tuple(row)+(0,)*(5-len(row)) for row in rows],color,n,mount)


def rod(a,b,r,color,n=6,end=None):
    bar(mount @ Vector(a),mount @ Vector(b),r,color,n,end)


def sculpt(t):
    global verts, faces, groups, colors, frames, lantern_start, mount
    verts, faces, groups, colors, frames = [], [], {}, [], {}
    wave, beat = sin(2*pi*t), cos(2*pi*t)
    stride = beat*(1 if pose=='walk_a' else -1) if walking else 0
    hit = max(0,-cos(2*pi*t))**2 if pose=='strike' else 0
    tap = beat if search else 0
    low = pose in ('downed','carried')
    carried = pose=='carried'
    h = .05 if officer else 0
    root = rot(90 if low else 0)
    frames['root'] = Matrix.Identity(4)
    hip = root @ T((0,0,.16 if bound else .52 if search else .86-.055*stride**2))
    part('hips',hip)
    shell('slate',(-.18,.26,.19),(.14,.18,.14))
    shell('soot',(.065,.21,.16),(.15,.20,.155))
    shell('steel',(.08,.065,.02,0,.15),(.135,.065,.02,0,.15),n=4)
    lean = -43 if bound else -24 if carried else -17 if search else -11*hit
    chest = hip @ T((0,0,.12)) @ rot(lean+wave*.8)
    part('spine',chest)
    shell('slate',(0,.19,.14),(.32+h,.268,.187),(.45+h,.21,.145),(.49+h,.13,.12))
    shell('cloth',(.015,.115,.032,0,.126),(.34,.147,.038,0,.171),(.44,.14,.031,0,.137))
    # Sun disc and single angular key silhouette.
    rod((0,.189,.327),(0,.215,.327),.056,'rim',8)
    outline = [(-.016,.264),(-.016,.117),(.064,.117),(.064,.157),(.016,.157),(.016,.264)]
    start = len(verts)
    verts.extend(mount @ Vector((x,.158+z*.19,z)) for x,z in outline)
    faces.append(tuple(reversed(range(start,len(verts)))))
    colors.append('rim')
    groups[joint].extend(range(start,len(verts)))
    if officer:
        rod((-.156,.128,.36),(-.156,.17,.36),.033,'gold',4)
    neck = chest @ T((0,0,.46+h)) @ rot(12 if bound else 8 if search else 0) @ rot(6*wave,'Z')
    part('head',neck)
    shell('shadow',(-.035,.123,.126),(.105,.17,.174),(.29,.172,.17))
    shell('steel',(.015,.115,.14),(.12,.178,.199),(.174,.177,.195))
    for s,_ in SIDES:
        rod((s*.036,.165,.211),(s*.109,.14,.218),.012,'cold',4)
    rod((0,.19,.123),(0,.18,.26),.026,'rim',4)
    shell('slate',(.231,.251,.242),(.302,.181,.177),(.383,.127,.125),(.41,.054,.054),n=10)
    shell('cold',(.226,.251,.242),(.243,.25,.24),n=10)
    shell('steel',(.29,.194,.19),(.322,.174,.17),n=10)
    crest = .25 if officer else .138
    shell('red' if officer else 'cloth',(.395,.038,.04),(.41+crest*.68,.075,.121,0,-.038),
          (.41+crest,.048,.084,0,-.115),n=6)
    shell('red' if officer else 'cloth',(.362,.014,.018,0,-.207),
          (.41+crest*.64,.054,.061,0,-.168),(.41+crest*.96,.04,.058,0,-.131),n=5)

    for s,side in SIDES:
        thigh, shin, foot = 24*s*stride, -32*max(0,s*wave*(1 if pose=='walk_a' else -1)) if walking else 0, 0
        if bound:
            thigh, shin = 117,-52
        if search:
            thigh, shin, foot = (89,-86,0) if s==1 else (0,-90,-72)
        if low:
            thigh, shin, foot = (23,-65,-46) if carried else (0,0,-26)
        leg = hip @ T((s*.121,0,0)) @ rot(thigh)
        part('thigh'+side,leg)
        shell('cloth',(-.4,.092,.096),(.03,.117,.125),n=6)
        calf = leg @ T((0,0,-.37)) @ rot(shin)
        part('shin'+side,calf)
        shell('soot',(-.404,.076,.079),(-.09,.105,.106),(.015,.098,.108),n=6)
        shell('steel',(-.119,.108,.116,0,.017),(-.012,.114,.124,0,.02),(.045,.082,.097,0,.02),n=6)
        part('foot'+side,calf @ T((0,0,-.37)) @ rot(foot-thigh-shin))
        shell('soot',(-.12,.102,.167,0,.058),(-.044,.103,.17,0,.058),(.043,.083,.094),n=6)

        upper, lower = 3, 78 if s<0 else 90
        if s>0:
            upper, lower = 5+78*hit, 88+4*hit
            if search:
                upper, lower = 63+10*tap, 101+6*tap
        if bound:
            upper, lower = -42,-8
        if low:
            upper, lower = (-31,-54) if carried else (0,0)
        arm = chest @ T((s*.253,0,.388+h)) @ rot(upper)
        part('arm'+side,arm)
        shell('slate',(-.305,.083,.087),(.018,.098,.108),n=6)
        shell('steel',(-.105,.142,.153,0,0),(.027,.127,.14),(.078,.078,.095),n=6)
        shell('rim',(-.113,.144,.155),(-.092,.142,.155),n=6)
        fore = arm @ T((0,0,-.298)) @ rot(lower-upper) @ rot(56*s if bound else 0,'Y')
        part('forearm'+side,fore)
        shell('steel',(-.25,.069,.073),(-.064,.101,.101),(0,.075,.08),n=6)
        shell('soot',(-.258,.084,.086),(-.21,.085,.089),n=6)
        palm = fore @ T((0,0,-.311))
        grip = T(palm.translation) @ root
        part('hand'+side,grip)
        shell('soot',(-.087,.061,.066),(-.042,.084,.085),(.079,.079,.082),n=6)
        if s<0:
            lamp = grip
        else:
            weapon = grip
    part('tool',weapon @ rot((-122 if officer else -86)*hit+(18 if officer else 0)))
    if not (low or bound or search):
        if officer:
            rod((0,0,-.16),(0,0,.13),.032,'soot')
            rod((-.15,0,.116),(.15,0,.116),.026,'rim',4)
            shell('rim',(.13,.076,.033),(.62,.061,.028),(.77,.002,.002),n=4)
        else:
            rod((0,0,-1.01),(0,0,.924),.024,'cloth')
            rod((0,0,.86),(0,0,.95),.042,'steel')
            shell('rim',(.93,.032,.032),(.985,.083,.046),(1.19,.002,.002),n=4)
    lantern_start = len(verts)
    part('hand.L',lamp)
    mount_scale = Matrix.Diagonal((.1/(.115*cos(pi/6)),.1/.115,1,1))
    mount = lamp @ mount_scale
    rod((0,0,0),(0,0,-.127),.019,'soot')
    shell('slate',(-.186,.115,.115),(-.17,.115,.115),(-.104,.044,.044),n=6)
    shell('glow',(-.374,.094,.094),(-.176,.094,.094),n=6)
    shell('steel',(-.404,.096,.096),(-.365,.115,.115),n=6)
    for x in (-.081,.081):
        for y in (-.05,.05):
            rod((x,y,-.37),(x,y,-.176),.011,'slate',4)


    floor = min(v.z for v in verts)
    height = max(v.z for v in verts)-floor
    scale = (.45 if pose=='downed' else 1.1 if bound else height)/height
    fix = Matrix.Diagonal((1,1,scale,1)) @ T((0,-.96 if low else -.26 if bound else 0,-floor))
    for name in frames:
        frames[name] = fix @ frames[name]
    verts = [fix @ v for v in verts]


def make_mesh(name, begin, end, rig):
    mesh = bpy.data.meshes.new(name)
    indexed = [(tuple(i-begin for i in f),c) for f,c in zip(faces,colors) if begin<=f[0]<end]
    mesh.from_pydata(verts[begin:end],[],[f for f,c in indexed])
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    for mat in materials.values():
        mesh.materials.append(mat)
    for poly,(_,color) in zip(mesh.polygons,indexed):
        poly.material_index = list(materials).index(color)
    obj.parent = rig
    obj.modifiers.new('Crew','ARMATURE').object = rig
    for name,indices in groups.items():
        subset = [i-begin for i in indices if begin<=i<end]
        if subset:
            obj.vertex_groups.new(name=name).add(subset,1,'REPLACE')
    return obj


def build():
    sculpt(.5 if pose == "strike" else 0)
    rest = frames.copy()
    rig = build_rig()
    bpy.ops.object.mode_set(mode='EDIT')
    for bone in rig.data.edit_bones:
        bone.translate(rest[bone.name].translation-bone.head)
    bpy.ops.object.mode_set(mode='OBJECT')
    body = make_mesh(unit,0,lantern_start,rig)
    light = make_mesh('Lantern',lantern_start,len(verts),rig)
    length = 24 if walking or search or pose=='strike' else 48
    scene.frame_start, scene.frame_end = 0,length
    rig.animation_data_create().action = bpy.data.actions.new(pose)
    for frame in range(length+1):
        # Keep the strike silhouette in the bind mesh and start playback in guard.
        sculpt(frame/length)
        # Rigid skinning. Convert absolute segment motion to parent-relative deltas.
        delta = {k:frames[k] @ rest[k].inverted() for k in rest}
        for p in rig.pose.bones:
            base = p.bone.matrix_local
            local = delta[p.name]
            if p.parent:
                local = delta[p.parent.name].inverted() @ local
            p.matrix_basis = base.inverted() @ local @ base
            for prop in ('location','rotation_quaternion','scale'):
                p.keyframe_insert(prop,frame=frame,group=p.name)
    scene.frame_set(0)
    path = OUT / f'{unit}_{pose}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,
                              export_animation_mode='ACTIONS',export_frame_range=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3 for m in data['meshes'] for p in m['primitives'])
    print(path.stem,tris,[a['name'] for a in data['animations']],flush=True)
    assert tris<1800 and len(data['meshes'])==2 and len(data['skins'][0]['joints'])==17
    assert [a['name'] for a in data['animations']]==[pose]
    assert any(n['name']=='Lantern' and 'skin' in n for n in data['nodes'])
    if pose=='idle':
        previews[unit] = [body.data,light.data]
    for obj in (body,light,rig):
        bpy.data.objects.remove(obj,do_unlink=True)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)


if __name__ == '__main__':
    previews = {}
    scene.render.fps = 24
    for unit in ('watchman','sergeant'):
        officer = unit=='sergeant'
        for pose in ('idle','walk_a','walk_b','strike','search','downed','bound','carried'):
            walking = pose.startswith('walk')
            bound,search = pose=='bound',pose=='search'
            build()

    for i,angle in enumerate((-38,28,142)):
        for mesh in previews['sergeant' if i==1 else 'watchman']:
            view = bpy.data.objects.new('Patrol',mesh)
            scene.collection.objects.link(view)
            view.location = ((i-1)*1.22,.4 if i==1 else -.12,0)
            view.rotation_euler.z = radians(angle)
    bpy.ops.mesh.primitive_plane_add(size=200)
    bpy.context.object.data.materials.append(materials['soot'])
    scene.world = bpy.data.worlds.new('Vault')
    scene.world.color = (.22,.25,.32)
    for pos,power,tint in [((-3,4,5),560,(.84,.91,1)),((3,3,4),310,(.76,.88,1)),
                           ((0,-3,4),710,(.68,.82,1))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power,4,tint
        lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,6,5.18))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 4.48
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 10
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 1440,900
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(OUT / 'model-preview.png')
    bpy.ops.render.render(write_still=True)
