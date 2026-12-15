"""Run with blender -b --factory-startup -P zone_furniture_extra.py."""
import sys
from pathlib import Path
from math import pi, cos, sin

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

rooms = b.OUT.parent
b.oak = b.material("Ash timber", "796451")
b.dark = b.material("Smoked ash", "493D38")
b.teal = b.material("Madder wool", "933F3C")
b.fold = b.material("Madder folds", "602933")
b.bunk("b", (0,0,0), 0)

# Octagonal coopered stool with splayed legs and cross stretchers.
b.OUT = rooms / "cellar_kitchen"
wood = b.material("Oak boards", "79503B")
iron = b.material("Forged iron", "38383C")
for i in range(4):
    x,y = b.circle(1,4)[i]
    u,v = .31*(x-y),.31*(x+y)
    b.rod((u,v,.035),(.76*u,.76*v,.445),.07,b.dark,8)
    b.disc(u,v,.035,.078,.07,iron,8,b.I)
    b.rod((u*.91,v*.91,.18),(-v*.91,u*.91,.18),.031,wood)
    b.disc(u*.76,v*.76,.524,.026,.008,iron,6,b.I)
b.disc(0,0,.411,.428,.058,b.dark,8,b.I)
b.disc(0,0,.446,.489,.036,iron,8,b.I)
for i,(y0,y1,w0,w1) in enumerate([
        (-.5,-.21,.207,.497),(-.206,.206,.5,.5),(.21,.5,.497,.207)]):
    b.solid((0,0,.493),[(-w0,y0),(w0,y0),(w1,y1),(-w1,y1)],.062,
            wood if i != 1 else b.oak)
b.export("stool",(0,0,0))

# Short stave tank, two patinated bands and a separate fill surface.
b.OUT = rooms / "lamp_cistern"
oil = b.material("Lamp oil", "211B15")
brass = b.material("Aged brass", "B28B50")
for z in (.845,.24):
    b.disc(0,0,z,.411,.018,oil,12,b.I)
    for i in range(4):
        b.solid((0,0,z+.01),[(r*cos(i+a),r*sin(i+a)) for r,a in
                [(.21,0),(.242,.13),(.235,.51),(.213,.24)]],.002,brass)
    if z > .8:
        b.part("OilFull")
band = b.material("Oxidised hoops", "4F8A7B")
for i in range(12):
    a,c = i*pi/6,(i+1)*pi/6
    for z,r,h,m,gap in [(.53,.46,.8,[wood,b.dark,wood][i%3],.004),
                        (.25,.48,.085,band,0),
                        (.819,.48,.085,band,0)]:
        b.solid((0,0,z),[(s*cos(t),s*sin(t)) for s,t in
                [(r-.055,a+gap),(r,a+gap),(r,c-gap),(r-.055,c-gap)]],h,m)
        if not gap:
            b.rod((.46*cos(a),.46*sin(a),z),(.5*cos(a),.5*sin(a),z),.019,brass,5)
b.disc(0,0,.14,.45,.08,b.dark,12,b.I)
for x in (-.24,.24):
    b.box(x,0,.057,.125,.62,.114,b.dark,.018)
b.disc(0,.455,.39,.071,.05,iron)
b.disc(0,.48,.39,.031,.04,brass,8)
b.rod((0,.47,.39),(0,.47,.51),.016,brass)
b.rod((-.08,.47,.51),(.08,.47,.51),.021,brass)
b.export("oil_tank_small",(0,0,0))
