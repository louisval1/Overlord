"""AR-104. blender -b --factory-startup -P tools/asset-pipeline/blender/doors_style_d.py
Rebuild in place. Existing GLBs supply the exact edge envelopes and mesh IDs.
"""
import bpy, bmesh, json, struct, os, random, tempfile
from pathlib import Path
from math import sin, cos, pi, sqrt, radians
from mathutils import Vector

root = Path(__file__).resolve().parents[3]
out = root/'assets/models/doors'
textures = root/'assets/textures/style_d'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
signs = (-1,1)
materials = {}
models = {}

def material(key):
    if key not in materials:
        m = bpy.data.materials.new(key)
        m.use_backface_culling = True
        tree = m.node_tree
        t = tree.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(str(textures/(key+'_albedo.png')))
        p = tree.nodes.get('Principled BSDF')
        p.inputs['Roughness'].default_value = .66
        tree.links.new(t.outputs[0],p.inputs[0])
        materials[key] = m
    return materials[key]

# Albedo, linear tint, metres per repeat. All ironwork is two-sided.
stone = ('flagstone_a',(1,.97,.96),4)
wood = ('timber_b',(1,.68,.43),2.6)
oak = ('timber_a',(1,.93,.8),2.6)
iron = ('metal_a',(.29,.36,.48),2)
steel = ('metal_a',(1,1,1),2)
green = ('metal_a',(.22,1,1),2)
gold = ('metal_b',(1,.88,.69),2)
dark = ('metal_a',(.045,.037,.034),2)
raw = ('timber_b',(1,.93,.65),1.8)

def prism(points,d,mat,y=0,b=0):
    # Convex cross section, bevel only the two exposed rims.
    n = len(points)
    cx,cz = (sum(a)/n for a in zip(*points))
    u,v = rng.random(),rng.random()
    tone = rng.uniform(.74,1) if mat==stone else rng.uniform(.88,1)
    rings = []
    for side in signs:
        for inset in ([True,False] if b and side<0 else [False,True] if b else [False]):
            ring = []
            for x,z in points:
                if inset:
                    x += max(-b,min(b,cx-x))
                    z += max(-b,min(b,cz-z))
                ring.append(len(verts))
                verts.append(Vector((x,y+side*(d/2-(b if b and not inset else 0)),z)))
            rings.append(ring)
    def face(ids,k):
        faces.append(ids)
        styles.append((mat,u,v,tone*k))
    face(rings[0],1)
    face(rings[-1][::-1],1)
    for j,(a,c) in enumerate(zip(rings,rings[1:])):
        for i in range(n):
            face([a[i-1],c[i-1],c[i],a[i]],1.45 if b and j!=1 else .76)

def box(x,z,w,h,d,m,y=0,b=0,angle=0):
    prism([(x+a*cos(angle)-c*sin(angle),z+a*sin(angle)+c*cos(angle))
           for a,c in [(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]],d,m,y,b)

def disc(x,z,r,d,m,n=6):
    prism([(x+r*cos(i*2*pi/n),z+r*sin(i*2*pi/n)) for i in range(n)],d,m)

def arc(x,z,rx,rz,w,d,m,n,full=False):
    step = (2 if full else 1)*pi/n
    for i in range(n):
        gap = .009 if m==stone else 0
        pts = [(x+(rx+t)*cos(a),z+(rz+t)*sin(a)) for a,t in
               [(i*step+gap,0),(i*step+gap,w),((i+1)*step-gap,w),((i+1)*step-gap,0)]]
        prism(pts,d*(rng.uniform(.9,1) if m==stone else 1),m,b=.009 if m==stone else 0)

def pier(x,h,w,d):
    for i in range(6):
        box(x,h*(i+.5)/6,w,h/6-.002,d*rng.uniform(.73,.89),stone,b=.015)
    for z,t in [(.105,.21),(h-.075,.15),(h-.197,.046)]:
        box(x,z,w+.022,t,d,stone,b=.012)

def frame(t):
    d = dict(normal=.24,secure=.266,vault=.366,double=.216,hidden=.242)[t]
    for x in ([-.94,0,.94] if t=='double' else [-.446,.446]):
        pier(x,2.01,.098 if t=='double' else .086,d)
        if t in ('secure','vault'):
            for z in (.33,1.73):
                box(x,z,.104,.126,d*.97,iron,b=.009)
                disc(x,z,.029,d,gold)
    for x in ([-.47,.47] if t=='double' else [0]):
        box(x,2.398,.93 if t=='double' else .989,.19,d*.68,stone,b=.012)
        for s in signs:
            box(x+s*.374,2.244,.181,.33,d*.67,stone,b=.01)
        arc(x,2.01,.408,.277,.117,d*.95,stone,9)
        prism([(x-.056,2.25),(x+.056,2.25),(x+.086,2.45),(x-.086,2.45)],d,stone,b=.012)
        box(x,2.475,.936 if t=='double' else .995,.05,d*.81,stone,b=.008)
        box(x,2.546,.94 if t=='double' else 1,.108,d*.94,stone,b=.013)
        if t=='vault':
            box(x,2.37,.12,.12,d,green,angle=pi/4)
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
    arc(0,1.6,.624,.624,.083,.39,stone,15)
    arc(0,1.6,.707,.707,.293,.45,stone,13)
    prism([(-.09,2.24),(.09,2.24),(.15,2.6),(-.15,2.6)],.467,stone,b=.018)
    box(0,2.445,.173,.173,.48,iron,b=.009,angle=pi/4)
    disc(0,2.445,.074,.486,gold,8)
    disc(0,2.445,.051,.49,green,8)
    for s in signs:
        for i in range(5):
            a,c = s*(i*.126+.003),s*(i*.126+.124)
            prism([(a,0),(c,0),(c,1.6+sqrt(.64**2-c*c)),(a,1.6+sqrt(.64**2-a*a))],.19,oak,b=.009)
        for z in (.23,.48,1.56,1.82):
            box(s*.325,z,.61,.11,.225,iron,b=.012)
            for x in (.09,.33,.55):
                disc(x*s,z,.026,.255,gold)
        box(.17*s,1.19,.21,.27,.25,green,b=.022,angle=pi/4)
        disc(.17*s,1.17,.059,.343,gold,8)
        for f in signs:
            start=len(verts)
            arc(.17*s,1.054,.11,.11,.032,.042,gold,12,True)
            for p in verts[start:]:
                p.y+=f*.155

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
        top = 2.18
        if broken and i<4:
            top -= [.94,.65,.72,.41][i]
        m = green if vault else wood if normal or t=='double' else oak
        if split and 1<i<6:
            lo,hi = [.72,.49,.65,.57][i-2],[1.59,1.81,1.54,1.68][i-2]
            prism([(a,.02),(c,.02),(c,lo),((a+c)/2,lo+.23),(a,lo-.08)],depth,m,b=.006)
            prism([(a,hi),((a+c)/2,hi-.22),(c,hi+.09),(c,top),(a,top)],depth,m,b=.006)
        else:
            box((a+c)/2,(top+.02)/2,c-a,top-.02,depth,m,b=.006)
    if vault:
        for s in signs:
            box(s*.309,1.1,.156,2.16,.27,iron,b=.012)
            box(s*.224,1.1,.023,2.1,.279,gold)
            for i in range(7):
                disc(.31*s,.26+i*.28,.034,.303,gold)
        for z in (.133,2.06):
            box(0,z,.77,.21,.284,steel,b=.012)
        if not split:
            disc(0,1.04,.302,.292,iron,16)
            arc(0,1.04,.203,.203,.048,.316,gold,12,True)
            for i in range(3):
                box(0,1.04,.435,.042,.327,green,angle=i*pi/3)
            disc(0,1.04,.095,.35,gold,8)
            disc(0,1.04,.048,.358,iron)
    else:
        for z in ([.32,1.84] if normal else [.21,.52,1.59,1.96] if t=='secure' else [.3,1.08,1.88]):
            if (split and .8<z<1.7) or (broken and z>1.5): continue
            for s in signs if normal else [0]:
                w = .346 if normal else .77
                x = s*.21
                box(x,z,w,.084 if normal else .149,.122,iron,b=.009)
                for dx in (-.38,.38) if normal else (-.41,-.14,.14,.41):
                    disc(x+w*dx,z,.022 if normal else .031,.15,gold)
        if not split:
            for x in ([-.093,.093] if normal else [-.264]):
                box(x,1,.115,.202,.127,iron,b=.014)
                disc(x,1.01,.046,.15,gold,8)
        if t=='secure':
            for s in signs:
                height = 1.19 if broken and s<0 else 2.14
                box(s*.335,.03+height/2,.077,height,.113,iron,b=.009)
            if not split:
                box(0,1.15,.25,.25,.131,iron,b=.013,angle=pi/4)
                disc(0,1.15,.062,.15,gold,8)
    if t=='secure' and state in ('closed','open','sealed'):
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
    keys = list(dict.fromkeys(s[0][0] for s in styles))
    for k in keys: mesh.materials.append(material(k))
    uv = mesh.uv_layers.new()
    color = mesh.color_attributes.new('Wear','BYTE_COLOR','CORNER')
    mesh.update()
    for f,((key,tint,size),u,v,k) in zip(mesh.polygons,styles):
        f.material_index = keys.index(key)
        axis = max(range(3),key=lambda i:abs(f.normal[i]))
        for j in f.loop_indices:
            x,y,z = verts[mesh.loops[j].vertex_index]
            uv.data[j].uv = (u+(y if axis==0 else x)/size,v+(y if axis==2 else z)/size)
            damp = min(1,.59+z*1.18)
            if key=='flagstone_a':
                if z<.37: damp *= .91+.08*sin(38*x+12*y)
                tint = (.72,.84,.49) if z<.15 else (1,.97,.96)
            color.data[j].color = (*[min(1,c*k*damp) for c in tint],1)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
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
                                  export_vertex_color='ACTIVE',export_yup=True)
        j=json.loads(file.read_bytes())
        buf=(file.parent/j['buffers'][0].pop('uri')).read_bytes()
        for im in j['images']:
            png=textures/Path(im['uri']).name
            assert png.is_file()
            im['uri']=Path(os.path.relpath(png,path.parent)).as_posix()
    j['meshes'][0]['name']=old['meshes'][0]['name']
    assert j['nodes']==old['nodes'],j['nodes']
    assert all((a-b).length<.00001 for a,b in zip(envelope(j),(lo,hi)))
    assert all('COLOR_0' in p['attributes'] for p in j['meshes'][0]['primitives'])
    js=json.dumps(j,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    buf+=bytes(-len(buf)%4)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(buf),len(js),b'JSON')+js+
                     struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    print('Built',name,len(mesh.loop_triangles))

for path in sorted(out.rglob('*.glb')):
    verts,faces,styles=[],[],[]
    rng=random.Random(104)
    build(path.stem)
    export(path)

# Reproduce glTF COLOR_0 multiplication in Cycles.
for m in materials.values():
    tree=m.node_tree
    mix=tree.nodes.new('ShaderNodeMixRGB')
    mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=1
    attr=tree.nodes.new('ShaderNodeVertexColor')
    attr.layer_name='Wear'
    tree.links.new(attr.outputs[0],mix.inputs[1])
    tree.links.new(tree.nodes.get('Image Texture').outputs[0],mix.inputs[2])
    tree.links.new(mix.outputs[0],tree.nodes.get('Principled BSDF').inputs[0])

scene.render.engine='CYCLES'
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(1.12,1.12,1.23)
scene.view_settings.view_transform='AgX'
scene.view_settings.exposure=1.24
bpy.ops.object.camera_add()
cam=scene.camera=bpy.context.object
cam.rotation_euler=(radians(55),0,radians(135))
cam.data.type='ORTHO'
rot=cam.rotation_euler.to_matrix()
cam.location=rot@Vector((0,0,30))
for loc,power,col in [((4,3,6),4.3,(1,.76,.54)),((2,-4,4),2,(.87,.91,1))]:
    bpy.ops.object.light_add(type='SUN',location=loc)
    light=bpy.context.object
    light.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    light.data.energy=power
    light.data.angle=.45
    light.data.color=col

def flat(name,rgb):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    e=tree.nodes.new('ShaderNodeEmission')
    e.inputs[0].default_value=(*rgb,1)
    tree.links.new(e.outputs[0],tree.nodes.get('Material Output').inputs[0])
    return m

ink=flat('Lettering',(.98,.66,.32))
bpy.ops.mesh.primitive_plane_add(size=40,location=rot@Vector((0,0,-6)))
back=bpy.context.object
back.rotation_euler=cam.rotation_euler
back.data.materials.append(flat('Backdrop',(.036,.039,.047)))
back.visible_shadow=False
labels=[]
def sheet(rows,path):
    for o in list(models.values())+labels: o.hide_render=True
    width,height=len(rows[0])*2.64,len(rows)*3.72
    cam.data.ortho_scale=max(width,height)
    scene.render.resolution_x=int(width*150)
    scene.render.resolution_y=int(height*150)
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
            l.data.size=.15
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
