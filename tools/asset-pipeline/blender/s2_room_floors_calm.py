"""Run with Blender -b -t 8 -P s2_room_floors_calm.py. Only replace embedded RGB albedos."""
import json
import struct
import tempfile
import zlib
from pathlib import Path

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
# Swatch offsets in pixels from PNG top left, followed by warm slate sRGB.
COMMON = [(0, 0, (80, 64, 89)), (512, 512, (76, 59, 82))]
PALETTE = {
    'cartographers_crypt': COMMON,
    'long_table': COMMON,
    'watchers_nook': COMMON,
    'guildmasters_table': [(0, 768, (90, 65, 81)), (512, 768, (84, 60, 77))],
    'bone_bunks': [(0, 256, (84, 66, 84)), (256, 256, (79, 61, 79))],
    'fences_hoard': [(0, 768, (87, 69, 93)), (512, 768, (81, 64, 87))],
}


def strokes(rng, size, base):
    field = np.zeros((size, size))
    for count, width, height, weight in [(22, .32, .18, 1), (48, .21, .09, .65),
                                         (85, .12, .048, .33)]:
        for _ in range(count):
            x, y = rng.integers(size, size=2)
            w, h = size * rng.uniform(.7, 1.2, 2) * [width, height]
            r = int(w + h) + 1
            j, k = np.ogrid[-r:r, -r:r]
            u = k / w
            v = j / h + rng.uniform(-.45, .45) * u + .18 * u**2
            dab = np.clip(1 - u**4 - v**2, 0, 1)**1.45
            field[(y+j) % size, (x+k) % size] += weight * rng.normal() * dab
    tone = np.tanh((field-field.mean()) / field.std() * .8)
    y, x = np.indices(field.shape)
    edge = np.minimum.reduce([x, y, size-1-x, size-1-y]) / size
    shade = 3*(.5-y/size) - 9*np.exp(-edge*45)
    return base + tone[..., None]*[9, 7, 6] + shade[..., None]


def kitchen(doc, blob, rng):
    # The kitchen packs each flagstone separately. Keep a dark bed under
    # the stones and extend each face colour into its UV gutter.
    def array(index, dtype, columns):
        view = doc['bufferViews'][index]
        return np.frombuffer(blob, dtype, view['byteLength']//np.dtype(dtype).itemsize,
                             view.get('byteOffset', 0)).reshape(-1, columns)

    positions = array(0, '<f4', 3)
    uv = array(2, '<f4', 2) * 1024
    triangles = array(3, '<u2', 3)
    tops = triangles[(positions[triangles, 1] == positions[:, 1].max()).all(axis=1)]
    atlas = strokes(rng, 1024, (54, 36, 56))
    bounds = set()
    faces = uv[tops]
    large = faces[np.ptp(faces, axis=1).min(axis=1) > 45]
    for face in large.reshape(-1, 6, 2):
        lo, hi = face.min(0), face.max(0)
        assert np.all((hi-lo > 45) & (hi-lo < 60)), (lo, hi)
        bounds.add((*np.floor(lo).astype(int), *np.ceil(hi).astype(int)))
    assert len(bounds) == 36, len(bounds)
    for x, y, right, bottom in sorted(bounds):
        size = max(right-x, bottom-y) + 6
        tile = strokes(rng, size, np.array([77, 55, 76]) + rng.uniform(-3, 3))
        atlas[y-3:bottom+3, x-3:right+3] = tile[:bottom-y+6, :right-x+6]
    return atlas


def png(rgb):
    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag+data))

    header = struct.pack('>IIBBBBB', 1024, 1024, 8, 2, 0, 0, 0)
    rows = np.zeros((1024, 3073), np.uint8)
    rows[:, 1:] = np.rint(rgb).clip(0, 255).astype(np.uint8).reshape(1024, -1)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', header)
            + chunk(b'IDAT', zlib.compress(rows.tobytes())) + chunk(b'IEND', b''))


def repaint(path, temp):
    room = path.parent.name
    rng = np.random.default_rng(zlib.crc32(room.encode()))
    raw = path.read_bytes()
    n = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20+n])
    if not doc.get('images'):
        print('No atlas:', room)
        return raw
    assert len(doc['images']) == 1
    pbr = doc['materials'][0]['pbrMetallicRoughness']
    assert doc['textures'][pbr['baseColorTexture']['index']]['source'] == 0
    view = doc['bufferViews'][doc['images'][0]['bufferView']]
    blob = raw[28+n:]
    start = view['byteOffset']
    end = start + view['byteLength']
    assert 0 <= len(blob)-end < 4
    assert blob[start+16:start+26] == struct.pack('>IIBB', 1024, 1024, 8, 2)
    if room == 'cellar_kitchen':
        atlas = kitchen(doc, blob, rng)
    else:
        temp.write_bytes(blob[start:end])
        image = bpy.data.images.load(str(temp), check_existing=False)
        pixels = np.empty(1024*1024*4, np.float32)
        image.pixels.foreach_get(pixels)
        bpy.data.images.remove(image)
        atlas = pixels.reshape(1024, 1024, 4)[::-1, :, :3] * 255
        for x, y, base in PALETTE[room]:
            atlas[y:y+256, x:x+256] = strokes(rng, 256, base)
    data = png(atlas)
    blob = blob[:start] + data + bytes(-len(data) % 4)
    view['byteLength'] = len(data)
    doc['buffers'][0]['byteLength'] = len(blob)
    header = json.dumps(doc, separators=(',', ':')).encode()
    header += b' ' * (-len(header) % 4)
    return (struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(blob), len(header), b'JSON')
            + header + struct.pack('<I4s', len(blob), b'BIN\0') + blob)


with tempfile.TemporaryDirectory() as tmp:
    outputs = {p: repaint(p, Path(tmp)/'source.png')
               for p in sorted((ROOT/'assets/models/rooms').glob('*/floor*.glb'))}
for path, data in outputs.items():
    if path.read_bytes() != data:
        path.write_bytes(data)
        print('Repainted', path.parent.name)
