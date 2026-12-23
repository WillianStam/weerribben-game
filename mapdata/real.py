"""Things that really stand there, straight from the open map: street names, small windmills in the meadows, mooring posts, buoys,
playgrounds and the bell frame of Giethoorn. Names of private houses stay out. Run after trunks.py; adds "real" to map.json.
Each one: kind, x, z, yaw, text."""
import json, math, os
import numpy as np
from io import BytesIO
from PIL import Image
from place import NAME, OX, OY, OUT as G, RAW
F = os.path.join(G, "map.json"); j = json.load(open(F, encoding="utf8")); v = json.load(open(os.path.join(G, "village.json"), encoding="utf8"))
t = np.asarray(Image.open(BytesIO(open(os.path.join(G, "tiles.bin"), "rb").read())).convert("RGBA")).astype(float); H, W = t.shape[:2]; ox, oz = j["min"]
def dist(x, z):
    u = min(max((x - ox) / j["cell"], 0), W - 1.001); w = min(max((z - oz) / j["cell"], 0), H - 1.001); a, b = int(u), int(w); f, g = u - a, w - b
    return ((t[b, a, 0] * (1 - f) + t[b, a + 1, 0] * f) * (1 - g) + (t[b + 1, a, 0] * (1 - f) + t[b + 1, a + 1, 0] * f) * g - 128) / 8
load = lambda n: [f for f in json.load(open(os.path.join(RAW, n + ".json"), encoding="utf8")) if not f["properties"].get("eind_registratie") and f["geometry"]["type"] == "Point"]
loc = lambda f: (f["geometry"]["coordinates"][0] - OX, OY - f["geometry"]["coordinates"][1])
inside = lambda p, m=30: ox + m < p[0] < ox + 2400 - m and oz + m < p[1] < oz + 1600 - m
R = np.array(j["route"]); near = lambda p: int(np.argmin(np.hypot(R[:, 0] - p[0], R[:, 1] - p[1])))
def lap(p): i = near(p); return math.hypot(R[i][0] - p[0], R[i][1] - p[1])
FIX = [(h[0], h[1], h[2], h[3] / 2 + 0.9, h[4] / 2 + 0.9) for h in j["houses"]] + [(b[0], b[1], b[2], b[3] / 2 + 0.5, b[4] / 2 + 0.5) for b in v["blocks"]] + [(b[0], b[1], b[2], b[3] / 2 + 1.0, b[4] / 2 + 1.0) for b in j["bridges"]]
def free(p):
    for x, z, a, w, l in FIX:
        dx, dz = p[0] - x, p[1] - z
        if abs(dx * math.sin(a) + dz * math.cos(a)) < l and abs(dx * math.cos(a) - dz * math.sin(a)) < w: return False
    return all(math.hypot(p[0] - q[0], p[1] - q[1]) > 1.2 for q in v["trees"])
out = []
# Street names: on the bank where you pass them, square to the way you sail, every 160 m at most.
names = [(f["properties"]["openbareruimtenaam"], loc(f)) for f in load("bgt_openbareruimtelabel")]
had = {}
for n, p in sorted(((n, p) for n, p in names if inside(p) and lap(p) < 70), key=lambda q: lap(q[1])):
    i = near(p); best = None
    for k in range(-6, 7):
        r = R[(i + k) % len(R)]; q = R[(i + k + 1) % len(R)]; d = (q - r) / max(np.hypot(*(q - r)), .01)
        s = 1 if (p[0] - r[0]) * -d[1] + (p[1] - r[1]) * d[0] > 0 else -1; o = 2.0
        while o < 40 and dist(r[0] - d[1] * s * o, r[1] + d[0] * s * o) < 1.1: o += .4
        c = (float(r[0] - d[1] * s * o), float(r[1] + d[0] * s * o))
        if o < 40 and dist(*c) < 2.6 and free(c) and (best is None or o + abs(k) < best[0]): best = (o + abs(k), c, math.atan2(-d[0], -d[1]))
    if best and all(math.hypot(best[1][0] - q[0], best[1][1] - q[1]) > 160 for q in had.get(n, [])) and all(math.hypot(best[1][0] - o[1], best[1][1] - o[2]) > 14 for o in out):
        had.setdefault(n, []).append(best[1]); out.append(["straat", round(best[1][0], 1), round(best[1][1], 1), round(best[2], 2), n])
KIND = {"windmolentje": "molentje", "klokkenstoel": "klok"}
for f in load("inrichtingselement_punt"):
    k = KIND.get(f["properties"]["typeinrichtingselement"]); p = loc(f)
    if k and inside(p, 5): out.append([k, round(p[0], 1), round(p[1], 1), round((p[0] * 7.3 + p[1]) % 6.28, 2), ""])
for f in load("bgt_waterinrichtingselement_punt"):
    k = f["properties"].get("plus_type"); p = loc(f)
    if inside(p, 5) and dist(*p) < 0.5: out.append(["paal", round(p[0], 1), round(p[1], 1), 0, ""])
for f in load("bgt_straatmeubilair"):
    p = loc(f)
    if f["properties"].get("plus_type") == "speelvoorziening" and inside(p, 5): out.append(["speel", round(p[0], 1), round(p[1], 1), 0.6, ""])
j["real"] = out; json.dump(j, open(F, "w", encoding="utf8"), separators=(",", ":"), ensure_ascii=False)
import collections; print(NAME, collections.Counter(o[0] for o in out), sorted(set(o[4] for o in out if o[4])))
for k in ("molentje", "klok", "speel", "ton", "paal"): print(k, sorted(round(lap(o[1:3])) for o in out if o[0] == k)[:30])
