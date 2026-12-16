"""Blender 5.3 -b --factory-startup --python-exit-code 1 -P great_raid.py"""
import sys
import struct
import json
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import watch_units as w
from watch_units import T, rot, part, rod, shell, build_rig
from finale_preview import sheet

WATCH = w.OUT
POSES = ('idle','walk_a','walk_b','strike','downed','bound')


def trim(start):
    # AR-041 builds equipment last. Retain only the uniform and pose.
    del w.verts[start:]
    count = next((i for i,f in enumerate(w.faces) if f[0]>=start),len(w.faces))
    del w.faces[count:]
    del w.colors[count:]
    for name, indices in w.groups.items():
        w.groups[name] = [i for i in indices if i<start]


def uniform(unit, pose):
    w.pose = pose
    w.bound = pose=='bound'
    w.search = w.officer = False
    w.walking = pose.startswith('walk')
    w.sculpt(.5 if pose=='strike' else 0)
    trim(min(w.groups.get('tool') or [w.lantern_start]))
    # Restore the unscaled rest frame for accessories on fallen figures.
    if pose in ('downed','bound'):
        for key,m in w.frames.items():
            w.frames[key] = m.normalized()
    if pose=='bound':
        part('hips',w.frames['hips'])
        for z in (.04,.09):
            shell('gold',(z,.247,.19),(z+.029,.247,.19))
    active = pose not in ('bound','downed')
    if unit=='pikeman' and active:
        part('tool',w.frames['tool'])
        rod((0,0,-1),(0,0,.91),.029,'cloth')
        for z in (.72,.84):
            rod((0,0,z),(0,0,z+.053),.046,'cold')
        shell('rim',(.88,.04,.04),(.98,.116,.057),(1.25,.001,.001),n=4)
    if unit=='shield_bearer':
        for side in ('.R','.L'):
            part('arm'+side,w.frames['arm'+side])
            shell('cold',(-.07,.155,.16),(-.024,.15,.161),n=6)
    if unit=='shield_bearer' and active:
        part('tool',w.frames['hand.R'] @ T((0,.106,-.09)))
        for y,r,m in [(0,1,'rim'),(.047,.91,'slate'),(.075,.77,'cloth')]:
            shell(m,(-.64*r,.035,.046,0,y),(-.32*r,.418*r,.046,0,y),
                  (.46*r,.418*r,.046,0,y),(.55*r,.26*r,.046,0,y))
        rod((0,.11,.21),(0,.16,.21),.149,'cold',10)
        rod((0,.13,.14),(0,.13,-.289),.046,'cold',4)
        rod((0,.13,-.26),(.13,.13,-.26),.045,'cold',4)
    if unit=='inspector':
        part('spine',w.frames['spine'])
        shell('soot',(-.55,.338,.26),(.12,.218,.172),(.4,.287,.19))
        shell('rim',(.33,.31,.235),(.48,.27,.196))
        for s in (-1,1):
            rod((s*.107,.235,-.52),(s*.046,.168,.1),.018,'gold')
        part('head',w.frames['head'])
        inverse = w.mount.inverted()
        for i in w.groups['head']:
            v = inverse @ w.verts[i]
            if v.z>.32:
                v.z = .32 + (v.z-.32)*.3
                w.verts[i] = w.mount @ v
        shell('soot',(.218,.324,.31),(.253,.32,.31),(.28,.23,.216),
              (.45,.241,.224),n=10)
        shell('gold',(.27,.238,.222),(.301,.237,.222),n=10)
        if active:
            part('tool',w.frames['hand.R'])
            rod((-.19,0,0),(.19,0,0),.054,'cold',8)
            rod((-.038,0,0),(.038,0,0),.06,'red',8)


def specialists(unit, pose):
    """Use the patrol pose frames with a lighter silhouette for the paired carriers."""
    ram = unit=='ram_crew'
    heavy = unit=='gilt_thug'
    active = pose not in ('bound','downed')
    w.verts, w.faces, w.groups, w.colors = [], [], {}, []
    frames = w.frames.copy()
    for offset in ((-.42,.42) if ram else (0,)):
        def place(name):
            part(name,T((offset,0,0)) @ frames[name])

        place('hips')
        shell('slate',(-.16,.26,.19),(.15,.2,.16),n=6)
        shell('soot',(.05,.24,.187),(.13,.233,.18),n=6)
        if pose=='bound':
            for z in (.04,.096):
                shell('gold',(z,.255,.199),(z+.033,.255,.199),n=6)
        place('spine')
        size = .35 if heavy else .256
        shell('slate' if ram else 'soot',(0,.212,.163),(.34,size,.195),
              (.49,.174,.13),n=6)
        if ram:
            rod((0,.182,.32),(0,.212,.32),.058,'rim',6)
            rod((0,.184,.31),(0,.161,.124),.018,'rim',4)
        else:
            shell('red' if heavy else 'teal',(.333,size+.022,.227),(.48,.206,.178))
            rod((-.18,.13,.37),(.13,.155,.01),.04,'leather')
            for i in range(4):
                rod((.16,.15,.24-i*.053),(.16,.178,.24-i*.053),.021,'gold',5)
            shell('gold',(.354,size+.024,.23),(.38,size+.002,.227))
        place('head')
        if ram:
            shell('shadow',(0,.134,.147),(.235,.197,.188),n=6)
            shell('steel',(.206,.26,.25),(.342,.147,.154),(.389,.073,.08),n=6)
            shell('cold',(.199,.26,.25),(.227,.26,.25),n=6)
            shell('cloth',(.368,.05,.06),(.524,.091,.142,0,-.093),n=5)
        else:
            hood = 'leather' if heavy else 'teal'
            shell(hood,(-.034,.216,.21),(.184,.264,.251),(.345,.176,.187),
                  (.405 if heavy else .467,.068,.09,0,-.09 if heavy else -.196))
            shell('gold',(.012,.154,.078,0,.157),(.206,.203,.099,0,.171),
                  (.3,.068,.06,0,.17))
            shell('shadow',(.025,.141,.082,0,.168),(.195,.18,.102,0,.184),
                  (.277,.07,.064,0,.187))
            for s in (-1,1):
                rod((s*.038,.276,.156),(s*.115,.244,.169),.014,'gold',4)
        for s,side in w.SIDES:
            place('thigh'+side)
            shell('cloth' if ram else 'slate',(-.39,.099,.098),(.036,.12,.13),n=5)
            place('shin'+side)
            shell('soot',(-.395,.079,.086),(.023,.11,.114),n=5)
            place('foot'+side)
            shell('soot',(-.12,.11,.175,0,.061),(.035,.092,.12,0,.042),n=5)
            place('arm'+side)
            shell('slate',(-.315,.091,.091),(.048,.12,.12),n=5)
            r = .195 if heavy else .14
            shell('steel' if ram else hood,(-.13,r,r),(.024,r,r),(.089,.078,.082),n=6)
            shell('rim' if ram else 'gold',(-.14,r+.005,r+.005),(-.102,r+.004,r+.004),n=6)
            place('forearm'+side)
            shell('steel' if ram else 'leather',(-.29,.081,.086),(.013,.096,.101),n=5)
            if not ram:
                shell('gold',(-.254,.094,.096),(-.209,.095,.098),n=6)
                # Gilt-thread palm, fingers and thumb on the inner wrist.
                x = -s*.081
                rod((x,0,-.167),(x*1.13,0,-.167),.027,'gold',6)
                for j in range(-2,2):
                    y = j*.012+.006
                    rod((x,y,-.159),(x*1.1,y,-.112+abs(j)*-.006),.005,'gold',4)
                rod((x,.012,-.17),(x,.041,-.146),.008,'gold',4)
            place('hand'+side)
            shell('soot' if ram else 'gold',(-.083,.077,.08),(.072,.084,.088),n=6)
    w.frames = frames
    if not active:
        return
    if ram:
        a,b = [frames['hand'+side].translation for side in ('.L','.R')]
        hub = (a+b)*.5
        hub.x = 0
        part('tool',T(hub))
        for x in (-.42,.42):
            rod((x,0,0),(x+(a.x+b.x)/2,0,.009),.043,'steel')
            rod((x+a.x,a.y-hub.y,a.z-hub.z),(x+b.x,b.y-hub.y,b.z-hub.z),.039,'rim')
        rod((-.43,0,0),(.43,0,0),.052,'steel')
        rod((0,-.93,0),(0,.91,0),.149,'timber',8)
        for y in (-.86,-.51,.35,.69,.85):
            rod((0,y,0),(0,y+.076,0),.165,'steel',8)
        rod((0,.9,0),(0,1.057,0),.19,'rim',8,.14)
        rod((0,1.05,0),(0,1.08,0),.108,'cold',8)
    elif heavy:
        part('tool',frames['tool'])
        rod((0,0,-.15),(0,0,.56),.042,'timber',7,.096)
        for z in (.31,.49):
            rod((0,0,z),(0,0,z+.071),.103,'gold',7)
    else:
        part('tool',frames['tool'])
        for s in (-1,1):
            rod((0,0,0),(s*.093,0,.244),.014,'gold',5)
            rod((s*.093,0,.244),(s*.053,0,.263),.012,'gold',5)
        part('hand.L',frames['hand.L'])
        shell('leather',(-.34,.093,.085),(-.22,.16,.124),(-.081,.063,.058))
        shell('gold',(-.123,.094,.088),(-.085,.082,.074))



def save(unit,pose,out):
    uniform(unit,pose)
    if unit in ('ram_crew','gilt_thug','gilt_lockpick'):
        specialists(unit,pose)
    height = max(w.verts[i].z for i in w.groups['head'])
    factor = 1 if pose in ('bound','downed') else 1.8/height
    floor = min(v.z for v in w.verts)
    center = (min(v.y for v in w.verts)+max(v.y for v in w.verts))/2 if pose=='downed' else 0
    fix = Matrix.Scale(factor,4) @ T((0,-center,-floor))
    w.verts = [fix@v for v in w.verts]
    rig = build_rig()
    bpy.ops.object.mode_set(mode='EDIT')
    for bone in rig.data.edit_bones:
        bone.translate(fix@w.frames[bone.name].translation-bone.head)
    bpy.ops.object.mode_set(mode='OBJECT')
    obj = w.make_mesh(unit,0,len(w.verts),rig)
    path = out/f'{unit}_{pose}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,
                              export_animations=False)
    raw = path.read_bytes()
    data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris = sum(data['accessors'][p['indices']]['count']//3
               for m in data['meshes'] for p in m['primitives'])
    print(path.stem,tris,flush=True)
    assert tris<2000 and len(data['skins'][0]['joints'])==17
    mesh = obj.data
    for item in (obj,rig):
        bpy.data.objects.remove(item,do_unlink=True)
    return [mesh]


if '--second' not in sys.argv:
    first = [save(unit,p,WATCH) for unit in ('pikeman','shield_bearer') for p in POSES]

    sheet(WATCH/'great-raid-1.png',first,6,2.95)


for key,hexcode in [('teal','4F8A7B'),('timber','85533A'),('leather','774337')]:
    mat = w.materials[key] = w.materials['cloth'].copy()
    mat.name = key
    rgb = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(hexcode)]
    mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = rgb+[1]

second = [save('inspector',p,WATCH) for p in POSES]
second += [save('ram_crew',p,WATCH) for p in POSES]
sheet(WATCH/'great-raid-2.png',second,6,2.85)
GILT = WATCH.parent/'gilt_hands'
GILT.mkdir(exist_ok=True)
rivals = [save(unit,p,GILT) for unit in ('gilt_thug','gilt_lockpick') for p in POSES]
sheet(GILT/'gilt-hands.png',rivals,6,2.52)

