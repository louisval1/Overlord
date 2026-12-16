"""Blender 5.3 -b --factory-startup -P depth_bands.py"""
import bpy, json, struct
from math import sin, cos, pi
from mathutils import Vector, Matrix
from pathlib import Path
from random import Random

OUT = Path(__file__).resolve().parents[3] / 'assets/models/tiles'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
models = []
palette = {}

def material(hexcode):
    if hexcode not in palette:
        mat = bpy.data.materials.new(hexcode)
        mat.use_nodes = True
        shader = mat.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(hexcode)] + [1]
        shader.inputs['Roughness'].default_value = .23 if hexcode in wet else .65
        palette[hexcode] = mat
    return palette[hexcode]

dark = '15151A'
wet = ['365653','4F8A7B']
bone = 'C9B48A'
gold = 'E0A84A'
iron = '34373C'
wood = '714431'
stones = ['393E43 2A2F36 46494A 33383D 583B34 674135',
          '59595A 47494B 505358 61605C',
          '514842 63584B 756856 494340']
floors = ['292D32 332A29 373132 252930','35363A 303237 282B30','383430 403B35 332F2C']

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
    prism(x,y,z,.18,.14,.17,bone,n=8,tilt=-pi/2)
    prism(x,y+.016,z-.079,.105,.097,.06,'AD936C')
    for dx in (-.041,.041):
        prism(x+dx,y+.077,z,.054,.055,.012,dark,n=6,tilt=-pi/2)
    prism(x,y+.078,z-.044,.031,.026,.01,dark,n=3,tilt=-pi/2)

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

def build(path,k,r,feature=None):
    global vertices,faces,colors,turn
    vertices,faces,colors,turn = [],[],[],0
    rng = Random(780+k*10+r)
    floor = 'floor_' in path
    h = .1 if floor else 1.5
    if floor:
        prism(0,0,.047,1,1,.094,dark)
    else:
        prism(0,-.08 if feature else 0,.73,.84 if k==2 else .934,.774 if feature else (.84 if k==2 else .934),1.46,dark)
        rows = [6,4,5,7][k]
        for side in range(4):
            turn = side*pi/2
            for j in range(rows):
                count = 2+(j+r+side)%2
                step = 1.46/rows
                niche = k==2 and j == 1+(side+r)%2*2
                if feature and side==0 and (j in (2,3) or feature==door):
                    continue
                for i in range(count):
                    if niche and i==0:
                        skull(-.45+.45/count,.414,step*(j+.5))
                        continue
                    depth = rng.uniform(.07,.085)
                    prism(-.45+.9*(i+.5)/count,.415+depth/2,step*(j+.5),
                          .9/count-.007,depth,step-.009,rng.choice(stones[k].split()),.024 if k==1 and j%2 else 0)
                prism(.463,.459,step*(j+.5),.074,.082,step-.008,rng.choice(stones[k].split()),.0)
                if k==3 and j in (2,3,4):
                    vein(j,r,step)
                if k==0 and j==5:
                    for dx in range(3):
                        length = rng.uniform(.11,.38)
                        prism(.19+dx*.036,.4995,1.22-length/2,.031,.001,length,'365653')
        turn = 0
        if feature:
            prism(0,.43,1.335,.91,.13,.25,'505358',.02)
            feature()
    rows = [4,2,3,3][k]
    for j in range(rows):
        count = rows if k!=0 else 2+(j+r)%2
        for i in range(count):
            c = rng.choice((floors if floor else stones)[k].split())
            prism(-.5+(i+.5)/count,-.5+(j+.5)/rows,h-(.0002 if k!=1 else 0)-(.004 if floor else .025),
                  1/count-(.008 if floor else 0),1/rows-(.008 if floor else 0),.008 if floor else .05,c,0 if floor else .028 if k==1 else 0)
    if k==3:
        for i in range(3):
            prism(-.19+i*.17,.17-i*.077+r*.064,h-.0001,.212,.025,.0002,
                  '34534C' if floor else wet[1],a=(-.72,.03,-.69)[i])
    if k==0:
        for i in range(3):
            prism(.17-r*.16+i*.046,.12-i*.045,h-.0001,.36-i*.082,.046,.0002,
                  wet[i==1] if not floor else '263D3B',n=6)
    if k==2:
        for i in range(2+r):
            prism(-.32+i*.18,.12-i*.059,h-.0001,.14,.045,.0002,
                  '67594A' if floor else bone,n=6,a=(-1)**i*.65)
    mesh = bpy.data.meshes.new(path)
    mesh.from_pydata(vertices,[],faces)
    mats = list(dict.fromkeys(colors))
    for c in mats:
        mesh.materials.append(material(c))
    for poly,c in zip(mesh.polygons,colors):
        poly.material_index = mats.index(c)
    obj = bpy.data.objects.new(path,mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    file = OUT/(path+'.glb')
    file.parent.mkdir(exist_ok=True,parents=True)
    bpy.ops.export_scene.gltf(filepath=str(file),use_selection=True,export_yup=True,export_format='GLB')
    data = file.read_bytes()
    g = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    acc = g['accessors']
    parts = g['meshes'][0]['primitives']
    tris = sum(acc[p['indices']]['count']//3 for p in parts)
    print('Checked',path,tris,flush=True)
    assert tris < (200 if floor else 1800)
    for key,fn,target in [('min',min,(-.5,0,-.5)),('max',max,(.5,h,.5))]:
        for i,value in enumerate(target):
            actual = fn(acc[p['attributes']['POSITION']][key][i] for p in parts)
            assert abs(actual-value)<.000001,(path,i,actual)
    models.append((obj,h))

def band(k,name):
    for i,label in enumerate(('rock_a','rock_b','rock_c','floor_a','floor_b')):
        build(f'bands/{name}/{label}',k,i%3)

def preview(cols):
    scene.world = bpy.data.worlds.new('Studio')
    scene.world.color = (.019,.022,.029)
    view = Vector((-.65,1,.94)).normalized()
    bpy.ops.object.camera_add(location=view*22)
    cam = scene.camera = bpy.context.object
    cam.rotation_euler = (-view).to_track_quat('-Z','Y').to_euler()
    basis = cam.rotation_euler.to_matrix()
    rows = 5
    for i,(obj,h) in enumerate(models):
        col = i%5-2 if i<20 else i-22.5
        obj.location = basis @ Vector((col*1.72,(2-min(i//5,4))*2.24,0))-Vector((0,0,h/2))
    for pos,power,col in [((-4,6,8),1400,(1,.88,.73)),((6,3,5),850,(.76,.86,1)),((0,-5,6),1100,(1,.92,.8))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        light = bpy.context.object
        light.rotation_euler = (-light.location).to_track_quat('-Z','Y').to_euler()
        light.data.energy,light.data.size,light.data.color = power,6,col
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(cols*1.72,rows*2.24)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = cols*258,rows*336
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(OUT/'bands/model-preview.png')
    bpy.ops.render.render(write_still=True)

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

def vein(j,r,step):
    angle = (.57,-.24,.46)[j-2]*(-1)**r
    prism((-.04,0,.024)[j-2]*(-1)**r,.499,step*(j+.5),.032,.002,
          step/cos(angle),wet[(j+r)%2],lean=angle)

band(0,'drains')
band(1,'merchants_vaults')
band(2,'ossuary')
build('finds/guild_cache',1,0,cache)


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
        prism((i-2)*.144,.444,.734,.28,.28-i*.036,.106,'554332',n=7,tilt=-pi/2)

stones.append('17171D 25252B 303138 1A1A1F 393A40')
floors.append('18181D 222227 1D1E23')
band(3,'delver_galleries')
models.insert(20,models.pop(15))
for i,feature in enumerate((tube,fragment,door,pile,crate)):
    name = ('blueprint_tube','map_fragment','ready_made_vault_door','bone_pile','silt_buried_crate')[i]
    build('finds/'+name,1,i,feature)
preview(6)

# Built-in image generation prompt for the accompanying markers
# Transparent landscape 3:2 sprite sheet for original fantasy catacomb game.
# Exactly 3 columns by 2 rows equal square cells, centered isolated sticker icons, generous transparent gutters, no text, no grid lines.
# Bold graphic woodcut silhouettes, thick soot black outlines, flat limited verdigris teal #4F8A7B and candle gold #E0A84A with small brick red danger accents.
# Clear at 64px.
# Top row left to right: water drop over damp puddle, gas jet hissing diagonally from stone fissure, broken slab with zigzag cracks.
# Bottom row: rising waves with red upward arrow, loose ceiling rubble falling from overhead slab, toxic teal cloud with skull face.
# No frames, no gradients.
