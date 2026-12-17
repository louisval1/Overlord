"""AR-120. Run with Python 3, NumPy and Pillow. Use --revision for the four revised pairs or --check to rebuild previews only."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, PngImagePlugin

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / 'assets/textures/s2'
ART = ROOT / 'design/art-s2'
N = 1024
y, x = np.indices((N, N), dtype='f') / N
names = 'rock flagstone brick_mortar timber cloth leather metal moss_damp wax'.split()
clip = lambda a: np.clip(a, 0, 1)
sin = lambda a: np.sin(2*np.pi*a)


def noise(w, h=None):
    # Periodic bicubic pigment washes
    h = h or w
    pad = np.pad(rng.normal(size=(h, w)).astype('f'), 2, mode='wrap')
    return np.asarray(Image.fromarray(pad).resize((N, N), Image.Resampling.BICUBIC,
                                                  box=(2, 2, w+2, h+2)))


def strokes(angle):
    # Broken filbert strokes with split tips, wrapped across all four edges.
    field = np.zeros_like(x)
    for length, count, weight in [(117, 1100, 1), (47, 5100, .68), (21, 9200, .36)]:
        im = Image.new('L', (N, N), 128)
        draw = ImageDraw.Draw(im)
        for u, v, a, size, tone in rng.random((count, 5)):
            t = angle+(a-.5)*1.05
            d = length*(.38+size)
            dx, dy = d*np.cos(t), d*np.sin(t)
            for i in (0, -N if u>.5 else N):
                for j in (0, -N if v>.5 else N):
                    p, q = u*N+i, v*N+j
                    if min(p, q, N-p, N-q) < -d:
                        continue
                    def point(s, b):
                        return (p+s*dx-b*dy, q+s*dy+b*dx)
                    draw.polygon([point(s,b) for s,b in [(-.51,0),(-.32,-.09),
                                  (.37,-.06),(.51,.01),(.29,.08),(-.24,.1)]], int(255*tone))
                    draw.line([point(-.39,.06), point(.52,.035)], int(90+160*tone))
        field += weight*(np.asarray(im, dtype='f')-128)/128
    return field


def mix(a, b, t):
    return np.array(a, dtype='f')+(np.array(b, dtype='f')-a)*clip(t)[...,None]


def slope(h):
    return [(np.roll(h,1,i)-np.roll(h,-1,i))*.5 for i in (1,0)]


def gouache(k, b):
    # Blend the extra 128 px back over the start on each axis.
    with Image.open(Path(__file__).with_name('s2_gouache.png')) as im:
        field = np.asarray(im, dtype='f').copy()
    t = np.linspace(0, 1, 128, dtype='f')[:, None]
    t = t*t*(3-2*t)
    for _ in range(2):
        field[:128] = field[N:]*(1-t)+field[:128]*t
        field = field[:N].T
    field = np.roll(np.rot90(field, k+b), (193*k, 341*b), (0,1))
    return (field-field.mean())/field.std()


def paint(k, b):
    wash, mid, fine = noise(5), noise(17), noise(72)
    revised = k in (1,3,6,8)
    brush = gouache(k,b) if revised else strokes({0:-.93,2:-.35,4:1.2,5:-.68,7:-.84}[k])
    pigment = .055*wash+.054*mid+.035*fine+.066*brush
    if revised:
        pigment = .048*wash+.032*mid+.067*brush
    h = None
    u = x+.007*mid+.002*fine+.0007*brush
    v = y+.006*noise(13)+.002*noise(64)
    if k < 3:
        if k == 1:
            u = x+.125+(u-x)*.49
            v = y+.125+(v-y)*.49
        elif k == 2:
            u, v = u+.081, v+.097
        if k == 0:
            # Slanted fracture planes, using the nearest two periodic seeds.
            best = second = 10
            tint = 0
            for i,j,c in rng.random((27,3)):
                dx, dy = (u-i+.5)%1-.5, (v-j+.5)%1-.5
                dist = np.maximum(abs(dx+.52*dy), abs(dy)*.74)+.35*np.hypot(dx,dy)
                tint = np.where(dist<best, c-.5, tint)
                second = np.minimum(second,np.maximum(dist,best))
                best = np.minimum(best,dist)
            edge = (second-best)*.58
            base = .49+.28*tint-.97*best
            lo, hi = [41,32,52], [119,101,132]
        else:
            rows, cols = (2,2) if k==1 else (4, 3-b)
            row = np.floor(v*rows)
            a = (u*cols+(row%rows%2)*.5*(k==2))%1
            f = (v*rows)%1
            dx, dy = np.minimum(a,1-a)/cols, np.minimum(f,1-f)/rows
            edge = np.minimum(np.minimum(dx,dy), (dx+dy-.012)*.71)
            tint = rng.uniform(-1,1,(rows,cols)).astype('f')
            base = .51+.088*tint[row.astype(int)%rows, np.floor(u*cols+(row%rows%2)*.5*(k==2)).astype(int)%cols]
            if k==1:
                lo, hi = [43,34,65], [139,132,177]
                base += .025*noise(8,33)+.035*(1-a-f)
                edge -= .005*clip(mid+.3*brush-.7)
            else:
                lo, hi = [79,53,67], [193,159,159]
                base += .16*(.5-f)
        bevel = [.032,.022,.018][k]
        face = clip((edge-.003)/bevel)
        h = [9,4.6,6][k]*(1-(1-face)**2)+mid*.36+fine*.14+brush*.052
        sx, sy = slope(h)
        light = -sx-sy
        color = mix(lo, hi, base+pigment*(.69 if k==1 else 1)+.57*light)
        grout = mix([94,58,45],[222,158,83],.47+pigment*2) if k==2 else [39,30,48]
        color = mix(grout,color,(edge-.001)/(.007 if k!=1 else .006))
        color = mix(color,[246,194,139] if k!=1 else [210,191,179],
                    clip((light-.17)*.68)*clip(.53+mid*.46+brush*.4))
        if k==1:
            # Broken lavender sheen and warm nicks along the raised lip.
            sheen = noise(4,11)+.38*brush+.22*mid
            color = mix(color,[195,176,211],.15*clip(sheen-.8)*face)
            color = mix(color,[239,189,142],.46*clip(1-abs(edge-.013)*95)*clip(mid+brush*.4-.4))
    elif k==3:
        pos = y*4+.32+.009*mid+.002*fine
        row = np.floor(pos).astype(int)%4
        across = pos%1
        along = (x+np.array([.12,.59,.28,.81],dtype='f')[row]+.17*b+.002*mid)%1
        grain = y+.012*noise(4,8)+.003*noise(9,20)
        knots = 0
        for j in range(3):
            dx = (x-rng.uniform()+.5)%1-.5
            dy = (y-(j+.22)/4+.5)%1-.5
            r = np.hypot(dx*10,dy*25)
            grain -= dy*np.exp(-r*r)*.87
            knots += .49*clip((.57-r)*6)+.23*clip(1-abs(r-.77)*9)
        tone = .53+pigment+np.array([-.08,.07,-.03,.04])[row]-knots
        tone += .065*sin(grain*26)+.038*sin(grain*62)+.077*noise(6,98)
        for z,width in ((across,1),(along*4,4)):
            tone += .32*clip(1-abs(z-.063)*18)-.21*clip(1-(width-z)*11)
            tone -= .68*clip(1-np.minimum(z,width-z)*28)
        color = mix([64,26,25],[241,155,73],tone)
        dx,dy = along-.046, (across-.31)*.25
        nail = np.hypot(dx,dy)
        color = mix(color,[56,30,28],(.021-nail)*185)
        color = mix(color,mix([83,55,48],[243,190,117],.31-39*(dx+dy)),(.014-nail)*350)
    elif k==4:
        fold = x+.039*noise(3,3)+.009*noise(7)
        tone = .51+.17*sin(5*fold)+.09*sin(10*fold)+pigment+.019*(sin(x*196)+sin(y*196))
        color = mix([88,18,39],[255,85,48] if not b else [231,69,63],tone)
    elif k==5:
        crease = abs(noise(9)+.15*fine)
        color = mix([66,26,28],[197,104,54] if not b else [159,81,52],
                    .51+pigment*1.35-.14*clip(1-crease*6)+.09*noise(32))
    elif k==6:
        # Broad reflected pools over shallow overlapping hammer impressions.
        relief = np.zeros_like(x)
        for i,j,r in rng.random((420,3)):
            radius = int(19+41*r)
            d = np.arange(-radius,radius+1)
            cap = clip(1-(d[:,None]**2+d**2)/radius**2)
            relief[np.ix_((int(j*N)+d)%N,(int(i*N)+d)%N)] -= radius*.12*cap**2
        sx,sy = slope(relief)
        tone = .59+.067*noise(5)+.052*noise(9)+.78*pigment-.39*(sx+sy)+.025*noise(10,115)
        color = mix([127,53,13],[255,210,77],tone)
        color = mix(color,[255,244,175],(tone-.69)*2.65)
    elif k==7:
        moss = wash+.56*mid+.35*fine+.33*brush
        color = mix([48,44,54],[128,111,109],.38+pigment)
        color = mix(color,mix([63,65,34],[183,177,59],.34+pigment+.15*fine),
                    (moss+.14)*3)
    else:
        # Continuous wax layers. Elongated lobes merge into broad puddles.
        pool = .75*noise(4,3)+.44*noise(10,3)+.18*noise(22,5)
        flow = .64*noise(7,3)+.32*noise(19,4)+.09*noise(36,7)
        tone = .68+.48*pigment+.022*flow
        for field,weight in [(pool,1),(flow,.72)]:
            rim = clip(.5+field*2.2)
            sx,sy = slope(rim*rim*(3-2*rim))
            tone += weight*clip(.56+.33*noise(6,4))*(.042*(rim-.5)-.105*np.exp(-((field+.19)*6)**2)
                            +.085*np.exp(-((field-.12)*7)**2)-1.25*(sx+sy))
        color = mix([189,99,38],[255,226,154],tone*1.28)
        color = mix(color,[255,251,215],(tone-.57)*2.6)
    return color,h

def save(path, rgb, srgb):
    info = PngImagePlugin.PngInfo()
    if srgb:
        info.add(b'sRGB', b'\x00')
    Image.fromarray(rgb.clip(0,255).round().astype('uint8')).save(path,pnginfo=info)


def build():
    global rng
    OUT.mkdir(parents=True, exist_ok=True)
    for k,name in enumerate(names):
        if "--revision" in sys.argv and k not in (1,3,6,8):
            continue
        for b,label in enumerate('ab'):
            rng = np.random.default_rng(1200+k*2+b)
            color,h = paint(k,b)
            if k < 2:
                # Match borders across A/B, including height before normal conversion.
                if not b:
                    border = color,h
                else:
                    t = clip((np.minimum.reduce([x,y,1-x,1-y])-.008)*13)
                    t = t*t*(3-2*t)
                    color = mix(border[0],color,t)
                    h = border[1]+t*(h-border[1])
            save(OUT/f'{name}_{label}_albedo.png',color,True)
            if h is not None:
                sx,sy = slope(h)
                normal = np.stack([sx,-sy,np.ones_like(h)],axis=-1)
                normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
                save(OUT/f'{name}_{label}_normal.png',127.5*(1+normal),False)


def preview():
    sheet = Image.new('RGB',(6*214,3*240),'#241d2a')
    draw = ImageDraw.Draw(sheet)
    maps = {}
    expected = set()
    for k,name in enumerate(names):
        for b,label in enumerate('ab'):
            for kind in (['normal','albedo'] if k<3 else ['albedo']):
                path = OUT/f'{name}_{label}_{kind}.png'
                expected.add(path)
                im = Image.open(path)
                assert im.size==(N,N) and im.mode=='RGB'
                a = np.asarray(im,dtype='f')
                if kind=='normal':
                    assert abs(np.linalg.norm(a/127.5-1,axis=-1)-1).max()<.008
                else:
                    assert im.info['srgb']==0
                if k<2 and b:
                    other = np.asarray(Image.open(OUT/f'{name}_a_{kind}.png'))
                    assert np.array_equal(a[[0,-1]],other[[0,-1]])
                    assert np.array_equal(a[:,[0,-1]],other[:,[0,-1]])
                for axis in (0,1):
                    seam = abs(a.take(0,axis)-a.take(-1,axis)).mean()
                    assert seam < 3*abs(np.diff(a,axis=axis)).mean()+1,(path,seam)
            maps[k,b] = im
            i,j = (2*(k%3)+b)*214,k//3*240
            tile = im.resize((70,70),Image.Resampling.LANCZOS)
            for r in range(3):
                for c in range(3):
                    sheet.paste(tile,(i+r*70,j+c*70))
            draw.text((i+5,j+215),name+' '+label,fill='#ffda92')
    assert set(OUT.glob('*.png'))==expected
    sheet.save(ART/'s2-texture-library-preview.png')
    # Orthographic plane at 45 degrees around, 35 down. No light or tint.
    patch = Image.new('RGB',(960,960))
    luminance = {}
    for k in range(3):
        luminance[k] = [np.asarray(maps[k,b].convert('L')).mean() for b in range(2)]
        assert abs(np.diff(luminance[k])[0])<5
    print('Mean sRGB luma',luminance)
    assert min(luminance[1])>max(luminance[0])+20
    assert min(luminance[2])>max(luminance[1])
    for j in range(10):
        for i in range(10):
            floor = (2<=i<8 and 2<=j<8) or i==4 or j==6
            patch.paste(maps[int(floor),(i*7+j*3+i*j)%5%2].resize((96,96)),(96*i,96*j))
    s = np.sin(np.deg2rad(35))
    patch.transform((1360,780),Image.Transform.AFFINE,
                    (.707,.707/s,-482,-.707,.707/s,480),
                    Image.Resampling.BICUBIC,fillcolor='#211a28').resize((1020,585)).save(
                        ART/'s2-texture-zoom.png')


if __name__=='__main__':
    if '--check' not in sys.argv:
        build()
    preview()

