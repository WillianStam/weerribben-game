"""Crooked willows: fallen half over, along the edge of a ditch, to sail up and jump from. From both sides, and there is always room beside them.
Adds "crooked" to map.json: x, z, direction, which side the bank is (-1 or 1). python mapdata/bomen.py belt|giethoorn [how many]"""
import json, math, sys
import numpy as np
from PIL import Image
NAME = sys.argv[1]; MANY = int(sys.argv[2]) if len(sys.argv) > 2 else 16
D = {"belt": "map"}.get(NAME, NAME); F = f"game/{D}/map.json"
j = json.load(open(F, encoding="utf8")); v = json.load(open(f"game/{D}/village.json", encoding="utf8"))
im = np.array(Image.open(f"game/{D}/tiles.bin").convert("RGBA")).astype(float)
W = (im[:, :, 0] - 128) / 8
def wd(x, z):
    a, b = (z + 650) / 2 - .5, (x + 950) / 2 - .5; i, k = int(a), int(b)
    if not (0 <= i < W.shape[0] - 1 and 0 <= k < W.shape[1] - 1): return 9.
    a -= i; b -= k
    return (W[i, k] * (1 - b) + W[i, k + 1] * b) * (1 - a) + (W[i + 1, k] * (1 - b) + W[i + 1, k + 1] * b) * a
things = [(b[0], b[1], max(b[3], b[4]) / 2 + 24) for b in j["bridges"]] + [(r[0], r[1], 45) for r in j["ramps"] + j.get("cuts", [])] + [(l[0], l[1], 45) for l in j["logs"]] + [(l[0], l[1], 34) for l in j.get("trunks", [])] \
    + [(h[0], h[1], max(h[3], h[4]) / 2 + 7) for h in j["houses"]] + [(b[0], b[1], max(b[3], b[4]) / 2 + 6) for b in v["blocks"]]
T = np.array(things); rng = np.random.default_rng(7); found = []
R = np.array(j["route"])
ys, xs = np.where((W < -2.6) & (W > -6.2))
for n in rng.permutation(len(ys)):
    x, z = xs[n] * 2 + 1 - 950., ys[n] * 2 + 1 - 650.
    if not (-900 < x < 1400 and -600 < z < 900): continue
    c = -wd(x, z)
    g = np.array([wd(x + 1, z) - wd(x - 1, z), wd(x, z + 1) - wd(x, z - 1)]) / 2
    if np.hypot(*g) > 0.45: continue                                                 # only on the middle line of a ditch
    best = min(range(24), key=lambda k: sum(max(0, wd(x + math.cos(k * math.pi / 24) * s, z + math.sin(k * math.pi / 24) * s) + c) for s in (-24, -16, -8, 8, 16, 24)))
    d = np.array([math.cos(best * math.pi / 24), math.sin(best * math.pi / 24)]); s = np.array([-d[1], d[0]])
    if any(wd(*(np.array([x, z]) + d * a)) > -2.4 for a in range(-26, 27, 2)): continue # room to come and to land
    side = 1 if rng.random() < .5 else -1
    if im[ys[n], xs[n], 2] < 20 and rng.random() < .6: continue                       # rather where trees are
    p = np.array([x, z]) + s * side * (c - 1.0)
    if any(not -3.2 < wd(*(p + d * a)) < 0.3 for a in (-4, 0, 4)): continue
    if sum(1 for k in np.arange(0, 12, .5) if wd(*(p - s * side * k)) < -.4) * .5 < 3.8: continue
    if (np.hypot(T[:, 0] - p[0], T[:, 1] - p[1]) < T[:, 2]).any() or any(math.hypot(q[0] - p[0], q[1] - p[1]) < 95 for q in found): continue
    near = np.hypot(R[:, 0] - x, R[:, 1] - z).min()
    if near > 14 and sum(1 for q in found if q[5] > 14) >= MANY // 2: continue
    found.append([round(float(p[0]), 1), round(float(p[1]), 1), round(float(d[0]), 3), round(float(d[1]), 3), side, near])
    if len(found) >= MANY: break
j["crooked"] = [q[:5] for q in found]; json.dump(j, open(F, "w"), separators=(",", ":"))
print(NAME, len(found), "kromme bomen,", sum(q[5] <= 14 for q in found), "langs de route", [q[:2] for q in found])
