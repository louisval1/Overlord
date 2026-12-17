"""AR-114. Blender -b --factory-startup -t 8 --python-exit-code 1 -P s2_traps.py
Append -- sheets to preview exported files in the system temp directory.
Pose scaffolds from undercroft_065 and traps_m45, brushwork from s2_rooms.
"""
import json, struct, subprocess, sys, tempfile
from pathlib import Path
from math import pi, sin, cos, radians
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
BASE = "0917ea98117b65096494df2b1521927a8196dd96"
palette = "301935 665179  99869e d7b29a a74622 cb6327 e98a35 eeaa57 d61929 ffdc98 ed8015 ffb821 38ad97 67e7ba ffb222 c47b41".split()
def daubs(seed):
    """Layer soft, overlapping filbert marks with a slightly scalloped belly."""
    rng = np.random.default_rng(seed)
    field = np.zeros((256,256),'f')
    for radius,count,opacity in ((86,26,.88),(46,72,.54),(23,190,.31),(11,480,.15)):
        for _ in range(count):
            x,y = rng.integers(-10,266,2)
            r = int(radius*rng.uniform(.64,1.3))
            patch = np.s_[max(0,y-r):y+r+1,max(0,x-r):x+r+1]
            if x+r<=0 or y+r<=0:
                continue
            dy,dx = np.ogrid[max(-y,-r):min(256-y,r+1),max(-x,-r):min(256-x,r+1)]
            a = rng.uniform(-pi,pi)
            u = (dx*cos(a)+dy*sin(a))/r
            v = (dy*cos(a)-dx*sin(a))/r*rng.uniform(1.25,2.15)
            d = u*u+(v+.14*np.sin(4*u))**2+.065*np.cos(11*v+u)
            alpha = opacity*np.clip((1-d)*2.4,0,1)
            field[patch] += alpha*(rng.uniform(-1,1)-field[patch])
    return np.clip((field-field.mean())/field.std(),-2.3,2.3)


def atlas():
    # Lay the brush marks over a plum ground. Keep the S2 library as subtle tooth.
    y,x = np.indices((256,256))/255
    out = np.ones((1024,1024,4),'f')
    glow = np.zeros_like(out)
    glow[:,:,3] = 1
    fields = {}
    for i,hexcode in enumerate(palette):
        kind = 'leather metal rock rock timber timber timber leather cloth wax metal metal metal rock wax cloth'.split()[i]
        if kind not in fields:
            img = bpy.data.images.load(str(ROOT/f'assets/textures/s2/{kind}_a_albedo.png'))
            img.scale(512,512)
            a = np.empty(512*512*4,'f')
            img.pixels.foreach_get(a)
            a = a.reshape(512,512,4)[:,:,:3].mean(2)**.45
            fields[kind] = np.clip((a-a.mean())/a.std(),-2,2)
        t = fields[kind][(i%2)*256:][:256,(i//2%2)*256:][:,:256]
        broad = daubs(1120+i)
        cool = daubs(2120+i)
        calm = .38 if i in (13,15) else 1
        stroke = calm*(.082*broad+.017*t)
        light = .73+.32*y+.13*x+stroke
        if i in (4,5,6):
            light += .052*np.sin(10*y+1.5*np.sin(5*x+i)+.55*cool)
        if i==8:
            light += .083*np.sin(15*x+2*y+.36*cool)
        if i in (10,11,12,2):
            light += .22*np.exp(-((y-.69+.06*cool)/.15)**2)
        # Round over each edge with an irregular band of reflected amber.
        edge = np.minimum.reduce([x,y,1-x,1-y])
        rim = np.exp(-((edge-.045+.009*broad)/.047)**2)
        rim *= (.28+.75*np.maximum(x,y)) * (.56+.15*cool)*calm
        base = np.array(list(bytes.fromhex(hexcode)))
        rgb = base*light[:,:,None]
        shade = np.clip(1.02-light+.06*cool,0,.56)
        rgb += shade[:,:,None]*[-38,-17,48]
        rgb += (cool*calm)[:,:,None]*[9,3,-10]
        rgb += (rim+.94*np.maximum(light-1.01,0))[:,:,None]*[106,73,29]
        if i in (10,11):
            # Little pools of reflected light with a bright four-point core.
            for px,py in ((.25,.73),(.68,.44),(.86,.82)):
                dx,dy=abs(x-px),abs(y-py)
                star=np.exp(-((dx**.62+dy**.62)/.188)**2)
                rgb += star[:,:,None]*[190,213,245]
        if i==14:
            core=np.exp(-((x-.5)/.36)**2-((y-.44)/.42)**2)
            rgb=np.stack([255+0*x,74+145*core+18*broad,5+86*core],2)
        tile = np.s_[i//4*256:i//4*256+256,i%4*256:i%4*256+256]
        out[tile][:,:,:3] = np.clip(rgb/255,0,1)**2.2
        if i==13:
            out[tile][:,:,3] = .51
        if i==14:
            glow[tile] = out[tile]
        if i==13: glow[tile][:,:,:3] = out[tile][:,:,:3]*.48
        if i==11:
            glow[tile][:,:,:3] = out[tile][:,:,:3]*.085
    def png(data):
        import zlib
        def chunk(tag,raw):
            return struct.pack('>I',len(raw))+tag+raw+struct.pack('>I',zlib.crc32(tag+raw))
        data[:,:,:3] **= (1/2.2)
        # Store straight alpha, even for the water swatch.
        pixels = np.round(data[::-1]*255).astype('u1')
        # PNG Sub filtering preserves smooth gradients at lower package cost.
        pixels[:,1:] = pixels[:,1:] - pixels[:,:-1]
        scan = b''.join(b'\1'+row.tobytes() for row in pixels)
        return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,6,0,0,0))
                +chunk(b'IDAT',zlib.compress(scan))+chunk(b'IEND',b''))
    def swatches(used):
        copy=out.copy()
        for i in set(range(16))-used:
            copy[i//4*256:i//4*256+256,i%4*256:i%4*256+256]=[0,0,0,1]
        return png(copy)
    return swatches,png(glow)


def unpack(data):
    n = struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:20+n]),data[28+n:]


def read(g,b,index):
    a = g['accessors'][index]
    v = g['bufferViews'][a['bufferView']]
    dtype = {5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    return np.frombuffer(b,dtype,offset=v.get('byteOffset',0)+a.get('byteOffset',0),
        count=a['count']*dict(SCALAR=1,VEC3=3,VEC2=2,VEC4=4)[a['type']]).reshape(a['count'],-1)


joint = None
def raw_loft(rows, mat, n=8, transform=Matrix.Identity(4)):
    """Closed elliptical sections (height, radii, centre x/y)."""
    start = len(verts)
    for k, (z, rx, ry, x, y) in enumerate(rows):
        for i in range(n):
            a = (i+.5)*2*pi/n
            verts.append(transform @ Vector((x+rx*cos(a), y+ry*sin(a), z)))
        if k:
            for i in range(n):
                a = start+(k-1)*n+i
                b = start+(k-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
    faces.extend([range(start+n-1,start-1,-1),range(len(verts)-n,len(verts))])
    colors.extend([mat]*(len(faces)-len(colors)))
    groups.setdefault(joint, []).extend(range(start,len(verts)))


def bar(a,b,r,mat,n=6,end=None):
    d = Vector(b)-Vector(a)
    m = Matrix.Translation(a) @ d.to_track_quat('Z','Y').to_matrix().to_4x4()
    loft([(0,r,r,0,0),(d.length,end or r,end or r,0,0)],mat,n,m)

def bell(sprung):
    for side in (-1,1):
        x = side*.403
        h = .64 if side == 1 else .34
        for z, top, radius, mat in [(0,h,.09,'wood'),(h,h+.016,.089,'cut'),
                                    (.01,.09,.105,'slate'),(.17,.24,.099,'hemp'),
                                    (.25,.28,.098,'red')]:
            bar((x,0,z),(x,0,top),radius,mat,8)
        if sprung:
            bar((x,0,.2),(x*.65,side*.06,.019),.014,'rope')
            bar((x*.65,side*.06,.019),(x*.18,side*.16,.014),.014,'rope')
    if not sprung:
        bar((-.41,0,.21),(.41,0,.21),.014,'rope')
    bar((.44,0,.596),(.08,0,.596),.052,'wood',4)
    bar((.41,0,.54),(.41,0,.64),.096,'rope',8)
    m = Matrix.Translation((.143,0,.596)) @ Matrix.Rotation(radians(41 if sprung else 0),4,'Y')
    def ring(rows,mat):
        loft([(z,r,r,0,0) for z,r in rows],mat,10,m)
    ring([(-.116,.023),(.04,.023)],'hemp')
    ring([(-.31,.153),(-.26,.117),(-.14,.091),(-.102,.055)],'bronze')
    ring([(-.32,.161),(-.288,.158)],'rim')
    ring([(-.197,.109),(-.176,.105)],'rim')
    ring([(-.325,.135),(-.319,.135)],'shadow')
    ring([(-.381,.027),(-.35,.047),(-.308,.024)],'iron')
    if sprung:
        for y in (-.045,.045):
            bar((.4,0,.59),(.35,y,.82),.045,'red',4,.013)


def net(sprung):
    import random
    rng = random.Random(29)
    if not sprung:
        for i in range(4):
            r = .22+.061*i
            points = [(r*cos(j*pi/6),r*sin(j*pi/6),.03) for j in range(13)]
            for a,b in zip(points,points[1:]):
                bar(a,b,.03,'hemp',4)
        loft([(0,.35,.34,0,0),(.061,.424,.421,0,0),(.116,.23,.25,0,0)],'straw',10)
        for i in range(85):
            t = i*2.4
            r = .34*(i/85)**.5
            x,y = r*cos(t),r*sin(t)
            a = t+rng.uniform(-1.6,1.6)
            dx,dy = .144*cos(a),.144*sin(a)
            z = .139-.15*r
            bar((x-dx,y-dy,z),(x+dx,y+dy,z+rng.uniform(-.05,.023)),
                rng.uniform(.012,.028),rng.choice(['pale','rope','straw']),3,.007)
        return

    def point(i,j):
        x,y = (i-4)*.118,(j-4)*.118
        return (x,y,.025+.275*(1-(x/.472)**2)*(1-(y/.472)**2))
    for i in range(9):
        edge = i in (0,8)
        for j in range(8):
            for swap in (True,False):
                def at(k):
                    return point(k,i) if swap else point(i,k)
                bar(at(j),at(j+1),.024 if edge else .016,
                    'hemp' if edge else 'rope',3)
    for i in (0,8):
        for j in (0,8):
            x,y,_ = point(i,j)
            x,y = x*.90,y*.90
            bar((x,y,0),(x,y,.085),.072,'iron',6,.056)
            bar((x,y,.05),(x,y,.073),.071,'red',6)


names = 'spike_pit dart_wall falling_net_weight oil_slick stuck_door whistle_pipe pressure_gong false_wall'.split()
sides = (-1,1)

def box(x,y,z,w,d,h,m):
    loft([(v,w*.707107,d*.707107,x,y) for v in (z,z+h)],m,4)

def disc(x,y,z,r,h,m,n=12):
    bar((x,y,z),(x,y,z+h),r,m,n)

def trap(i,s):
    box(0,0,0,.92,.92,.04,'slate')
    for x in sides:
        for y in sides:
            disc(.397*x,.397*y,.04,.032,.018,'gold',6)
    if i==0:
        box(0,0,.04,.74,.74,.02,'shadow')
        for a in sides:
            for j in range(-2,3):
                box(.405*a,.158*j,.04,.075,.15,.06,'red')
                box(.158*j,.405*a,.04,.15,.075,.06,'red')
        for x in (-.23,0,.23):
            for y in (-.23,0,.23):
                disc(x,y,.06,.105,.03,'iron',6)
                bar((x,y,.09),(x,y,.18+.29*s),.084,'stone',5,.004)
    elif i in (1,7):
        start=len(verts)
        for k in range(3):
            n=3+k%2
            for j in range(n):
                box(.84*((j+.5)/n-.5),0,.04+k*.15,.84/n-.009,.21,.143,
                    'red' if i==1 and k==1 else ('iron','slate')[(k+j)%2])
        box(0,0,.49,.89,.25,.055,'stone')
        if i==1:
            for x in (-.28,0,.28):
                for y,r,m in [(.14,.106,'bronze'),(.155,.077,'shadow'),(.17,.034,'gold')][:3-s]:
                    bar((x,.1,.27),(x,y,.27),r,m,8)
        else:
            for y,r,m in [(.14,.173,'teal'),(.15,.095,'gold')]:
                loft([(z,r,r,0,0) for z in (0,.04)],m,4,
                     Matrix.Translation((0,y,.27)) @ Matrix.Rotation(pi/2,4,'X') @ Matrix.Rotation(pi/4,4,'Z'))
            if s:
                for j in range(start,len(verts)):
                    verts[j]=Matrix.Rotation(pi/2,4,'Z') @ verts[j]
    elif i in (2,6):
        for a in sides:
            box(.34*a,0,.04,.08,.1,.52,'wood')
            box(.34*a,0,.04,.12,.14,.1,'teal')
            disc(.34*a,0,.54,.057,.04,'gold',8)
        box(0,0,.49,.85,.09,.065,'cut')
        if i==2:
            z=.25-.21*s
            loft([(z+h,r,r,0,0) for h,r in [(0,.22),(.14,.24),(.21,.17)]],'iron')
            disc(0,0,z+.07,.248,.05,'red',8)
            for a in sides:
                bar((.135*a,0,z+.17),(.07*a,0,.53),.023,'rope')
                bar((.11*a,.205,z),(.08*a,.17,z+.205),.025,'rope')
        else:
            box(0,.29,.04,.42,.23,.06-.04*s,'bronze')
            for a in sides:
                bar((.1*a,0,.39),(.12*a,0,.52),.017,'rope')
            for y,r,m in [(.04,.2,'gold'),(.055,.165,'bronze'),(.097,.068,'gold')]:
                bar((0,0,.26),(0,y,.26),r,m,16)
            bar((.32,.14,.45),(.31*(1-s),.145,.26),.021,'cut')
            disc(.31*(1-s),.145,.21,.055,.1,'pale',8)
    elif i==3:
        for j in range(7):
            a=j*2*pi/7
            r=.09+.135*s
            disc(r*cos(a),r*sin(a),.04,.105+.1*s,.016+j*.001,'shadow')
            if j%2:
                bar((r*cos(a),r*sin(a),.064),(r*cos(a)+.08,r*sin(a),.064),.009,'gold')
        disc(0,0,.04,.14,.025,'shadow')
        if not s:
            loft([(z,r,r,0,-.24) for z,r in [(.04,.08),(.19,.15),(.28,.055),(.34,.06)]],'teal')
            disc(0,-.24,.33,.045,.05,'rope')
    elif i==4:
        for j in range(-3,4):
            box(j*.104,0,.04,.1,.089,.51-.016*j*j,'cut' if j%2 else 'wood')
        for a in sides:
            box(.39*a,0,.04,.075,.15,.52,'iron')
            box(0,.055,.265+.115*a,.73,.04,.04,'shadow')
            bar((.3*a,.07,.26),(.3*a,.09,.26),.038,'gold')
        bar((-.39,.11,.1),(.39,.11,.42-.32*s),.054,'teal',4)
    elif i==5:
        disc(0,0,.04,.31,.09,'teal')
        for j in (-1,0,1):
            x=j*.17
            h=.41+j*.1
            disc(x,0,.13,.066,h-.13,'bronze')
            disc(x,0,h-.03,.08,.035,'gold')
            disc(x,0,h,.054,.008,'shadow')
            if s:
                bar((x,0,h+.012),(x+.05,.003,h+.075),.028,'pale',5,.011)
                bar((x+.05,.003,h+.075),(x-.022,.014,h+.118),.018,'pale',5,.004)
        box(0,.365,.04,.39,.10,.09-.07*s,'gold')
    else:
        extra_trap(i,s)

names.extend('mirror_turn cage_drop cellar_mastiff rats canal_eel bats the_restless delver_doorwarden'.split())

def extra_trap(i,s):
    if i==8:
        start=len(verts)
        for a in sides:
            box(a*.31,0,.04,.064,.14,.32,'bronze')
            bar((a*.22,0,.31),(a*.38,0,.31),.046,'gold')
        for y,r,m in [(0,.26,'gold'),(.025,.234,'teal'),(.04,.21,'mint')]:
            bar((0,-.05-(.008 if m=='mint' else 0),.31),(0,y,.31),r,m,16)
        for a in (0,.08):
            bar((-.12+a,.045,.22),(.03+a,.045,.44),.012,'pale')
        for j in range(start,len(verts)):
            verts[j]=Matrix.Rotation(s*pi/2,4,'Z') @ verts[j]
    else:
        z=.04 if s else .28
        for a in sides:
            for b in sides:
                box(.35*a,.35*b,.04,.05,.05,.51,'bronze')
                disc(.35*a,.35*b,.54,.048,.045,'gold',6)
            for j in range(-2,3):
                for x,y in [(a*.35,.12*j),(.12*j,a*.35)]:
                    disc(x,y,z,.02,.53-z,'iron',6)
            for h in (z,.51):
                box(a*.35,0,h,.06,.74,.045,'teal')
                box(0,a*.35,h,.74,.06,.045,'teal')
        for j in range(-2,3):
            box(j*.12,0,.52,.046,.68,.03,'iron')
        box(0,.39,z,.13,.05,.12,'gold')
        box(0,.42,z+.03,.03,.01,.06,'shadow')

def oval(x,y,z,w,d,h,m,n=7):
    loft([(z+h*t,w*r,d*r,x,y) for t,r in [(-1,.42),(-.32,1),(.52,.9),(1,.35)]],m,n)

def creature(i,s):
    alert,reach,down = s==1,s==2,s==3
    if i==10:
        oval(0,-.06,.44,.177,.332,.196,'wood')
        oval(0,.114,.45,.205,.16,.225,'cut')
        y=.233+.085*reach
        z=[.64,.765,.535,.375][s]
        bar((0,.115,.45),(0,y,z),.16,'cut')
        bar((0,y-.07,z-.105),(0,y-.04,z-.039),.19,'teal',9)
        oval(0,y,z,.188,.15,.158,'cut')
        oval(0,y+.127,z-.05,.135,.1,.092,'slate')
        oval(0,y+.21,z-.016,.076,.041,.049,'shadow')
        oval(0,y+.155,z-.135-.04*reach,.101,.061,.038,'wood')
        disc(0,y+.14,z-.207,.041,.069,'gold',6)
        for a in sides:
            oval(a*.086,y+.125,z+.038,.048,.035,.045,'shadow')
            oval(a*.085,y+.151,z+.04,.027,.021,.027,'gold')
            oval(a*.08,y+.169,z+.04,.011,.008,.019,'shadow',5)
            bar((a*.04,y+.15,z+.059),(a*.14,y+.103,z+.1),.024,'wood')
            bar((a*.079,y+.184,z-.075),(a*.082,y+.19,z-.149),.023,'pale',6,.003)
            oval(a*.08,y+.089,z-.17,.028,.033,.029,'gold',5)
            bar((a*.14,y-.037,z+.105),(a*.212,y,z-.087+.12*alert),.086,'shadow',5,.025)
            for b in sides:
                x=a*.114
                t=.191*b-.055
                foot=t+.09*b*reach+.045*a
                bar((x,t,.439),(x,foot,.064),.091,'wood',6,.046)
                oval(x,foot+.023,.054,.065,.086,.053,'cut')
        bar((0,-.31,.46),(.105,-.5,.37+.29*alert),.056,'wood',6,.018)
    elif i==11:
        for j in (-1,0,1):
            x=j*(.255+.055*reach)
            y=.17-.23*abs(j)+.12*j*reach
            z=.19+.145*alert+.055*(j+1)-.06*reach
            m=['iron','slate','wood'][j+1]
            oval(x,y,.153,.126,.19,.153,m,6)
            bar((x,y,.157),(x,y+.122,z),.106,m,6,.09)
            bar((x,y+.098,z),(x,y+.298,z-.049),.114,m,7,.024)
            oval(x,y+.297,z-.049,.025,.025,.026,'rope',5)
            for a in sides:
                oval(x+.085*a,y+.117,z+.083,.059,.031,.067,'cut',6)
                oval(x+.093*a,y+.143,z+.089,.041,.013,.045,'red',5)
                oval(x+.067*a,y+.192,z+.01,.033,.031,.035,'shadow',5)
                oval(x+.072*a,y+.213,z+.019,.019,.015,.019,'gold',5)
                oval(x+.09*a,y+.115,.028,.044,.069,.027,'rope',5)
            bar((x,y-.12,.08),(x-.093,y-.31,.027),.024,'cut')
            bar((x-.093,y-.31,.027),(x+.055,y-.395,.022),.024,'cut',5,.006)
    elif i==12:
        disc(0,0,0,.46,.054,'slate',16)
        for a in sides:
            for j in range(4):
                t=j*.49
                bar((a*.38*cos(t),.36*sin(t),.057),(a*.38*cos(t+.36),.36*sin(t+.36),.057),.012,'mint')
        global eel_body
        eel_body=len(faces)
        h=[.48,.76,.53,.22][s]
        y=[.11,.045,.32,.23][s]
        pts=[(-.39,.07,.06),(-.3,-.21,.09),(.07,-.28,.105),(.22,-.13,.167),(.13,0,h*.65),(0,y,h)]
        for j,(a,b) in enumerate(zip(pts,pts[1:])):
            bar(a,b,.023+.02*j,'slate',8,.048+.02*j)
            oval(*b,*([.05+.018*j]*3),'slate',6)
        oval(0,y+.063,h,.134,.19,.108,'slate')
        oval(0,y+.115,h-.075-.043*reach,.106,.148,.041,'pale')
        for a in sides:
            oval(.102*a,y+.132,h+.042,.045,.045,.04,'shadow')
            oval(.113*a,y+.148,h+.047,.032,.029,.031,'gold')
            bar((.08*a,y+.09,h+.072),(.19*a,y-.08,h+.136),.04,'bronze',5,.005)
            bar((.074*a,y+.194,h-.025),(.071*a,y+.205,h-.11),.022,'pale',5,.003)
            bar((.06*a,y,h-.05),(.245*a,y-.081,h-.125),.069,'teal',4,.009)
    elif i==13:
        for j in sides:
            y=j*.22
            z=.34+j*.14+.13*alert
            oval(0,y,z,.086,.113,.135,'shadow')
            oval(0,y+.08,z+.083,.081,.071,.081,'wood')
            for a in sides:
                bar((a*.047,y+.062,z+.12),(a*.09,y+.05,z+.234),.044,'iron',5,.004)
                oval(a*.038,y+.137,z+.094,.032,.021,.027,'shadow',5)
                oval(a*.038,y+.156,z+.093,.019,.015,.016,'gold',5)
                bar((a*.029,y+.14,z+.065),(a*.025,y+.15,z+.016),.013,'pale',5,.002)
                root=(a*.045,y,z)
                elbow=(a*.21,y+.145,z+.116)
                tip=(a*(.48-.16*down),y+.01,z+[.09,.29,-.18,-.22][s])
                bar(root,elbow,.027,'iron')
                bar(elbow,tip,.022,'iron',5,.006)
                edge=[root,(a*.14,y-.21,z-.068),(a*.25,y-.115,z+.016),(a*.38,y-.205,z-.043),tip]
                for joint_point in edge[1:4]:
                    bar(elbow,joint_point,.012,'wood',5,.005)
                for p,q in zip(edge,edge[1:]):
                    k=len(verts)
                    verts.extend(map(Vector,[elbow,p,q,(elbow[0],elbow[1],elbow[2]-.034)]))
                    for f in [(0,1,2),(3,2,1),(0,3,1),(0,2,3)]:
                        faces.append(tuple(k+t for t in (f if a>0 else reversed(f))))
                        colors.append('slate')
    elif i==14:
        loft([(0,.034,.04,-.18,-.26),(.22,.13,.12,.038,-.115),(.42,.15,.12,.025,0),(.71,.26,.16,0,0),(.79,.122,.12,0,0)],'mist')
        oval(0,0,.865,.178,.162,.212,'mist')
        oval(0,.103,.858,.136,.085,.147,'slate')
        for a in sides:
            oval(.05*a,.177,.87,.022,.021,.041,'mint')
            bar((a*.15,.105,.768),(0,.19,.628),.038,'red')
            bar((a*.166,.093,.737),(0,.191,.597),.014,'gold')
            for j in range(3):
                bar((a*(.13-.04*j),.065,.624),(a*(.154-.05*j),.101,.32+.063*j),.048,'mist',6,.004)
            hand=(a*(.33+.065*alert),.19+.21*reach,.45+.4*alert+.25*reach)
            bar((a*.17,0,.69),hand,.11,'mist',7,.078)
            oval(*hand,.052,.068,.092,'mint')
            bar((a*.18,.09,.73),(0,.165,.57),.016,'teal')
        oval(0,.17,.57,.044,.035,.056,'gold')
    else:
        for a in sides:
            box(.14*a,.06*a*reach,0,.212,.29,.36,'iron')
            box(.14*a,.05+.06*a*reach,0,.23,.37,.127,'stone')
        loft([(.29,.37,.26,0,0),(.63,.45,.28,0,0),(.81,.35,.25,0,0)],'iron',4)
        box(0,0,.363,.603,.425,.096,'teal')
        box(0,.226,.35,.145,.048,.122,'gold')
        box(0,0,.78,.357,.31,.293,'stone')
        box(0,0,1.012,.45,.38,.098,'slate')
        box(0,.182,.858,.35,.068,.112,'shadow')
        box(0,.228,.824,.074,.077,.16,'stone')
        for j in range(-2,3):
            box(j*.063,.193,.582+.047*abs(j),.059,.088,.264-.047*abs(j),'stone')
        for a in sides:
            box(a*.093,.223,.904,.078,.014,.026,'gold')
            box(a*.338,0,.632,.22,.363,.195,'stone')
            hand=(a*.345,.126+.22*reach,.42+.215*alert+.14*reach)
            bar((a*.35,0,.681),hand,.108,'iron')
            box(*hand,.19,.195,.154,'stone')
            box(a*.34,0,.744,.234,.38,.04,'teal')
            box(a*.34,0,.775,.207,.34,.028,'bronze')
            bar((a*.02,.211,.928),(a*.173,.206,.979),.032,'bronze',4)
            bar((a*.32,.192,.69),(a*.32,.213,.69),.047,'gold',6)
            for j in range(3):
                box(hand[0]+(j-1)*.055,hand[1]+.097,hand[2]+.015,.049,.034,.086,'iron')
        box(0,0,.994,.418,.357,.045,'bronze')
        box(0,0,1.102,.15,.32,.07,'red')
    # Centre the silhouette and fit its cell, including outstretched limbs.
    if down and i in (10,11,15):
        turn=Matrix.Rotation(1.36 if i!=11 else .52,4,'Y')
        for j,v in enumerate(verts):
            verts[j]=turn @ v
    low,high = [Vector([fn(v[k] for v in verts) for k in range(3)]) for fn in (min,max)]
    span=high-low
    for v in verts:
        v.x=(v.x-(low.x+high.x)/2)*min(1,(.91 if down else .98)/span.x)
        v.y=(v.y-(low.y+high.y)/2)*min(1,(.91 if down else .98)/span.y)
        v.z=(v.z-low.z)*((.5 if down else max(.51,span.z))/span.z)
        if down:
            v.x+=.042*v.z
            if i in (10,11,13,15):
                v.y-=.07*v.z


def loft(rows, mat, n=8, transform=Matrix.Identity(4)):
    # Roll the crown and foot of stout castings, leaving thin cords intact.
    radius = min(rows[0][1:3]+rows[-1][1:3])
    height = rows[-1][0]-rows[0][0]
    if radius>.039 and height>.028 and len(rows)==2 and not (kind==9 and radius<.06):
        a,b=rows
        lip=min(.022,height*.23,radius*.24)
        if n==4:
            lip*=1.25
        def inset(row):
            z,w,d,x,y=row
            return z,w-lip,d-lip,x,y
        rows=[inset(a),(a[0]+lip,*a[1:]),(b[0]-lip,*b[1:]),inset(b)]
    raw_loft(rows,mat,n,transform)


def decorate(i,s):
    # Hammered corner plates and recessed apron.
    if i<10:
        for a in sides:
            for b in sides:
                box(a*.396,b*.396,.037,.101,.101,.013,'bronze')
            box(0,a*.45,.008,.69,.018,.024,'wood')
            box(a*.45,0,.008,.018,.69,.024,'wood')
    if i in (2,6):
        for a in sides:
            for z in (.155,.436):
                disc(a*.34,0,z,.068,.038,'bronze',8)
            bar((a*.34,.04,.52),(a*.34,.069,.52),.027,'gold')
            bar((a*.34,0,.355),(a*.211,0,.5),.028,'cut')
    if i==6:
        for j in range(8):
            t=j*pi/4
            x,z=.129*cos(t),.26+.129*sin(t)
            bar((x,.054,z),(x,.064,z),.016,'gold')
    if i==4:
        for x in (-.31,-.11,.11,.31):
            for z in (.15,.38):
                bar((x,.074,z),(x,.085,z),.016,'gold')
    if i==5:
        for j in (-1,0,1):
            disc(j*.17,0,.17,.076,.036,'gold',8)
    if i==3 and not s:
        for z,r in ((.183,.151),(.295,.063)):
            disc(0,-.24,z,r,.026,'gold',8)
    if i==8:
        for j in range(8):
            t=j*pi/4
            x,z=.244*cos(t),.31+.244*sin(t)
            bar(*[((-v,x,z) if s else (x,v,z)) for v in (0,.023)],.018,'rim')


slots=dict(shadow=0,slate=1,iron=2,stone=3,wood=4,cut=5,hemp=6,rope=7,
           red=8,pale=9,bronze=10,rim=11,gold=11,teal=12,mist=13,mint=12,straw=15)


def build(path,paint,glow):
    original=subprocess.check_output(['git','show',BASE+':'+path.relative_to(ROOT).as_posix()],cwd=ROOT)
    old,_=unpack(original)
    assert len(old['nodes'])==1 and not old.get('animations')
    def bounds(g):
        points=[g['accessors'][p['attributes']['POSITION']] for p in g['meshes'][0]['primitives']]
        return np.array([fn([a[key] for a in points],axis=0) for fn,key in ((np.min,'min'),(np.max,'max'))])
    low,high=bounds(old)
    mesh=bpy.data.meshes.new(path.stem)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    points=np.array([(v.x,v.z,-v.y) for v in verts])
    points=low+(points-points.min(0))/np.ptp(points,axis=0)*(high-low)
    normals=np.array([(v.normal.x,v.normal.z,-v.normal.y) for v in mesh.vertices])
    positions=[]; shading=[]; uv=[]; tint=[]; indices=[]; used=set()
    for poly,material in zip(mesh.polygons,colors):
        slot=slots[material]
        if material=='teal' and kind in (2,4,5,6,9,10,15):
            slot=8
        if kind==13 and material=='slate':
            slot=8
        if kind==12 and material=='slate' and poly.index>=eel_body:
            slot=12
        if kind==0 and material=='stone':
            slot=9
        used.add(slot)
        ids=list(poly.vertices)
        face=points[ids]
        n=np.array((poly.normal.x,poly.normal.z,-poly.normal.y))
        up=np.array([0,1,0]) if abs(n[1])<.87 else np.array([0,0,-1])
        right=np.cross(up,n)
        coords=face @ np.stack([right,np.cross(n,right)]).T
        coords=(coords-coords.min(0))/np.maximum(np.ptp(coords,axis=0),1e-7)
        start=len(positions)
        for j,k in enumerate(ids):
            positions.append(points[k])
            normal=.68*normals[k]+.32*n
            normal/=max(1e-7,np.linalg.norm(normal))
            shading.append(normal)
            x,y=coords[j]
            uv.append(((slot%4+.055+.89*x)/4,1-(slot//4+.055+.89*y)/4))
            key=max(0,normal @ [.67,.72,-.18])
            level=.53+.24*points[k,1]/high[1]+.38*key
            tint.append(np.clip([level+.16*key,level,level+.08-.19*key],0,1))
        for j in range(1,len(ids)-1):
            indices.extend((start,start+j,start+j+1))
    bpy.data.meshes.remove(mesh)
    blob=bytearray()
    views=[]; access=[]
    def add(data):
        blob.extend(bytes(-len(blob)%4))
        views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data)))
        blob.extend(data)
        return len(views)-1
    def stream(values,dtype='<f4'):
        a=np.array(values,dtype)
        desc=dict(bufferView=add(a.tobytes()),componentType=5123 if dtype=='<u2' else 5126,
                  count=len(a),type='SCALAR' if a.ndim==1 else 'VEC'+str(a.shape[1]))
        if values is positions:
            desc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        access.append(desc)
        return len(access)-1
    attrs=dict(POSITION=stream(positions),NORMAL=stream(shading),TEXCOORD_0=stream(uv),COLOR_0=stream(tint))
    prim=dict(attributes=attrs,material=0,indices=stream(indices,'<u2'))
    mat=dict(name='Gouache',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.74))
    images=[dict(bufferView=add(paint(used)),mimeType='image/png')]
    if kind==14:
        mat.update(alphaMode='BLEND',emissiveTexture=dict(index=1),emissiveFactor=[1,1,1])
        images.append(dict(bufferView=add(glow),mimeType='image/png'))
    g=dict(asset=dict(version='2.0'),nodes=old['nodes'],scenes=old['scenes'],scene=0,
           meshes=[dict(name=old['meshes'][0]['name'],primitives=[prim])],
           materials=[mat],images=images,textures=[dict(source=i) for i in range(len(images))],
           accessors=access,bufferViews=views,buffers=[dict(byteLength=len(blob))])
    header=json.dumps(g).encode()
    header+=b' '*(-len(header)%4)
    blob.extend(bytes(-len(blob)%4))
    raw=struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(blob),len(header),b'JSON')+header+struct.pack('<I4s',len(blob),b'BIN\0')+blob
    g,b=unpack(raw)
    assert g['nodes']==old['nodes'] and np.max(abs(bounds(g)-bounds(old)))<1e-6
    assert len(g['materials'])==1 and any(m.get('alphaMode')=='BLEND' for m in old['materials'])==(kind==14)
    for image in images:
        assert struct.unpack_from('>II',b,views[image['bufferView']]['byteOffset']+16)==(1024,1024)
    assert all(np.isfinite(read(g,b,j)).all() for j in range(len(access)))
    assert read(g,b,4).max()<len(positions) and np.allclose(np.linalg.norm(read(g,b,1),axis=1),1,atol=.001)
    print(path.stem,len(indices)//3,flush=True)
    assert len(indices)<6000
    assert np.allclose([points.min(0),points.max(0)],[low,high],atol=1e-6)
    assert np.min(uv)>=0 and np.max(uv)<=1
    if path.read_bytes()!=raw:
        import time
        for attempt in range(5):
            try:
                path.write_bytes(raw)
                break
            except OSError:
                if attempt==4:
                    raise
                time.sleep(.4)
    assert path.read_bytes()==raw


def sheet(paths,label):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=4
    scene.cycles.use_denoising=True
    scene.world=bpy.data.worlds.new('Vault')
    scene.world.color=(.48,.37,.49)
    for j,path in enumerate(paths):
        bpy.ops.import_scene.gltf(filepath=str(path))
        obj=bpy.context.selected_objects[0]
        obj.location=((2.5-j%6)*1.55,(j//6-1.5)*2.25,0)
        obj.rotation_mode='XYZ'
        obj.rotation_euler.z=radians(45)
    bpy.ops.mesh.primitive_plane_add(size=100)
    floor=bpy.data.materials.new('Slate')
    floor.use_nodes=True
    floor.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.041,.022,.043,1)
    scene.view_settings.view_transform='Khronos PBR Neutral'
    bpy.context.object.data.materials.append(floor)
    for loc,power,color in [((4,4,7),1150,(1,.74,.52)),((-4,2,6),620,(.85,.76,1)),((2,-5,5),950,(1,.53,.24))]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        lamp=bpy.context.object
        lamp.data.energy,lamp.data.color,lamp.data.size=power,color,6
        lamp.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,10,7.35))
    scene.camera=bpy.context.object
    scene.camera.rotation_euler=Vector((0,-10,-7)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=10
    scene.render.resolution_x,scene.render.resolution_y=960,554
    scene.render.resolution_percentage=100
    scene.render.filepath=str(Path(tempfile.gettempdir())/('s2_114_'+label+'.png'))
    bpy.ops.render.render(write_still=True)


paths=[]
textures=atlas()
for kind,name in enumerate(names+['bell','net']):
    guardian=10<=kind<16
    for state,suffix in enumerate(['idle','alert','strike','downed'] if guardian else ['armed','sprung']):
        verts,faces,colors,groups=[],[],[],{}
        if guardian:
            creature(kind,state)
        elif kind<10:
            trap(kind,state)
            decorate(kind,state)
        else:
            (bell if kind==16 else net)(state)
        path=ROOT/'assets/models'/('guardians' if guardian else 'traps')/(('' if guardian else 'trap_')+name+'_'+suffix+'.glb')
        build(path,*textures)
        paths.append(path)
assert len(set(paths))==48
if 'sheets' in sys.argv:
    sheet(paths[:20]+paths[44:],'traps')
    sheet(paths[20:44],'guardians')

