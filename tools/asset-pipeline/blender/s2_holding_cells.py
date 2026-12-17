"""AR-110. Blender -b --factory-startup -t 8 -P s2_holding_cells.py
Optional -- preview refreshes model-preview.png and writes CPU proofs to temp.
"""
import json
import math
import struct
import sys
import tempfile
from pathlib import Path
from math import cos, sin, pi
import bpy
import numpy as np
from mathutils import Vector

root = Path(__file__).resolve().parents[3]
out = root / 'assets/models/rooms/holding_cells'
scratch = Path(tempfile.gettempdir())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
models = {}
pair = (-1, 1)
# Original glTF envelopes, XYZ, centred horizontally.
sizes = dict(cell_bars=(1,2,.14), cell_bars_straight=(1,2.2,.196),
             cell_door=(1,2.215,.223), cell_door_closed=(1,2,.14),
             cell_door_open=(1,2.215,.203641027), shackles=(.73,.755655706,.1555),
             shackle_wall=(.941,.8265,.2035), interrogation_chair=(.639,1.295,.594),
             tier2_barred_cell_door=(.975,1.94,.895))

# Four columns of painted strips. Bake reflected amber, pooled violet
# shadows and broken highlights into the pigment, including the iron.
iron, steel, brass, gold, oak, heart, red, ink = range(8)
palette = [('metal_a','67516a'), ('metal_a','967e89'), ('metal_b','d58a39'),
           ('metal_b','ffbd50'), ('timber_a','bb6033'), ('timber_b','994824'),
           ('leather_a','e51a2a'), ('metal_a','392742')]
atlas = bpy.data.images.new('Turnkey',1024,1024,alpha=False)
pixels = np.ones((1024,1024,4),'f')
v,u = np.indices((512,256),dtype='f') / np.array([511,255],dtype='f')[:,None,None]
def brushwork(k):
    """Layer broad scumbles and split, tapered bristle marks at three scales."""
    rng = np.random.default_rng(110+k)
    paint = np.zeros_like(u)
    timber = k in (oak,heart)
    for radius,count in ((88,95),(44,280),(18,640)):
        for _ in range(count):
            x,y = rng.integers([0,0],[256,512])
            a = (1.48 if timber else .51)+rng.normal(0,.17 if timber else .34)
            r = radius*rng.uniform(.55,1.3)
            width = r*rng.uniform(.085,.28)
            dx,dy = int(abs(r*cos(a))+width+1),int(abs(r*sin(a))+width+1)
            region = np.s_[max(0,y-dy):y+dy,max(0,x-dx):x+dx]
            X,Y = u[region]*255-x,v[region]*511-y
            t = (X*cos(a)+Y*sin(a))/r
            b = (Y*cos(a)-X*sin(a))/width+.24*t*t
            mask = np.clip((1-t*t-b*b+.09*np.sin(26*b))*4,0,1)
            opacity = mask*(.68+.15*np.cos(15*b)-.12*t)
            tone = rng.uniform(-1,1)
            layer = paint[region]
            layer += opacity*(tone-layer*.64)
    return np.clip(paint*1.14,-1.6,1.6)


for k,(name,colour) in enumerate(palette):
    src = bpy.data.images.load(str(root/'assets/textures/s2'/(name+'_albedo.png')),check_existing=True)
    data = np.empty(1024*1024*4,'f')
    src.pixels.foreach_get(data)
    field = data.reshape(1024,1024,4)[::2,::4,:3].mean(2)**.45
    stroke = np.clip((field-field.mean())/(field.std()+.001),-2,2)
    dab = brushwork(k)
    grain = .7*dab+.3*stroke
    # Lift the upper-left edge and let the opposite corner cool into plum.
    sun = np.clip(.12+.76*v+.31*u+.14*grain,0,1)
    edge = np.exp(-((u-.923-.021*grain)/.05)**2)
    rim = edge*(.83+.29*dab)+.76*np.exp(-((v-.95-.018*grain)/.033)**2)
    base = np.array(list(bytes.fromhex(colour)))
    rgb = base*(.54+.58*sun+.11*grain)[...,None]
    rgb += (1-sun[...,None])*[9,3,33]+sun[...,None]**3*[37,16,1]
    rgb += dab[...,None]*[22,15,9]+rim[...,None]*[114,81,34]
    if k in (iron,steel,brass,gold):
        glint = np.exp(-((v-.58-.24*u+.029*grain)/.073)**2)
        rgb += glint[...,None]*[68,45,20]
    if k in (brass,gold):
        for cx,cy in ((.72,.74),(.29,.38),(.86,.24)):
            dx,dy = abs(u-cx),abs(v-cy)*2
            star = np.exp(-11*(dx+dy)-640*dx*dy)
            rgb += star[...,None]*[240,254,231]
    x,y = k%4*256,k//4*512
    pixels[y:y+512,x:x+256,:3] = np.clip(rgb/255,0,1)
atlas.pixels.foreach_set(pixels.ravel())
atlas.filepath_raw = str(scratch/'ar110_turnkey.png')
atlas.file_format = 'PNG'
atlas.save()
atlas = bpy.data.images.load(atlas.filepath_raw,check_existing=False)
mat = bpy.data.materials.new('Turnkey')
mat.use_backface_culling = True
tree = mat.node_tree
tex = tree.nodes.new('ShaderNodeTexImage')
tex.image = atlas
shader = tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = .62
tree.links.new(tex.outputs[0],shader.inputs[0])

verts, faces, coords = [], [], []
def face(ids,k):
    faces.append(ids)
    pts = np.array([verts[i] for i in ids])
    normal = np.cross(pts[1]-pts[0],pts[2]-pts[0])
    axes = sorted(set(range(3))-{int(abs(normal).argmax())})
    xy = pts[:,axes]
    span = np.ptp(xy,0)
    if span[0]>span[1]:
        xy,span = xy[:,::-1],span[::-1]
    uv = (xy-xy.min(0))/np.maximum(span,1e-8)
    # Use narrow slices on small faces so the strokes survive mip reduction.
    length = min(.96,max(.24,span[1]*1.1))
    width = min(.95,max(.18,span[0]*2.45))
    lit = normal @ np.array([.65,.28,.71])/np.linalg.norm(normal)
    phase = .5+.5*sin(len(faces)*1.31)
    uv[:,1] = uv[:,1]*length+(1-length)*(.38+.29*lit+.24*phase)
    uv[:,0] = uv[:,0]*width+(1-width)*(.43+.35*lit+.2*phase)
    if span[0]<.022 and lit>.48:
        uv[:,0] = .87+.115*uv[:,0]
    coords.extend((uv*[.92,.96]+[k%4+.04,k//4+.02])/[4,2])

def loft(rings,k,closed=False):
    n = len(rings[0])
    start = len(verts)
    for ring in rings:
        verts.extend(ring)
    if not closed:
        face(list(reversed(range(start,start+n))),k)
        face(list(range(len(verts)-n,len(verts))),k)
    for j in range(len(rings)-int(not closed)):
        a,b = start+j*n,start+(j+1)%len(rings)*n
        for i in range(n):
            h = (i+1)%n
            face([a+i,a+h,b+h,b+i],k)

def box(x,y,z,w,d,h,k,cut=.015):
    a,b = w/2,h/2
    c = min(cut*1.22,a*.74,b*.74)
    r = min(.015,d*.23,c*.62)
    def rim(t,f):
        return [(x+i,y+t,z-j) for i,j in
                [(-a+c,-b+f),(a-c,-b+f),(a-f,-b+c),(a-f,b-c),
                 (a-c,b-f),(-a+c,b-f),(-a+f,b-c),(-a+f,-b+c)]]
    loft([rim(-d/2,r),rim(-d/2+r,0),rim(d/2-r,0),rim(d/2,r)],k)

def post(x,y,z,r,h,k,n=8,front=False):
    def ring(t):
        return [(x+r*cos(a),y+t,z-r*sin(a)) if front else
                (x+r*cos(a),y+r*sin(a),z+t) for a in [2*pi*i/n for i in range(n)]]
    loft([ring(-h/2),ring(h/2)],k)

def loop(x,y,z,w,h,r,k,angle=0,n=10,m=5):
    rings = []
    for i in range(n):
        a = 2*pi*i/n
        ring = []
        for j in range(m):
            b = 2*pi*j/m
            p,q = (w+r*cos(b))*cos(a),r*sin(b)
            ring.append((x+p*cos(angle)-q*sin(angle),y+p*sin(angle)+q*cos(angle),
                         z+(h+r*cos(b))*sin(a)))
        rings.append(ring)
    loft(rings,k,True)

def lock(x,y,z):
    box(x,y,z,.232,.067,.29,brass,.054)
    post(x,y+.039,z,.094,.026,gold,10,True)
    post(x,y+.055,z+.028,.033,.014,ink,8,True)
    box(x,y+.057,z-.014,.042,.012,.082,ink)
    for s in pair:
        post(x+s*.078,y+.038,z-.102,.014,.017,gold,6,True)

def gate(name):
    door = 'door' in name
    for s in pair:
        x = s*.446
        box(x,0,1,.108,.138,2,heart if door else iron)
        post(x,0,1.966,.057,.079,brass if door else steel,4)
        for z in (.093,1.78):
            box(x,0,z,.11,.16,.14,brass if door else steel)
            post(x,.08,z,.032,.024,gold,6,True)
    # Segmented rising arch with a dropped central keystone.
    for i in range(-4,5):
        a = i*.213
        def rim(y):
            return [(r*sin(t),y,1.44+r*cos(t)) for r,t in
                    [(.452,a-.107),(.452,a+.107),(.566,a+.107),(.566,a-.107)]]
        loft([rim(-.065),rim(.065)],oak if door else steel)
    if door:
        box(0,0,1.928,.188,.166,.202,brass,.045)
        post(0,.084,1.93,.06,.02,gold,4,True)
    if name.endswith('open'):
        for z in (.39,1.48):
            post(.393,.045,z,.047,.166,brass)
        return
    for i in range(-2,3):
        x = i*.155
        h = 1.47+math.sqrt(.46**2-x*x)
        post(x,0,h/2+.054,.034,h-.108,iron)
        for z in (.33,1.49):
            post(x,0,z,.046,.067,brass if door else steel)
    for z in (.136,.955,1.61):
        box(0,0,z,.843,.096,.104,heart if door else iron)
        for x in (-.319,0,.319):
            post(x,.051,z,.024,.025,gold if door else brass,6,True)
    if door:
        lock(.257 if name.endswith('closed') else -.257,.05,.96)

def cage():
    for z in (.09,1.85):
        box(0,0,z,.96,.85,.18,heart,.055)
        box(0,0,z,.975,.87,.042,brass)
    for s in pair:
        box(.322*s,0,1.94,.078,.855,.024,iron)
        for y in (-.345,.345):
            post(.322*s,y,1.956,.022,.016,gold,6)
        for i in range(-2,3):
            post(.414*s,.18*i,.97,.042,1.68,iron)
        for z in (.21,1.73):
            box(.416*s,0,z,.106,.824,.09,steel)
        for i in range(-2,3):
            if s<0 or abs(i)==2:
                post(i*.136,.36*s,.97,.034,1.68,iron)
    for i in range(-1,2):
        box(.156*i,.36,.97,.151,.095,1.62,oak if i else heart,.029)
    for z in (.44,1.46):
        box(0,.408,z,.743,.061,.11,iron)
        for x in (-.31,0,.31):
            post(x,.44,z,.025,.022,gold,6,True)
    lock(.115,.42,.98)

def chains(wall):
    if wall:
        for z in (.661,.813):
            box(0,0,z,.941,.09,.148,oak if z>.7 else heart)
    for s in pair:
        x = s*(.303 if wall else .23)
        box(x,.055,.74,.181,.052,.296,iron,.05)
        post(x,.096,.74,.063,.054,brass,8,True)
        post(x,.124,.74,.034,.025,gold,6,True)
        count = 5 if s>0 or wall else 4
        for i in range(count):
            loop(x,.123,.691-i*.097,.043,.072,.016,steel if i%2 else iron,
                 .31+i*pi/2,8,4)
        z = .691-count*.097-.059
        loop(x,.123,z,.102,.111,.032,brass,.25*s,12,6)
        box(x+.091*s,.139,z,.078,.082,.093,iron)
        post(x+.091*s,.18,z,.024,.019,gold,6,True)

def chair():
    for s in pair:
        x = .246*s
        for y,h in ((-.225,1.235),(.217,.743)):
            box(x,y,h/2,.102,.109,h,heart)
            box(x,y,.06,.118,.121,.12,iron)
            box(x,y,h-.05,.115,.121,.094,brass)
        box(x,0,.213,.066,.451,.07,oak)
        box(x,0,.746,.143,.594,.089,oak,.024)
        loop(x,.154,.787,.056,.083,.019,iron,0,8,5)
        box(x,.154,.749,.151,.084,.106,iron)
        post(x,.297,.746,.031,.02,gold,6,True)
        box(0,.217*s,.388,.48,.093,.114,heart)
    for i in range(-1,2):
        box(0,.185*i,.463,.608,.18,.08,oak,.024)
        box(i*.126,-.223,.871,.122,.091,.796-.073*abs(i),oak,.045)
    box(0,-.163,1.02,.388,.064,.351,red,.067)
    for s in pair:
        for t in pair:
            post(.137*s,-.125,1.02+t*.11,.018,.019,gold,6,True)
    post(0,-.134,1.027,.06,.032,brass,4,True)
    box(0,-.213,1.218,.562,.126,.081,heart)
    post(0,-.154,1.218,.078,.052,brass,4,True)
    post(0,-.123,1.218,.047,.02,gold,4,True)

def verify(path,name):
    data = path.read_bytes()
    length = struct.unpack_from('<I',data,12)[0]
    doc = json.loads(data[20:20+length])
    assert doc['nodes']==[{'name':name,'mesh':0}] and not doc.get('animations')
    mesh, = doc['meshes']
    p, = mesh['primitives']
    assert mesh['name']==name and 'TEXCOORD_0' in p['attributes']
    a = doc['accessors'][p['attributes']['POSITION']]
    w,h,d = sizes[name]
    assert np.allclose([a['min'],a['max']],[[-w/2,0,-d/2],[w/2,h,d/2]],atol=1e-6)
    material, = doc['materials']
    m = material['pbrMetallicRoughness']
    assert m['metallicFactor']==0 and abs(m['roughnessFactor']-.62)<.001
    assert 'baseColorTexture' in m and material.get('alphaMode','OPAQUE')=='OPAQUE'
    img, = doc['images']
    offset = 28+length+doc['bufferViews'][img['bufferView']].get('byteOffset',0)
    assert struct.unpack_from('>II',data,offset+16)==(1024,1024)
    assert doc['accessors'][p['indices']]['count'] < 6000
    print('Verified',name,doc['accessors'][p['indices']]['count']//3,flush=True)

for name,(w,h,d) in sizes.items():
    if name.startswith('cell'):
        gate(name)
    elif name.startswith('tier'):
        cage()
    elif name.startswith('shackle'):
        chains(name.endswith('wall'))
    else:
        chair()
    xyz = np.array(verts)
    xyz = (xyz-xyz.min(0))/np.ptp(xyz,0)*[w,d,h]-[w/2,d/2,0]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(xyz.tolist(),[],faces)
    mesh.update()
    assert not mesh.validate() and min(p.area for p in mesh.polygons)>1e-9
    mesh.uv_layers.new().data.foreach_set('uv',np.asarray(coords,'f').ravel())
    # Blend face and vertex normals without adding tessellation.
    for p in mesh.polygons:
        p.use_smooth = True
    normals = [(p.normal*.64+mesh.vertices[i].normal*.36).normalized()
               for p in mesh.polygons for i in p.vertices]
    mesh.normals_split_custom_set(normals)
    mesh.materials.append(mat)
    obj = models[name] = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    obj.select_set(True)
    path = out/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB',
                              export_yup=True,export_animations=False)
    verify(path,name)
    obj.select_set(False)
    verts.clear()
    faces.clear()
    coords.clear()

if 'preview' in sys.argv:
    scene.world = bpy.data.worlds.new('Violet')
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value = (.055,.031,.064,1)
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 4
    scene.cycles.use_denoising = True
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = 'Standard'
    target = Vector((0,0,1))
    for pos,power,col in [((4,2,6),660,(1,.76,.5)),((-3,4,4),390,(.8,.77,1))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.color,lamp.data.size = power,col,5
        lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=target+Vector((5,5,5*2**.5*math.tan(math.radians(35)))))
    cam = scene.camera = bpy.context.object
    cam.rotation_euler = (target-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 6.6
    for i,obj in enumerate(models.values()):
        x = (i%5-2)*1.23 if i<5 else (i-6.5)*1.45
        y = -1.68 if i<5 else 1.68
        obj.location = ((x+y)/2**.5,(y-x)/2**.5,.44 if i in (5,6) else 0)
    # Preview-only flagstone floor for contact shadows and warm reflections.
    bpy.ops.mesh.primitive_plane_add(size=12,location=(0,0,-.002))
    floor = bpy.context.object
    ground = bpy.data.materials.new('Preview slate')
    floor.data.materials.append(ground)
    nodes = ground.node_tree
    tile = nodes.nodes.new('ShaderNodeTexImage')
    tile.image = bpy.data.images.load(str(root/'assets/textures/s2/flagstone_a_albedo.png'))
    for loop_uv in floor.data.uv_layers.active.data:
        loop_uv.uv *= 4
    bsdf = nodes.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .55
    shade = nodes.nodes.new('ShaderNodeMixRGB')
    shade.blend_type = 'MULTIPLY'
    shade.inputs[0].default_value = 1
    shade.inputs[2].default_value = (.48,.36,.54,1)
    nodes.links.new(tile.outputs[0],shade.inputs[1])
    nodes.links.new(shade.outputs[0],bsdf.inputs[0])
    for width in (960,480):
        scene.render.resolution_x,scene.render.resolution_y = width,int(width*.72)
        scene.render.filepath = str(scratch/f'ar110-{width}.png')
        bpy.ops.render.render(write_still=True)
        if width == 960:
            (out/'model-preview.png').write_bytes(Path(scene.render.filepath).read_bytes())
