"""Blender 5.3 -b -P style_d_units.py -- [thug|verify|batch2|quick2|verify2]
Procedural tailoring in metres, +Z up, -Y forward. Direct glTF packing
preserves the exact joint palette and sampling across Blender versions.
"""
import bpy, numpy as np, sys, math, struct, json, zlib, tempfile
from pathlib import Path
from math import sin, cos, pi
from mathutils import Vector, Quaternion
base=Path(__file__).resolve().parents[3]
out=base/'assets/models/units/style_d'
out.mkdir(parents=True,exist_ok=True)
tmp=Path(tempfile.gettempdir())
mode=sys.argv[-1]
current=None
cloth,hide,skin,boot,linen,gold,black,hair,wood,rope,glass,paper,trim,strap,iron,lip=range(16)

def png(a):
    def chunk(t,b):
        return struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b))
    h,w=a.shape[:2]
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
            +chunk(b'IDAT',zlib.compress(b''.join(b'\0'+r.tobytes() for r in a)))+chunk(b'IEND',b''))

def atlas():
    colors=('B8854A' if runner else '8A3B2E')+' 65412A CE8961 493225 D6B688 C99149 241713 43291E 84512C B28858 FFBB42 FFE2AC '+('DEAD68' if runner else 'B45339')+' 563421 78604B 904733'
    if current:
        palette=colors.split()
        palette[0],palette[4],palette[12],palette[10]={
            'tinker':('91452B','D8CBA8','C79055','43332A'),
            'burglar':('202026','484951','A9C4BA','332922'),
            'spy':('2F4A44','344740','A9C4BA','332922'),
            'watch':('CFE3F0','E6DFDA','47648B','82D8FF')}[current]
        if current in ('spy','burglar'):
            palette[1:4:2]=['615549','393941']
            palette[5]='E0A84A' if current=='burglar' else 'B49866'
        palette[14]='9DA8B4' if current=='watch' else '877D72'
        colors=' '.join(palette)
    rng=np.random.default_rng(97)
    y,x=np.mgrid[:256,:256]/255
    def noise(n):
        i=(x*(n-1.01)).astype(int)
        j=i.T
        a=rng.normal(size=(n,n))
        u=x*(n-1.01)-i
        v=u.T
        return ((1-u)*a[j,i]+u*a[j,i+1])*(1-v)+((1-u)*a[j+1,i]+u*a[j+1,i+1])*v
    a=np.zeros((1024,1024,3))
    for m,c in enumerate(colors.split()):
        rgb=np.array(list(bytes.fromhex(c)))
        t=noise(70)
        n=noise(10)
        f=x+.017*np.sin(y*5+x*18)+.003*n
        edge=np.minimum(y,1-y)
        l=.78+.36*y+.06*n+.06*t+.067*noise(256)
        if m in (cloth,trim,linen):
            fold=np.sin(f*51+1.7*np.sin(9*x+4*y))
            l+=.055*np.sin(29*y+7*f+2*n)+.045*noise(160)
            l+=.19*fold-.23*np.maximum(0,-fold)**6+.05*np.sin(560*x)*np.cos(620*y)
        if m in (hair,wood,rope):
            l+=.16*np.sin(125*f)+.13*np.sin(270*f+2*n)
            if m==rope:l+=.21*np.sin(48*y+25*x)
        if m in (hide,boot,strap,cloth,trim):
            l+=.28*(edge<.053)-.31*(abs(edge-.065)<.012)
            l+=.55*((abs(edge-.099+.004*t)<.008)&(x*23%1<.62))
            l+=.28*(t>1.25)
        if m in (boot,hide,strap):
            l+=.065*noise(145)+.045*np.sin(37*y+4*n)
        if m in (gold,iron):l+=.36*np.sin(14*x)+.5*(edge<.1)
        if m==skin:l=.56+.57*y+.035*t+.043*n
        if m==glass:l=1.65-1.5*abs(y-.55)
        if current=='watch' and m in (iron,cloth,linen):l*=.82
        if current=='spy' and m==cloth:
            stitch=abs(y-.115-.048*np.sin(50*x))<.008
            l+=.23*stitch
        if current and m in (cloth,linen):
            l+=.09*np.sin(y*33+9*f+1.6*n)+.12*(edge<.04)-.14*(abs(edge-.05)<.01)
            l+=.24*((abs(edge-.079)<.007)&(x*42%1<.5))
        i,j=divmod(m,4)
        a[i*256:i*256+256,j*256:j*256+256]=l[:,:,None]*rgb
        if current in ('spy','burglar') and m in (cloth,hide,boot):
            rim=np.maximum(np.clip(1-edge*16,0,1),.22*np.maximum(0,-np.cos(8*pi*x+.3*n))**10)[:,:,None]
            tile=a[i*256:i*256+256,j*256:j*256+256]
            tile[:]=tile*(1-rim)+rim*[169,196,186]
    # Reserve a black texel block for non-emissive surfaces on the same atlas.
    a[:5,:5]=0
    return png(a.clip(0,255).astype('uint8'))

def ring(b,m,rows,N=10,cap=True,arc=pi,axis=None):
    # Rows are (height, radius, depth, centre y, centre x [,front drop]).
    start=len(P)
    for k,row in enumerate(rows):
        z,w,d,y,x,drop=(*row,0)[:6]
        for j in range(N+1):
            u=j/N
            t=(2*u-1)*arc
            p=Vector((w*sin(t),-d*cos(t),z-drop*max(0,cos(t))))
            if axis:p=axis[0]+axis[1]@p
            else:p+=Vector((x,y,0))
            P.append(tuple(p))
            B.append(b if isinstance(b,str) else b[k])
            UV.append(((m%4+.02+.96*u)/4,1-(m//4+.98-.96*k/(len(rows)-1))/4))
            i=len(P)-1
            if current!='burglar' and b=='head' and m==cloth and k<=2 and 6<j<=10:continue
            if j and k:F.extend([(i-N-2,i-N-1,i),(i-N-2,i,i-1)])
    if cap:
        end=len(P)-N-1
        for j in range(1,N-1):
            F.extend([(start,start+j+1,start+j),(end,end+j,end+j+1)])

def rod(b,m,a,c,r,s=None,n=7):
    v=Vector(c)-Vector(a)
    s=r if s is None else s
    ring(b,m,[(0,r,r,0,0),(v.length,s,s,0,0)],n,axis=(Vector(a),Vector((0,0,1)).rotation_difference(v)))

def oval(b,m,x,y,z,w,d,h,n=8):
    ring(b,m,[(z+h*sin(t),w*cos(t),d*cos(t),y,x) for t in (-1.34,-.48,.48,1.34)],n)

def path(b,m,pts,r,n=5):
    for a,c in zip(pts,pts[1:]):rod(b,m,a,c,r,n=n)

def body():
    q=.74 if runner else 1
    y=-.105 if runner else -.035
    ring(['hips','hips','spine','chest','chest','chest'],cloth,[
        (.685 if runner else .5,.349*q,.237*q,0,0),(.77,.301*q,.219*q,0,0),
        (.947,.232*q,.184*q,0,0),(1.126,.299*q,.224*q,y,0),
        (1.286,.324*q,.203*q,y,0),(1.38,.16*q,.128*q,y,0)],16)
    ring('hips',hide,[(z,w*q,d*q,0,0) for z,w,d in [(.856,.29,.218),(.958,.26,.21)]],16)
    for z in (.868,.942):rod('hips',gold,(-.05,-.23*q,z),(.05,-.23*q,z),.009)
    for s in (-1,1):
        rod('hips',gold,(s*.05,-.23*q,.865),(s*.05,-.23*q,.945),.009)
        side='.L' if s>0 else '.R'
        x=s*(.129 if runner else .216)
        a=s*.124*q
        h='thigh'+side
        l='shin'+side
        foot='foot'+side
        ring([l,l,h,h,h],boot,[(.33,.075*q,.08,0,x),(.421,.088*q,.093,-.03,x),
            (.48,.108*q,.109,-.035,x),(.64,.126*q,.135,0,(x+a)/2),(.83,.129*q,.14,0,a)])
        ring(l,hide,[(z,w*q,w*.93,0,x) for z,w in [(.1,.086),(.185,.075),(.216,.099),(.24,.088),(.34,.105),(.382,.104)]])
        for z in (.156,.292,.365):
            rod(l,strap,(x,0,z),(x,.004,z+.03),(.099 if z<.2 else .112)*q,n=9)
        ring(foot,boot,[(.0,.113*q,.189*q,-.06*q,x),(.041,.112*q,.193*q,-.06*q,x),
            (.098,.107*q,.178*q,-.063*q,x),(.16,.085*q,.103*q,0,x)],10)
        ring(foot,hide,[(.044,.114*q,.194*q,-.06*q,x),(.063,.114*q,.193*q,-.06*q,x)],10)
        shoulder=(s*.309*q,y,1.254)
        elbow=(s*.422*q,-.104,1.032)
        raised=not runner and s<0
        wrist=(-.337,-.379,1.22) if raised else (s*.415*q,-.237,.805)
        arm='arm'+side
        fore='forearm'+side
        hand='hand'+side
        oval(arm,cloth,*shoulder,.154*q,.164*q,.162*q,10)
        rod(arm,linen,shoulder,elbow,.111*q,.096*q,10)
        e=Vector(elbow)
        v=Vector(wrist)-e
        rod(fore,skin,e,e+v*1.09,.091*q,.054*q,9)
        for t in (0,.13):
            rod(fore,linen,e+v*t,e+v*(t+.145),.112*q,.104*q,9)
        if not runner:
            rod(fore,boot,e+v*.29,e+v*.923,.105,.073,10)
            for t in (.31,.81):rod(fore,iron,e+v*t,e+v*(t+.068),(.108-.034*t),n=10)
        p=e+v*1.17
        oval(hand,skin,*p,.081*q,.075*q,.092*q)
        for i in range(4):
            c=p+Vector(((i-1.5)*.031*q,-.053*q,-.014))
            rod('fingers'+side,skin,c+Vector((0,0,.043*q)),c-Vector((0,.009,.054*q)),.019*q,.015*q,6)
        oval(hand,skin,p.x-s*.059*q,p.y-.041*q,p.z+.021,.028*q,.038*q,.05*q,6)
    # Cross-body baldric
    for sign in ((-1,1) if runner else (1,)):
        pts=[(.177*q,sign*.08+y,1.334),(.112*q,sign*.214+y,1.225),
             (-.074*q,sign*.231+y,1.086),(-.19*q,sign*.113,.94)]
        path('chest',strap,pts,.039*q,8)
        if sign<0:
            for p in pts[1:3]:oval('chest',gold,p[0],p[1]-.036*q,p[2],.015,.009,.015,5)

def face():
    b='head'
    y=-.205 if runner else -.156
    z=1.456 if runner else 1.49
    q=.87 if runner else 1
    rod('neck',skin,(0,-.1,1.3),(0,y,z),.083)
    ring(b,skin,[(z+h*q,w*q,d*q,y+o,0) for h,w,d,o in [
        (-.136,.046,.055,-.052),(-.088,.098,.094,-.023),(-.012,.124,.124,0),
        (.073,.122,.124,.004),(.141,.074,.08,.015)]],12)
    ring(b,skin,[(z-.05,.027,.025,y-.126*q,0),(z-.03,.027,.034,y-.132*q,0),
                 (z+.026,.012,.009,y-.117*q,0)],6)
    rod(b,lip,(-.034,y-.123*q,z-.07*q),(.034,y-.123*q,z-.07*q),.008)
    for s in (-1,1):
        oval(b,black,s*.05*q,y-.114*q,z,.028*q,.009,.009,6)
        rod(b,hair,(s*.019*q,y-.124*q,z+.012),(s*.088*q,y-.095*q,z+.027),.012,.008)
        if not runner:
            rod(b,hair,(s*.099,y-.066,z-.026),(s*.039,y-.117,z-.139),.044,.035)
            rod(b,hair,(0,y-.146,z-.049),(s*.064,y-.122,z-.069),.014,.021)
    if runner:return
    rod(b,hair,(0,y-.113,z-.095),(0,y-.121,z-.181),.071,.019,9)
    oval(b,black,0,-.108,1.451,.163,.135,.158,10)
    # Mantle and open cowl
    ring('chest',cloth,[(1.246,.467,.32,-.048,0,.133),(1.306,.46,.302,-.048,0,.106),
        (1.406,.334,.255,-.062,0,.094),(1.463,.191,.162,-.066,0)],18,False)
    ring(b,cloth,[(1.34,.247,.224,-.082,0,.107),(1.445,.194,.201,-.105,0),
        (1.56,.174,.225,-.121,0,-.036),(1.643,.127,.144,-.105,0),(1.695,.054,.073,-.073,0),
        (1.7,.006,.01,-.066,0)],16,False)
    for s in (-1,1):
        path(b,trim,[(0,-.346,1.604),(s*.123,-.283,1.554),(s*.138,-.26,1.445),
            (s*.121,-.324,1.302),(0,-.364,1.23)],.018,6)

def gear():
    pts=[(.236,-.169,1.372),(.161,-.333,1.267),(.042,-.38,1.17),(-.113,-.266,1.101),(-.239,-.123,.958)]
    path('chest',boot,pts,.041,9)
    for p in pts[1:4]:
        rod('chest',gold,p,(p[0],p[1]-.047,p[2]),.009,n=6)
    path('chest',gold,[(.095,-.419,1.175),(.04,-.419,1.233),(-.023,-.419,1.177),(.032,-.419,1.12),(.095,-.419,1.175)],.007)
    for s in (-1,1):
        path('chest',trim,[(s*.461,-.056,1.25),(s*.43,-.17,1.211),(s*.347,-.262,1.163),(s*.232,-.327,1.135),(0,-.368,1.113)],.009)
        for j in range(3):
            x=s*(.25+.05*j)
            rod('chest',rope,(x,-.322+.017*j,1.136+.016*j),(x,-.32+.017*j,1.108+.016*j),.005,n=4)
    b='hand_r'
    rod(b,wood,(-.315,-.45,1.063),(-.506,-.426,1.871),.033,.067,10)
    oval(b,hide,-.315,-.45,1.067,.047,.047,.046)
    for i in range(3):
        p=Vector((-.319,-.45,1.089))+Vector((-.01,0,.047))*i
        rod(b,strap,p,p+Vector((-.006,0,.029)),.041,n=8)
    b='belt'
    for s in (1,):
        for i in range(6):
            pts=[]
            for j in range(5):
                u=(i+s*j)%6
                if u>3:u=6-u
                pts.append((-.235+(u-1.5)*(.043+.012*j),-.221-.045*sin(j*pi/4),.903-.105*j))
            for a,c in zip(pts,pts[1:]):
                ring(b,rope,[(0,.014,.014,0,0),(.14,.014,.014,0,0)],4,False,
                     axis=(Vector(a),Vector((0,0,1)).rotation_difference(Vector(c)-Vector(a))))
    for i in range(4):
        rod(b,rope,(-.246,-.174,.934),(-.235+(i-1.5)*.043,-.221,.903),.012,n=5)
        x=-.235+(i-1.5)*.091
        rod(b,rope,(x,-.221,.485),(x*.78-.052,-.232,.432),.012,n=5)
    path(b,rope,[(-.376,-.223,.487),(-.31,-.234,.432),(-.19,-.23,.42),(-.1,-.22,.496)],.017)
    # Lantern is a rigid island with a zero-size hidden morph.
    global lamp
    lamp=len(P)
    x,y=.222,-.223
    rod(b,iron,(x,-.13,.916),(x,y,.785),.016)
    rod(b,glass,(x,y,.567),(x,y,.764),.091,n=8)
    for z in (.552,.656,.754):rod(b,iron,(x,y,z),(x,y,z+.019),.104,n=8)
    rod(b,boot,(x,y,.769),(x,y,.813),.11,.041,8)
    for i in range(6):
        a=x+.094*sin(i*pi/3)
        c=y+.094*cos(i*pi/3)
        rod(b,boot,(a,c,.566),(a,c,.756),.009,n=5)

def build():
    global P,B,F,UV,lamp,tex
    P,B,F,UV,lamp=[],[],[],[],None
    body()
    face()
    if runner:messenger()
    else:gear()
    tex=atlas()
    print('Triangles',len(F),flush=True)

def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.samples=4
    sc.cycles.use_denoising=True
    sc.render.film_transparent=True
    sc.view_settings.view_transform='Standard'
    sc.world=bpy.data.worlds.new('Fill')
    sc.world.color=(.47,.41,.36)
    for loc,power,size in [((-3,-4,5),435,3),((2,2,3),360,2),((3,-2,2),110,2)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        o=bpy.context.object
        o.data.energy=power
        o.data.size=size
        o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add()
    sc.camera=bpy.context.object
    sc.camera.data.type='ORTHO'
    return sc

def render(sc,angle,w,h,scale):
    c=sc.camera
    c.data.ortho_scale=scale
    v=Vector((sin(angle),-cos(angle),2**-.5))
    c.location=Vector((0,-.055,.948))+v*6
    c.rotation_euler=(-v).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x=w
    sc.render.resolution_y=h
    sc.render.filepath=str(tmp/'ar097_frame.png')
    bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(sc.render.filepath)
    a=np.array(im.pixels[:]).reshape(h,w,4)[::-1]
    bpy.data.images.remove(im)
    return np.clip(a[:,:,:3]*255*a[:,:,3:]+(1-a[:,:,3:])*[42,47,54],0,255).astype('uint8')

def show():
    sc=scene()
    me=bpy.data.meshes.new('Tailored')
    me.from_pydata(P,[],F)
    ob=bpy.data.objects.new('Unit',me)
    sc.collection.objects.link(ob)
    uv=me.uv_layers.new()
    for loop in me.loops:uv.data[loop.index].uv=UV[loop.vertex_index]
    for p in me.polygons:p.use_smooth=True
    mat=bpy.data.materials.new('Worn')
    mat.use_nodes=True
    nt=mat.node_tree
    node=nt.nodes.new('ShaderNodeTexImage')
    file=tmp/'ar097.png'
    file.write_bytes(tex)
    node.image=bpy.data.images.load(str(file))
    shader=nt.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.86
    nt.links.new(node.outputs[0],shader.inputs[0])
    me.materials.append(mat)
    close=render(sc,-pi/4,510,600,2.22)
    small=render(sc,-pi/4,112,112,112*14/720)
    close[-115:,-115:][:112,:112]=small
    ((tmp/'ar097_runner.png') if runner else (base/'design/unit-styles/thug-d-render.png')).write_bytes(png(close))
    (tmp/'ar097_front.png').write_bytes(png(render(sc,.14,410,510,2.1)))

if mode=='thug':
    runner=False
    build()
    show()




def messenger():
    b='head'
    oval(b,hair,0,-.152,1.464,.129,.12,.122,10)
    for s in (-1,1):
        for j in range(3):
            x=s*(.096+.011*j)
            rod(b,hair,(x,-.235+j*.045,1.507),(x*1.23,-.194+j*.033,1.343+j*.016),.036,.015)
        oval(b,gold,s*.11,-.221,1.408,.012,.012,.023,6)
    # Bent crown and rolled brim
    ring(b,linen,[(1.477,.154,.157,-.19,0,-.02),(1.516,.161,.167,-.187,0,-.018),
        (1.563,.126,.128,-.143,-.025),(1.598,.079,.081,-.085,-.061),
        (1.6,.021,.025,-.041,-.101)],14)
    rod(b,linen,(-.071,-.076,1.56),(-.169,.063,1.536),.055,.036,9)
    rod(b,linen,(-.167,.06,1.541),(-.192,.113,1.392),.037,.009,8)
    ring(b,trim,[(1.47,.159,.16,-.191,0,-.025),(1.495,.166,.17,-.19,0,-.023),
        (1.52,.154,.163,-.183,0,-.019)],14)
    for s in (-1,1):
        path('chest',hide,[(s*.128,-.174,1.366),(s*.076,-.25,1.27),(0,-.274,1.184)],.014)
    for i in range(4):
        rod('chest',rope,(-.041,-.273,1.222-i*.03),(.04,-.273,1.191-i*.03),.005,n=4)
    b='belt'
    ring(b,hide,[(.541,.151,.066,-.208,-.177),(.582,.176,.092,-.211,-.177),
        (.814,.165,.079,-.216,-.177),(.846,.149,.066,-.216,-.177)],10)
    ring(b,strap,[(.694,.152,.033,-.286,-.177),(.735,.167,.041,-.282,-.177),
        (.832,.163,.042,-.264,-.177)],9)
    rod(b,gold,(-.171,-.31,.715),(-.171,-.336,.715),.03,n=9)
    for i in range(2):
        x=-.211+.119*i
        rod(b,paper,(x,-.235,.79),(x+.021,-.248,.933-.05*i),.068,.065,4)
    rod(b,lip,(-.194,-.28,.867),(-.194,-.313,.867),.019,n=8)
    rod('hand_l',paper,(.252,-.302,.662),(.37,-.245,.909),.028,.033,9)
    rod('hand_l',lip,(.322,-.266,.81),(.331,-.262,.83),.034,n=8)

if mode=='runner':
    runner=True
    build()
    show()

bones={}
def joint(name,parent,x,y,z):
    bones[name]=(parent,np.array([-x,z,y]))
joint('root',None,0,0,0)
joint('hips','root',0,0,.81)
joint('spine','hips',0,0,.948)
joint('chest','spine',0,-.04,1.112)
joint('neck','chest',0,-.082,1.344)
joint('head','neck',0,-.135,1.412)
for s,d in ((1,'.L'),(-1,'.R')):
    joint('thigh'+d,'hips',s*.113,0,.79)
    joint('shin'+d,'thigh'+d,s*.177,-.032,.424)
    joint('foot'+d,'shin'+d,s*.178,0,.111)
    joint('toe'+d,'foot'+d,s*.178,-.12,.053)
    joint('clavicle'+d,'chest',s*.067,-.054,1.302)
    joint('arm'+d,'clavicle'+d,s*.266,-.06,1.274)
    joint('forearm'+d,'arm'+d,s*.368,-.104,1.032)
    joint('hand'+d,'forearm'+d,s*.36,-.237,.805)
    joint('fingers'+d,'hand'+d,s*.36,-.273,.748)
joint('hand_r','hand.R',-.36,-.277,.771)
joint('hand_l','hand.L',.36,-.277,.771)
joint('back','chest',0,.169,1.19)
joint('belt','hips',0,0,.902)
joint('carried','chest',0,-.35,1.04)
joint('head_top','head',0,-.154,1.69)
names=list(bones)
frames=dict(idle=60,walk=24,run=18,strike=14,downed=30,carried=36,bind=40,
            sleep=90,sneak=32,flee=16,pick_lock=60,steal=30,captured=60)
frames.update(dict.fromkeys('work mend repair sharpen haul reset_trap train guard patrol'.split(),36))
frames.update(dict.fromkeys('eat drink read pray sit gamble chat_a chat_b argue cheer dance sad scared held interrogated'.split(),54))
once={'strike','downed','bind','steal'}

def pose(name,t):
    # Angles about glTF +X pitch an upright body towards -Z when negative.
    a=sin(2*pi*t)
    c=cos(2*pi*t)
    k=sin(pi*t)**2
    f=min(1,t*1.42)
    f=f*f*(3-2*f)
    pitch,yaw,roll,head,dy=-2+a*1.4,c*2,0,-a*2,0
    r,l,er,el=0,0,0,0
    thigh=knee=0
    gait={'walk':25,'run':43,'patrol':19,'sneak':18,'flee':46,'dance':26}.get(name,0)
    if gait:
        pitch={'run':-15,'sneak':-24,'flee':-19,'patrol':1}.get(name,-5)
        yaw=a*9
        dy=.033*a*a
        r,l=-a*gait*.52,a*gait*.52
        if name=='sneak':thigh,knee,dy=29,-49,dy-.094
        if name=='dance':roll,r,l=12*a,110+30*c,110-30*c
    elif name=='downed':dy,pitch,roll,head=-.65*f,0,0,13*f
    elif name=='carried':roll,dy,head=84+4*a,.042*c,-24
    elif name in ('strike','train'):
        w=sin(pi*t*2)
        pitch,yaw,r,l=-17*k,30*w,-54*w if not runner else 88*k,25*k
    elif name in ('bind','steal','reset_trap','pick_lock'):
        v=f if name in once else .85+.12*a
        pitch,thigh,knee,dy=-36*v,52*v,-83*v,-.184*v
        r,l,el=-20*v if not runner else 48*v,51*v,13*c
        if name=='steal':l+=32*k
        if name=='pick_lock':yaw=6*a
    elif name in ('work','mend','repair','sharpen'):
        pitch=-16+4*a
        yaw={'work':9,'mend':3,'repair':12,'sharpen':-7}[name]*c
        r=(42 if runner else -17)+{'work':19,'mend':4,'repair':31,'sharpen':10}[name]*a
        l,el=36-9*a,18+9*c
    elif name=='haul':pitch,r,l,el=-20,31 if runner else -19,34,26
    elif name=='guard':yaw,head,l=9*a,3*c,12
    elif name in ('eat','drink'):
        head,l,el=(14*k if name=='drink' else -9*k),39*k,79*k
    elif name in ('read','pray'):head,r,l,el=-19,45 if runner else -15,36,52 if name=='pray' else 23
    elif name in ('sit','gamble'):
        dy,thigh,knee=-.377,86,-86
        pitch,l=-6,16
        if name=='gamble':pitch,l=-21,42+15*a
    elif name in ('chat_a','chat_b','argue'):
        head=6*a
        l,el={'chat_a':(23,24+18*a),'chat_b':(6,12*k),'argue':(66+19*a,20*c)}[name]
        yaw=11*c
    elif name=='cheer':l,r=151+12*a,141+12*a if runner else 23+12*a
    elif name=='sad':pitch,head=-17,-26+2*a
    elif name=='scared':pitch,head,l,el=12+4*a,-14,49,68
    elif name in ('held','captured','interrogated'):
        pitch,head,l,el=-10,-15+6*c,32,33
        r=40 if runner else -22
        if name=='captured':thigh,knee,dy=48,-111,-.324
        if name=='interrogated':pitch=-29+7*a
    elif name=='sleep':dy,pitch,head=-.637+.008*a,0,12
    result={'hips':((90*f if name=='downed' else 90 if name=='sleep' else 0),0,roll),
            'spine':(pitch,0,0),'chest':(0,yaw,0),'head':(head,-yaw*.52,0)}
    for s,d in ((1,'.L'),(-1,'.R')):
        bend=max(0,s*c)*gait*1.17
        result['thigh'+d]=(thigh+s*a*gait+bend*.46,0,0)
        result['shin'+d]=(knee-bend,0,0)
        result['foot'+d]=(-(thigh+knee)-s*a*gait*.6+bend*.37,0,0)
        result['arm'+d]=(l if s==1 else r,0,-s*(12 if name=='cheer' else 0))
        result['forearm'+d]=(el if s==1 else er,0,0)
    if current=='burglar' and name in ('idle','walk','run','flee','strike'):
        thigh,knee=22,-40
        pitch-=12
        head+=9
    if current=='watch' and name=='idle':pitch,yaw=0,c
    if current=='watch' and name=='strike':
        r=-72*k
    if current=='watch' and gait:
        pitch,r,yaw=0,0,a*3
    if (current=='burglar' and name in ('idle','strike')) or gait or name in ('sit','gamble','bind','reset_trap','steal','pick_lock'):
        # Correct hip elevation from the lower of the two boot soles.
        floors=[]
        for d in ('.L','.R'):
            angle=0
            height=.79
            for bone,child in [('thigh','shin'),('shin','foot')]:
                angle+=math.radians(result[bone+d][0])
                delta=bones[child+d][1]-bones[bone+d][1]
                height+=delta[1]*cos(angle)-delta[2]*sin(angle)
            angle+=math.radians(result['foot'+d][0])
            floors.append(height-.111*cos(angle)-max(.12*sin(angle),-.24*sin(angle)))
        dy=-min(floors)
    return result,dy

batch=mode in ('batch2','verify2','quick2')
current=None
roles=('tinker','burglar','spy','watch')
def clips(role):
    if role not in roles:return frames
    extra={'tinker':'work mend repair haul eat sit sleep chat_a chat_b scared',
           'watch':'captured'}.get(role,'sneak flee pick_lock steal captured')
    return {k:frames[k] for k in ('idle walk run strike downed carried bind '+extra).split()}

def tailor(role):
    global P,B,F,UV,lamp,tex,current,runner
    current=role
    runner=True
    P,B,F,UV,lamp=[],[],[],[],None
    t,b,s,w=[role==r for r in roles]
    body()
    # Recurve the waist, crease sleeves, fit the boots over the shared ankles.
    for i,(x,y,z) in enumerate(P):
        m=int(UV[i][0]*4)+4*int((1-UV[i][1])*4)
        bone=B[i]
        if bone.startswith(('foot','shin','thigh')):
            x+=math.copysign(.033*min(1,(.85-z)*2.2),x)
            if b:y-=.104*max(0,1-abs(z-.42)/.4)
        if bone.startswith(('hand','fingers','forearm')) and not t and m==skin:
            m=boot
        if w and bone.startswith(('arm','forearm','shin')):m=iron
        if bone=='chest' and m==cloth:
            x*=.94
        if m==linen and not t:m=iron if w else cloth
        UV[i]=((m%4+(UV[i][0]*4)%1)/4,1-(m//4+((1-UV[i][1])*4)%1)/4)
        P[i]=(x,y,z)
    face()
    H='head'
    # Lower lids, ivory, iris, cheek-framing locks.
    for j in (-1,1):
        x=j*.043
        rod(H,paper,(x-j*.016,-.311,1.454),(x+j*.015,-.305,1.456),.006,n=5)
        rod(H,hair,(x,-.314,1.448),(x,-.315,1.462),.007,n=6)
        if not b:
            oval(H,skin,j*.102,-.2,1.434,.018,.024,.038,5)
            path(H,hair,[(j*.069,-.281,1.53),(j*.099,-.254,1.452),(j*.084,-.239,1.357)],.019)
    if not b:
        oval(H,hair,0,-.157,1.49,.119,.112,.121,10)
    # Fluted open-front overgarment. Hand-set folds taper towards the belt.
    def drape(rows,mat,arc,count=20):
        start=len(P)
        ring([r[0] for r in rows],mat,[r[1:] for r in rows],count,False,arc)
        for i in range(start,len(P)):
            k,j=divmod(i-start,count+1)
            x,y,z=P[i]
            v=sin(2.36*j+.4*k)
            amp=.018*(1-k/len(rows))*v
            P[i]=(x+amp*sin((j*2/count-1)*arc),y-amp*cos((j*2/count-1)*arc),z+(.022*v if not k else 0))
    R,L='hand_r','hand_l'
    for j in (-1,1):
        shin='shin'+('.L' if j>0 else '.R')
        for z in (.183,.313):
            offset=-.104*max(0,1-abs(z-.42)/.4) if b else 0
            rod(shin,strap,(j*.162,offset,z),(j*.162,offset,z+.028),.084,.082,9)
            rod(shin,gold if t else iron,(j*.207,offset-.069,z),(j*.207,offset-.069,z+.027),.012,n=5)
        if not s:
            x=j*.177
            ring('belt',hide,[(.727,.054,.039,-.136,x),(.756,.076,.06,-.139,x),
                (.854,.071,.05,-.133,x),(.884,.053,.041,-.132,x)],7)
            rod('belt',strap,(x,-.192,.776),(x,-.183,.872),.024,n=6)
            oval('belt',gold,x,-.217,.799,.012,.007,.012,5)
        if t:
            for k in range(3):
                path(H,hair,[(j*.051,-.211,1.586),(j*(.089+.009*k),-.251+.028*k,1.509),
                             (j*.08,-.12+.009*k,1.56)],.014)
        if w:
            rod(H,hair,(0,-.327,1.406),(j*.059,-.306,1.387),.012,.018)
        if s:
            path('chest',gold,[(0,-.393,1.163),(j*.169,-.36,1.187),
                                (j*.293,-.266,1.222),(j*.358,-.109,1.26)],.006)
    if t or w:
        drape([('hips',.46 if t else .39,.245,.217,-.043,0),
               ('hips',.65,.248,.206,-.032,0),('hips',.851,.193,.166,-.016,0),
               ('spine',.959,.154,.139,-.033,0),('chest',1.14,.175,.176,-.111,0),
               ('chest',1.297,.129,.15,-.109,0)],linen if t else cloth,1.12,14)
        for j in (-1,1):
            rod('chest',strap,(j*.116,-.194,1.27),(j*.14,-.087,1.37),.023)
            oval('chest',gold,j*.105,-.229,1.265,.014,.01,.016,5)
    if t:
        oval(H,hair,0,-.067,1.565,.083,.074,.085,9)
        rod(H,strap,(0,-.194,1.496),(0,-.19,1.53),.124,n=14)
        for j in (-1,1):
            x=j*.056
            rod(H,gold,(x,-.282,1.513),(x,-.343,1.522),.053,n=12)
            rod(H,glass,(x,-.344,1.522),(x,-.353,1.523),.041,n=12)
            rod('back',wood,(j*.145,.151,.94),(j*.145,.151,1.39),.024)
        ring('back',hide,[(.921,.185,.11,.178,0),(1.25,.205,.123,.178,0),(1.32,.178,.1,.178,0)],8)
        for j in range(-2,3):
            x=j*.067
            z=1.43-.04*(j%3)
            rod('back',wood,(x,.24,1.19),(x*1.32,.24,z),.019)
            rod('back',iron,(x*1.32,.24,z),(x*1.32,.24,z+.067),.031,.014)
        rod('back',strap,(-.19,.31,1.24),(.19,.31,1.24),.033)
        rod(R,iron,(-.31,-.26,.856),(-.343,-.342,.515),.023)
        for j in (-1,1):
            path(R,iron,[(-.343,-.342,.515),(-.343+j*.051,-.346,.492),(-.344+j*.048,-.363,.428)],.019)
    if b:
        ring(H,cloth,[(1.468,.132,.144,-.195,0),(1.518,.13,.14,-.192,0),(1.588,.094,.105,-.16,0),(1.6,.044,.056,-.142,0)],14)
        ring(H,boot,[(1.338,.082,.103,-.19,0),(1.405,.117,.157,-.201,0),(1.442,.12,.139,-.203,0)],12)
        ring(H,trim,[(1.469,.134,.146,-.195,0),(1.487,.136,.146,-.195,0)],14,False)
        ring('hips',gold,[(.87,.218,.167,0,0),(.931,.209,.164,0,0)],14)
        oval('back',hide,.062,.209,1.202,.327,.263,.35,14)
        for j in (-1,1):
            path('back',rope,[(j*.147,-.191,1.225),(j*.183,-.064,1.401),(j*.182,.146,1.522),(.064,.234,1.538)],.024)
        rod('back',rope,(.054,.19,1.486),(.074,.224,1.554),.072,.121,9)
        path(R,iron,[(-.332,-.337,.46),(-.309,-.26,.85),(-.311,-.314,.91),(-.311,-.36,.897)],.02)
    if s:
        # Leave a vent at the front, facing strips down both edges.
        rows=[('hips',.114,.384,.344,.012,0),('hips',.43,.334,.3,0,0),
              ('hips',.86,.279,.248,-.02,0),('chest',1.225,.346,.251,-.075,0),
              ('chest',1.363,.242,.218,-.104,0),('chest',1.41,.16,.153,-.131,0)]
        start=len(P)
        drape(rows,cloth,2.78,24)
        for i in range(start,len(P)):
            x,y,z=P[i]
            P[i]=(-x,2*rows[(i-start)//25][4]-y,z)
        for j in (0,24):
            for k in range(5):
                i=start+25*k+j
                rod(rows[k][0],trim,P[i],P[i+25],.014)
        ring(H,cloth,[(1.325,.226,.213,-.126,0,.11),(1.45,.18,.239,-.134,0),
            (1.573,.144,.242,-.142,0,-.04),(1.682,.124,.174,-.113,0),
            (1.8,.017,.022,-.035,0)],16,False)
        for j in (-1,1):
            path(H,trim,[(0,-.384,1.613),(j*.102,-.317,1.601),(j*.128,-.306,1.45),(j*.142,-.29,1.299)],.014)
        ring('chest',cloth,[(1.248,.366,.289,-.104,0,.121),(1.326,.309,.255,-.101,0,.092),(1.406,.198,.18,-.135,0)],18,False)
        oval('chest',gold,0,-.378,1.223,.043,.019,.044)
        rod(L,paper,(.289,-.213,.863),(.336,-.365,.632),.035)
        rod(L,hide,(.317,-.3,.743),(.324,-.32,.715),.038)
        rod(R,iron,(-.309,-.27,.74),(-.347,-.44,.492),.034,.002,5)
        rod(R,gold,(-.37,-.294,.708),(-.251,-.294,.708),.014)
    if w:
        ring(H,iron,[(1.467,.199,.211,-.194,0),(1.505,.136,.152,-.194,0),
            (1.583,.123,.139,-.194,0),(1.644,.047,.062,-.194,0)],16)
        rod(H,gold,(0,-.194,1.504),(0,-.194,1.52),.144,n=16)
        for j in range(5):
            x=(j-2)*.019
            ring('head_top',linen,[(1.629,.018,.018,-.193,0),(1.746,.027,.048,-.147,x),
                (1.85-abs(x),.024,.061,-.012,x*1.5),(1.808-abs(x),.013,.039,.117,x*2)],6)
        for j in (-1,1):
            oval('arm'+('.L' if j>0 else '.R'),iron,j*.24,-.09,1.271,.129,.135,.123)
            rod('chest',trim,(j*.044,-.295,1.112),(j*.044,-.29,1.23),.021)
        rod('chest',trim,(-.05,-.295,1.181),(.05,-.295,1.181),.021)
        rod(R,wood,(-.325,-.272,.024),(-.325,-.272,1.682),.018,n=9)
        rod(R,iron,(-.325,-.272,1.651),(-.325,-.272,1.694),.026,.045,5)
        rod(R,iron,(-.325,-.272,1.694),(-.325,-.272,1.85),.045,.002,5)
        lamp=len(P)
        rod(L,iron,(.311,-.27,.747),(.353,-.33,.629),.014)
        rod(L,glass,(.353,-.33,.447),(.353,-.33,.62),.079,n=8)
        for z in (.429,.612):
            rod(L,iron,(.353,-.33,z),(.353,-.33,z+.034),.097,.086,n=8)
        for j in range(6):
            x,y=.353+.08*sin(j*pi/3),-.33+.08*cos(j*pi/3)
            rod(L,iron,(x,y,.44),(x,y,.63),.009,n=4)
    # Keep faces visible below the brim at the elevated game camera.
    for i,(x,y,z) in enumerate(P):
        if B[i] in ('head','head_top'):
            angle=-.19 if t or b else -.12
            y,z=(y+.19)*cos(angle)-(z-1.456)*sin(angle)-.19,(y+.19)*sin(angle)+(z-1.456)*cos(angle)+1.456
        if b:
            shift=max(0,z-.94)
            y-=shift*.204
            if B[i]=='back':y+=.08
        if w and B[i] not in (R,L,'hand.L','hand.R'):
            z+=min(.09,max(0,z-.94)*.21)
        P[i]=(x,y,z)
    height=dict(tinker=1.65,burglar=1.6,spy=1.8,watch=1.85)[role]
    top=max(p[2] for i,p in enumerate(P) if B[i]!=R)
    P=[(x,y,z+(height-top)*max(0,z-1.52)/(top-1.52) if B[i]!=R else z) for i,(x,y,z) in enumerate(P)]
    tex=atlas()
    print(role,len(F),flush=True)

def pack(role):
    from mathutils import Euler
    blob=bytearray()
    views=[]
    access=[]
    def view(data):
        blob.extend(bytes(-len(blob)%4))
        views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data)))
        blob.extend(data)
        return len(views)-1
    def acc(data,kind='VEC3',ctype=5126,bounds=False):
        a=np.asarray(data,dtype={5126:'<f4',5123:'<u2',5121:'u1'}[ctype])
        item=dict(bufferView=view(a.tobytes()),componentType=ctype,count=len(a),type=kind)
        if bounds:
            item.update(min=np.atleast_1d(a.min(0)).tolist(),max=np.atleast_1d(a.max(0)).tolist())
        access.append(item)
        return len(access)-1
    nodes=[]
    matrices=[]
    for name,(parent,pos) in bones.items():
        offset=pos-bones[parent][1] if parent else pos
        node=dict(name=name,translation=offset.tolist())
        children=[i for i,n in enumerate(names) if bones[n][0]==name]
        if children:node['children']=children
        nodes.append(node)
        m=np.eye(4)
        m[3,:3]=-pos
        matrices.append(m)
    skin=dict(name='Guild',joints=list(range(30)),skeleton=0,inverseBindMatrices=acc(matrices,'MAT4'))
    positions=np.array(P)[:,[0,2,1]]*[-1,1,1]
    me=bpy.data.meshes.new('Normals')
    me.from_pydata(positions.tolist(),[],F)
    me.update()
    normals=np.array([tuple(v.normal) for v in me.vertices])
    bpy.data.meshes.remove(me)
    # Weld lighting across the UV seam without merging UVs.
    groups={}
    for i,p in enumerate(positions):groups.setdefault((B[i],*p.round(5)),[]).append(i)
    for ids in groups.values():
        normal=normals[ids].sum(0)
        length=np.linalg.norm(normal)
        normals[ids]=normal/length if length>1e-5 else [0,1,0]
    J=np.zeros((len(B),4),int)
    W=np.zeros((len(B),4))
    for i,b in enumerate(B):
        J[i,0]=names.index(b)
        W[i,0]=1
        if b=='hips' and P[i][2]<.79 and abs(P[i][0])<.355:
            # Carry the split coat with the upper legs during a seated pose.
            left=np.clip(.5+P[i][0]*4,0,1)
            follow=np.clip((.83-P[i][2])*4.5,0,.96)
            J[i,1:3]=names.index('thigh.L'),names.index('thigh.R')
            W[i,:3]=1-follow,follow*left,follow*(1-left)
        if b=='spine':
            J[i,1]=1
            W[i,:2]=.52,.48
        if b.startswith('thigh') and P[i][2]>.78:
            J[i,1]=1
            W[i,:2]=.35,.65
    attrs=dict(POSITION=acc(positions,bounds=True),NORMAL=acc(normals),
               TEXCOORD_0=acc([(u,1-v) for u,v in UV],'VEC2'),JOINTS_0=acc(J,'VEC4',5121),WEIGHTS_0=acc(W,'VEC4'))
    prim=dict(attributes=attrs,indices=acc(np.ravel(F),'SCALAR',5123),material=0)
    mesh=dict(name=role,primitives=[prim])
    if lamp is not None:
        glow_uv=[(u,1-v) if i>=lamp and int(u*4)==glass%4 and int((1-v)*4)==glass//4
                 else (.002,.002) for i,(u,v) in enumerate(UV)]
        attrs['TEXCOORD_1']=acc(glow_uv,'VEC2')
        delta=np.zeros_like(positions)
        delta[lamp:]=[-.17,.90,-.102]-positions[lamp:]
        prim['targets']=[dict(POSITION=acc(delta,bounds=True))]
        mesh.update(weights=[0],extras=dict(targetNames=['lantern_hidden']))
    nodes.append(dict(name=role,mesh=0,skin=0))
    animations=[]
    for name,n in clips(role).items():
        channels=[]
        samplers=[]
        loop=name not in once
        time=acc(np.arange(n+1)/30,'SCALAR',bounds=True)
        samples=[pose(name,i/n) for i in range(n+1)]
        if loop:samples[-1]=samples[0]
        def track(b,path,values):
            channels.append(dict(sampler=len(samplers),target=dict(node=names.index(b),path=path)))
            samplers.append(dict(input=time,output=acc(values,'VEC4' if path=='rotation' else 'VEC3')))
        track('hips','translation',[[0,.81+dy,0] for p,dy in samples])
        for bone in samples[0][0]:
            qs=[]
            for pose_data,_ in samples:
                q=Euler(np.radians(pose_data[bone]).tolist()).to_quaternion()
                qs.append([q.x,q.y,q.z,q.w])
            track(bone,'rotation',qs)
        animations.append(dict(name=name,channels=channels,samplers=samplers,extras=dict(loop=loop,fps=30,frames=n)))
    mat=dict(name=role+'_paint',doubleSided=True,pbrMetallicRoughness=dict(
        baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.86))
    if lamp is not None:
        mat.update(emissiveTexture=dict(index=0,texCoord=1),emissiveFactor=[.26,.65,1] if current=="watch" else [.58,.34,.09])
    doc=dict(asset=dict(version='2.0',generator='Overlord AR-098' if current else 'Overlord AR-097'),scenes=[dict(nodes=[0,30])],
             scene=0,nodes=nodes,skins=[skin],meshes=[mesh],animations=animations,
             materials=[mat],textures=[dict(source=0)],images=[dict(bufferView=view(tex),mimeType='image/png')],
             buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=access)
    header=json.dumps(doc,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    blob.extend(bytes(-len(blob)%4))
    file=out/(role+'.glb')
    file.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(blob),len(header),b'JSON')
                     +header+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
    # glTF has no standard loop flag. Godot applies these per-animation overrides.
    settings=',\n'.join('"%s": { "settings/loop_mode": %d }'%(n,n not in once) for n in clips(role))
    sidecar=file.with_suffix('.glb.import')
    if not sidecar.exists():
        sidecar.write_text('[remap]\n\nimporter="scene"\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://'+
            file.relative_to(base).as_posix()+'"\n\n[params]\n\nmeshes/generate_lods=false\nskins/use_named_skins=true\n'
            'animation/import=true\nanimation/fps=30\nanimation/trimming=false\n_subresources={\n"animations": {\n'+
            settings+'\n}\n}\n')

def verify():
    reference=None
    for role in ('thug','runner','rig_reference')+(roles if batch else ()):
        frames=clips(role)
        data=(out/(role+'.glb')).read_bytes()
        magic,version,length,n=struct.unpack_from('<4sIII',data)
        assert magic==b'glTF' and version==2 and length==len(data)
        g=json.loads(data[20:20+n])
        blob=data[28+n:]
        def read(i):
            a=g['accessors'][i]
            v=g['bufferViews'][a['bufferView']]
            return np.frombuffer(blob[v['byteOffset']:v['byteOffset']+v['byteLength']],
                {5126:'<f4',5123:'<u2',5121:'u1'}[a['componentType']]).reshape(a['count'],-1)
        assert all(len(g[k])==1 for k in ('skins','meshes','materials','images'))
        skin=g['skins'][0]
        assert [g['nodes'][i]['name'] for i in skin['joints']]==names and len(names)==30
        rest=(g['nodes'][:30],read(skin['inverseBindMatrices']).tolist())
        if reference is None:reference=rest
        assert reference==rest
        v=g['bufferViews'][g['images'][0]['bufferView']]
        assert struct.unpack_from('>II',blob,v['byteOffset']+16)==(1024,1024)
        p,=g['meshes'][0]['primitives']
        a=p['attributes']
        tri=len(read(p['indices']))//3
        if role in roles:
            pos=read(a['POSITION'])
            assert np.allclose(pos[:,1].min(),0,atol=.001)
            assert np.isclose(pos[:,1].max(),dict(tinker=1.65,burglar=1.6,spy=1.8,watch=1.85)[role])
            assert np.all(np.ptp(pos[:,[0,2]],axis=0)<=1)
        assert tri<=5000 and read(p['indices']).max()<len(read(a['POSITION']))
        assert read(a['JOINTS_0']).max()<30 and np.allclose(read(a['WEIGHTS_0']).sum(1),1)
        assert np.allclose(np.linalg.norm(read(a['NORMAL']),axis=1),1)
        assert len(g['animations'])==len(frames) and {x['name'] for x in g['animations']}==set(frames)
        for anim in g['animations']:
            name=anim['name']
            assert anim['extras']['loop']==(name not in once)
            assert all(ch['target']['node']!=0 for ch in anim['channels'])
            for sampler in anim['samplers']:
                assert np.allclose(read(sampler['input']).ravel(),np.arange(frames[name]+1)/30)
                values=read(sampler['output'])
                assert len(values)==frames[name]+1 and np.isfinite(values).all()
                if name not in once:assert np.array_equal(values[0],values[-1])
        print('verified',role,tri,'tris',len(names),'bones',len(frames),'clips',flush=True)

if mode in ('batch2','quick2'):
    for unit in roles:
        tailor(unit)
        pack(unit)
elif not batch and mode not in ('thug','runner','verify'):
    for runner in (False,True):
        build()
        pack('runner' if runner else 'thug')
        if runner:pack('rig_reference')

if mode not in ('thug','runner'):verify()
def load_asset(file,x=0,y=0):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    objects=set(bpy.data.objects)-before
    for ob in objects:
        if ob.type=='ARMATURE':
            ob.data.pose_position='REST'
            assert len(ob.data.bones)==30
        if not ob.parent:
            ob.rotation_mode='XYZ'
            ob.rotation_euler.z+=pi
            ob.location+=Vector((x,y,0))
    return objects

def preview():
    rows=[]
    tiny=[]
    for role in (roles if batch else ('thug','runner')):
        sc=scene()
        load_asset(out/(role+'.glb'))
        angles=[-pi/4+i*pi/2 for i in range(4)]
        rows.append(np.hstack([render(sc,t,272,338,2.58) for t in angles]))
        shots=[]
        for t in angles:
            frame=render(sc,t,256,256,128*14/720)
            shots.append(frame.reshape(128,2,128,2,3).mean((1,3)).astype('uint8'))
        tiny.extend(shots)
        if role=='thug':
            close=render(sc,angles[0],510,600,2.22)
            close[-131:-3,-131:-3]=shots[0]
            (base/'design/unit-styles/thug-d-render.png').write_bytes(png(close))
    strip=np.hstack([np.pad(im,((0,0),(4,4),(0,0)),mode='edge') for im in tiny])
    if batch:strip=np.vstack(np.hsplit(strip,2))
    (out/('preview_batch2.png' if batch else 'preview.png')).write_bytes(png(np.vstack(rows+[strip])))
    qa=base/'production/qa/evidence'
    qa.mkdir(parents=True,exist_ok=True)
    context=[]
    for role in (roles if batch else ('thug','runner')):
        sc=scene()
        load_asset(out/(role+'.glb'))
        for path,x,y in [('rooms/bone_bunks/bunk',1.4,1.55),
                         ('rooms/cellar_kitchen/trestle_table',-2.14,.54),
                         ('hallway/crate_stack',1.65,-.68)]:
            load_asset(base/'assets/models'/(path+'.glb'),x,y)
        for ob in sc.objects:
            if ob.type=='LIGHT':ob.data.energy*=.12
        sc.world.color=(.18,.17,.16)
        bpy.ops.object.light_add(type='POINT',location=(-.68,-.75,1.68))
        light=bpy.context.object.data
        light.color=(1,.57,.23)
        light.shadow_soft_size=.4
        pair=[]
        for energy in (43,0):
            light.energy=energy
            shot=render(sc,-pi/4,640,384,320*14/720)
            pair.append(shot.reshape(192,2,320,2,3).mean((1,3)))
        context.append(np.hstack(pair))
    color=np.vstack(context)
    grey=np.repeat((color@[.2126,.7152,.0722])[:,:,None],3,axis=2)
    small=color.reshape(-1,2,320,2,3).mean((1,3))
    for axis in (0,1):
        small=sum(np.roll(small,i,axis)*math.exp(-i*i/24.5) for i in range(-11,12))/sum(math.exp(-i*i/24.5) for i in range(-11,12))
    (qa/('ar098-readability.png' if batch else 'ar097-readability.png')).write_bytes(png(np.vstack([color,grey,np.hstack([small,np.repeat((small@[.2126,.7152,.0722])[:,:,None],3,axis=2)])]).astype('uint8')))

if mode=='batch2' or (not batch and mode not in ('verify','runner','thug','quick')):preview()

def sample_motion():
    for role in (roles if batch else ('thug','runner','rig_reference')):
        frames=clips(role)
        sc=scene()
        sc.render.fps=30
        objects=load_asset(out/(role+'.glb'))
        rig,=[o for o in objects if o.type=='ARMATURE']
        unit,=[o for o in objects if o.type=='MESH' and len(o.data.vertices)>500]
        rig.data.pose_position='POSE'
        anim=rig.animation_data
        anim.use_nla=False
        assert len(bpy.data.actions)==len(frames)
        samples=[]
        for name,n in frames.items():
            action,=[a for a in bpy.data.actions if a.name.split('|')[0]==name]
            anim.action=action
            anim.action_slot=action.slots[0]
            for t in (0,n//4,n//2,n):
                sc.frame_set(t)
                mesh=unit.evaluated_get(bpy.context.evaluated_depsgraph_get())
                verts=np.empty(len(mesh.data.vertices)*3,dtype=np.float32)
                mesh.data.vertices.foreach_get('co',verts)
                assert np.isfinite(verts).all() and np.abs(verts).max()<4
                if role!='rig_reference' and name in ('walk','strike','downed','sit') and t==(n if name=='downed' else n//4):
                    samples.append(render(sc,.6,192,192,2.75))
        if samples:
            (base/'production/qa/evidence'/(('ar098-' if batch else 'ar097-')+role+'-motion.png')).write_bytes(png(np.hstack(samples)))
        print('verified sampled motion',role,flush=True)

if mode in ('verify','verify2','batch2'):sample_motion()
