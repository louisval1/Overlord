"""AR-088. Blender 5.3 -b --factory-startup -P damage.py -- walls (or doors)."""
import sys
from pathlib import Path
from math import sin, cos
import bpy
import bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

group = sys.argv[-1]
base = b.ROOT / "assets/models" / group
out = base / "damage"
out.mkdir(exist_ok=True)
coal = b.material("Fracture", "100E10")
raw = b.material("Fresh oak", "C58A50")
steel = b.material("Planished iron", "89847B")
bronze = b.material("Rivet", "D69F53")
patch = b.material("Mending strap", "487D70")
scene = b.scene


def mesh_object(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(b.verts, [], b.faces)
    mats = list(dict.fromkeys(b.colors))
    for m in mats:
        mesh.materials.append(m)
    for p,m in zip(mesh.polygons,b.colors):
        p.material_index = mats.index(m)
    b.verts.clear()
    b.faces.clear()
    b.colors.clear()
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    return obj


def breach(obj,z,w,h,wood):
    # Serrated through-cut across every layer, including the backing.
    profile = [(-.95,-.32),(-.55,-.54),(-.32,-1),(.06,-.65),(.54,-.85),
               (.95,-.27),(.7,.02),(1,.46),(.43,.58),(.19,1),
               (-.15,.72),(-.67,.9),(-.58,.48),(-1,.25)]
    if wood:
        profile = [(-1,-.64),(-.71,-.27),(-.54,-1),(-.25,-.8),(-.1,-.39),
                   (.17,-.94),(.6,-.7),(.73,-.34),(1,-.62),(.87,.78),
                   (.56,.36),(.41,1),(.06,.59),(-.42,.88),(-.64,.32),(-.9,.74)]
    b.relief([(x*w,z+y*h) for x,y in profile],0,1,raw if wood else steel)
    cutter = mesh_object("Opening")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.dissolve_limit(bm,angle_limit=.0001,verts=list(bm.verts),
                             edges=list(bm.edges),delimit={'MATERIAL'})
    bm.to_mesh(obj.data)
    bm.free()
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.mesh.separate(type='LOOSE')
    bpy.ops.object.mode_set(mode='OBJECT')
    for part in list(bpy.context.selected_objects):
        if group=='doors' and row and max(abs(t) for t in bounds(part)[:2]) > .399:
            continue
        if bounds(part)[4] < z+h and bounds(part)[5] > z-h:
            cut(part,cutter)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()
    bpy.data.objects.remove(cutter,do_unlink=True)


def cut(obj,cutter):
    mod = obj.modifiers.new("Break","BOOLEAN")
    mod.operation = 'DIFFERENCE'
    mod.solver = 'EXACT'
    mod.use_self = False
    mod.object = cutter
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def split(x,y,z,size,edge):
    paths = [[(-.2,.79),(.046,.33),(-.092,.24),(.08,-.03),(-.14,-.36),(-.05,-.4),(-.23,-.75)],
             [(.08,-.03),(.24,.13),(.26,.06),(.42,.21)],
             [(-.14,-.36),(-.32,-.28),(-.43,-.42)]]
    for j,path in enumerate(paths):
        for i,(a,c) in enumerate(zip(path,path[1:])):
            dx,dz = c[0]-a[0],c[1]-a[1]
            n = Vector((-dz,dx)).normalized()*size*(.036 if not j else .019)
            for k,mat in [(1.55,edge),(1,coal)]:
                pts = []
                for p,t in [(a,-1),(c,-1),(c,1),(a,1)]:
                    taper = .04 if p==path[-1] or (not j and p==path[0]) else 1
                    pts.append((x+p[0]*size+t*n.x*k*taper,z+p[1]*size+t*n.y*k*taper))
                start = len(b.verts)
                b.verts.extend(Vector((u,y+(.001 if k>1 else .002)*(1 if y>0 else -1),v)) for u,v in pts)
                indices = list(range(start,start+4))
                b.face(indices if y<0 else indices[::-1],mat)


def mend(y,z,w,wood):
    for i,angle in enumerate((-.24,.13)):
        h = z+(i-.5)*.285
        rot = Matrix.Rotation(angle,3,'Y')
        b.box(0,y,h,w,.012,.178,raw if wood else patch,.005,rot)
        for sign in (-1,1):
            x = sign*(w/2-.074)
            b.disc(x*cos(angle),y,h-x*sin(angle),.038,.02,b.black,8)
            b.disc(x*cos(angle),y,h-x*sin(angle),.023,.024,bronze,6)


def bounds(obj):
    return tuple(round(f(v.co[i] for v in obj.data.vertices),5)
                 for i in range(3) for f in (min,max))


def build(source,name,col,row,decorate):
    bpy.ops.import_scene.gltf(filepath=str(base/(source+'.glb')))
    obj, = bpy.context.selected_objects
    before = bounds(obj)
    decorate(obj)
    detail = mesh_object("Detail")
    bpy.ops.object.select_all(action='DESELECT')
    for item in (obj,detail):
        item.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    obj.name = name
    tris = sum(len(p.vertices)-2 for p in obj.data.polygons)
    print("RESULT",name,tris,before,bounds(obj),flush=True)
    assert tris < 2000 and bounds(obj)==before
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,
                              export_yup=True,export_format='GLB',export_texcoords=False)
    obj.location = ((1-col)*1.68,row*5.6,0)
    obj.rotation_mode = 'XYZ'
    obj.rotation_euler.z = .38


def wall(obj):
    wood = tier=='timber'
    heavy = tier=='vault'
    depth = (.03,.061,.081,.136)[row]
    if tier=='brick':
        for v in obj.data.vertices:
            v.co.y *= .77 if col==2 else .94
        depth = .058
    if col==1:
        breach(obj,1.3,(.34,.37,.31,.258)[row],(.83,.78,.66,.34)[row],wood)
    for s in (-1,1):
        if col==2:
            mend(s*(.037 if wood else .048 if row==1 else .087 if row==2 else .138),
                 1.3,.69 if heavy else .81,wood)
        elif col==0:
            split(0,s*(.148 if heavy else depth),1.3,(1,.96,.82,.48)[row],raw if wood else steel)
        else:
            split(-.13,s*depth,1.3+(.84,.82,.68,.39)[row],.26,raw if wood else steel)
            split(.12,s*depth,1.3-(.84,.82,.68,.39)[row],.26,raw if wood else steel)


def preview(rows):
    scene.world = bpy.data.worlds.new("Cellar")
    scene.world.color = (.18,.16,.15)
    for i in range(rows):
        for x,y,z,p in [(3,4,5,400),(-4,2,3,220),(1,-3,4,320)]:
            bpy.ops.object.light_add(type='AREA',location=(x,i*5.6+y,z))
            lamp = bpy.context.object
            lamp.data.energy,lamp.data.size = p,4
            lamp.rotation_euler = Vector((-x,-y,1-z)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,10+(rows-1)*2.8,7.3))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((0,-10,-6)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 2.89*rows
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = 'Standard'
    scene.render.resolution_x,scene.render.resolution_y = 960,540*rows
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(out/"model-preview.png")
    bpy.ops.render.render(write_still=True)


if group=="walls":
    for row,tier in enumerate(("timber","brick","reinforced","vault")):
        source = "wall_"+tier+"_straight"
        for col,state in enumerate(("cracked","half_breached","scarred")):
            build(source,source+"_"+state,col,row,wall)
    preview(4)






def door(obj):
    heavy = row==2
    if col==1:
        breach(obj,1.1,(.33,.25,.23)[row],(.79,.7,.53)[row],not heavy)
        return
    for s in (-1,1):
        if col==2:
            mend(s*(.066,.081,.159)[row],1.54,.64,row==0)
            continue
        # Angular impact bowl, chipped lip and radiating splits.
        y = s*(.059,.064,.145)[row]
        z = 1.53
        r = (.204,.185,.163)[row]
        edge = steel if heavy else raw
        split(0,y,z,.41,edge)
        for i in range(9):
            a,c = i*6.283185/9,(i+1)*6.283185/9
            def point(t,k):
                radius = r*k*(1+.14*sin(4*t))
                return (radius*cos(t),z+radius*sin(t))
            b.relief([point(a,.65),point(a,1),point(c,1),point(c,.65)],
                     y+s*.006,.006,edge if i>=5 else b.dark)
            b.relief([(0,z),point(a,.65),point(c,.65)],y+s*.004,.002,coal)


if group=="doors":
    for row,tier in enumerate(("normal","secure","vault")):
        source = "door_closed" if not row else "door_"+tier+"_closed"
        for col,state in enumerate(("dented","splintered","scarred")):
            build(source,"door_"+tier+"_"+state,col,row,door)
    preview(3)
