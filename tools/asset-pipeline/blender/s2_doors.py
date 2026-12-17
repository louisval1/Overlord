"""AR-124. blender -b --factory-startup -t 8 -P tools/asset-pipeline/blender/s2_doors.py
Existing GLBs are the contract for node IDs, mesh IDs and world envelopes.
"""
import bpy, bmesh, json, struct, os, random, tempfile, zlib
import numpy as np
from pathlib import Path
from math import sin, cos, pi, sqrt, radians
from mathutils import Vector

root = Path(__file__).resolve().parents[3]
out = root/'assets/models/doors'
atlas = out/'s2_doors.png'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
signs = (-1,1)
models = {}

stone,wood,oak,iron,steel,green,gold,dark,raw = range(9)

def paint():
    # Brush fields in local face space. Border extension protects mip levels.
    colors = ['ae8884','bc5928','953731','433953','90829a','27696c','eda439','332239',
              'f69b50','92758a','c4a090','df7831','795768','ffc279','665475','ffce66']
    rand = np.random.default_rng(124)
    pixels = np.empty((1024,1024,3),dtype=np.uint8)
    y,x = np.clip((np.indices((256,256))-10)/235,0,1)
    def wash(u,v):
        a,b = np.floor(u).astype(int),np.floor(v).astype(int)
        h,k = u-a,v-b
        field = rand.uniform(-1,1,(256,256))
        return ((1-h)*((1-k)*field[a,b]+k*field[a,b+1])+
                h*((1-k)*field[a+1,b]+k*field[a+1,b+1]))
    for i,color in enumerate(colors):
        timber = i in (wood,oak,raw,11)
        u,v = x+.065*np.sin(9*y+2*i)+.026*np.sin(19*y+5*x),y
        if not timber:
            u,v = .65*x+.65*y,x-.72*y+.045*np.sin(6*x+i)
        strokes = sum(wash(u*f,v*f*r)*w for f,r,w in
                      [(4,1,.13),(15,.36,.12),(43,.21,.095),(122,.18,.07)])
        edge = np.minimum.reduce([x,y,1-x,1-y])
        value = .84+.24*y-.09*x+strokes-.26*np.exp(-edge*26)
        value += (.44+.19*wash(x*9,y*8))*np.exp(-((edge-.043)*69)**2)
        if timber:
            knot = np.hypot((x-.6)*.62,(y-.42)*3)
            value += .085*np.sin(47*u+3*np.exp(-knot*5))-.2*np.exp(-((knot-.09)*48)**2)
        if i in (gold,steel,iron,15,green):
            value += .31*np.exp(-((v-.18)*8)**2)+.19*np.sin(11*v)
        rgb = np.array(list(bytes.fromhex(color)))
        tile = value[:,:,None]*rgb + (value-1)[:,:,None]*[38,12,-25]
        a,b = i//4*256,i%4*256
        pixels[a:a+256,b:b+256] = np.clip(tile,9,255)
    def chunk(key,data):
        return struct.pack('>I',len(data))+key+data+struct.pack('>I',zlib.crc32(key+data))
    rows = b''.join(b'\0'+row.tobytes() for row in pixels[::-1])
    atlas.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,2,0,0,0))+
                      chunk(b'sRGB',b'\0')+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b''))

paint()
mat = bpy.data.materials.new('S2 Doors')
mat.use_backface_culling = True
tree = mat.node_tree
tex = tree.nodes.new('ShaderNodeTexImage')
tex.image = bpy.data.images.load(str(atlas))
shader = tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = .72
tree.links.new(tex.outputs[0],shader.inputs[0])

def pull(x,z,r,y):
    # Two closed faceted hoops, with a bright crown and shaded underside.
    for side in signs:
        start = len(verts)
        for i in range(12):
            a = i*pi/6
            for j in range(4):
                b = j*pi/2
                rho = r+.026*cos(b)
                verts.append(Vector((x+rho*cos(a),side*y+.021*sin(b),z+rho*sin(a))))
        for i in range(12):
            for j in range(4):
                faces.append([start+4*(k%12)+l%4 for k,l in
                              [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]])
                styles.append(15 if i in (1,2,5,10) else gold)

def prism(points,d,mat,y=0,b=0):
    # Convex cross section, bevel only the two exposed rims.
    n = len(points)
    cx,cz = (sum(a)/n for a in zip(*points))
    if mat==stone: mat = rng.choice([stone,stone,9,10])
    if mat==wood: mat = rng.choice([wood,wood,11])
    rings = []
    radii = [max(abs(p[k]-center) for p in points) for k,center in enumerate((cx,cz))]
    for side in signs:
        for inset in ([True,False] if b and side<0 else [False,True] if b else [False]):
            ring = []
            for x,z in points:
                if inset:
                    # Keep bevels narrow along tall planks.
                    x += min(.25,b/radii[0])*(cx-x)
                    z += min(.25,b/radii[1])*(cz-z)
                ring.append(len(verts))
                verts.append(Vector((x,y+side*(d/2-(b if b and not inset else 0)),z)))
            rings.append(ring)
    def face(ids,k):
        faces.append(ids)
        styles.append({stone:13,9:10,10:13,iron:14,wood:raw,11:raw,oak:11,
                       green:steel,gold:15,12:9}.get(mat,mat) if k>1 else mat)
    face(rings[0],1)
    face(rings[-1][::-1],1)
    for j,(a,c) in enumerate(zip(rings,rings[1:])):
        for i in range(n):
            face([a[i-1],c[i-1],c[i],a[i]],1.45 if b and j!=1 else .76)

def box(x,z,w,h,d,m,y=0,b=0,angle=0):
    prism([(x+a*cos(angle)-c*sin(angle),z+a*sin(angle)+c*cos(angle))
           for a,c in [(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]],d,m,y,b)

def disc(x,z,r,d,m,n=4):
    prism([(x+r*cos(i*2*pi/n),z+r*sin(i*2*pi/n)) for i in range(n)],d,m)

def arc(x,z,rx,rz,w,d,m,n,full=False):
    step = (2 if full else 1)*pi/n
    for i in range(n):
        gap = .009 if m==stone else 0
        pts = [(x+(rx+t)*cos(a),z+(rz+t)*sin(a)) for a,t in
               [(i*step+gap,0),(i*step+gap,w),((i+1)*step-gap,w),((i+1)*step-gap,0)]]
        prism(pts,d*(rng.uniform(.9,1) if m==stone else 1),m,b=.009 if m==stone else 0)

def pier(x,h,w,d):
    for i in range(5):
        box(x,h*(i+.5)/5,w,h/5-.006,d*rng.uniform(.73,.89),stone,b=.015)
    for z,t in [(.139,.278),(h-.075,.15)]:
        box(x,z,w+.022,t,d,stone,b=.012)

def frame(t):
    d = dict(normal=.24,secure=.266,vault=.366,double=.216,hidden=.242)[t]
    for x in ([-.94,0,.94] if t=='double' else [-.446,.446]):
        pier(x,1.945,.098 if t=='double' else .103,d)
        if t in ('secure','vault'):
            for z in (.33,1.73):
                box(x,z,.104,.126,d*.97,iron,b=.009)
                disc(x,z,.029,d,gold)
    for x in ([-.47,.47] if t=='double' else [0]):
        box(x,2.409,.93 if t=='double' else .989,.168,d*.68,stone,b=.012)
        for s in signs:
            box(x+s*.374,2.222,.181,.355,d*.67,stone,b=.01)
        arc(x,1.945,.391,.319,.133,d*.95,stone,7)
        prism([(x-.056,2.211),(x+.056,2.25),(x+.103,2.45),(x-.103,2.45)],d,12 if t=='vault' else 10,b=.017)
        box(x,2.475,.936 if t=='double' else .995,.05,d*.81,gold if t=='vault' else 9,b=.008)
        box(x,2.546,.94 if t=='double' else 1,.108,d*.94,14 if t=='vault' else 10,b=.019)
        if t=='vault':
            box(x,2.37,.12,.12,d+.001,green,angle=pi/4)
            disc(x,2.37,.045,d+.002,gold)

def hidden(state):
    if state=='open':
        frame('hidden')
        return
    for i in range(9):
        cuts = [-.5,-.25,.25,.5] if i%2 else [-.5,0,.5]
        for a,c in zip(cuts,cuts[1:]):
            box((a+c)/2,(i+.5)*.276,c-a,.276,rng.uniform(.191,.215),stone,b=.012)
    box(0,2.542,1,.116,.242,stone,b=.013)
    if state=='found':
        arc(0,1.72,.36,.36,.014,.219,dark,10)
        for s in signs:
            box(s*.367,.86,.014,1.72,.219,dark)
        for i in range(3):
            box(-.21+i*.054,1.35,.015,.19-i*.03,.222,steel,angle=-.4)
        box(-.24,1,.14,.23,.26,iron,b=.015)
        box(-.19,1.06,.045,.21,.33,gold,angle=-.59)
        disc(-.13,1.15,.053,.398,green)

def merrow():
    for s in signs:
        pier(.81*s,1.6,.35,.49)
    arc(0,1.6,.624,.624,.083,.39,gold,11)
    arc(0,1.6,.707,.707,.293,.45,stone,9)
    prism([(-.09,2.24),(.09,2.24),(.15,2.6),(-.15,2.6)],.467,stone,b=.018)
    box(0,2.445,.173,.173,.48,iron,b=.009,angle=pi/4)
    disc(0,2.445,.074,.486,gold,8)
    disc(0,2.445,.051,.49,green,8)
    for s in signs:
        for i in range(5):
            a,c = s*(i*.126+.003),s*(i*.126+.124)
            prism([(a,0),(c,0),(c,1.6+sqrt(.64**2-c*c)),(a,1.6+sqrt(.64**2-a*a))],.19,oak,b=.009)
        for z in (.29,1.68):
            box(s*.325,z,.61,.11,.225,iron,b=.012)
            for x in (.10,.53):
                disc(x*s,z,.026,.255,gold)
        box(.17*s,1.19,.21,.27,.25,green,b=.022,angle=pi/4)
        disc(.17*s,1.17,.059,.343,gold,8)
        pull(.17*s,1.054,.124,.155)

def leaf(t,state):
    vault = t=='vault'
    normal = t=='normal'
    swung = state in ('broken','open')
    split = state=='splintered'
    broken = state=='broken'
    start = len(verts)
    depth = .246 if vault else .092
    for i in range(8):
        a,c = -.389+i*.0975,-.2935+i*.0975
        loss = [.98,.56,.83,.42][i] if broken and i<4 else 0
        def crown(x):
            return (2.18 if t=='double' else 1.95+.34*sqrt(1-(x/.4)**2))-loss
        m = 14 if vault else wood if normal or t=='double' else oak
        if split and 1<i<6:
            lo,hi = [.72,.49,.65,.57][i-2],[1.59,1.81,1.54,1.68][i-2]
            prism([(a,.02),(c,.02),(c,lo),((a+c)/2,lo+.23),(a,lo-.08)],depth,m,b=.006)
            prism([(a,hi),((a+c)/2,hi-.22),(c,hi+.09),(c,crown(c)),(a,crown(a))],depth,m,b=.006)
        else:
            prism([(a,.02),(c,.02),(c,crown(c)),(a,crown(a))],depth,m,b=.006)
    if vault:
        for s in signs:
            height = 1.14 if broken and s<0 else 2.07
            box(s*.309,.02+height/2,.156,height,.27,iron,b=.012)
            box(s*.224,.02+height/2,.023,height,.279,gold)
            for i in range(3 if height<2 else 5):
                disc(.31*s,.26+i*.4,.034,.303,gold)
        for z in ([.133] if broken else [.133,1.96]):
            box(0,z,.77,.21,.284,gold,b=.012)
        if not split:
            disc(0,1.04,.302,.292,iron,16)
            pull(0,1.04,.224,.16)
            for i in range(3):
                box(0,1.04,.435,.042,.315,steel,angle=i*pi/3)
            disc(0,1.04,.095,.35,gold,8)
            disc(0,1.04,.048,.358,iron)
    else:
        for z in ([.29,1.73] if normal else [.21,.52,1.59,1.96] if t=='secure' else [.3,1.08,1.88]):
            if (state=='sealed' and .45<z<1.65) or (split and .8<z<1.7) or (broken and z>1.5): continue
            for s in signs if normal else [0]:
                w = .346 if normal else .77
                x = s*.21
                box(x,z,w,.115 if normal else .149,.122,iron,b=.009)
                for dx in (-.38,.38) if normal else (-.41,0,.41):
                    disc(x+w*dx,z,.022 if normal else .031,.15,gold)
        if not split:
            x = -.19 if normal else -.16
            box(x,1.18,.17,.17,.127,iron,b=.014,angle=pi/4)
            disc(x,1.16,.054,.19,gold,8)
            pull(x,1.036,.119,.082)
        if t=='secure':
            for s in signs:
                height = 1.19 if broken and s<0 else 2.14
                box(s*.335,.03+height/2,.077,height,.113,iron,b=.009)
            if not split:
                box(.13,1.15,.19,.19,.131,iron,b=.013,angle=pi/4)
                disc(.13,1.15,.062,.15,gold,8)
    if t=='secure' and state in ('closed','open'):
        box(0,1.426,.402,.196,.138,iron,b=.012)
        box(0,1.426,.334,.119,.145,dark)
        for i in range(-2,3):
            box(i*.062,1.426,.017,.158,.154,steel)
    if state=='sealed':
        for z in (.85,1.31):
            box(0,z,1,.185,.32,wood,b=.017)
            for s in signs:
                box(s*.32,z,.116,.275,.376,iron,b=.015)
                disc(s*.32,z,.04,.42,gold)
    if state=='dented':
        z=1.55 if vault else 1.28
        for r,d,m in [(.138,.294,steel if vault else raw),(.104,.302,dark)]:
            disc(.012,z,r,d if vault else d-.12,m,7)
        for s in signs:
            prism([(0,z),(.04*s,z+.02),(.17*s,z+.25*s)],.298 if vault else .174,dark)
    if state=='scarred':
        for z,a in [(1.37,-.21),(1.63,.21)]:
            box(0,z,.59,.114,.326 if vault else .19,steel if vault else gold,b=.009,angle=a)
            for s in signs:
                disc(.232*s,z+a*.232*s,.027,.345 if vault else .21,iron)
    if swung:
        for p in verts[start:]:
            x,y,z = p
            if normal and not broken:
                p.x,p.y = (.33 if x>=0 else -.33)-y,(x-(.39 if x>=0 else -.39))*1.28
            else:
                p.x,p.y = (.21 if vault else .315)+y,.39-x
                if broken:
                    p.y+=.14*(2.18-z) if vault else .06
                    p.x-=(.19 if vault else .08)*(2.18-z)
                    p.z-=.02 if vault else .55*(x-.39)
                    if vault: p.z+=.27*(.39-x)
        if t=='double':
            box(.38,2.077,.12,.2,.092,iron)

def build(name):
    t = next((k for k in ('double','secure','vault') if k in name),'normal')
    state = name.split('_')[-1]
    if name.startswith('hidden'):
        hidden(state)
    elif name=='merrow_door':
        merrow()
    elif name.startswith('barrier'):
        box(0,.075,1,.15,.2,stone,b=.016)
        for s in signs:
            box(s*.415,.325,.17,.35,.18,stone,b=.014)
    elif name=='door_double_frame':
        frame(t)
    else:
        if t!='double': frame(t)
        leaf(t,state)

def envelope(j):
    a=[j['accessors'][p['attributes']['POSITION']] for p in j['meshes'][0]['primitives']]
    return [Vector((fn(x[k][0] for x in a),-fn(x[k][2] for x in a),fn(x[k][1] for x in a)))
            for fn,k in [(min,'min'),(max,'max')]]

def export(path):
    name = path.stem
    data = path.read_bytes()
    old = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    lo,hi = envelope(old)
    for i in range(3):
        a,c = min(p[i] for p in verts),max(p[i] for p in verts)
        lower,upper = sorted((lo[i],hi[i]))
        for p in verts:
            p[i] = lower+(p[i]-a)*(upper-lower)/(c-a)
    mesh = bpy.data.meshes.new(old['meshes'][0]['name'])
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    mesh.update()
    uv = mesh.uv_layers.new()
    for f,key in zip(mesh.polygons,styles):
        axis = max(range(3),key=lambda i:abs(f.normal[i]))
        axes = [i for i in range(3) if i!=axis]
        coords = np.array([[verts[k][i] for i in axes] for k in f.vertices])
        coords = (coords-coords.min(axis=0))/np.maximum(np.ptp(coords,axis=0),1e-7)
        if rng.random()<.5: coords[:,0]=1-coords[:,0]
        for j,xy in zip(f.loop_indices,coords):
            uv.data[j].uv = ((np.array([key%4,key//4])*256+10.5+235*xy)/1024).tolist()
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    models[name]=obj
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    with tempfile.TemporaryDirectory() as tmp:
        file=Path(tmp)/'model.gltf'
        bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLTF_SEPARATE',use_selection=True,
                                  export_yup=True)
        j=json.loads(file.read_bytes())
        buf=(file.parent/j['buffers'][0].pop('uri')).read_bytes()
        for im in j['images']:
            png=atlas
            assert png.is_file()
            im['uri']=Path(os.path.relpath(png,path.parent)).as_posix()
    j['meshes'][0]['name']=old['meshes'][0]['name']
    assert j['nodes']==old['nodes'],j['nodes']
    assert all((a-b).length<.00001 for a,b in zip(envelope(j),(lo,hi)))
    assert len(j['materials'])==len(j['images'])==len(j['meshes'][0]['primitives'])==1
    pbr=j['materials'][0]['pbrMetallicRoughness']
    assert pbr['metallicFactor']==0 and 'baseColorTexture' in pbr
    assert 'TEXCOORD_0' in j['meshes'][0]['primitives'][0]['attributes']
    assert all(f.area>1e-10 for f in mesh.polygons)
    if name=='door_vault_open':
        assert all(f.normal.z>.99 for f in mesh.polygons if f.center.z>2.599)
    js=json.dumps(j,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    buf+=bytes(-len(buf)%4)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(buf),len(js),b'JSON')+js+
                     struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    assert len(mesh.loop_triangles)<2000
    print('Built',name,len(mesh.loop_triangles))

for path in sorted(out.rglob('*.glb')):
    verts,faces,styles=[],[],[]
    rng=random.Random(104)
    build(path.stem)
    export(path)

scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(.62,.58,.71)
scene.view_settings.view_transform='AgX'
scene.view_settings.exposure=.42
bpy.ops.object.camera_add()
cam=scene.camera=bpy.context.object
cam.rotation_euler=(radians(55),0,radians(135))
cam.data.type='ORTHO'
rot=cam.rotation_euler.to_matrix()
cam.location=rot@Vector((0,0,30))
for loc,power,col in [((4,3,6),2.7,(1,.76,.54)),((2,-4,4),1,(.87,.91,1))]:
    bpy.ops.object.light_add(type='SUN',location=loc)
    light=bpy.context.object
    light.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    light.data.energy=power
    light.data.angle=.45
    light.data.color=col

def flat(name,rgb):
    m=bpy.data.materials.new(name)
    tree=m.node_tree
    e=tree.nodes.new('ShaderNodeEmission')
    e.inputs[0].default_value=(*rgb,1)
    tree.links.new(e.outputs[0],tree.nodes.get('Material Output').inputs[0])
    return m

ink=flat('Lettering',(.98,.66,.32))
bpy.ops.mesh.primitive_plane_add(size=40,location=rot@Vector((0,0,-6)))
back=bpy.context.object
back.rotation_euler=cam.rotation_euler
back.data.materials.append(flat('Backdrop',(.028,.018,.034)))
back.visible_shadow=False
labels=[]
def sheet(rows,path):
    for o in list(models.values())+labels: o.hide_render=True
    width,height=len(rows[0])*2.64,len(rows)*3.72
    cam.data.ortho_scale=max(width,height)
    scene.render.resolution_x=int(width*88)
    scene.render.resolution_y=int(height*88)
    for r,row in enumerate(rows):
        for c,(name,title) in enumerate(row):
            x,y=(c+.5)*2.64-width/2,height/2-(r+.5)*3.72
            o=models[name]
            o.hide_render=False
            o.rotation_euler.z= -pi/2 if name in ('door_secure_open','door_vault_open','door_secure_broken','door_vault_broken','door_normal_broken') else 0
            o.location=rot@Vector((x,y+.32,0))-Vector((0,0,1.3))
            if 'double_leaf' in name:
                for a,s in [(models['door_double_frame'],0),(o,-1),(o,1)]:
                    clone=a.copy()
                    scene.collection.objects.link(clone)
                    labels.append(clone)
                    clone.hide_render=False
                    clone.location=o.location+Vector((s*.5,0,0))
                    clone.scale.x=s or 1
                o.hide_render=True
            bpy.ops.object.text_add(location=rot@Vector((x,y-1.53,3)))
            l=bpy.context.object
            labels.append(l)
            l.rotation_euler=cam.rotation_euler
            l.data.body=title
            l.data.align_x='CENTER'
            l.data.size=.22
            l.data.materials.append(ink)
    scene.render.filepath=str(path/'model-preview.png')
    bpy.ops.render.render(write_still=True)

rows=[]
for t in ['normal','secure','vault','double']:
    row=[]
    for state in ['closed','open','sealed','broken']:
        prefix={'normal':'door_','double':'door_double_leaf_'}.get(t,'door_'+t+'_')
        name=prefix+state
        if name=='door_broken': name='door_normal_broken'
        row.append(('barrier_foundation_1m','Foundation') if name=='door_vault_sealed'
                   else (name,t.title()+'  /  '+state))
    rows.append(row)
rows.append([('hidden_door_frame_'+s,'Hidden  /  '+s) for s in ['closed','found','open']]+[('merrow_door','Merrow Door')])
sheet(rows,out)
sheet([[('door_'+t+'_'+s,t.title()+'  /  '+s) for s in ['dented','splintered','scarred']]
       for t in ['normal','secure','vault']],out/'damage')


# Scratch proof at 56 px/m, looking down the lane between two rows.
for o in list(models.values())+labels:
    o.hide_render=True
cam.data.ortho_scale=10
scene.render.resolution_x=scene.render.resolution_y=560
for y,row in [(3,['door_closed','door_open','door_secure_closed','door_vault_open','merrow_door']),
              (0,['hidden_door_frame_closed','hidden_door_frame_open','door_vault_closed',
                  'door_secure_open','door_closed','hidden_door_frame_found']),
              (-1,['barrier_foundation_1m']*6)]:
    for i,name in enumerate(row):
        clone=models[name].copy()
        scene.collection.objects.link(clone)
        clone.hide_render=False
        clone.rotation_euler.z=0
        clone.location=(i-2.5+.5*(name=='merrow_door'),y,-1.2)
scene.render.filepath=str(Path(tempfile.gettempdir())/'ar124-zoom.png')
bpy.ops.render.render(write_still=True)

