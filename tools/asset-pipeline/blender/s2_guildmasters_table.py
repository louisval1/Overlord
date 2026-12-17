"""Run with blender -b --factory-startup -t 8 -P s2_guildmasters_table.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/guildmasters_table"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


import tempfile
import zlib
import numpy as np

scratch = Path(tempfile.mkdtemp(prefix="s2_table_"))
slate, edge, black, red, rust, gold, fire, teal, paper, ink, oak, dark, chart_tile = range(13)
palette = "806077 B48578 43334F D71330 99112A F99A13 FFF38C 419888 FFD281 AE643C C56922 903E17 FAD08A".split()
rng = np.random.default_rng(107)
atlas = np.zeros((1024,1024,3),np.uint8)


def tile(i):
    if i==12:
        return 512,512,512
    if i>=10:
        return (i-10)*256,768,256
    return i%4*256,i//4*256,256


def paint(i):
    x0,y0,n = tile(i)
    y,x = np.mgrid[:n,:n]/n
    wood = i in (oak,dark)
    v = y + (.025*np.sin(8*x+14*y) if wood else .31*x)
    light = .78+.28*y+.06*np.cos(4*x)
    if i==gold:
        light = .88+.34*np.sin(10*y-4*x)+.25*y
    # Layer tapered, broken strokes along grain or diagonally across stone.
    for scale in (5,14,38,90):
        noise = rng.normal(0,.052,(scale*3,scale))
        u = x*scale*.35
        t = (v+.5)*scale
        def sample(k):
            j = t.astype(int)+k
            return noise[j,u.astype(int)]*(1-u%1)+noise[j,u.astype(int)+1]*(u%1)
        light += sample(0)*(1-t%1)+sample(1)*(t%1)
    border = np.minimum.reduce([x,y,1-x,1-y])
    light -= .23*np.exp(-border*32)
    rim = np.exp(-((np.minimum(x,1-y)-.049-.008*np.sin(v*36))/.018)**2)
    rgb = light[:,:,None]*list(bytes.fromhex(palette[i]))+rim[:,:,None]*[78,56,28]
    # Scumbled underpainting, then broad curved strokes and split bristle tips.
    # Keep the middle layer wide enough to survive a 16-pixel mip.
    cloth = i in (red,rust)
    warm = np.clip(.32 + .66*y - .31*x + .16*np.sin(6*x+4*y),0,1)
    rgb *= (.79 + .30*warm[...,None])
    rgb += warm[...,None]*[35,13,0] + (1-warm[...,None])*[0,1,21]
    for count,length,width,opacity in [(38,.29,.096,.40),(92,.17,.038,.39),(175,.088,.009,.41)]:
        for _ in range(count):
            cx,cy = rng.random(2)
            angle = rng.normal(.06,.085) if wood else rng.normal(1.35 if cloth else .55,.30)
            ca,sa = cos(angle),sin(angle)
            L,W = length*rng.uniform(.55,1.4),width*rng.uniform(.45,1.25)
            def span(c,r):
                return slice(max(0,int((c-r)*n)),min(n,int((c+r)*n)+1))
            region = span(cy,L*abs(sa)+2*W),span(cx,L*abs(ca)+2*W)
            dx,dy = x[region]-cx,y[region]-cy
            u = (ca*dx+sa*dy)/L
            t = (ca*dy-sa*dx)/W + rng.uniform(-.52,.52)*u*u
            dab = np.clip((1-u*u-t*t+.14*np.sin(23*t+3*u))*3,0,1)
            dab *= opacity*(.78+.22*np.cos(14*t+u))
            bright = rng.random() < .40+.25*cy
            pigment = (rgb[region]*1.16+[82,44,8] if bright
                       else rgb[region]*.36+[13,2,22])
            rgb[region] += dab[...,None]*(pigment-rgb[region])
    if wood:
        grain = 2*pi*(7*y+.19*np.sin(7*x+12*y)+.45*np.exp(-((x-.33)**2+3*(y-.58)**2)*36))
        rgb += (np.sin(grain)+.55*np.sin(2*grain))[...,None]*[21,13,5]
    if cloth:
        rgb *= [1.18,.62,.81]
        rgb += np.cos(15*x+2*y+np.sin(4*y))[...,None]*[37,10,7]
    # Painted edge roll-off and broken upper-left catchlight.
    bevel = np.minimum(x,1-y)+.007*np.sin(21*v+7*x)
    shine = np.exp(-((bevel-.061)/.037)**2)*(.67+.33*np.sin(13*x+16*y))
    rgb += shine[...,None]*[122,76,28]
    rgb *= (1-.36*np.exp(-np.minimum(y,1-x)*13))[...,None]
    if i==gold:
        for cx,cy in ((.24,.76),(.68,.39)):
            dx,dy = abs(x-cx),abs(y-cy)
            glint = np.exp(-45*(dx*dx+dy*dy))+np.exp(-28*np.minimum(dx,dy)-6*np.maximum(dx,dy))
            rgb += glint[...,None]*[210,180,112]
    if i in (black,slate,edge,paper,oak,dark,red,rust):
        # Quieter masonry behind the hero objects. Broad washes keep
        # small vaulted blocks from turning into high-contrast stripes.
        mix = {black:.65,slate:.53,edge:.47,paper:.58}.get(i,.24)
        wash = (.69+.24*y+.11*np.sin(5*x+3*y))[...,None]*list(bytes.fromhex(palette[i]))
        rgb = rgb*(1-mix)+wash*mix
    if i==fire:
        core = np.exp(-3*(x-.5)**2-3*(y-.35)**2)
        rgb = np.array([255,63,2])+core[...,None]*[0,165,65]
    if i==chart_tile:
        rgb = rgb*.70+[87,70,48]
        def line(a,b,r=.004,c=(158,73,39)):
            dx,dy=b[0]-a[0],b[1]-a[1]
            t=np.clip(((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy),0,1)
            rgb[(x-a[0]-dx*t)**2+(y-a[1]-dy*t)**2<r*r]=c
        for _ in range(105):
            a,b=rng.uniform(.11,.83,2)
            w,h=rng.uniform(.018,.075,2)
            pts=[(a,b),(a+w,b+.01),(a+w,b+h),(a,b+h),(a,b)]
            for p,q in zip(pts,pts[1:]):
                line(p,q,.003,(190,123,66))
        river=[(.34,0),(.39,.22),(.56,.45),(.49,.59),(.62,.72),(.67,1)]
        for a,b in zip(river,river[1:]):
            line(a,b,.011,(90,146,123))
        for a,b in [((.22,.67),(.54,.23)),((.54,.23),(.74,.79))]:
            for j in range(0,19,2):
                line(tuple(np.add(a,np.subtract(b,a)*(j/19))),
                     tuple(np.add(a,np.subtract(b,a)*((j+1)/19))),.005,(183,45,32))
        for a,b in [(.22,.67),(.54,.23),(.74,.79)]:
            rgb[abs(np.hypot(x-a,y-b)-.046)<.005]=[163,50,30]
        for j in range(8):
            a=j*pi/4
            r=.13 if j%2==0 else .064
            line((.19,.24),(.19+r*cos(a),.24+r*sin(a)),.009)
        rgb[abs(border-.071)<.005]=[160,84,39]
    atlas[y0:y0+n,x0:x0+n]=np.clip(rgb,0,255)


for i in range(13):
    paint(i)


def texture(name, pixels):
    def chunk(key,data):
        return struct.pack(">I",len(data))+key+data+struct.pack(">I",zlib.crc32(key+data))
    path=scratch/(name+".png")
    # PNG Average filter. Predict smooth paint from the left and upper
    # neighbours before compression, preserving the original RGB bytes.
    rows=pixels[::-1].astype(np.uint16)
    prediction=np.zeros_like(rows)
    prediction[:,1:]=rows[:,:-1]
    prediction[1:]+=rows[:-1]
    delta=(rows-prediction//2).astype(np.uint8)
    raw=b"".join(b"\3"+row.tobytes() for row in delta)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",1024,1024,8,2,0,0,0))
                     +chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))
    return bpy.data.images.load(str(path))


albedo=texture("Guildhall",atlas)
mask=np.zeros_like(atlas)
mask[256:512,512:768]=atlas[256:512,512:768]
emission=texture("Candlelight",mask)


def surface(lit):
    mat=bpy.data.materials.new("Guild wax" if lit else "Guildhall")
    mat.use_nodes=True
    mat.use_backface_culling=False
    # RGB only. Alpha is deliberately unlinked.
    tree=mat.node_tree
    bs=tree.nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value=.58
    for img,socket in [(albedo,"Base Color"),(emission,"Emission Color")][:1+lit]:
        node=tree.nodes.new("ShaderNodeTexImage")
        node.image=img
        tree.links.new(node.outputs[0],bs.inputs[socket])
    bs.inputs["Emission Strength"].default_value=4 if lit else 0
    return mat


materials=[surface(False),surface(True)]


def unwrap(mesh,ms):
    uv=mesh.uv_layers.new()
    for poly,i in zip(mesh.polygons,ms):
        normal=poly.normal
        axis=max(range(3),key=lambda k:abs(normal[k]))
        a,b=[k for k in range(3) if k!=axis]
        pts=[mesh.vertices[j].co for j in poly.vertices]
        if i in (oak,dark) and max(p[b] for p in pts)-min(p[b] for p in pts)>max(p[a] for p in pts)-min(p[a] for p in pts):
            a,b=b,a
        x,y,n=tile(i)
        flip = i in (slate,edge,black) and (poly.index*37%13)<6
        for k,offset,dim in [(a,x,0),(b,y,1)]:
            lo,hi=min(p[k] for p in pts),max(p[k] for p in pts)
            for j,p in zip(poly.loop_indices,pts):
                f=(p[k]-lo)/max(hi-lo,1e-8)
                if flip and dim==0:
                    f=1-f
                if i in (slate,edge,black) and normal.z>.9:
                    f=.07*(poly.index*(11+dim)%5)+.70*f
                uv.data[j].uv[dim]=(offset+8+(n-16)*f)/1024


verts, faces, colors = [], [], []
# Blender +Y becomes glTF -Z. Work in local XY for panels.
I = Matrix.Identity(3)
front = Matrix.Rotation(-pi/2, 3, 'X')
side = Matrix.Rotation(pi/2, 3, 'Z')


def face(points, mat):
    faces.append(points)
    colors.append(mat)


def solid(p, outline, depth, mat, rot=I, lip=0):
    start = len(verts)
    n = len(outline)
    for h in (-depth/2, depth/2-lip):
        verts.extend(Vector(p) + rot @ Vector((x, y, h)) for x, y in outline)
    a = list(range(start, start+n))
    face(a[::-1], mat)
    if lip:
        for x,y in outline:
            u=x-(lip if x>0 else -lip)
            v=y-(lip if y>0 else -lip)
            verts.append(Vector(p)+rot@Vector((u,v,depth/2)))
        for i,j in zip(a,a[1:]+a[:1]):
            face([i+n,j+n,j+2*n,i+2*n],mat)
    face([i+(2 if lip else 1)*n for i in a], mat)
    for i, j in zip(a, a[1:]+a[:1]):
        face([i, j, j+n, i+n], mat)


def box(x, y, z, w, d, h, mat, cut=0, rot=I):
    a, b, c = w/2, d/2, cut
    shape = [(-a,-b),(a,-b),(a,b),(-a,b)]
    if c:
        shape = [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),
                 (a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]
    lip = 0
    if (mat in (oak,dark,red,gold) and min(w,d)>.09 and h>.038
            and (not c or w>.25 or w<.18) and max(w,d) < 2.1 and (c==0 or min(a,b)-c>.012)):
        lip=min(.014,h*.24,min(w,d)*.085)
    if mat in (slate,black,edge) and .48<w<.50 and d==.49:
        lip=.012
    solid((x,y,z), shape, h, mat, rot, lip)


def panel(x,y,z,w,h,d,mat,c=0):
    box(x,y,z,w,h,d,mat,c,front)


def circle(r,n):
    return [(r*cos(i*2*pi/n), r*sin(i*2*pi/n)) for i in range(n)]


def disc(x,y,z,r,d,mat,n=12,rot=front):
    solid((x,y,z),circle(r,n),d,mat,rot)




parts = []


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


def part(label):
    parts.append((label,verts.copy(),faces.copy(),colors.copy()))
    verts.clear()
    faces.clear()
    colors.clear()


def export(name, location, angle=0):
    part(name)
    points = [v for _,vs,_,_ in parts for v in vs]
    low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    # Grid footprint includes every hideable part. Preserve vertical scale.
    if name == "map_table":
        for axis, length in enumerate((2,1)):
            factor = length / (high[axis] - low[axis])
            for v in points:
                v[axis] *= factor
            low[axis] *= factor
            high[axis] *= factor
    origin = Vector(((low.x+high.x)/2,(low.y+high.y)/2,low.z))
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    for label,vs,fs,ms in reversed(parts):
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata([v-origin for v in vs],[],fs)
        mesh.update()
        # Bias corner normals toward the adjoining faces, including on the
        # masonry whose triangle budget leaves no room for extra edge loops.
        normals = [poly.normal.lerp(mesh.vertices[j].normal,.26).normalized()
                   for poly in mesh.polygons for j in poly.vertices]
        mesh.normals_split_custom_set(normals)
        mesh.materials.append(materials[name.startswith("candle")])
        unwrap(mesh,ms)
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        obj.parent = root
        root = root or obj
        obj.select_set(True)
    parts.clear()
    path = OUT / (name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                              export_format='GLB',export_texcoords=True)
    data = path.read_bytes()
    gltf = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    tris = sum(gltf['accessors'][p['indices']]['count']//3
               for m in gltf['meshes'] for p in m['primitives'])
    print(name,tris,tuple(round(t,4) for t in high-low),flush=True)
    assert tris < 2000, name
    material, = gltf["materials"]
    assert material.get("alphaMode","OPAQUE") == "OPAQUE"
    assert material["pbrMetallicRoughness"]["metallicFactor"] == 0
    assert ("emissiveTexture" in material) == name.startswith("candle")
    for child in root.children:
        child.name = name + "_" + child.name
    root.location = location
    root.rotation_euler.z = angle


def tabletop_chart(w,h):
    box(0,0,.891,w,h,.024,paper,.028)
    box(0,0,.904,w*.99,h*.985,.005,chart_tile,.027)


for x,y in [(-.38,.14),(.05,-.22),(.31,.24)]:
    taper(x,y,.911,.052,.086,red,.017)
    taper(x,y,.997,.018,.03,red,.034)
    taper(x,y,1.027,.034,.026,red,.012)
part("HeistMarkers")
tabletop_chart(1.32,.82)
for x in (-.63,.63):
    rod((x,-.446,.93),(x,.446,.93),.036,paper,9)
    for y in (-.39,.39):
        rod((x,y-.016,.93),(x,y+.016,.93),.039,gold,6)
for i in range(5):
    box(0,(i-2)*.201,.85,2,.196,.1,oak if i%2 else dark)
box(0,0,.48,1.8,.78,.63,dark,.03)
for s in (-1,1):
    for t in (-1,1):
        x,y=.839*s,.354*t
        box(x,y,.42,.194,.194,.78,oak,.028)
        for z in (.063,.695):
            box(x,y,z,.23,.225,.126,dark,.023)
            box(x,y,z+.04,.235,.23,.028,gold)
        for z in (.32,.615):
            panel(s*.494,t*.401,z,.465,.28,.045,oak,.012)
            disc(s*.494,t*.439,z,.043,.044,gold,6)
    box(0,0,.12 if s<0 else .78,1.89,.84,.076,oak,.02)
panel(0,.47,.57,.528,.645,.042,red,.025)
box(0,.45,.905,.53,.097,.016,red)
for s in (-1,1):
    panel(s*.239,.494,.57,.021,.634,.01,gold)
    rod((s*.112,.502,.7),(-s*.146,.502,.414),.015,gold)
    disc(s*.123,.501,.71,.061,.02,gold,4)
    disc(s*.123,.515,.71,.03,.01,rust,4)
    rod((-s*.12,.503,.45),(-s*.166,.503,.493),.014,gold)
for i in range(11):
    panel((i-5)*.045,.476,.233,.026,.074,.02,gold)
for i in range(2):
    for dz,h,m in [(.031,.049,paper),(.006,.012,dark),(.06,.012,[red,red][i])]:
        box(-.834,-.21,.9+i*.066+dz,.25,.32,h,m,0,Matrix.Rotation(.21*(-1)**i,3,'Z'))
export("map_table",(0,.18,.1))

pins = [(-.66,.66),(-.18,.99),(.02,.45),(.45,.27),(.75,.63)]
for a,b in zip(pins,pins[1:]+pins[:1]):
    rod((a[0],.032,a[1]),(b[0],.032,b[1]),.009,red)
for x,z in pins:
    disc(x,.029,z,.041,.07,gold,8)
part("StringPins")
# A single solid recto/verso map, recessed inside amber rails. The frame
# and map share the root so hiding StringPins never hides the artwork.
panel(0,.002,.65,1.86,1.16,.036,chart_tile)
for sign in (-1,1):
    panel(sign*.95,.013,.65,.10,1.30,.058,dark,.018)
    panel(0,.013,.65+sign*.60,1.82,.10,.058,oak,.015)
    for depth in (.037,-.005):
        panel(sign*.907,depth,.65,.022,1.12,.021,gold)
        panel(0,depth,.65+sign*.553,1.82,.022,.021,gold)
for x in (-.93,.93):
    for z in (.07,1.23):
        disc(x,.035,z,.05,.047,gold,8)
export("wall_map",(0,-1.445,.546))


def relief(points,y,d,mat):
    # Counterclockwise XZ outline, viewed from -Y.
    solid((0,y,0),points,d,mat,Matrix.Rotation(pi/2,3,'X'))


panel(0,0,.85,.8,.9,.07,dark)
for s in (-1,1):
    panel(s*.368,.041,.85,.064,.9,.06,gold)
    panel(0,.041,.432 if s<0 else 1.268,.68,.064,.06,gold)
    panel(s*.33,.055,.85,.012,.78,.04,ink)
relief([(-.14,1.27),(0,1.22),(.14,1.27),(0,1.4)],.05,.07,gold)
relief([(-.27,.47),(.27,.47),(.29,.74),(.19,.82),(.12,1.06),
        (0,1.15),(-.12,1.06),(-.19,.82),(-.29,.74)],.044,.025,red)
relief([(-.15,.83),(0,.665),(.15,.83),(0,1.0)],.062,.016,black)
for s in (-1,1):
    rod((s*.084,.071,.845),(s*.029,.071,.826),.011,gold)
    rod((s*.25,.07,.785),(0,.07,.63),.024,rust)
loop = [(x*.089*(1-y*.48),.05,.1500+y*.1332) for x,y in circle(1,16)]
for a,b in zip(loop,loop[1:]+loop[:1]):
    rod(a,b,.018,oak)
rod((0,.05,.27),(0,.05,.425),.022,oak)
for i in range(4):
    disc(0,.05,.28+i*.026,.042,.02,gold,8,I)
export("portrait",(1.422,-.617,.63),pi/2)


def arch(x,y,z,r,width,depth,count):
    for i in range(count):
        a,b = (i+.014)*pi/count,(i+.986)*pi/count
        relief([(x+t*cos(u),z+t*sin(u)) for t,u in
                [(r,a),(r+width,a),(r+width,b),(r,b)]],
               y,depth,edge if i%3 else slate)


def skull(x,y,z):
    panel(x,y,z,.184,.168,.128,paper,.045)
    panel(x,y+.018,z-.09,.104,.058,.088,paper)
    for s in (-1,1):
        disc(x+s*.045,y+.065,z-.008,.033,.008,black,5)
    disc(x,y+.065,z-.048,.015,.008,black,3)


arch(0,0,1.1,.38,.12,.35,12)
panel(0,-.15,.55,.89,1.1,.05,black)
relief([(.41*cos(i*pi/12),1.1+.41*sin(i*pi/12)) for i in range(13)],-.15,.05,black)
for s in (-1,1):
    for i in range(5):
        box(s*.44,0,.11+i*.22,.12,.35,.216,slate if i%2 else edge)
for i in range(3):
    z = .055+i*.394
    box(0,0,z,.99,.35,.09,edge,.012)
    for x in (-.231,0,.231):
        skull(x,.038,z+.244)
    for s in (-1,1):
        a,b = (-.17,.128+s*.018,z+.105+s*.036),(.17,.128+s*.018,z+.105-s*.036)
        rod(a,b,.017,paper,4)
        for p in (a,b):
            disc(*p,.028,.04,paper,5)
export("skull_niche",(1.31,.614,.52),pi/2)


def candles(spec):
    for x,y,z,r,h in spec:
        # Swollen base and a swept, tapering tongue.
        start=len(verts)
        taper(x,y,z+h-.075,.009,.024,fire,.027,8)
        taper(x,y,z+h-.051,.027,.026,fire,.016,8)
        taper(x,y,z+h-.025,.016,.025,fire,.001,8)
        for v in verts[start:]:
            v.x += .016*((v.z-z-h+.075)/.075)**3
    part("Flames")
    for x,y,z,r,h in spec:
        taper(x,y,z,r,h-.085,paper,r*.93,9)
        taper(x,y,z+h-.09,.006,.024,black,.006,4)
        for a in (0,1.8,3.6):
            taper(x+.91*r*cos(a),y+.91*r*sin(a),z+(h-.085)*.54,
                  .007,(h-.085)*.46,paper,r*.24,5)


candles([(0,-.035,0,.068,.5),(-.091,.051,0,.054,.32),(.091,.054,0,.054,.29)])
export("candle_cluster",(.825,.19,1))
candles([(0,0,.97,.033,.23)]+[(x,y,.86,.028,.2) for x,y in circle(.112,4)])
taper(0,0,0,.034,.97,gold,.026,8)
for z in (.14,.42,.74,.95):
    taper(0,0,z,.045,.02,gold,.052,8)
for x,y in circle(.112,4):
    rod((0,0,.141),(x,y,.025),.026,black)
    taper(x,y,0,.038,.052,slate,.03)
    rod((0,0,.795),(x,y,.855),.018,gold)
    taper(x,y,.83,.018,.03,gold,.038)
export("candle_stand",(-1.245,-.97,.1))


def chair():
    for sign in (-1,1):
        for z in (.085,.545):
            box(sign*.256,.25,z,.087,.096,.036,gold,.012)
        rod((sign*.228,-.192,.858),(0,-.192,1.024),.019,gold)
    box(0,0,.393,.56,.54,.087,dark,.025)
    box(0,.008,.46,.483,.448,.067,red,.044)
    box(0,-.25,.65,.49,.08,.46,dark)
    relief([(-.18,.497),(.18,.497),(.18,.795),(0,.94),(-.18,.795)],-.202,.044,red)
    for s in (-1,1):
        x = s*.256
        box(x,-.256,.501,.088,.088,1.002,oak,.009)
        box(x,.25,.29,.081,.082,.58,oak,.009)
        box(x,0,.588,.088,.6,.072,oak,.009)
        box(x,0,.16,.05,.485,.054,dark)
        for z in (.056,.94):
            box(x,-.25,z,.088,.1,.081,dark)
        taper(x,-.25,1,.044,.1,gold,.002,4)
        rod((x,-.25,.852),(0,-.25,1.05),.047,oak,4)
    for i in range(3):
        for j in range(3):
            disc((i-1)*.126,-.176,.56+j*.103,.016,.018,gold,6)
    disc(0,-.239,1.004,.093,.098,gold,8)
    disc(0,-.18,1.004,.054,.023,red,4)
    box(0,.25,.154,.476,.057,.063,dark)


chair()
export("chair",(-.39,-.631,.1),-.19)
chair()
# Pleated cloak falls over both sides of the chair crest.
rows = [(-.3,.17,.19),(-.3,.83,.155),(-.25,1.058,.13),
        (-.132,.96,.15),(-.053,.68,.17),(.042,.536,.203),
        (.262,.523,.205),(.265,.175,.21),(.27,.042,.24)]
start = len(verts)
for j,(y,z,w) in enumerate(rows):
    for i in range(9):
        fold = .029*(i%2)
        verts.append(Vector(((i-4)*w/4+.024*sin(j),y+(fold*.02 if j<2 else fold),z+fold+.015*sin(i+j))))
for j in range(len(rows)-1):
    for i in range(8):
        k = start+j*9+i
        face([k,k+1,k+10,k+9],red if i%3 else rust)
export("chair_cloaked",(.61,1.075,.1),pi-.69)


box(0,0,.02,3,3,.04,black)
for i in range(6):
    for j in range(6):
        box((i-2.5)*.502,(j-2.5)*.502,.0695,.49,.49,.059,
            [slate,black,black,slate,black][(i*7+j*j+3*j)%5],.021)
for x,y in [(-1.19,-.52),(-1.107,.021),(.97,.58),(-.66,1.21)]:
    for i in range(6):
        box(x+.024*sin(5*i),y+i*.026,.0994,.017+.071*abs(sin(i+x*5)),.009,.0012,ink)
export("floor_3x3",(0,0,0))

# Two perpendicular spans. The inner wall planes follow the tile perimeter.
for turn in range(2):
    start = len(verts)
    box(0,-1.57,1.29,2.965,.09,2.58,black)
    for row in range(9):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.562,.144+row*.287,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.275,
                edge if (row+col*3)%5<2 else slate)
    for s in (-1,1):
        box(s*1.36,-1.55,1.28,.272,.14,2.56,slate)
        if turn and s<0:
            continue
        for i in range(4):
            box(s*1.386,-1.46,.152+i*.304,.218,.32,.3,slate)
        for z in (.12,1.18):
            box(s*1.372,-1.44,z,.256,.36,.19,edge)
    arch(0,-1.459,1.2,1.245,.155,.32,9)
    box(0,-1.548,2.534,3,.144,.132,slate)
    if turn:
        for i in range(start,len(verts)):
            verts[i] = side @ verts[i]
# Ossuary on the exposed end pier.
arch(-1.368,-1.254,.939,.093,.032,.055,6)
panel(-1.368,-1.281,.843,.193,.224,.04,black)
skull(-1.368,-1.242,.877)
export("wall_corner",(.06,-.06,.1))


pair=(-1,1)
trim=gold
rope=ink

def top(x,y,z,r,h,m,n=10):
    disc(x,y,z,r,h,m,n,I)


def bench(w=1,h=.8):
    for s in pair:
        for t in pair:
            x,y = s*(w/2-.13),t*.29
            box(x,y,(h-.04)/2,.12,.12,h-.04,dark,.02)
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


def chart(x,y,z,wall=False):
    rot = front if wall else I
    def mark(u,v,d,w,h,m,a=0):
        p = Vector((x,y,z))+rot@Vector((u,v,d))
        box(*p,w,h,.012,m,0,rot@Matrix.Rotation(a,3,'Z'))
    mark(0,0,0,.76,.72,chart_tile)
    for u,v in [(-.21,.18),(.24,-.22),(.14,.08)]:
        mark(u,v,.025,.095,.095,red,.78)
    for s in pair:
        mark(s*.36,0,.018,.044,.76,rope)


def books(x,y,z,n=3):
    for i in range(n):
        rot=Matrix.Rotation(.17*(-1)**i,3,'Z')
        for dz,h,m in [(.04,.056,paper),(.01,.02,dark),(.07,.02,[teal,red,oak][i%3])]:
            box(x,y,z+i*.08+dz,.34,.24,h,m,0,rot)


def second():
    board()
    chart(0,-.082,1.1,True)
    export("tier2_map_wall",(6,0,0))
    board()
    for i in range(3):
        for j in range(2):
            x,z=.25*(i-1),.89+j*.42
            panel(x,-.08,z,.2,.32,.02,paper)
            disc(x,-.055,z+.045,.065,.04,slate,7)
            panel(x,-.05,z-.056,.145,.06,.03,teal,.02)
            disc(x,-.05,z+.135,.021,.04,red,6)
    export("tier2_informant_board",(8,0,0))

def bell(x,y,z,r):
    taper(x,y,z,r,.08,gold,r*.81,12)
    taper(x,y,z+.08,r*.81,.35,gold,r*.42,12)
    for dz,k in [(.088,.83),(.35,.55)]:
        top(x,y,z+dz,r*k,.034,gold,12)
    top(x,y,z+.455,.06,.11,dark)
    top(x,y,z-.03,.054,.1,rope)


def third():
    bench(2)
    chart(0,0,.81)
    for x in (-.65,0,.65):
        box(x,-.365,1.04,.05,.05,.51,gold)
        panel(x,-.36,1.17,.34,.21,.04,red,.03)
        disc(x,-.33,1.17,.068,.03,gold,4)
    for x in (-.63,.63):
        books(x,.1,.8)
    export("tier3_war_room_table",(10,0,0))
    for s in pair:
        box(s*.38,0,.74,.12,.18,1.48,oak,.025)
        box(s*.38,0,.08,.17,.74,.16,dark,.03)
        top(s*.38,0,1.54,.075,.13,gold)
    box(0,0,1.42,.98,.21,.13,dark)
    bell(0,0,.9,.31)
    rod((0,0,.88),(0,.16,.34),.024,rope)
    taper(0,.16,.19,.075,.17,rope,.03)
    export("tier3_recall_bell",(12,0,0))


second()
third()


def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


scene.world = bpy.data.worlds.new("Crypt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.054,.037,.064,1)
for pos,power,size,color in [
        ((-3,2,6),195,4,(1,.78,.59)),((1,4,4),107,3,(.78,.82,1)),
        ((-1,-3,5),260,3,(.74,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
    lamp.data.color = color
    aim(lamp,(0,0,1))
for pos,power in [((-1.245,-.97,1.28),12)]+[
        ((-1.245+x,-.97+y,1.13),12) for x,y in circle(.112,4)]+[
        ((.825,.155,1.47),14),((.734,.241,1.29),8),((.916,.244,1.26),8)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.32,.048),power,.105
bpy.ops.object.camera_add(location=(-5,5,6.211))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.26))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.36
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 5
scene.view_settings.view_transform='Standard'
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 840
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / 'model-preview.png')
print("SCRATCH",scratch,flush=True)
bpy.ops.render.render(write_still=True)



# Separate contact sheet, kept out of the game directory.
scene.render.resolution_x=scene.render.resolution_y=480
scene.render.filepath=str(scratch/"zoom.png")
bpy.ops.render.render(write_still=True)
view=scene.camera.rotation_euler.to_quaternion()
for obj in scene.objects:
    if obj.type=="MESH":
        obj.hide_render=True
    elif obj.type=="LIGHT" and obj.data.type=="POINT":
        obj.hide_render=True
for j,label in enumerate(("tier2_map_wall","tier2_informant_board","tier3_war_room_table","tier3_recall_bell")):
    obj=scene.objects[label]
    obj.hide_render=False
    obj.location=Vector((0,0,.43))+view@Vector(((j%2-.5)*2.42,(.5-j//2)*2.33,0))
    obj.rotation_euler.z=.47
scene.render.filepath=str(scratch/"upgrades.png")
bpy.ops.render.render(write_still=True)
