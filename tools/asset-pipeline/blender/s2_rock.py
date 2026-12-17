"""Blender -b -t 4 -P s2_rock.py. Rebuild AR-122 and render imported GLBs."""
import bpy, json, struct, os, sys
ORE_ONLY = '--ore-only' in sys.argv
import numpy as np
from math import sin, cos, pi, radians
from mathutils import Vector, Matrix
from pathlib import Path
from random import Random

OUT = Path(__file__).resolve().parents[3] / 'assets/models/tiles'
TEX = OUT.parents[1] / 'textures/s2'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def pixels(name):
    im = bpy.data.images.load(str(TEX / (name+'_albedo.png')))
    a = np.empty((1024,1024,4),np.float32)
    im.pixels.foreach_get(a.ravel())
    return a[:,:,:3]


def atlas():
    # Linear RGB. Enlarge the painted masses and soften small brush marks.
    def paint(name, target):
        p = pixels(name)
        return (p / p.mean((0,1))).clip(.24,2.6)**.82 * np.array(target)
    a = np.ones((1024,1024,4),np.float32)
    def slate(cut):
        p = paint('rock_'+cut,1)[256:768,384:640]
        return (p**.32 * [.021,.015,.031]).repeat(2,0).repeat(2,1)
    rock = np.concatenate([slate('a'),slate('b')],axis=1)
    y,x = np.indices((1024,1024))
    moss = paint('moss_damp_b',(.021,.034,.027))
    edge = 149+28*np.sin(x*.043)+14*np.sin(x*.121)+480*(moss[:,:,1]-.04)
    blend = np.clip((edge-y)/24,0,1)[:,:,None]
    a[:,:,:3] = (rock+blend*(moss-rock))*np.clip(.55+y[:,:,None]/550,.55,1)
    for i,name in enumerate(['metal_a','timber_a','cloth_a','metal_b']):
        # Compact bright find swatches above the crown UVs.
        a[928:,i*96:i*96+96,:3] = paint(name,[.53,.58,.82,.94][i])[:288:3,:288:3]
    im = bpy.data.images.new('S2 slate',1024,1024,float_buffer=True)
    im.pixels.foreach_set(a.clip(0,1).ravel())
    im.filepath_raw = str(TEX/'s2_tile_stone_albedo.png')
    im.file_format = 'PNG'
    im.save()
    for cut in 'ab':
        p = paint('flagstone_'+cut,(.05,.051,.109))
        a[:,:,:3] = p
        im.pixels.foreach_set(a.clip(0,1).ravel())
        im.filepath_raw = str(TEX/('s2_band_'+cut+'_albedo.png'))
        im.save()

# Reuse the original depth_bands.py prop proportions and front (+Y).
dark = '15151A'
wet = ['365653','4F8A7B']
bone = 'C9B48A'
gold = 'E0A84A'
iron = '34373C'
wood = '714431'
def prism(x,y,z,w,d,h,c,b=0,n=0,a=0,tilt=0,lean=0):
    u,v = w/2,d/2
    if n:
        ring = [(u*cos(i*2*pi/n),v*sin(i*2*pi/n)) for i in range(n)]
    elif b:
        ring = [(-u+b,-v),(u-b,-v),(u,-v+b),(u,v-b),(u-b,v),(-u+b,v),(-u,v-b),(-u,-v+b)]
    else:
        ring = [(-u,-v),(u,-v),(u,v),(-u,v)]
    rot = Matrix.Rotation(turn,3,'Z')
    center = rot @ Vector((x,y,z))
    rot = rot @ Matrix.Rotation(a,3,'Z') @ Matrix.Rotation(lean,3,'Y') @ Matrix.Rotation(tilt,3,'X')
    start = len(vertices)
    for level in (-h/2,h/2):
        vertices.extend(center+rot @ Vector((i,j,level)) for i,j in ring)
    m = len(ring)
    low = list(range(start,start+m))
    high = [i+m for i in low]
    faces.extend([low[::-1],high]+[(low[i-1],low[i],high[i],high[i-1]) for i in range(m)])
    colors.extend([c]*(m+2))

def skull(x,y,z):
    prism(x,y,z,.19,.17,.131,bone,n=8,tilt=-pi/2)
    prism(x,y+.016,z-.079,.105,.097,.06,'AD936C')
    for dx in (-.041,.041):
        prism(x+dx,y+.071,z,.061,.063,.02,dark,n=6,tilt=-pi/2)
    prism(x,y+.071,z-.044,.031,.026,.01,dark,n=3,tilt=-pi/2)

def cache():
    prism(0,.35,.91,.62,.25,.35,wood,.025)
    prism(0,.35,1.09,.62, .28,.18,'935536',n=8,tilt=-pi/2)
    for x in (-.23,.23):
        prism(x,.35,.94,.062,.27,.41,iron)
        prism(x,.35,1.09,.064,.30,.195,iron,n=8,tilt=-pi/2)
        prism(x,.49,.89,.026,.026,.016,gold,n=6,tilt=-pi/2)
    prism(0,.48,1,.62,.018,.034,gold)
    prism(0,.493,.974,.099,.014,.126,gold)
    prism(0,.4995,.978,.024,.001,.05,dark)

def door():
    prism(0,.36,.62,.87,.14,1.24,iron,.03)
    for i in range(6):
        prism((i-2.5)*.126,.434,.615,.119,.025,1.16,'24282E')
    for z in (.18,1.06):
        prism(0,.451,z,.83,.033,.078,'956434')
        for x in (-.33,.33):
            prism(x,.472,z,.044,.044,.02,gold,n=6,tilt=-pi/2)
    for diameter,y,c in [(.55,.45,'936B3A'),(.46,.47,iron),(.18,.49,gold)]:
        prism(0,y,.62,diameter,diameter,.02,c,n=12,tilt=-pi/2)
    for i in range(3):
        prism(0,.482,.62,.49,.012,.032,gold,lean=i*pi/3)

def tube():
    for t,length,c,width in [(0,.65,'325B62',.16),(-.31,.072,gold,.19),
                             (.31,.072,gold,.19),(.18,.027,bone,.17),(-.18,.027,bone,.17)]:
        prism(t*.91,.4,.97+t*.41,width,width,length,c,n=10,lean=1.15)
    prism(0,.486,.97,.105,.105,.026,'8A3B2E',n=8,tilt=-pi/2)

def fragment():
    prism(0,.43,.97,.57,.038,.405,bone,lean=-.09)
    for i in range(5):
        prism(-.21+.067*i,.453,.93+.058*sin(i*1.6),.036,.009,.024,wood)
    for angle in (-.78,.78):
        prism(.154,.46,1,.033,.02,.135,'8A3B2E',lean=angle)
    for x in (-.27,.27):
        prism(x,.439,.97,.056,.078,.446,'AD936C',n=8,lean=-.09)

def pile():
    for x,z in [(-.21,.865),(.013,.86),(.22,.88),(-.08,1.04),(.124,1.06)]:
        skull(x,.414,z)
    for i in range(3):
        prism((i-1)*.212,.468,.774,.226,.05,.043,bone,lean=(-1)**i*.24)

def crate():
    for i in range(5):
        prism((i-2)*.131,.38,.936,.124,.143,.409,[wood,'905338'][i%2])
    for angle in (-.53,.53):
        prism(0,.464,.938,.68,.023,.059,'BB8150',lean=angle)
    for z in (.745,1.144):
        prism(0,.463,z,.708,.042,.066,'A26A42')
    for i in range(5):
        prism((i-2)*.144,.444,.734,.28,.28-i*.036,.106-i*.004,'554332',n=7,tilt=-pi/2)

finds = dict(blueprint_tube=tube,bone_pile=pile,guild_cache=cache,
             map_fragment=fragment,ready_made_vault_door=door,silt_buried_crate=crate)

def block(x,y,z,w,d,h,tint,wear=.06,slope=0):
    # Fractured corners and two independently chipped lips.
    u,v = w/2,d/2
    b = min(wear,min(w,d,h)*.23)
    q = lambda: b*rng.uniform(.45,1.65)
    ring = [(-u+q(),-v),(u-q(),-v),(u,-v+q()),(u,v-q()),
            (u-q(),v),(-u+q(),v),(-u,v-q()),(-u,-v+q())]
    start = len(vertices)
    compact = wear <= .039 and wear > .012
    if compact:
        ring = [(-u,-v),(u,-v),(u,v),(-u,v)]
    m = len(ring)
    for k in ((0,2,3) if compact else range(4)):
        for i,j in ring:
            inset = q()*.64 if k in (0,3) else rng.choice([0,0,q()*.32])
            X,Y = x+i*(1-inset/u),y+j*(1-inset/v)
            Z = z+[0,q()*.63,h-q()*.63,h][k]
            vertices.append(Vector((X,Y,Z+slope*X*min(1,Z*5,(height-Z)*5))))
    def add(f,t):
        faces.append([start+i for i in f])
        colors.append(tuple(c*t for c in tint))
    add(range(m-1,-1,-1),.32)
    end = m*(2 if compact else 3)
    add(range(end,end+m),1)
    for k in range(2 if compact else 3):
        for i in range(m):
            a,b0 = m*k+i,m*k+(i+1)%m
            add([a,b0,b0+m,a+m],rng.uniform(.81,1.14)*[.75,1,1.18][k+int(compact)])


def ore_chips():
    # Two tight rosettes rooted in the painted lode.
    for x,y,a in [(-.14,.11,-.55),(.265,-.075,.65)]:
        for dx,dy,w,h in [(0,0,.106,.052),(.053,.025,.061,.041),(-.045,-.034,.055,.035)]:
            prism(x+dx,y+dy,1.457+h/2,w,.75*w,h,gold,n=5,a=a,lean=.36)


def ore_atlas():
    import tempfile
    # Four wall panels and a crown. Coordinates in metres, bottom left origin.
    slate = pixels('s2_tile_stone')
    atlas = np.ones((1024,1024,4),np.float32)
    atlas[:,:,:3] = [.012,.009,.018]
    atlas[944:980,910:950,:3] = 1  # nugget UV
    rand = Random(122)
    for panel in range(5):
        top = panel==4
        size = 320 if top else 480
        y,x = (np.indices((size,320),dtype=np.float32)-9.5)/300
        base = slate[(220 if top else 20)+np.clip(y*460,0,730).astype(int),
                     256+512*(panel%2)+((x-.5)*390).astype(int)]
        paint = base * (.89 if top else .74)
        brush = (base[:,:,0]/.021).clip(.45,1.65)
        field = np.full(x.shape,100.)
        def vein(points,width):
            for (a,b),(c,d) in zip(points,points[1:]):
                # Angular fissures with pinches and short, bright pockets.
                length = np.hypot(c-a,d-b)
                count = max(1,round(length/.055))
                u,v,r = a,b,width
                for i in range(1,count+1):
                    t = i/count
                    jitter = rand.uniform(-.024,.024) if i<count else 0
                    if not top and (a+t*(c-a)<.1 or a+t*(c-a)>.9):
                        jitter *= .16
                    s = a+t*(c-a)-jitter*(d-b)/length
                    q = b+t*(d-b)+jitter*(c-a)/length
                    radius = width*rand.uniform(.48,1.52)
                    f = np.clip(((x-u)*(s-u)+(y-v)*(q-v))/((s-u)**2+(q-v)**2),0,1)
                    dist = np.hypot(x-u-f*(s-u),y-v-f*(q-v))
                    np.minimum(field,dist/(r+f*(radius-r)),out=field)
                    u,v,r = s,q,radius
        if top:
            vein([(-.04,.5),(.16,.47),(.36,.61),(.52,.54),(.61,.39),
                  (.765,.425),(.88,.54),(1.04,.5)],.041)
            vein([(.5,-.04),(.55,.16),(.45,.26),(.61,.39)],.026)
            vein([(.36,.61),(.56,.78),(.47,.91),(.5,1.04)],.029)
            vein([(.16,.47),(.23,.32),(.18,.24)],.012)
            vein([(.56,.78),(.75,.72),(.8,.78)],.011)
        else:
            a = [.31,.68,.4,.73][panel]
            b = [1.02,.61,.68,.97][panel]
            vein([(-.04,.86),(.10,.86),(a,b),(.81,1.63-b),(.90,.86),(1.04,.86)],.037)
            vein([(.5,1.54),(.5,1.41),(a,1.25),((a+.5)/2,1.16),(a,b)],.029)
            vein([(a,b),(a-.13,b-.18),(a-.08,b-.24),(a-.22,b-.39)],.015)
            vein([(a,1.25),(a+.12,1.2),(a+.18,1.26)],.011)
        field += .32*(brush-1)
        for edge,color in [(1.58,(.061,.021,.036)),(1.15,(.55,.115,.009)),
                           (.88,(1,.46,.024)),(.46,(1,.81,.23))]:
            alpha = np.clip((edge-field)*7,0,1)[:,:,None]
            paint += alpha*(np.array(color)*(.76+.38*brush[:,:,None])-paint)
        row,col = divmod(panel,3)
        atlas[row*512:row*512+size,col*336:col*336+320,:3] = paint
    im = bpy.data.images.new('Ore',1024,1024,float_buffer=True)
    im.pixels.foreach_set(atlas.clip(0,1).ravel())
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp)/'ore.png'
        im.filepath_raw = str(path)
        im.file_format = 'PNG'
        im.save()
        return path.read_bytes()

def seam():
    global turn
    for side in range(4):
        turn = side*pi/2
        for j in range(0,13,2):
            z = 1.367-j*.101
            x = .13*sin(j*.84)+.036*sin(j*2)
            prism(x,.467,z,.052,.066,.248,'365653',n=4,lean=-.58*cos(j*.84))
    turn = 0
    for j in range(0,13,2):
        y = (j-6)*.064
        x = .11*sin(j*.98)+.13*y
        prism(x,y,1.467-.001*j,.072,.22,.062,'365653',n=5,a=j)


def geology(name,h):
    hard = name.startswith('hard')
    bed = name=='bedrock'
    ore = name=='ore_vein'
    tint = (.39,.38,.46) if bed else (.63,.69,.89) if hard else (.96,.93,.97)
    # Split a solid core into leaning slabs with a nearly continuous crown.
    prism(0,0,h*.46,.89,.89,h*.92,tuple(v*.46 for v in tint),.065)
    rows = 1 if bed or h<1 else 2 if hard or ore else 3
    for j in range(rows):
        count = 1 if bed else 2 if hard else rng.choice([2,3])
        cuts = [-.5]+[i/count-.5+rng.uniform(-.087,.087) for i in range(1,count)]+[.5]
        for i,(l,r) in enumerate(zip(cuts,cuts[1:])):
            ys = [-.5,.5]
            if not bed and (hard or i==0):
                ys.insert(1,rng.uniform(-.22,.22))
            for f,b in zip(ys,ys[1:]):
                top = h*(j+1)/rows
                if j==rows-1:
                    top -= .028 if ore else 0 if not i and f==-.5 else rng.uniform(.005,.032)
                z = j*h/rows
                shade = rng.uniform(.92,1.07)
                block((l+r)/2,(f+b)/2,z,r-l,b-f,top-z,
                      [v*shade for v in tint],.052 if j==rows-1 else .105)
    phase = rng.random()*6
    for p in vertices:
        p.x += (.25-p.x*p.x)*.48*sin(4*p.z+2*p.y+phase)
        p.y += (.25-p.y*p.y)*.36*cos(4*p.z-2*p.x+phase)
        if h>1 and .15<p.z<h-.13:
            p.z += (.08 if hard else .19)*(p.x+.35*p.y)
    cap = h-(.056 if ore else .041)
    prism(0,0,cap-.04,.998,.998,.08,tuple(v*.84 for v in tint),.014)
    if ore:
        for p in vertices:
            p.x *= .975
            p.y *= .975
        ore_chips()
    elif name.endswith('dripping'):
        seam()

bands = {'drains':(.51,.61,.53),'merchants_vaults':(.7,.58,.47),
         'ossuary':(.68,.59,.48),'delver_galleries':(.46,.52,.6)}

def masonry(name,band,floor):
    global turn
    feature = finds.get(name)
    tint = bands.get(band,(.58,.54,.5))
    if floor:
        block(0,0,0,1,1,.10,(.96,.96,.96),.012)
        return
    prism(0,-.08 if feature else 0,.728,.866,.74 if feature else .866,1.456,dark,.032)
    rows = 5 if band=='drains' else 4
    for j in range(rows):
        z = j*1.5/rows
        for side in range(4):
            turn = side*pi/2
            if feature and side==0:
                continue
            count = 2+(j+side+ord(name[-1]))%2
            for i in range(count):
                x = -.5+.88*(i+.5)/count
                if band=='ossuary' and j==2 and i==1:
                    skull(x,.416,z+.19)
                    continue
                value = rng.uniform(.84,1.12)
                col = [v*value for v in tint]
                if band=='drains' and j==3:
                    col = (.88,.34,.18)
                start = len(vertices)
                block(x,.44,z,.88/count,.12,1.5/rows,col,.026)
                rot = Matrix.Rotation(turn,3,'Z')
                vertices[start:] = [rot@v for v in vertices[start:]]
    turn = 0
    if feature:
        if feature!=door:
            for i in range(2):
                block(-.22+i*.44,.40,0,.44,.2,.726,tint,.039)
        block(0,.40,1.23,.88,.2,.268,tint,.035)
        feature()
    for i in range(2):
        for j in range(2):
            block(i*.38-.19,j*.38-.19,1.41,.38,.38,.08,tint,.022)
    if feature:
        # Brass corner straps visible even when the niche faces away.
        for i in (-1,1):
            prism(i*.246,0,1.48,.065,.72,.032,gold,.01)
            for j in (-1,1):
                prism(i*.246,j*.27,1.497,.033,.033,.006,iron,n=6)
        # Small inlaid lid devices identify a find from any quarter turn.
        def mark(x,y,w,d,a=0,c=gold,n=0,z=1.495):
            prism(x,y,z,w,d,.008,c,n=n,a=a)
        if feature==door:
            mark(0,0,.395,.395,n=12)
            mark(0,0,.275,.275,n=12,c=iron,z=1.496)
            mark(0,0,.128,.128,n=8,z=1.497)
        if feature==cache:
            mark(0,0,.29,.32,n=8)
            mark(0,.04,.113,.113,c=dark,n=8,z=1.496)
            mark(0,-.052,.068,.15,c=dark,z=1.497)
        if feature==fragment:
            mark(0,0,.32,.45,.09,bone)
            for i in (-1,1):
                mark(0,0,.06,.317,i*.68,'8A3B2E',z=1.497+i*.001)
        if feature==crate:
            for i in (-1,1):
                mark(0,0,.067,.49,i*.68,z=1.496+i*.001)
        if feature==pile:
            mark(0,0,.355,.36,n=8,c=bone)
            mark(0,-.175,.19,.145,c=bone,z=1.496)
            for i in (-1,1):
                mark(i*.078,0,.105,.11,n=6,c=dark,z=1.497)
        if feature==tube:
            mark(0,0,.158,.54,.34,'325B62')
            for i in (-1,1):
                mark(-i*.079,i*.218,.197,.064,.34,gold,z=1.497)
    if band=='delver_galleries':
        seam()
    if band=='ossuary':
        for i in (-1,1):
            prism(0,0,1.479+i*.003,.49,.052,.036,bone,n=8,a=i*.61)

def style(c):
    if not isinstance(c,str):
        return -1,c
    if c==dark:
        return 0,(.058,.047,.042)
    slot = 3 if c in (gold,'936B3A','956434','FFE9A0') else (
        2 if c in (bone,'AD936C','8A3B2E') else
        1 if c in (wood,'BB8150','A26A42','905338','935536','554332') else 0)
    rgb = np.array(list(bytes.fromhex(c)))/255
    return slot,(rgb**1.8)*[2,1.65,1.24,1.2][slot]


def export(path,h,floor):
    mesh = bpy.data.meshes.new(path.stem)
    for p in vertices:
        p.z = max(0,min(h,p.z))
    # Preserve exact extents even on an irregular chipped edge.
    for i in (0,1):
        lo,hi = min(v[i] for v in vertices),max(v[i] for v in vertices)
        for v in vertices:
            v[i] = (v[i]-lo)/(hi-lo)-.5
    mesh.from_pydata(vertices,[],faces)
    mesh.calc_loop_triangles()
    buf = bytearray()
    views,acc = [],[]
    def stream(data,kind,code,**extra):
        raw = data.tobytes()
        views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(raw)))
        buf.extend(raw)
        buf.extend(bytes(-len(buf)%4))
        acc.append(dict(bufferView=len(views)-1,componentType=code,count=len(data),type=kind,**extra))
        return len(acc)-1
    pos,norm,uv,col = [],[],[],[]
    ox,oy = rng.choice([.25,.75])+rng.uniform(-.044,.044),rng.uniform(.407,.53)
    for p,c in zip(mesh.polygons,colors):
        slot,tint = style(c)
        n = p.normal
        axis = max(range(3),key=lambda i:abs(n[i]))
        for idx in p.vertices:
            v = mesh.vertices[idx].co
            x,y,z = v
            pos.append((x,z,-y))
            norm.append((n.x,n.z,-n.y))
            u,w = [(y,z),(x,z),(x,y)][axis]
            if path.stem=='ore_vein':
                cx,cy,cz = p.center
                if slot>=0:
                    U,V = .91,.94
                else:
                    if cz>1.445 and n.z>.4:
                        panel,u,w = 4,x+.5,y+.5
                    elif abs(cx)>abs(cy):
                        panel,u,w = int(cx>0),y+.5,z
                    else:
                        panel,u,w = 2+int(cy>0),x+.5,z
                    U = (336*(panel%3)+10+300*u)/1024
                    V = (512*(panel//3)+10+300*w)/1024
                    tint = (1,1,1) if n.z>.4 else (.96,.96,.96)
            elif floor:
                tile = list(bands).index(path.parent.name)
                U,V = (u+.5+tile)/4,(w+.5+tile)/4
            elif slot>=0:
                U = (96*slot+48+u*82)/1024
                V = (976+(w-(.75 if axis!=2 else 0))*54)/1024
            else:
                U = ox+u*.39
                V = oy+w*.381 if axis==2 else .025+w*.466
            uv.append((U,1-V))
            ao = 1 if floor or slot>=0 else min(1,.86+z*.38)*(.83+.17*max(0,n.z))
            if c==gold:
                # Amber shadow and pale hot edge on separate nugget facets.
                tint = (1,1,.66) if n.z>.7 else (1,.42,.042) if n.x>0 else (.82,.225,.019)
            col.append([round(255*min(1,k*ao)) for k in tint]+[255])
    xyz = np.array(pos,'<f4')
    attrs = dict(POSITION=stream(xyz,'VEC3',5126,min=xyz.min(0).tolist(),max=xyz.max(0).tolist()),
                 NORMAL=stream(np.array(norm,'<f4'),'VEC3',5126),
                 TEXCOORD_0=stream(np.array(uv,'<f4'),'VEC2',5126),
                 COLOR_0=stream(np.array(col,'u1'),'VEC4',5121,normalized=True))
    indices = stream(np.array([t.loops for t in mesh.loop_triangles],'<u2').flatten(),'SCALAR',5123)
    assert np.allclose(xyz.min(0),(-.5,0,-.5)) and np.allclose(xyz.max(0),(.5,h,.5))
    assert np.allclose(np.linalg.norm(norm,axis=1),1,atol=.001), path
    assert len(mesh.loop_triangles)<2000
    name = path.relative_to(OUT).with_suffix('').as_posix()
    images = ['s2_band_'+path.stem[-1]+'_albedo' if floor else 's2_tile_stone_albedo']
    mat = dict(name='Painted slate',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),
               metallicFactor=0,roughnessFactor=.35 if floor or name=='ore_vein' else .66))
    doc = dict(asset=dict(version='2.0',generator='Blender 5.3 / AR-122'),
               scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name=name,mesh=0)],
               meshes=[dict(name=name,primitives=[dict(attributes=attrs,indices=indices,material=0)])],
               materials=[mat],textures=[dict(source=i) for i in range(1)],
               images=[dict(uri=Path(os.path.relpath(TEX/(t+'.png'),path.parent)).as_posix()) for t in images],
               buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=acc)
    if name=='ore_vein':
        png = ore_atlas()
        doc['images'] = [dict(bufferView=len(views),mimeType='image/png')]
        views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(png)))
        buf.extend(png)
        buf.extend(bytes(-len(buf)%4))
        doc['buffers'][0]['byteLength'] = len(buf)
    js = json.dumps(doc,separators=(',',':')).encode()
    js += b' '*(-len(js)%4)
    assert all((path.parent/im['uri']).is_file() for im in doc['images'] if 'uri' in im)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(buf),len(js),b'JSON')+
                     js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    print(name,len(mesh.loop_triangles),flush=True)


def header(path):
    data = path.read_bytes()
    return json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])

if ORE_ONLY:
    paths = [OUT/'ore_vein.glb']
else:
    atlas()
    paths = sorted(OUT.rglob('*.glb'))
    assert len(paths)==36
for path in paths:
    old = header(path)
    rng = Random(path.relative_to(OUT).as_posix())
    vertices,faces,colors,turn = [],[],[],0
    floor = path.stem.startswith('floor')
    h = .1 if floor else .3 if path.stem=='rock_stub' else 1.5
    height = h
    if path.parent==OUT:
        geology(path.stem,h)
    else:
        masonry(path.stem,path.parent.name,floor)
    export(path,h,floor)


    new = header(path)
    assert new['nodes']==old['nodes'], path
    for key in ('min','max'):
        assert np.allclose(new['accessors'][0][key],old['accessors'][0][key]), path
    assert len(new['materials'])==len(new['meshes'][0]['primitives'])==1

def preview():
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 4
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.new('Fill')
    scene.world.color = (.49,.47,.46)
    bpy.ops.object.camera_add()
    cam = bpy.context.object
    scene.camera = cam
    cam.data.type = 'ORTHO'
    cam.rotation_euler = (radians(55),0,radians(135))
    R = cam.rotation_euler.to_matrix()
    cam.location = R @ Vector((0,0,24))
    for direction,power,color in [((-.8,.7,1),3.1,(1,.86,.7)),((.8,-1,.6),2,(1,.62,.31))]:
        bpy.ops.object.light_add(type='SUN')
        lamp = bpy.context.object
        lamp.rotation_euler = Vector(direction).to_track_quat('Z','Y').to_euler()
        lamp.data.energy,lamp.data.color,lamp.data.angle = power,color,.43
    def emission(rgb):
        m = bpy.data.materials.new('Paper')
        m.use_nodes = True
        e = m.node_tree.nodes.new('ShaderNodeEmission')
        e.inputs[0].default_value = (*rgb,1)
        m.node_tree.links.new(e.outputs[0],m.node_tree.nodes['Material Output'].inputs[0])
        return m
    ink = emission((1.15,.86,.51))
    bpy.ops.mesh.primitive_plane_add(size=40,location=R@Vector((0,0,-6)))
    bg = bpy.context.object
    bg.rotation_euler = cam.rotation_euler
    bg.data.materials.append(emission((.016,.015,.019)))
    bg.visible_diffuse = bg.visible_glossy = bg.visible_shadow = False
    models = {}
    for path in paths:
        bpy.ops.import_scene.gltf(filepath=str(path),import_pack_images=False)
        obj = next(o for o in bpy.context.selected_objects if o.type=='MESH')
        obj.hide_render = True
        models[path] = obj
    if ORE_ONLY:
        for ob in scene.objects:
            if ob.type=='LIGHT':
                ob.hide_render = True
        return patch_preview(cam,models,bg)

    def sheet(folder,items,cols):
        rows = len(items)//cols
        W,H = cols*2.16,rows*2.56
        cam.data.ortho_scale = max(W,H)
        scene.render.resolution_x,scene.render.resolution_y = cols*180,rows*214
        labels = []
        for i,path in enumerate(items):
            obj = models[path]
            obj.hide_render = False
            x,y = (i%cols+.5)*2.16-W/2,H/2-(i//cols+.5)*2.56
            obj.location = R@Vector((x,y+.14,0))-Vector((0,0,obj.dimensions.z/2))
            bpy.ops.object.text_add(location=R@Vector((x,y-1.015,2)))
            label = bpy.context.object
            labels.append(label)
            label.rotation_euler = cam.rotation_euler
            label.visible_shadow = False
            font = label.data
            font.body = path.stem.replace('_',' ').title()
            if folder in (OUT,OUT/'bands') and path.parent.name in bands:
                font.body = path.parent.name.replace('_',' ').title()+' / '+font.body
            font.align_x = font.align_y = 'CENTER'
            font.size = min(.153,3.65/len(font.body))
            font.materials.append(ink)
        scene.render.filepath = str(folder/'model-preview.png')
        bpy.ops.render.render(write_still=True)
        for ob in labels+[models[p] for p in items]:
            ob.hide_render = True

    main = [OUT/(s+'.glb') for s in ('soft_rock_a','soft_rock_b','soft_rock_c','soft_rock_d',
            'soft_rock_dripping','hard_rock','hard_rock_b','ore_vein','bedrock','rock_stub')]
    sheet(OUT/'rock_variants',main,5)
    sheet(OUT/'finds',[p for p in paths if p.parent.name=='finds'],3)
    all_bands = []
    for band in bands:
        folder = OUT/'bands'/band
        group = sorted(folder.glob('*.glb'),reverse=True)
        sheet(folder,group,5)
        all_bands.extend(group)
    sheet(OUT/'bands',all_bands,5)
    sheet(OUT,main+all_bands+[p for p in paths if p.parent.name=='finds'],6)

    for ob in scene.objects:
        if ob.type in ('LIGHT','MESH'):
            ob.hide_render = True
    patch_preview(cam,models,bg)
def patch_preview(cam,models,bg):
    # Approximate the compatibility renderer's display-space overlay on albedo.
    scene.view_settings.view_transform = 'Standard'
    scene.render.resolution_x,scene.render.resolution_y = 800,570
    cam.data.ortho_scale = 9.35
    cam.location.z += .75
    for path,obj in models.items():
        tree = obj.active_material.node_tree
        bs = tree.nodes.get('Principled BSDF')
        src = bs.inputs['Base Color'].links[0].from_socket
        def node(kind,source,value):
            n = tree.nodes.new(kind)
            tree.links.new(source,n.inputs[0])
            n.inputs[1].default_value = value
            return n.outputs[0]
        if path.parent==OUT and path.stem != 'bedrock':
            mix = tree.nodes.new('ShaderNodeMixRGB')
            mix.inputs[0].default_value = .12
            tree.links.new(node('ShaderNodeGamma',src,1/2.2),mix.inputs[1])
            mix.inputs[2].default_value = (.02,.03,.06,1)
            src = node('ShaderNodeGamma',mix.outputs[0],2.2)
        diffuse = tree.nodes.new('ShaderNodeBsdfDiffuse')
        tree.links.new(src,diffuse.inputs[0])
        tree.links.new(diffuse.outputs[0],tree.nodes.get('Material Output').inputs[0])
    bpy.ops.object.light_add(type='SUN')
    key = bpy.context.object
    key.rotation_euler = Vector((-.6,.8,1.4)).to_track_quat('Z','Y').to_euler()
    key.data.energy = 2.6
    key.data.angle = .5
    bpy.ops.object.light_add(type='SUN')
    fill = bpy.context.object
    fill.rotation_euler = Vector((1,.25,.35)).to_track_quat('Z','Y').to_euler()
    fill.data.energy = 1.36
    fill.data.angle = .85
    scene.world.color = (.58,.58,.58)
    bg.hide_render = False
    bg.active_material.node_tree.nodes.get('Emission').inputs[0].default_value = (.006,.005,.007,1)
    for label in (('ore',) if ORE_ONLY else ('mixed','ore','hall')):
        group = []
        for x in range(6):
            for y in range(6):
                if label=='ore' and y!=2:
                    continue
                name = 'ore_vein' if label=='ore' else Random(17+x*6+y).choice(
                    ['soft_rock_'+c for c in 'abcd']+['hard_rock','hard_rock_b','bedrock'])
                if label=='hall' and (x==2 or y==3 or x>=4 or y==0):
                    name = 'bands/drains/floor_'+('a' if (x+y)%2 else 'b')
                obj = models[OUT/(name+'.glb')].copy()
                scene.collection.objects.link(obj)
                group.append(obj)
                obj.hide_render = False
                obj.location = (x-2.5,2.5-y,0)
                obj.rotation_mode = 'XYZ'
                obj.rotation_euler.z = ((x*2654435761 ^ y*40503 ^ x*y*97)%4)*pi/2
        if label=='ore':
            # Compare rotated tiles with identical neighbours.
            for obj in group.copy():
                back = obj.copy()
                group.append(back)
                scene.collection.objects.link(back)
                back.rotation_euler.z = 0
                obj.location.y = 1.6
                back.location = -obj.location
        scene.render.filepath = str(OUT.parents[2]/'design/art-s2'/('ar-122-'+label+'.png'))
        bpy.ops.render.render(write_still=True)
        for obj in group:
            obj.hide_render = True

if '--export-only' not in sys.argv:
    preview()
