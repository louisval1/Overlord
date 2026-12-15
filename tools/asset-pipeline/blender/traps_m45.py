"""blender -b --factory-startup --python-exit-code 1 -P traps_m45.py"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector


OUT = Path(__file__).resolve().parents[3] / 'assets/models/traps'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
palette = dict(shadow='1A1A1F', wood='704732', cut='AA7953', slate='2A2F36',
               rope='BE905C', hemp='916641', straw='C39959', pale='D7B878',
               bronze='B47840', rim='E4B977', red='8A3B2E', iron='616066')
joint = None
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



def bell(sprung):
    for side in (-1,1):
        x = side*.403
        h = .64 if side == 1 else .34
        for z, top, radius, mat in [(0,h,.09,'wood'),(h,h+.016,.089,'cut'),
                                    (.01,.09,.105,'slate'),(.17,.24,.099,'hemp'),
                                    (.25,.28,.098,'red')]:
            bar((x,0,z),(x,0,top),radius,mat,8)
        if sprung:
            bar((x,0,.2),(x*.65,side*.06,.019),.014,'rope')
            bar((x*.65,side*.06,.019),(x*.18,side*.16,.014),.014,'rope')
    if not sprung:
        bar((-.41,0,.21),(.41,0,.21),.014,'rope')
    bar((.44,0,.596),(.08,0,.596),.052,'wood',4)
    bar((.41,0,.54),(.41,0,.64),.096,'rope',8)
    m = Matrix.Translation((.143,0,.596)) @ Matrix.Rotation(radians(41 if sprung else 0),4,'Y')
    def ring(rows,mat):
        loft([(z,r,r,0,0) for z,r in rows],mat,10,m)
    ring([(-.116,.023),(.04,.023)],'hemp')
    ring([(-.31,.153),(-.26,.117),(-.14,.091),(-.102,.055)],'bronze')
    ring([(-.32,.161),(-.288,.158)],'rim')
    ring([(-.197,.109),(-.176,.105)],'rim')
    ring([(-.325,.135),(-.319,.135)],'shadow')
    ring([(-.381,.027),(-.35,.047),(-.308,.024)],'iron')
    if sprung:
        for y in (-.045,.045):
            bar((.4,0,.59),(.35,y,.82),.045,'red',4,.013)


def net(sprung):
    import random
    rng = random.Random(29)
    if not sprung:
        for i in range(4):
            r = .22+.061*i
            points = [(r*cos(j*pi/6),r*sin(j*pi/6),.03) for j in range(13)]
            for a,b in zip(points,points[1:]):
                bar(a,b,.03,'hemp',4)
        loft([(0,.35,.34,0,0),(.061,.424,.421,0,0),(.116,.23,.25,0,0)],'straw',10)
        for i in range(85):
            t = i*2.4
            r = .34*(i/85)**.5
            x,y = r*cos(t),r*sin(t)
            a = t+rng.uniform(-1.6,1.6)
            dx,dy = .144*cos(a),.144*sin(a)
            z = .139-.15*r
            bar((x-dx,y-dy,z),(x+dx,y+dy,z+rng.uniform(-.05,.023)),
                rng.uniform(.012,.028),rng.choice(['pale','rope','straw']),3,.007)
        return

    def point(i,j):
        x,y = (i-4)*.118,(j-4)*.118
        return (x,y,.025+.275*(1-(x/.472)**2)*(1-(y/.472)**2))
    for i in range(9):
        edge = i in (0,8)
        for j in range(8):
            for swap in (True,False):
                def at(k):
                    return point(k,i) if swap else point(i,k)
                bar(at(j),at(j+1),.024 if edge else .016,
                    'hemp' if edge else 'rope',3)
    for i in (0,8):
        for j in (0,8):
            x,y,_ = point(i,j)
            x,y = x*.90,y*.90
            bar((x,y,0),(x,y,.085),.072,'iron',6,.056)
            bar((x,y,.05),(x,y,.073),.071,'red',6)


for index,(name,build) in enumerate([('bell',bell),('net',net)]):
    for sprung in (False,True):
        verts, faces, colors, groups = [], [], [], {}
        build(sprung)
        label = 'trap_'+name+('_sprung' if sprung else '_armed')
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(verts,[],faces)
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        for material, rgb in palette.items():
            mat = bpy.data.materials.new(material)
            mat.use_nodes = True
            shader = mat.node_tree.nodes['Principled BSDF']
            shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
            shader.inputs['Roughness'].default_value = .76
            mesh.materials.append(mat)
        for poly, color in zip(mesh.polygons,colors):
            poly.material_index = list(palette).index(color)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        path = OUT / (label+'.glb')
        bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                                  export_format='GLB',export_animations=False)
        raw = path.read_bytes()
        data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
        tris = sum(data['accessors'][p['indices']]['count']//3 for p in data['meshes'][0]['primitives'])
        print(label,tris,flush=True)
        assert tris < 1800
        obj.location.x = (index*2+sprung-1.5)*1.46
        obj.rotation_euler.z = radians(45)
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
bpy.ops.object.camera_add(location=(0,6,4.52))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 6.05
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1800,520
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
bpy.ops.render.render(write_still=True)
