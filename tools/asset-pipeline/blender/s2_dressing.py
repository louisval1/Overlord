"""AR-113. Blender -b --factory-startup -t 8 -P s2_dressing.py [-- preview]
Uses the pre-S2 kits from Git. Atlas and GLB pipeline adapted from s2_rooms.
Pass -- only preview to render existing GLBs without rebuilding.
Add zoom to render a game-scale comparison in the system temp directory.
"""
import bpy, bmesh, numpy as np
import json, struct, subprocess, sys
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
ROOMS = ROOT / 'assets/models'
BASE = '0917ea98117b65096494df2b1521927a8196dd96'
GROUPS = ['dressing','cosmetics','lamps']
# shadow, aubergine iron, lavender ashlar, limestone, walnut, oak, honey,
# cord, red velvet, bone, brass, gilt, enamel, lagoon, flame, rush mat
palette = '362138 58445e 927889 c7a08b 994326 c86a2a e98a35 e79c47 c01430 ffda94 f28a13 ffb51e 50aa85 43849c ffb222 c47b41'.split()
slots = dict(zip(['Soot','Wet slate','Hewn slate','Iron','Worn limestone','Heartwood',
    'Oak','Sepia','Brick','Vellum','Brass','Illuminated gilt','Verdigris','Still water',
    'Candle gold','Sawdust','Salvage 0','Salvage 1','Salvage 2','Salvage 3'],
    [0,1,2,2,3,4,5,7,8,9,10,11,12,13,14,15,5,4,6,8]))


def daubs(seed):
    """Layer soft, overlapping filbert marks with a slightly scalloped belly."""
    rng = np.random.default_rng(seed)
    field = np.zeros((256,256),'f')
    for radius,count,opacity in ((86,26,.88),(46,72,.54),(23,190,.31),(11,480,.15)):
        for _ in range(count):
            x,y = rng.integers(-10,266,2)
            r = int(radius*rng.uniform(.64,1.3))
            patch = np.s_[max(0,y-r):y+r+1,max(0,x-r):x+r+1]
            if x+r<=0 or y+r<=0:
                continue
            dy,dx = np.ogrid[max(-y,-r):min(256-y,r+1),max(-x,-r):min(256-x,r+1)]
            a = rng.uniform(-pi,pi)
            u = (dx*cos(a)+dy*sin(a))/r
            v = (dy*cos(a)-dx*sin(a))/r*rng.uniform(1.25,2.15)
            d = u*u+(v+.14*np.sin(4*u))**2+.065*np.cos(11*v+u)
            alpha = opacity*np.clip((1-d)*2.4,0,1)
            field[patch] += alpha*(rng.uniform(-1,1)-field[patch])
    return np.clip((field-field.mean())/field.std(),-2.3,2.3)


slots.update({'Pitted iron':2,'River stone':3,'Old copper':10,'Canal':13,
    'Reflected arch':9,'Lichen':15,'Bog moss':12,'Hemp.001':7,'Fired brick':4,
    'Deep folds':1,'Hemp':7,'Lit amber':14,'Canal dye.003':13})


def atlas():
    # Lay the brush marks over a plum ground. Keep the S2 library as subtle tooth.
    y,x = np.indices((256,256))/255
    out = np.ones((1024,1024,4),'f')
    glow = np.zeros_like(out)
    glow[:,:,3] = 1
    fields = {}
    for i,hexcode in enumerate(palette):
        kind = 'leather metal rock rock timber timber timber leather cloth wax metal metal metal rock wax cloth'.split()[i]
        if kind not in fields:
            img = bpy.data.images.load(str(ROOT/f'assets/textures/s2/{kind}_a_albedo.png'))
            img.scale(512,512)
            a = np.empty(512*512*4,'f')
            img.pixels.foreach_get(a)
            a = a.reshape(512,512,4)[:,:,:3].mean(2)**.45
            fields[kind] = np.clip((a-a.mean())/a.std(),-2,2)
        t = fields[kind][(i%2)*256:][:256,(i//2%2)*256:][:,:256]
        broad = daubs(1120+i)
        cool = daubs(2120+i)
        calm = .38 if i in (13,15) else 1
        stroke = calm*(.119*broad+.017*t)
        light = .73+.32*y+.13*x+stroke
        if i in (4,5,6):
            light += .052*np.sin(10*y+1.5*np.sin(5*x+i)+.55*cool)
        if i==8:
            light += .088*np.sin(17*x+2*y+.36*cool)
        if i in (10,11,12,2):
            light += .22*np.exp(-((y-.69+.06*cool)/.15)**2)
        # Round over each edge with an irregular band of reflected amber.
        edge = np.minimum.reduce([x,y,1-x,1-y])
        rim = np.exp(-((edge-.045+.009*broad)/.047)**2)
        rim *= (.28+.75*np.maximum(x,y)) * (.79+.17*cool)*calm
        base = np.array(list(bytes.fromhex(hexcode)))
        rgb = base*light[:,:,None]
        shade = np.clip(1.02-light+.06*cool,0,.56)
        rgb += shade[:,:,None]*[-38,-17,48]
        rgb += (cool*calm)[:,:,None]*[9,3,-10]
        rgb += (rim+.94*np.maximum(light-1.01,0))[:,:,None]*[106,73,29]
        if i in (10,11):
            # Little pools of reflected light with a bright four-point core.
            for px,py in ((.25,.73),(.68,.44),(.86,.82)):
                dx,dy=abs(x-px),abs(y-py)
                star=np.exp(-((dx**.62+dy**.62)/.188)**2)
                rgb += star[:,:,None]*[190,213,245]
        if i==14:
            core=np.exp(-((x-.5)/.36)**2-((y-.44)/.42)**2)
            rgb=np.stack([255+0*x,46+152*core+13*broad,5+86*core],2)
        tile = np.s_[i//4*256:i//4*256+256,i%4*256:i%4*256+256]
        out[tile][:,:,:3] = np.clip(rgb/255,0,1)**2.2
        if i==14:
            glow[tile] = out[tile]
        if i==11:
            glow[tile][:,:,:3] = out[tile][:,:,:3]*.085
    def png(data):
        import zlib
        def chunk(tag,raw):
            return struct.pack('>I',len(raw))+tag+raw+struct.pack('>I',zlib.crc32(tag+raw))
        data[:,:,:3] **= (1/2.2)
        # Store straight alpha, even for the water swatch.
        pixels = np.round(data[::-1]*255).astype('u1')
        # PNG Sub filtering preserves smooth gradients at lower package cost.
        pixels[:,1:] = pixels[:,1:] - pixels[:,:-1]
        scan = b''.join(b'\1'+row.tobytes() for row in pixels)
        return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,6,0,0,0))
                +chunk(b'IDAT',zlib.compress(scan))+chunk(b'IEND',b''))
    def swatches(used,name):
        copy=out.copy()
        for i in set(range(16))-used:
            copy[i//4*256:i//4*256+256,i%4*256:i%4*256+256]=[0,0,0,1]
        if name.startswith('banner_'):
            assert 11 in used
            # Original guild insignia alpha, with hammered gold leaf inside.
            sigil = name[7:]
            img = bpy.data.images.load(str(ROOMS/'cosmetics'/f'{name}_{sigil}.png'))
            img.scale(246,246)
            buf = np.empty(246*246*4,'f')
            img.pixels.foreach_get(buf)
            copy[768:,768:,:3] = copy[512:768,768:,:3]
            copy[768:,768:,3] = 0
            copy[773:1019,773:1019,3] = buf.reshape(246,246,4)[:,:,3]
        if name.startswith('moss'):
            copy[768:,:256,:3] *= [.76,.74,.24]
            copy[768:,768:,:3] *= [.50,1.36,.53]
            copy[256:512,768:,:3] *= [.42,1.05,.34]
        return png(copy)
    return swatches,png(glow)


def unpack(data):
    n = struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:20+n]),data[28+n:]


def read(g,b,index):
    a = g['accessors'][index]
    v = g['bufferViews'][a['bufferView']]
    dtype = {5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    return np.frombuffer(b,dtype,offset=v.get('byteOffset',0)+a.get('byteOffset',0),
        count=a['count']*dict(SCALAR=1,VEC3=3,VEC2=2)[a['type']]).reshape(a['count'],-1)


def pigment(name,label,mat):
    if name.startswith('banner_'):
        if mat==name[7:]:
            return 15
        return {'Oak':5,'Brass':11,'Wet slate':8,'Deep folds':8,'Soot':8,
                'Heartwood':8,'Fired brick':8}.get(mat,11)
    if name.startswith('moss'):
        return {'Bog moss':12,'Verdigris':15,'Lichen':7}[mat]
    if name=='wall_sconce':
        return {'Wet slate':10,'Hewn slate':11}.get(mat,slots[mat])
    if name=='lantern_string':
        return {'Deep folds':10,'Wet slate':11,'Soot':4}.get(mat,slots[mat])
    if name=='barrel_stack' and mat=='Pitted iron':
        return 1
    if name=='rug_red_wool' and mat=='Fired brick':
        return 4
    if name=='rug_patched' and mat=='Deep folds':
        return 8
    if name=='rug_canal_blue' and mat=='Verdigris':
        return 11
    if name=='mushrooms' and mat=='Fired brick':
        return 6
    if name in ('skull_wall','bone_niche') and mat=='Sepia':
        return 7
    if name=='hooded_statue' and mat=='Wet slate':
        return 0
    return slots[mat]


def sculpt(name,label,g,b,mesh):
    bm = bmesh.new()
    limits = []
    emblem = {}
    for p in mesh['primitives']:
        mat = g['materials'][p['material']]['name']
        col = pigment(name,label,mat)
        if mat=='Brass' and name in ('saint_merrow_shrine','candle_puddle'):
            col=14
        pts = read(g,b,p['attributes']['POSITION'])
        if col==15 and name.startswith('banner_'):
            for (x,y,z),(u,v) in zip(pts,read(g,b,p['attributes']['TEXCOORD_0'])):
                emblem[tuple((float(x),float(-z),float(y)))]=(u,1-v)
        vs = [bm.verts.new((x,-z,y)) for x,y,z in pts]
        for tri in read(g,b,p['indices']).reshape(-1,3):
            bm.faces.new([vs[j] for j in tri]).material_index = col
        limits.extend(tuple(v.co) for v in vs)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.dissolve_limit(bm,angle_limit=.001,verts=list(bm.verts),
        edges=list(bm.edges),delimit={'MATERIAL'})
    bm.normal_update()
    edges=[e for e in bm.edges if e.is_manifold and e.calc_length()>.105
           and e.calc_face_angle()>.78 and min(f.calc_area() for f in e.link_faces)>.008]
    if edges and not name.startswith(('banner','rug','puddle','moss')) and name not in (
            'barrel_stack','water_channel','skull_wall','stone_stairs'):
        bmesh.ops.bevel(bm,geom=sorted(edges,key=lambda e:-e.calc_length())[:48],offset=.014,segments=1,clamp_overlap=True)

    def disc(x,y,z,r,k,n=4,vertical=True):
        ring=[]
        for i in range(n):
            a=2*pi*i/n
            dx,dy=r*cos(a),r*sin(a)
            ring.append(bm.verts.new((x+dx,y,z+dy) if vertical else (x+dx,y+dy,z)))
        bm.faces.new(ring[::-1] if vertical else ring).material_index=k

    if name.startswith('banner_'):
        # Loose bullion fringe and a pair of embroidered corner flourishes.
        pointed=name[7:] in ('candle','key','hand','cracked_crown')
        for j in range(-11,12):
            x=j*.035
            z=abs(x)*.85 if pointed else (.42-abs(x))*.66
            y=.017*cos((x/.07+6)*pi/3)
            end=max(0,z-.07-.024*cos(j*2))
            pts=[(x-.013,y+.008,z+.023),(x+.013,y+.008,z+.023),
                 (x+.01,y+.018,end),(x-.01,y+.018,end)]
            bm.faces.new([bm.verts.new(p) for p in pts]).material_index=10+j%2
        for side in (-1,1):
            for x,z,r in ((.32,1.58,.056),(.26,1.61,.023),(.32,1.49,.021),(.31,.52,.045)):
                disc(side*x,.052,z,r,11)
    if name=='barrel_stack':
        for x,z in ((-.232,.227),(.232,.227),(0,.621)):
            for i in range(8):
                a=i*pi/4
                disc(x+.162*cos(a),.361,z+.162*sin(a),.011,11,6)
            disc(x+.05,.3701,z+.063,.036,4,8)
            disc(x+.05,.3702,z+.063,.021,10,6)
    if name=='bone_niche':
        # A gilt keystone and votive rays behind the skull.
        for i in range(13):
            a=(i+1)*pi/14
            x,z=.25*cos(a),.5+.25*sin(a)
            disc(x,.003,z,.027 if i%2 else .014,10)
        for i in range(7):
            a=(i+1)*pi/8
            disc(.409*cos(a),.203,.76+.409*sin(a),.041 if i==3 else .02,11)
    if name=='skull_wall':
        for j in range(4):
            for x in (-.43,-.15,.15,.43):
                disc(x,.2152,.045+j*.338,.022,10)
    if name in ('rug_red_wool','rug_canal_blue'):
        for s in (-1,1):
            for t in (-1,1):
                for j in range(3):
                    x=s*(max(v[0] for v in limits)-.32-.055*j)
                    disc(x,t*(.68-.053*j),.026,.046-.009*j,11,4,False)
    bm.normal_update()
    lights = []
    fire = {v for f in bm.faces if f.material_index==14 for v in f.verts}
    while fire:
        group = {fire.pop()}
        while more := {e.other_vert(v) for v in group for e in v.link_edges} & fire:
            group.update(more)
            fire -= more
        center = np.mean([v.co for v in group],0)
        if not any(np.linalg.norm(center-c)<.011 for c in lights):
            lights.append(center)
    # Two stacked tapers can have independent caps.
    merged = {}
    for c in lights:
        merged.setdefault(tuple(np.round(c[:2],2)),[]).append(c)
    lights = [np.mean(l,0) for l in merged.values()]
    for v in bm.verts:
        if any(f.material_index==14 for f in v.link_faces):
            c = min(lights,key=lambda p: np.linalg.norm(p-v.co))
            v.co.x = c[0]+1.24*(v.co.x-c[0])+.16*(v.co.z-c[2])
            v.co.y = c[1]+1.24*(v.co.y-c[1])
    low,high = np.min(limits,0),np.max(limits,0)
    pts = np.array([tuple(v.co) for v in bm.verts])
    for v,co in zip(bm.verts,low+(pts-pts.min(0))*(high-low)/np.maximum(np.ptp(pts,0),1e-9)):
        v.co = co
    lights.sort(key=lambda p:tuple(p))
    return bm,lights,emblem


def build(path,paint,mask):
    name = path.stem
    source = subprocess.check_output(['git','show',BASE+':'+path.relative_to(ROOT).as_posix()],cwd=ROOT)
    original,b = unpack(source)
    g = json.loads(json.dumps(original))
    assert not g.get('animations') and not any('matrix' in n for n in g['nodes'])
    g['asset'] = dict(version='2.0',generator='Undercroft S2 / Blender')
    g['accessors'],g['bufferViews'],g['textures'],g['images'] = [],[],[],[]
    blob = bytearray()

    def view(data):
        blob.extend(bytes(-len(blob)%4))
        g['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data)))
        blob.extend(data)
        return len(g['bufferViews'])-1

    def accessor(rows,kind):
        indices = kind=='SCALAR'
        a = np.asarray(rows,'<u2' if indices else '<f4')
        item = dict(bufferView=view(a.tobytes()),count=len(a),type=kind,componentType=5123 if indices else 5126)
        if kind=='VEC3':
            item.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        g['accessors'].append(item)
        return len(g['accessors'])-1

    def texture(data):
        g['textures'].append(dict(source=len(g['images'])))
        g['images'].append(dict(bufferView=view(data),mimeType='image/png'))
        return dict(index=len(g['textures'])-1)

    used=set()
    mat = dict(name='S2 '+name,doubleSided=True,
               pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.64))
    if any(m.get('alphaMode')=='BLEND' for m in original['materials']):
        mat['alphaMode']='BLEND'
    g['materials']=[mat]
    lamps = []
    for ni,node in enumerate(original['nodes']):
        mi = node['mesh']
        mesh = g['meshes'][mi]
        bm,lights,emblem = sculpt(name,node['name'],original,b,mesh)
        for x,y,z in lights:
            ext = 'KHR_lights_punctual'
            g['nodes'][ni].setdefault('children',[]).append(len(g['nodes']))
            g['nodes'].append(dict(name='Amber_%02d'%len(lamps),translation=[float(x),float(z),float(-y-.16)],
                extensions={ext:dict(light=len(lamps))}))
            lamps.append(dict(type='point',color=[1,.245,.024],intensity=285 if name=='wall_sconce' else (125 if name=='lantern_string' else 68),range=2.85))
        positions,normals,uv,indices = [],[],[],[]
        bm.normal_update()
        # Project each panel onto its longest grain axis. Keep UVs inside a padded swatch.
        coords = {}
        for f in bm.faces:
            u = max(f.edges,key=lambda e:e.calc_length())
            u = (u.verts[0].co-u.verts[1].co).normalized()
            if u.dot(Vector((1,.45,.9)))<0:
                u.negate()
            v = f.normal.cross(u)
            if v.dot(Vector((1,.45,.9)))<0:
                v.negate()
            a = np.array([(p.co.dot(u),p.co.dot(v)) for p in f.verts])
            span = np.maximum(np.ptp(a,0),.00001)
            a = (a-a.min(0))/span
            # Sample a smaller portion of the painting across slim timbers.
            # Anchor the crop on the illuminated rim and vary the brush imprint.
            if f.material_index!=14:
                extent = np.clip((span/span.max())**.65,.18,1.)
                extent *= np.clip(.59+span.max(),.65,1.)
                center = f.calc_center_median()
                bias = .5+.5*np.sin([center.x*12+center.y*9,center.z*18-center.x*6])
                a = a*extent+(1-extent)*np.where(bias>.4,1.,bias)
            coords[f] = dict(zip(f.verts,a))
        lookup = {}
        for tri in bm.calc_loop_triangles():
            a,bp,c=[l.vert.co for l in tri]
            if (bp-a).cross(c-a).length<1e-9 or tri[0].face.normal.length<.99:
                continue
            for l in tri:
                f,p = l.face,l.vert
                key = f,p
                if key not in lookup:
                    lookup[key]=len(positions)
                    x,y,z = p.co
                    positions.append((x,z,-y))
                    # Soften the normal across chamfers and barrel staves without
                    # rounding across disconnected trim or changing the silhouette.
                    near = [q.normal for q in p.link_faces if q.normal.dot(f.normal)>.45]
                    avg = sum(near,Vector()).normalized()
                    x,y,z = f.normal.lerp(avg,.82).normalized()
                    normals.append((x,z,-y))
                    k = f.material_index
                    used.add(k)
                    u,v = coords[f][p]*.957+.0215
                    if k==8 and emblem and p.co.z<1.85:
                        # One coherent velvet painting across the twelve hanging gores.
                        u,v=.5+p.co.x*1.08,.04+.49*p.co.z
                    if k==15 and emblem:
                        u,v=np.array(emblem[tuple(p.co)])*.96+.02
                    uv.append(((k%4+u)/4,1-(k//4+v)/4))
                indices.append(lookup[key])
        mesh['primitives']=[dict(attributes=dict(POSITION=accessor(positions,'VEC3'),
            NORMAL=accessor(normals,'VEC3'),TEXCOORD_0=accessor(uv,'VEC2')),
            indices=accessor(indices,'SCALAR'),material=0)]
        bm.free()
    mat['pbrMetallicRoughness']['baseColorTexture']=texture(paint(used,name))
    if lamps:
        g['extensionsUsed']=['KHR_lights_punctual']
        g['extensions']={'KHR_lights_punctual':dict(lights=lamps)}
        ext='KHR_materials_emissive_strength'
        g['extensionsUsed'].append(ext)
        mat['extensions']={ext:dict(emissiveStrength=5.5)}
        mat.update(emissiveTexture=texture(mask),emissiveFactor=[1,1,1])
    blob.extend(bytes(-len(blob)%4))
    g['buffers']=[dict(byteLength=len(blob))]
    j=json.dumps(g,separators=(',',':')).encode()
    j+=b' '*(-len(j)%4)
    data=struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(blob),len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN')+blob
    verify(original,b,*unpack(data),name)
    path.write_bytes(data)


def verify(old,b,g,data,name):
    assert [n['name'] for n in old['nodes']]==[n['name'] for n in g['nodes'] if 'mesh' in n]
    assert len(g['materials'])==1
    mat=g['materials'][0]
    assert mat.get('alphaMode','OPAQUE')==('BLEND' if name.startswith('banner_') else 'OPAQUE')
    assert mat['pbrMetallicRoughness']['metallicFactor']==0
    assert ('emissiveTexture' in mat)==('KHR_lights_punctual' in g.get('extensions',{}))
    for i,n in enumerate(old['nodes']):
        for key in ('mesh','rotation','scale','translation'):
            assert n.get(key)==g['nodes'][i].get(key)
    for im in g['images']:
        assert struct.unpack_from('>II',data,g['bufferViews'][im['bufferView']]['byteOffset']+16)==(1024,1024)
    def bounds(doc,buf):
        a=np.vstack([read(doc,buf,p['attributes']['POSITION']) for m in doc['meshes'] for p in m['primitives']])
        return np.array([a.min(0),a.max(0)])
    delta=np.max(abs(bounds(old,b)-bounds(g,data)))
    tris=0
    for before,m in zip(old['meshes'],g['meshes']):
        assert np.max(abs(bounds(dict(old,meshes=[before]),b)-bounds(dict(g,meshes=[m]),data)))<.0001
        p=m['primitives'][0]
        uv=read(g,data,p['attributes']['TEXCOORD_0'])
        idx=read(g,data,p['indices'])
        assert idx.max()<len(uv) and uv.min()>=0 and uv.max()<=1
        tris+=len(idx)//3
    lamps=len(g['nodes'])-len(old['nodes'])
    assert all(np.isfinite(read(g,data,i)).all() for i in range(len(g['accessors'])))
    print('CHECK',name,tris,lamps,round(float(delta),6),flush=True)
    assert tris<2000 and delta<.0001 and lamps==dict(candle_puddle=3,saint_merrow_shrine=3,shrine_candle_shelf=7,lantern_string=4,wall_sconce=1).get(name,0)


if 'only' not in sys.argv:
    textures=atlas()
    for folder in GROUPS:
        for path in sorted((ROOMS/folder).glob('*.glb')):
            build(path,*textures)

def preview(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=6
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new('Plum bounce')
    scene.world.color=(.48,.39,.5)
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type='ORTHO'
    cam.rotation_euler=Vector((1,-1,-.99)).to_track_quat('-Z','Y').to_euler()
    rot=cam.rotation_euler.to_matrix()
    cam.location=rot @ Vector((0,0,30))
    bpy.ops.mesh.primitive_plane_add(size=60,location=(0,0,-.004))
    floor=bpy.context.object
    stone=bpy.data.materials.new('Slate')
    shader=stone.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(.041,.026,.054,1)
    shader.inputs['Roughness'].default_value=.32
    floor.data.materials.append(stone)
    bpy.ops.object.light_add(type='SUN',location=(-4,4,8))
    fill=bpy.context.object
    fill.rotation_euler=Vector((.65,-1,-.84)).to_track_quat('-Z','Y').to_euler()
    fill.data.energy=1.65
    fill.data.angle=.65
    fill.data.color=(1,.83,.78)
    for pos,power,color in [((3,4,9),480,(1,.72,.49)),((1,-6,5),420,(1,.48,.21))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        obj=bpy.context.object
        obj.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
        obj.data.energy,obj.data.color,obj.data.size=power,color,9
    paths=sorted((ROOMS/folder).glob('*.glb'))
    if folder=='lamps' and 'zoom' in sys.argv:
        paths=[ROOMS/'dressing/bone_niche.glb',*paths,ROOMS/'cosmetics/banner_key.glb',
               ROOMS/'dressing/barrel_stack.glb',ROOMS/'dressing/candle_puddle.glb',
               ROOMS/'cosmetics/shrine_candle_shelf.glb']
    cols={'dressing':5,'cosmetics':5,'lamps':1}[folder]
    if folder=='lamps' and 'zoom' in sys.argv:
        cols=3
    rows=(len(paths)+cols-1)//cols
    width={'dressing':11.9,'cosmetics':12.3,'lamps':.69}[folder]
    if folder=='lamps' and 'zoom' in sys.argv:
        width=5.7
    height=rows*width/cols
    if folder=='cosmetics':
        paths[13],paths[16]=paths[16],paths[13]
    cam.data.ortho_scale=max(width,height)
    for i,path in enumerate(paths):
        bpy.ops.object.select_all(action='DESELECT')
        bpy.ops.import_scene.gltf(filepath=str(path))
        root=next(o for o in bpy.context.selected_objects if not o.parent)
        lift=.8 if path.stem in ('lantern_string','bone_wreath','hanging_chains') else 0
        points=[rot.transposed() @ (o.matrix_world @ v.co) for o in bpy.context.selected_objects if o.type=='MESH' for v in o.data.vertices]
        center=(np.max(points,0)+np.min(points,0))*.5
        x=((i%cols+.5)/cols-.5)*width-center[0]
        y=(.5-(i//cols+.5)/rows)*height-center[1]
        y-=lift*rot[2][1]
        root.location=rot @ Vector((x,y,-y*rot[2][1]/rot[2][2]))
        root.location.z+=lift
    scene.render.resolution_x=720 if folder=='lamps' else round(width*78)
    scene.render.resolution_y=round(scene.render.resolution_x*height/width)
    scene.render.resolution_percentage=100
    scene.render.filepath=str(ROOMS/folder/('preview.png' if folder=='cosmetics' else 'model-preview.png'))
    if folder=='lamps' and 'zoom' in sys.argv:
        import tempfile
        scene.render.resolution_x,scene.render.resolution_y=444,296
        scene.render.filepath=str(Path(tempfile.gettempdir())/'ar113-zoom.png')
    bpy.ops.render.render(write_still=True)


if 'preview' in sys.argv:
    for folder in GROUPS:
        if 'zoom' not in sys.argv or folder=='lamps':
            preview(folder)
