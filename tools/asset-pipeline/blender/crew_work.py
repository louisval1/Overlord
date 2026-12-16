"""Blender 5.3 background script. Pass -- 1 or -- 2 to rebuild a single batch."""
import json
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crew_units as c

FIRST = 'eat rest_bunk gamble drink train haul repair reset_trap idle walk_a'.split()


def jerkin():
    c.joint = 'spine'
    c.loft([(.78,.30,.24,0,0),(.99,.43,.28,0,.019),
            (1.09,.44,.26,0,.025)], 'leather', 8)
    for s in (-1,1):
        for z, y in ((.83,.24),(.94,.27),(1.045,.28)):
            c.bar((s*.125,y-.04,z),(s*.125,y+.013,z),.027,'brass',4,.019)
        c.joint = 'arm'+('.R' if s>0 else '.L')
        c.loft([(.949,.165,.188,s*.334,.03),(1.083,.18,.20,s*.327,.03),
                (1.145,.13,.145,s*.319,.03)],'boot',6)
        for x in (.285,.39):
            c.bar((s*x,.184,1.037),(s*x,.239,1.037),.029,'brass',4)
        c.joint = 'spine'
    for v in c.verts:
        v.x *= 1.14


def adjust(turn):
    state = c.state
    if state in ('guard','hold','patrol','train') and c.guard:
        for s,side in c.SIDES:
            if state=='guard':
                turn('arm'+side,47+s*14,0,s*24)
                turn('forearm'+side,18,s*62,s*30)
                turn('hand'+side,0,0,s*4)
                turn('thigh'+side,0,-s*15)
            elif state=='hold':
                turn('thigh'+side,s*24,-s*13)
                turn('foot'+side,-s*24)
                turn('arm'+side,84 if s>0 else -25,0,s*9)
                turn('forearm'+side,10 if s>0 else 44)
                turn('hand'+side,67 if s>0 else 0)
            elif state=='patrol':
                turn('thigh'+side,s*22)
                turn('foot'+side,-s*22)
                turn('arm'+side,21-s*25,0,-s*8)
                turn('forearm'+side,38)
                turn('hand'+side,-46)
                turn('head',0,0,-36)
            else:
                turn('thigh'+side,-s*28,-s*16)
                turn('foot'+side,s*28)
                turn('arm'+side,104 if s>0 else 67,0,-s*17)
                turn('forearm'+side,23 if s>0 else 16)
                turn('hand'+side,-94 if s>0 else 0)
                turn('spine',-9,0,-22)
                turn('head',4,0,22)
    elif state == 'rest_bunk':
        turn('root',90)
        turn('head',0,0,29)
        for s,side in c.SIDES:
            turn('arm'+side,16,0,s*25)
            turn('forearm'+side,58,0,s*44)
    elif state in ('repair','reset_trap'):
        turn('spine',-36 if state=='repair' else -39)
        turn('head',-5)
        for s,side in c.SIDES:
            turn('thigh'+side,90 if s>0 else -8)
            turn('shin'+side,-90)
            turn('foot'+side,0 if s>0 else -45)
            turn('arm'+side,56 if state=='repair' and s>0 else 61,0,s*28)
            turn('forearm'+side,38 if state=='repair' and s>0 else -4,0,s*16)
            turn('hand'+side,-56 if state=='repair' else 0)
    elif state in ('eat','drink','gamble','train','haul'):
        # Upper arm pitch, elbow flexion and inward sweep.
        left,right = {
            'eat': ((47,48,32),(60,42,28)),
            'drink': ((-14,38,-12),(66,67,27)),
            'gamble': ((43,13,15),(78,-13,18)),
            'train': ((49,77,16),(101,-12,19)),
            'haul': ((-13,34,-8),(79,69,-23)),
        }[state]
        for (s,side),(a,b,z) in zip(c.SIDES,(left,right)):
            turn('arm'+side,a,0,s*z)
            turn('forearm'+side,b)
            if state in ('train','haul'):
                turn('thigh'+side,s*24,-s*11)
                turn('foot'+side,-s*24)
        if state=='gamble':
            turn('spine',-18)
            turn('head',-9)
        if state=='drink':
            turn('head',17)
        if state=='haul':
            turn('head',0,-14)
            turn('spine',0,-6)


def props():
    c.reset()
    c.joint = 'hand.R'
    x,y,z = c.rig.data.bones[c.joint].tail_local
    if c.state=='hold':
        for i in range(4):
            dx = (i-1.5)*.039
            c.bar((x+dx,y,z-.036),(x+dx*1.25,y,z+.11-abs(dx)*.59),.022,'skin',5)
    if c.state=='reset_trap':
        c.coil((x-.05,y+.055,z),.115,.026,'XZ')
        c.bar((x-.18,y+.055,z),(x+.08,y+.055,z),.023,'iron',4)
    if c.state=='eat':
        c.bar((x,y,z-.07),(x,y,z+.115),.047,'cord',6,.032)
        c.bar((x,y,z+.04),(x,y,z+.15),.098,'wood',7,.068)
    elif c.state=='drink':
        x -= .095
        c.bar((x,y,z-.09),(x,y,z+.13),.12,'wood',8,.135)
        for h in (-.067,.095):
            c.bar((x,y,z+h),(x,y,z+h+.028),.139,'brass',8)
        c.bar((x,y,z+.13),(x,y,z+.14),.109,'cord',8)
    elif c.state=='gamble':
        for dx,dy in ((-.061,.054),(.038,.09)):
            c.loft([(z+h,.059,.059,x+dx,y+dy) for h in (-.04,.04)],'cord',4)
            for d in (-.018,.018):
                c.bar((x+dx+d,y+dy+d,z+.039),(x+dx+d,y+dy+d,z+.043),.01,'shadow',5)
    elif c.state=='haul':
        c.joint = 'spine'
        def box(x,y,z,w,d,h,m):
            c.loft([(z+t*h,w*1.414,d*1.414,x,y) for t in (-1,1)],m,4)
        box(.56,.01,1.355,.246,.26,.233,'wood')
        for s in (-1,1):
            box(.56,.01,1.355+s*.201,.256,.272,.036,'sack')
            for t in (-1,1):
                box(.56+s*.219,.01+t*.24,1.355,.036,.036,.20,'sack')
            c.bar((.36,.01+s*.265,1.19),(.76,.01+s*.265,1.52),.045,'sack',4)
    if c.verts:
        c.parts.append(c.skin('Prop'))


def build(batch, states, angles):
    views = []
    for i,state in enumerate(states):
        thug = batch==2 or i>=8
        unit = 'thug' if thug else 'runner'
        name = unit+'_'+state
        c.state,c.guard,c.crown = state,thug,1.7
        c.palette.update(wool='2A2F36' if thug else '8A3B2E',
                         hood='41444A' if thug else 'A04934',
                         seam='E0A84A' if thug else 'C97949',pants='2A2F36',
                         cord='C9B48A',sack='C9B48A',wood='825037',skin='BA7950',
                         fold='24262B',teal='4F8A7B')
        c.setup()
        c.reset()
        c.body()
        if thug:
            jerkin()
        c.parts = [c.skin(unit)]
        c.pose(adjust)
        if state=='rest_bunk':
            from mathutils import Matrix
            shift = Matrix.Translation((0,.83,0))
            c.rig.data.transform(shift)
            c.parts[0].data.transform(shift)
        props()
        path = c.OUT / (name+'.glb')
        bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',
                                  export_yup=True,export_animations=False)
        raw = path.read_bytes()
        data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
        tris = sum(data['accessors'][p['indices']]['count']//3
                   for mesh in data['meshes'] for p in mesh['primitives'])
        print('CHECK',name,tris,flush=True)
        assert tris<2000 and data['skins'] and 'animations' not in data
        for ob in c.parts:
            views.append((i,angles[i],[tuple(v.co) for v in ob.data.vertices],
                          [tuple(p.vertices) for p in ob.data.polygons],
                          [list(c.palette.values())[p.material_index] for p in ob.data.polygons]))
    c.preview(views,f'crew-work-{batch}.png',True)


SECOND = 'walk_b strike guard hold patrol downed bind carry train'.split()

if __name__ == '__main__' and sys.argv[-1]!='2':
    build(1,FIRST,[37,63,39,46,48, -36,-57,74,34,42])
if __name__ == '__main__' and sys.argv[-1]!='1':
    build(2,SECOND,[42,52,25,33,-42,61,53,-36,-42])
