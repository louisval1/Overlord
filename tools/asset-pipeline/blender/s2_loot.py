"""AR-115. blender -b --factory-startup -t 8 -P tools/asset-pipeline/blender/s2_loot.py
Append -- preview to render the sheets and a temporary game-scale proof.
Uses the original GLBs in git for names and dimensional contracts.
"""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/loot"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


import bmesh, subprocess, sys, tempfile
import numpy as np
from math import sqrt
BASE = '0917ea98117b65096494df2b1521927a8196dd96'
palette = '392039 59405e cabddd c7a08b 994326 cd6627 e98a35 e9a353 d4142b ffda94 d46b16 ffb51e 41ad93 3198aa ffb222 c47b41'.split()
black,slate,silver,edge,dark,oak,ink,rope,red,paper,gold,honey,teal,sea,fire,cloth = range(16)
amber = fire
items = []
# Gouache and GLB packing adapted from s2_rooms.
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


def atlas():
    # Lay the brush marks over a plum ground. Keep the S2 library as subtle tooth.
    y,x = np.indices((256,256))/255
    out = np.ones((1024,1024,4),'f')
    glow = np.zeros_like(out)
    glow[:,:,3] = 1
    fields = {}
    for i,hexcode in enumerate(palette):
        kind = 'leather metal metal rock timber timber timber leather cloth wax metal metal metal rock wax cloth'.split()[i]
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
            light += .083*np.sin(15*x+2*y+.36*cool)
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
            rgb=np.stack([255+0*x,74+145*core+18*broad,5+86*core],2)
        tile = np.s_[i//4*256:i//4*256+256,i%4*256:i%4*256+256]
        out[tile][:,:,:3] = np.clip(rgb/255,0,1)**2.2
        if i==14:
            glow[tile] = out[tile]
        if i==11:
            glow[tile][:,:,:3] = out[tile][:,:,:3]*.03
    def png(data):
        import zlib
        def chunk(tag,raw):
            return struct.pack('>I',len(raw))+tag+raw+struct.pack('>I',zlib.crc32(tag+raw))
        data[:,:,:3] **= (1/2.2)
        # Store straight alpha.
        pixels = np.round(data[::-1]*255).astype('u1')
        # PNG Sub filtering preserves smooth gradients at lower package cost.
        pixels[:,1:] = pixels[:,1:] - pixels[:,:-1]
        scan = b''.join(b'\1'+row.tobytes() for row in pixels)
        return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,6,0,0,0))
                +chunk(b'IDAT',zlib.compress(scan))+chunk(b'IEND',b''))
    def swatches(used):
        copy=out.copy()
        for i in set(range(16))-used:
            copy[i//4*256:i//4*256+256,i%4*256:i%4*256+256]=[0,0,0,1]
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


verts, faces, colors = [], [], []
# Blender +Y becomes glTF -Z. Work in local XY for panels.
I = Matrix.Identity(3)
front = Matrix.Rotation(-pi/2, 3, 'X')
side = Matrix.Rotation(pi/2, 3, 'Z')


def face(points, mat):
    faces.append(points)
    colors.append(mat)


def solid(p, outline, depth, mat, rot=I):
    start = len(verts)
    n = len(outline)
    for h in (-depth/2, depth/2):
        verts.extend(Vector(p) + rot @ Vector((x, y, h)) for x, y in outline)
    a = list(range(start, start+n))
    face(a[::-1], mat)
    face([i+n for i in a], mat)
    for i, j in zip(a, a[1:]+a[:1]):
        face([i, j, j+n, i+n], mat)


def box(x, y, z, w, d, h, mat, cut=0, rot=I):
    a, b, c = w/2, d/2, cut
    shape = [(-a,-b),(a,-b),(a,b),(-a,b)]
    if c:
        shape = [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),
                 (a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]
    solid((x,y,z), shape, h, mat, rot)


def panel(x,y,z,w,h,d,mat,c=0):
    box(x,y,z,w,h,d,mat,c,front)


def circle(r,n):
    return [(r*cos(i*2*pi/n), r*sin(i*2*pi/n)) for i in range(n)]


def disc(x,y,z,r,d,mat,n=12,rot=front):
    solid((x,y,z),circle(r,n),d,mat,rot)




def rod(a, b, r, mat, n=5):
    a, b = Vector(a), Vector(b)
    disc(*((a+b)/2), r, (a-b).length, mat, n,
         (b-a).to_track_quat('Z', 'Y').to_matrix())


def taper(x,y,z,r,h,mat,tip=.002,n=6):
    start = len(verts)
    for radius, level in ((r,z),(tip,z+h)):
        verts.extend(Vector((x+a,y+b,level)) for a,b in circle(radius,n))
    base = list(range(start,start+n))
    face(base[::-1],mat)
    face([i+n for i in base],mat)
    for i,j in zip(base,base[1:]+base[:1]):
        face([i,j,j+n,i+n],mat)


def save(name):
    path = OUT / (name+'.glb')
    source = subprocess.check_output(['git','show',BASE+':'+path.relative_to(ROOT).as_posix()],cwd=ROOT)
    original,b = unpack(source)
    assert len(original['nodes'])==1 and not original.get('animations')
    old = np.vstack([read(original,b,p['attributes']['POSITION']) for p in original['meshes'][0]['primitives']])
    target = old[:,[0,2,1]]*[1,-1,1]
    bm = bmesh.new()
    points = [bm.verts.new(v) for v in verts]
    for face_indices,m in zip(faces,colors):
        bm.faces.new([points[j] for j in face_indices]).material_index=m
    bm.normal_update()
    for threshold in (.073,.15,.24,.4,10):
        test = bm.copy()
        chosen = [e for e in test.edges if max(q.calc_length() for f in e.link_faces for q in f.edges)>threshold and e.calc_face_angle()>.86
                  and min(q.calc_length() for f in e.link_faces for q in f.edges)>.014]
        if chosen:
            bmesh.ops.bevel(test,geom=chosen,offset=.006,segments=1,clamp_overlap=True)
        if sum(len(f.verts)-2 for f in test.faces)<2000:
            bm.free()
            bm=test
            break
        test.free()
    raw=np.array([tuple(v.co) for v in bm.verts])
    scale=np.ptp(target,0)/np.ptp(raw,0)
    shift=target.min(0)-raw.min(0)*scale
    for v,p in zip(bm.verts,raw*scale+shift):
        v.co=p
    lights=[np.array(c)*scale+shift for c in flames]
    used=set(colors)
    verts.clear()
    faces.clear()
    colors.clear()
    flames.clear()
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

    mat = dict(name='S2 '+name,doubleSided=True,pbrMetallicRoughness=dict(
        baseColorTexture=texture(paint(used)),metallicFactor=0,roughnessFactor=.64))
    if any(m.get('alphaMode')=='BLEND' for m in original['materials']):
        mat['alphaMode']='BLEND'
    g['materials']=[mat]
    lamps = []
    for ni,node in enumerate(original['nodes']):
        mi = node['mesh']
        mesh = g['meshes'][mi]

        for x,y,z in lights:
            ext = 'KHR_lights_punctual'
            g['nodes'][ni].setdefault('children',[]).append(len(g['nodes']))
            g['nodes'].append(dict(name='Amber_%02d'%len(lamps),translation=[float(x),float(z),float(-y-(.17 if "lantern" in name else .115))],
                extensions={ext:dict(light=len(lamps))}))
            lamps.append(dict(type='point',color=[1,.32,.048],intensity=120 if 'lantern' in name else 65,range=1.45))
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
                    u,v = coords[f][p]*.957+.0215
                    uv.append(((k%4+u)/4,1-(k//4+v)/4))
                indices.append(lookup[key])
        mesh['primitives']=[dict(attributes=dict(POSITION=accessor(positions,'VEC3'),
            NORMAL=accessor(normals,'VEC3'),TEXCOORD_0=accessor(uv,'VEC2')),
            indices=accessor(indices,'SCALAR'),material=0)]
        bm.free()
    if lamps:
        g['extensionsUsed']=['KHR_lights_punctual']
        g['extensions']={'KHR_lights_punctual':dict(lights=lamps)}
    if lamps:
        ext='KHR_materials_emissive_strength'
        g['extensionsUsed'].append(ext)
        mat['extensions']={ext:dict(emissiveStrength=5.5)}
    if lamps or honey in used:
        mat.update(emissiveTexture=texture(mask),emissiveFactor=[1,1,1])
    blob.extend(bytes(-len(blob)%4))
    g['buffers']=[dict(byteLength=len(blob))]
    j=json.dumps(g,separators=(',',':')).encode()
    j+=b' '*(-len(j)%4)
    data=struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(blob),len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN')+blob
    verify(original,b,*unpack(data),name)
    path.write_bytes(data)
    items.append(path)


def verify(old,b,g,data,name):
    assert [n['name'] for n in old['nodes']]==[n['name'] for n in g['nodes'] if 'mesh' in n]
    assert len(g['materials'])==1
    pbr=g['materials'][0]['pbrMetallicRoughness']
    assert pbr['metallicFactor']==0 and pbr['roughnessFactor']==.64
    assert 'alphaMode' not in g['materials'][0]
    assert g['nodes'][0]['mesh']==old['nodes'][0]['mesh']
    for im in g['images']:
        assert struct.unpack_from('>II',data,g['bufferViews'][im['bufferView']]['byteOffset']+16)==(1024,1024)
    def bounds(doc,buf):
        a=np.vstack([read(doc,buf,p['attributes']['POSITION']) for m in doc['meshes'] for p in m['primitives']])
        return np.array([a.min(0),a.max(0)])
    delta=np.max(abs(bounds(old,b)-bounds(g,data)))
    tris=0
    for m in g['meshes']:
        p=m['primitives'][0]
        uv=read(g,data,p['attributes']['TEXCOORD_0'])
        idx=read(g,data,p['indices'])
        assert idx.max()<len(uv) and uv.min()>=0 and uv.max()<=1
        tris+=len(idx)//3
    lamps=len(g['nodes'])-len(old['nodes'])
    assert all(np.isfinite(read(g,data,i)).all() for i in range(len(g['accessors'])))
    print('CHECK',name,tris,lamps,round(float(delta),6),flush=True)
    assert tris<2000 and delta<.0001 and lamps=={'carry_candlesticks':2,'carry_lantern':1}.get(name,0)


paint,mask=atlas()
flames=[]
base=OUT
def stack(x,y,z,r,h,m,n=10):
    disc(x,y,z+h/2,r,h,m,n,I)


def turn(start,x,y,a):
    pivot = Vector((x,y,0))
    for i in range(start,len(verts)):
        verts[i] = pivot + Matrix.Rotation(a,3,'Z') @ (verts[i]-pivot)


def volume(x,y,z,j,book,top):
    start = len(verts)
    m = [teal,red,dark,slate][j%4]
    if book:
        box(x,y,z+.06,.4,.27,.094 if top else .12,paper)
        for t in ((.007,.113) if top else (.007,)):
            box(x,y,z+t,.43,.29,.014,m)
        box(x,y+.136,z+.06,.43,.026,.11,m)
        for dx in (-.15,.15):
            box(x+dx,y+.15,z+.06,.025,.007,.11,gold)
        if top: box(x,y,z+.121,.105,.105,.006,gold,rot=Matrix.Rotation(.785,3,'Z'))
    else:
        box(x,y,z+.075,.44,.32,.15,m,.045)
        box(x,y+.148,z+.078,.375,.035,.017,black)
        for dx in (-.123,.123):
            box(x+dx,y,z+.075,.032,.342,.154,rope)
    if top and not book:
        for dx in (-.184,.184):
            box(x+dx,y,z+.151,.019,.26,.005,honey)
        for dy in (-.094,0,.094):
            box(x,y+dy,z+.152,.059,.059,.005,honey,rot=Matrix.Rotation(.785,3,'Z'))
    turn(start,x,y,(-1)**j*.105)


def piles(level,kind):
    for i,(x,y) in enumerate([(0,0),(.23,.18),(-.23,.18),(0,-.22)][:level+1]):
        if level and i==0:
            x,y = .23,-.2
        if i==3:
            x = -.23
        count = level+1+(i==0)
        if kind==0:
            h = .065*count
            taper(x,y,0,.218,h,gold,.115,10)
            for j,(dx,dy) in enumerate(circle(.143,5)):
                height=h*(.39+.12*(j%3))
                stack(x+dx,y+dy,h*.43,.065,height,gold,7)
                stack(x+dx,y+dy,h*.43+height-.019,.072,.017,honey,7)
            if i%2:
                for j in range(3):
                    stack(x,y,h+j*.024,.09,.024,[honey,gold,honey][j],8)
            else:
                stack(x,y,h,.158,.025,silver)
                stack(x,y,h+.025,.118,.008,gold)
                stack(x,y,h+.033,.096,.006,silver)
            for j,(a,b) in enumerate(circle(.166,5)):
                stack(x+a,y+b,h*(.82+.12*(j%3)),.042,.018,honey,5)
            # A four-point glint perched on the foremost mint stack.
            z=h*.94+.019
            for j in range(8):
                a=j*pi/4
                r=.018 if j%2 else .064
                verts.append(Vector((x+.044+r*cos(a),y+.178,z-.026+r*sin(a))))
            face(list(range(len(verts)-8,len(verts)))[::-1],paper)
            if i%2:
                taper(x,y,h+.072,.061,.042,red,.029,6)
        else:
            for j in range(count):
                volume(x,y,j*(.12 if kind==2 else .15),j+i,kind==2,j==count-1)
            if kind==1 and i==1:
                # Stoppered cordial, tucked beside the taller bundle.
                z=count*.15+.002
                taper(x,y,z,.046,.072,sea,.067,8)
                taper(x,y,z+.072,.067,.033,sea,.023,8)
                stack(x,y,z+.105,.034,.018,honey,8)
                stack(x,y,z+.123,.022,.02,oak,8)
            if kind==2 and i%2:
                z=count*.12+.006
                box(x,y,z,.238,.166,.008,paper)
                for s in (-1,1):
                    rod((x+s*.116,y-.08,z+.005),(x,y,z+.006),.004,ink,4)
                stack(x,y+.041,z+.006,.032,.014,red,7)
                # Ward and bow of a little brass key on the letter.
                stack(x+.077,y,z+.007,.032,.016,honey,8)
                stack(x+.077,y,z+.023,.014,.002,dark,6)
                box(x+.012,y,z+.016,.112,.016,.015,honey)
                box(x-.04,y+.012,z+.016,.018,.032,.015,honey)
            if kind==2 and i%2==0:
                z = count*.12+.004
                stack(x,y,z,.11,.026,gold,8)
                taper(x,y,z+.026,.047,.085,gold,.078)
                taper(x,y,z+.111,.078,.066,teal,.114)
                taper(x,y,z+.177,.114,.066,teal,.03)
                stack(x,y,z+.243,.04,.033,honey,6)
                stack(x,y,z+.168,.119,.019,gold,6)
                for a,b in circle(.114,6):
                    taper(x+a,y+b,z+.156,.014,.046,red,.004,4)


for k,folder in enumerate(('coin_and_plate','goods_and_cloth','relics_and_books')):
    OUT = base / folder
    OUT.mkdir(exist_ok=True)
    for level,label in enumerate(('small','medium','large','vault')):
        piles(level,k)
        save('pile_'+label)
OUT = base


def ring(x,y,z,r,t,m,rotation=I,n=16):
    start = len(verts)
    for a,b in circle(1,n):
        for u,v in circle(t,6):
            verts.append(Vector((x,y,z))+rotation @ Vector(((r+u)*a,(r+u)*b,v)))
    for i in range(n):
        for j in range(6):
            face([start+6*(k%n)+l%6 for k,l in
                  [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]],m)


for z,a,b,h in [(0,.13,.195,.08),(.08,.195,.176,.15),(.23,.176,.067,.103),(.333,.067,.124,.089)]:
    taper(0,0,z,a,h,rope,b,11)
for x,y in circle(.088,7):
    taper(x,y,.36,.009,.07,rope,.041,5)
stack(0,0,.422,.058,.003,dark,9)
for z in (.33,.352):
    ring(0,0,z,.079,.014,dark,n=10)
rod((0,.08,.35),(.047,.145,.24),.012,dark)
rod((0,.08,.35),(-.04,.127,.27),.012,dark)
disc(0,.169,.2,.058,.042,red,10)
disc(0,.194,.2,.037,.012,honey,4)
save('carry_sack')

axle = Matrix.Rotation(pi/2,3,'Y')
box(0,0,.095,.44,.26,.19,dark,.012)
disc(0,0,.18,.131,.434,oak,12,axle)
for x in (-.164,.164):
    disc(x,0,.18,.138,.044,slate,12,axle)
    box(x,0,.093,.044,.276,.186,slate)
    for z in (.04,.15,.22):
        disc(x,.139,z,.012,.009,gold,6)
box(0,0,.18,.45,.28,.025,gold)
panel(0,.15,.17,.08,.103,.021,honey,.014)
disc(0,.163,.17,.014,.01,black,7)
for s in (-1,1):
    disc(s*.222,0,.119,.047,.007,gold,4,axle)
    disc(s*.226,0,.119,.025,.006,red,4,axle)
for x in (-.164,.164):
    for a,b in circle(.14,12)[:7]:
        rod((x,a,.18+b),(x,a*1.06,.18+b*1.06),.011,honey)
box(0,0,.026,.45,.28,.022,gold)
save('carry_chest_small')

panel(0,0,.18,.46,.36,.044,dark)
panel(0,.023,.18,.448,.348,.018,gold)
panel(0,.034,.18,.402,.302,.01,teal)
disc(-.104,.041,.244,.047,.005,honey)
for x,y,w,h,m in [(.056,.048,.26,.188,slate),(-.085,.055,.22,.124,edge)]:
    solid((x,y,.036),[(-w/2,0),(w/2,0),(0,h)],.01,m,Matrix.Rotation(pi/2,3,'X'))
for x in (-.204,.204):
    for z in (.026,.334):
        disc(x,.04,z,.023,.02,honey,4)
save('carry_painting')

for x,h in [(-.098,.39),(.098,.29)]:
    taper(x,0,0,.095,.044,gold,.044,10)
    stack(x,0,.044,.022,h-.15,gold)
    for z in (.074,h-.17):
        stack(x,0,z,.04,.023,honey)
    taper(x,0,h-.106,.035,.044,gold,.077,10)
    stack(x,0,h-.062,.037,.062,paper)
    for a,b in circle(.035,5):
        taper(x+a,b,h-.034,.004,.033,paper,.009,5)
    taper(x,0,h,.014,.034,fire,.029,8)
    taper(x,0,h+.034,.029,.069,fire,.001,8)
    for v in verts[-8:]:
        v.x+=.017
    flames.append((x,0,h+.041))
save('carry_candlesticks')

box(0,0,.18,.396,.337,.344,dark)
for s in (-1,1):
    for j in range(4):
        box(0,s*.17,.052+j*.085,.4,.02,.079,oak)
        box(s*.2,0,.052+j*.085,.02,.32,.079,oak)
    box(0,0,.18+s*.155,.44,.386,.05,rope,.02)
    box(0,s*.185,.18,.427,.024,.045,rope,rot=Matrix.Rotation(.64,3,'Y'))
    for x in (-.19,.19):
        box(x,s*.166,.18,.051,.048,.352,rope)
        for z in (.025,.335):
            disc(x,s*.194,z,.012,.006,slate,6)
for i in range(5):
    box((i-2)*.08,0,.366,.076,.35,.014,oak)
save('carry_crate')

for y,z,length in [(-.052,.052,.43),(.052,.052,.469),(0,.14,.385)]:
    disc(0,y,z,.052,length,paper,10,axle)
    disc(0,y,z,.031,length+.004,dark,10,axle)
    disc(0,y,z,.02,length+.006,ink,10,axle)
for x in (-.085,.085):
    disc(x,0,.082,.116,.04,red,10,axle)
disc(0,0,.082,.11,.023,rope,10,axle)
save('carry_bundle_of_rolled_maps')

for j in range(4):
    ring(0,0,.024+j*.046,.166,.025,rope if j%2 else ink)
for y in (-.166,.166):
    box(0,y,.093,.069,.066,.202,dark,.012)
    box(0,y,.093,.025,.071,.209,rope)
save('carry_rope_coil')

stack(0,0,0,.126,.046,slate,8)
flames.append((0,0,.15))
stack(0,0,.046,.099,.207,amber,8)
for x,y in circle(.1,8):
    rod((x,y,.04),(x,y,.254),.012,slate)
for z in (.042,.246):
    stack(0,0,z,.12,.018,gold,8)
taper(0,0,.264,.134,.084,slate,.046,8)
ring(0,0,.394,.064,.012,gold,front,12)
save('carry_lantern')

for x in (-.25,.25):
    rod((x,0,0),(x,0,1.88),.021,rope,7)
    ring(x,0,1.93,.06,.018,slate,front,10)
for j in range(7):
    z = .12+j*.269
    box(0,0,z,.62,.078,.058,oak,.012)
    for x in (-.25,.25):
        stack(x,0,z-.046,.049,.092,rope,7)
save('run_rope_ladder')

box(0,-.14,.31,.604,.636,.058,dark)
for s in (-1,1):
    for j in range(3):
        z = .39+j*.105
        box(s*.286,-.14,z,.035,.632,.096,oak)
        box(0,-.14+s*.296,z,.534,.034,.096,oak)
    for y in (-.41,.129):
        box(s*.3,y,.48,.046,.06,.407,teal)
        disc(s*.325,y,.61,.017,.012,gold,6,axle)
    box(s*.21,.018,.273,.051,.958,.054,oak)
    box(s*.21,.124,.126,.047,.049,.252,dark)
    x = s*.384
    ring(x,-.177,.246,.214,.032,oak,axle)
    ring(x,-.177,.246,.242,.012,slate,axle)
    for a,b in circle(.208,8):
        rod((x,-.177,.246),(x,a-.177,b+.246),.014,rope)
disc(0,-.177,.246,.053,.891,slate,8,axle)
save('run_cart_handcart')

# Bow to starboard in the sheet, long axis along the two-tile span.
outline = [(-.92,-.25),(-.47,-.392),(.37,-.392),(.76,-.245),(.985,0),
           (.76,.245),(.37,.392),(-.47,.392),(-.92,.25)]
solid((0,0,.029),outline,.058,dark)
for i,(x,y) in enumerate(outline):
    u,v = outline[(i+1)%len(outline)]
    rot = (Vector((u-x,v-y,0))).to_track_quat('X','Z').to_matrix()
    for j,m in enumerate((oak,red,oak,rope)):
        box((x+u)/2,(y+v)/2,.084+.085*j,sqrt((u-x)**2+(v-y)**2)+.019,
            .066 if j==3 else .044,.081 if j<3 else .056,m,rot=rot)
    box(x,y,.188,.054,.054,.376,dark,.009)
for x in (-.46,.35):
    box(x,0,.254,.198,.773,.046,rope)
    for y in (-.32,.32):
        stack(x,y,.277,.015,.006,slate,6)
save('run_boat_skiff')
def preview(paths,filename,zoom):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=4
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
    shader.inputs['Roughness'].default_value=.43
    floor.data.materials.append(stone)
    bpy.ops.object.light_add(type='SUN',location=(-4,4,8))
    fill=bpy.context.object
    fill.rotation_euler=Vector((.65,-1,-.84)).to_track_quat('-Z','Y').to_euler()
    fill.data.energy=1.65
    fill.data.angle=.65
    fill.data.color=(1,.83,.78)
    for pos,power,color in [((3,4,9),720,(1,.72,.49)),((1,-6,5),720,(1,.48,.21))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        obj=bpy.context.object
        obj.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
        obj.data.energy,obj.data.color,obj.data.size=power,color,9

    cols=4
    rows=(len(paths)+3)//4
    width=6.8 if zoom else 5.4
    height=rows*width/cols*(1.2 if zoom else 1.04)
    cam.data.ortho_scale=max(width,height)
    for i,path in enumerate(paths):
        bpy.ops.object.select_all(action='DESELECT')
        bpy.ops.import_scene.gltf(filepath=str(path))
        root=next(o for o in bpy.context.selected_objects if not o.parent)
        points=np.array([tuple(rot.transposed() @ v.co) for v in root.data.vertices])
        size=1 if zoom or i<12 else 1.08/np.ptp(points,0)[:2].max()
        root.scale*=size
        for child in root.children:
            if child.type=="LIGHT":
                child.data.energy*=size**2
        center=(points.max(0)+points.min(0))*.5*size
        x=((i%cols+.5)/cols-.5)*width-center[0]
        y=(.5-(i//cols+.5)/rows)*height-center[1]
        root.location=rot @ Vector((x,y,-y*rot[2][1]/rot[2][2]))
    scene.render.resolution_x=round(width*76) if zoom else 960
    scene.render.resolution_y=round(scene.render.resolution_x*height/width)
    scene.render.resolution_percentage=100
    scene.render.filepath=str(filename)
    bpy.ops.render.render(write_still=True)


assert set(items)==set(base.rglob('*.glb'))
if 'preview' in sys.argv:
    preview(items,Path(tempfile.gettempdir())/'loot-proof.png',True)
    preview(items,base/'model-preview.png',False)
    preview(items[:12],base/'piles.png',False)
