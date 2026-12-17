"""Blender 5.3 -b -P s2_units.py -- [batch2] [draft|verify|qa]
Derived from style_d_units.py. Default builds both pilots and preview.
Pass -- batch2 qa for the remaining four, their sheet and QA evidence.
Draft compares against S2 in the temp directory. QA adds motion and context renders.
Procedural tailoring in metres, +Z up, -Y forward. Direct glTF packing
preserves the exact joint palette and sampling across Blender versions.
"""
import bpy, numpy as np, sys, math, struct, json, zlib, tempfile
from pathlib import Path
from math import sin, cos, pi
from mathutils import Vector
base=Path(__file__).resolve().parents[3]
out=base/'assets/models/units/s2'
out.mkdir(parents=True,exist_ok=True)
tmp=Path(tempfile.gettempdir())
mode=sys.argv[-1]
batch='batch2' in sys.argv
heights=dict(runner=1.6,tinker=1.7,spy=1.8,watch=1.85)
palettes={
    'runner':'DB8D32 9F4621 FFAB71 593338 FFE4A5 FFAD34 331421 8A301B A95324 E7AE56 FFD669 FFEEDD C13C20 522121 C18748 C95532',
    'tinker':'79503C 77341E D97E48 482433 EAD7AB EDA43E 32141A FFD599 914421 CE8133 FFC851 FFE6BD 624032 512429 837574 CF5630',
    'spy':'2F4A44 453336 F09A67 293337 A9C4BA B39056 151522 241829 875540 B79462 FFC851 FFE6BD 486358 292331 A1BFB6 963A42',
    'watch':'A7C3DA 384968 F7AC79 202940 CFE3F0 E8BA69 14182A 412337 56343B D8A372 98EFFF FFE6BD 365495 282138 7696BD A23F3A'}

cloth,hide,skin,boot,linen,gold,black,hair,wood,rope,glass,paper,trim,strap,iron,lip=range(16)

def png(a):
    def chunk(t,b):
        return struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b))
    h,w=a.shape[:2]
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
            +chunk(b'IDAT',zlib.compress(b''.join(b'\0'+r.tobytes() for r in a)))+chunk(b'IEND',b''))

def atlas():
    colors=('423948 784634 FFA16C 372533 E1AF79 E9A036 210F1A 301725 C58650 D69959 FFC851 FFE6BD 913946 49202A 909092 BA493B' if thief else
            '8A3B2E 864129 F99359 51282A FFD488 E79A34 270F16 B74516 985323 D69248 FFC851 FFE6BD 79332B 52211A 986039 BF4630')
    colors=palettes.get(role,colors)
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
        # Directional dry strokes and warm reflected light along the silhouette.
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
        if m==skin:l=.65+.45*y+.035*t+.043*n
        brush=np.zeros_like(x)
        for scale in (26,65,145):
            grid=rng.normal(size=(scale,scale))
            brush+=grid[((y+.25*x)*scale*.56).astype(int),((f+.09*y)*scale*.84).astype(int)%scale]
        l+=.035*brush+.075*np.sin(23*f+5*y+n)
        rim=np.exp(-((f-.747)/.046)**2)+.67*np.exp(-((f-.24)/.033)**2)
        paint=l[:,:,None]*rgb
        # Keep reflected light off the broad garment panels.
        if role in ('thug','tinker') and m in (cloth,trim,wood,hide):
            rim*=.19
        if role=='spy' and m in (cloth,trim,linen):
            rim*=0
        paint+=rim[:,:,None]*([87,109,99] if thief and m in (cloth,boot,hair) else
                              [95,132,145] if role in ('watch','spy') else [144,88,29])
        if m in (cloth,boot,wood,hair,hide):
            paint*= (.76+.26*y-.21*np.exp(-((y-.23)/.095)**2))[:,:,None]
            paint+=np.maximum(0,brush-1.4)[:,:,None]*[13,6,2]
        if thief and (m==boot or (m==cloth and role!='spy')):
            paint+=np.exp(-((f-.257)/.038)**2)[:,:,None]*[62,85,78]
            paint+=np.maximum(0,.52-y)[:,:,None]*[24,21,26]
        if role=='spy' and m==cloth:
            # Narrow pale facing at the two side seams.
            border=np.exp(-((abs(x-.5)-.25)/.012)**2)[:,:,None]
            paint=paint*(1-border)+border*[169,196,186]
        if m==glass:paint=paint*.64+np.exp(-12*(y-.49)**2)[:,:,None]*([63,175,240] if role=='watch' else [204,147,22])
        if m==cloth:
            # Broken scumbled marks across the ridges of each fold.
            ridge=np.maximum(0,fold+.25)*np.maximum(0,brush+.35)
            paint+=ridge[:,:,None]*([5,5,6] if thief else [13,6,2])
        if m==paper:paint=portrait(x,y,t)
        i,j=divmod(m,4)
        a[i*256:i*256+256,j*256:j*256+256]=paint
    # Reserve a black texel block for non-emissive surfaces on the same atlas.
    a[:5,:5]=0
    return png(a.clip(0,255).astype('uint8'))


def portrait(u,v,grain):
    # Coordinates across the visible half of the head, chin to hairline.
    x=(u-.5)*2
    a=abs(x)
    y=1-v
    def wash(dx,dy,w,h):
        return np.exp(-(dx/w)**2-(dy/h)**2)
    light=wash(x,y-.5,.64,.5)
    img=np.array([104,34,27])+light[:,:,None]*[160,123,68]
    def dab(mask,c):
        k=np.clip(mask,0,1)[:,:,None]
        img[:]=img*(1-k)+np.array(c)*k
    dab(wash(a-.32,y-.404,.17,.11)*.65,[235,77,39])
    if role=='tinker':img*=np.array([.81,.72,.68])
    eye=y-.59-(.26 if thief else .08)*(a-.226)
    dab(wash(a-.22,eye-.04,.17,.11)*.77,[100,31,20])
    def stroke(h,w,c,span=.13,center=.22):
        dab(np.minimum((span-abs(a-center))*110,(w-abs(h))*165)+.55,c)
    ink=[46,12,16]
    curve=((a-.22)/.118)**2
    stroke(eye-.014,.056-.046*curve,ink)
    stroke(eye+.002,(.033 if thief else .025)-.032*curve,[255,231,183])
    dab(2*wash(a-.204,eye-.004,.045,.039),ink)
    dab(2*wash(a-.192,eye-.018,.012,.012),[255,249,220])
    if role=='runner':
        dab(wash(a-.33,y-.46,.12,.07)*.6,[240,79,43])
        for j in range(4):dab(wash(a-.285-.037*j,y-.46-.019*sin(j*4),.012,.01),[126,45,22])
    stroke(eye-.098+.043*((a-.25)/.15)**2,.032-.08*(a-.2),ink,.165)
    dab(wash(x,y-.46,.052,.13),[255,204,126])
    dab(wash(a-.059,y-.405,.03,.014),[115,30,21])
    smile=y-(.264+.08*x+.98*x*x if thief else .257+.99*x*x)
    if role=='watch':smile=y-.286+.42*x*x
    if role=='runner':smile=y-.261-.75*x*x+.11*x
    width=.207 if thief else .296
    k=1-(a/width)**2
    stroke(smile,(.059 if thief else .157)*k,[153,36,28],width,0)
    stroke(smile-.006,(.036 if thief else .142)*k,ink,width,0)
    stroke(smile-(.019 if thief else .068)*k,(.014 if thief else .033)*k,[255,234,188],width,0)
    dab(wash(x,smile+(.041 if thief else .085),.083,.014),[255,120,91])
    return img+grain[:,:,None]*3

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
            if m==paper:
                UV[-1]=((3+max(.02,min(.98,.5+t/pi*.96)))/4,(1+.02+.96*k/(len(rows)-1))/4)
            if m in (cloth,wood) and N>=12:
                ripple=.056*sin(7*t+.5*k)+.022*cos(5*t-k)
                P[-1]=(p.x+(p.x-x)*ripple,p.y+(p.y-y)*ripple,p.z+.011*sin(4*t+k))
            i=len(P)-1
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


def head():
    start=len(P)
    b='head'
    ring(b,paper,[(1.25+.068*i,w,d,-.21,0) for i,(w,d) in enumerate([
        (.039,.109),(.104 if thief else .131,.159),(.167,.177),(.181,.169),(.175,.16),(.091,.1)])],24)
    oval(b,skin,0,-.383,1.432,.031 if thief else .048,.038,.032,7)
    for s in (-1,1):
        rod(b,black,(s*.019,-.374,1.503),(s*.126,-.325,1.533),.015,.011,5)
        if batch:continue
        if thief:
            for i in range(3):
                y=-.27+i*.089
                pts=[(.13*s,y,1.53),(.211*s,y-.035,1.433),(.168*s,y-.057,1.37),
                     (.218*s,y-.086,1.307),(.249*s,y-.098,1.354)]
                for j in range(4):
                    rod(b,hair,pts[j],pts[j+1],.059-j*.014,.045-j*.014,6)
            rod(b,hair,(.041*s,-.366,1.554),(.177*s,-.308,1.46),.041,.014,7)
        else:
            for i in range(3):
                x=s*(.03+.049*i)
                rod(b,hair,(x,-.302,1.29+.039*i),(x*.75,-.328,1.158+.047*i),.079,.023,8)
            rod(b,hair,(s*.017,-.396,1.415),(s*.117,-.362,1.39),.021,.027,6)
            rod(b,hair,(s*.117,-.362,1.39),(s*.164,-.356,1.431),.027,.004,6)
    if batch:
        batch_head(start)
        return
    if thief:
        oval(b,hair,0,-.138,1.416,.21,.164,.186,10)
        ring(b,cloth,[(1.51,.197,.19,-.21,0),(1.552,.254,.248,-.196,-.027),
                      (1.63,.205,.187,-.168,-.055),(1.665,.066,.095,-.176,-.073)],16)
        oval(b,boot,-.032,-.365,1.539,.177,.116,.023,10)
    else:
        # Continuous hood from the opening around the face to the nape.
        start_hood=len(P)
        for k,(y,w,h,z) in enumerate([(-.385,.218,.198,1.407),(-.401,.246,.218,1.407),
                (-.343,.263,.229,1.411),(-.246,.255,.251,1.41),
                (-.103,.285,.222,1.386),(.034,.23,.192,1.354),(.101,.104,.093,1.315),(.106,.004,.004,1.32)]):
            for j in range(25):
                t=j*pi/12
                c=cos(t)
                u=sin(t)
                fold=.014*sin(6*t+k*.92)
                x=(w+fold)*u*(1-.39*c)
                P.append((x,y+max(0,1-k*.33)*(.119-.164*c),z+(h+fold)*c+.049*c**8))
                B.append(b)
                UV.append(((.02+.96*j/24)/4,1-(.02+.96*k/7)/4))
                i=len(P)-1
                if j and k:F.extend([(i-26,i-1,i),(i-26,i,i-25)])
        oval(b,hair,0,-.309,1.226,.139,.083,.089,9)
    angle=.38 if thief else .34
    for i in range(start,len(P)):
        x,y,z=P[i]
        y+=.21
        z-=1.42
        P[i]=(x,y*cos(angle)+z*sin(angle)-(.38 if thief else .21),
              z*cos(angle)-y*sin(angle)+(1.31 if thief else 1.42))
    dz=(1.6 if thief else 1.7)-max(z for x,y,z in P[start:])
    for i in range(start,len(P)):
        x,y,z=P[i]
        P[i]=(x,y,z+dz)

def body():
    q=dict(runner=.7,tinker=.95,watch=.87,spy=.68).get(role,.73 if thief else 1)
    y=-.142 if thief else -.054
    start=len(P)
    ring(['hips','hips','spine','chest','chest','chest'],cloth,[
        (.504 if thief else .346,.485*q,.311*q,0,0,-.292),(.74,.354*q,.241*q,0,0,-.084),
        (.924,.281*q,.211*q,0,0),(1.084,.337*q,.24*q,y,0),
        (1.255,.381*q,.212*q,y,0),(1.346,.17,.142,y,0)],24,False)
    # Split coat with a leather lining. The gap widens towards the hem.
    F[:]=[f for f in F if not (start<=min(f)<start+50 and 11<=(min(f)-start)%25<=12)]
    for i in range(start,start+50):
        x,y,z=P[i]
        t=math.atan2(x,-y)
        wave=sin(8*t+.44)+.34*sin(13*t)
        j=(i-start)%25
        if not thief and y>=-.08:
            x*=1.23 if i<start+25 else 1.13
            y*=1.19
            wave*=.79
        if not thief and j in (8,9,10,14,15,16):
            x*=1.155
            y*=1.22
        if j in (11,13):
            x=(j-12)*(.272 if i<start+25 else .119)*q
            y=(-.329 if i<start+25 else -.306)*q
            z-=.102 if i<start+25 else .014
        P[i]=(x*(1+.097*wave),y*(1+.13*wave),z+.036*wave)
    if batch:
        for i in range(start,start+25):
            x,y,z=P[i]
            P[i]=(x*.89,y,.55+.32*(z-.35) if role!='spy' else .16+.55*(z-.35))
    ring('hips',boot,[(.55,.249*q,.166*q,0,0),(.734,.29*q,.227*q,0,0),(.907,.26*q,.219*q,0,0)],12)
    y=-.142 if thief else -.054
    for s in (-1,1):
        path('chest',trim if thief else linen,[(s*.157*q,y-.135,1.306),
            (s*.105*q,y-.264*q,1.167),(0,y-.258*q,1.016)],.045*q,6)
        for z in (1.036,1.146):
            rod('chest',gold,(s*.175*q,y-.18*q,z),(s*.175*q,y-.255*q,z),.028*q,n=7)
        path('chest',trim if not thief else strap,[(s*.238*q,y-.112,1.287),
             (s*.177*q,y-.213*q,1.174),(s*.111*q,-.253*q, .951)],.033*q)
        if thief:
            rod('hips',trim,(s*.041,-.184,.901),(s*.145,-.255,.574),.052,.028,5)
        else:
            rod('hips',hide,(s*.025,-.229,.887),(s*.094,-.25,.723),.039,.026,5)
    ring('hips',hide,[(z,w*q,d*q,0,0) for z,w,d in [(.856,.342,.272),(.958,.315,.251)]],16)
    if not thief:
        path('chest',rope,[(-.245,-.228,.966),(-.027,-.333,1.059),(.191,-.304,1.159)],.019)
    for z in (.868,.942):rod('hips',gold,(-.05,-.28*q,z),(.05,-.28*q,z),.009)
    for s in (-1,1):
        rod('hips',gold,(s*.05,-.28*q,.865),(s*.05,-.28*q,.945),.009)
        side='.L' if s>0 else '.R'

        x=s*(.265 if thief else .254)
        a=s*.14
        h='thigh'+side
        l='shin'+side
        foot='foot'+side

        ring([l,l,h,h,h],boot,[(.228,.082*q,.083,-.124 if thief else -.075,x),(.358,.146*q,.13,-.133 if thief else -.071,x),
            (.472,.174*q if thief else .146,.148,-.208 if thief else -.028,x+s*(.066 if thief else .029)),(.596,.166*q if thief else .14,.174,-.139 if thief else 0,(x+a)/2+s*.029),(.831,.152*q,.146,0,a)])
        ring(l,hide,[(z,w*q,w*.95,-.026-(z-.074)*(.39 if thief else .09),x) for z,w in [(.074,.085),(.148,.106),(.202,.086),(.226,.141),(.268,.132 if thief else .14),(.316,.119)]],8)
        rod(l,strap,(x,-.053,.145),(x,-.058,.187),.108*q,.115*q,8)
        ring(foot,hide,[(0,.127*q,.201*q,-.07,x+s*.026),(.047,.134*q,.21*q,-.071,x+s*.024),
            (.124,.114*q,.196*q,-.07,x+s*.027),(.17,.08,.09,0,x)],9)
        for i in range(len(P)-40,len(P)):
            px,py,pz=P[i]
            P[i]=(px-s*.43*py,py+(s*.43)*(px-x),pz)
        shoulder=(s*.328*q,y,1.209)
        elbow=(s*(.351 if thief else .49),-.126,1.008)
        wrist=(s*.372,-.25,.807)
        arm='arm'+side
        fore='forearm'+side
        hand='hand'+side

        e=Vector(elbow)
        v=e-Vector(shoulder)
        ring(arm,cloth,[(v.length*t,r*q,r*q,0,0) for t,r in
             [(-.39,.106),(-.133,.179),(.37,.184),(.54,.16),(.72,.18),(1,.137)]],10,
             axis=(Vector(shoulder),Vector((0,0,1)).rotation_difference(v)))
        v=Vector(wrist)-e
        rod(fore,skin,e,e+v*1.15,.114*q,.061*q,9)
        rod(fore,hide,e-v*.078,e+v*.25,.161*q,.143*q,9)
        rod(arm,trim if not thief else boot,e-v*.26,e-v*.121,.161*q,.182*q,9)
        p=Vector((s*.36,-.277,.771))
        if thief and s>0 and not batch:
            oval(hand,gold,*p,.073,.054,.072)
            for j in range(5):
                t=(j-2)*.031
                a=p+Vector((t,-.019,-.03))
                c=p+Vector((t*1.73+.022,-.055,-.076+.013*abs(j-2)))
                rod(hand,gold,a,c,.018,.014,5)
                rod(hand,gold,c,c+Vector((t*.42,-.007,-.061+.007*abs(j-2))),.014,.008,5)
            continue
        q_hand=.91 if thief else 1
        m=hide if batch and role!='runner' else gold if thief else skin
        oval(hand,m,*p,.098*q_hand,.091*q_hand,.104*q_hand)
        for i in range(4):
            c=p+Vector((s*.042*q_hand,-.055*q_hand,(i-1.5)*.037*q_hand))
            rod(hand,m,c,c-Vector((s*.092*q_hand,.016,0)),.024*q_hand,.02*q_hand,5)
        oval(hand,m,p.x-s*.059*q_hand,p.y-.042*q_hand,p.z+.038,.037*q_hand,.041*q_hand,.055*q_hand,5)

def batch_head(start):
    b='head'
    oval(b,hair,0,-.12,1.429,.206,.166,.175,10)
    for s in (-1,1):
        oval(b,skin,s*.17,-.208,1.416,.042,.035,.064,6)
        rod(b,hair,(s*.154,-.274,1.534),(s*.169,-.285,1.39),.053,.018)
    if role=='runner':
        for j in range(5):
            x=.073*(j-2)
            rod(b,hair,(x,-.33,1.58),(x-.045,-.376+.06*abs(j-2),1.504+.022*sin(j*3)),.055,.008)
        ring(b,linen,[(1.51,.2,.177,-.195,0),(1.55,.229,.215,-.19,0),
             (1.638,.184,.177,-.15,.029),(1.737,.102,.106,-.112,.116),
             (1.799,.046,.067,-.087,.223),(1.743,.006,.009,-.077,.339)],14)
        ring(b,trim,[(1.513,.21,.196,-.197,0),(1.547,.233,.22,-.19,0)],14)
        oval(b,gold,.197,-.286,1.538,.038,.021,.04)
    elif role=='tinker':
        for j in range(5):
            x=.066*(j-2)
            rod(b,hair,(x,-.19,1.559),(x*1.38-.05,-.035,1.71-.023*abs(j-2)),.092,.012)
        ring(b,strap,[(1.503,.209,.19,-.2,0),(1.589,.212,.201,-.19,0)],14)
        for s in (-1,1):
            x=s*.093
            for m,y,r in [(hide,-.379,.098),(gold,-.41,.089),(boot,-.421,.069)]:
                rod(b,m,(x,y+.045,1.575),(x,y,1.575),r,n=10)
            oval(b,linen,x-.02,-.425,1.601,.023,.009,.013,5)
            rod(b,hair,(s*.018,-.392,1.411),(s*.137,-.37,1.376),.031,.044)
            rod(b,hair,(s*.137,-.37,1.376),(s*.208,-.343,1.449),.044,.005)
        rod(b,hair,(0,-.317,1.294),(0,-.299,1.152),.111,.022,9)
    elif role=='spy':
        # Open cowl, swept crown and folded scarf.
        ring(b,cloth,[(1.18,.301,.32,-.118,0),(1.37,.244,.279,-.123,0),
             (1.54,.221,.312,-.118,0),(1.643,.16,.258,-.084,0),
             (1.76,.064,.118,-.029,0),(1.826,.003,.01,.072,0)],20)
        for i in range(len(P)-126,len(P)):
            x,y,z=P[i]
            j=(i-(len(P)-126))%21
            if i<len(P)-84 and abs(j-10)<5:y+=.163*(1-abs(j-10)/5)
            if i>=len(P)-84 and i<len(P)-63 and abs(j-10)<=4:
                z+=.04-.048*abs(j-10)
                y-=.021
            P[i]=(x,y,z)
        path(b,trim,P[-78:-69],.014)
        ring(b,boot,[(1.195,.154,.167,-.205,0),(1.324,.199,.229,-.21,0),
                     (1.428,.188,.214,-.207,0,.009)],14)
    else:
        ring(b,iron,[(1.49,.223,.208,-.195,0),(1.599,.204,.192,-.178,0),
            (1.681,.144,.145,-.165,0),(1.713,.059,.069,-.158,0)],16)
        ring(b,cloth,[(1.492,.269,.254,-.192,0),(1.521,.267,.249,-.192,0),
                      (1.552,.216,.21,-.19,0)],16)
        for s in (-1,1):
            rod(b,iron,(s*.192,-.248,1.52),(s*.16,-.287,1.301),.064,.039)
            rod(b,hair,(0,-.385,1.392),(s*.143,-.353,1.327),.028,.008)
        oval(b,gold,0,-.437,1.54,.035,.026,.05)
        ring(b,trim,[(1.67,.031,.058,-.16,0),(1.774,.065,.125,-.092,0),
            (1.822,.079,.143,.034,0),(1.844,.038,.113,.113,0)],10)
        rod(b,trim,(0,.108,1.79),(0,.329,1.62),.097,.014)
    angle,depth={'runner':(.31,.34),'tinker':(.27,.36),'spy':(.22,.21),'watch':(.17,.184)}[role]
    for i in range(start,len(P)):
        x,y,z=P[i]
        y+=.21
        z-=1.42
        P[i]=(x*1.08,y*cos(angle)+z*sin(angle)-depth,z*cos(angle)-y*sin(angle))
    dz=heights[role]-max(z for x,y,z in P[start:])
    for i in range(start,len(P)):
        x,y,z=P[i]
        P[i]=(x,y,z+dz)

def batch_gear():
    global lamp
    r,l,c='hand.R','hand.L','chest'
    # Tailor stance and shoulder pitch around the shared bind pose.
    for i,b in enumerate(B):
        x,y,z=P[i]
        if b.startswith(('shin','foot','thigh')):
            x*=.71 if role in ('spy','runner') else .88
            if role=='spy':y*=.36
        if b==c and role=='tinker':y-=.136*max(0,z-.94)*3
        if b==c and role=='spy':y+=.087
        if role in ('runner','spy') and b.startswith(('foot','shin')):
            x+=(x-math.copysign(.19,x))*.42
        if role=='runner' and b.startswith(('shin','foot','thigh')):
            x*=1.19
            z*=.92
        if role=='tinker' and b=='hips' and z<.9:y=max(y,-.27)
        P[i]=(x,y,z)
    ring(c,trim,[(1.149,.214,.196,-.105,0),(1.278,.258,.225,-.111,0),
                  (1.393,.139,.129,-.139,0)],12)
    if role=='runner':
        path(c,hide,[(-.21,-.265,1.227),(-.036,-.362,1.053),(.228,-.18,.898),
                     (.248,.107,.88),(-.146,.075,1.224),(-.21,-.265,1.227)],.039)
        ring('hips',hide,[(.623,.146,.091,.129,.242),(.671,.194,.137,.129,.242),
             (.874,.189,.131,.129,.242),(.942,.135,.082,.129,.242)],8)
        rod('hips',strap,(.24,.259,.716),(.24,.259,.924),.041)
        oval('hips',gold,.24,.296,.748,.031,.014,.03)
        rod(r,linen,(-.304,-.28,.617),(-.484,-.32,1.065),.061,.073,10)
        rod(r,trim,(-.39,-.298,.856),(-.419,-.304,.928),.071)
        oval(r,lip,-.41,-.375,.901,.043,.021,.042)
    elif role=='tinker':
        ring(['hips','hips','spine',c,c],linen,[(.424,.297,.06,-.318,0),
            (.543,.313,.068,-.314,0),(.915,.231,.061,-.272,0),
            (1.113,.191,.069,-.401,0),(1.208,.155,.044,-.406,0)],10)
        ring('hips',hide,[(.85,.344,.259,0,0),(.921,.321,.251,0,0)],12)
        ring('hips',hide,[(.609,.143,.037,-.389,0),(.757,.159,.035,-.382,0)],8)
        for s in (-1,1):
            oval('hips',gold,s*.112,-.408,.733,.014,.012,.014,5)
        ring(c,wood,[(.8,.261,.147,.243,0),(1.256,.278,.156,.243,0)],8)
        for z in (.853,1.198):ring(c,hide,[(z,.29,.169,.243,0),(z+.061,.29,.169,.243,0)],8)
        for j in range(-1,2):
            x=j*.214
            z=1.493-.082*j
            rod(c,gold,(x*.71,.256,1.17),(x,.256,z),.037)
            if j==-1:
                rod(c,iron,(x,.256,z-.041),(x-.028,.256,z+.119),.053,.015)
            elif j==1:
                for s in (-1,1):
                    rod(c,gold,(x,.256,z),(x+s*.066,.256,z+.112),.039,.014)
            else:
                rod(c,iron,(x-.113,.256,z),(x+.113,.256,z),.063)
        rod(r,gold,(-.319,-.3,.604),(-.46,-.3,1.099),.042)
        for s in (-1,1):
            path(r,iron,[(-.46,-.3,1.074),(-.476+s*.092,-.3,1.167),(-.507+s*.087,-.3,1.268)],.045,6)
    elif role=='spy':
        ring(['hips','hips','hips',c,c,c],cloth,[(.058,.458,.242,.208,0),
            (.197,.436,.231,.201,0),(.833,.316,.17,.154,0),
            (1.166,.359,.173,.054,0),(1.311,.346,.201,-.035,0),(1.421,.15,.152,-.1,0)],20)
        ring('hips',linen,[(.064,.462,.248,.208,0),(.093,.463,.249,.208,0)],20)
        # Layered shoulder mantle with a narrow pale facing.
        for m,offset in ((linen,-.021),(cloth,0)):
            ring(c,m,[(1.127+offset,.372,.247,-.025,0,.05),
                      (1.216+offset,.347,.242,-.046,0,.036),
                      (1.344+offset,.228,.223,-.083,0)],16,False)
        oval(c,gold,0,-.314,1.126,.041,.019,.046)
        rod(l,linen,(.329,-.28,.59),(.412,-.28,.986),.039)
        rod(l,strap,(.373,-.28,.837),(.387,-.28,.882),.043)
        rod(r,strap,(-.326,-.28,.648),(-.393,-.28,.894),.031)
        rod(r,gold,(-.482,-.28,.885),(-.309,-.28,.925),.021)
        rod(r,iron,(-.399,-.28,.9),(-.556,-.28,1.229),.055,.002,4)
    else:
        rod(r,wood,(-.32,-.277,.05),(-.419,-.277,1.694),.026)
        rod(r,gold,(-.413,-.277,1.58),(-.42,-.277,1.687),.044)
        rod(r,iron,(-.42,-.277,1.668),(-.424,-.277,1.737),.035,.085,5)
        rod(r,cloth,(-.424,-.277,1.737),(-.438,-.277,1.952),.085,.002,5)
        lamp=len(P)
        rod(l,iron,(.36,-.277,.767),(.36,-.277,.594),.021)
        rod(l,glass,(.36,-.277,.383),(.36,-.277,.601),.103,n=8)
        for z in (.369,.591):rod(l,iron,(.36,-.277,z),(.36,-.277,z+.042),.132,.114,8)
        for j in range(4):
            x=.36+.108*sin(j*pi/2+.785)
            y=-.277+.108*cos(j*pi/2+.785)
            rod(l,strap,(x,y,.397),(x,y,.611),.012,n=5)

def gear():
    global lamp
    b='hand_r'
    if thief:
        path(b,iron,[(-.288,-.311,.527),(-.481,-.332,1.209),(-.535,-.339,1.249),(-.606,-.342,1.206),(-.613,-.353,1.138)],.024,6)
        b='back'
        ring(b,wood,[(.78,.142,.112,.289,0),(.91,.364,.291,.322,0),
            (1.139,.416,.32,.319,.051),(1.35,.329,.275,.24,.061),
            (1.496,.114,.11,.155,.082),(1.569,.169,.163,.162,.064)],20)
        rod(b,rope,(.082,.155,1.463),(.082,.155,1.506),.154,.128,10)
        for s in (-1,1):
            path(b,rope,[(0,.21,1.46),(s*.183,-.105,1.314),(s*.254,-.264,1.136),(s*.203,.093,.951)],.027)
        for s in (-1,1):
            path(b,rope,[(.084,.151,1.485),(.081+s*.134,.162,1.563),(.08+s*.204,.19,1.542),(.079,.151,1.48)],.034)
        return
    ring('chest',cloth,[(1.063,.102,.054,.174,0),(1.167,.264,.091,.121,0),
                        (1.236,.295,.091,.091,0),(1.331,.205,.087,.01,0)],16)
    path('chest',rope,[(-.277,-.218,1.23),(-.293,-.062,1.341),(-.226,.163,1.227),
                       (-.151,.214,1.112),(.128,.194,.961)],.023)
    v=Vector((-.266,-.164,.763))
    ring(b,wood,[(v.length*t,r,r,0,0) for t,r in [(-.22,.052),(.22,.035),(.82,.102),(.94,.085),(1,.055)]],10,
        axis=(Vector((-.36,-.277,.771)),Vector((0,0,1)).rotation_difference(v)))
    path('chest',rope,[(-.304,.02,1.305),(-.274,-.228,1.248),(-.21,-.279,.923)],.028)
    b='belt'
    for s in (1,):
        for i in range(6):
            pts=[]
            for j in range(5):
                u=(i+s*j)%6
                if u>3:u=6-u
                pts.append((-.235+(u-1.5)*(.043+.012*j),-.324-.046*sin(j*pi/4),.903-.105*j))
            for a,c in zip(pts,pts[1:]):
                ring(b,rope,[(0,.014,.014,0,0),(.14,.014,.014,0,0)],4,False,
                     axis=(Vector(a),Vector((0,0,1)).rotation_difference(Vector(c)-Vector(a))))
    for i in range(4):
        rod(b,rope,(-.246,-.174,.934),(-.235+(i-1.5)*.043,-.324,.903),.012,n=5)
        x=-.235+(i-1.5)*.091
        rod(b,rope,(x,-.324,.485),(x*.78-.052,-.343,.432),.012,n=5)
    path(b,rope,[(-.376,-.324,.487),(-.31,-.343,.432),(-.19,-.343,.42),(-.1,-.324,.496)],.017)
    # Lantern is a rigid island with a zero-size hidden morph.
    global lamp
    lamp=len(P)
    x,y=.207,-.342
    rod(b,gold,(x,-.13,.916),(x,y,.785),.016)
    rod(b,glass,(x,y,.567),(x,y,.764),.091,n=8)
    for z in (.552,.656,.754):rod(b,gold,(x,y,z),(x,y,z+.019),.104,n=8)
    rod(b,gold,(x,y,.769),(x,y,.813),.11,.041,8)
    for i in range(6):
        a=x+.094*sin(i*pi/3)
        c=y+.094*cos(i*pi/3)
        rod(b,boot,(a,c,.566),(a,c,.756),.009,n=5)
        mid=(a+.036*cos(i*pi/3),c-.036*sin(i*pi/3),.705)
        path(b,gold,[(a,c,.662),mid,(a,c,.752)],.006,4)

def source(role):
    data=(base/'assets/models/units/style_d'/(role+'.glb')).read_bytes()
    n=struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:20+n]),data[28+n:]

def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.samples=4
    sc.cycles.use_denoising=True
    sc.render.film_transparent=True
    sc.view_settings.view_transform='Standard'
    sc.world=bpy.data.worlds.new('Fill')
    sc.world.color=(.39,.31,.29)
    for loc,power,size in [((-3,-4,5),392,3),((2,2,3),379,2),((3,-2,2),110,2)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        o=bpy.context.object
        if loc[1]>0 and role in ('thug','spy','tinker'):
            power*=.21
        o.data.energy=power
        if loc[1]>0:o.data.color=(.62,.9,1) if role in ('spy','watch') else (1,.57,.24)
        o.data.size=size
        o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add()
    sc.camera=bpy.context.object
    sc.camera.data.type='ORTHO'
    return sc

def render(sc,angle,w,h,scale):
    c=sc.camera
    c.data.ortho_scale=scale
    v=Vector((sin(angle),-cos(angle),elevation))
    c.location=Vector((0,-.055,.96 if batch else .835))+v*6
    c.rotation_euler=(-v).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x=w
    sc.render.resolution_y=h
    sc.render.filepath=str(tmp/'ar120_frame.png')
    bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(sc.render.filepath)
    a=np.array(im.pixels[:]).reshape(h,w,4)[::-1]
    bpy.data.images.remove(im)
    return np.clip(a[:,:,:3]*255*a[:,:,3:]+(1-a[:,:,3:])*[42,47,54],0,255).astype('uint8')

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

def pack(role):
    ref,raw=source(role)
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
        if b=='hips' and P[i][2]<.79 and abs(P[i][0])<.6:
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

    # Copy sampler bytes so motion stays identical even for role-specific actions.
    animations=ref['animations']
    for anim in animations:
        for sampler in anim['samplers']:
            for key in ('input','output'):
                a=ref['accessors'][sampler[key]]
                v=ref['bufferViews'][a['bufferView']]
                offset=v['byteOffset']
                sampler[key]=len(access)
                access.append(dict(a,bufferView=view(raw[offset:offset+v['byteLength']])))
    frames=[a['name'] for a in animations]
    once={a['name'] for a in animations if not a['extras']['loop']}
    mat=dict(name=role+'_paint',doubleSided=True,pbrMetallicRoughness=dict(
        baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.86))
    if lamp is not None:
        mat.update(emissiveTexture=dict(index=0,texCoord=1),emissiveFactor=[.23,.76,1] if role=='watch' else [.58,.34,.09])
    doc=dict(asset=dict(version='2.0',generator='Overlord AR-120'),scenes=[dict(nodes=[0,30])],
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
    settings=',\n'.join('"%s": { "settings/loop_mode": %d }'%(n,n not in once) for n in frames)
    sidecar=file.with_suffix('.glb.import')
    if not sidecar.exists():
        sidecar.write_text('[remap]\n\nimporter="scene"\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://'+
            file.relative_to(base).as_posix()+'"\n\n[params]\n\nmeshes/generate_lods=false\nskins/use_named_skins=true\n'
            'animation/import=true\nanimation/fps=30\nanimation/trimming=false\n_subresources={\n"animations": {\n'+
            settings+'\n}\n}\n')

def verify():
    reference=None
    for role in roles:
        ref,raw=source(role)
        frames={a['name']:a['extras']['frames'] for a in ref['animations']}
        once={a['name'] for a in ref['animations'] if not a['extras']['loop']}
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
        assert reference==rest and ref['nodes'][:30]==g['nodes'][:30]
        assert [x['name'] for x in ref['animations']]==[x['name'] for x in g['animations']]
        v=g['bufferViews'][g['images'][0]['bufferView']]
        assert struct.unpack_from('>II',blob,v['byteOffset']+16)==(1024,1024)
        p,=g['meshes'][0]['primitives']
        a=p['attributes']
        tri=len(read(p['indices']))//3
        assert tri<=5000 and read(p['indices']).max()<len(read(a['POSITION']))
        assert read(a['JOINTS_0']).max()<30 and np.allclose(read(a['WEIGHTS_0']).sum(1),1)
        assert np.allclose(np.linalg.norm(read(a['NORMAL']),axis=1),1)
        assert len(g['animations'])==len(frames) and {x['name'] for x in g['animations']}==set(frames)
        def payload(doc,data,index):
            view=doc['bufferViews'][doc['accessors'][index]['bufferView']]
            off=view['byteOffset']
            return data[off:off+view['byteLength']]
        assert payload(ref,raw,ref['skins'][0]['inverseBindMatrices'])==payload(g,blob,skin['inverseBindMatrices'])
        for old,anim in zip(ref['animations'],g['animations'],strict=True):
            assert old['channels']==anim['channels']
            for before,after in zip(old['samplers'],anim['samplers'],strict=True):
                for field in ('input','output'):
                    assert payload(ref,raw,before[field])==payload(g,blob,after[field])
            name=anim['name']
            assert anim['extras']['loop']==(name not in once)
            assert all(ch['target']['node']!=0 for ch in anim['channels'])
            for sampler in anim['samplers']:
                assert np.allclose(read(sampler['input']).ravel(),np.arange(frames[name]+1)/30)
                values=read(sampler['output'])
                assert len(values)==frames[name]+1 and np.isfinite(values).all()
                if name not in once:assert np.array_equal(values[0],values[-1])
        print('verified',role,tri,'tris',len(names),'bones',len(frames),'clips',flush=True)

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


roles=tuple(heights) if batch else ('thug','burglar')
if mode!='verify':
    for role in roles:
        thief=role in ('burglar','runner','spy')
        P,B,UV,F=[],[],[],[]
        lamp=None
        body()
        head()
        if batch:batch_gear()
        else:gear()
        tex=atlas()
        assert abs(max(p[2] for p,b in zip(P,B) if b=="head")-heights.get(role,1.6 if thief else 1.7))<1e-5
        assert abs(min(p[2] for p in P))<1e-6
        print(role,len(F),flush=True)
        pack(role)
verify()
if mode!='verify':
    rows=[]
    small=[]
    for role in roles:
        sc=scene()
        load_asset(out/(role+'.glb'))
        elevation=.09
        angles=[0,.69,pi]
        if mode=='draft':angles=angles[:2]
        rows.append(np.hstack([render(sc,t,384,480,2.24 if batch else 2.04) for t in angles]))
        if mode!='draft':
            elevation=2**-.5
            for j in range(4):
                frame=render(sc,pi/4+j*pi/2,288,288,144*14/720)
                small.append(frame.reshape(144,2,144,2,3).mean((1,3)))
    if small:rows.extend(np.hstack(small[i:i+8]) for i in range(0,len(small),8))
    preview=np.vstack(rows).astype('uint8')
    if mode=='draft' and batch:
        (tmp/'s2_batch2.png').write_bytes(png(preview))
    elif mode=='draft':
        sheet=bpy.data.images.load(str(base/'design/unit-styles/directions/s2-stylised-painted-characters.png'))
        sheet.scale(960,960)
        ref=np.array(sheet.pixels[:]).reshape(960,960,4)[::-1,:640,:3]
        preview=np.hstack([(ref*255).astype('uint8'),preview])
        (tmp/'s2_compare.png').write_bytes(png(preview))
    else:
        (out/('preview_batch2.png' if batch else 'preview.png')).write_bytes(png(preview))

if mode=='qa':
    qa=base/'production/qa/evidence'
    qa.mkdir(parents=True,exist_ok=True)
    context=[]
    for role in roles:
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
    (qa/('ar120-readability-batch2.png' if batch else 'ar120-readability.png')).write_bytes(png(np.vstack([color,grey,np.hstack([small,np.repeat((small@[.2126,.7152,.0722])[:,:,None],3,axis=2)])]).astype('uint8')))
def sample_motion():
    for role in roles:
        frames={a['name']:a['extras']['frames'] for a in source(role)[0]['animations']}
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
                if name in ('walk','strike','downed','sit') and t==(n if name=='downed' else n//4):
                    samples.append(render(sc,.6,192,192,2.75))
        if samples:
            (base/'production/qa/evidence'/('ar120-'+role+'-motion.png')).write_bytes(png(np.hstack(samples)))

        print('verified sampled motion',role,flush=True)

if mode=='qa':sample_motion()
