"""Blender 5.3 -b --factory-startup -P room_upgrades.py -- 2 (or 3)."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b
from bone_bunks import (box, panel, disc, rod, taper, skull, gold, black, teal,
                        paper, dark, oak, edge, slate, red, rope, I, Matrix,
                        Vector, bpy, scene, pi, sin, cos)

tier = int(sys.argv[-1])
rooms = b.OUT.parent
order = "guildmasters_table bone_bunks cellar_kitchen fences_hoard holding_cells cartographers_crypt watchers_nook long_table crown_and_rat".split()
trim = edge if tier == 2 else gold
pair = (-1, 1)
view = Vector((5,10,6)).to_track_quat('Z','Y')
count = 0


def save(name, width=1):
    global count
    b.OUT = rooms / order[count//2]
    points = b.verts + [v for _,vs,_,_ in b.parts for v in vs]
    for axis, limit in enumerate((width,1)):
        coords = [v[axis] for v in points]
        assert max(coords)-min(coords) <= limit+.0001, name
    col, row = count%6, count//6
    pos = view @ Vector(((col-2.5)*2.65,(1-row)*2.85-.71,0))
    b.export(f"tier{tier}_{name}",pos)
    count += 1


def top(x,y,z,r,h,m,n=10):
    disc(x,y,z,r,h,m,n,I)


def bench(w=1,h=.8):
    for s in pair:
        for t in pair:
            x,y = s*(w/2-.13),t*.29
            box(x,y,h/2,.12,.12,h,dark,.02)
            box(x,y,.11,.14,.14,.09,trim)
        box(0,s*.29,h-.17,w-.09,.09,.15,oak)
        for x in pair:
            disc(x*(w/2-.13),s*.34,h-.17,.034,.023,trim,6)
    for i in range(-2,3):
        box(0,i*.17,h-.05,w-.02,.165,.1,oak if i%2 else dark,.025)


def board(w=1,h=1.65):
    panel(0,-.15,h-.55,w-.14,1,.11,dark,.06)
    for s in pair:
        x=s*(w/2-.08)
        box(x,-.15,h/2,.13,.15,h,oak,.02)
        box(x,0,.07,.16,.74,.14,dark,.03)
        box(x,-.15,h-.06,.15,.17,.09,trim)
        rod((x,.29,.1),(x,-.1,.55),.042,edge)
    for z in (h-.07,h-1.03):
        box(0,-.14,z,w,.18,.1,trim,.03)


def chart(x,y,z,wall=False):
    rot = b.front if wall else I
    def mark(u,v,d,w,h,m,a=0):
        p = Vector((x,y,z))+rot@Vector((u,v,d))
        box(*p,w,h,.012,m,0,rot@Matrix.Rotation(a,3,'Z'))
    mark(0,0,0,.76,.72,paper)
    for i in range(5):
        mark(.12*sin(i*1.4),(i-2)*.125,.008,.065,.21,teal,(-1,1,1,-1,-1)[i]*.78)
    for u,v in [(-.21,.18),(.24,-.22),(.14,.08)]:
        mark(u,v,.025,.095,.095,red,.78)
    for s in pair:
        mark(s*.36,0,.018,.044,.76,rope)


def books(x,y,z,n=3):
    for i in range(n):
        rot=Matrix.Rotation(.17*(-1)**i,3,'Z')
        for dz,h,m in [(.04,.056,paper),(.01,.02,dark),(.07,.02,[teal,red,oak][i%3])]:
            box(x,y,z+i*.08+dz,.34,.24,h,m,0,rot)


def bars(w,h):
    for z in (.08,h-.08):
        box(0,0,z,w,.85,.16,slate,.055)
        box(0,0,z,w+.015,.87,.045,trim,.05)
    for s in pair:
        for i in range(5):
            top(s*(w/2-.07),.18*(i-2),h/2,.042,h-.12,edge,6)
    for i in range(-5,6):
        x=i*w/12
        top(x,-.36,h/2,.03,h-.12,edge,6)
        if abs(i)>1:
            top(x,.36,h/2,.032,h-.12,edge,6)


def keg(x,y,z,r=.29):
    taper(x,y,z,r*.82,.36,oak,r,12)
    taper(x,y,z+.36,r,.36,oak,r*.82,12)
    for dz in (.09,.36,.63):
        top(x,y,z+dz,r*(1.03 if dz==.36 else .91),.066,trim,12)
    disc(x,y+r,z+.23,.052,.15,gold,8)


def bed(z):
    box(0,0,z,1.96,.9,.12,oak,.04)
    box(0,0,z+.119,1.86,.81,.13,b.ink,.06)
    box(-.65,0,z+.22,.39,.68,.12,paper,.055)
    box(.35,0,z+.19,1.09,.85,.08,teal,.03)
    for x in (-.14,.75,.82):
        box(x,0,z+.235,.033,.842,.015,rope)


def second():
    board()
    chart(0,-.082,1.1,True)
    save("map_wall")
    board()
    for i in range(3):
        for j in range(2):
            x,z=.25*(i-1),.89+j*.42
            panel(x,-.08,z,.2,.32,.02,paper)
            disc(x,-.055,z+.045,.065,.04,slate,7)
            panel(x,-.05,z-.056,.145,.06,.03,teal,.02)
            disc(x,-.05,z+.135,.021,.04,red,6)
    save("informant_board")

    for s in pair:
        for t in pair:
            box(s*.94,t*.43,.88,.11,.11,1.76,dark,.019)
            top(s*.94,t*.43,1.75,.059,.08,trim,8)
    for z in (.33,1.32):
        bed(z)
    for x in (.22,.61):
        box(x,.46,.77,.06,.076,1.54,oak)
    for i in range(5):
        box(.415,.463,.19+i*.28,.39,.065,.06,rope)
    save("double_bunk",2)
    bench(1,.52)
    for i in range(3):
        box(0,0,.6+i*.154,.78,.65,.15,[teal,b.ink,teal][i],.07)
    for x in (-.24,.24):
        box(x,0,.75,.062,.67,.48,rope)
    skull(0,.32,.755)
    save("recovery_linens")

    top(0,0,.12,.46,.24,slate)
    for i,(x,y) in enumerate(b.circle(.37,9)):
        taper(x,y,.24,.081,.24,b.fire if i%2 else red)
    taper(0,0,.35,.32,.36,edge,.44,12)
    top(0,0,.71,.46,.08,black,12)
    top(0,0,.755,.405,.02,red)
    for x,y in b.circle(.24,7):
        top(x,y,.772,.05,.032,rope,5)
    rod((0,0,.76),(.38,0,1.25),.031,oak)
    save("stew_cauldron")
    bench(2)
    for x in (-.69,-.23,.23,.69):
        for y in (-.22,.22):
            taper(x,y,.8,.1,.135,oak,.19,9)
            top(x,y,.94,.159,.014,red,9)
    save("stew_counter",2)

    panel(0,0,1,.98,2,.22,slate,.115)
    panel(0,.118,1,.81,1.82,.08,edge,.1)
    for z in (.36,1,1.64):
        panel(0,.19,z,.94,.13,.09,black)
        for x in (-.36,.36):
            disc(x,.24,z,.041,.03,rope,6)
    for r,y,m in [(.34,.24,slate),(.29,.28,teal),(.24,.32,black),(.1,.37,gold)]:
        disc(0,y,1,r,.06,m)
    for x,z in b.circle(.27,6):
        rod((0,.369,1),(x,.369,1+z),.027,rope)
    save("vault_door")
    for z in (0,.55):
        box(0,0,z+.27,.92,.73,.54,oak,.05)
        box(0,0,z+.39,.936,.746,.045,dark)
        for x in (-.31,.31):
            box(x,0,z+.27,.093,.77,.55,edge)
        panel(0,.39,z+.35,.15,.18,.05,gold,.03)
        disc(0,.42,z+.36,.035,.02,black)
    save("stacked_chests")

    bed(.21)
    for s in pair:
        box(s*.76,0,.075,.16,.79,.15,edge)
        for t in pair:
            top(s*.92,t*.4,.31,.058,.62,edge)
    save("raised_cot",2)
    bars(.96,1.94)
    box(0,.36,1,.5,.095,1.72,dark)
    for z in (.42,1.46):
        panel(0,.42,z,.73,.1,.05,edge)
    panel(.14,.43,.98,.16,.2,.06,rope)
    save("barred_cell_door")

    bench(2)
    for x in (-.49,.49):
        chart(x,0,.81)
        top(x+.31,.29,.881,.044,.13,black)
    save("paired_research_desk",2)
    board()
    for z in (.32,.8,1.28):
        box(0,.1,z,.92,.54,.07,oak)
        for i in range(-2,3):
            rod((i*.16,-.06,z+.12),(i*.16,.36,z+.12),.074,paper,8)
            disc(i*.16,.364,z+.12,.043,.01,dark,8)
    save("scroll_rack")

    bench(1,.68)
    for x in (-.35,.35):
        box(x,-.32,.99,.09,.1,.72,dark)
    for z in (.95,1.18):
        panel(0,-.32,z,.8,.19,.11,oak)
    box(0,0,.725,.8,.62,.09,teal,.04)
    save("lookout_seat")
    bench()
    books(-.22,0,.8)
    rod((.17,0,.8),(.17,0,1.32),.04,edge)
    disc(.17,0,1.38,.26,.075,rope)
    disc(.17,.044,1.38,.218,.024,teal)
    disc(.24,.06,1.45,.062,.012,paper,7)
    save("vetting_lens")

    bench(2)
    for x in (-.49,.49):
        chart(x,0,.81)
        for y in (-.18,0,.18):
            taper(x-.22,y,.82,.06,.13,red,.03)
            top(x-.22,y,.97,.042,.068,rope)
    save("dual_heist_table",2)
    board()
    for i in range(5):
        z=.75+i*.17
        panel(0,-.052,z,.74,.046,.062,rope)
        for j in range(i+1):
            disc(.27-j*.13,.008,z,.065,.086,teal if i<3 else red,8)
    save("suspicion_forecast")

    bench(2,.51)
    for x in (-.55,0,.55):
        keg(x,0,.51,.26)
    save("ale_rack",2)
    top(0,0,.09,.38,.18,dark)
    top(0,0,.45,.13,.74,oak)
    top(0,0,.84,.49,.13,oak)
    top(0,0,.915,.42,.03,teal)
    for x,y in ((-.16,.1),(.08,-.11),(.2,.13)):
        box(x,y,1,.138,.138,.14,paper,.015)
        for u in (-.033,.033):
            top(x+u,y+u,1.072,.014,.006,black,6)
    save("dice_stand")


def preview():
    assert count == 18
    scene.world = bpy.data.worlds.new("Crypt")
    scene.world.color = (.034,.028,.038)
    for pos,power,color in [((6,6,9),2700,(1,.79,.57)),((-6,4,5),1550,(.73,.84,1)),((0,-6,7),2200,(1,.79,.52))]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        lamp=bpy.context.object
        lamp.data.energy,lamp.data.size,lamp.data.color=power,10,color
        lamp.rotation_euler=Vector(pos).to_track_quat('Z','Y').to_euler()
    bpy.ops.object.camera_add(location=view@Vector((0,0,22)),rotation=view.to_euler())
    scene.camera=bpy.context.object
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=16
    scene.render.engine='CYCLES'
    scene.cycles.samples=5
    scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=2048,1152
    scene.render.resolution_percentage=100
    scene.render.filepath=str(rooms/f"tier{tier}_preview.png")
    bpy.ops.render.render(write_still=True)


if tier == 2:
    second()
    preview()


def bell(x,y,z,r):
    taper(x,y,z,r,.08,gold,r*.81,12)
    taper(x,y,z+.08,r*.81,.35,gold,r*.42,12)
    top(x,y,z+.455,.06,.11,dark)
    top(x,y,z-.03,.054,.1,rope)


def third():
    bench(2)
    chart(0,0,.81)
    for x in (-.65,0,.65):
        box(x,-.365,1.04,.05,.05,.51,gold)
        panel(x,-.36,1.17,.34,.21,.04,teal,.03)
        disc(x,-.33,1.17,.068,.03,gold,4)
    for x in (-.63,.63):
        books(x,.1,.8)
    save("war_room_table",2)
    for s in pair:
        box(s*.38,0,.74,.12,.18,1.48,oak,.025)
        box(s*.38,0,.08,.17,.74,.16,dark,.03)
        top(s*.38,0,1.54,.075,.13,gold)
    box(0,0,1.42,.98,.21,.13,dark)
    bell(0,0,.9,.31)
    rod((0,0,.88),(0,.16,.34),.024,rope)
    taper(0,.16,.19,.075,.17,rope,.03)
    save("recall_bell")

    bed(.32)
    for s in pair:
        for t in pair:
            box(s*.94,t*.43,.86,.1,.1,1.72,dark)
            top(s*.94,t*.43,1.71,.059,.08,gold)
        box(0,s*.43,1.6,1.97,.1,.12,oak)
        for i in range(4):
            box(s*(.86-i*.092),.395,1,.107,.096+i%2*.07,1.14,teal if i%2 else b.ink)
        box(s*.72,.4,.84,.4,.18,.06,gold)
    box(0,-.38,1,1.84,.08,1.18,teal)
    save("private_nook",2)
    board(2,1.86)
    for i in range(13):
        x=(i-6)*.14
        box(x,-.07,.91,.144,.19 if i%2 else .13,1.73,teal if i%2 else b.dark)
        box(x,-.07,.13,.144,.21,.065,gold)
    skull(0,.051,1.58)
    save("privacy_screen",2)

    bench(2)
    box(0,0,.816,1.89,.54,.032,red)
    for x in (-.58,0,.58):
        top(x,0,.85,.284,.04,gold)
        for y in (-.11,.11):
            rod((x-.145,y,.96),(x+.145,y,.96),.099,rope,8)
        for y in (-.36,.36):
            taper(x,y,.8,.05,.16,gold,.085)
            top(x,y,.965,.067,.012,red)
    save("feast_table",2)
    top(0,0,.08,.33,.16,slate)
    top(0,0,.58,.08,1.02,gold)
    for i,z in enumerate((.39,.74,1.09)):
        r=.47-.08*i
        top(0,0,z,r,.064,gold)
        top(0,0,z+.036,r-.028,.016,dark)
        for j,(x,y) in enumerate(b.circle(r-.129,7 if not i else 5)):
            taper(x,y,z+.044,.069,.081,red if j%2 else rope,.096,7)
            taper(x,y,z+.125,.096,.069,red if j%2 else rope,.035,7)
    save("feast_stand")

    bars(1.91,2)
    box(0,0,.51,1.81,.67,.7,dark)
    box(0,.04,.89,1.93,.81,.082,oak)
    for x in (-.57,.57):
        panel(x,.39,1.02,.57,.19,.055,gold,.025)
    for x in (-.22,0,.22):
        top(x,.19,.99,.077,.12,gold)
    taper(0,0,1.69,.14,.17,gold,.06)
    save("appraisal_cage",2)
    box(0,0,.61,.92,.8,1.22,slate,.06)
    for z in (.1,1.12):
        box(0,0,z,.98,.86,.105,gold,.054)
    panel(0,.422,.61,.8,.86,.08,edge,.07)
    for r,y,m,n in [(.32,.47,gold,4),(.21,.49,black,8),(.116,.515,teal,6)]:
        disc(0,y,.61,r,.04,m,n)
    save("treasure_safe")

    bench(2)
    books(-.59,0,.8,5)
    chart(0,0,.812)
    b.candles([(.62,0,.8,.075,.47),(.78,.15,.8,.056,.32)])
    save("ransom_desk",2)
    board()
    for x in (-.23,0,.23):
        disc(x,0,1.35,.063,.18,gold,7)
        for j,(u,v) in enumerate(b.circle(.089,8)):
            a,c=b.circle(.089,8)[(j+1)%8]
            rod((x+u,.09,1.26+v),(x+a,.09,1.26+c),.018,rope)
        panel(x,.09,.999,.04,.36,.044,gold)
        for z in (.84,.93):
            panel(x+.043,.09,z,.09,.044,.044,gold)
    skull(0,0,.68)
    save("warden_key_rack")

    bench(2)
    chart(-.38,0,.81)
    books(.67,.12,.8,5)
    for x in (.14,.36):
        top(x,-.2,.865,.087,.13,teal)
        rod((x,-.2,.91),(x+.094,-.28,1.29),.017,paper)
    save("second_research_station",2)
    top(0,0,.06,.41,.12,dark)
    taper(0,0,.12,.21,.72,oak,.088)
    top(0,0,.82,.26,.08,gold)
    for i in range(6):
        a=i*pi/6
        taper(0,0,1.24-.38*cos(a),max(.003,.38*sin(a)),.38*(cos(a)-cos(a+pi/6)),teal,max(.003,.38*sin(a+pi/6)),12)
    for rot in (I,b.front):
        ring=[Vector((0,0,1.24))+rot@Vector((x,y,0)) for x,y in b.circle(.409,16)]
        for p,q in zip(ring,ring[1:]+ring[:1]):
            rod(p,q,.029,gold)
    save("research_globe")

    for i in range(6):
        for j in range(5):
            x=(j-2)*.396
            if i in (2,3) and j in (1,3):
                continue
            box(x,0,.13+i*.26,.39,.46,.252,edge if (i+j)%3 else slate,.029)
    for x in (-.396,.396):
        for z in (.52,1.04):
            box(x,0,z,.49,.57,.068,gold)
        for s in pair:
            box(x+s*.168,0,.78,.067,.47,.47,black)
    box(0,0,1.61,2,.57,.11,dark,.04)
    save("murder_holes",2)
    top(0,0,.09,.38,.18,slate)
    top(0,0,.91,.1,1.58,oak)
    for z in (.28,.98,1.63):
        top(0,0,z,.14,.095,gold)
    box(0,.16,1.69,.17,.64,.12,dark)
    bell(0,.287,1.15,.19)
    panel(0,.13,.69,.37,.58,.05,red,.07)
    disc(0,.17,.69,.136,.04,gold,4)
    save("warning_bell")

    board(2)
    for x in (-.59,0,.59):
        panel(x,-.062,1.1,.51,.78,.04,paper,.03)
        for i in range(4):
            panel(x,-.03,1.09-i*.092,.33-i*.04,.027,.03,dark)
        disc(x,-.026,1.31,.112,.055,teal,6)
        disc(x,.008,1.31,.063,.026,gold,4)
    save("three_heist_board",2)
    bench(2)
    for i in range(5):
        x=(i-2)*.38
        top(x,0,.85,.166,.1,gold if i%2==0 else slate)
        taper(x,0,.9,.155,.26,teal if i%2==0 else red,.067)
        taper(x,0,1.16,.117,.18,dark,.021)
        disc(x,.087,1.197,.078,.076,black,7)
    save("crew_suggestion_table",2)

    bench(2)
    box(0,.1,.82,1.95,.55,.04,teal)
    for x in (-.58,0,.58):
        keg(x,-.22,.8,.212)
        for u in (-.13,.13):
            taper(x+u,.27,.84,.07,.18,gold,.093)
            top(x+u,.27,1.02,.084,.027,paper)
    for v in b.verts:
        v.z *= .9
    save("ale_bar",2)
    top(0,0,.09,.41,.18,dark)
    taper(0,0,.18,.25,.51,oak,.114)
    top(0,0,.71,.49,.11,gold,8)
    top(0,0,.775,.456,.04,teal,8)
    for x,y in b.circle(.34,6):
        top(x,y,.856,.063,.124,gold,8)
    for x in (-.12,.12):
        box(x,0,.88,.17,.17,.17,paper,.02)
        for u in (-.04,.04):
            for v in (-.04,.04):
                top(x+u,v,.969,.016,.009,black,6)
    save("high_stakes_dice",1)


if tier == 3:
    third()
    preview()
