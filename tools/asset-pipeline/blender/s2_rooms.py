"""AR-112. From repo root, blender -b --factory-startup -t 8 -P tools/asset-pipeline/blender/s2_rooms.py
Use -- preview for CPU sheets beside the models. Requires the original kit in git history.
"""
import bpy, bmesh, numpy as np
import json, struct, subprocess, sys
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
ROOMS = ROOT / 'assets/models/rooms'
BASE = '49b1abf55f75433e14994e677843f8f5af2f98b2'
GROUPS = 'crown_and_rat kennel ossuary_niche flooded_trench counting_house_vault'.split()
# shadow, aubergine iron, lavender ashlar, limestone, walnut, oak, honey,
# cord, red velvet, bone, brass, gilt, enamel, lagoon, flame, rush mat
palette = '362138 58445e 927889 c7a08b 994326 c86a2a e98a35 e79c47 d4142b ffda94 f28a13 ffb51e 41ad93 3198aa ffb222 c47b41'.split()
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
        if i==13:
            out[tile][:,:,3] = .71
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


def pigment(name,label,mat):
    if name=='dice_table' and mat=='Salvage 2':
        return 8
    if name=='dart_lane' and mat=='Wet slate':
        return 8
    if name=='counting_house_banner' and mat=='Wet slate':
        return 8
    if name.startswith('strongbox'):
        return {'Wet slate':4,'Hewn slate':10,'Soot':1}.get(mat,slots[mat])
    if name in ('lamp_niche','string_lanterns') and mat=='Hewn slate':
        return 10
    if label=='curtain_open' and mat=='Salvage 2':
        return 8
    if name in ('tier3_high_stakes_dice','counting_desk') and mat=='Verdigris':
        return 8
    if name in ('candle_stools','dog_bed') and mat=='Sepia':
        return 11
    return slots[mat]


def sculpt(name,label,g,b,mesh):
    bm = bmesh.new()
    limits = []
    for p in mesh['primitives']:
        mat = g['materials'][p['material']]['name']
        col = pigment(name,label,mat)
        pts = read(g,b,p['attributes']['POSITION'])
        vs = [bm.verts.new((x,-z,y)) for x,y,z in pts]
        for tri in read(g,b,p['indices']).reshape(-1,3):
            bm.faces.new([vs[j] for j in tri]).material_index = col
        limits.extend(tuple(v.co) for v in vs)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.dissolve_limit(bm,angle_limit=.001,verts=list(bm.verts),
        edges=list(bm.edges),delimit={'MATERIAL'})
    bm.normal_update()
    if name=='rat_pit':
        # Chalk and scratches are surface marks. Retain their outward faces.
        if label in ('scuffs','chalk_tallies'):
            axis=2 if label=='scuffs' else 1
            bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal[axis]<.05],context='FACES')
        elif label in ('rope','straw_dummy',name):
            # Cull hidden bottom caps of buried pegs, cuffs and mat.
            bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal.z<-.999 and
                (f.calc_center_median().z<.04 or f.calc_area()<.09)],context='FACES')
        if label==name:
            # Preserve footprint locators, invisible from below.
            bmesh.ops.delete(bm,geom=[f for f in bm.faces if abs(f.calc_center_median().x)>1.9
                                      and f.normal.z<.95],context='FACES')
    # Round substantial timbers and corner blocks while retaining small relief.
    edges = [e for e in bm.edges if e.is_manifold and e.calc_length()>.19
             and e.calc_face_angle()>.85 and min(f.calc_area() for f in e.link_faces)>.024]
    if name.startswith('vault_door'):
        edges = [e for e in edges if e.calc_length()>.45]
    if edges and name not in ('rat_pit','carved_niche','puppet_booth','water_channel_segment') and not name.startswith('sluice_gate'):
        bmesh.ops.bevel(bm,geom=edges,offset=.026,segments=1,clamp_overlap=True)
    # Inlay and studs sit inside the original bounds.
    def medallion(x,y,z,r,k,n=4,vertical=False):
        ring=[]
        for i in range(n):
            a=2*pi*i/n
            dx,dy=r*cos(a),r*sin(a)
            ring.append(bm.verts.new((x+dx,y,z+dy) if vertical else (x+dx,y+dy,z)))
        bm.faces.new(ring[::-1] if vertical else ring).material_index=k

    if name==label:
        if name=='rat_pit':
            for i in range(24):
                a=i*pi/12
                x,y=cos(a),sin(a)
                r=.85/max(abs(x),abs(y))
                medallion(r*x,r*y,.0206,.049,8 if i%2 else 4)
        if name=='candle_stools':
            for i in range(24):
                a=i*pi/12
                medallion(.897*cos(a),.897*sin(a),.0315,.034,11)
        if name=='dice_table':
            for s in (-1,1):
                for t in (-1,1):
                    medallion(.73*s,.32*t,.741,.064,11)
                    medallion(.73*s,.32*t,.7415,.032,4)
        if name.startswith('strongbox'):
            top=max(v.co.z for v in bm.verts)
            for s in (-1,1):
                for t in (-1,1):
                    medallion(.36*s,.29*t,top,.03,11,8)
            for r,k,z in [(.184,10,.011),(.142,4,.010),(.073,11,.009)]:
                medallion(0,0,top-z+.001,r,k)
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
    return bm,lights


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

    mat = dict(name='S2 '+name,doubleSided=True,pbrMetallicRoughness=dict(
        baseColorTexture=texture(paint({pigment(name,n['name'],original['materials'][p['material']]['name'])
            for n in original['nodes'] for p in original['meshes'][n['mesh']]['primitives']} | {4,8,10,11})),metallicFactor=0,roughnessFactor=.64))
    if any(m.get('alphaMode')=='BLEND' for m in original['materials']):
        mat['alphaMode']='BLEND'
    g['materials']=[mat]
    lamps = []
    for ni,node in enumerate(original['nodes']):
        mi = node['mesh']
        mesh = g['meshes'][mi]
        bm,lights = sculpt(name,node['name'],original,b,mesh)
        for x,y,z in lights:
            ext = 'KHR_lights_punctual'
            g['nodes'][ni].setdefault('children',[]).append(len(g['nodes']))
            g['nodes'].append(dict(name='Amber_%02d'%len(lamps),translation=[float(x),float(z),float(-y-.16)],
                extensions={ext:dict(light=len(lamps))}))
            lamps.append(dict(type='point',color=[1,.32,.048],intensity=320 if 'lantern' in name else (160 if name=='chandelier' else 58),range=2.4))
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
    if any(m.get('emissiveFactor') for m in original['materials']):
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
    assert tris<2000 and delta<.0001 and lamps==dict(candle_ledge=5,candle_stools=4,string_lanterns=2,lamp_niche=4,chandelier=7).get(name,0)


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
    paths=sorted((ROOMS/folder).glob('*.glb'))
    cols=4 if len(paths)>7 else 3
    rows=(len(paths)+cols-1)//cols
    width={'crown_and_rat':13,'counting_house_vault':11,'kennel':6.9,
           'ossuary_niche':6.9,'flooded_trench':8.7}[folder]
    height=rows*width/cols*1.02
    cam.data.ortho_scale=max(width,height)
    for i,path in enumerate(paths):
        bpy.ops.object.select_all(action='DESELECT')
        bpy.ops.import_scene.gltf(filepath=str(path))
        root=next(o for o in bpy.context.selected_objects if not o.parent)
        if path.stem=='dart_lane':
            root.rotation_mode='XYZ'
            root.rotation_euler.z=pi/2
        lift=.65 if path.stem in ('chandelier','string_lanterns') else 0
        points=[rot.transposed() @ (root.rotation_euler.to_matrix() @ v.co) for o in bpy.context.selected_objects if o.type=='MESH' for v in o.data.vertices]
        center=(np.max(points,0)+np.min(points,0))*.5
        x=((i%cols+.5)/cols-.5)*width-center[0]
        y=(.5-(i//cols+.5)/rows)*height-center[1]
        y-=lift*rot[2][1]
        root.location=rot @ Vector((x,y,-y*rot[2][1]/rot[2][2]))
        root.location.z+=lift
    scene.render.resolution_x=round(width*72)
    scene.render.resolution_y=round(height*72)
    scene.render.resolution_percentage=100
    scene.render.filepath=str(ROOMS/folder/('vault-preview.png' if folder=='counting_house_vault' else 'model-preview.png'))
    bpy.ops.render.render(write_still=True)


if 'preview' in sys.argv:
    for folder in GROUPS:
        preview(folder)
