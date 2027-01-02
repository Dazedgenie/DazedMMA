"""Draws the body's thighs in under his shorts (D625, docs/13 "Recorded motion"), so they don't push through the cloth
when he bends. The skin above the shorts' hem is moved in toward the middle of the leg, from nothing at the hem to TUCK
of the way HEM_TO higher up; what shows below the hem stays as it was. It changes game/bodies/tripo_fighter.glb in place
and marks it, so running it twice does nothing. Only needed again if the body file changes:
  python3 tools/tuck_thighs.py
Needs numpy and Pillow. The heights are this body's (the file's body is 1.0 tall).
"""
import json, struct, sys
import numpy as np
from PIL import Image
import body_regions as body

HEM = 0.392
HEM_TO = 0.02
TOP = 0.5
TUCK = 0.3

mesh, names = body.load(body.GLB)
data = bytearray(open(body.GLB, 'rb').read())
length = struct.unpack('<I', data[12:16])[0]
doc = json.loads(bytes(data[20:20 + length]))
if doc['asset'].get('extras', {}).get('thighs_tucked'):
    sys.exit('Already tucked.')
image = np.asarray(Image.open(body.TEX).convert('RGB')) / 255.0
tris, pos = mesh['tris'], mesh['pos']
uv = mesh['uv'][tris].mean(1) % 1.0
colour = image[(uv[:, 1] * image.shape[0]).astype(int), (uv[:, 0] * image.shape[1]).astype(int)]
value = colour.max(1)
cloth = (value - colour.min(1)) / np.maximum(value, 1e-3) < 0.25
legs = np.array(['UpLeg' in n for n in names])
on_leg = (legs[mesh['joints']] * mesh['weights']).sum(1) > 0.5
skin = np.zeros(len(pos), bool)
skin[tris[~cloth]] = True
skin[tris[cloth]] = False
moved = skin & on_leg & (pos[:, 1] > HEM) & (pos[:, 1] < TOP)
out = pos.copy()
for side in (-1.0, 1.0):
    mine = on_leg & skin & (np.sign(pos[:, 2]) == side)
    ring = mine & (np.abs(pos[:, 1] - HEM) < 0.03)
    middle = (pos[ring].min(0) + pos[ring].max(0)) / 2.0
    for k in np.flatnonzero(moved & mine):
        share = TUCK * np.clip((pos[k, 1] - HEM) / HEM_TO, 0.0, 1.0)
        out[k, 0] += (middle[0] - pos[k, 0]) * share
        out[k, 2] += (middle[2] - pos[k, 2]) * share
a = doc['accessors'][doc['meshes'][0]['primitives'][0]['attributes']['POSITION']]
view = doc['bufferViews'][a['bufferView']]
start = 20 + length + 8 + view.get('byteOffset', 0) + a.get('byteOffset', 0)
stride = view.get('byteStride', 12)
for k in np.flatnonzero(moved):
    data[start + k * stride:start + k * stride + 12] = struct.pack('<3f', *out[k])
doc['asset'].setdefault('extras', {})['thighs_tucked'] = True
text = json.dumps(doc, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
rest = bytes(data[20 + length:])
new = data[:8] + struct.pack('<I', 20 + len(text) + len(rest)) + struct.pack('<I', len(text)) + data[16:20] + text + rest
open(body.GLB, 'wb').write(new)
print('%d points moved' % moved.sum())
