"""Blender 5.3 -b --factory-startup -P crew_moods.py -- batch1 (then batch2)."""
import json
import struct
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crew_units as c
import crew_work
import specialists

MOODS = 'cheer scared sit pray argue sad dance'.split()
BASE = c.palette.copy()


def outfit(role):
    c.guard = role == 'thug'
    c.state = 'guard' if c.guard else 'idle'  # stow the Thug's cudgel
    c.crown = 1.7
    c.palette = BASE.copy()
    c.palette.update(wool='2A2F36', pants='24252A', hood='424950', skin='BA7950',
                     brick='8A3B2E', fold='24262B', wood='825037', cord='C9B48A')
    if role in specialists.costumes:
        accent = dict(tinker='4F8A7B', cutpurse='E0A84A', fixer='8A3B2E')[role]
        c.palette.update(gold='E0A84A', glass='204842', sack='986133',
                         brass='BD8C52', paper='E6CC99', seam=accent, teal=accent)
    else:
        c.palette.update(pants='2A2F36', sack='C9B48A', seam='E0A84A', hood='41444A')
        if not c.guard:
            c.palette.update(wool='8A3B2E', hood='A04934', seam='C97949')
    c.setup()
    c.reset()
    c.body()
    if c.guard:
        crew_work.jerkin()
    elif role in specialists.costumes:
        specialists.costumes[role]()


def gesture(turn, mood, flair):
    # Pitch, side bend and twist. Cassian plays to the crowd, Hilde stays compact.
    tilt = dict(cheer=(8,0,0), scared=(-33,5,-9), sit=(7,0,0),
                pray=(-18,0,0), argue=(-15,0,-14), sad=(-28,6,0),
                dance=(5,14+flair,19))[mood]
    turn('spine', *tilt)
    turn('head', dict(cheer=10, scared=19, sit=-11, pray=-22, argue=16,
                      sad=-24, dance=3)[mood], -flair, 14 if mood=='sit' else 0)
    for s, side in c.SIDES:
        thigh, knee, spread = 0, 0, 9
        # Upper arm pitch, outward swing, inward yaw, elbow flexion.
        if mood == 'cheer':
            arm = (151+s*flair, -34+flair, -12, 10)
            spread = 14
        elif mood == 'scared':
            thigh, knee, spread = 58, -96, 15
            arm = (98+s*7, 0, -10, 47)
        elif mood == 'sit':
            thigh, knee, spread = (119,-58,21) if s>0 else (91,-9,14)
            arm = (42,6,8,16) if s>0 else (-39,11,0,6)
        elif mood == 'pray':
            thigh, knee, spread = -12,-84,5
            arm = (56,0,36,32)
        elif mood == 'argue':
            thigh = s*13
            arm = (103+flair,0,-16,-17) if s>0 else (-32,25,0,73)
        elif mood == 'sad':
            arm = (24+s*4,0,10,-14)
            spread = 2
        else:
            thigh, knee, spread = (70+flair,-47,24) if s<0 else (6,-12,9)
            arm = (132,-48,-29,16) if s>0 else (37,53,-29,27)
        pitch, out, yaw, elbow = arm
        turn('arm'+side,pitch,-s*out,s*yaw)
        turn('forearm'+side,elbow)
        turn('hand'+side)
        turn('thigh'+side,thigh,-s*spread)
        turn('shin'+side,knee)
        turn('foot'+side,-48 if mood=='pray' else 0 if mood=='sit' else -thigh-knee)


def build(role):
    views = []
    flair = dict(runner=6, thug=-4, tinker=-7, cutpurse=10, fixer=0)[role]
    for i, mood in enumerate(MOODS):
        outfit(role)
        if mood == 'argue':
            c.joint = 'hand.R'
            c.bar((.32,.185,.55),(.32,.225,.39),.034,'skin',5,.026)
            c.joint = 'head'
            c.bar((0,.416,1.24),(0,.427,1.24),.043,'brick',6)
        c.parts = [c.skin(role)]
        c.pose(lambda turn: gesture(turn,mood,flair))
        path = c.OUT / f'{role}_{mood}.glb'
        bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',
                                  export_yup=True,export_animations=False)
        raw = path.read_bytes()
        data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
        tris = sum(data['accessors'][p['indices']]['count']//3
                   for mesh in data['meshes'] for p in mesh['primitives'])
        mesh = c.parts[0].data
        points = [tuple(v.co) for v in mesh.vertices]
        print('CHECK',path.name,tris,flush=True)
        assert tris < 1600 and data['skins'] and 'animations' not in data
        assert abs(min(p[2] for p in points)) < .001
        views.append((i,[25,38,-39,54,-47,42,-29][i],points,
                      [tuple(p.vertices) for p in mesh.polygons],
                      [list(c.palette.values())[p.material_index] for p in mesh.polygons]))
    for i,(index,angle) in enumerate([(1,-70),(3,-78),(6,144)],7):
        views.append((i,angle,*views[index][2:]))
    c.preview(views,role+'_moods.png',True)


if __name__ == '__main__':
    for role in {'batch1': ('runner','thug','tinker'),
                 'batch2': ('cutpurse','fixer')}[sys.argv[-1]]:
        build(role)
