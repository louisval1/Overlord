"""Blender 5.3 -b --factory-startup -P crew_social.py -- batch1 (then batch2)."""
import json
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
from math import radians

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crew_moods
import crew_units as c

# Torso pitch, head pitch, left and right (shoulder pitch, inward yaw, flex).
POSES = {
    'eat': (-5,-10,(49,21,27),(73,26,16)),
    'drink': (7,9,(-15,-12,24),(90,29,14)),
    'read': (-3,-10,(46,15,23),(46,15,23)),
    'sleep': (0,0,(4,-13,8),(8,8,10)),
    'gamble': (-15,-9,(38,16,36),(85,-7,7)),
    'mend': (-9,-14,(58,25,20),(85,-16,14)),
    'chat_a': (-6,6,(32,12,14),(66,-32,41)),
    'chat_b': (5,-10,(65,39,38),(40,29,15)),
    'sharpen': (-8,-13,(62,12,19),(77,17,15)),
    'held': (-17,-21,(47,34,2),(47,34,2)),
    'interrogated': (-21,29,(-41,-4,-12),(-41,-4,-12)),
}


def gesture(turn, name, flair):
    lean, nod, left, right = POSES[name]
    asleep = name == 'sleep'
    turn('root',90 if asleep else 0)
    turn('spine',lean,0,{'chat_a':-17,'chat_b':12,'gamble':-15}.get(name,0))
    turn('head',nod,flair,{'sleep':26,'chat_a':-18,'chat_b':20,
                           'interrogated':-19}.get(name,0))
    for s, side in c.SIDES:
        pitch, yaw, bend = right if s>0 else left
        turn('arm'+side,pitch,0,s*yaw)
        turn('forearm'+side,bend)
        turn('hand'+side)
        thigh, knee, spread = 0,0,9
        if asleep:
            spread = 3
        elif name == 'interrogated':
            thigh,knee,spread = -7,-84,8
        elif name == 'gamble':
            thigh,knee,spread = 41,-75,20
        elif name.startswith('chat'):
            thigh = s*12
        elif name == 'held':
            spread = 2
        turn('thigh'+side,thigh,-s*spread)
        turn('shin'+side,knee)
        turn('foot'+side,-52 if name=='interrogated' else -thigh-knee)


def props(name):
    def palm(side):
        ids = c.groups['hand.'+side][:12]
        return sum((c.verts[i] for i in ids),Vector())/len(ids)

    l,r = palm('L'), palm('R')
    x,y,z = Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
    bar = c.bar
    c.joint = 'hand.R'
    if name == 'eat':
        bar(r-.02*z,r+.12*z,.058,'sack',6,.084)
        bar(r+.11*z,r+.16*z,.085,'brass',6,.045)
        c.joint = 'hand.L'
        bar(l+.02*z,l+.13*z,.086,'wood',8,.169)
        bar(l+.125*z,l+.138*z,.145,'brick',8)
    elif name == 'drink':
        axis = .85*z-.52*y
        p = r-.094*x+.04*y
        bar(p-.13*axis,p+.13*axis,.107,'wood',8,.119)
        for t in (-.11,.1):
            bar(p+t*axis,p+(t+.028)*axis,.124,'brass',8)
        bar(p+.13*axis,p+.133*axis,.097,'shadow',8)
    elif name == 'read':
        mid = (l+r)/2+.035*z
        for s,side in c.SIDES:
            c.joint = 'hand'+side
            mat = Matrix.Translation(mid) @ Matrix.Rotation(radians(43),4,'X') @ Matrix.Rotation(radians(-s*18),4,'Y')
            w = (r.x-l.x)/4+.041
            for h,d,k,tint in [(-.035,-.01,1,'brick'),(-.01,.034,.91,'cord')]:
                c.loft([(v,w*k*1.414,.17*k*1.414,s*w,0) for v in (h,d)],tint,4,mat)
        bar(mid-.11*(y+z),mid+.11*(y+z),.022,'brass',4)
    elif name == 'gamble':
        for i in (-1,1):
            p = r+.12*y+i*.058*x
            c.loft([(p.z+h,.061,.061,p.x,p.y) for h in (-.043,.043)],'cord',4)
            for j in range(1 if i<0 else 2):
                a = p+.043*z+(j-.5)*.033*x if i>0 else p+.043*z
                bar(a,a+.005*z,.012,'shadow',4)
        c.joint = 'hand.L'
        bar(l+.036*z,l+.109*z,.072,'brass',7)
    elif name == 'mend':
        c.joint = 'hand.L'
        c.loft([(l.z+h,w,.047,l.x,l.y+.054) for h,w in
                [(-.32,.18),(-.15,.13),(.063,.092)]],'teal',5)
        bar(l+.06*y,r+.07*z,.009,'cord',4)
        c.joint = 'hand.R'
        bar(r-.05*z,r+.145*z,.013,'edge',4)
    elif name == 'sharpen':
        c.joint = 'hand.L'
        p = l+.055*y
        bar(p-.14*x,p+.1*x,.043,'wood')
        bar(p+.09*x,p+.12*x,.098,'brass',5)
        bar(p+.115*x,p+.65*x,.075,'edge',4,.009)
        c.joint = 'hand.R'
        bar(r-.08*y,r+.115*y,.067,'iron',4)
    elif name == 'held':
        for p,side in [(l,'.L'),(r,'.R')]:
            c.joint = 'hand'+side
            bar(p-.098*y+.046*z,p-.047*y+.021*z,.105,'iron',7)
        bar(l-.064*y,r-.064*y,.022,'iron',5)


def model(role,name):
    crew_moods.outfit(role)
    if name == 'sleep':
        for i,t in enumerate(c.colors):
            if t=='eyes':
                c.colors[i]='shadow'
    ob = c.skin(role)
    c.parts = [ob]
    flair = dict(runner=5,thug=-4,tinker=-6,cutpurse=9,fixer=0)[role]
    c.pose(lambda turn: gesture(turn,name,flair))
    c.verts = [v.co.copy() for v in ob.data.vertices]
    bpy.data.objects.remove(ob,do_unlink=True)
    if name == 'sleep':
        ys = [v.y for v in c.verts]
        shift = Matrix.Translation((0,-(min(ys)+max(ys))/2,0))
        c.rig.data.transform(shift)
        c.verts = [shift@v for v in c.verts]
    props(name)
    c.skin(role)
    path = c.OUT / f'{role}_{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',
                              export_yup=True,export_animations=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3
               for mesh in data['meshes'] for p in mesh['primitives'])
    print('CHECK',path.name,tris,flush=True)
    assert tris < 2000 and len(data['skins'][0]['joints'])==17 and 'animations' not in data
    assert abs(min(v.z for v in c.verts)) < .001
    return c.verts,c.faces,c.colors


def sheet(role,views):
    c.setup()
    scene = c.scene
    bpy.ops.object.camera_add(location=(0,8,6))
    camera = scene.camera = bpy.context.object
    camera.rotation_euler = Vector((0,-8,-5.2)).to_track_quat('-Z','Y').to_euler()
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 9.6
    for i,(name,(verts,faces,colors)) in enumerate(views.items()):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts,[],faces)
        obj = bpy.data.objects.new(name,mesh)
        scene.collection.objects.link(obj)
        for key in c.palette:
            mesh.materials.append(bpy.data.materials[key])
        for poly,key in zip(mesh.polygons,colors):
            poly.material_index = list(c.palette).index(key)
        obj.location = ((1.5-i%4)*2.34,(i//4-1)*4.36-(.72 if name=='sleep' else 0),0)
        obj.rotation_euler.z = radians([42,44,-36,65,48,-32,76,-65,37,40,-43][i])
    for i,name in enumerate([*views,role]):
        bpy.ops.object.text_add()
        label = bpy.context.object
        label.parent = camera
        label.location = ((i%4-1.5)*2.34,(1-i//4)*2.38-1.01 if i<11 else -2.38,-2)
        label.data.body = name.upper().replace('_',' ')
        label.data.align_x = label.data.align_y = 'CENTER'
        label.data.size = .155 if i<11 else .31
        mat = bpy.data.materials.new('Ink')
        mat.use_nodes = True
        nodes = mat.node_tree
        ink = nodes.nodes.new('ShaderNodeEmission')
        ink.inputs[0].default_value = (1,.58,.14,1) if i==11 else (.84,.7,.49,1)
        nodes.links.new(ink.outputs[0],nodes.nodes['Material Output'].inputs[0])
        label.data.materials.append(mat)
        label.visible_shadow = False
    bpy.ops.mesh.primitive_plane_add(size=200)
    bpy.context.object.data.materials.append(bpy.data.materials['shadow'])
    scene.world = bpy.data.worlds.new('Vault')
    scene.world.color = (.24,.22,.23)
    for pos,power,tint in [((-3,5,6),1250,(1,.78,.56)),((4,3,5),850,(.82,.89,1)),
                           ((0,-5,5),1350,(1,.86,.64))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp = bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color = power,8,tint
        lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 1920,1440
    scene.render.filepath = str(c.OUT / f'{role}_social.png')
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    for role in {'batch1': ('runner','thug','tinker'),
                 'batch2': ('cutpurse','fixer')}[sys.argv[-1]]:
        sheet(role,{name:model(role,name) for name in POSES})
