"""AR-108. blender -b --factory-startup -t 4 --python-exit-code 1 -P s2_cellar_kitchen.py"""
import subprocess
import tempfile
import numpy as np
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/cellar_kitchen"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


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
    # Roll the exposed upper lip of long planks and the mantel inward.
    if rot==I and c and w>1.8 and d>.14 and h>=.09:
        lip = .016
        solid((x,y,z-lip/2), shape, h-lip, mat, rot)
        n = len(shape)
        lower = faces[-n-1]
        top = list(range(len(verts),len(verts)+n))
        faces[-n-1] = top
        verts.extend(Vector((x+u*(1-lip/a),y+v*(1-lip/b),z+h/2)) for u,v in shape)
        for i in range(n):
            face([lower[i-1],lower[i],top[i],top[i-1]],mat)
    else:
        solid((x,y,z), shape, h, mat, rot)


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



def relief(points,y,d,mat):
    # Counterclockwise XZ outline, viewed from -Y.
    solid((0,y,0),points,d,mat,Matrix.Rotation(pi/2,3,'X'))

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

def vessel(x,y,profile,mats,n=10):
    """Turn a bottom-to-rim profile, including any inward lip."""
    start = len(verts)
    for z,r in profile:
        verts.extend(Vector((x+a,y+b,z)) for a,b in circle(r,n))
    face(list(reversed(range(start,start+n))),mats[0])
    for mat in mats:
        for j in range(n):
            a,b = start+j,start+(j+1)%n
            face([a,b,b+n,a+n],mat)
        start += n
    face(list(range(start,start+n)),mats[-1])


def link(x,y,z,w,h,r,mat,turn=0):
    # Faceted oval tube with a square cross section.
    start = len(verts)
    rot = Matrix.Rotation(turn,3,'Z')
    for u,v in circle(1,6):
        for dr,dy in ((r,-r),(r,r),(-r,r),(-r,-r)):
            verts.append(Vector((x,y,z))+rot @ Vector(((w+dr)*u,dy,(h+dr)*v)))
    for i in range(6):
        a,b = start+4*i,start+4*((i+1)%6)
        for j in range(4):
            k = (j+1)%4
            face([a+j,a+k,b+k,b+j],mat)


# Swatches in display space. The painter mixes aubergine shadows and honey edges.
oak, dark, grain, gold, bronze = '945032','582c25','aa643e','ffbf47','b36a32'
slate, edge, black, rust, red = '615976','968796','221d30','695566','984238'
leaf, paper, ink, broth = '91ac39','ffe29b','c48848','fc6319'
fire, ember, crimson, iron = 'ffb51b','f64406','e21626','39374c'
coal, soot, crust, cheese = 'fe4110','40394c','df8935','ffc129'
BASE = '49b1abf55f75433e14994e677843f8f5af2f98b2'
tmp = Path(tempfile.mkdtemp(prefix='s2-kitchen-'))
models = {}


def unpack(data):
    end = 20 + struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:end]), data[end+8:]


def bounds(doc):
    acc = [doc['accessors'][p['attributes']['POSITION']]
           for m in doc['meshes'] for p in m['primitives']]
    lo = np.min([a['min'] for a in acc],axis=0)
    hi = np.max([a['max'] for a in acc],axis=0)
    # Convert glTF depth bounds to Blender Y.
    return np.array([[lo[0],-hi[2],lo[1]],[hi[0],-lo[2],hi[1]]])


def pack(islands):
    # Height-sorted shelves, with four texels of replicated paint per side.
    for scale in range(640,0,-25):
        x = y = row = 0
        rects = []
        for w,h in islands:
            a,b = [max(7,round(scale*t))+8 for t in (w,h)]
            if x+a>1024:
                x,y,row = 0,y+row,0
            if y+b>1024 or a>1024:
                break
            rects.append((x,y,a,b))
            row = max(row,b)
            x += a
        else:
            return rects
    raise ValueError('atlas overflow')


def strokes():
    """Scumble broken, tapered marks over one another with a split brush."""
    rng = np.random.default_rng(308)
    field = np.zeros((1024,1024),np.float32)
    for count,length,width,alpha in [(950,44,19,.73),(2200,21,10,.56),(3400,10,5,.32)]:
        for _ in range(count):
            x,y = rng.integers(0,1024,2)
            r = int(length*rng.uniform(.52,1.32))
            tilt = rng.choice([-.48,.31,.46,.62]) + rng.uniform(-.22,.22)
            height = round(width*1.6+abs(tilt)*r)
            region = np.s_[max(0,y-height):y+height,max(0,x-r):x+r]
            a = (np.arange(max(0,x-r),min(x+r,1024))-x)/r
            b = (np.arange(max(0,y-height),min(y+height,1024))-y)[:,None]
            t = (b-tilt*a*r)/width + rng.uniform(-.6,.6)*a*a
            coverage = np.clip((1-a*a-t*t)*1.6,0,1)*alpha
            field[region] += coverage*(rng.uniform(-1,1)-field[region])
    return field


marks = strokes()


def soften(mesh):
    # Blend the normal of each face toward the corner bisector. Round vessels
    # get stronger smoothing than broad planks and masonry.
    normals = []
    for p in mesh.polygons:
        p.use_smooth = True
        for i in p.vertices:
            n = mesh.vertices[i].normal
            weight = .57 if n.dot(p.normal)>.79 else .21
            normals.append(p.normal.lerp(n,weight).normalized())
    mesh.normals_split_custom_set(normals)


def paint(name, batches):
    islands = []
    for mesh,swatches in batches:
        uv = mesh.uv_layers.new().data
        for p,col in zip(mesh.polygons,swatches):
            vs = [mesh.vertices[i].co for i in p.vertices]
            axis = max((v-vs[i-1] for i,v in enumerate(vs)),key=lambda v:v.length).normalized()
            if axis.z < -.01 or (abs(axis.z)<.01 and axis.x<0):
                axis.negate()
            across = p.normal.cross(axis)
            if across.z<0:
                across.negate()
            xy = np.array([(v.dot(axis),v.dot(across)) for v in vs])
            xy -= xy.min(0)
            size = xy.max(0).clip(.001)
            islands.append((size,xy/size,p,uv,col,axis.z,across.z))
    islands.sort(key=lambda i:-i[0][1])
    rects = pack([i[0] for i in islands])
    atlas = np.zeros((1024,1024,4),np.float32)
    atlas[:,:,3] = 1
    mask = np.zeros_like(atlas)
    mask[:,:,3] = 1
    rng = np.random.default_rng(108)
    # Layer broad dry strokes and finer bristle marks at a slant.
    yy,xx = np.indices((1024,1024))
    def wash(w,h):
        a = (xx+.48*yy)/w
        b = (yy-.32*xx+2*np.sin(xx/13))/h
        i,j = np.floor(a).astype(int),np.floor(b).astype(int)
        u,v = a-i,b-j
        noise = rng.uniform(-1,1,(1024,1024))
        return sum(noise[(j+t)%1024,(i+s)%1024]*(u if s else 1-u)*(v if t else 1-v)
                   for s in (0,1) for t in (0,1))
    broad = wash(42,19)
    brush = broad*.16+wash(18,10)*.09+marks*.34
    for (size,xy,p,uv,col,az,bz),(x,y,w,h) in zip(islands,rects):
        for k,pos in zip(p.loop_indices,xy):
            uv[k].uv = (pos*(w-9,h-9)+(x+4.5,y+4.5))/1024
        region = np.s_[y:y+h,x:x+w]
        v,u = np.ogrid[:h,:w]
        u,v = ((u-4)/(w-9)).clip(0,1),((v-4)/(h-9)).clip(0,1)
        stroke = brush[region]*.78
        nx,ny,nz = p.normal
        cx,cy,cz = p.center
        light = .748+.17*nz+.155*nx+.085*ny+rng.uniform(-.074,.074)
        glaze = broad[region]*.39+marks[region]*.33+.35*(v-.5)+.2*nx
        shade = light+stroke+.21*(v-.5)+.08*np.sin(5*u+cy*9)
        timber = col in (oak,dark,grain)
        if timber:
            knot = np.hypot((u-rng.uniform(.17,.83))*6,(v-rng.uniform(.29,.71))*2)
            rings = v*39+np.sin(u*8+cy*15)+3*np.exp(-knot*knot)+stroke*1.3
            shade += .14*np.sin(rings)+.058*np.sin(2.1*rings)-.31*np.exp(-knot*knot*20)
        if col==crimson:
            shade += .16*np.sin(u*16+v*2)+.075*np.sin(u*34-v*3)
        d = np.minimum(np.minimum(u,1-u)*size[0],np.minimum(v,1-v)*size[1])
        rim = np.zeros_like(shade)
        if min(size)>.037 and col not in (broth,fire,ember):
            # Follow the real polygon outline, including arched and clipped faces.
            if len(xy)!=4 or not np.allclose(np.abs(xy-.5),.5):
                d = np.full_like(shade,10.)
                for k,(a,b) in enumerate(xy):
                    dx,dy = (xy[k-1]-xy[k])*size
                    dist = abs((u-a)*size[0]*dy-(v-b)*size[1]*dx)/max(.00001,np.hypot(dx,dy))
                    d = np.minimum(d,dist)
            radius = min(.026,min(size)*.155)
            shade -= .34*np.exp(-d/(radius*1.26))
            rim = np.exp(-((d/radius-.72-stroke*.51)/.65)**2)*(.39+.74*v)
            rim *= (1+marks[region]*.64)
            if name=='floor_3x3':
                rim *= .31
            elif name=='wall_corner':
                rim *= .73
            elif col in (iron,black,broth) or (col==crimson and max(size)<.15):
                rim *= .18
            elif timber:
                rim *= .56
        if col in (gold,bronze):
            # Short crossed glints and a broad reflected band.
            a,b = abs(u-.37),abs(v-.68)
            rim += np.exp(-a*25-b*5)+np.exp(-a*6-b*30)
            shade += .23*np.exp(-((u+.24*v-.56)/.09)**2)
            if col==gold:
                shade -= .12
                rim += 1.5*np.exp(-a*28-b*29)
        if col in (gold,bronze,iron):
            shade += .23*cos(13*nx+5*ny)+.13*np.sin(11*v)
        rgb = np.array(list(bytes.fromhex(col)))/255
        highlight = [.34,.27,.21] if col in (iron,black,soot,slate,rust,edge) else [.49,.29,.104]
        color = shade[:,:,None]*rgb+rim[:,:,None]*highlight
        color += (1-shade.clip(0,1))[:,:,None]*[.105,.026,.155]
        warmth = .55 if name=='floor_3x3' else .58
        color += warmth*(np.maximum(glaze,0)[:,:,None]*[.29,.105,-.06]
                         +np.maximum(-glaze,0)[:,:,None]*[-.042,.01,.114])
        if col==crimson:
            color[:,:,2] *= .65
        if name=='trestle_table' and col==crimson and nz>.99 and size[1]>.6:
            # The long UV axis runs down the runner. Weave the stripes into
            # the cloth so they stay flush, including at distant mip levels.
            across = abs(v-.5)*size[1]
            stripes = (abs(across-.296)<.022) | (abs(across-.243)<.009)
            color = np.where(stripes[:,:,None],(shade+.17)[:,:,None]*[1,.85,.63],color)
        if name=='wall_corner' and col==black and min(size)>2:
            # Continue the brick courses on the outside of the cutaway wall.
            row = v*9
            joint = u*6+.5*(np.floor(row)%2)
            gap = np.minimum(abs(joint-np.round(joint)),abs(row-np.round(row)))
            color += (shade*np.clip(gap*19,0,1))[:,:,None]*[.25,.21,.24]
        if name=='hearth':
            heat = max(0,1-(cx*cx+(cz-.38)**2)**.5/.99)
            if col in (iron,black):
                color *= .72
                heat *= .57
            color += heat**2*np.array([.58,.17,.008])
        if col==coal:
            mask[region][:,:,:3] = [.79,.058,.003]
        if col in (fire,ember):
            # Orient the hotter streak towards the foot of each licking tongue.
            z = (u-.5)*size[0]*az + (v-.5)*size[1]*bz
            t = z/max(.001,abs(az)*size[0]+abs(bz)*size[1])
            if (name=='hearth' and cz<.8) or name=='tier2_stew_cauldron':
                # A continuous yellow centre fading through tangerine to red.
                # Reconstruct height in model space so each facet shares the wash.
                mid = xy.mean(axis=0)
                level = cz+(u-mid[0])*size[0]*az+(v-mid[1])*size[1]*bz
                base = .265 if name=='hearth' else .24
                core = np.clip(1.07-(level-base)*3.4+stroke*.58,0,1)
            else:
                core = np.clip((.62 if col==fire else .35)-t*.55+stroke*.47,0,1)
            color = np.stack([.34+.32*core,.013+.28*core,.002+.009*core],axis=2)
            mask[region][:,:,:3] = np.stack([.81+.19*core,.105+.71*core,.065*core**3],axis=2)
        atlas[region][:,:,:3] = color.clip(0,1)
    mat = bpy.data.materials.new(name+' painted')
    tree = mat.node_tree
    shader = tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .32 if name=='floor_3x3' else .71
    shader.inputs['Metallic'].default_value = 0
    for channel,pixels in [('Base Color',atlas),('Emission Color',mask)]:
        if channel=='Emission Color':
            if not mask[:,:,0].any():
                continue
            shader.inputs['Emission Strength'].default_value = 2.45
        img = bpy.data.images.new(name+channel,1024,1024,alpha=False)
        img.pixels.foreach_set(pixels.ravel())
        img.filepath_raw = str(tmp/(img.name+'.png'))
        img.file_format = 'PNG'
        img.save()
        tex = tree.nodes.new('ShaderNodeTexImage')
        tex.image = img
        tree.links.new(tex.outputs[0],shader.inputs[channel])
    for mesh,_ in batches:
        mesh.materials.append(mat)

def export(name,*_):
    part(name)
    path = OUT/(name+'.glb')
    old,_ = unpack(subprocess.check_output(['git','show',BASE+':'+path.relative_to(ROOT).as_posix()],cwd=ROOT))
    points = [v for _,vs,_,_ in parts for v in vs]
    if name!='wall_sconce':
        lo,hi = bounds(old)
        a,b = np.min(points,axis=0),np.max(points,axis=0)
        for v in points:
            v[:] = lo+(np.array(v)-a)*(hi-lo)/(b-a)
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    batches = []
    for label,vs,fs,ms in reversed(parts):
        mesh = bpy.data.meshes.new(label)
        pivot = Vector((0,.165,1.7)) if label=='flame' else Vector()
        mesh.from_pydata([v-pivot for v in vs],[],fs)
        mesh.update()
        soften(mesh)
        batches.append((mesh,ms))
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        obj.parent = root
        obj.location = pivot
        root = root or obj
        obj.select_set(True)
    parts.clear()
    paint(name,batches)
    dest = tmp/path.name
    bpy.ops.export_scene.gltf(filepath=str(dest),use_selection=True,export_yup=True,
                              export_format='GLB',export_image_format='AUTO')
    data = dest.read_bytes()
    doc,raw = unpack(data)
    def nodes(g):
        return {n['name']:([g['nodes'][j]['name'] for j in n.get('children',[])],
                n.get('translation',[0,0,0])) for n in g['nodes']}
    assert nodes(doc)==nodes(old), (nodes(doc),nodes(old))
    assert not old.get('animations') and not doc.get('animations')
    assert np.allclose(bounds(doc),bounds(old),atol=.00001),name
    assert len(doc['materials'])==1
    # Re-read the embedded PNG, not the material working buffer.
    base_index = doc['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']
    source = doc['textures'][base_index]['source']
    view = doc['bufferViews'][doc['images'][source]['bufferView']]
    offset = view.get('byteOffset',0)
    assert raw[offset:offset+view['byteLength']] == (tmp/(name+'Base Color.png')).read_bytes()
    mat = doc['materials'][0]
    pbr = mat['pbrMetallicRoughness']
    assert pbr['metallicFactor']==0 and 'baseColorTexture' in pbr and 'roughnessFactor' in pbr
    assert mat.get('alphaMode','OPAQUE')=='OPAQUE'
    assert ('emissiveTexture' in mat)==(name in ('hearth','lamp_rack','wall_sconce','tier2_stew_cauldron'))
    for img in doc['images']:
        view = doc['bufferViews'][img['bufferView']]
        assert struct.unpack_from('>II',raw,view.get('byteOffset',0)+16)==(1024,1024)
    tris = 0
    for m in doc['meshes']:
        for pr in m['primitives']:
            assert 'TEXCOORD_0' in pr['attributes'] and pr['material']==0
            tris += doc['accessors'][pr['indices']]['count']//3
    print('CHECK',name,tris,flush=True)
    assert tris<2000,name
    for child in root.children:
        child.name = name+'_'+child.name
    models[name] = root


# A bellied kettle, broad rolled copper lip, riveted ears and hanging bail.
def kettle(y,z,s,ingredients=7):
    start = len(verts)
    vessel(0,0,[(0,.14),(.065,.264),(.18,.33),(.29,.334),(.395,.27),
                (.406,.307),(.45,.305),(.45,.253),(.416,.25)],
           [black,iron,iron,iron,bronze,gold,bronze,black],12)
    disc(0,0,.423,.252,.009,broth,12,I)
    for i,(x,b) in enumerate(circle(.16,ingredients)):
        taper(x,b,.426,.04,.021,[leaf,paper,crimson][i%3],.023,5)
    for sign in (-1,1):
        link(.342*sign,0,.32,.065,.059,.016,bronze)
        disc(.315*sign,.043,.316,.033,.036,gold,7)
    for i in range(start,len(verts)):
        verts[i] = verts[i]*s + Vector((0,y,z))


def tongue(x,y,z,r,h):
    start = len(verts)
    vessel(x,y,[(z,r*.77),(z+h*.21,r),(z+h*.5,r*.62),
                (z+h*.76,r*.32),(z+h,.002)], [fire,fire,ember,ember],3)
    curl = 1 if sin(x*39+y*7)>0 else -1
    for j,offset in enumerate((0,.04,-.36,-.21,.7)):
        for v in verts[start+3*j:start+3*j+3]:
            v.x += r*curl*offset
            v.y = y+(v.y-y)*.66+r*.24*sin(j*2+x*18)


# Through fireplace. Recess the arch relative to the grate so both diagonal
# views see the pot beneath the crown and a fan of flame in front of it.
for sign in (-1,1):
    for i,h in enumerate((.55,.23,.314,.18,.438)):
        tongue(sign*(i-2)*.206,sign*(.285+.048*sin(i*4)),.21,.107+.019*(i%2),h)
    tongue(.46*sign,0,.2,.145,.55)
tongue(0,0,.21,.26,.37)
part('Flames')
box(0,0,.062,2,1,.124,soot,.068)
box(0,0,.133,1.36,.924,.045,black,.04)
for s in (-1,1):
    box(.819*s,0,.207,.362,.82,.19,slate,.046)
    for j in range(3):
        box(.82*s,0,.397+j*.205,.305,.58-j*.041,.198,[soot,slate,soot][j],.033)
    box(.818*s,0,.961,.343,.603,.115,edge,.032)
    for y in (-.305,.305):
        disc(.82*s,y,.96,.043,.016,bronze,4)
for i in range(11):
    a,b = (i+.018)*pi/11,(i+.982)*pi/11
    r,R = (.605,.938) if i==5 else (.656,.938)
    relief([(t*cos(u),1.017+.835*t*sin(u)) for t,u in
            [(r,a),(R,a),(R,b),(r,b)]],0,
           .59 if i==5 else .46,[slate,soot,slate,rust,slate,edge][min(i,10-i)])
for s in (-1,1):
    disc(0,.297*s,1.604,.073,.018,bronze,4)
    disc(0,.31*s,1.604,.038,.014,gold,4)
for x in (-.48,-.24,0,.24,.48):
    rod((x,-.448,.207),(x,.448,.207),.073,dark,6)
    for s in (-1,1):
        disc(x,.45*s,.207,.054,.008,coal,5)
for y in (-.16,.16):
    rod((-.58,y,.276),(.58,y,.276),.048,coal,6)
kettle(0,.465,1.18,4)
bail = [(.392*cos(i*pi/8),0,.867+.421*sin(i*pi/8)) for i in range(9)]
for a,b in zip(bail,bail[1:]):
    rod(a,b,.024,bronze,4)
for j in range(2):
    link(0,0,1.34+j*.117,.04,.086,.013,iron,j*pi/2)
export('hearth')


def trestle(bench=False):
    length,width,height = (2,1,.45) if bench else (2,1,.85)
    count = 4
    for i in range(count):
        box(0,(i-(count-1)/2)*(width+.004)/count,height-.05,length,(width+.004)/count-.004,.1,
            ([dark,oak,dark,oak] if bench else [oak,grain,oak,grain])[i],.024)
    span = length/2-.22

    box(0,0,height*.34,length-.2,.084,.084,dark)
    for s in (-1,1):
        x = s*span
        box(x,0,.05,.19,width-.02,.1,dark,.018)
        box(x,0,height-.155,.18,width-.02,.11,oak)
        for t in (-1,1):
            box(x,t*width*.245,height/2,.12,width*.21,height-.16,oak,.013)
        box(0,s*width*.35,height-.14,length-.26,.07,.08,dark)
        for i in (-1,1):
            for t in (-1,1):
                x0 = i*span*.68
                rod((x0+t*span/4,s*width*.35,height-.24),
                    (x0+t*.055,s*width*.35,height-.16),.036,oak,4)


# Keep the existing Bowls attachment for the entire supper spread.
for y in (-.126,.116):
    start = len(verts)
    vessel(0,0,[(-.237,.036),(-.19,.101),(-.07,.122),(.133,.116),(.211,.079),(.228,.023)],
           [grain,crust,crust,crust,grain],8)
    for i in range(start,len(verts)):
        verts[i] = Vector((-.61,y,.944))+Matrix.Rotation(pi/2,3,'Y') @ verts[i]
    for x in (-.728,-.612,-.496):
        rod((x-.029,y-.065,1.03),(x+.029,y+.065,1.03),.024,paper,4)

# Red apples on a dark turned platter.
vessel(.608,.133,[(.85,.164),(.9,.266),(.912,.242),(.878,.183)],[dark,grain,dark],10)
for x,y in ((.49,.117),(.655,.036),(.668,.228),(.546,.284)):
    vessel(x,y,[(.881,.04),(.94,.086),(1.009,.08),(1.038,.036),(1.021,.012)],
           [red,crimson,crimson,red],6)
    rod((x,y,1.02),(x+.018,y,1.064),.009,dark,4)
    rod((x+.012,y,1.049),(x+.063,y+.017,1.061),.017,leaf,4)

# A cut cheese, punched rind, glazed jug and a broad steel cleaver.
wedge = [(-.158,-.089),(.151,-.129),(.139,.082),(.046,.13)]
solid((.044,.194,.942),wedge,.159,cheese)
for x,y,r in ((-.024,.167,.023),(.127,.203,.031),(.092,.127,.015)):
    disc(x,y,1.022,r,.003,crust,7,I)
vessel(-.143,-.193,[(.864,.086),(.94,.136),(1.026,.122),(1.084,.069),
                     (1.122,.086),(1.131,.064),(1.084,.053)],
       [red,red,bronze,red,paper,black],10)
link(-.261,-.193,1.025,.062,.069,.018,bronze)
box(.43,-.242,.872,.341,.156,.029,'b5aebe',.019)
box(.43,-.316,.882,.315,.015,.014,paper)
disc(.299,-.2,.888,.019,.006,black,7,I)
box(.726,-.213,.877,.274,.058,.048,dark,.014)
for x in (.62,.796):
    disc(x,-.213,.903,.014,.008,gold,6,I)
part("Bowls")
trestle()
box(0,0,.856,.715,1.013,.012,crimson,.008)
for s in (-1,1):
    panel(0,s*.503,.68,.714,.36,.018,crimson,.024)
    for t in (-1,1):
        for x,w in ((.296,.044),(.243,.016)):
            panel(x*t,s*.514,.684,w,.354,.006,paper)
    for x in (-.131,0,.131):
        disc(x,s*.516,.648,.058,.009,paper,4)
    panel(0,s*.516,.531,.687,.024,.009,paper)
export("trestle_table")
trestle(True)
export("bench",(-.47,1.64,.1))

# Wall rail with four bent hooks, links, herbs and a shallow iron pan.
box(0,-.12,.81,1.2,.16,.14,oak,.015)
for s in (-1,1):
    box(.535*s,-.099,.73,.11,.202,.34,dark)
    disc(.535*s,.01,.81,.032,.024,gold,6)
for x in (-.39,-.116,.111,.37):
    rod((x,-.1,.885),(x,.091,.885),.019,edge)
    rod((x,.091,.885),(x,.091,.67),.019,black)
    rod((x,.091,.67),(x,.174,.725),.019,edge)
    rod((x,.1,.7),(x,.1,.56),.012,gold)
for i in range(5):
    x = -.39+.045*(-1)**i
    z = .61-i*.108
    vessel(x,.1,[(z-.112,.014),(z-.073,.049),(z+.056,.052),(z+.106,.016)],
           [crimson,red,crimson],7)
for x in (-.116,.111):
    for i in range(5):
        a = 2*pi*i/5
        end = (x+.08*cos(a),.1+.064*sin(a),.22+.075*sin(i*4))
        rod((x,.1,.58),end,.009,leaf,4)
        taper(*end,.036,.17,leaf if i%2 else ink,.003,5)
        taper(end[0],end[1],end[2]-.092,.003,.092,leaf,.036,5)
    disc(x,.1,.543,.045,.036,gold,7,I)
rod((.37,.1,.62),(.37,.1,.31),.028,black)
start = len(verts)
vessel(0,0,[(0,.125),(.067,.162),(.067,.14),(.019,.116)],[bronze,gold,iron],12)
for i in range(start,len(verts)):
    verts[i] = Vector((.37,.076,.162)) + front @ verts[i]
export("pot_rack",(-.46,-1.29,1.32))

# Bowed coopered staves with raised hoops.
for i in range(14):
    a,b = (i+.02)*pi/7,(i+.98)*pi/7
    start = len(verts)
    for z,r in [(0,.226),(.395,.267),(.79,.226)]:
        for t in (a,b):
            verts.append(Vector((-.132+r*cos(t),-.132+r*sin(t),z)))
    for k in (start,start+2):
        face([k,k+1,k+3,k+2],[oak,dark,grain,oak][i%4])
disc(-.132,-.132,.395,.223,.79,dark,14,I)
for z,r in [(.04,.24),(.185,.256),(.605,.256),(.75,.24)]:
    disc(-.132,-.132,z,r,.053,iron,14,I)
    for i in range(6):
        a = i*pi/3
        rod((-.132+r*.94*cos(a),-.132+r*.94*sin(a),z),
            (-.132+r*1.025*cos(a),-.132+r*1.025*sin(a),z),.016,gold)
for x,y,z,r,h in [(.222,.03,0,.178,.67),(-.114,.244,0,.156,.47),(-.132,-.132,.79,.138,.21)]:
    vessel(x,y,[(z+h*t,r*w) for t,w in [(0,.79),(.29,1),(.61,.84),(.79,.31),
            (.98,.61),(1,.47),(.85,.27)]],[ink,paper,paper,ink,paper,dark],8)
    disc(x,y,z+.79*h,r*.39,.028,gold,8,I)
    for s in (-1,1):
        rod((x,y+r*.34,z+.79*h),(x+s*r*.31,y+r*.89,z+.59*h),.012,oak)
export("barrel_sacks",(-.86,-1.035,.1))

box(0,0,.02,3,3,.04,black)
for i in range(6):
    for j in range(6):
        box((i-2.5)*.502,(j-2.5)*.502,.0695,.49,.49,.059,
            ['544460','493e56','534159','665265','604d60'][(i*7+j*j+3*j)%5],.021)

export("floor_3x3",(0,0,0))

# Two perpendicular spans. The inner wall planes follow the tile perimeter.
for turn in range(2):
    start = len(verts)
    box(0,-1.57,1.263,2.992,.097,2.526,black)
    for row in range(9):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.556,.144+row*.287,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.275,
                slate if (row+col*3)%5<2 else rust)
            # Rear face is embedded in the continuous mortar backing.
            del faces[-4], colors[-4]
    for s in (-1,1):
        box(s*1.36,-1.55,1.267,.276,.132,2.534,rust)
        if turn and s<0:
            continue
        for i in range(4):
            box(s*1.391,-1.46,.152+i*.304,.212,.314,.3,slate)
        for z in (.12,1.18):
            box(s*1.372,-1.44,z,.266,.365,.19,edge)
    arch(0,-1.459,1.2,1.245,.155,.32,9)
    for i in range(7):
        box((i-3)*.428,-1.537,2.534,.422,.161,.132,slate if i%3 else edge)
    if turn:
        for i in range(start,len(verts)):
            verts[i] = side @ verts[i]
# Ossuary on the exposed end pier.
arch(-1.368,-1.254,.939,.093,.032,.055,6)
panel(-1.368,-1.281,.843,.193,.224,.04,black)
skull(-1.368,-1.242,.877)
export("wall_corner",(.06,-.06,.1))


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

export('wall_sconce')
# Open rail with hanging provisions and a lamp on the upper shelf.
tongue(0,0,1.036,.066,.164)
part("Flames")
box(0,0,.879,1,.294,.078,oak,.022)
for x in (-.436,.436):
    box(x,0,.74,.072,.102,.359,dark,.017)
    for y in (-.053,.053):
        disc(x,y,.78,.023,.012,gold,6)
vessel(0,0,[(.918,.074),(.976,.136),(.998,.133),(1.036,.056)],
       [bronze,gold,bronze],10)
link(-.133,0,.98,.046,.041,.011,gold)
rod((.095,0,.962),(.193,0,1.017),.033,bronze)
rod((-.47,0,.729),(.47,0,.729),.022,iron,7)
for x in (-.36,.064):
    rod((x,0,.729),(x,0,.228),.012,ink,4)
    for j in range(6):
        z = .598-.078*j
        vessel(x+.031*(-1)**j,0,[(z-.051,.023),(z-.029,.053),(z+.018,.055),(z+.059,.014)],
               [ink,paper,paper],6)
for x,z in ((-.217,.103),(-.071,.192)):
    rod((x,0,.733),(x,0,.601),.012,ink)
    vessel(x,0,[(z,.015),(z+.073,.074),(z+.208,.086),(.546,.041),(.604,.031),(.63,.047)],
           [red,crimson,red,red,ink],8)
    disc(x,0,z+.148,.084,.016,ink,8,I)
for x,z,r in ((.209,.404,.102),(.364,.128,.127)):
    rod((x,0,.726),(x,0,z+.083),.022,iron)
    disc(x,0,z,r,.079,iron,10)
    for y in (-.042,.042):
        disc(x,y,z,r*.96,.012,bronze,10)
        disc(x,y*1.2,z,r*.81,.01,black,10)
export("lamp_rack")

wood = oak
for i in range(4):
    x,y = circle(1,4)[i]
    u,v = .31*(x-y),.31*(x+y)
    rod((u,v,.035),(.76*u,.76*v,.445),.07,dark,8)
    disc(u,v,.035,.078,.07,iron,8,I)
    rod((u*.91,v*.91,.18),(-v*.91,u*.91,.18),.031,wood)
    disc(u*.76,v*.76,.524,.026,.008,gold,6,I)
disc(0,0,.411,.428,.058,dark,8,I)
disc(0,0,.446,.489,.036,iron,8,I)
for i,(y0,y1,w0,w1) in enumerate([
        (-.5,-.21,.207,.497),(-.206,.206,.5,.5),(.21,.5,.497,.207)]):
    solid((0,0,.493),[(-w0,y0),(w0,y0),(w1,y1),(-w1,y1)],.062,
            wood if i != 1 else dark)
export("stool",(0,0,0))

pair = (-1,1)
def top(x,y,z,r,h,m,n=10):
    disc(x,y,z,r,h,m,n,I)


def bench(w=1,h=.8):
    for s in pair:
        for t in pair:
            x,y = s*(w/2-.13),t*.29
            box(x,y,h*.46,.12,.12,h*.91,dark,.02)
            box(x,y,.11,.14,.14,.09,trim)
        box(0,s*.29,h-.17,w-.09,.09,.15,oak)
        for x in pair:
            disc(x*(w/2-.13),s*.34,h-.17,.034,.023,trim,6)
    for i in range(-2,3):
        box(0,i*.17,h-.05,w-.02,.165,.1,oak if i%2 else dark,.025)

top(0,0,.12,.46,.24,slate)
top(0,0,.214,.453,.043,bronze)
for i,(x,y) in enumerate(circle(.34,9)):
    tongue(x,y,.24,.078,.22+.04*(i%3))
kettle(0,.368,1.1)
rod((0,0,.84),(.38,0,1.25),.031,oak)
export('tier2_stew_cauldron')
trim = bronze
bench(2)
for x in (-.69,-.23,.23,.69):
    for y in (-.22,.22):
        vessel(x,y,[(.8,.083),(.849,.15),(.945,.19),(.945,.161),(.91,.155)],
               [dark,oak,gold,broth],9)
        for i in range(3):
            taper(x+.077*cos(i*2),y+.07*sin(i*2),.913,.04,.034,[leaf,paper,crimson][i],.022,5)
export('tier2_stew_counter')
trim = gold
bench(2)
box(0,0,.816,1.89,.54,.032,crimson)
for x in (-.58,0,.58):
    top(x,0,.85,.284,.04,gold)
    for y in (-.11,.11):
        start = len(verts)
        vessel(0,0,[(-.183,.025),(-.146,.077),(-.066,.098),(.066,.098),(.146,.077),(.183,.025)],
               [oak,grain,grain,grain,oak],8)
        for i in range(start,len(verts)):
            verts[i] = Vector((x,y,.967))+Matrix.Rotation(pi/2,3,'Y') @ verts[i]
        for off in (-.07,0,.07):
            rod((x+off-.024,y-.056,1.039),(x+off+.024,y+.056,1.039),.024,paper,5)
    for y in (-.36,.36):
        taper(x,y,.8,.05,.16,gold,.085)
        top(x,y,.965,.067,.012,crimson)

export('tier3_feast_table')
top(0,0,.08,.33,.16,slate)
top(0,0,.58,.08,1.02,gold)
for i,z in enumerate((.39,.74,1.09)):
    r=.47-.08*i
    top(0,0,z,r,.064,gold)
    top(0,0,z+.036,r-.028,.016,dark)
    for j,(x,y) in enumerate(circle(r-.129,7 if not i else 5)):
        taper(x,y,z+.044,.069,.081,crimson if j%2 else grain,.096,7)
        taper(x,y,z+.125,.096,.069,crimson if j%2 else grain,.035,7)

        taper(x,y,z+.188,.016,.033,leaf,.009,4)
export('tier3_feast_stand')

def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


def stage(layout):
    for name,obj in models.items():
        for piece in [obj,*obj.children]:
            piece.hide_render = name not in layout
        if name in layout:
            x,y,z,a = layout[name]
            obj.location = (x,y,z)
            obj.rotation_euler.z = a*pi/2


stage(dict(floor_3x3=(0,0,0,0),wall_corner=(.06,-.06,.1,0),
           hearth=(-.32,-1,.1,0),pot_rack=(1.276,-.35,1.26,1),
           barrel_sacks=(-.92,1.023,.1,0),wall_sconce=(1.435,.59,.23,1),
           trestle_table=(.638,.535,.1,1)))
scene.world = bpy.data.worlds.new('Crypt')
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.047,.032,.072,1)
for pos,power,size,color in [
        ((3,4,6),405,4,(1,.73,.43)),((-4,2,5),360,4,(.93,.81,1)),
        ((-1,-3,5),390,3,(1,.61,.36))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy,lamp.data.size,lamp.data.color = power,size,color
    aim(lamp,(0,0,1))
points = []
for pos,power in [((-.32,-1+dy,.48),13) for dy in (-.48,.48)] + [((1.19,.59,1.98),23)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object
    lamp.data.color,lamp.data.energy,lamp.data.shadow_soft_size = (1,.32,.009),power,.13
    points.append(lamp)
bpy.ops.object.camera_add(location=(-5,5,6.25))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.30))
scene.camera.data.type = 'ORTHO'
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 4
scene.cycles.denoiser = "OPENIMAGEDENOISE"
scene.cycles.denoising_use_gpu = False
scene.cycles.max_bounces = 3
scene.cycles.use_denoising = True
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'
scene.view_settings.exposure = -.46


def render(label,w,h,scale):
    scene.camera.data.ortho_scale = scale
    scene.render.resolution_x,scene.render.resolution_y = w,h
    scene.render.filepath = str(tmp/(label+'.png'))
    bpy.ops.render.render(write_still=True)


render('zoom',384,384,5)
render('model-preview',880,880,5)
# Cut away the near corner without moving or turning any props.
for fixed in ('wall_corner','wall_sconce','pot_rack'):
    for obj in [models[fixed],*models[fixed].children]:
        obj.hide_render = True
points[-1].hide_render = True
scene.camera.location = (5,-5,5.38)
aim(scene.camera,(0,0,.43))
render('model-preview-game',880,880,4.8)
stage(dict(hearth=(0,0,0,0)))
for lamp in points:
    lamp.hide_render = True
for i,(x,y) in enumerate([(5,-5),(-5,-5),(-5,5),(5,5)]):
    scene.camera.location = (x,y,5.76)
    aim(scene.camera,(0,0,.81))
    render('yaw'+str(i),240,240,2.95)
scene.camera.location = (-5,5,6.25)
aim(scene.camera,(0,0,1.30))
stage(dict(tier2_stew_cauldron=(2,0,.8,0),tier2_stew_counter=(.55,1.45,.8,0),
           tier3_feast_table=(-1.2,1.25,.8,0),tier3_feast_stand=(-2.6,-.15,.8,0),
           bench=(1.19,-2.23,.65,0),stool=(.12,-.75,.8,0),lamp_rack=(-1.18,-1.63,.8,0)))
render('tiers',900,570,8)
assert set(models)=={p.stem for p in OUT.glob('*.glb')}
for label in list(models)+['model-preview','model-preview-game']:
    filename = label+('.png' if label.startswith('model-preview') else '.glb')
    (OUT/filename).write_bytes((tmp/filename).read_bytes())
print(tmp,flush=True)
