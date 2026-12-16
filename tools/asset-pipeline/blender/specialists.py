"""Blender 5.3 -b --factory-startup -P specialists.py -- 1 (then -- 2)."""
import json
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crew_units as c
from crew_units import bar, loft

STATES = 'idle walk_a walk_b work carry downed bind'.split()


def tinker():
    c.joint = 'head'
    # Twin oxidised bezels, dark lenses and offset glints.
    for s in (-1, 1):
        x = .107*s
        for a,b,r,m in [(.393,.449,.113,'brass'),(.448,.465,.094,'teal'),
                        (.464,.472,.071,'glass')]:
            bar((x,a,1.334),(x,b,1.334),r,m,8)
        bar((x-.022,.471,1.36),(x-.022,.477,1.36),.024,'eyes',4)
    c.joint = 'spine'
    loft([(.49,.176,.04,0,.222),(.84,.154,.042,0,.23),
          (1,.124,.034,0,.268)],'leather',6)
    for x in (-.119,0,.119):
        y = .277 if not x else .259
        loft([(.59,.039,.04,x,y),(.62,.052,.052,x,y),
              (.71,.052,.052,x,y),(.74,.026,.026,x,y)],'teal',6)
        bar((x,y,.734),(x,y,.776),.032,'cord',5)


def cutpurse():
    c.joint = 'spine'
    for x,y in [(-.263,.09),(-.155,.205),(0,.25),(.155,.205),(.263,.09)]:
        h = .034 if abs(x)>.2 else 0
        loft([(.482+h,.062,.052,x,y),(.56+h,.099,.09,x,y),
              (.69+h,.043,.04,x,y),(.751+h,.07,.064,x,y)],'sack',6)
        bar((x,y,.669+h),(x,y,.706+h),.058,'gold',6)
        bar((x,y+.065,.585+h),(x,y+.093,.585+h),.041,'gold',6)
    # Swept hood tip.
    for i in c.groups['head']:
        v = c.verts[i]
        v.y -= max(0,v.z-1.49)**2*6


def fixer():
    c.joint = 'spine'
    for s in (-1,1):
        loft([(.943,.024,.023,s*.051,.306),
              (1.104,.127,.049,s*.126,.282),
              (1.163,.102,.047,s*.135,.27)],'paper',4)
    bar((0,.337,1.037),(0,.369,1.037),.052,'gold',4)
    if c.state!='craft':
        # Closed ledger, fore edge and clasp at the left hip.
        box(-.227,.159,.696,.139,.061,.182,'teal')
        box(-.227,.163,.696,.142,.042,.164,'paper')
        box(-.335,.163,.696,.035,.065,.185,'teal')
        box(-.128,.22,.696,.041,.014,.031,'gold')


def ledger(left,right):
    x,y,z = left
    x += .147
    z += .042
    c.joint = 'hand.L'
    box(x,y,z,.217,.146,.017,'teal')
    for s in (-1,1):
        box(x+s*.101,y,z+.032,.098,.133,.016,'paper')
        for i in range(4):
            box(x+s*.101,y+.078-i*.046,z+.049,.066,.004,.001,'leather')
    c.joint = 'hand.R'
    nib = Vector((x+.096,y,z+.05))
    end = right + (right-nib).normalized()*.27
    bar(nib,end,.011,'brass',5)
    bar(right,end,.049,'teal',4,.006)



def work_pose(turn):
    if c.state != 'craft':
        return
    if role=='fixer':
        turn('head',-9)
        turn('arm.L',32,0,-21)
        turn('forearm.L',42)
        turn('arm.R',34,0,19)
        turn('forearm.R',68)
        return
    low = role == 'cutpurse'
    turn('spine',-23 if low else -13)
    turn('head',-9)
    for s,side in c.SIDES:
        if low:
            turn('thigh'+side,90 if s>0 else -8)
            turn('shin'+side,-90)
            turn('foot'+side,0 if s>0 else -45)
        turn('arm'+side,66 if low else 47,0,s*31)
        turn('forearm'+side,16 if low else (52 if s>0 else 21))


def box(x,y,z,w,d,h,m):
    loft([(z+t*h,w*1.414214,d*1.414214,x,y) for t in (-1,1)],m,4)


def workstation():
    c.reset()
    left,right = [c.rig.data.bones['hand'+side].tail_local.copy()
                  for _,side in c.SIDES]
    c.joint = 'root'
    if role == 'fixer':
        ledger(left,right)
    elif role == 'tinker':
        z = left.z-.055
        y = left.y+.05
        box(0,y,z-.045,.439,.167,.045,'wood')
        for s in (-1,1):
            box(.334*s,y,(z-.09)/2,.059,.12,(z-.09)/2,'boot')
            box(.334*s,y,z-.119,.063,.124,.029,'brass')
        box(0,y,z*.31,.34,.036,.037,'wood')
        bar((0,y,z),(0,y,z+.05),.127,'iron',8)
        bar((0,y,z+.05),(0,y,z+.08),.058,'gold',6)
        c.joint = 'hand.R'
        tip = Vector((.02,y,z+.08))
        bar(tip,right+(right-tip)*.38,.023,'brass',5)
        bar(right,right+(right-tip)*.49,.043,'boot',6)
    else:
        c.joint = 'hand.L'
        x,y,z = left
        y += .102
        box(x,y,z,.108,.056,.093,'brass')
        for s in (-1,1):
            bar((x+s*.068,y,z+.08),(x+s*.068,y,z+.194),.023,'iron',5)
        bar((x-.089,y,z+.19),(x+.089,y,z+.19),.024,'iron',5)
        bar((x,y-.054,z),(x,y-.067,z),.037,'shadow',6)
        c.joint = 'hand.R'
        tip = Vector((x,y-.07,z))
        bar(tip,right,.014,'edge',5)
        bar(right,right+(right-tip)*.48,.029,'gold',5)
    c.parts.append(c.skin('Work'))


def build(state):
    c.state = 'craft' if state=='work' else state
    c.guard,c.crown = False,1.7
    c.palette.update(wool='2A2F36',pants='24252A',hood='424950',skin='BA7950',
                     fold='24262B',wood='825037',gold='E0A84A',glass='204842',
                     sack='986133',cord='C9B48A',brass='BD8C52')
    accent = dict(tinker='4F8A7B',cutpurse='E0A84A',fixer='8A3B2E')[role]
    c.palette.update(paper='E6CC99',seam=accent,teal=accent)
    c.setup()
    c.reset()
    c.body()
    costumes[role]()
    c.parts = [c.skin(role)]
    c.pose(work_pose)
    if state=='work':
        workstation()
    path = c.OUT / f'{role}_{state}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',
                              export_yup=True,export_animations=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3
               for mesh in data['meshes'] for p in mesh['primitives'])
    heights = [v.co.z for ob in c.parts for v in ob.data.vertices]
    print('CHECK',path.name,tris,min(heights),max(heights),flush=True)
    assert tris<2000 and data['skins'] and 'animations' not in data
    assert abs(min(heights))<.001 and (state!='idle' or abs(max(heights)-1.7)<.001)


costumes = dict(tinker=tinker,cutpurse=cutpurse,fixer=fixer)
if sys.argv[-1]=='1':
    for role in ('tinker','cutpurse'):
        for state in STATES if role=='tinker' else STATES[:4]:
            build(state)


def lineup():
    views = []
    names = ['runner_idle','tinker_idle','cutpurse_idle','fixer_idle','thug_idle',
             'tinker_carry','tinker_work','cutpurse_work','fixer_work','fixer_bind']
    for i,name in enumerate(names):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(c.OUT / (name+'.glb')))
        for ob in bpy.context.scene.objects:
            if ob.type!='MESH' or not ob.data.materials:
                continue
            mesh = ob.data
            colors = []
            for mat in mesh.materials:
                node = next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                rgb = node.inputs['Base Color'].default_value[:3]
                colors.append(bytes(round(255*(1.055*t**(1/2.4)-.055)) for t in rgb).hex().upper())
            views.append((i,[35,22,-28,32,-35,135,45,25,32,56][i],
                          [tuple(ob.matrix_world @ v.co) for v in mesh.vertices],
                          [tuple(p.vertices) for p in mesh.polygons],
                          [colors[p.material_index] for p in mesh.polygons]))
    c.preview(views,'specialist-lineup.png',True)


if sys.argv[-1]=='2':
    for role in ('cutpurse','fixer'):
        for state in STATES[4:] if role=='cutpurse' else STATES:
            build(state)
    lineup()
if sys.argv[-1]=='preview':
    lineup()
