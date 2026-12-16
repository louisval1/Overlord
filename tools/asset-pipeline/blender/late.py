"""Blender 5.3 -b --factory-startup -P late.py -- batch1 (then batch2)."""
import sys
from pathlib import Path
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import arrivals as a
from arrivals import c, rings, disc, bar

c.OUT = a.BASE/'late'
first = 'magistrate_inspector gilt_hands_collector watch_sergeant watch_marksman'.split()


def base(step, width, coat, collar, skin):
    a.visitor(1, step)
    # Keep the recruit's folded arms, replacing the bundle and hair.
    keep = [(f,m) for f,m in zip(c.faces,c.colors)
            if not (f[0] in c.groups['head'] and m=='boot')
            and not (f[0] in c.groups['spine'] and m in ('sack','cord'))]
    c.faces,c.colors = map(list, zip(*keep))
    for joint, ids in c.groups.items():
        if joint.startswith(('arm','spine','hips')):
            for k in ids:
                c.verts[k].x *= width
    c.palette.update(wool=coat, tag=collar, skin=skin, cold='CFE3F0', red='8A3B2E')
    c.joint='head'


def uniform(i, step):
    base(step, [1.12,1,1.43,1.13][i], ['282333','682738','414B57','30303D'][i],
         ['E8CDA2','E0A84A','657079','2A2F36'][i], ['C28660','89472E','995938','AA6742'][i])
    if i==0:
        rings('shadow',(1.58,.2,.2,0,.06),(1.73,.19,.19,0,.06))
        rings('shadow',(1.73,.39,.39,0,.06),(1.78,.39,.39,0,.06),n=4)
        bar((.26,.31,1.78),(.26,.31,1.47),.011,'gold',5,.038)
        for s in (-1,1):
            bar((s*.14,.044,1.61),(s*.21,.04,1.412),.083,'edge')
        c.joint='hips'
        rings('wool',(.19,.355,.258),(.81,.234,.19))
        rings('brass',(.228,.354,.259),(.254,.353,.259))
        c.joint='spine'
        for s in (-1,1):
            bar((.15*s,.211,1.27),(.073*s,.242,.877),.015,'gold')
        bar((-.34,.402,1.04),(.34,.402,1.14),.077,'cord',8)
        disc(0,.465,1.09,.058,'red')
    elif i==1:
        rings('shadow',(1.56,.19,.189,0,.054),(1.696,.215,.203,0,.017),
              (1.74,.106,.116,0,-.026),(1.825,.174,.157,0,-.061),(1.91,.102,.103,0,-.062))
        rings('gold',(1.598,.205,.205,0,.054),(1.65,.218,.214,0,.039))
        for s in (-1,1):
            disc(s*.196,.142,1.43,.049,'gold',n=4)
        c.joint='spine'
        rings('leather',(.79,.144,.12,0,.409),(.946,.193,.14,0,.409),
              (1.119,.072,.06,0,.409),(1.195,.125,.081,0,.409))
        disc(0,.534,.94,.071,'gold',n=6)
        for s,side in c.SIDES:
            c.joint='forearm'+side
            bar((s*.215,.29,1.065),(s*.18,.346,1.098),.114,'gold')
    else:
        chief=i==2
        brim=.249 if chief else .378
        rings('iron',(1.578,brim,brim,0,.066),(1.641,.221,.22,0,.063),(1.763,.108,.116,0,.055))
        rings('shadow' if chief else 'slate',(1.21,.077,.089,0,.194),(1.471,.195,.184,0,.114))
        if chief:
            rings('cold',(1.72,.108,.056,0,.052),(1.926,.37,.068,0,.052),n=6)
            for s in (-1,1):
                rings('slate',(1.117,.19,.193,s*.34,.057),(1.352,.143,.15,s*.34,.057))
                for z in (1.15,1.225):
                    rings('cold',(z,.19,.194,s*.34,.057),(z+.031,.184,.188,s*.34,.057),n=6)
            c.joint='spine'
            disc(0,.43,.974,.443,'iron',.075,8)
            disc(0,.499,.974,.39,'slate',.03,8)
            disc(0,.526,.974,.193,'cold',.036,4)
            disc(0,.555,.974,.115,'iron',.06,4)
        else:
            disc(.074,.258,1.526,.079,'gold')
            disc(.074,.277,1.526,.056,'shadow')
            bar((0,.052,1.734),(.213,-.094,1.855),.039,'cold',6,.087)
            bar((.213,-.094,1.855),(.365,-.22,1.646),.087,'cold',6,.01)
            c.joint='spine'
            bar((-.41,.43,1.064),(.433,.497,1.19),.067,'leather',4)
            for s in (-1,1):
                end=(.21,.552,1.17+s*.362)
                bar((.355,.502,1.17),end,.047,'iron',5,.018)
                bar(end,(-.15,.498,1.12),.009,'cord',4)


def fit(low):
    # Compact the inherited mesh before computing joint centres.
    ids=sorted({k for f in c.faces for k in f})
    remap={k:j for j,k in enumerate(ids)}
    c.faces=[tuple(remap[k] for k in f) for f in c.faces]
    c.groups={b:[remap[k] for k in ks if k in remap] for b,ks in c.groups.items()}
    c.verts=[c.verts[k] for k in ids]
    scale=1.8/max(v.z for v in c.verts)
    for v in c.verts:
        v.z*=scale
        if low:
            v.y,v.z=.9-v.z,v.y
    floor=min(v.z for v in c.verts)
    for v in c.verts:
        v.z-=floor


def build(names, sculpt, batch):
    for i,name in enumerate(names):
        for j,state in enumerate(a.STEPS+['downed']):
            c.reset()
            sculpt(i,[0,1,-1,.48][j])
            fit(j==3)
            slot=[i,5+i if i%2==0 else None,5+i if i%2 else None,None][j]
            if j==3 and i in (0,2):
                slot=4 if i==0 else 9
            a.save(name,state,c.OUT,slot,[25,-48,48,20][j])
    c.preview(a.views,f'late-{batch}.png',True)


if sys.argv[-1]=='batch1':
    build(first,uniform,1)


second = 'sapper bounty_hunter sabine_lorne joss_marrable'.split()


def outsiders(i,step):
    base(step,[1.3,1.22,.97,1.46][i],['815533','492F26','222029','AD7437'][i],
         ['8A3B2E','984926','E0A84A','D3B489'][i],['B77850','292028','D18A62','B77853'][i])
    c.palette.update(copper='AC4325',fire='F37821')
    if i==0:
        rings('wool',(1.56,.211,.21,0,.068),(1.698,.19,.18,0,.058),(1.76,.089,.085))
        for s in (-1,1):
            disc(s*.088,.242,1.528,.089,'brass',.05)
            disc(s*.088,.289,1.528,.068,'shadow')
        c.joint='spine'
        rings('red',(1.237,.326,.278,0,.054),(1.417,.236,.243,0,.063))
        rings('leather',(.72,.291,.21,0,-.236),(1.36,.283,.197,0,-.236),n=4)
        bar((-.38,-.241,1.379),(.38,-.241,1.379),.112,'sack')
        bar((-.25,.384,.874),(.44,.452,1.382),.042,'boot')
        bar((.368,.45,1.332),(.484,.46,1.421),.068,'iron',6,.116)
        rings('fire',(1.387,.079,.086,.475,.46),(1.54,.133,.11,.5,.46),
              (1.79,.009,.01,.594,.46),n=6)
        rings('gold',(1.397,.066,.057,.475,.51),(1.504,.091,.084,.503,.52),
              (1.67,.009,.01,.467,.51),n=6)
    elif i==1:
        rings('leather',(1.592,.441,.421,0,.055),(1.68,.19,.2,0,.055),(1.943,.026,.024,0,.025))
        rings('cord',(1.271,.021,.031,0,.324),(1.55,.186,.133,0,.198),(1.615,.179,.125,0,.178),n=6)
        for s in (-1,1):
            bar((s*.025,.313,1.49),(s*.133,.267,1.549),.023,'shadow',4)
        c.joint='spine'
        rings('boot',(.239,.439,.147,0,-.188),(1.324,.33,.144,0,-.116))
        for s in (-1,1):
            rings('tag',(1.109,.202,.195,s*.302,.054),(1.316,.163,.173,s*.273,.036),n=6)
            c.coil((s*.161,.44,.897),.149,.029,'XZ')
        bar((-.22,.435,1.075),(.22,.435,1.075),.029,'iron')
    elif i==2:
        rings('copper',(1.346,.233,.122,0,-.042),(1.641,.24,.199,0,.028),(1.759,.124,.112,.04,.016))
        bar((.114,.175,1.699),(-.186,.234,1.534),.093,'copper',6,.03)
        rings('gold',(1.522,.02,.02,.191,.125),(1.727,.084,.039,.257,.084),
              (1.871,.005,.005,.37,.042),n=5)
        for s in (-1,1):
            c.coil((s*.177,.123,1.415),.049,.013,'XZ')
        c.joint='hips'
        rings('wool',(.275,.301,.208,0,-.056),(.787,.22,.2))
        c.joint='spine'
        for s in (-1,1):
            bar((s*.216,.175,1.308),(0,.241,.919),.021,'gold')
        # Folding fan
        for j in range(-4,5):
            tip=(j*.079,.448,1.278-.009*j*j)
            bar((0,.448,.94),tip,.017,'red',4,.061)
            disc(tip[0],.501,tip[2],.017,'gold',n=4)
    else:
        rings('edge',(1.297,.242,.136,0,-.026),(1.65,.222,.19,0,.036))
        rings('fold',(1.57,.221,.22,0,.052),(1.677,.242,.232,0,.027),(1.792,.144,.148,.064,-.01))
        bar((.189,.04,1.632),(.372,-.124,1.372),.071,'teal',6,.107)
        bar((0,.253,1.411),(-.218,.353,1.38),.016,'boot')
        bar((-.218,.353,1.344),(-.218,.353,1.468),.042,'leather',6,.057)
        c.joint='spine'
        for r in (.241,.183,.129):
            c.coil((0,.432,.938),r,.033,'XZ')
        c.joint='hips'
        rings('wool',(.409,.391,.261),(.802,.326,.207))
        rings('fold',(.464,.391,.261),(.53,.383,.257))


if sys.argv[-1]=='batch2':
    build(second,outsiders,2)
