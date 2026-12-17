"""AR-111. Blender -b --factory-startup -t 8 -P s2_crypt_nook_table.py
Use -- --preview for just the room shots, -- --check to audit delivered GLBs.
Original untextured room kits are pinned so rebuilds work after delivery.
"""
import json
import math
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import zlib

import bmesh
import bpy
from mathutils import Vector
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
ROOMS = ROOT / "assets/models/rooms"
BASE = "49b1abf55f75433e14994e677843f8f5af2f98b2"
SETS = "cartographers_crypt watchers_nook long_table".split()
LIGHTS = {
    "drafting_desk": [(-.815,-.22,1.276),(-.72,-.125,1.15)],
    "long_table": [(-1.14,-.18,1.19),(-1.02,-.07,1.1)],
    "lantern_stand": [(0,.32,1.316)],
}
# Downward spill below opaque tops and the lantern cage, one per fixture.
SPILL = {'long_table':(-1.12,.46,.39),'drafting_desk':(-.81,.41,.37),
         'lantern_stand':(0,.39,.58)}
scene = bpy.context.scene


def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    bpy.ops.outliner.orphans_purge(do_recursive=True)


def read(data):
    return json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])


def bounds(j):
    a = [j['accessors'][p['attributes']['POSITION']]
         for m in j['meshes'] for p in m['primitives']]
    return np.array([np.min([v['min'] for v in a],0), np.max([v['max'] for v in a],0)])


def png(path, rgb):
    def chunk(tag, data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    raw = b''.join(b'\0'+row.tobytes() for row in rgb[::-1])
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',1024,1024,8,2,0,0,0))+
                     chunk(b'IDAT',zlib.compress(raw,4))+chunk(b'IEND',b''))


# S2 washes, overpainted with directional edges, inset borders and heraldry.
swatches = [
    ('timber','ac5121'), ('timber','db7926'), ('metal','ffb620'), ('metal','d5771e'),
    ('rock','847086'), ('rock','bc9788'), ('rock','493549'), ('cloth','ea1d24'),
    ('cloth','39aa94'), ('wax','ffda91'), ('wax','ffdf93'), ('cloth','c41126'),
    ('flagstone','51435d'), ('rock','946462'), ('leather','e4a35b'), ('wax','fff690'),
]
y,x = np.indices((256,256),dtype='f')/255
u,v = (x-.5)*2,(y-.5)*2
edge = np.minimum(1-abs(u),1-abs(v))


def daubs(seed):
    """Layer rounded, blunt patches of pigment, keeping large shapes at small mips."""
    rng = np.random.default_rng(11100+seed)
    out = np.zeros_like(x)
    for radius,count,strength in [(57,46,1),(27,155,.72),(13,415,.38),(6,830,.16)]:
        for _ in range(count):
            cx,cy = rng.integers(0,256,2)
            r = int(radius*rng.uniform(.7,1.25))
            box = np.s_[max(0,cy-r):cy+r,max(0,cx-r):cx+r]
            dx,dy = (255*x[box]-cx)/r,(255*y[box]-cy)/r
            angle = rng.uniform(0,2*math.pi)
            c,s = math.cos(angle),math.sin(angle)
            a,b = dx*c+dy*s,(dy*c-dx*s)*rng.uniform(1.15,2.1)
            d = np.abs(a)**2.6+np.abs(b+.12*np.sin(4*a))**2.6
            alpha = np.clip((.95-d)*1.65,0,1)
            out[box] += alpha*(strength*rng.uniform(-1,1)-out[box]*.48)
    return np.clip((out-out.mean())/out.std(),-2.3,2.3)


def paint():
    fields = {}
    tiles = []
    for i,(source,hue) in enumerate(swatches):
        if source not in fields:
            im = bpy.data.images.load(str(ROOT/'assets/textures/s2'/f'{source}_a_albedo.png'))
            a = np.empty(1024*1024*4,'f')
            im.pixels.foreach_get(a)
            a = a.reshape(256,4,256,4,4)[:,:,:,:,:3].mean((1,3,4))
            fields[source] = np.clip((a-a.mean())/a.std(),-2.3,2.3)
        stroke = daubs(i)
        brush = .85*stroke+.15*np.roll(fields[source],i*43,axis=0)
        quiet = i in (6,12)
        if i in (4,5,13):
            brush *= .56
        elif not quiet:
            brush *= .79
        d = edge+.019*brush
        key = .56*v+.32*u+.25*brush
        wash = .93+.13*brush+.23*key-.43*np.exp(-9*np.maximum(d,0))
        if quiet:
            wash = .98+.072*brush+.042*v-.32*np.exp(-11*np.maximum(d,0))
        if i in (9,10,15):
            wash = .58+.45*wash
        if i in (2,3,14):
            wash += .19*np.cos(7*u+1.2*v+.37*brush)
        if i in (7,8,11):
            wash += .14*np.cos(9*u+1.3*v+.42*brush)
        rgb = np.array(list(bytes.fromhex(hue)))*wash[:,:,None]
        # Burnt orange into violet shadow, with broken light along the lip.
        warmth = np.clip(key+.18,-1,1)[:,:,None]
        rgb += warmth*([6,2,-3] if quiet else [30,14,-12])
        rgb += np.maximum(0,-warmth)*[13,4,21]
        rim = np.exp(-((d-.103)/.053)**2)*np.clip(.64+.38*v+.24*u+.15*brush,.18,1.2)
        rgb += rim[:,:,None]*([24,16,13] if quiet else [136,87,34])
        if i in (2,3,14):
            for px,py in [(.41,.5),(-.64,-.18)]:
                a,b = abs(u-px),abs(v-py)
                gleam = np.exp(-20*(a*a+b*b))+np.exp(-8*(a+b)-115*a*b)
                rgb += gleam[:,:,None]*[145,155,138]
        if i==15:
            rgb *= [.98,.37,.11]
        if i in (10,11):
            border = (abs(edge-.137)<.015)|(abs(edge-.18)<.006)
            if i == 10:
                # River, district blocks, double-rule margin and compass dial.
                river = u-.24*np.sin(v*5)-.08*np.sin(v*12)
                streets = (np.cos(31*u+9*v)>.94)|(np.sin(23*v-5*u)>.95)
                rgb[streets & (edge>.19)] *= [.94,.84,.74]
                rgb[abs(river)<.035] *= [.48,.73,.75]
                r = np.hypot(u+.38,v)
                border |= (abs(r-.31)<.012)|(abs(r-.26)<.007)
                rgb[border] *= [.7,.4,.32]
            else:
                # Crossed ward keys embroidered in gold.
                for sign in (-1,1):
                    a,b = (u*sign+v)*.707,(v-u*sign)*.707
                    border |= (abs(b)<.043)&(abs(a)<.41)
                    border |= abs(abs(a-.50)+abs(b)-.165)<.047
                    border |= (abs(a+.33)<.1)&(b>0)&(b<.17)&(abs(a+.33)>.028)
                border |= (abs(v+.75)<.06)&(np.cos(49*u)>0)
                rgb[border] = wash[border,None]*[255,195,77]
        tiles.append(rgb.clip(0,255).astype('uint8'))
    # Longitude grid and ochre land masses on a verdigris sea.
    earth = tiles[8].astype('f')
    noise = fields['rock']
    coast = .05*noise + .07*np.sin(19*u+6*v)*np.cos(22*v-5*u)
    for cx,cy,rx,ry in [(-.68,.24,.22,.42),(-.43,.38,.21,.17),(-.38,-.18,.18,.37),
                         (.06,.33,.21,.26),(.27,.31,.29,.2),(.14,-.13,.14,.33),(.65,-.38,.2,.13)]:
        land = ((u-cx)/rx)**2+((v-cy)/ry)**2+coast*4 < 1
        earth[land] = tiles[14][land]
    earth[(np.cos(math.pi*12*u)>.98)|(np.cos(math.pi*6*v)>.98)] *= .7
    tiles.append(earth.clip(0,255).astype('uint8'))
    return tiles


def material(name, used, tmp):
    atlas = np.zeros((1024,1024,3),'uint8')
    for i in used:
        row,col = divmod(i,4)
        atlas[row*256:row*256+256,col*256:col*256+256] = tiles[16 if i==12 and name=='tier3_research_globe' else i]
    mat = bpy.data.materials.new('S2 '+name)
    mat.use_nodes = True
    tree = mat.node_tree
    shader = tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .225 if name=='floor_tile' else .63
    shader.inputs['Metallic'].default_value = 0
    def connect(socket, pixels):
        path = tmp/(name+'_'+socket.replace(' ','_')+'.png')
        png(path,pixels)
        tex = tree.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(str(path))
        tree.links.new(tex.outputs[0],shader.inputs[socket])
    connect('Base Color',atlas)
    if 15 in used:
        glow = np.zeros_like(atlas)
        heat = np.exp(-1.65*u*u-2.2*(v+.34)**2)
        glow[768:,768:,0] = 255
        glow[768:,768:,1] = 31+175*heat
        glow[768:,768:,2] = 3+32*heat
        connect('Emission Color',glow)
        shader.inputs['Emission Strength'].default_value = 8
    return mat


def slot(label,name,size):
    if label.startswith(('Kiln','Crypt brick')):
        return [13,4,13,4][int(label[-1])]
    if name=='floor_tile':
        return 6 if label in ('Soot','Mortar') else 12
    if label=='Deep green canvas':
        return 7 if name=='rally_flag' else 8
    if label=='Verdigris' and name in ('rally_flag','tier2_lookout_seat') and size>.4:
        return 2 if name=='rally_flag' else 7
    return {'Heartwood':0,'Oak':1,'Worn oak':1,'Wet slate':4,'Hewn slate':5,
            'Soot':6,'Mortar':6,'Iron':4,'Brick':7,'Fired brick':7,'Verdigris':8,
            'Vellum':9,'Sepia':14,'Candle gold':15,'Hemp':14,'Flax':14,
            'Antique bronze':3,'Cast bronze':3,'Old bronze':3,'Brass':2,
            'Polished lip':2,'Burnished bronze':2}[label.split('.')[0]]


def dress(bm,name,labels):
    # Add fitted frontals, gilt hems and cladding inside the legacy envelope.
    def block(pos,dims,k):
        if k not in labels:
            labels.append(k)
        verts = bmesh.ops.create_cube(bm,size=1)['verts']
        for vert in verts:
            vert.co = Vector(pos)+Vector(a*b for a,b in zip(vert.co,dims))
            for f in vert.link_faces:
                f.material_index = labels.index(k)
    if name in ('long_table','drafting_desk','tier2_paired_research_desk',
                'tier2_dual_heist_table','tier3_second_research_station','tier3_crew_suggestion_table'):
        top = {'long_table':.90,'drafting_desk':.94}.get(name,.80)
        front = .482 if top>.8 else .405
        w = .70 if name=='long_table' else .53
        block((0,front,top-.267),(w,.025,.51),11)
        block((0,front,top-.532),(w+.018,.029,.033),2)
        for s in (-1,1):
            for z in (top-.106,top-.44):
                block((s*w*.47,front,z),(.047,.03,.046),2)
            if name=='long_table':
                block((s*1.02,0,.439),(.34,.78,.61),0)
                for z in (.29,.56):
                    block((s*1.02,.402,z),(.30,.04,.23),1)
                    block((s*1.02,.443,z),(.076,.05,.045),2)
                for z in (.17,.69):
                    block((s*1.02,0,z),(.38,.85,.056),3)
    if name=='chair_plain':
        block((0,-.195,.82),(.39,.096,.34),11)
        block((0,0,.544),(.48,.47,.066),7)
        for s in (-1,1):
            block((s*.228,-.21,.997),(.096,.10,.084),2)
    if name=='lantern_stand':
        for z in (1.157,1.365):
            block((0,.32,z),(.186,.185,.022),2)


def flames(bm,labels,name):
    # Retain the wick positions, flame heights and the separate Flames mesh.
    if 'Candle gold' not in labels:
        return
    slot_id = labels.index('Candle gold')
    old = [f for f in bm.faces if f.material_index==slot_id]
    points = [v.co.copy() for f in old for v in f.verts]
    bmesh.ops.delete(bm,geom=old,context='FACES')
    for cx,cy,_ in LIGHTS[name]:
        levels = [p.z for p in points if math.hypot(p.x-cx,p.y-cy)<.06]
        low,high = min(levels),max(levels)
        width = (high-low)*.36
        rings = []
        for height,radius,lean in [(0,.48,0),(.26,1,0),(.54,.72,.12),(.82,.31,.44),(1,.045,.34)]:
            ring = []
            for j in range(7):
                a = j*math.tau/7
                ring.append(bm.verts.new((cx+width*(lean+radius*math.cos(a)),
                                          cy+width*radius*math.sin(a),low+(high-low)*height)))
            if rings:
                prev = rings[-1]
                for j in range(7):
                    bm.faces.new((prev[j-1],prev[j],ring[j],ring[j-1])).material_index = slot_id
            rings.append(ring)
        bm.faces.new(rings[0][::-1]).material_index = slot_id
        bm.faces.new(rings[-1]).material_index = slot_id


def prepare(obj,name):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    labels = [m.name for m in obj.data.materials]
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.dissolve_limit(bm,angle_limit=.0015,verts=list(bm.verts),
                             edges=list(bm.edges),delimit={'MATERIAL'})
    flames(bm,labels,name)
    if obj.name==name:
        dress(bm,name,labels)
    if name.startswith("tier") and any(t in name for t in ("desk","station","table","lens","seat","rack","globe")):
        for vert in bm.verts:
            if abs(vert.co.z-.8)<.0001 and any(e.other_vert(vert).co.z<.2 for e in vert.link_edges):
                for f in vert.link_faces:
                    if all(abs(v.co.z-.8)<.0001 for v in f.verts):
                        for v in f.verts:
                            v.co.z -= .006
    bm.normal_update()
    # Prioritise long exposed arrises, reserving the triangle budget for silhouettes.
    edges = [e for e in bm.edges if e.is_manifold and e.calc_length()>.14
             and min(other.calc_length() for vert in e.verts for other in vert.link_edges)>.034
             and e.calc_face_angle()>1.24 and all(len(v.link_edges)==3 for v in e.verts)]
    edges.sort(key=lambda e:e.calc_length()*(1+max(v.co.z for v in e.verts)*.4), reverse=True)
    count = sum(len(f.verts)-2 for f in bm.faces)
    limit = max(0,(1840-count)//12)
    # Preserve extrema on inclined pieces where rounding trims a corner.
    envelope = [(min(values),max(values)) for values in zip(*(v.co for v in bm.verts))]
    if edges and limit and name!='floor_tile':
        bmesh.ops.bevel(bm,geom=edges[:limit]+list(dict.fromkeys(v for e in edges[:limit] for v in e.verts)),offset=.014,segments=2,
                        clamp_overlap=True,affect='EDGES')
    for axis,(lo,hi) in enumerate(envelope):
        values = [v.co[axis] for v in bm.verts]
        a,b = min(values),max(values)
        if b>a and (a!=lo or b!=hi):
            for vert in bm.verts:
                vert.co[axis] = lo+(vert.co[axis]-a)*(hi-lo)/(b-a)
    bm.normal_update()
    uv = bm.loops.layers.uv.new('Paint')
    used = set()
    for f in bm.faces:
        n = f.normal
        axis = Vector((1,0,0)) if abs(n.x)<.75 else Vector((0,1,0))
        axis = (axis-n*axis.dot(n)).normalized()
        cross = n.cross(axis)
        if cross.z<0:
            cross.negate()
        points = [(l.vert.co.dot(axis),l.vert.co.dot(cross)) for l in f.loops]
        a,b = map(min,zip(*points))
        w,h = [max(seq)-low for seq,low in zip(zip(*points),(a,b))]
        label = labels[f.material_index]
        k = label if isinstance(label,int) else slot(label,name,min(w,h))
        if label=='Vellum' and max(w,h)>.6 and min(w,h)>.45:
            k=10
        if name.startswith('wall') and label in ('Wet slate','Hewn slate'):
            z = f.calc_center_median().z
            if 1.6<z<1.74 or 2.23<z<2.4:
                k=3
            elif z>1.74:
                k=5
        globe = name=='tier3_research_globe' and k==8
        if globe:
            k=12
            center = f.calc_center_median()
            meridian = math.atan2(center.x,center.y)
        if k in (0,1) and h>w:
            points = [(t,s) for s,t in points]
            a,b,w,h = b,a,h,w
        used.add(k)
        for loop,(s,t) in zip(f.loops,points):
            U,V = (s-a)/max(.00001,w),(t-b)/max(.00001,h)
            # Crop instead of stretching the daubs on long rails and planks.
            if k in (0,1,3,4,5,13) and w>3*h:
                V = .5+(V-.5)*max(.19,3*h/w)
            if k==15:
                p = loop.vert.co
                cx,cy,cz = min(LIGHTS[name],key=lambda q: math.hypot(p.x-q[0],p.y-q[1]))
                height = {'long_table':.09,'drafting_desk':.075,'lantern_stand':.115}[name]
                U = .5+(p.x-cx)/height
                V = max(0,min(1,.47+(p.z-cz)/height))
            if globe:
                p = loop.vert.co
                lon = math.atan2(p.x,p.y)
                U = .5+(meridian+math.remainder(lon-meridian,math.tau))/math.tau
                V = .5+math.atan2(p.z-1.24,math.hypot(p.x,p.y))/math.pi
            if k==11 and n.y>0:
                U=1-U
            loop[uv].uv = ((k%4+.023+.954*U)/4,(k//4+.023+.954*V)/4)
        f.material_index=0
        f.smooth=False
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.clear()
    return used


def build(path,data,tmp):
    reset()
    original = tmp/path.name
    original.write_bytes(data)
    bpy.ops.import_scene.gltf(filepath=str(original))
    name = path.stem
    objects = list(scene.objects)
    used = set()
    for ob in objects:
        used.update(prepare(ob,name))
    mat = material(name,used,tmp)
    for ob in objects:
        ob.data.materials.append(mat)
    for i,pos in enumerate(LIGHTS.get(name,[]) + ([SPILL[name]] if name in SPILL else [])):
        pool = i==len(LIGHTS[name])
        label = name+'_floor_glow' if pool else f'{name}_wick_{i+1}'
        lamp = bpy.data.lights.new(label,'SPOT' if pool else 'POINT')
        lamp.color = (1,.226,.019)
        lamp.energy = 87 if name=='lantern_stand' else 26
        if pool:
            lamp.energy = 17
            lamp.spot_size = 2.6
            lamp.spot_blend = .92
        lamp.shadow_soft_size = .24 if pool else .095
        ob = bpy.data.objects.new(lamp.name,lamp)
        scene.collection.objects.link(ob)
        ob.parent = bpy.data.objects[name]
        ob.location = pos if pool else Vector(pos)+Vector((.065,.08,.04))
    bpy.ops.export_scene.gltf(filepath=str(original),export_format='GLB',export_yup=True,
                              export_lights=True,export_animations=False)
    result = original.read_bytes()
    verify(path,read(data),result)
    path.write_bytes(result)


def verify(path,old,data):
    j = read(data)
    name = path.stem
    assert len(j['materials'])==1
    m = j['materials'][0]
    pbr = m['pbrMetallicRoughness']
    assert pbr['metallicFactor']==0 and 'baseColorTexture' in pbr
    assert m.get('alphaMode','OPAQUE')=='OPAQUE'
    assert j.get('animations',[])==old.get('animations',[])==[]
    def hierarchy(g):
        nodes = g['nodes']
        return {n['name']:sorted(nodes[i]['name'] for i in n.get('children',[]) if 'mesh' in nodes[i])
                for n in nodes if 'mesh' in n}
    assert hierarchy(j)==hierarchy(old),(hierarchy(j),hierarchy(old))
    for n in j['nodes']:
        if 'mesh' in n:
            assert not any(k in n for k in ('translation','rotation','scale','matrix'))
    assert np.allclose(bounds(old),bounds(j),atol=.00002),(bounds(old),bounds(j))
    lamps = j.get('extensions',{}).get('KHR_lights_punctual',{}).get('lights',[])
    assert len(lamps)==len(LIGHTS.get(name,()))+int(name in SPILL)
    if lamps:
        assert 'emissiveTexture' in m and all(l['intensity']>0 for l in lamps)
        assert sum(l['type']=='point' for l in lamps)==len(LIGHTS[name])
        assert sum(l['type']=='spot' for l in lamps)==1
    offset = 28+struct.unpack_from('<I',data,12)[0]
    for im in j['images']:
        view = j['bufferViews'][im['bufferView']]
        assert struct.unpack_from('>II',data,offset+view.get('byteOffset',0)+16)==(1024,1024)
    tris = 0
    for mesh in j['meshes']:
        for p in mesh['primitives']:
            assert 'TEXCOORD_0' in p['attributes'] and p['material']==0
            tris += j['accessors'][p['indices']]['count']//3
    print('AUDIT',path.parent.name,name,tris,len(lamps),flush=True)
    assert tris<2000


def kits(tmp):
    global tiles
    tiles = paint()
    for room in SETS:
        folder = ROOMS/room
        rel = folder.relative_to(ROOT).as_posix()
        names = subprocess.check_output(['git','ls-tree','--name-only',BASE+':'+rel],
                                        cwd=ROOT,text=True).splitlines()
        files = sorted(n for n in names if n.endswith('.glb'))
        assert files==sorted(p.name for p in folder.glob('*.glb')) and len(files)==12
        for filename in files:
            path = folder/filename
            data = subprocess.check_output(['git','show',BASE+':'+rel+'/'+filename],cwd=ROOT)
            if '--check' in sys.argv:
                verify(path,read(data),path.read_bytes())
            else:
                build(path,data,tmp)


if '--preview' not in sys.argv:
    with tempfile.TemporaryDirectory() as temp:
        kits(Path(temp))



def preview(room):
    reset()
    folder = ROOMS/room
    cache = {}
    def place(name,x,y,z=.1,turn=0):
        if name not in cache:
            bpy.ops.import_scene.gltf(filepath=str(folder/(name+'.glb')))
            ob = next(o for o in bpy.context.selected_objects if not o.parent)
            cache[name] = ob
        else:
            ob = cache[name].copy()
            scene.collection.objects.link(ob)
        ob.location = x,y,z
        ob.rotation_mode='XYZ'
        ob.rotation_euler.z=turn*math.pi/2
    for i in range(9 if '--tiers' in sys.argv else 5):
        for j in range(7 if '--tiers' in sys.argv else 5):
            place('floor_tile',i+.5,j+.5,0,(i+j)%4)
    place('wall_corner_outer',.44,.44)
    for i in range(1,5):
        place('wall_straight',i+.5,-.06)
        place('wall_straight',-.06,i+.5,.1,-1)
    if '--tiers' in sys.argv:
        for row,group in enumerate(SETS):
            for col,p in enumerate(sorted((ROOMS/group).glob('tier*.glb'))):
                folder = p.parent
                place(p.stem,1.05+col*2.13,1.3+row*2.25)
    elif room==SETS[0]:
        place('drafting_desk',2.65,2.6)
        place('instrument_shelf',.76,1.48,.1,-1)
        place('map_chest',.75,3.1,.1,-1)
        place('orrery',3.98,.95)
        place('tier2_scroll_rack',2.17,.59)
    elif room==SETS[1]:
        place('bell_post',.81,2.65,.1,-1)
        place('rally_flag',2,.68)
        place('spyglass_stand',3.4,2.42)
        place('lookout_stool',2.30,2.52)
        place('tier2_vetting_lens',3.86,.61)
        place('tier2_lookout_seat',1.05,1.08,.1,-1)
    else:
        place('long_table',2.68,2.64)
        place('lantern_stand',.58,2.44,.1,-1)
        place('run_board',2.63,.15,1.43)
        for x in (1.67,2.68,3.69):
            place('chair_plain',x,1.83)
        place('tier2_suspicion_forecast',.65,1.05,.1,-1)
    scene.world = bpy.data.worlds.new('Vault')
    scene.world.color=(.013,.008,.026)
    aim = Vector((2.35,2.35,1.07))
    for pos,power,size,color in [((6,0,6),570,4,(1,.67,.37)),
                                 ((3,6,5),390,5,(1,.84,.77)),
                                 ((-1,2,6),340,4,(.78,.68,1))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp=bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color=power,size,color
        lamp.rotation_euler=(aim-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=aim+Vector((7,7,9.8995*math.tan(math.radians(35)))))
    scene.camera=cam=bpy.context.object
    cam.rotation_euler=(aim-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=7.72
    if '--tiers' in sys.argv:
        cam.location+=Vector((2,1,0))
        cam.data.ortho_scale=11.75
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=6
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.render.resolution_percentage=100
    scene.render.resolution_x=672
    scene.render.resolution_y=576
    scene.render.filepath=str(folder/'model-preview.png')
    if '--tiers' in sys.argv:
        scene.render.filepath=str(Path(tempfile.gettempdir())/'ar111-tiers.png')
    bpy.ops.render.render(write_still=True)


if '--check' not in sys.argv:
    for room in SETS:
        preview(room)
        if '--tiers' in sys.argv:
            break
