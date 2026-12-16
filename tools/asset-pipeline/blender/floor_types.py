"""Blender 5.3 -b --factory-startup -P floor_types.py"""
import sys
from math import cos, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

out = b.ROOT / "assets/models/floors"
scene = b.scene


def palette(name, rgb, shades=(1,), rough=.75):
    result = []
    for shade in shades:
        mat = b.material(name, rgb, shade=shade)
        mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = rough
        result.append(mat)
    return result


# AR-049 underground_variants.py (971cae5), flat materials and seep bank.
soil = palette("Loam", "211F20", (.69,.88,1,1.09,1.22,1.48), .93)
slate = palette("Shale", "2A2F36", (.56,.85,1.15,1.52,1.93), .48)
water = palette("Seep", "4F8A7B", (.087,.12,.19,.37), .38)
stones = palette("Flagstone", "1A1A1F", (1.42,1.22,1.55,1.31), .48)
joint = b.material("Mortar","101015")
earth = palette("Clay","2B241E",(.79,.94,1,1.13,1.32),.93)
straw = b.material("Chaff","5A4A36")
oak = palette("Barge oak","2E2620",(.56,.82,1,1.23,1.56,2))
iron = b.material("Nail","5C5C63")
brick = palette("Fired clay","6E3329",(.42,.63,.81,.93,1,1.23,1.55))
glaze = palette("Glaze","796C53",(.74,.91,1,1.19),.51)
gold = b.material("Gold fleck","E0A84A")
ivory = b.material("Lime inclusions","4E4F4E")
outline = [(-.5,-.5),(0,-.5),(.5,-.5),(.5,0),(.5,.5),(0,.5),(-.5,.5),(-.5,0)]


def ring(points,z):
    start = len(b.verts)
    b.verts.extend(Vector((x,y,z)) for x,y in points)
    return list(range(start,len(b.verts)))


def face(points,mat,z=.098):
    b.face(ring(points,z),mat)


def bridge(a,c,mat):
    for i in range(len(a)):
        b.face([a[i-1],a[i],c[i],c[i-1]],mat)


def bed(mat):
    inner = ring([(x*.992,y*.992) for x,y in outline],.096)
    bridge(edge,inner,mat)
    b.face(inner,mat)


def oval(x,y,w,h,n=6,jitter=.2,angle=0):
    points = []
    for i in range(n):
        r = rng.uniform(1-jitter,1+jitter)
        u,v = w*r*cos(tau*i/n),h*r*sin(tau*i/n)
        points.append((x+u*cos(angle)-v*sin(angle),y+v*cos(angle)+u*sin(angle)))
    return points


def crack(x,y,scale=1):
    for path in [[(0,0),(.09,.08),(.064,.13),(.19,.21),(.197,.28)],
                 [(.064,.13),(.01,.16),(-.009,.22)]]:
        for (u,v),(s,t) in zip(path,path[1:]):
            a,c = x+scale*u,y+scale*v
            d,e = x+scale*s,y+scale*t
            face([(a-.009*scale,c),(a+.009*scale,c),(d+.003*scale,e),(d-.003*scale,e)],joint,.1)


def flagstone(k):
    # AR-025 dug outline and inset profiles, reserving 1 mm for wear.
    for i in range(4):
        def orient(points,z):
            for _ in range(i):
                points = [(-y,x) for x,y in points]
            return ring(points,z)
        outer = orient([(-.5,-.5),(0,-.5),(0,0),(-.5,0)],.1)
        inset = orient([(-.488,-.49),(-.009,-.486),(-.007,-.008),(-.49,-.006)],.096)
        bridge(outer,inset,joint)
        top = orient([(-.46+i*.006,-.478),(-.021,-.463),(-.016-i*.007,-.019),
                      (-.473,-.022-i*.005)],.099 if k else .1)
        bridge(inset,top,b.black)
        b.face(top,stones[(i+k)%4])
        if k:
            for j in range(3):
                x,y = rng.uniform(.08,.4),rng.uniform(.08,.4)
                b.face(orient(oval(x,y,.036,.013,3),.0996),rng.choice([slate[0],joint]))
            b.face(orient([(.02,.02),(.06+.025*k,.024),(.031,.072)],.1),joint)
    if k==2:
        crack(-.36,-.46)


def dirt(k):
    # Faceted tread depression, with loam fragments on each bank.
    inner = ring(oval(0,0,.33,.32,8,.18,-tau*3/8),.097-k*.002)
    for i in range(8):
        for tri in [(edge[i-1],edge[i],inner[i]),(edge[i-1],inner[i],inner[i-1])]:
            b.face(tri,rng.choice(earth[1:4]))
            a,c,d = [b.verts[j] for j in tri]
            for _ in range(2):
                p = a.lerp(c,rng.uniform(.2,.8)).lerp(d,rng.uniform(.25,.7))
                indices = []
                for q in (a,c,d):
                    indices.append(len(b.verts))
                    b.verts.append(p.lerp(q,.09)+Vector((0,0,.0003)))
                b.face(indices,rng.choice(soil))
    z = .097-k*.002
    b.face(inner,earth[2])
    for i in range(10+5*k):
        x,y = rng.uniform(-.15,.15),rng.uniform(-.14,.14)
        face(oval(x,y,rng.uniform(.014,.046),.009,4,.3,rng.random()*tau),
             straw if k and i%4==0 else rng.choice(soil),z+.0004+i*.00004)
    if k==2:
        crack(-.08,-.11,.75)


def rectangle(x,y,w,h,g):
    return [(x+g,y+g),(x+w-g,y+g),(x+w-g,y+h-g),(x+g,y+h-g)]


def plank(k):
    bed(joint)
    for i in range(5):
        y = -.5+i*.2
        face(rectangle(-.5,y,1,.2,.009),oak[(i*2+k)%3+1])
        face([(-.49,y+.01),(.49,y+.01),(.38,y+.019),(-.45,y+.025)],oak[4],.099)
        for x in (-.417,.417):
            face(oval(x,y+.105,.024,.024,6),oak[0],.099)
            face(oval(x,y+.105,.014,.014,5),iron,.1)
        for j in range(5):
            x,t = rng.uniform(-.34,.11),y+.041+j*.03
            face([(x,t),(x+.11,t-.009),(x+rng.uniform(.17,.36),t+.003)],
                 rng.choice([oak[0],oak[4]]),.099)
        if i==2 and k==2:
            face(oval(.09,y+.1,.18,.067,11,.24),oak[5],.0995)
        if k and i%2:
            for x in (-.19,-.14):
                face([(x,y+.03),(x+.11,y+.14),(x+.09,y+.145)],joint,.1)


def masonry(k):
    bed(slate[0])
    # Clip an infinite 2:1 herringbone bond to six courses.
    for i in range(-1,6):
        for j in range(-1,6):
            if (i-j)%4 not in (0,3):
                continue
            w,h = (2,1) if (i-j)%4==0 else (1,2)
            x,y = max(i,0),max(j,0)
            w,h = min(i+w,6)-x,min(j+h,6)-y
            if not w*h:
                continue
            a,c,d,e = rectangle(x/6-.5,y/6-.5,w/6,h/6,.008)
            m = rng.choice([2,3,4,5])
            if k and rng.random()<.19:
                m = k-1
            face([a,c,d,e],brick[m])
            face([a,c,(c[0]-.018,c[1]+.009),(a[0]+.009,a[1]+.009),e],brick[m+1],.099)
            if k and rng.random()<.55:
                face([d,(d[0]-.035,d[1]),(d[0],d[1]-.042)],slate[0],.1)


def wet(k):
    bed(joint)
    for j in range(3):
        y = j/3-.5
        cuts = [-.5,(-.15,.12,-.08)[j],.5]
        for x,end in zip(cuts,cuts[1:]):
            a,c,d,e = rectangle(x,y,end-x,1/3,.01)
            face([a,c,d,e],rng.choice(slate[1:3]))
            face([a,c,(c[0]-.07,c[1]+.012),(a[0]+.012,a[1]+.018),e],slate[3],.0986)
            if k:
                face(oval(x+.13,y+.19,.07,.027,7),water[2],.099)
                face(oval(x+.21,y+.14,.021,.018),water[1],.099)
    if k==2:
        pool = oval(.03,-.06,.317,.185,15,.26)
        inner = [(x*.85,y*.85) for x,y in pool]
        bridge(ring(pool,.0993),ring(inner,.0997),water[0])
        face(inner,water[1],.0997)
        for i in (2,3,7,10,11,12):
            x,y = inner[i]
            face([inner[i-1],(x,y),(x*.91,y*.91)],water[3],.1)


def chequer(k):
    bed(joint)
    for i in range(4):
        for j in range(4):
            x,y = i/4-.5,j/4-.5
            light = (i+j)%2==0
            a,c,d,e = rectangle(x,y,.25,.25,.007)
            if k==2 and (i,j)==(2,2):
                face([a,c,d,e],earth[2])
                face([a,c,(x+.14,y+.09),e],glaze[0],.099)
                face(oval(x+.16,y+.16,.037,.023,4),gold,.1)
                continue
            face([a,c,d,e],rng.choice(glaze[:3] if light else stones))
            face([a,c,(x+.22,y+.017),(x+.018,y+.017),e],glaze[3] if light else slate[1],.099)
            if k and rng.random()<.3:
                face([d,(d[0]-.041,d[1]),(d[0],d[1]-.052)],joint,.1)
    if k:
        crack(-.43,-.49,.74)


def cobble(k):
    bed(joint)
    for i in range(4):
        for j in range(4):
            x,y = i/4-.375,j/4-.375
            r = rng.uniform(.035,.083)
            points = [(x+u,y+v) for u,v in [(-.115+r,-.115),(.075,-.114),(.114,-.062),
                      (.11,.115-r),(.059,.113),(-.073,.114),(-.114,.067),(-.114,-.053)]]
            face(points,rng.choice(slate[1:3]))
            if (i+j)%2:
                face([points[0],points[1],(x-.04,y-.088)],slate[3],.099)
            if k==2 and (i,j)==(2,1):
                # Broken mandible and four teeth.
                face([(x+u,y+v) for u,v in [(-.09,.045),(-.04,-.068),(.05,-.079),
                     (.091,.035),(.043,-.026),(-.027,-.024)]],ivory,.099)
                for t in range(4):
                    face(oval(x-.038+t*.026,y-.041,.012,.016,4),glaze[1],.1)
                continue
            for n in range(1+min(k,1)):
                face(oval(x+rng.uniform(-.062,.062),y+rng.uniform(-.06,.06),
                          .031,.017,3,.4,rng.random()*tau),ivory,.0993+n*.0003)


groups = []
for name,build in zip(("dug_flagstone","packed_earth","barge_plank","herringbone_brick",
                       "wet_slate","chequer_tile","bone_cobble",""),
                      (flagstone,dirt,plank,masonry,wet,chequer,cobble,None)):
    b.OUT = out/name
    b.OUT.mkdir(parents=True,exist_ok=True)
    variants = []
    for k in range(3 if build else 1):
        rng = Random(507+k)
        if build:
            base,edge = ring(outline,0),ring(outline,.1)
            b.face(base[::-1],b.black)
            bridge(base,edge,b.black)
            build(k)
        else:
            ghost = b.material("Foundation","FFFFFF")
            ghost.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .32
            ghost.use_backface_culling = True
            b.box(0,0,.05,1,1,.1,ghost)
        label = "floor_tile_"+"abc"[k] if build else "floor_ghost"
        obj = b.export(label,(0,0,0))
        obj.hide_render = True
        variants.append(obj)
        assert len(obj.data.loop_triangles)<200
        assert all(abs(a-c)<1e-6 for a,c in zip(obj.dimensions,(1,1,.1)))
    groups.append((b.OUT,variants))


def aim(obj):
    obj.rotation_euler = (Vector((0,0,.05))-obj.location).to_track_quat('-Z','Y').to_euler()


scene.world = bpy.data.worlds.new("Crypt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.037,.033,.043,1)
for pos,power,size,color in [((-3,2,6),470,4,(1,.79,.62)),((1,4,4),240,4,(.78,.82,1)),
                             ((-1,-3,5),440,3,(.74,.83,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy,lamp.data.size,lamp.data.color = power,size,color
    aim(lamp)
bpy.ops.object.camera_add(location=(5,-5,5.05))
scene.camera = bpy.context.object
aim(scene.camera)
scene.camera.data.type = 'ORTHO'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 6
scene.cycles.use_denoising = True
scene.render.resolution_percentage = 100


def render(folder,width,height,scale):
    scene.camera.data.ortho_scale = scale
    scene.render.resolution_x,scene.render.resolution_y = width,height
    scene.render.filepath = str(folder/"model-preview.png")
    bpy.ops.render.render(write_still=True)


samples = []
for index,(folder,variants) in enumerate(groups):
    patch = []
    for i,k in enumerate([0,1,0,1,2,0,0,1,0] if index<7 else [0]):
        tile = variants[k].copy()
        scene.collection.objects.link(tile)
        tile.hide_render = False
        tile.location = (i%3-1,i//3-1,0) if index<7 else (0,0,0)
        if index not in (2,3,5):
            tile.rotation_euler.z = (i*3%4)*tau/4
        patch.append(tile)
    if index<7:
        render(folder,900,560,4.6)
    for tile in patch:
        tile.hide_render = True
    samples.append(patch)

# Keep both rows level so the rear samples cannot cast shadows on the front.
for index,patch in enumerate(samples):
    for tile in patch:
        across = (index%4-1.5)*4.65 / 2**.5
        back = (.5-index//4)*2.94 / (-2**.5*cos(scene.camera.rotation_euler.x))
        tile.location += Vector((across+back,across-back,0))
        tile.hide_render = False
for lamp in [o for o in scene.objects if o.type=='LIGHT']:
    lamp.location *= 5
    lamp.data.size *= 5
    lamp.data.energy *= 25
scene.camera.location *= 4
render(out,2400,800,18.8)
