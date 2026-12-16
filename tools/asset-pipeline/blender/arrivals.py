"""Blender 5.3 -b --factory-startup -P arrivals.py -- 1 (then -- 2)."""
import json
import struct
import sys
from pathlib import Path
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crew_units as c

FIRST = 'fence recruit informant beggar_scout smuggler alchemist_agent'.split()
STEPS = ['idle','walk_a','walk_b']
BASE = c.OUT.parent
bar = c.bar


def rings(mat,*rows,n=8):
    c.loft([tuple(row)+(0,)*(5-len(row)) for row in rows],mat,n)


def disc(x,y,z,r,mat,depth=.023,n=8):
    bar((x,y,z),(x,y+depth,z),r,mat,n)


def book(x,y,z):
    for d,m,w in [(0,'cord',.11),(-.062,'leather',.125),(.062,'leather',.125)]:
        rings(m,(z-.18,w*1.414,.018 if d else .08,x,y+d),
              (z+.18,w*1.414,.018 if d else .08,x,y+d),n=4)
    disc(x,y+.068,z,.052,'gold',n=4)


def visitor(i,step):
    width = [.365,.207,.239,.221,.275,.223][i]
    c.palette.update(wool=['704332','89704D','39433E','736354','A37032','395954'][i],
                     tag=['B38747','7D4436','4F8A7B','A66C50','326257','87BA88'][i],
                     skin=['BA7950','C98962','965B42','A97152','824C36','BA8058'][i],
                     gold='E0A84A')
    c.joint='hips'
    for s,side in c.SIDES:
        x=.126*s
        y=s*step*.215
        c.joint='thigh'+side
        bar((x,0,.84),(x,y*.5+.055,.414),.123,'pants',7,.096)
        c.joint='shin'+side
        bar((x,y*.5+.055,.46),(x,y,.09),.1,'boot',7,.075)
        bar((x,y*.5+.05,.39),(x,y*.5+.045,.32),.112,'leather')
        c.joint='foot'+side
        rings('boot',(0,.115,.182,x,y+.06),(.077,.11,.18,x,y+.06),(.17,.09,.094,x,y))
    c.joint='hips'
    rings('wool',(.48 if i==4 else .61,width+.06,.225),(.86,width,.19))
    c.joint='spine'
    belly=.31 if i==0 else .185
    rings('wool',(.73,width,.195),(.96,width+.03,belly,0,.032),
          (1.27,width,.185,0,.05),(1.37,.15,.132,0,.065))
    rings('leather',(.79,width+.025,.235),(.875,width+.037,.27 if not i else .325))
    disc(0,.242 if i else .302,.832,.046,'brass',n=4)
    rings('tag',(1.22,.19,.194,0,.082),(1.308,width+.089,.256,0,.065),(1.39,.169,.172,0,.085))
    c.joint='head'
    if i!=2:
        rings('skin',(1.334,.102,.12,0,.13),(1.46,.18,.178,0,.095),(1.662,.172,.166,0,.077))
        for s in [-1,1]:
            disc(.072*s,.242,1.523,.021,'shadow')
            bar((.036*s,.256,1.57),(.113*s,.228,1.55 if i==1 else 1.575),.015,'boot',5)
        bar((0,.246,1.53),(0,.304,1.464),.034,'skin',5,.025)
    if i==2:
        rings('wool',(1.285,.276,.224,0,.018),(1.6,.235,.272,0,.064),(1.8,.055,.067,0,-.074))
        disc(0,.265,1.514,.156,'shadow',.039)
        for s in [-1,1]:
            disc(s*.064,.302,1.54,.016,'cord')
    elif i==1:
        rings('boot',(1.57,.185,.186,0,.071),(1.705,.212,.21,0,.069),(1.8,.087,.104,.068,.06))
        for x in [-.115,-.018,.091]:
            bar((x,.24,1.67),(x-.039,.255,1.558),.061,'boot',5,.011)
    else:
        if i in (0,3,4):
            rings('edge' if i!=4 else 'boot',(1.228,.068,.066,0,.222),(1.442,.18,.167,0,.128))
        brim=[.209,0,0,.264,.367,.19][i]
        rings('wool',(1.587,brim,brim,0,.066),(1.638,.202,.204,0,.066),
              (1.8,.148,.142,.085 if i==3 else 0,.043))
        rings('tag',(1.634,.21,.211,0,.064),(1.686,.201,.2,.024 if i==3 else 0,.059))
        if i==5:
            for s in [-1,1]:
                disc(s*.081,.234,1.525,.085,'brass',.05)
                disc(s*.081,.282,1.525,.063,'shadow')
                disc(s*.081,.303,1.525,.046,'teal')
    for s,side in c.SIDES:
        hand=(s*(width+.083),.151-s*step*.12,.704)
        if i==0:
            hand=(s*.342,.403,1.068)
        if i==1:
            hand=(s*.156,.385,1.115)
        if i==2 and s==1:
            hand=(.109,.341,1.422)
        if i in (3,5) and s==-1:
            hand=(-.277,.36,1.036)
        elbow=(s*(width+.09),.154 if hand[2]>1 else .042,.985)
        c.joint='arm'+side
        bar((s*(width-.044),.04,1.28),elbow,.131,'wool',7,.1)
        c.joint='forearm'+side
        bar(elbow,hand,.107,'wool',7,.081)
        bar(Vector(hand).lerp(Vector(elbow),.2),hand,.094,'leather')
        c.joint='hand'+side
        x,y,z=hand
        rings('skin',(z-.078,.062,.065,x,y),(z,.092,.091,x,y),(z+.074,.067,.068,x,y),n=6)
    c.joint='spine'
    if i==0:
        book(-.247,.42,1.106)
        bar((.342,.445,.951),(.342,.445,1.365),.021,'gold')
        bar((.12,.445,1.318),(.564,.445,1.318),.018,'gold')
        for x in [.139,.545]:
            for d in [-.087,.087]:
                bar((x,.445,1.32),(x+d,.445,1.121),.009,'cord',4)
            rings('gold',(1.077,.043,.041,x,.445),(1.129,.114,.114,x,.445))
    elif i==1:
        rings('sack',(.852,.118,.098,0,.339),(1.013,.239,.165,0,.335),
              (1.244,.055,.045,0,.332),(1.32,.102,.079,0,.335))
        bar((0,.335,1.218),(0,.335,1.26),.073,'cord')
    elif i==3:
        rings('brass',(1.07,.07,.069,-.277,.39),(1.185,.158,.158,-.277,.39))
        rings('shadow',(1.184,.138,.138,-.277,.39),(1.188,.139,.139,-.277,.39))
        bar((.09,.218,.664),(.18,.174,.746),.064,'sack',4)
        c.coil((.219,-.168,1.045),.208,.041)
    elif i==4:
        for z in [.967,1.073,1.179]:
            disc(0,.208,z,.023,'brass',.03)
        c.coil((.284,-.106,.84),.237,.04)
    elif i==5:
        rings('teal',(.805,.087,.087,-.277,.38),(.94,.154,.154,-.277,.38),
              (1.05,.053,.053,-.277,.38),(1.196,.054,.054,-.277,.38))
        bar((-.277,.38,1.167),(-.277,.38,1.228),.063,'sack')
        for x in [.06,.144]:
            bar((x,.212,.762),(x,.212,.918),.035,'tag')
            bar((x,.212,.911),(x,.212,.96),.025,'cord')


def save(unit,state,folder,slot,angle):
    c.setup()
    # Place the rigid skin pivots at the centres of the posed segments.
    bpy.ops.object.mode_set(mode='EDIT')
    for bone in c.rig.data.edit_bones:
        ids=c.groups.get(bone.name)
        if ids:
            points=[c.verts[k] for k in ids]
            bone.translate(sum(points,Vector())/len(points)-bone.head)
    bpy.ops.object.mode_set(mode='OBJECT')
    c.skin(unit)
    folder.mkdir(parents=True,exist_ok=True)
    path=folder/f'{unit}_{state}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,export_animations=False)
    raw=path.read_bytes()
    data=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris=sum(data['accessors'][p['indices']]['count']//3 for mesh in data['meshes'] for p in mesh['primitives'])
    print('CHECK',path.stem,tris,flush=True)
    assert tris<2000 and data['skins'] and 'animations' not in data
    if slot is not None:
        views.append((slot,angle,list(map(tuple,c.verts)),list(map(tuple,c.faces)),[c.palette[m] for m in c.colors]))


views=[]
if sys.argv[-1]=='1':
    c.OUT=BASE/'visitors'
    for i,unit in enumerate(FIRST):
        for state,step in zip(STEPS,[0,1,-1]):
            c.reset()
            visitor(i,step)
            slot=[0,1,2,5,6,7][i] if not step else (3 if i==1 and step==1 else 4 if i==2 and step==-1 else 8 if i==4 and step==1 else 9 if i==5 and step==-1 else None)
            save(unit,state,c.OUT,slot,[-23,32,26,-28,30,-26][i] if not step else -58*step)
    c.preview(views,'visitors-1.png',True)


def guest(acolyte,step):
    visitor(5 if acolyte else 4,step)
    c.joint='spine'
    if acolyte:
        c.palette.update(wool='BCA781',tag='4F8A7B',amber='E0A84A')
        # Recast the agent's glass as the Quiet Lamp. Replace spectacles and vials.
        for k in c.groups['head']:
            if c.verts[k].z>1.79:
                c.verts[k].z=1.754
        keep=[]
        for f,m in zip(c.faces,c.colors):
            if f[0] in c.groups['head'] and m in ('brass','teal'):
                continue
            if f[0] in c.groups['head'] and m=='shadow' and c.verts[f[0]].y>.275:
                continue
            if f[0] in c.groups['spine'] and m in ('cord','tag') and c.verts[f[0]].z<1:
                continue
            keep.append((f,'amber' if m=='teal' else m))
        c.faces,c.colors=map(list,zip(*keep))
        rings('wool',(.184,.345,.271),(.705,.281,.223))
        rings('tag',(.212,.348,.276),(.254,.344,.273))
        rings('cord',(1.365,.285,.205,0,-.042),(1.73,.215,.184,0,.016),(1.8,.124,.09,0,.05))
        for x in [-.114,.114]:
            bar((x,.252,1.29),(x,.227,.565),.047,'tag',4)
        for z in [.8,1.01]:
            bar((-.277,.38,z),(-.277,.38,z+.045),.141,'brass')
        for x in [-.398,-.156]:
            bar((x,.38,.825),(x,.38,1.022),.014,'brass')
    else:
        c.palette.update(wool='685343',tag='8A3B2E',boot='412B21')
        for k in c.groups['head']:
            v=c.verts[k]
            if v.z>1.58 and v.z<1.6:
                v.x*=.57
                v.y=.066+(v.y-.066)*.57
        for k in c.groups['spine']+c.groups['arm.L']+c.groups['arm.R']:
            c.verts[k].x*=1.14
        c.coil((-.15,.244,1.098),.204,.033,'XZ')
        c.coil((-.15,.244,1.098),.146,.027,'XZ')
        bar((-.156,.219,1.174),(-.156,.221,1.347),.055,'leather',4)


def watch(unit,state):
    import watch_units as w
    w.pose=state
    w.walking=state.startswith('walk')
    w.bound,w.search=state=='bound',state=='search'
    w.officer=unit=='captain'
    w.sculpt(.5 if state=='strike' else 0)
    c.palette.update(w.palette)
    c.palette.update(gold='E0A84A',amber='CFE3F0')
    c.verts,c.groups=w.verts,w.groups
    clerk=unit=='bailiff'
    keep=[]
    head=w.frames['head']
    for f,m in zip(w.faces,w.colors):
        if not w.officer and f[0] in w.groups.get('tool',[]):
            continue
        if clerk and f[0] in w.groups['head'] and m in ('slate','cloth','cold') and min((head.inverted()@w.verts[k]).z for k in f)>.222:
            continue
        keep.append((f,'amber' if m=='glow' else m))
    c.faces,c.colors=map(list,zip(*keep))
    c.joint='spine'
    chest=w.frames['spine']
    if w.officer:
        c.loft([(-.26,.343,.082,0,-.207),(.42,.302,.091,0,-.144)],'red',8,chest)
        for s in [-1,1]:
            c.loft([(.431,.161,.167,s*.253,0),(.485,.119,.124,s*.253,0)],'gold',8,chest)
        c.loft([(.306,.197,.193,0,0),(.346,.173,.171,0,0)],'gold',10,head)
    elif clerk:
        c.joint='head'
        c.loft([(.226,.248,.241,0,0),(.267,.172,.17,0,0),(.493,.201,.189,0,0)],'soot',8,head)
        c.loft([(.275,.186,.184,0,0),(.329,.19,.186,0,0)],'gold',8,head)
        c.joint='spine'
        c.loft([(-.326,.291,.215,0,0),(.04,.213,.162,0,0)],'soot',8,chest)
        for s in [-1,1]:
            bar(chest@Vector((s*.166,.134,.437)),chest@Vector((0,.213,.241)),.025,'gold')
        bar(chest@Vector((0,.199,.213)),chest@Vector((0,.236,.213)),.071,'red',8)
    else:
        c.joint='head'
        c.loft([(.294,.198,.199,0,0),(.327,.185,.187,0,0)],'cold',10,head)
    if state in STEPS+['strike'] and not w.officer:
        c.joint='tool'
        start=len(c.verts)
        if clerk:
            book(0,.052,.106)
            bar((0,.053,.255),(0,.053,.3),.046,'gold')
        else:
            bar((0,-.228,.073),(0,.493,.073),.054,'leather',4,.033)
            for s in [-1,1]:
                bar((0,.355,.073),(s*.36,.19,.073),.049,'steel',5,.018)
                bar((s*.36,.19,.073),(0,-.071,.107),.009,'cord',4)
            bar((0,.106,.074),(0,.16,.074),.067,'rim',4)
        grip=w.frames['hand.R']
        for k in range(start,len(c.verts)):
            c.verts[k]=grip@c.verts[k]
    # Ignore discarded equipment when fitting the standing height.
    used={k for f in c.faces for k in f}
    floor=min(c.verts[k].z for k in used)
    scale=1.8/(max(c.verts[k].z for k in used)-floor) if state in STEPS+['strike'] else 1
    for v in c.verts:
        v.z=(v.z-floor)*scale


def hound(state,step):
    c.palette.update(fur='473B36',muzzle='926B49',amber='CFE3F0')
    low=state=='downed'
    leap=state=='strike'
    c.joint='spine'
    rings('fur',(.443,.125,.349,0,.045),(.653,.214,.523),(.829,.152,.423))
    rings('slate',(.565,.211,.237,0,.26),(.785,.228,.254,0,.28),(.907,.129,.162,0,.326))
    bar((0,-.401,.731),(0,-.707,.852),.073,'fur',7,.044)
    bar((0,-.69,.843),(0,-.821,1.015),.047,'muzzle',6,.012)
    for s,side in c.SIDES:
        for front in [True,False]:
            x=s*.15
            y=.332 if front else -.326
            d=s*step*(1 if front else -1)*.176
            knee=(x,y+d*.44+(-.06 if front else .102),.337)
            ankle=(x,y+d+(.246 if leap and front else 0),.33 if leap and front else .089)
            c.joint=('arm' if front else 'thigh')+side
            bar((x,y,.695),knee,.118,'fur',7,.071)
            c.joint=('forearm' if front else 'shin')+side
            bar(knee,ankle,.072,'muzzle',6,.048)
            c.joint=('hand' if front else 'foot')+side
            bar(ankle,(x,ankle[1]+.129,ankle[2]-.023),.073,'shadow',6,.065)
    c.joint='head'
    bar((0,.304,.732),(0,.487,.965),.177,'fur',8,.157)
    bar((0,.371,.801),(0,.435,.878),.209,'slate',10)
    bar((0,.41,.85),(0,.429,.871),.216,'amber',10)
    rings('fur',(.817,.119,.132,0,.535),(.979,.201,.197,0,.521),(1.113,.138,.128,0,.481))
    for s in [-1,1]:
        rings('shadow',(1.014,.087,.092,s*.125,.454),(1.245,.013,.014,s*.179,.386),n=5)
        disc(s*.104,.65,1.006,.026,'amber',.035,5)
    bar((0,.598,.933),(0,.855,.918),.115,'muzzle',7,.076)
    disc(0,.836,.932,.071,'shadow',.076,6)
    bar((0,.59,.846),(0,.813,.724 if leap else .831),.073,'fur',6,.046)
    for v in c.verts:
        if low:
            v.x,v.z=v.z-.617,-v.x
        elif leap:
            v.y+=.29*v.z
    floor=min(v.z for v in c.verts)
    for v in c.verts:
        v.z-=floor


if sys.argv[-1]=='2':
    for i,unit in enumerate(['temple_acolyte','dockers_steward','captain','crossbow_watchman','bailiff','watch_hound']):
        folder=BASE/('visitors' if i<2 else 'watch')
        states=STEPS+([] if i<2 else ['strike','downed']+([] if i==5 else ['search','bound','carried']))
        for j,state in enumerate(states):
            c.reset()
            step=1 if j==1 else -1 if j==2 else 0
            if i<2:
                guest(i==0,step)
            elif i==5:
                hound(state,step)
            else:
                watch(unit,state)
            slot=i if j==0 else i+4 if i>=2 and j==3 else None
            save(unit,state,folder,slot,32 if j==0 else -51)
    c.OUT=BASE/'watch'
    c.preview(views,'arrivals-2.png',True)
