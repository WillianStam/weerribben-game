# De rietschoof op het land (game/figures/garden.bin): losse bossen riet tegen elkaar, een touw erom en pluimen erboven.
# Draai met de python van Blender (numpy en zstandard), vanuit de projectmap. Mag vaker: het model wordt vervangen.
import json, numpy as np, zstandard as z
B, J = 'game/figures/garden.bin', 'game/figures/garden.json'
j = json.load(open(J)); raw = z.ZstdDecompressor().decompress(open(B, 'rb').read(), max_output_size=j['size'])
rng = np.random.default_rng(3)
P, N, U, C, I = [], [], [], [], []
norm = lambda v: v / max(np.linalg.norm(v), 1e-6)
REED = 21 / 25.5
def tube(rings, tint, kind, sides=6):
    b = len(P)
    for k, (c, r, y) in enumerate(rings):
        for q in range(sides + 1):
            a = q / sides * 2 * np.pi; o = np.array([np.cos(a), 0, np.sin(a)])
            P.append(np.array(c) + o * r); N.append(o); U.append([q / sides * .9, y]); C.append([*tint, kind])
    for k in range(len(rings) - 1):
        for q in range(sides):
            a = b + k * (sides + 1) + q; e = a + sides + 1
            I.extend([a, a + 1, e, a + 1, e + 1, e])
n = 13
for k in range(n):
    a = k / n * 2 * np.pi + rng.uniform(-.09, .09); d = np.array([np.cos(a), 0, np.sin(a)])
    out, thick = rng.uniform(.68, .82), rng.uniform(.165, .205)
    t = rng.uniform(.80, 1.12); tint = np.clip(np.array([.84, .73, .51]) * t, 0, 1)
    up = np.array([0, 1, 0])
    tube([(d * out - up * .07, thick, 0), (d * (out * .72) + up * .62, thick * .93, .7), (d * .235 + up * 1.40, .085, 1.5), (d * .30 + up * 1.72, .125, 1.8)], tint, REED)
# The rope.
tube([((0, 1.355, 0), .335, 0), ((0, 1.40, 0), .345, .05), ((0, 1.445, 0), .335, .1)], [.42, .33, .20], 1.0, 14)
# Plumes: narrow leaves in a fan, purple-brown with light tips.
for k in range(64):
    a = rng.uniform(0, 2 * np.pi); r = .36 * np.sqrt(rng.uniform(0, 1)); d = np.array([np.cos(a), 0, np.sin(a)])
    p = d * r + np.array([0, 1.62, 0]); tip = d * (r * 1.75 + .05) + np.array([0, rng.uniform(2.02, 2.32), 0]) + rng.normal(0, .03, 3)
    s = norm(np.cross(tip - p, rng.normal(0, 1, 3))); nn = norm(np.cross(s, tip - p) * .4 + d + np.array([0, .7, 0])); b = len(P)
    mid = p + (tip - p) * .55; w = rng.uniform(.022, .038); t = rng.uniform(.8, 1.2)
    for q, c in ((p, [.50, .40, .24]), (mid - s * w, [.56, .48, .41]), (mid + s * w, [.56, .48, .41]), (tip, [.76, .69, .60])):
        P.append(q); N.append(nn); U.append([-3, -3]); C.append([*np.clip(np.array(c) * t, 0, 1), 1.0])
    I.extend([b, b+1, b+2, b+1, b+3, b+2, b, b+2, b+1, b+1, b+2, b+3])
new = np.concatenate([np.asarray(a, '<f4').ravel() for a in (P, N, U, C)]).tobytes() + np.asarray(I, '<u4').tobytes()
out, at = b'', 0
for h in j['meshes']:
    size = h[3]*48 + h[4]*4
    if h[0] == 'stack': out += new; print('hoekpunten', h[3], '->', len(P), 'driehoeken', h[4]//3, '->', len(I)//3); h[3], h[4] = len(P), len(I)
    else: out += raw[at:at+size]
    at += size
j['size'] = len(out); data = z.ZstdCompressor(level=19).compress(out)
open(B, 'wb').write(data); json.dump(j, open(J, 'w')); print('ingepakt', len(data))
