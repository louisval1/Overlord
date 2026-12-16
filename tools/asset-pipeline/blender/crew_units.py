"""blender -b --factory-startup --python-exit-code 1 -P crew_units.py"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector, Euler

sys.path.insert(0, str(Path(__file__).resolve().parent))
from crew_rig import build_rig, SIDES

OUT = Path(__file__).resolve().parents[3] / 'assets/models/units/crew'
OUT.mkdir(exist_ok=True, parents=True)

def reset():
    global verts, faces, colors, groups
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



def coil(center, radius, width, axes='YZ'):
    start = len(verts)
    for i in range(12):
        a = i*pi/6
        for j in range(4):
            r = radius + width*cos(j*pi/2)
            x, y, z = width*sin(j*pi/2), r*cos(a), r*sin(a)
            verts.append(Vector(center)+Vector((x,y,z) if axes=='YZ' else (y,x,-z)))
            idx = lambda k,l: start+(k%12)*4+l%4
            faces.append((idx(i,j),idx(i+1,j),idx(i+1,j+1),idx(i,j+1)))
            colors.append('cord')
    groups.setdefault(joint, []).extend(range(start,len(verts)))


def body():
    global joint
    joint = 'hips'
    loft([(.49,.32,.235,0,0),(.55,.33,.24,0,0),(.79,.236,.19,0,0)],'wool',8)
    loft([(.51,.33,.24,0,0),(.54,.335,.245,0,0)],'seam',8)
    joint = 'spine'
    loft([(.68,.26,.21,0,0),(.93,.326,.237,0,.024),(1.08,.29,.21,0,.04),
          (1.14,.18,.15,0,.04)],'wool',8)
    loft([(.69,.273,.22,0,0),(.78,.272,.222,0,0)],'leather',8)
    bar((0,.21,.736),(0,.237,.736),.062,'brass',4)
    bar((0,.235,.736),(0,.24,.736),.034,'boot',4)
    bar((-.22,.19,1.06),(-.05,.254,.938),.038,'leather',5)
    bar((-.056,.254,.942),(.158,.177,.765),.038,'leather',5)
    if guard:
        coil((.31,-.15,.70),.215,.035)
        for h in (-.085,.085):
            bar((.31,-.34,.7+h),(.31,.04,.7+h),.013,'cord',4)
            bar((.31,-.15+h,.51),(.31,-.15+h,.89),.013,'cord',4)
    else:
        # Square-cut messenger pouch and overhanging flap
        loft([(.49,.195,.094,.238,-.19),(.74,.212,.106,.238,-.19)],'sack',4)
        loft([(.628,.219,.116,.238,-.19),(.744,.219,.116,.238,-.19)],'cord',4)
        bar((.238,-.265,.62),(.238,-.287,.62),.054,'teal',4)
    for s, side in SIDES:
        x = .137*s
        joint = 'thigh'+side
        bar((x,0,.6),(x,.026,.34),.127,'pants',6,.095)
        joint = 'shin'+side
        bar((x,.024,.4),(x,0,.09),.106,'boot',6,.09)
        bar((x,.02,.29),(x,.024,.35),.119,'leather',6)
        bar((x,.01,.205),(x,.012,.23),.104,'brass',6)
        joint = 'foot'+side
        loft([(0,.122,.18,x,.057),(.047,.126,.188,x,.057),(.126,.112,.16,x,.047),
              (.176,.093,.088,x,0)],'boot')
        joint = 'arm'+side
        bar((s*.258,.023,1.067),(s*.35,.04,.76),.139,'wool',6,.105)
        bar((s*.333,.034,.845),(s*.35,.04,.78),.121,'seam',6)
        joint = 'forearm'+side
        bar((s*.346,.035,.808),(s*.35,.12,.59),.09,'leather',6,.075)
        bar((s*.35,.09,.665),(s*.35,.107,.62),.089,'brass')
        joint = 'hand'+side
        bar((s*.35,.112,.625),(s*.35,.164,.507),.093,'skin',6,.079)
        bar((s*.303,.16,.594),(s*.287,.203,.548),.042,'skin')
    # Layered scarf and wind-swept end
    joint = 'spine'
    loft([(1.005,.185,.189,0,.106),(1.09,.342,.31,0,.064),
          (1.18,.294,.261,0,.04)],'fold',8)
    loft([(1.078,.313,.288,0,.079),(1.131,.35,.304,0,.079),
          (1.205,.279,.257,0,.06)],'teal',8)
    loft([(.797,.04,.023,-.237,.234),(.92,.079,.032,-.155,.27),
          (1.14,.059,.029,-.122,.327)],'teal',5)
    joint = 'head'
    loft([(1.129,.267,.263,0,.055),(1.305,.343,.333,0,.047),
          (1.49,.294,.281,0,.029),(crown-.04,.166,.175,0,-.031),
          (crown,.065,.075,0,-.097)],'hood',10)
    # Projecting peaked hood rim around a dark face
    front = Matrix.Translation((0,.30,1.313)) @ Matrix.Rotation(-pi/2,4,'X')
    loft([(-.089,.308,.22,0,0),(.092,.268,.204,0,0),(.115,.233,.178,0,0)],'seam',8,front)
    loft([(.114,.235,.18,0,0),(.12,.209,.156,0,0)],'shadow',8,front)
    for s in (-1,1):
        loft([(.12,.021,.041,s*.083,.015),(.126,.019,.038,s*.083,.015)],'eyes',4,front)
    
    if state == 'bind':
        joint = 'hand.L'
        coil((-.30,.17,.50),.093,.019,'XZ')
        bar((-.30,.17,.59),(-.11,.17,.53),.018,'cord',4)
    if guard or state in ('work', 'repair'):
        stowed = state in ('bind','carry','downed','guard','hold')
        joint = 'tool' if stowed else 'hand.R'
        base = Vector((0,-.29,.83) if stowed else (.35,.144,.56))
        axis = Vector((.8,0,.6) if stowed else (0,.94,.342)).normalized()
        def segment(a,b,r,m,end=None):
            bar(base+a*axis,base+b*axis,r,m,6,end)
        segment(-.12,.31,.036,'leather')
        segment(-.12,-.08,.05,'brass')
        if guard:
            segment(.18,.48,.053,'wood',.086)
            segment(.38,.415,.083,'brass')
        else:
            c = base+.31*axis
            bar(c-Vector((.14,0,0)),c+Vector((.14,0,0)),.085,'iron',4)

def lantern():
    global joint
    joint = 'spine' if state in ('bind','carry','downed') else 'hand.L'
    x,y,z = (-.31,-.18,.81) if joint=='spine' else (-.35,.15,.55)
    def tier(a,b,r,t,m):
        loft([(z+a,r,r,x,y),(z+b,t,t,x,y)],m,6)
    tier(-.305,-.263,.117,.117,'brass')
    tier(-.263,-.117,.102,.102,'amber')
    tier(-.12,-.035,.145,.052,'slate')
    tier(-.05,.018,.052,.04,'brass')
    for sign in (-1,1):
        bar((x+sign*.09,y,z-.27),(x+sign*.09,y,z-.11),.017,'boot',4)


def skin(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    for key in palette:
        mesh.materials.append(bpy.data.materials[key])
    for poly, color in zip(mesh.polygons,colors):
        poly.material_index = list(palette).index(color)
    obj.parent = rig
    obj.modifiers.new('Crew','ARMATURE').object = rig
    for key, indices in groups.items():
        obj.vertex_groups.new(name=key).add(indices,1,'REPLACE')
    return obj

def pose(adjust=None):
    def turn(name,x=0,y=0,z=0):
        p = rig.pose.bones[name]
        b = p.bone.matrix_local.to_3x3()
        rot = Euler(tuple(map(radians,(x,y,z))),'XYZ').to_matrix()
        p.rotation_quaternion = (b.transposed() @ rot @ b).to_quaternion()

    prone = state=='downed'
    kneel = state=='bind'
    carry = state=='carry'
    hit = state in ('work','strike')
    step = dict(walk_a=30,walk_b=-30,carry=17,strike=20,work=14).get(state,0)
    lean = -32 if kneel else -14 if hit else -8 if step else 0
    turn('root',-90 if prone else 0)
    turn('spine',lean,12 if carry else 0,18 if hit else 0)
    turn('head',-lean*.6,0,65 if prone else -17 if hit else 0)
    for s, side in SIDES:
        stride = s*step
        thigh,shin = (stride,0)
        if kneel:
            thigh,shin = (90,-90) if s>0 else (-8,-85)
        turn('thigh'+side,thigh,-s*10 if prone else 0)
        turn('shin'+side,shin)
        turn('foot'+side,-48 if prone else -45 if kneel and s<0 else -thigh-shin)
        arm, elbow, inward = 9-stride*.66,20,0
        if prone:
            arm,elbow,inward = 0,-18,-32
        elif kneel:
            arm,elbow,inward = 53,13,34
        elif carry and s<0:
            arm,elbow,inward = 58,77,-8
        elif hit and s>0:
            arm,elbow,inward = 88,5,13
        elif guard and s<0:
            arm,elbow,inward = 36-stride*.25,42,-16
        elif guard:
            arm,elbow,inward = 14-stride*.35,49,-9
        elif hit:
            arm,elbow,inward = -28,52,-12
        turn('arm'+side,arm,0,s*inward)
        turn('forearm'+side,elbow)
        if hit and s>0:
            turn('hand'+side,-73)
        if guard and s<0 and not (kneel or carry or prone):
            turn('hand'+side,-arm-elbow-lean)
    if adjust:
        adjust(turn)
    bpy.context.view_layer.update()
    # Bake each starting stance into its own skinned rest pose.
    for ob in parts:
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier='Crew')
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.armature_apply()
    bpy.ops.object.mode_set(mode='OBJECT')
    points = [v.co.copy() for ob in parts for v in ob.data.vertices]
    floor = min(v.z for v in points)
    shift = Matrix.Translation((0,-.8 if prone else 0,-floor))
    if prone:
        shift = Matrix.Diagonal((1,1,.4/(max(v.z for v in points)-floor),1)) @ shift
    rig.data.transform(shift)
    for ob in parts:
        ob.data.transform(shift)
        ob.modifiers.new('Crew','ARMATURE').object = rig
    if carry:
        bpy.ops.object.mode_set(mode='EDIT')
        socket = rig.data.edit_bones.new('carried')
        socket.head, socket.tail = (-.39,.02,1.30),(-.39,.02,1.42)
        socket.parent = rig.data.edit_bones['spine']
        bpy.ops.object.mode_set(mode='OBJECT')


def animate():
    length = dict(carry=36,strike=14,work=22,walk_a=16,walk_b=16).get(state,40)
    scene.frame_start,scene.frame_end = 0,length
    scene.render.fps = 24
    rig.animation_data_create().action = bpy.data.actions.new(state)
    for frame, weight in ((0,0),(length//2,1),(length,0)):
        bone = rig.pose.bones['arm.R' if state in ('strike','work','bind') else 'spine']
        b = bone.bone.matrix_local.to_3x3()
        angle = dict(strike=42,work=65,bind=15,downed=0,carry=-2).get(state,1.8)
        bone.rotation_quaternion = (b.transposed() @ Matrix.Rotation(radians(angle*weight),3,'X') @ b).to_quaternion()
        bone.keyframe_insert('rotation_quaternion',frame=frame)
    if state == 'carry':
        for frame in range(0,length+1,3):
            phase = 2*pi*frame/length
            for sign,side in SIDES:
                swing = sign*17*(cos(phase)-1)
                bend = 26*max(0,-sign*sin(phase))
                for key,angle in [('thigh',swing+bend/2),('shin',-bend),('foot',-swing+bend/2)]:
                    p = rig.pose.bones[key+side]
                    basis = p.bone.matrix_local.to_3x3()
                    p.rotation_quaternion = (basis.transposed() @ Matrix.Rotation(radians(angle),3,'X') @ basis).to_quaternion()
                    p.keyframe_insert('rotation_quaternion',frame=frame)
            hips = rig.pose.bones['hips']
            hips.location.y = .50*(cos(radians(17))-cos(radians(17*cos(phase))))
            hips.keyframe_insert('location',frame=frame)
    scene.frame_set(0)


def export():
    path = OUT / f'{unit}_{state}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,
                              export_animations=True,export_animation_mode='ACTIONS',
                              export_frame_range=False,export_optimize_animation_size=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3 for mesh in data['meshes'] for p in mesh['primitives'])
    clips = [a['name'] for a in data['animations']]
    print('CHECK',path.name,tris,clips,len(data['skins'][0]['joints']),flush=True)
    assert tris < 1500 and clips == [state] and len(data['meshes']) == 1+guard


def setup():
    global scene, rig
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    for name, rgb in palette.items():
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        shader = mat.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
        shader.inputs['Roughness'].default_value = .76
        if name=='amber':
            shader.inputs['Emission Color'].default_value = shader.inputs['Base Color'].default_value
            shader.inputs['Emission Strength'].default_value = 2.5
    rig = build_rig()


def preview(views, filename='model-preview.png', batch=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    for i,g,points,polys,tints in views:
        mesh = bpy.data.meshes.new('Preview')
        mesh.from_pydata(points,[],polys)
        view = bpy.data.objects.new('Turn',mesh)
        scene.collection.objects.link(view)
        for rgb in dict.fromkeys(tints):
            mat = bpy.data.materials.get(rgb) or bpy.data.materials.new(rgb)
            mat.diffuse_color = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
            mat.use_nodes = True
            shader = mat.node_tree.nodes['Principled BSDF']
            shader.inputs['Base Color'].default_value = mat.diffuse_color
            shader.inputs['Roughness'].default_value = .78
            if rgb == 'E0A84A' and len(polys)<100:
                shader.inputs['Emission Color'].default_value = mat.diffuse_color
                shader.inputs['Emission Strength'].default_value = 2.5
            mesh.materials.append(mat)
        for p,t in zip(mesh.polygons,tints):
            p.material_index = mesh.materials.find(t)
        if batch:
            view.location = ((2-i%5)*1.95,(i//5-.5)*4,0)
            view.rotation_euler.z = radians(g)
            continue
        view.location = ((1.5-i%4)*1.85,(i//4+2*(1-g)-1.5)*3.35,0)
        view.rotation_euler.z = radians([45,135,315,65,45,-45,45,55][i])
        if g and i==0:
            reverse = view.copy()
            scene.collection.objects.link(reverse)
            reverse.location = (-2.775,-1.675,0)
            reverse.rotation_euler.z = radians(225)
            if len(polys)<100:
                reverse.hide_render = True
    bpy.ops.mesh.primitive_plane_add(size=200)
    bpy.context.object.data.materials.append(bpy.data.materials['1A1A1F'])
    scene.world = bpy.data.worlds.new('Vault')
    scene.world.color = (.22,.21,.23)
    for pos, power, tint in [((-3,4,5),500,(1,.78,.57)),((3,3,4),290,(.82,.89,1)),
                             ((0,-3,4),580,(1,.87,.69))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy, lamp.data.size, lamp.data.color = power*1.45,7,tint
        lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,6,5))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 10 if batch else 8.35
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = (2000,960) if batch else (1600,1600)
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(OUT / filename)
    bpy.ops.render.render(write_still=True)

if __name__ == '__main__':
    views = []
    for guard,unit in enumerate(('runner','lookout')):
        crown = 1.7 if guard else 1.6
        palette.update(wool='2A2F36' if guard else '8A3B2E', hood='41444A' if guard else 'A04934',
                       seam='E0A84A' if guard else 'C97949',pants='2A2F36',cord='C9B48A',
                       sack='C9B48A',wood='825037',skin='BA7950',amber='E0A84A',
                       fold='24262B',teal='4F8A7B')
        for i,state in enumerate(('idle','walk_a','walk_b','strike','bind','carry','downed','work')):
            if guard and state=='work':
                continue
            setup()
            reset()
            body()
            parts = [skin(unit)]
            if guard:
                reset()
                lantern()
                parts.append(skin('Lantern'))
            pose()
            animate()
            export()
            for ob in parts:
                views.append((i,guard,[tuple(v.co) for v in ob.data.vertices],
                              [tuple(p.vertices) for p in ob.data.polygons],
                              [palette[list(palette)[p.material_index]] for p in ob.data.polygons]))
    preview(views)
