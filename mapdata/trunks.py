"""Fallen trees that hang over the water, high enough to sail under. Invented, but placed where it could be: a narrow channel with
soft banks, away from houses, roads and bridges. Run after build.py and build_nav.py; adds "trunks" to map.json.
Each one: x, z, yaw of travel, half the width of the water, kind (0 an arch, 1 a broken tree that ends in the water on the right)."""
import json, math, os
import numpy as np
from io import BytesIO
from PIL import Image
from place import OUT as G, NAME
F = os.path.join(G, "map.json"); j = json.load(open(F, encoding="utf8")); v = json.load(open(os.path.join(G, "village.json"), encoding="utf8"))
im = lambda n: np.asarray(Image.open(BytesIO(open(os.path.join(G, n), "rb").read())).convert("RGBA")).astype(float)
t, land, nav = im("tiles.bin"), im("cover.bin"), im("nav.bin"); ox, oz = j["min"]; C = 4.0; H, W = t.shape[:2]
def at(p, ch): return (t[min(max(int(round((p[1] - oz) / j["cell"])), 0), H - 1), min(max(int(round((p[0] - ox) / j["cell"])), 0), W - 1), ch])
def dist(x, z):
    u = min(max((x - ox) / j["cell"], 0), W - 1.001); w = min(max((z - oz) / j["cell"], 0), H - 1.001); a, b = int(u), int(w); f, g = u - a, w - b
    return ((t[b, a, 0] * (1 - f) + t[b, a + 1, 0] * f) * (1 - g) + (t[b + 1, a, 0] * (1 - f) + t[b + 1, a + 1, 0] * f) * g - 128) / 8
R = np.array(j["route"]); far = lambda L, p: min((math.hypot(q[0] - p[0], q[1] - p[1]) - q[2] for q in L), default=999)
FIX = [(b[0], b[1], b[3] / 2 + 12) for b in j["bridges"]] + [(h[0], h[1], max(h[3], h[4]) / 2 + 5) for h in j["houses"]] + [(b[0], b[1], max(b[3], b[4]) / 2 + 3) for b in v["blocks"]] + [(r[0], r[1], 20) for r in j["ramps"] + j["park"] + j.get("cuts", [])] + [(l[0], l[1], 20) for l in j["logs"]] + [(m[0], m[1], 1.5) for m in v["trees"]] 
def across(p):
    """The shortest way over the water here: angle of that line, centre and half its length."""
    best = None
    for k in range(24):
        a = k * math.pi / 24; d = (math.cos(a), math.sin(a)); e = []
        for s in (1, -1):
            r = 0.0
            while r < 14 and dist(p[0] + d[0] * s * r, p[1] + d[1] * s * r) < 0: r += 0.25
            e.append(r)
        if best is None or sum(e) < best[0]: best = (sum(e), d, ((e[0] - e[1]) / 2))
    L, d, o = best; return d, (p[0] + d[0] * o, p[1] + d[1] * o), L / 2
mask, cx, cz, room = nav[..., 0], nav[..., 1] / 255, nav[..., 2] / 255, nav[..., 3] / 16
spots = [(tuple(R[i]), True) for i in range(12, len(R) - 12)] + [((ox + (x + cx[z, x]) * C, oz + (z + cz[z, x]) * C), False) for z, x in np.argwhere((mask > 0) & (room > 2.6) & (room < 7))]
x1, z1 = ox + j["size"][0], oz + j["size"][1]; spots = [s for s in spots if ox + 60 < s[0][0] < x1 - 60 and oz + 60 < s[0][1] < z1 - 60]   # the edge of the world
out = []; seed = np.random.default_rng(7); order = seed.permutation(len(spots))
for lap in (True, False):
    for k in order:
        p, on = spots[k]
        if on != lap or far(FIX, p) < 0 or any(math.hypot(q[0] - p[0], q[1] - p[1]) < (105 if lap and q[5] else 78) for q in out): continue
        d, c, half = across(p)
        if not 3.0 < half < (8.6 if lap else 7.2): continue
        near = np.hypot(*(R - c).T).min()
        if not lap and near < 12: continue
        ends = [(c[0] + d[0] * s * (half + 2.5), c[1] + d[1] * s * (half + 2.5)) for s in (1, -1)]
        # Soft, dry ground on both sides: no quay, no path, no garden.
        if any(at(e, 1) < 128 + 8 * 2 or at(e, 3) < 20 or dist(*e) < 0.4 or land[int((e[1] - oz) / j["cell"] + .5), int((e[0] - ox) / j["cell"] + .5), 1] > 90 for e in ends): continue
        if lap and math.hypot(p[0] - c[0], p[1] - c[1]) > 3.0: continue
        # Straight water before and behind, or you never see it coming.
        w = (-d[1], d[0])
        if any(dist(c[0] + w[0] * s * r, c[1] + w[1] * s * r) > -1.6 for s in (1, -1) for r in (4, 8, 12)): continue
        yaw = math.atan2(-w[0], -w[1]); kind = 0 if lap or half < 4.2 else int(seed.random() < 0.5)
        if kind and seed.random() < 0.5: yaw += math.pi
        out.append([round(float(c[0]), 1), round(float(c[1]), 1), round(yaw, 3), round(half, 1), kind, lap])
j["trunks"] = [q[:5] for q in out]; json.dump(j, open(F, "w"), separators=(",", ":"))
print(NAME, "stammen: %d op het rondje, %d in de slootjes, %d gebroken" % (sum(q[5] for q in out), sum(not q[5] for q in out), sum(q[4] for q in out)))
