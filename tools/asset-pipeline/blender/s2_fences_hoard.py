"""Run with blender -b --factory-startup -t 8 -P s2_fences_hoard.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/models/rooms/fences_hoard"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


import numpy as np
import tempfile

# Palette cells. Local face UVs put the gilded lip on the upper edge.
slate, edge, black, red, rust, gold, fire, teal, paper, ink, oak, dark, iron, coin, ruby, silk = range(16)
palette = "695472 957986 473852 E51F22 AB4730 FFAD27 FFF396 51B89C FFD58B E69745 DE7933 A54A22 905066 FFCA31 FF2040 BF1031".split()
scratch = Path(tempfile.mkdtemp(prefix="ar109-"))


def paint(cell, color):
    """Build a painted swatch at three scales, including marks wide enough for mips."""
    rng = np.random.default_rng(433+cell)
    y,x = np.mgrid[:256,:256].astype(float)/255
    wood = cell in (oak,dark)
    metal = cell in (gold,coin,iron,teal)
    stone = cell in (edge,slate,black)
    ripple = .015*np.sin(10*x+5*y)+.008*np.sin(26*x+11*y)
    grain = y+ripple+.075*np.exp(-((x-.33)**2*65+(y-.51)**2*130))
    light = .55*y+.45*(1-x)
    value = .68+.56*light
    warmth = .85*(light-.42)
    if wood:
        value += .09*np.sin(46*grain)+.045*np.sin(113*grain)
    if metal:
        value += .20*np.cos(10*x+4*y)+.10*np.sin(15*y)
    if cell in (red,silk):
        value += .14*np.cos(15*x+6*y+ripple*35)

    # Scumble broad planes first. Drag the smaller dry strokes across them
    # in bundles with broken tips, leaving streaks of the underpainting.
    for count,scale in ((46,.34),(165,.16),(360,.078)):
        for _ in range(count):
            cx,cy = rng.random(2)
            length = scale*rng.uniform(.48,1.4)
            width = length*rng.uniform(.12,.46)*(.56 if wood else 1)
            slope = rng.uniform(-.09,.09) if wood else rng.uniform(-.4,.95)
            region = np.s_[max(0,int((cy-length)*255)):int((cy+length)*255)+1,
                           max(0,int((cx-length)*255)):int((cx+length)*255)+1]
            u = x[region]-cx
            v = (grain if wood else y)[region]-cy-u*slope
            a,b = u/length,v/width
            brush = np.clip((1-a*a-b*b+.14*np.sin(16*b+2*a))*3,0,1)
            brush *= .81+.12*np.sin(23*b+3*a)+.07*np.sin(41*b)
            pigment = rng.uniform(-1,1)
            value[region] += pigment*brush*(.155 if stone else .135)
            warmth[region] += (.23*pigment+rng.uniform(-.18,.18))*brush

    # Keep masonry quieter than cloth and timber. Reserve the hottest
    # colour for the lip and let the violet underpainting show through.
    if stone:
        value = .94+.39*(value-.94)
        warmth = .28*warmth
    else:
        value = .97+.79*(value-.97)
        warmth *= .70

    # Paint the rolled lip and shadow separately so shading survives flat light.
    dist = np.minimum.reduce([x,1-x,y,1-y])
    if cell == coin:
        dist = .5-np.hypot(x-.5,y-.5)
        value += .35*np.exp(-((np.abs(x-.5)+np.abs(y-.5)-.22)/.035)**2)
    lip = np.exp(-((dist-.062+ripple*.57)/.037)**2)
    if stone:
        lip *= .50
    value -= .26*np.exp(-np.maximum(dist,0)*21)
    value += lip*(.11+.23*light)
    warmth += lip*.55
    rgb = value[:,:,None]*np.array(list(bytes.fromhex(color)))
    rgb += warmth[:,:,None]*([66,34,-10] if stone else [68,32,-8])
    rgb += np.maximum(0,value-1)[:,:,None]*[45,82,96]
    rgb += (lip*light)[:,:,None]*[36,24,7]
    if cell in (gold,coin):
        # Short sharp glints over a honey-coloured bloom.
        for cx,cy in ((.26,.72),(.78,.38)):
            a,b = (x-cx)**2,(y-cy)**2
            flare = np.exp(-80*(a+b)) + np.exp(-18*a-850*b)+np.exp(-850*a-18*b)
            rgb += flare[:,:,None]*[95,107,97]
    if cell == fire:
        heat = np.exp(-((x-.48-.06*np.sin(y*6))**2*6+(y-.32)**2*3))
        rgb = np.stack([np.ones_like(x)*255,77+174*heat,5+81*heat**3],axis=2)
    return np.clip(rgb/255,0,1)


tiles = [paint(i,c) for i,c in enumerate(palette)]


def atlas(name, lit, used):
    data = np.ones((1024,1024,4),np.float32)
    for i,tile in enumerate(tiles):
        if i not in used:
            continue
        j,k = divmod(i,4)
        data[j*256:j*256+256,k*256:k*256+256,:3] = tile
    mat = bpy.data.materials.new(name+"_paint")
    mat.use_nodes = True
    tree = mat.node_tree
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .54
    shader.inputs["Metallic"].default_value = 0

    def texture(label, pixels, socket):
        img = bpy.data.images.new(label,1024,1024,alpha=False)
        img.pixels.foreach_set(pixels.ravel())
        img.filepath_raw = str(scratch/(label+".png"))
        img.file_format = 'PNG'
        img.save()
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tree.links.new(tex.outputs[0],shader.inputs[socket])

    texture(name+"_albedo",data,"Base Color")
    if lit:
        mask = np.zeros_like(data)
        mask[:,:,3] = 1
        mask[256:512,512:768,:3] = tiles[fire]
        texture(name+"_wick",mask,"Emission Color")
        shader.inputs["Emission Strength"].default_value = 6
    return mat


def unwrap(mesh, cells, name):
    uv = mesh.uv_layers.new().data
    for poly, cell in zip(mesh.polygons,cells):
        if name == "wall_corner" and cell in (rust,red):
            cell = edge if cell == red else slate
        if name == "floor_2x2" and cell == edge:
            cell = slate
        if name.startswith("tier2_stacked") and cell == edge:
            cell = gold
        if name.startswith("chest") and cell in (edge,iron):
            cell = gold
        if name == "candle_stand" and cell in (edge,slate):
            cell = gold
        points = [mesh.vertices[i].co for i in poly.vertices]
        n = poly.normal
        a = Vector((0,0,1)) if abs(n.z)<.94 else Vector((0,1,0))
        u = a.cross(n).normalized()
        v = n.cross(u)
        coords = np.array([(p.dot(u),p.dot(v)) for p in points])
        span = np.ptp(coords,axis=0)
        coords = (coords-coords.min(axis=0))/np.maximum(span,1e-7)
        if cell in (oak,dark) and span[1]>span[0]:
            coords = coords[:,::-1]
        if poly.index%5 == 0 and cell != fire:
            coords[:,0] = 1-coords[:,0]
        for i,(s,t) in zip(poly.loop_indices,coords):
            uv[i].uv = ((cell%4+.022+.956*s)/4,(cell//4+.022+.956*t)/4)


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


def soften_caps(budget):
    # Spend spare triangles on the broadest horizontal rims first. Keep
    # original XY extents at the shoulder and original height on the cap.
    candidates = []
    for _,vs,fs,ms in parts:
        for i,loop in enumerate(fs):
            n = len(loop)
            if n not in (4,8) or i == 0 or min(loop)<n:
                continue
            if list(loop) != list(range(loop[0],loop[0]+n)):
                continue
            if list(fs[i-1]) != [j-n for j in reversed(loop)]:
                continue
            pts = [vs[j] for j in loop]
            if any(abs(p.z-pts[0].z)>1e-6 for p in pts):
                continue
            height = min(vs[j].z-vs[j-n].z for j in loop)
            dx,dy = [max(p[k] for p in pts)-min(p[k] for p in pts) for k in (0,1)]
            if height>.035 and min(dx,dy)>.078:
                candidates.append((dx*dy,vs,fs,ms,i,dx,dy,height))
    for _,vs,fs,ms,i,dx,dy,h in sorted(candidates,key=lambda c:-c[0]):
        loop = fs[i]
        n = len(loop)
        if budget < 2*n:
            continue
        budget -= 2*n
        center = sum((vs[j] for j in loop),Vector())/n
        width = min(.018,.105*min(dx,dy),.21*h)
        top = list(range(len(vs),len(vs)+n))
        for j in loop:
            p = vs[j]
            vs.append(Vector((p.x+(center.x-p.x)*2*width/dx,
                              p.y+(center.y-p.y)*2*width/dy,p.z)))
            p.z -= width
        fs[i] = top
        for k in range(n):
            fs.append([loop[k-1],loop[k],top[k],top[k-1]])
            ms.append(ms[i])


def soften_normals(mesh):
    # Blend only part of the corner normal into each face to keep broad
    # timber and stone planes from shading like inflated cushions.
    normals = []
    for poly in mesh.polygons:
        poly.use_smooth = True
        for j in poly.vertices:
            n = mesh.vertices[j].normal
            weight = .63 if n.dot(poly.normal)>.78 else .23
            normals.append(poly.normal.lerp(n,weight).normalized())
    mesh.normals_split_custom_set(normals)


def export(name, location, angle=0, size=None):
    part(name)
    soften_caps(1984-sum(len(f)-2 for _,_,fs,_ in parts for f in fs))
    points = [v for _,vs,_,_ in parts for v in vs]
    low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    if size:
        for v in points:
            for i, length in enumerate(size):
                v[i] *= length/(high[i]-low[i])
        low, high = [Vector(f(v[i] for v in points) for i in range(3)) for f in (min,max)]
    # Grid footprint includes every hideable part. Preserve vertical scale.
    if name == "appraisal_cage":
        for axis, length in enumerate((2,1)):
            factor = length / (high[axis] - low[axis])
            for v in points:
                v[axis] *= factor
            low[axis] *= factor
            high[axis] *= factor
    origin = Vector(((low.x+high.x)/2,(low.y+high.y)/2,low.z))
    bpy.ops.object.select_all(action='DESELECT')
    root = None
    used = {cell for _,_,_,cells in parts for cell in cells}
    mat = atlas(name,fire in used,used | {gold,slate,edge})
    for label,vs,fs,ms in reversed(parts):
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata([v-origin for v in vs],[],fs)
        mesh.materials.append(mat)
        mesh.update()
        unwrap(mesh,ms,name)
        soften_normals(mesh)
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
    for child in root.children:
        child.name = name + "_" + child.name
    root.location = location
    root.rotation_euler.z = angle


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


def flame(x,y,z,r,h):
    # Offset just the tip inside the belly's envelope.
    taper(x,y,z,r*.4,h*.36,fire,r)
    taper(x,y,z+h*.36,r,h*.64,fire)
    for p in verts[-6:]:
        p.x += r*.56
        p.y += r*.21


def candles(spec):
    for x,y,z,r,h in spec:
        flame(x,y,z+h-.075,.019,.075)
    part("Flames")
    for x,y,z,r,h in spec:
        taper(x,y,z,r,h-.085,paper,r*.93,9)
        taper(x,y,z+h-.09,.006,.024,black,.006,4)
        for a in (0,1.8,3.6):
            taper(x+.91*r*cos(a),y+.91*r*sin(a),z+(h-.085)*.54,
                  .007,(h-.085)*.46,paper,r*.24,5)


candles([(0,0,.97,.033,.23)]+[(x,y,.86,.028,.2) for x,y in circle(.112,4)])
taper(0,0,0,.034,.97,black,.026,8)
for z in (.14,.42,.74,.95):
    taper(0,0,z,.045,.02,edge,.052,8)
for x,y in circle(.112,4):
    rod((0,0,.141),(x,y,.025),.026,black)
    taper(x,y,0,.038,.052,slate,.03)
    rod((0,0,.795),(x,y,.855),.018,black)
    taper(x,y,.83,.018,.03,slate,.038)
export("candle_stand",(-1.23,-.95,.1))
def jewel(x,y,z,r,m):
    taper(x,y,z,r*.42,r*.62,m,r)
    taper(x,y,z+r*.62,r,r*.58,m,r*.45)


def ring(x,y,z,r,width,m,n=12):
    loop = [(x+a,y,z+b) for a,b in circle(r,n)]
    for a,b in zip(loop,loop[1:]+loop[:1]):
        rod(a,b,width,m,4)


def loot(z,w,d,h,count):
    # Distribute the coins along the slope of a faceted mound.
    start = len(verts)
    taper(0,0,z,1,h,gold,.14,12)
    for v in verts[start:]:
        v.x *= w
        v.y *= d
    for i in range(count):
        a = i*2.4
        t = (i/count)**.58
        x,y = w*t*cos(a),d*t*sin(a)
        level = z+h*min(1,(1-t)/.86)
        if i%9 == 3:
            jewel(x,y,level-.022,.064,ruby if i%2 else teal)
        else:
            normal = Vector((h*cos(a)/w,h*sin(a)/d,.86)).normalized()
            disc(x,y,level,.043,.018,coin if i%3 else gold,7,
                 normal.to_track_quat('Z','Y').to_matrix())


for opened in (False,True):
    if opened:
        loot(.343,.39,.20,.161,25)
        part("Treasure")
    for i in range(3):
        box(0,0,.07+i*.099,.84,.435,.097,oak if i!=1 else dark)
    for z in (.034,.307):
        box(0,0,z,.89,.46,.068,edge,.014)
    for x in (-.31,0,.31):
        box(x,0,.17,.072,.47,.34,iron)
        for z in (.04,.305):
            disc(x,.236,z,.018,.012,gold,6)
    for s in (-1,1):
        box(s*.411,0,.205,.078,.104,.068,iron)
        for a,b in zip(circle(.066,8),circle(.066,8)[1:]+[(.066,0)]):
            rod((s*.434,a[0],.154+a[1]),(s*.434,b[0],.154+b[1]),.014,gold,4)
    disc(0,.239,.257,.082,.014,gold,4)
    disc(0,.247,.27,.021,.006,black,8)
    panel(0,.247,.246,.018,.042,.006,black)
    hinge = Vector((0,-.23,.34))
    start = len(verts)
    for i in range(8):
        a,b = i*pi/8,(i+1)*pi/8
        for x,length,r,m in [(0,.85,.228,oak if i%3 else dark)]+[
                (u,.073,.25,iron) for u in (-.31,0,.31)]:
            outline = [(t*cos(k),.34+.84*t*sin(k))
                       for t,k in ((.19,a),(r,a),(r,b),(.19,b))]
            if m == iron:
                outline[0] = (.226*cos(a),.34+.84*.226*sin(a))
                outline[3] = (.226*cos(b),.34+.84*.226*sin(b))
            solid((x,0,0),outline,length,m,side @ front.inverted())
            if opened and x == 0:
                colors[-1] = silk
                for u in (-.37,.37):
                    idx = len(verts)
                    verts.extend(Vector((u+dx,.188*cos(k),.34+.84*.188*sin(k)))
                                 for dx,k in [(-.014,a),(.014,a),(.014,b),(-.014,b)])
                    face([idx,idx+1,idx+2,idx+3],gold)
    for s in (-1,1):
        solid((s*.414,0,0),[(.212*cos(i*pi/8),.34+.17*sin(i*pi/8))
                            for i in range(9)],.026,dark,side @ front.inverted())
    if opened:
        for i in range(start,len(verts)):
            verts[i] = hinge + Matrix.Rotation(1.43,3,'X') @ (verts[i]-hinge)
        for x in (-.24,.25):
            for j in range(5):
                disc(x+j*.025,.251,.32-.11*sin(j*pi/4),.019,.020,coin,5)
        export("chest_open",(-.23,.48,.1),.18)
    else:
        export("chest_closed",(-.99,-.38,.1),.13)


for state,w,h,n in [('sparse',.19,.034,12),('half',.28,.13,33),('full',.36,.26,60)]:
    loot(0,w,w,h,n)
    export("coin_heap_"+state,(-.79,.94,.1),size=(.8,.8,.3) if state == "full" else None)
    bpy.context.scene.objects["coin_heap_"+state].hide_render = state != 'full'


def crate(x,y,size):
    start = len(verts)
    box(0,0,.5,.86,.86,.96,dark)
    for s in (-1,1):
        for t in (-1,1):
            box(s*.416,t*.416,.5,.144,.144,.96,oak)
            for z in (.07,.93):
                disc(s*.416,t*.491,z,.036,.018,gold,6)
        for k in (-1,1):
            rod((-.36,s*(.45+k*.018),.5-k*.36),(.36,s*(.45+k*.018),.5+k*.36),.069,oak,4)
            rod((s*(.45+k*.018),-.36,.5-k*.36),(s*(.45+k*.018),.36,.5+k*.36),.069,oak,4)
        box(0,0,.5+s*.43,1,.978,.14,oak)
    for i in range(start,len(verts)):
        verts[i] = verts[i]*size+Vector((x,y,0))


def sack(x,y,z,h):
    for a,b,r,t,m in [(0,.28,.36,.46,ink),(.28,.71,.46,.16,ink),
                      (.71,.79,.17,.17,gold),(.79,1,.13,.24,ink)]:
        taper(x,y,z+a*h,r*h,(b-a)*h,m,t*h,9)
    for i in range(9):
        v = verts[-9+i]
        v.z -= (i%3)*.041*h
        if i%2:
            v.x = x+(v.x-x)*.52
            v.y = y+(v.y-y)*.52
    for s in (-1,1):
        rod((x,y+.16*h,z+.75*h),(x+s*.1*h,y+.43*h,z+.32*h),.011,gold)
    disc(x,y+.332*h,z+.57*h,.11*h,.032,red,8)
    disc(x,y+.332*h+.018,z+.57*h,.061*h,.01,ruby,4)


crate(-.18,-.18,.54)
crate(.234,.23,.42)
sack(-.18,-.18,.54,.46)
sack(.234,.23,.42,.34)
sack(.26,-.245,0,.39)
export("crate_sacks",(.98,1.02,.1),pi/2,(.9,.9,1))

# Trophy cabinet
candles([(s*.505,.02,1.56,.041,.24) for s in (-1,1)])
for i in range(8):
    panel((i-3.5)*.135,-.168,.85,.132,1.4,.055,dark)
for s in (-1,1):
    box(s*.53,0,.77,.104,.33,1.54,oak,.012)
    for z in (.09,1.45):
        box(s*.53,0,z,.14,.38,.15,dark,.01)
        disc(s*.53,.19,z,.027,.014,gold,4)
    rod((s*.41,.05,1.55),(0,.05,1.761),.038,oak,4)

for z in (.215,.982,1.52):
    box(0,0,z,1.2,.4,.08,oak,.015)
    box(0,.195,z-.024,1.14,.01,.014,gold)
for i,x in enumerate((-.34,-.115,.115,.34)):
    taper(x,0,1.022,.081,.046,gold,.024)
    taper(x,0,1.068,.021,.098,gold,.029)
    taper(x,0,1.166,.046,.137,coin,.093,8)
    taper(x,0,1.303,.095,.01,dark,.095,8)
    disc(x,.081,1.25,.037,.024,teal if i%2 else ruby,4)
for x,m in zip((-.314,0,.314),(teal,ruby,teal)):
    box(x,0,.29,.19,.179,.07,dark)
    relief([(x,.32),(x+.044,.399),(x+.051,.694),(x-.051,.694),(x-.044,.399)],0,.045,paper)
    panel(x,.024,.54,.015,.298,.006,gold)
    taper(x,0,.69,.023,.16,red,.023)
    disc(x,0,.86,.047,.062,gold,4)
    for s in (-1,1):
        rod((x,0,.7),(x+s*.119,0,.66),.027,gold)
    disc(x,.026,.699,.065,.04,gold,4)
    disc(x,.052,.699,.037,.017,m,4)
export("trophy_shelf",(-.95,-1.27,.1))

# Arched door and wheel
panel(0,-.025,.75,.87,1.5,.085,black)
disc(0,-.025,1.5,.43,.085,black,20)
arch(0,0,1.5,.38,.12,.146,11)
for s in (-1,1):
    panel(s*.44,0,.75,.12,1.5,.146,edge)
    for i in range(5):
        disc(s*.44,.075,.16+i*.293,.027,.018,ink,6)
for i in range(-2,3):
    h = 1.5+(.38**2-(abs(i)*.15+.07)**2)**.5
    panel(i*.15,.03,h/2,.143,h,.04,slate if i else iron)
for z in (.23,1.42):
    panel(-.27,.067,z,.43,.114,.05,iron,.027)
    for x in (-.415,-.14):
        disc(x,.095,z,.028,.02,gold,6)
ring(0,.102,.91,.243,.025,gold,16)
for x,z in circle(.24,6):
    rod((0,.102,.91),(x,.102,.91+z),.016,gold)
disc(0,.088,.91,.08,.078,gold,8)
disc(0,.125,.91,.046,.004,teal,6)
export("vault_door",(1.39,.32,.1),pi/2,(1,.2,2))

# Appraisal cage with a balance visible through the central opening.
box(0,0,.06,1.196,1.196,.12,edge,.021)
box(0,0,.06,1.2,1.2,.019,gold,.025)
for s in (-1,1):
    for width,h,m in [(1.196,.12,edge),(1.2,.019,gold)]:
        box(0,s*(width/2-.05),1.94,width,.1,h,m)
        box(s*(width/2-.05),0,1.94,.1,width-.2,h,m)
for i in (-3,-2,2,3):
    box(i*.134,0,1.94,.036,1.03,.044,iron)
box(0,0,1.958,1.03,.059,.047,gold,.01)
disc(0,0,1.974,.117,.042,gold,4,I)
disc(0,0,1.991,.072,.018,teal,4,I)
for s in (-1,1):
    for t in (-1,1):
        box(s*.542,t*.542,1,.105,.105,1.8,iron,.014)
        for z in (.22,1.77):
            box(s*.542,t*.542,z,.114,.114,.081,gold)
    for i in range(-3,4):
        box(s*.55,i*.134,1,.032,.032,1.8,slate)
        if s<0 or abs(i)>2:
            box(i*.134,s*.55,1,.032,.032,1.8,slate)
    box(0,s*.55,.77,1.1,.069,.089,iron)
    box(s*.55,0,.77,.069,1.1,.089,iron)
    for z in (.35,1.64):
        for t in (-1,1):
            taper(s*.542,t*.542,z,.075,.095,gold,.043,8)
    for t in (-1,1):
        rod((s*.54,t*.55,1.61),(s*.33,t*.55,1.90),.028,gold)
box(0,0,.429,.52,.46,.62,dark,.05)
box(0,0,.76,.91,.61,.074,red,.04)
taper(0,0,.797,.165,.114,gold,.041,8)
taper(0,0,.91,.03,.63,gold,.019)
jewel(0,0,1.53,.081,coin)
for s in (-1,1):
    x = s*.325
    rod((0,0,1.433),(x,0,1.4),.035,coin)
    taper(x,0,1.004,.06,.076,coin,.157,9)
    for a,b in circle(.15,3):
        rod((x+a,b,1.08),(x,0,1.4),.014,gold,4)
export("appraisal_cage",(.42,-.63,.1),0)

# Export the two-tile module, extend the preview to the pilot's three-tile span.
box(0,0,.02,2,2,.04,black)
for i in range(4):
    for j in range(4):
        box((i-1.5)*.5,(j-1.5)*.5,.07,.49,.49,.06,
            [slate,black,black,slate,edge][(i*7+j*j+3*j)%5],.021)
export("floor_2x2",(0,0,0))
scene.objects["floor_2x2"].scale = (1.5,1.5,1)


# Two perpendicular spans. The inner wall planes follow the tile perimeter.
for turn in range(2):
    start = len(verts)
    box(0,-1.57,1.29,3,.09,2.58,black)
    for row in range(7):
        for col in range(6):
            x = (row%2)*.103 + col*.5-1.25

            if col in (0,5) and row%2:
                x -= .0515
            box(x,-1.562,.185+row*.369,(.282 if col==5 and row%2 else .591 if not col and row%2 else .488),.116,.357,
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
    box(0,-1.548,2.534,3,.144,.132,slate)
    if turn:
        for i in range(start,len(verts)):
            verts[i] = side @ verts[i]
# Ossuary on the exposed end pier.
arch(-1.368,-1.254,.939,.093,.032,.055,6)
panel(-1.368,-1.281,.843,.193,.224,.04,black)
skull(-1.368,-1.242,.877)
export("wall_corner",(.06,-.06,.1))



# Wall lamps and upgrades share the same atlas and export path.
bronze = ink
def link(x,y,z,w,h,r,mat,turn=0):
    # Faceted oval tube with a square cross section.
    start = len(verts)
    rot = Matrix.Rotation(turn,3,'Z')
    for u,v in circle(1,8):
        for dr,dy in ((r,-r),(r,r),(-r,r),(-r,-r)):
            verts.append(Vector((x,y,z))+rot @ Vector(((w+dr)*u,dy,(h+dr)*v)))
    for i in range(8):
        a,b = start+4*i,start+4*((i+1)%8)
        for j in range(4):
            k = (j+1)%4
            face([a+j,a+k,b+k,b+j],mat)


lamps = [(x,.021,z) for x in (-.287,0,.287) for z in (.234,.798)]
for x,y,z in lamps:
    flame(x,y,z+.126,.033,.126)
part("Flames")
for x,y,z in lamps:
    taper(x,y,z,.059,.065,bronze,.095,10)
    taper(x,y,z+.065,.098,.018,gold,.098,10)
    taper(x,y,z+.083,.075,.034,gold,.033,8)
    disc(x,y,z+.124,.012,.028,black,5,I)
    link(x-.092,y,z+.067,.036,.04,.008,gold)
    rod((x+.059,y,z+.044),(x+.118,y,z+.091),.021,gold)
for s in (-1,1):
    box(s*.454,-.087,.6,.085,.098,1.2,oak,.009)
    for z in (.065,1.14):
        box(s*.45,-.085,z,.1,.13,.12,dark)
        disc(s*.45,-.012,z,.022,.022,gold,6)
    for z in (.194,.758):
        rod((s*.45,-.095,z-.153),(s*.45,.104,z),.032,dark,4)
for z in (.194,.758):
    box(0,0,z,1,.296,.08,oak,.014)
    box(0,.144,z,.89,.012,.019,bronze)

export("lamp_rack",(8,0,0))
pair = (-1,1)
rope = gold
trim = gold
def top(x,y,z,r,h,m,n=10):
    disc(x,y,z,r,h,m,n,I)



def bars(w,h):
    box(0,0,.08,w,.85,.16,slate,.055)
    box(0,0,.08,w+.015,.87,.045,trim,.05)
    for s in pair:
        box(0,s*.375,h-.08,w,.1,.16,slate,.015)
        box(0,s*.385,h-.08,w+.015,.1,.045,trim,.015)
        box(s*(w/2-.07),0,h-.08,.14,.65,.16,slate)
        box(s*.56,0,h-.08,.043,.66,.045,gold)
    box(0,0,h-.08,.16,.66,.16,gold)
    disc(0,0,h-.023,.13,.045,teal,4,I)
    for s in pair:
        for i in range(5):
            top(s*(w/2-.07),.18*(i-2),h/2,.042,h-.12,edge,6)
    for i in range(-5,6):
        x=i*w/12
        top(x,-.36,h/2,.03,h-.12,edge,6)
        if abs(i)>1:
            top(x,.36,h/2,.032,h-.12,edge,6)



panel(0,0,1,.98,2,.22,slate,.115)
panel(0,.118,1,.81,1.82,.08,edge,.1)
for z in (.36,1,1.64):
    panel(0,.19,z,.94,.13,.09,black)
    for x in (-.36,.36):
        disc(x,.24,z,.041,.03,rope,6)
for r,y,m in [(.34,.24,slate),(.29,.28,teal),(.24,.32,black),(.1,.37,gold)]:
    disc(0,y,1,r,.06,m)
for x,z in circle(.27,6):
    rod((0,.369,1),(x,.369,1+z),.027,rope)
export("tier2_vault_door",(8,2,0))
for z in (0,.55):
    box(0,0,z+.27,.92,.73,.54,oak,.05)
    box(0,0,z+.39,.936,.746,.045,dark)
    for x in (-.31,.31):
        for h in (.07,.47):
            disc(x,.385,z+h,.03,.019,coin,6)
        box(x,0,z+.27,.093,.77,.55,edge)
    panel(0,.39,z+.35,.15,.18,.05,gold,.03)
    disc(0,.42,z+.36,.035,.02,black)
export("tier2_stacked_chests",(8,4,0))
bars(1.91,2)
box(0,0,.51,1.81,.67,.7,dark)
box(0,.04,.89,1.93,.81,.082,oak)
for x in (-.57,.57):
    panel(x,.39,1.02,.57,.19,.055,gold,.025)

# Suspended balance over the ledger.
taper(0,0,1.63,.045,.22,gold,.08)
for s in pair:
    rod((0,0,1.68),(s*.45,0,1.62),.03,gold)
    taper(s*.45,0,1.29,.074,.08,coin,.18,9)
    for dx,dy in circle(.17,3):
        rod((s*.45+dx,dy,1.37),(s*.45,0,1.62),.012,gold,4)
# Open ruled ledger in the teller window, between two stacks of coins.
box(0,.16,.952,.53,.36,.04,red,.02)
for s in pair:
    box(s*.12,.16,.986,.232,.33,.035,paper,.014)
    for j in range(5):
        box(s*.12,.06+j*.046,1.005,.17 if j else .11,.01,.004,dark)
    box(s*.17,.16,1.006,.006,.26,.004,red)
    for j in range(4):
        top(s*.39,.16,.945+j*.026,.08,.025,coin,8)
export("tier3_appraisal_cage",(8,6,0))
box(0,0,.606,.92,.8,1.212,slate,.06)
for z in (.1,1.12):
    box(0,0,z,.98,.86,.105,gold,.054)
panel(0,.422,.61,.8,.86,.08,edge,.07)
for r,y,m,n in [(.32,.47,gold,4),(.21,.49,black,8),(.116,.515,teal,6)]:
    disc(0,y,.61,r,.04,m,n)

for s in pair:
    for t in pair:
        disc(s*.31,.464,.61+t*.32,.046,.022,coin,6)
    box(s*.31,0,1.212,.064,.79,.016,gold)
export("tier3_treasure_safe",(8,8,0))

def aim(obj,target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


scene.world = bpy.data.worlds.new("Crypt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.095,.069,.12,1)
for pos,power,size,color in [
        ((3,3,6),265,4,(1,.78,.59)),((-3,3,4),165,3,(.92,.82,1)),
        ((-1,-3,5),340,3,(1,.74,.53))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.shape, lamp.data.size = power,'DISK',size
    lamp.data.color = color
    aim(lamp,(0,0,1))
# Preview lights only. Each pair of six-sided tapers forms one flame.
bpy.context.view_layer.update()
for obj in list(scene.objects):
    if not obj.name.endswith("_Flames"):
        continue
    for i in range(0,len(obj.data.vertices),24):
        pos = obj.matrix_world @ obj.data.vertices[i+6].co
        bpy.ops.object.light_add(type='POINT',location=pos)
        lamp = bpy.context.object.data
        lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.36,.055),4,.085
for pos,power in [((.69,-.46,1.63),13),((-.26,.57,1.04),9)]:
    bpy.ops.object.light_add(type='POINT',location=pos)
    lamp = bpy.context.object.data
    lamp.color, lamp.energy, lamp.shadow_soft_size = (1,.55,.24),power,.16
bpy.ops.object.camera_add(location=(-5,5,6.26))
scene.camera = bpy.context.object
aim(scene.camera,(0,0,1.26))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.12
scene.view_settings.view_transform = "Khronos PBR Neutral"
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 4
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / "model-preview.png")
bpy.ops.render.render(write_still=True)
scene.render.resolution_x = scene.render.resolution_y = 420
scene.render.filepath = str(Path(tempfile.gettempdir()) / 'hoard_zoom.png')
bpy.ops.render.render(write_still=True)

# Inspect upgrades, lamp rack and all three heap states at the same camera inclination.
view = scene.camera.rotation_euler.to_matrix()
scene.camera.location += Vector((20,0,0))
gallery = [
    ("tier2_vault_door",-2.6,.35), ("tier3_appraisal_cage",-.68,.35),
    ("tier3_treasure_safe",1.17,.35), ("tier2_stacked_chests",2.7,.35),
    ("lamp_rack",-2.5,-1.92), ("coin_heap_sparse",-.98,-1.56),
    ("coin_heap_half",.32,-1.56), ("coin_heap_full",1.85,-1.56)]
for label,x,y in gallery:
    obj = scene.objects[label]
    obj.hide_render = False
    obj.location = Vector((20,0,1.26)) + view @ Vector((x,y-.22,0))
    if label == "lamp_rack":
        for lamp in scene.objects:
            if lamp.type == "LIGHT" and lamp.location.x > 7:
                lamp.location += obj.location-Vector((8,0,0))
for lamp in list(scene.objects):
    if lamp.type == "LIGHT" and lamp.data.type == "AREA":
        lamp.location.x += 20
scene.camera.data.ortho_scale = 7.55
scene.render.resolution_x,scene.render.resolution_y = 860,540
scene.render.filepath = str(Path(tempfile.gettempdir()) / 'hoard_variants.png')
bpy.ops.render.render(write_still=True)
