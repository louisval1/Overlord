"""AR-123. Blender 5.3 -b --factory-startup -t 4 --python-exit-code 1 -P s2_walls.py"""
import numpy as np
from pathlib import Path
from math import sin, cos, pi, radians
from random import Random
import json
import struct
import os
import sys
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/walls"
TEX = OUT / "s2_wall_albedo.png"
TIERS = ["timber", "brick", "reinforced", "vault"]

STATES = ["straight", "straight_scarred", "straight_cracked", "straight_half_breached", "post", "rubble"]
oak, brick, ashlar, basalt, iron, bronze, light, soot, mortar, clay, pearl, honey, elm, rose, lilac, shale = range(16)
sides = (-1,1)


def atlas():
    # Paint from shadow to light, then lay down tapered, bristled scumbles.
    palette = "896053 996F71 998894 89788D 534859 98632C D7B078 21192D 584039 B18E86 BA9FA6 AC7740 A57B62 845D67 897A8F AA92AA"
    rand = np.random.default_rng(123)
    pixels = np.ones((1024,1024,4), np.float32)
    y,x = np.mgrid[0:256,0:256]/255
    for index,hexcode in enumerate(palette.split()):
        base = np.array(list(bytes.fromhex(hexcode)),float)
        wood = index in (oak,elm)
        metal = index in (iron,bronze,light,honey)
        t = y-.5
        value = 1+.32*t-.09*x
        if wood:
            knot = np.hypot((x-.37)*.7,y-.58)
            grain = x+.03*np.sin(13*y+x*6)+.14*np.exp(-knot*13)
            value += .11*np.sin(46*grain)+.06*np.sin(93*grain)-.3*np.exp(-knot*36)
        if metal:
            value += .23*np.sin(11*x-6*y)+.14*np.sin(21*x-12*y)
        for i in range(560):
            u,v = rand.uniform(0,256,2)
            r = rand.uniform(2,12) if i<120 else rand.uniform(.65,3)
            length = r*rand.uniform(2,7)
            angle = rand.normal(1.57,.045) if wood else rand.normal(.52,.32)
            a,b = cos(angle),sin(angle)
            dx,dy = int(abs(a)*length+r+2),int(abs(b)*length+r+2)
            region = np.s_[max(0,int(v)-dy):int(v)+dy,max(0,int(u)-dx):int(u)+dx]
            X,Y = x[region]*255-u,y[region]*255-v
            along,across = (X*a+Y*b)/length,(Y*a-X*b)/r
            mask = np.clip((1-along**2-across**2)*2,0,1)
            value[region] += rand.normal(0,.063)*mask*(1+.26*np.sin(across*19))
        edge = np.minimum.reduce([x,y,1-x,1-y])
        value -= .24*np.exp(-12*np.maximum(edge-.04,0))
        rim = np.exp(-((np.minimum(x,1-y)-.073+.006*np.sin(31*(x+y)))/.021)**2)
        rgb = value[:,:,None]*base + t[:,:,None]*[29,14,-18]+rim[:,:,None]*[62,45,24]
        pixels[index//4*256:index//4*256+256,index%4*256:index%4*256+256,:3] = np.clip(rgb/255,0,1)
    img = bpy.data.images.new("S2",1024,1024,alpha=False)
    img.pixels.foreach_set(pixels.ravel())
    img.filepath_raw = str(TEX)
    img.file_format = 'PNG'
    img.save()


def tint(c,k):
    return (c,k)


def slab(points, depth, color, y=0, bevel=.009, turn=False):
    # CCW in XZ. Offset the front and back towards the centre for worn arrises.
    n = len(points)
    cx,cz = (sum(p[i] for p in points)/n for i in (0,1))
    b = min(bevel,depth*.39)
    rings = []
    profile = [(-depth/2,b),(-depth/2+b,0),(depth/2-b,0),(depth/2,b)]
    if n==6 or color==mortar:
        profile = profile[::3]
    for dy, inset in profile:
        ring = []
        for x,z in points:
            v = Vector((cx-x,cz-z)).normalized()*inset*1.45
            p = (x+v.x,y+dy,z+v.y)
            ring.append(len(verts))
            verts.append((-p[1],p[0],p[2]) if turn else p)
        rings.append(ring)
    tile,strength = color if isinstance(color,tuple) else (color,1)
    def face(ids,k):
        faces.append(ids)
        paint.append((tile,strength*k))
    face(rings[0],1)
    face(rings[-1][::-1],1)
    for j,(a,d) in enumerate(zip(rings,rings[1:])):
        for i in range(n):
            face([a[i],a[i-1],d[i-1],d[i]], 1 if j==1 else 1.55)


def block(x,z,w,h,d,c,y=0,chip=.02,angle=0,turn=False):
    a,b = w/2,h/2
    cut = [min(a*.6,b*.6,chip*rng.uniform(.35,1.75)) for _ in range(4)]
    p = [(-a+cut[0],-b),(a-cut[1],-b),(a,-b+cut[1]),(a,b-cut[2]),
         (a-cut[2],b),(-a+cut[3],b),(-a,b-cut[3]),(-a,-b+cut[0])]
    if c==mortar:
        p = [(-a,-b),(a,-b),(a,b),(-a,b)]
    slab([(x+u*cos(angle)-v*sin(angle),z+v*cos(angle)+u*sin(angle)) for u,v in p],
         d,c,y,min(.026,chip*.89),turn)


def stud(x,z,r,y,c,turn=False):
    for s in sides:
        start = len(verts)
        for u,v,d in [(-1,0,0),(0,-1,0),(1,0,0),(0,1,0),(0,0,.012)]:
            p = (x+r*u,s*(y+d-.004),z+r*v)
            verts.append((-p[1],p[0],p[2]) if turn else p)
        for i in range(4):
            ids = [start+i,start+(i+1)%4,start+4]
            faces.append(ids if s<0 else ids[::-1])
            paint.append((c,1))


def timber(stage):
    for i,h in enumerate([2.57,2.53,2.59,2.54,2.6]):
        x = (i-2)*.2
        if stage==3 and i in (1,2,3) or stage==2 and i==2:
            h = [.0,1.04,.52,.8,0][i] + (.88 if stage==2 else 0)
            slab([(x-.098,0),(x+.098,0),(x+.098,h+.22),(x+.04,h-.05),
                  (x+.012,h+.1),(x-.03,h-.16),(x-.098,h+.32)],.059,oak)
        else:
            block(x,h/2,.2 if i in (0,4) else .194,h,.06,tint(elm if i%2 else oak,[.85,1.2,.8,1,.94][i]))
    for z in [.32,2.17]:
        if z>2 and stage>=2:
            continue
        for s in sides:
            block(0,z,1,.206,.016,elm,s*.037,.008)
        for x in [-.4,-.2,0,.2,.4]:
            stud(x,z,.032,.044,iron)
    if stage<2:
        for s in sides:
            block(0,1.25,.155,1.85,.016,elm,.037*s,.012,-.43)
        for x in [-.32,.32]:
            stud(x,1.25+x*2.18,.032,.044,iron)


def stone(stage):
    # Break courses away from the crown down, retaining full-height jambs.
    rows = [0,8,6,5][tier]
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
            c = tint(rng.choice([body,body,[oak,rose,lilac,lilac][tier]]),rng.uniform(.81,1.13))
            block((a+b)/2,z,b-a-.012,top/rows-.014,depth-rng.random()*.006,c,chip=.044)
        spans = [(-.5,-gap),(gap,.5)] if gap else [(-.5,.5)]
        for a,b in spans:
            block((a+b)/2,z,b-a-.004,top/rows,depth-.019,mortar,chip=.004)
    for a,b in ([(-.5,-.19),(-.19,.16),(.16,.5)] if stage<2 else
                [(-.5,-.23),(.34 if stage==3 else .21,.5)]):
        if stage==3 and a<0:
            b=-.34
        block((a+b)/2,(top+2.6)/2,b-a,2.6-top,thick,cap,chip=.049)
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
                    paint.append((c,1))
                    for px,pz in front:
                        verts.append((max(-.5,min(.5,px)),s*(thick/2-(.0012 if k==1 else 0)),pz))


def post():
    width = [.3,.3,.312,.362][tier]
    d = width-.061
    count = [1,8,6,4][tier]
    if tier:
        block(0,1.3,d-.02,2.54,d-.02,mortar)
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
        if tier==3:
            block(0,.134,.66,.042,thick,bronze,chip=.006,angle=.19)
        for x in [-.23,0,.23]:
            stud(x,.134+x*.19,.03,thick/2-.006,bronze if tier==3 else light)

def export(path):
    old = path.read_bytes() if path.exists() else None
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
    for f,(tile,k) in zip(mesh.polygons,paint):
        # Exposed end grain should trace the top of the timber palisade.
        if tier==0 and tile in (oak,elm) and f.normal.z>.65 and f.center.z>2.4:
            tile = clay
        axis = max(range(3),key=lambda i:abs(f.normal[i]))
        a,b = [(1,2),(0,2),(0,1)][axis]
        points = [mesh.vertices[i].co for i in f.vertices]
        low_a,low_b = min(p[a] for p in points),min(p[b] for p in points)
        w,h = max(p[a] for p in points)-low_a,max(p[b] for p in points)-low_b
        for j,p in zip(f.loop_indices,points):
            u,v = (p[a]-low_a)/w,(p[b]-low_b)/h
            if tile in (elm,oak) and w>h:
                u,v = v,u
            uv.data[j].uv = ((tile%4+.05+.90*u)/4,(tile//4+.05+.90*v)/4)
            damp = max(0,1-p.z/.72) if state!=5 else 0
            gain = k*(1+.39*f.normal.z-.12*f.normal.x)
            colors.data[j].color = (gain*(1-.27*damp),gain*(1-.32*damp),gain*(1-.13*damp),1)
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
    doc['images'] = [dict(uri=Path(os.path.relpath(TEX,path.parent)).as_posix())]
    doc['textures'] = [dict(source=0)]
    triangles = doc['accessors'][primitive['indices']]['count']//3
    print(path.stem,triangles,flush=True)
    assert triangles < 2000
    assert doc['nodes']==[dict(mesh=0,name=path.stem)]
    assert 'TEXCOORD_0' in primitive['attributes']
    if old:
        baseline = json.loads(old[20:20+struct.unpack_from('<I',old,12)[0]])
        assert baseline['nodes']==doc['nodes']
        for key in ('min','max'):
            assert np.allclose(baseline['accessors'][0][key],doc['accessors'][0][key],atol=1e-6)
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
    scene.cycles.samples = 3
    scene.cycles.device = 'CPU'
    scene.cycles.max_bounces = 1
    scene.cycles.use_denoising = True
    scene.world = bpy.data.worlds.new('Fill')
    scene.world.color = (.95,.98,1.08)
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    scene.view_settings.exposure = .05
    bpy.ops.object.camera_add(rotation=(radians(55),0,pi/4))
    camera = scene.camera = bpy.context.object
    rot = camera.rotation_euler.to_matrix()
    camera.location = rot @ Vector((0,0,22))
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 12
    scene.render.resolution_x,scene.render.resolution_y = 960,1152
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
    for angle,power,col in [((.85,0,-.49),3.2,(1,.86,.72)),((.96,0,2.6),1.6,(.78,.85,1))]:
        bpy.ops.object.light_add(type='SUN',rotation=angle)
        sun = bpy.context.object.data
        sun.energy,sun.color,sun.angle = power,col,.34
    if damage==2:
        # Crop of the 14 m vertical camera at 1080p. Proxy tiles for sightlines.
        scene.render.resolution_y = 660
        camera.data.ortho_scale = 960*14/1080
        camera.location.z += 1.1
        floor = base.copy()
        floor.node_tree.nodes.get('Principled BSDF').inputs[0].default_value = (.12,.092,.13,1)
        for x in range(6):
            for y in range(6):
                bpy.ops.mesh.primitive_cube_add(size=1,location=(x-2.5,y-2.5,-.02))
                tile = bpy.context.object
                tile.scale = (.98,.98,.04)
                tile.data.materials.append(floor)
        cache = {}
        def place(i,state,x,y,turn=False,height=1):
            if (i,state) not in cache:
                bpy.ops.import_scene.gltf(filepath=str(paths[i,state]))
                obj = cache[i,state] = bpy.context.selected_objects[0]
            else:
                obj = cache[i,state].copy()
                bpy.context.collection.objects.link(obj)
            obj.location = (x,y,0)
            obj.rotation_mode = "XYZ"
            obj.rotation_euler.z = pi/2 if turn else 0
            obj.scale.z = height
        for j in range(6):
            place(0 if j<3 else 1,0,j-2.5,3)
            place(3 if j<3 else 2,0,-3,j-2.5,True)
            place(j%4,5,j-2.5,-3)
            place(2,0 if j<4 else 5,3,j-2.5,True,1.4/2.6 if j<4 else 1)
        for x,y,i in [(-3,3,2),(0,3,1),(3,3,1),(-3,0,3),(-3,-3,3)]:
            place(i,4,x,y)
        for j in range(4):
            place(1,0,2,j-2.5,True,1.4/2.6)
        for x,y in [(-1.7,1.8),(.7,-1.7)]:
            bpy.ops.object.light_add(type='POINT',location=(x,y,1.4))
            lamp = bpy.context.object.data
            lamp.energy,lamp.color,lamp.shadow_soft_size = 95,(1,.39,.1),.45
        scene.render.filepath = str(OUT/'damage/preview-sheet.png')
        bpy.ops.render.render(write_still=True)
        return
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
atlas()
paths = {}
for tier,name in enumerate(TIERS):
    thick = [.1,.12,.2,.3][tier]
    body = [oak,brick,ashlar,basalt][tier]
    cap = [elm,clay,pearl,shale][tier]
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
if '--export-only' not in sys.argv:
    for damage in [False,True,2]:
        preview(damage)



