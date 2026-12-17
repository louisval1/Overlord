"""AR-103. Blender 5.3 -b --factory-startup -P walls_style_d.py"""
from pathlib import Path
from math import sin, cos, pi, radians
from random import Random
import json
import struct
import os
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/walls"
TEX = ROOT / "assets/textures/style_d"
TIERS = ["timber", "brick", "reinforced", "vault"]
SETS = ["timber_b", "brick_mortar_b", "flagstone_a", "metal_a"]
STATES = ["straight", "straight_scarred", "straight_cracked", "straight_half_breached", "post", "rubble"]
iron = (.24,.27,.31)
bronze = (1,.54,.19)
light = (1,.96,.84)
soot = (.024,.021,.019)
sides = (-1,1)


def tint(c,k):
    return tuple(min(1,v*k) for v in c)


def slab(points, depth, color, y=0, bevel=.009, turn=False):
    # CCW in XZ. Offset the front and back towards the centre for worn arrises.
    n = len(points)
    cx,cz = (sum(p[i] for p in points)/n for i in (0,1))
    b = min(bevel,depth*.39)
    rings = []
    profile = [(-depth/2,b),(-depth/2+b,0),(depth/2-b,0),(depth/2,b)]
    if n==6 or color==soot:
        profile = profile[::3]
    for dy, inset in profile:
        ring = []
        for x,z in points:
            v = Vector((cx-x,cz-z)).normalized()*inset*1.45
            p = (x+v.x,y+dy,z+v.y)
            ring.append(len(verts))
            verts.append((-p[1],p[0],p[2]) if turn else p)
        rings.append(ring)
    uv = (rng.random(),rng.random())
    def face(ids,k):
        faces.append(ids)
        paint.append((tint(color,k),uv))
    face(rings[0],1)
    face(rings[-1][::-1],1)
    for j,(a,d) in enumerate(zip(rings,rings[1:])):
        for i in range(n):
            face([a[i],a[i-1],d[i-1],d[i]], .78 if j==1 else 1.32)


def block(x,z,w,h,d,c,y=0,chip=.02,angle=0,turn=False):
    a,b = w/2,h/2
    cut = [min(a*.6,b*.6,chip*rng.uniform(.35,1.75)) for _ in range(4)]
    p = [(-a+cut[0],-b),(a-cut[1],-b),(a,-b+cut[1]),(a,b-cut[2]),
         (a-cut[2],b),(-a+cut[3],b),(-a,b-cut[3]),(-a,-b+cut[0])]
    slab([(x+u*cos(angle)-v*sin(angle),z+v*cos(angle)+u*sin(angle)) for u,v in p],
         d,c,y,min(.014,chip*.7),turn)


def stud(x,z,r,y,c,turn=False):
    for s in sides:
        slab([(x+r*cos(i*pi/3),z+r*sin(i*pi/3)) for i in range(6)],
             .012,c,s*y,.004,turn)


def timber(stage):
    for i,h in enumerate([2.57,2.53,2.59,2.54,2.6]):
        x = (i-2)*.2
        if stage==3 and i in (1,2,3) or stage==2 and i==2:
            h = [.0,1.04,.52,.8,0][i] + (.88 if stage==2 else 0)
            slab([(x-.098,0),(x+.098,0),(x+.098,h+.22),(x+.04,h-.05),
                  (x+.012,h+.1),(x-.03,h-.16),(x-.098,h+.32)],.059,oak)
        else:
            block(x,h/2,.2 if i in (0,4) else .194,h,.06,tint(oak,[.85,1.2,.8,1,.94][i]))
    for z in [.32,2.17]:
        if z>2 and stage>=2:
            continue
        for s in sides:
            block(0,z,1,.184,.016,oak,s*.037,.008)
        for x in [-.4,-.2,0,.2,.4]:
            stud(x,z,.032,.044,iron)
    if stage<2:
        for s in sides:
            block(0,1.25,.127,1.85,.016,oak,.037*s,.012,-.43)
        for x in [-.32,.32]:
            stud(x,1.25+x*2.18,.032,.044,iron)


def stone(stage):
    # Break courses away from the crown down, retaining full-height jambs.
    rows = [0,10,6,5][tier]
    top = [0,2.39,2.34,2.26][tier]
    depth = [0,.11,.149,.212][tier]
    for row in range(rows):
        z = (row+.5)*top/rows
        cuts = [-.5,-.25,.25,.5] if row%2 else [-.5,0,.5]
        gap = 0
        if stage==2 and z>1.76:
            gap = .105 if z<2 else .207
        if stage==3 and z>.58:
            gap = .13 if z<1 else (.32 if z>1.44 else .239)
        if gap:
            cuts = [-.5,-gap,gap,.5]
        for a,b in zip(cuts,cuts[1:]):
            if gap and a<0<b:
                continue
            c = tint(body,rng.uniform(.76,1.15))
            block((a+b)/2,z,b-a-.005,top/rows-.006,depth-rng.random()*.006,c,chip=.031)
        if not gap:
            block(0,z,.992,top/rows,depth-.025,soot,chip=.004)
    for a,b in ([(-.5,-.19),(-.19,.16),(.16,.5)] if stage<2 else
                [(-.5,-.23),(.34 if stage==3 else .21,.5)]):
        if stage==3 and a<0:
            b=-.34
        block((a+b)/2,(top+2.6)/2,b-a,2.6-top,thick,cap,chip=.037)
    if tier<2:
        return
    for z in [.31,2.06]:
        spans = [(0,1)] if z<1 or stage<2 else [(-.42,.16),(.42,.16)]
        for x,w in spans:
            block(x,z,w,.164,thick-.023,iron,chip=.01)
            if tier==3:
                block(x,z,w,.048,thick-.012,bronze,chip=.005)
        for x in [-.41,-.21,0,.21,.41]:
            if len(spans)==1 or abs(x)>.4:
                stud(x,z,.043,thick/2-.006,light if tier==2 else bronze)
    if tier==2:
        for x in [-.405,.405]:
            block(x,1.19,.116,1.65,.17,iron)
            for z in [.62,1.21,1.79]:
                stud(x,z,.037,.088,light)
    else:
        for x in [-.419,.419]:
            block(x,1.18,.145,2.25,.247,iron)
            block(x,1.19,.052,1.63,.264,bronze)
        if stage<3:
            for w,d,c in [(.485,.239,iron),(.418,.251,bronze),(.33,.264,iron),(.188,.278,bronze)]:
                block(0,1.2,w,w,d,c,angle=pi/4)
            stud(0,1.2,.085,.144,light)


def fracture(stage):
    # Wide fresh fracture lips and dark cores on both faces.
    path = [(-.31,2.6),(-.19,2.25),(-.29,2.06),(-.045,1.65),(-.19,1.41),
            (.11,1.12),(.035,.89),(.29,.43),(.21,.2)]
    if stage==2:
        path = path[3:]
        if tier==0:
            path = path[1:]
    for line in [path,[(-.19,1.41),(-.36,1.29),(-.463,.99)],[(.11,1.12),(.34,1.46),(.462,1.47)]]:
        for i,((x,z),(u,v)) in enumerate(zip(line,line[1:])):
            w = (.036 if stage==1 else .046)*(1-i/len(line)*.72)
            if line is not path:
                w *= .65
            for s in sides:
                for k,c in [(1,light),(.69,soot)]:
                    a = w*k
                    corners = [(x-a,z),(u-a*.65,v),(u+a*.65,v),(x+a,z)]
                    front = corners if v<z else corners[::-1]
                    ids = list(range(len(verts),len(verts)+4))
                    faces.append(ids if s<0 else ids[::-1])
                    paint.append((c,(.48,.31)))
                    for px,pz in front:
                        verts.append((max(-.5,min(.5,px)),s*(thick/2-(.0012 if k==1 else 0)),pz))


def post():
    width = [.3,.3,.312,.362][tier]
    d = width-.061
    count = [1,10,6,4][tier]
    for i in range(count):
        block(0,(i+.5)*2.6/count,d,2.6/count-.012,d,tint(body,rng.uniform(.83,1.1)))
    for z in [.14,2.46]:
        block(0,z,width,.28,width,cap,chip=.023)
        block(0,z+(.2 if z<1 else -.2),width-.023,.095,width-.023,bronze if tier==3 else iron)
    if tier!=1:
        for z in [.61,1.99]:
            block(0,z,width-.02,.154,width-.02,iron)
            for turn in [True,False]:
                stud(0,z,.046,width/2-.006,bronze if tier==3 else light,turn)
    if tier==3:
        for turn in [True,False]:
            for s in sides:
                block(0,1.3,.076,1.22,.023,bronze,s*.157,turn=turn)
                block(0,1.3,.205,.205,.029,bronze,s*.163,angle=pi/4,turn=turn)


def rubble():
    if tier==0:
        for i,h in enumerate([.41,.18,.12,.27,.52]):
            x = (i-2)*.2
            slab([(x-.1,0),(x+.1,0),(x+.1,h*.68),(x+.02,h*.45),(x-.08,h)],.06,oak)
        for s in sides:
            block(0,.119,.88,.102,.02,oak,.04*s,angle=-.135)
        return
    peak = .41082 if tier==3 else .40024
    for i,h in enumerate([peak,.172,.102,.187,.31]):
        x = (i-2)*.2
        block(x,h/2,.2,h,thick*.83,body,chip=.045)
    for i in range(10):
        x = (i-4.5)*.093
        z = [.26,.2,.166,.12,.12,.151,.17,.223,.24,.245][i]
        block(x,z,.113,.104,thick*rng.uniform(.73,1),tint(cap,rng.uniform(.57,1)),chip=.04,angle=rng.uniform(-.7,.7))
    if tier>=2:
        block(0,.134,.69,.085,thick-.009,iron,angle=.19)
        for x in [-.23,0,.23]:
            stud(x,.134+x*.19,.03,thick/2-.006,bronze if tier==3 else light)

def export(path):
    mesh = bpy.data.meshes.new(path.stem)
    # Fit the original bounds, including the narrow rubble strips.
    height = ([.52,.40024,.40024,.41082][tier] if state==5 else 2.6)
    width = [.3,.3,.312,.362][tier] if state==4 else 1
    size = (width,width if state==4 else thick,height)
    low = list(map(min,zip(*verts)))
    high = list(map(max,zip(*verts)))
    mesh.from_pydata([tuple(((v[i]-low[i])/(high[i]-low[i])-(.5 if i<2 else 0))*size[i]
                            for i in range(3)) for v in verts],[],faces)
    mesh.update()
    uv = mesh.uv_layers.new()
    colors = mesh.color_attributes.new(name="Wear",type='FLOAT_COLOR',domain='CORNER')
    for f,(c,offset) in zip(mesh.polygons,paint):
        axis = max(range(3),key=lambda i:abs(f.normal[i]))
        a,b = [(1,2),(0,2),(0,1)][axis]
        for j in f.loop_indices:
            p = mesh.vertices[mesh.loops[j].vertex_index].co
            uv.data[j].uv = (offset[0]+p[a]/4,offset[1]+p[b]/4)
            damp = max(0,1-p.z/.74)
            colors.data[j].color = (c[0]*(1-.55*damp),c[1]*(1-.12*damp),c[2]*(1-.61*damp),1)
    obj = bpy.data.objects.new(path.stem,mesh)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_materials='NONE',
                             export_vertex_color='ACTIVE',export_all_vertex_colors=True)
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.meshes.remove(mesh)
    # Add only URI references. The exporter never receives image data.
    raw = path.read_bytes()
    end = 20+struct.unpack_from('<I',raw,12)[0]
    doc = json.loads(raw[20:end])
    primitive = doc['meshes'][0]['primitives'][0]
    assert 'COLOR_0' in primitive['attributes']
    primitive['material'] = 0
    mat = dict(name='Wall_'+TIERS[tier],pbrMetallicRoughness=dict(
        metallicFactor=0,roughnessFactor=[.74,.78,.62,.48][tier],baseColorTexture=dict(index=0)))
    doc['materials'] = [mat]
    doc['images'],doc['textures'] = [],[]
    for kind in ['albedo','normal']:
        png = TEX/f'{SETS[tier]}_{kind}.png'
        if png.exists():
            doc['images'].append(dict(uri=Path(os.path.relpath(png,path.parent)).as_posix()))
            doc['textures'].append(dict(source=len(doc['textures'])))
            if kind=='normal':
                mat['normalTexture'] = dict(index=1,scale=.63)
    data = json.dumps(doc,separators=(',',':')).encode()
    data += b' '*(-len(data)%4)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,20+len(data)+len(raw)-end,len(data),b'JSON')+data+raw[end:])


def label(txt,x,y,size):
    font = bpy.data.curves.new('Caption','FONT')
    font.body,font.size,font.align_x = txt,size,'CENTER'
    obj = bpy.data.objects.new(txt,font)
    bpy.context.collection.objects.link(obj)
    obj.parent = camera
    obj.location = (x,y,-3)
    font.materials.append(ink)


def preview(damage):
    global camera,ink
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.max_bounces = 1
    scene.cycles.use_denoising = True
    scene.world = bpy.data.worlds.new('Fill')
    scene.world.color = (.95,.98,1.08)
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    scene.view_settings.exposure = .85
    bpy.ops.object.camera_add(rotation=(radians(55),0,pi/4))
    camera = scene.camera = bpy.context.object
    rot = camera.rotation_euler.to_matrix()
    camera.location = rot @ Vector((0,0,22))
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 12
    scene.render.resolution_x,scene.render.resolution_y = 1600,1920
    ink = bpy.data.materials.new('Type')
    ink.use_nodes = True
    nodes = ink.node_tree.nodes
    em = nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value = (1,.71,.39,1)
    ink.node_tree.links.new(em.outputs[0],nodes.get('Material Output').inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,-.006))
    base = bpy.data.materials.new('Slate')
    base.use_nodes = True
    base.node_tree.nodes.get('Principled BSDF').inputs[0].default_value = (.015,.015,.02,1)
    bpy.context.object.data.materials.append(base)
    for angle,power,col in [((.85,0,-.49),5.7,(1,.86,.72)),((.96,0,2.6),3,(.78,.85,1))]:
        bpy.ops.object.light_add(type='SUN',rotation=angle)
        sun = bpy.context.object.data
        sun.energy,sun.color,sun.angle = power,col,.34
    for i,name in enumerate(TIERS):
        x = (i-1.5)*2.35
        label(name.upper(),x,5.49,.25)
        for row,state in enumerate([0,1,2,3] if damage else [0,4,5,0]):
            y = 3.86-row*2.76
            path = paths[i,state]
            bpy.ops.import_scene.gltf(filepath=str(path))
            obj = bpy.context.selected_objects[0]
            obj.scale.z = 1.4/2.6 if not damage and row==3 else 1
            bottom = y-.94 if state!=5 else y-.34
            if not damage and row==3:
                bottom += .17
            obj.location = (x/.7071/2-bottom/.573576/.7071/2,x/.7071/2+bottom/.573576/.7071/2,0)
            if not damage and row==3:
                obj.location.x -= .5
                other = obj.copy()
                bpy.context.collection.objects.link(other)
                other.location.x += 1
            title = STATES[state].replace("straight_","").replace("_"," ").upper()
            label(title if damage or row!=3 else '2 TILES  /  1.4 m',x,y-1.31,.142)
    scene.render.filepath = str((OUT/'damage' if damage else OUT)/'model-preview.png')
    bpy.ops.render.render(write_still=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
paths = {}
for tier,name in enumerate(TIERS):
    thick = [.1,.12,.2,.3][tier]
    oak = (.99,.68,.43)
    body = [oak,(1,.86,.78),(.77,.91,1),(.60,.63,.65)][tier]
    cap = [oak,(1,.84,.68),(.84,.92,1),(1,.68,.32)][tier]
    for state,suffix in enumerate(STATES):
        rng = Random(103+tier)
        verts,faces,paint = [],[],[]
        if state==4:
            post()
        elif state==5:
            rubble()
        else:
            (timber if tier==0 else stone)(state)
            if state in (1,2):
                fracture(state)
        folder = OUT/'damage' if 1<=state<=3 else OUT
        paths[tier,state] = folder/f'wall_{name}_{suffix}.glb'
        export(paths[tier,state])
for damage in [False,True]:
    preview(damage)

