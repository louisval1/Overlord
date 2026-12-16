"""Run with blender -b --factory-startup -P zone_floors.py."""
import sys
from pathlib import Path
from math import pi, cos, sin

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bone_bunks as b

from mathutils import Vector

zones = b.ROOT / "assets/models/zones"
accents = dict(table=b.paper, bunks=b.material("Timber dust","70584A"),
               kitchen=b.material("Char","0D0C10"), cistern=b.teal,
               hoard=b.material("Gold leaf","C29750"), dug=None)
stones = [b.material("Flagstone "+str(i),"1A1A1F",shade=k)
          for i,k in enumerate((1.42,1.22,1.55,1.31))]
joint = b.material("Mortar","101015")


def ring(points, z):
    indices = []
    for x,y in points:
        indices.append(len(b.verts))
        b.verts.append(Vector((x,y,z)))
    return indices


def bridge(a,c,mat):
    for i in range(len(a)):
        b.face([a[i-1],a[i],c[i],c[i-1]],mat)


def floor_tile(zone, accent):
    b.OUT = zones / zone
    b.OUT.mkdir(parents=True,exist_ok=True)
    # Continuous border, identical midpoints on all sides. All relief is inset.
    outline = [(-.5,-.5),(0,-.5),(.5,-.5),(.5,0),(.5,.5),(0,.5),(-.5,.5),(-.5,0)]
    base = ring(outline,0)
    b.face(base[::-1],b.black)
    bridge(base,ring(outline,.1),b.black)
    for i in range(4):
        def orient(points,z):
            for _ in range(i):
                points = [(-y,x) for x,y in points]
            return ring(points,z)

        outer = orient([(-.5,-.5),(0,-.5),(0,0),(-.5,0)],.1)
        inset = orient([(-.488,-.49),(-.009,-.486),(-.007,-.008),(-.49,-.006)],.096)
        bridge(outer,inset,joint)
        top = orient([(-.46+i*.006,-.478),(-.021,-.463),(-.016-i*.007,-.019),
                      (-.473,-.022-i*.005)],.1)
        bridge(inset,top,b.black)
        chip = orient([(-.354,-.31),(-.25,-.28),(-.222,-.243),(-.332,-.285)],.1)
        bridge(top,chip,stones[i])
        b.face(chip,accent if accent and i in (0,2) else stones[i])
    return b.export("floor_tile",(0,0,0))


if __name__ == "__main__":
    for zone, accent in accents.items():
        floor_tile(zone, accent)
