# Run after s2_floors.py, from the repo root: repaints floor tile albedos with soft broad strokes.
from pathlib import Path
import sys
root=Path.cwd()
script=(root/'tools/asset-pipeline/blender/s2_floors.py').read_text()
script=script.replace('Path(__file__).resolve().parents[3]','root').replace('"floors","zones","hallway"','"floors","zones"').replace('"floors", "zones", "hallway"','"floors", "zones"')
exec(script.split('# Proof the shipped')[0])
cache={}
def paint(old,key):
    if old in cache:return cache[old]
    i=old.index(b'IDAT')
    raw=zlib.decompress(old[i+4:])
    a=np.frombuffer(raw,np.uint8).reshape(1024,1025)
    assert not a[:,0].any()
    grey=(a[:,1:]/255.)**2.2
    rng=np.random.default_rng(zlib.crc32(key.encode()))
    field=np.zeros_like(grey)
    for count,w,h,weight in [(130,142,77,1),(360,86,34,.55),(650,53,19,.27)]:
        for _ in range(count):
            x,y=rng.integers(1024,size=2)
            angle=rng.normal(0,.13 if key=='timber_a' else .49)
            c,s=np.cos(angle),np.sin(angle)
            u,v=rng.uniform(.65,1.3,2)*[w,h]
            r=int(u+v)
            j,k=np.ogrid[-r:r,-r:r]
            l=(c*k+s*j)/u
            m=(-s*k+c*j)/v+.16*l*l
            dab=np.clip(1-l**4-m*m,0,1)**1.65
            field[(y+j)%1024,(x+k)%1024]+=weight*rng.normal()*dab
    field=np.tanh(field/field.std()*.72)
    value=grey.mean()+(field-field.mean())*.067
    new=grey_png(value[::-1])
    print(key,grey.mean(),grey.std(),value.std(),flush=True)
    cache[old]=new
    return new
out={}
for p in paths:
    if not p.stem.startswith('floor_tile'):continue
    doc,b=unpack(subprocess.check_output(['git','show','HEAD:'+p.relative_to(root).as_posix()]))
    view=doc['bufferViews'][-1]
    assert doc['images'][0]['bufferView']==len(doc['bufferViews'])-1
    n=view['byteOffset']
    assert 0<=len(b)-8-n-view['byteLength']<4
    png=paint(b[8+n:8+n+view['byteLength']],surface(p)[0])
    blob=b[8:8+n]+png+bytes(-len(png)%4)
    view['byteLength']=len(png)
    doc['buffers'][0]['byteLength']=len(blob)
    raw=json.dumps(doc,separators=(',',':')).encode()
    raw+=b' '*(-len(raw)%4)
    out[p]=struct.pack('<4sIII4s',b'glTF',2,28+len(raw)+len(blob),len(raw),b'JSON')+raw+struct.pack('<I4s',len(blob),b'BIN\0')+blob
assert len(out)==32
for p,data in out.items():
    p.write_bytes(data)
    assert p.read_bytes()==data
exec(script[script.index('# Proof the shipped'):])
