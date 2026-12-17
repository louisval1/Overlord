"""Blender -b --factory-startup -t 8 --python-exit-code 1 -P s2_bone_bunks.py"""
import sys
import tempfile
import json
import struct
from pathlib import Path
from math import atan2, sin, cos, pi, tan, radians
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bone_bunks import (scene, bpy, OUT, Matrix, Vector, I, side, box, panel,
    rod, disc, solid, taper, circle, relief, arch, skull, candles, part, parts,
    verts, faces, colors, face, oak, dark, paper, rope, teal, fold, fire,
    edge, slate, black, red, rust, gold, ink, signs, curtain)

tmp = Path(tempfile.gettempdir())
straw, cover = 'rushes', 'cover'
keys = [oak,dark,paper,rope,teal,fold,fire,edge,slate,black,red,rust,gold,ink,straw,cover]


def brush_layer(rng,k):
    """Build a broken gouache wash with tapered strokes and split bristles."""
    wash = np.zeros((256,256),np.float32)
    for count,radius,depth,opacity in [(52,.28,.082,.67),(160,.16,.033,.57),(290,.085,.009,.42)]:
        for _ in range(count):
            a,b = rng.uniform(-.05,1.05,2)
            w,d = rng.uniform(.43,1.23,2)*[radius,depth]
            tilt = rng.uniform(-.24,.24)
            if k in (7,8,9,10,11,14):
                tilt = rng.uniform(-.82,.55)
            reach = d*1.6+abs(tilt*w)
            i,j = np.clip(np.array([b-reach,b+reach])*237+9,0,256).astype(int)
            l,r = np.clip(np.array([a-w,a+w])*237+9,0,256).astype(int)
            if i>=j or l>=r:
                continue
            u = ((np.arange(l,r)-9)/237-a)/w
            v = (((np.arange(i,j)[:,None]-9)/237-b)-tilt*w*u)/d
            v += .23*np.sin(3*u+8*b)+.18*u*u
            bristle = .86+.11*np.sin(23*v)+.06*np.sin(51*v+u)
            alpha = np.clip((1-u*u-v*v+.085*np.sin(18*v))*4,0,1)*opacity*bristle
            patch = wash[i:j,l:r]
            patch += alpha*(rng.uniform(-1,1)-patch)
    return wash


def paint(emission=False):
    rng = np.random.default_rng(106)
    palette = 'b96529 853b20 f2c381 f2a332 c81426 99102a ffa212 af8971 65516a 413046 92514a 754150 ffa010 ca7435 e5a349 be1023'
    pixels = np.zeros((1024,1024,4),np.float32)
    y,x = np.clip((np.mgrid[:256,:256]-9)/237,0,1)
    for k,h in enumerate(palette.split()):
        if emission and k != 6:
            continue
        base = np.array(list(bytes.fromhex(h)),float)
        wash = brush_layer(rng,k)
        grain = y+.029*np.sin(x*7+k+y*9)+.012*np.sin(x*15-y*13)
        stone = k in (7,8,9,10,11)
        light = .41*y+.18*x-.31+(.52 if stone else .75)*wash
        if k in (0,1,14):
            light += .16*np.sin(grain*29)+.095*np.sin(grain*79)+.055*np.sin(grain*151)
        elif k in (4,5,15):
            light += .19*np.sin(grain*23)+.085*np.sin(grain*45)
        else:
            light += .095*np.sin(11*x+grain*15+k)
        # Cool reflected shade, warm scumbled midtones and chipped edge lights.
        dist = np.minimum.reduce([x,1-x,y,1-y])
        light -= .39*np.exp(-dist*26)
        rim = np.exp(-((dist-.052-.024*wash)*31)**2)*(.34+.49*y+.26*x)
        rim += .23*np.exp(-dist*6)
        warm = np.array([109,68,21]) if k in (4,5,15) else np.array([112.,87,40])
        if stone:
            warm *= .66 if k in (8,9) else .76
        rgb = base*.91+np.maximum(light,0)[:,:,None]*warm
        rgb += np.minimum(light,0)[:,:,None]*(base*.74-[8,7,39])
        rgb += rim[:,:,None]*warm*(.68+.45*wash[:,:,None])
        if k==15:
            seam = np.minimum(x,1-x)+.008*np.sin(28*y)+.006*wash
            rgb[seam<.095] *= [.63,.58,1.1]
            stripe = (abs(seam-.089)<.019)|(abs(seam-.14)<.007)|((abs(seam-.045)<.008)&(np.sin(y*155)>0))
            rgb[stripe] = (1+.47*light[stripe,None])*[255,168,55]
        if k in (3,12):
            for a,b in [(.23,.69),(.74,.36)]:
                u,v = abs(x-a),abs(y-b)
                glint = np.exp(-90*u-7*v)+np.exp(-8*u-85*v)+np.exp(-110*(u*u+v*v))
                rgb += glint[:,:,None]*[155,165,139]
        if k==6:
            rgb = np.stack([255+x*0,39+168*(1-y)**2+24*wash,2+24*(1-y)**3],axis=2)
        i,j = k//4*256,k%4*256
        pixels[i:i+256,j:j+256,:3] = np.pad(np.clip(rgb[9:247,9:247]/255,0,1),
                                             ((9,9),(9,9),(0,0)),mode='edge')
    pixels[:,:,3] = 1
    return texture('Wick',pixels) if emission else pixels


def texture(name,pixels):
    image = bpy.data.images.new(name,1024,1024)
    image.pixels.foreach_set(pixels.ravel())
    image.filepath_raw = str(tmp/('ar106_'+name+'.png'))
    image.file_format = 'PNG'
    image.save()
    image.pack()
    return image


def material(label,lit,used):
    # Empty swatches compress away in models that don't sample them.
    pixels = atlas.copy()
    for k,key in enumerate(keys):
        if key not in used:
            i,j = k//4*256,k%4*256
            pixels[i:i+256,j:j+256,:3] = 0
    albedo = texture(label,pixels)
    m = bpy.data.materials.new(label)
    tree = m.node_tree
    bs = tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value = .62
    for image,socket in [(albedo,'Base Color'),(mask,'Emission Color')][:1+lit]:
        tex = tree.nodes.new('ShaderNodeTexImage')
        tex.image = image
        tree.links.new(tex.outputs[0],bs.inputs[socket])
    bs.inputs['Emission Strength'].default_value = 6 if lit else 0
    return m


atlas,mask = paint(),paint(True)

drape = {}
objects = {}


def tongues(name):
    # Keep the original wick positions and flame heights, including the five-arm stand.
    centers = [(0,0,.249)]
    if name=='wall_sconce':
        centers = [(0,.165,1.7)]
    elif name=='candle_stand':
        centers = [(0,0,1.125)]+[(x,y,.985) for x,y in circle(.112,4)]
    vs,fs = [],[]
    for n,(x,y,z) in enumerate(centers):
        start = len(vs)
        for h,r,lean in [(0,.008,0),(.014,.020,-.002),(.029,.021,0),
                         (.048,.012,.007),(.064,.006,.009),(.075,.001,.006)]:
            for a,b in circle(r,7):
                vs.append(Vector((x+a+lean*cos(n),y+b+lean*sin(n),z+h)))
        fs.append(list(reversed(range(start,start+7))))
        for i in range(start,start+35,7):
            for j in range(7):
                a,b = i+j,i+(j+1)%7
                fs.append([a,b,b+7,a+7])
        fs.append(list(range(start+35,start+42)))
    return vs,fs,[fire]*len(fs)


def export(name,location=(0,0,0),angle=0):
    part(name)
    points = [v for _,vs,_,_ in parts for v in vs]
    low,high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    origin = (low+high)*.5
    origin.z = low.z
    if name=='wall_sconce':
        origin = Vector()
    if name.startswith('bunk'):
        for v in points:
            for i in range(2):
                v[i] = origin[i]+(v[i]-origin[i])*(i+1)/(high[i]-low[i])
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    used = {m for _,_,_,ms in parts for m in ms}
    if name=='bunk_b':
        used.add(fold)
    if name=='floor_2x3':
        used.add(ink)
    if name.startswith('candle') or name in ('footlocker','wall_sconce'):
        used.update([dark,gold])
    mat = material(name,len(parts)>1,used)
    for label,vs,fs,ms in reversed(parts):
        if label in ('Flames','flame'):
            vs,fs,ms = tongues(name)
        pivot = Vector((0,.165,1.7)) if label=='flame' else Vector()
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata([v-origin-pivot for v in vs],[],fs)
        mesh.update()
        mesh.materials.append(mat)
        # Blend corner normals on broad planes, more strongly on cut edges.
        mesh.polygons.foreach_set('use_smooth',np.ones(len(ms),dtype=bool))
        normals = []
        for poly,m in zip(mesh.polygons,ms):
            blend = .76 if m in (cover,fire,paper,teal,fold) else .32
            for index in poly.vertices:
                normals.append(poly.normal.lerp(mesh.vertices[index].normal,blend).normalized())
        mesh.normals_split_custom_set(normals)
        uv = mesh.uv_layers.new()
        flame_base = min(v.z for v in vs)
        for p,m in zip(mesh.polygons,ms):
            if name=='bunk_b':
                m = {oak:dark,dark:oak,cover:fold}.get(m,m)
            if name=='floor_2x3' and m==gold:
                m = ink
            if name=='footlocker' or name.startswith('candle') or name=='wall_sconce':
                m = {edge:gold,slate:dark,ink:gold}.get(m,m)
            assert m in used, (name,m)
            k = keys.index(m)
            pts = np.array([vs[i][:] for i in p.vertices])
            axes = np.argsort(np.ptp(pts,axis=0))[::-1][:2]
            if axes[0]!=2 and axes[1]==2 and m not in (oak,dark):
                axes = axes[::-1]
            xy = pts[:,axes]
            coords = (xy-xy.min(0))/np.maximum(np.ptp(xy,axis=0),1e-7)
            # Break repeated tile and plank patterns without reversing vertical light.
            if p.index%3==1 and axes[0]!=2:
                coords[:,0] = 1-coords[:,0]
            if m==fire:
                coords[:,1] = (pts[:,2]-flame_base)/.075
                if name=='candle_stand' and pts[:,2].mean()>1.1:
                    coords[:,1] = (pts[:,2]-1.125)/.075
                coords[:,1] = np.clip(coords[:,1],0,1)
            for loop,index,(u,v) in zip(p.loop_indices,p.vertices,coords):
                u,v = drape.get(index,(u,v))
                uv.data[loop].uv = ((k%4*256+9+237*u)/1024,(k//4*256+9+237*v)/1024)
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        obj.parent = root
        obj.location = pivot
        root = root or obj
        obj.select_set(True)
    parts.clear()
    drape.clear()
    path = OUT/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,export_format='GLB')
    verify(path)
    for child in root.children:
        child.name = name+'_'+child.name
    root.location = location
    root.rotation_euler.z = angle
    objects[name] = root
    return root


sizes = {
    'bone_niche':(1,2,.3), 'floor_2x3':(2,.1,3), 'footlocker':(.7,.4,.4),
    'wall_corner':(3.12,2.6,3.12),'wall_corner_low':(3.12,2.1,3.12),
    'tier2_double_bunk':(1.998,1.79,.987),'tier2_recovery_linens':(.98,.99,.845),
    'tier3_privacy_screen':(2,1.86,.74),'tier3_private_nook':(1.998,1.75,.976112),
    'candle_shelf':(.5,.635966,.2),'candle_stand':(.3,1.2,.289818),
    **{n:(1,1.7,2) for n in ('bunk','bunk_b','bunk_private','bunk_occupied')}
}


def verify(path):
    name = path.stem
    data = path.read_bytes()
    length = struct.unpack_from('<I',data,12)[0]
    g = json.loads(data[20:20+length])
    nodes = {n['name']:n for n in g['nodes']}
    extra = {'wall_sconce':'flame','candle_stand':'Flames','candle_shelf':'Flames'}.get(name)
    assert set(nodes)==({name,extra} if extra else {name})
    assert not g.get('animations') and len(g['materials'])==1
    mat = g['materials'][0]
    pbr = mat['pbrMetallicRoughness']
    assert 'baseColorTexture' in pbr and pbr['metallicFactor']==0
    assert 'metallicRoughnessTexture' not in pbr and mat.get('alphaMode','OPAQUE')=='OPAQUE'
    assert ('emissiveTexture' in mat)==bool(extra)
    for img in g['images']:
        offset = g['bufferViews'][img['bufferView']].get('byteOffset',0)
        assert struct.unpack_from('>II',data,28+length+offset+16)==(1024,1024)
    bounds = []
    tris = 0
    for label,node in nodes.items():
        pos = node.get('translation',[0,0,0])
        assert np.allclose(pos,[0,1.7,-.165] if label=='flame' else [0,0,0])
        for p in g['meshes'][node['mesh']]['primitives']:
            assert 'TEXCOORD_0' in p['attributes']
            tris += g['accessors'][p['indices']]['count']//3
            a = g['accessors'][p['attributes']['POSITION']]
            bounds.extend(np.array([a['min'],a['max']])+pos)
    lo,hi = np.min(bounds,0),np.max(bounds,0)
    print('CHECK',name,tris,lo,hi,flush=True)
    assert tris<2000
    if name=='wall_sconce':
        assert np.allclose([lo,hi],[[-.15,1.425,-.25],[.15,1.775,0]],atol=.0001)
    else:
        assert np.allclose(hi-lo,sizes[name],atol=.0001)
        assert np.allclose([lo[1],lo[0]+hi[0],lo[2]+hi[2]],0,atol=.0001)


def bedding(z,occupied=False):
    # Pillow built from shrinking octagons.
    rings = []
    for scale,h in [(.78,0),(1,.055),(.81,.123),(.47,.15)]:
        rings.append(list(range(len(verts),len(verts)+8)))
        for i in range(8):
            a = (i+.5)*pi/4
            drape[len(verts)] = (.5+.5*scale*cos(a),.5+.5*scale*sin(a))
            verts.append(Vector((.633+.224*scale*cos(a),-.035+.32*scale*sin(a),z+h)))
    face(rings[0][::-1],paper)
    face(rings[-1],paper)
    for a,b in zip(rings,rings[1:]):
        for j in range(8):
            face([a[j-1],a[j],b[j],b[j-1]],paper)
    last = None
    for i in range(10):
        row = []
        for j,y in enumerate([-.414,-.409,-.363,-.21,0,.21,.363,.409,.414]):
            x = -.805+i*(.131 if occupied else .083)+.014*sin(j*2+i)
            h = [.025,.055,.046,.07,.045,.063,.043,.069,.061,.034][i]
            if occupied:
                h += .178*sin(pi*i/9)*cos(y*3.75)
            if j in (0,8):
                h = -.145+.037*sin(i*2+j)
            elif j in (1,7):
                h = -.015
            row.append(len(verts))
            drape[len(verts)] = (i/9,j/8)
            verts.append(Vector((x,y-.035,z+h+.012*sin(i+j*2))))
        if last:
            for a,b,c,d in zip(last,row,row[1:],last[1:]):
                face([a,b,c,d],cover)
        last = row
    for s in signs:
        for i in range(8):
            x = -.75+.08*i
            rod((x,s*.414-.035,z-.147+.037*sin(i*2+(8 if s>0 else 0))),
                (x+.016,s*.42-.035,z-.194+.024*sin(i*2)),.009,rope,3)
        for i in range(5):
            x = .08+.13*i
            rod((x,s*.358-.035,z-.072),(x+.08,s*.397-.035,z-.04+.03*sin(i)),.009,straw,3)


def bunk(state, pos, angle):
    for s in signs:
        for t in signs:
            x,y = s*.925,t*.3345-.035
            box(x,y,.82,.117,.115,1.64,oak,.022)
            box(x,y,1.625,.15,.14,.11,dark,.018)
            box(x,y,1.684,.128,.119,.032,rope)
            disc(x,y+t*.071,1.615,.027,.012,gold,6)
            box(x,y,.276,.144,.14,.142,dark)
            disc(x,y+t*.072,.276,.026,.017,rope,6)
            for u in signs:
                rod((x-.06,y+t*.062,1.16+u*.08),
                    (x+.06,y+t*.062,1.16-u*.08),.017,rope)
        box(.22+s*.16,.416,.65,.058,.068,1.3,oak,.012)
    for i in range(5):
        box(.22,.414,.17+i*.243,.284,.055,.043,oak)
    for z in (.33,1.22):
        box(0,-.035,z-.06,1.78,.76,.12,dark)
        for s in signs:
            box(0,s*.38-.035,z-.025,1.74,.035,.049,oak)
            box(s*.922,-.035,z-.052,.11,.61,.112,oak)
        box(0,-.035,z+.06,1.745,.737,.12,straw,.065)
        bedding(z+.12,state=="occupied")
    if state == "private":
        box(0,.397,1.61,1.85,.08,.105,dark)
        for s in signs:
            curtain(s)
    # Model the broadside in X, then turn the foot towards Blender +Y.
    for i,v in enumerate(verts):
        verts[i] = side.transposed() @ v
    return export("bunk" if state == "empty" else "bunk_"+state, pos, angle)


if __name__ == "__main__":
    bunk("b",(0,0,0),0)
    bunk("empty",(-.21,-.98,.1),pi/2)
    bunk("occupied",(.73,.49,.1),pi)
    bunk("private",(0,0,0),0).hide_render = True


    # Arched loculus with three courses above a masonry plinth.
    arch(0,0,1.5,.38,.12,.30,12)
    panel(0,-.125,.75,.89,1.5,.05,black)
    relief([(.41*cos(i*pi/12),1.5+.41*sin(i*pi/12)) for i in range(13)],-.125,.05,black)
    for s in signs:
        for i in range(6):
            box(s*.44,0,.125+i*.25,.12,.30,.246,slate if i%2 else edge,.023)
    box(0,0,.117,.77,.28,.234,slate)
    for i in range(3):
        z = .27+i*.465
        box(0,0,z,.99,.30,.09,edge,.012)
        for x in (-.231,0,.231):
            skull(x,.038,z+.247)
        for s in signs:
            a,b = (-.17,.11+s*.018,z+.105+s*.036),(.17,.11+s*.018,z+.105-s*.036)
            rod(a,b,.017,paper,4)
            for p in (a,b):
                disc(*p,.028,.04,paper,5)
    export("bone_niche",(1.35,-.69,.1),pi/2)


    candles([(0,0,.068,.059,.256)])
    box(0,0,.035,.5,.2,.07,oak,.018)
    for s in signs:
        for t in signs:
            rod((s*.203,t*.085,.049),(0,-.065,.54),.013,rope)
        box(s*.203,0,.043,.036,.2,.084,dark)
    ring = [(x,-.068,.577+z) for x,z in circle(.049,10)]
    for a,b in zip(ring,ring[1:]+ring[:1]):
        rod(a,b,.013,gold)
    disc(0,-.083,.612,.021,.034,edge,8)
    export("candle_shelf",(-.24,-1.4,1.53))


    # Barrel lid and bent iron straps.
    lid = [(-.18,.285),(.18,.285),(.145,.35),(.08,.389),(-.08,.389),(-.145,.35)]
    solid((0,0,0),lid,.681,oak,side @ Matrix.Rotation(pi/2,3,'X'))
    for i in range(3):
        box(0,0,.076+.086*i,.68,.36,.082,oak if i%2 else dark,.013)
    for s in signs:
        box(0,0,.167+s*.12,.7,.39,.048,slate,.022)
        x = s*.234
        for t in signs:
            box(x,t*.181,.165,.059,.038,.33,edge)
            for z in (.058,.23,.301):
                disc(x,t*.198,z,.012,.004,ink,6)
        for (y,z),(v,h) in zip(lid[1:],lid[2:]+lid[:1]):
            dy,dz = v-y,h-z
            box(x,(y+v)/2,(z+h)/2,.059,(dy*dy+dz*dz)**.5+.005,.022,
                edge,0,Matrix.Rotation(atan2(dz,dy),3,'X'))
    panel(0,.18,.234,.106,.141,.04,edge,.015)
    disc(0,.198,.249,.026,.004,gold,8)
    panel(0,.199,.218,.014,.046,.002,black)
    export("footlocker",(-1.03,.69,.1),.16)

    def floor(width):
        box(0,0,.02,width,3,.04,black)
        for i in range(width*2):
            for j in range(6):
                box((i-width+.5)*.5,(j-2.5)*.5,.0695,.49,.49,.059,
                    [slate,black,slate,slate,black][(i*7+j*j+3*j)%5],.021)
        for x,y in [(-.48,-.24),(-.107,.021),(.21,.58),(-.66,1.21)]:
            for i in range(4):
                box(x+.044*sin(5*i),y+i*.026,.0994,.017+.071*abs(sin(i+x*5)),.016,.0012,gold,0,Matrix.Rotation(i*2,3,"Z"))


    floor(2)
    export("floor_2x3",(0,0,0)).hide_render = True
    def corner(low):
        # Two perpendicular spans. The inner wall planes follow the tile perimeter.
        for turn in range(2):
            start = len(verts)
            box(0,-1.57,1.29,3,.09,2.58,black)
            for row in range(9):
                for col in range(5):
                    x = (row%2)*.103 + col*.6-1.2

                    if col in (0,4) and row%2:
                        x -= .0515
                    box(x,-1.562,.144+row*.287,(.382 if col==4 and row%2 else .691 if not col and row%2 else .588),.116,.275,
                        rust if (row+col*3)%5<2 else red)
            for s in (-1,1):
                box(s*1.36,-1.55,1.28,.28,.14,2.56,rust)
                if turn and s<0:
                    continue
                for i in range(4):
                    box(s*1.391,-1.46,.152+i*.304,.218,.32,.3,slate)
                for z in (.12,1.18):
                    box(s*1.372,-1.44,z,.256,.36,.19,edge)
            arch(0,-1.459,1.2,1.245,.155,.32,9)
            for i in range(7):
                box((i-3)*.43,-1.548,2.534,.42,.144,.132,edge if i%3 else slate)
            if turn:
                for i in range(start,len(verts)):
                    verts[i] = side @ verts[i]
        # Ossuary on the exposed end pier.
        arch(-1.368,-1.254,.939,.093,.032,.055,6)
        panel(-1.368,-1.281,.843,.193,.224,.04,black)
        skull(-1.368,-1.242,.877)
        if low:
            for v in verts:
                v.z *= 2.10/2.60
        name = "wall_corner_low" if low else "wall_corner"
        export(name,(.06,-.06,.1)).hide_render = low


    corner(False)
    corner(True)



pair = signs
trim = edge
def top(x,y,z,r,h,m,n=10):
    disc(x,y,z,r,h,m,n,I)


def bench(w=1,h=.8):
    for s in pair:
        for t in pair:
            x,y = s*(w/2-.13),t*.29
            box(x,y,h/2,.12,.12,h,dark,.02)
            box(x,y,.11,.14,.14,.09,trim)
        box(0,s*.29,h-.17,w-.09,.09,.15,oak)
        for x in pair:
            disc(x*(w/2-.13),s*.34,h-.17,.034,.023,trim,6)
    for i in range(-2,3):
        box(0,i*.17,h-.05,w-.02,.165,.1,oak if i%2 else dark,.025)


def board(w=1,h=1.65):
    panel(0,-.15,h-.55,w-.14,1,.11,dark,.06)
    for s in pair:
        x=s*(w/2-.08)
        box(x,-.15,h/2,.13,.15,h,oak,.02)
        box(x,0,.07,.16,.74,.14,dark,.03)
        box(x,-.15,h-.06,.15,.17,.09,trim)
        rod((x,.29,.1),(x,-.1,.55),.042,edge)
    for z in (h-.07,h-1.03):
        box(0,-.14,z,w,.18,.1,trim,.03)


def bed(z):
    box(0,0,z,1.96,.9,.12,oak,.04)
    box(0,0,z+.119,1.86,.81,.13,straw,.06)
    start = len(verts)
    bedding(z+.184)
    for v in verts[start:]:
        v.x = -v.x
        v.y = -(v.y+.035)*1.09


def upgrades():
    global trim
    for s in pair:
        for t in pair:
            box(s*.94,t*.43,.88,.11,.11,1.76,dark,.024)
            top(s*.94,t*.43,1.75,.059,.08,trim,8)
    for z in (.33,1.32):
        bed(z)
    for x in (.22,.61):
        box(x,.46,.77,.06,.076,1.54,oak)
    for i in range(5):
        box(.415,.463,.19+i*.28,.39,.065,.06,rope)
    export("tier2_double_bunk")
    bench(1,.52)
    for i in range(3):
        box(0,0,.6+i*.154,.78,.65,.15,[teal,ink,teal][i],.07)
    for x in (-.24,.24):
        box(x,0,.75,.062,.67,.48,rope,.012)
    skull(0,.32,.755)
    export("tier2_recovery_linens")
    trim = gold
    bed(.32)
    for s in pair:
        for t in pair:
            box(s*.94,t*.43,.86,.1,.1,1.72,dark,.019)
            top(s*.94,t*.43,1.71,.059,.08,gold)
        box(0,s*.43,1.6,1.97,.094,.12,oak)
        for i in range(4):
            box(s*(.86-i*.092),.395,1,.107,.096+i%2*.07,1.14,teal if i%2 else ink)
        box(s*.72,.4,.84,.4,.18,.06,gold)
    box(0,-.38,1,1.84,.08,1.18,teal)
    export("tier3_private_nook")
    board(2,1.86)
    for i in range(13):
        x=(i-6)*.14
        box(x,-.07,.91,.144,.19 if i%2 else .13,1.73,teal if i%2 else dark,.024)
        box(x,-.07,.13,.144,.21,.065,gold)
    skull(0,.051,1.58)
    export("tier3_privacy_screen")


upgrades()
candles([(0,0,.97,.033,.23)]+[(x,y,.86,.028,.2) for x,y in circle(.112,4)])
taper(0,0,0,.034,.97,black,.026,8)
for z in (.14,.42,.74,.95):
    taper(0,0,z,.045,.02,edge,.052,8)
for x,y in circle(.112,4):
    rod((0,0,.141),(x,y,.025),.026,black)
    taper(x,y,0,.038,.052,slate,.03)
    rod((0,0,.795),(x,y,.855),.018,black)
    taper(x,y,.83,.018,.03,slate,.038)
export("candle_stand")
axis = .165
# AR-019 centre candle, with staggered wax caps to avoid coplanar faces.
taper(0,axis,1.7,.008,.03,fire,.019)
taper(0,axis,1.73,.019,.045,fire)
part("flame")
taper(0,axis,1.545,.033,.145,paper,.033*.93,9)
taper(0,axis,1.685,.006,.024,black,.006,4)
for angle,length in [(0,.052),(1.8,.074),(3.6,.042)]:
    x,y = .03*cos(angle),axis+.03*sin(angle)
    taper(x,y,1.692-length,.006,length,paper,.008,5)
    taper(x,y,1.692,.008,.003,paper,.005,5)

# Forged escutcheon with pointed ends and a raised spine.
outline = [(0,-.175),(.05,-.121),(.05,-.058),(.128,-.04),
           (.15,0),(.128,.04),(.05,.058),(.05,.087),(0,.137)]
outline += [(-x,z) for x,z in outline[-2:0:-1]]
for scale,y,d,mat in [(1,.009,.018,black),(.92,.02,.008,slate)]:
    relief([(x*scale,1.6+z*scale) for x,z in outline],y,d,mat)
panel(0,.027,1.584,.067,.223,.012,black,.03)
for x,z in [(-.109,1.6),(.109,1.6),(0,1.695),(0,1.464)]:
    disc(x,.032,z,.019,.008,black,8)
    disc(x,.039,z,.012,.009,edge,6)

# Bent strap, extruded across the width of the lamp.
strap = [(.025,1.48),(.065,1.48),(.139,1.511),(.183,1.511),
         (.183,1.532),(.134,1.532),(.06,1.501),(.025,1.501)]
solid((0,0,0),strap,.04,slate,Matrix(((0,0,1),(1,0,0),(0,1,0))))
taper(0,axis,1.49,.012,.026,black,.029,8)
# Continuous faceted bowl, rolled lip and recessed drip tray.
profile = [(.033,1.523),(.074,1.542),(.085,1.561),(.085,1.571),
           (.076,1.571),(.066,1.553),(.039,1.545)]
rings = []
for radius,z in profile:
    start = len(verts)
    rings.append(list(range(start,start+12)))
    verts.extend(Vector((x,axis+y,z)) for x,y in circle(radius,12))
face(rings[0][::-1],black)
for lower,upper,mat in zip(rings,rings[1:],[black,slate,edge,edge,slate,black]):
    for i in range(12):
        face([lower[i-1],lower[i],upper[i],upper[i-1]],mat)
face(rings[-1],black)
taper(0,axis,1.54,.041,.021,slate,.039,12)
export("wall_sconce")
assert len(objects)==16

# Stage only. Runtime lighting belongs to the scene.
def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


def light(pos,power,size,color=(1,.32,.055),kind='AREA'):
    bpy.ops.object.light_add(type=kind,location=pos)
    obj = bpy.context.object
    obj.data.color = color
    obj.data.energy = power
    if kind=='AREA':
        obj.data.size = size
        aim(obj,(0,0,1))
    else:
        obj.data.shadow_soft_size = size


for name,o in objects.items():
    o.hide_render = name.startswith('tier') or name in ('bunk_b','bunk_private','wall_corner_low')
objects['floor_2x3'].scale.x = 1.5
objects['candle_stand'].location = (-1.22,-.20,.1)
objects['wall_sconce'].location = (1.44,1,.1)
objects['wall_sconce'].rotation_euler.z = pi/2
objects['candle_shelf'].location = (-.29,-1.32,1.74)
scene.world = bpy.data.worlds.new('Gloaming')
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.073,.045,.095,1)
light((3,4,6),435,4,(1,.74,.55))
light((-4,2,4),250,4,(.94,.8,1))
light((-2,-3,5),390,3,(1,.58,.28))
for pos in [(-.29,-1.21,2.04),(1.19,1,1.86)]:
    light(pos,16,.105,kind='POINT')
for x,y,h in [(0,0,1.29)]+[(x,y,1.15) for x,y in circle(.112,4)]:
    light((x-1.22,y-.20,h),4,.063,kind='POINT')
bpy.ops.object.camera_add(location=(-5,5,1.24+5*2**.5*tan(radians(35))))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.24))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.24
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 5
scene.cycles.use_denoising = True
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Khronos PBR Neutral'
for width in (320,880):
    scene.render.resolution_x = scene.render.resolution_y = width
    scene.render.filepath = str(OUT/'model-preview.png' if width==880 else tmp/'ar106_320.png')
    bpy.ops.render.render(write_still=True)

# Alternate states at the same camera angle, outside the delivery folder.
for o in scene.objects:
    if o.type=='MESH' or (o.type=='LIGHT' and o.data.type=='POINT'):
        o.hide_render = True
for i,name in enumerate(('bunk_b','bunk_private','tier2_double_bunk',
                         'tier3_private_nook','tier2_recovery_linens','tier3_privacy_screen')):
    o = objects[name]
    o.hide_render = False
    o.location = Vector((0,0,.35))+scene.camera.rotation_euler.to_matrix() @ Vector(((1-i%3)*2.55,1.35-i//3*2.7,0))
    o.rotation_euler.z = pi if i<2 else 0
scene.camera.data.ortho_scale = 8.1
scene.render.resolution_x,scene.render.resolution_y = 780,555
scene.render.filepath = str(tmp/'ar106_variants.png')
bpy.ops.render.render(write_still=True)
