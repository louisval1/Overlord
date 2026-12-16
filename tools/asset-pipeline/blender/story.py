"""Blender 5.3 -b --factory-startup -P story.py -- first"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
assert sys.argv[-1] in ('first','second')
from arrivals import c, rings, disc, bar, save, views, BASE, STEPS

c.OUT = BASE / 'story'


def figure(unit, step):
    captain = unit == 'brannock_dree'
    c.palette.update(gold='E0A84A', skin='C38258', red='8A3B2E',
                     hair='934423' if captain else 'C4B5A1',
                     coat='424651' if captain else '30524B')
    if captain:
        c.palette.update(plume='CFE3F0')
    sabine = unit == 'sabine_lorne'
    if sabine:
        c.palette.update(hair='30262C',coat='35313C',fold='492E34')
    width = .333 if captain else .186 if sabine else .228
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
    rings('coat',(.56,width+.07,.26),(.86,width,.22))
    c.joint='spine'
    depth=.305 if captain else .197
    rings('coat',(.76,width,.225),(.99,width+.03,depth),(1.29,width+.04,.223),(1.38,.16,.13))
    rings('shadow',(.784,width+.035,.25),(.87,width+.04,depth))
    disc(0,depth-.012,.834,.063,'gold',.033,4)
    rings('red' if captain else 'shadow',(1.28,.203,.19),(1.431,.266,.208))
    rings('gold',(1.418,.267,.21),(1.435,.271,.213))
    for s,side in c.SIDES:
        c.joint='spine'
        bar((s*.232,.127,1.32),(0,.252,1.11),.023,'gold')
        x=s*(width+.084)
        elbow=(x,.014,.987)
        hand=(x,.132-step*s*.154,.72)
        c.joint='arm'+side
        bar((s*width,0,1.27),elbow,.146,'coat',8,.098)
        rings('iron' if captain else 'fold',(1.144,.182,.203,x*.88),(1.31,.161,.174,x*.82),(1.365,.084,.101,x*.76))
        bar((x*.88,0,1.142),(x*.88,0,1.17),.188,'brass')
        c.joint='forearm'+side
        bar(elbow,hand,.11,'gold' if sabine else 'shadow',7,.079)
        bar(hand,(x,hand[1]*.77,.786),.093,'brass')
        c.joint='hand'+side
        bar(hand,(x,hand[1]+.026,.612),.082,'gold' if sabine else 'leather',7, .067)
    c.joint='spine'
    disc(0,.24,1.108,.085,'gold',.036,6)
    disc(0,.273,1.108,.048,'red' if captain else 'teal',.018,4)
    c.joint='head'
    r=.215 if captain else .172
    rings('skin',(1.36,r*.57,.115,0,.129),(1.478,r,.188,0,.091),(1.674,r,.17,0,.064))
    for s in [-1,1]:
        disc(s*.074,.25,1.536,.021,'shadow')
        bar((s*.037,.264,1.572),(s*.121,.224,1.59),.018,'hair')
    bar((0,.256,1.55),(0,.322,1.485),.033,'skin',5,.024)
    if captain:
        for s in [-1,1]:
            bar((0,.291,1.463),(s*.117,.249,1.436),.04,'hair',6,.026)
            bar((s*.117,.249,1.436),(s*.179,.214,1.49),.029,'hair',6,.004)
        rings('slate',(1.604,.32,.304,0,.059),(1.649,.242,.234,0,.059),(1.802,.127,.142))
        rings('brass',(1.645,.25,.245,0,.059),(1.697,.219,.216,0,.035))
        disc(0,.27,1.68,.06,'gold',.032,4)
        bar((0,0,1.766),(0,-.193,1.889),.059,'plume',7,.098)
        bar((0,-.193,1.889),(0,-.419,1.693),.098,'plume',7,.017)
    else:
        rings('hair',(1.42,.149,.119,0,-.041),(1.61,.202,.198,0,.044),
              (1.746,.211,.192,0,.053),(1.8,.111,.13,.049,.024))
        for s in [-1,1]:
            bar((s*.145,.132,1.68),(s*.173,.104,1.485),.073,'hair',6,.013)
    if sabine:
        for s in [-1,1]:
            bar((s*.128,.113,1.703),(s*.22,.045,1.406),.1,'hair',7,.066)
            bar((s*.178,.177,1.49),(s*.178,.177,1.39),.028,'gold',4,.006)
        c.joint='spine'
        bar((-.241,.143,1.29),(.157,.212,.866),.047,'red',4)
        rings('shadow',(.54,.291,.104,0,-.188),(1.27,.25,.095,0,-.131))
    scale=1.8/max(v.z for v in c.verts)
    for v in c.verts:
        v.z*=scale


batch=sys.argv[-1]
units=['corvane_pell','brannock_dree'] if batch=='first' else ['sabine_lorne']
for row,unit in enumerate(units):
    for j,(state,step) in enumerate(zip(STEPS,[0,1,-1])):
        c.reset()
        figure(unit,step)
        save(unit,state,c.OUT,5*row+j,[0,42,-60][j])
        if not step:
            for col,angle in [(3,130),(4,180)]:
                views.append((5*row+col,angle,*views[-1][2:]))
if batch=='second':
    for i,(angle,index) in enumerate([(90,1),(0,2),(28,0),(-35,1),(-90,2)]):
        views.append((5+i,angle,*views[index][2:]))
c.preview(views,f'story-{batch}.png',True)

