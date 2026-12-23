"""The campings: chalets and mobile homes, found on the aerial photo (Beeldmateriaal Nederland via PDOK) inside the outline of the campings and holiday
parks of the open map (TOP10NL). Adds "chalets" to village.json: x, z, yaw, width, length, roof colour. Run after village.py; PLACE=beulaker for Blauwe Hand."""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from place import NAME, OX, OY, RAW, OUT
Image.MAX_IMAGE_PIXELS = None
j = json.load(open(os.path.join(OUT, "map.json"), encoding="utf8")); vf = os.path.join(OUT, "village.json"); v = json.load(open(vf, encoding="utf8")); x0, z0 = j["min"]
im = Image.open(os.path.join(RAW, "photo25.jpg")).convert("RGB"); K = im.size[0] / j["size"][0]
def rings(f):
    g = f["geometry"]; return [p[0] for p in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"])]
px = lambda ring: [((a[0] - OX - x0) * K, (OY - a[1] - z0) * K) for a in ring]
parks = [r for n in ("vlak", "multivlak") for f in json.load(open(os.path.join(RAW, f"park_{n}.json"), encoding="utf8")) if any(w in (f["properties"].get("typefunctioneelgebied") or "") for w in ("camping", "caravan", "vakantie", "bungalow")) for r in rings(f)]
mask = Image.new("L", im.size, 0); d = ImageDraw.Draw(mask)
for r in parks: d.polygon(px(r), fill=1)
no = Image.new("L", im.size, 0); d = ImageDraw.Draw(no)
todo = []
for n in ("bgt_wegdeel", "bgt_pand", "bgt_waterdeel"):
    for f in json.load(open(os.path.join(RAW, n + ".json"), encoding="utf8")):
        if f["properties"].get("eind_registratie") or f["properties"].get("termination_date"): continue
        g = f["geometry"]; todo += [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
for p in sorted(todo, key=len, reverse=True):                          # a road round a field: the field stays free
    d.polygon(px(p[0]), fill=1)
    for hole in p[1:]: d.polygon(px(hole), fill=0)
A = np.asarray(im).astype(np.float32); M = np.asarray(mask) > 0; N = nd.binary_dilation(np.asarray(no) > 0, iterations=2)
R, G, B = [nd.gaussian_filter(A[..., k], 1.0) for k in range(3)]; lum = (R + G + B) / 3; green = 2 * G - R - B
out = []
D = (np.asarray(Image.open(os.path.join(OUT, "tiles.bin")).convert("RGBA"))[..., 0].astype(float) - 128) / 8
def add(P, col, deep=0):
    if len(P) < 14 * K * K or len(P) > 125 * K * K: return                # too small, or a car park
    best = None
    for a in np.arange(0, math.pi / 2, math.pi / 60):
        d = np.array([math.cos(a), math.sin(a)]); s = np.array([-d[1], d[0]]); u, w = P @ d, P @ s
        q = [np.percentile(u, 1), np.percentile(u, 99), np.percentile(w, 1), np.percentile(w, 99)]; ar = (q[1] - q[0]) * (q[3] - q[2])
        if best is None or ar < best[0]: best = (ar, d, s, q)
    ar, d, s, q = best; c = d * (q[0] + q[1]) / 2 + s * (q[2] + q[3]) / 2; l, w = (q[1] - q[0]) / K, (q[3] - q[2]) / K
    if w > l: d, l, w = s, w, l
    fill = len(P) / max(ar, 1)
    if (l > 15 or w > 6.6 or fill < .55) and deep < 3:                 # two that touch: cut in half and look again
        m = (P - c) @ d > 0
        for h in (m, ~m): add(P[h], col, deep + 1)
        return
    if not (2.3 < w < 6.8 and 4.6 < l < 15.5) or fill < .62: return
    x, z = c[0] / K + x0, c[1] / K + z0
    if min(x - x0, z - z0, x0 + j["size"][0] - x, z0 + j["size"][1] - z) < 24: return
    if D[min(D.shape[0] - 1, max(0, int((z - z0) / 2))), min(D.shape[1] - 1, max(0, int((x - x0) / 2)))] < .8: return
    for o in out:                                                       # not into its neighbour
        r = np.array([x - o[0], z - o[1]]); 
        if np.hypot(*r) < 12:
            f = np.array([math.sin(o[2]), math.cos(o[2])]); g = np.array([f[1], -f[0]])
            if all(abs(r @ e) < .86 * (abs(d @ e) * l + abs(np.array([-d[1], d[0]]) @ e) * w + (o[4] if e is f else o[3])) / 2 for e in (f, g)): return
    k = np.clip(col, 0, 255).astype(int); out.append([round(float(x), 2), round(float(z), 2), round(math.atan2(d[0], d[1]), 3), round(float(np.clip(w, 2.8, 5.0)), 2), round(float(np.clip(l, 6.0, 12.5)), 2), "%02x%02x%02x" % tuple(k)])
# The light roofs first, then the dark ones around them.
taken = np.zeros(M.shape, bool)
for low in (148, 118, 80):
    roof = nd.binary_opening(M & ~N & ~taken & (green < 9) & (lum > low) & (abs(R - B) < 34), iterations=3); L, _ = nd.label(roof)
    for i, sl in enumerate(nd.find_objects(L)):
        m = L[sl] == i + 1; yy, xx = np.nonzero(m); P = np.stack([xx + sl[1].start, yy + sl[0].start], 1).astype(float); had = len(out); add(P, np.median(A[sl][m], 0))
        for x, z, a, w, l, _ in out[had:]:
            t = Image.new("L", (80, 80)); u, s = np.array([math.sin(a), math.cos(a)]), np.array([math.cos(a), -math.sin(a)]); ImageDraw.Draw(t).polygon([tuple(40 + K * (u * (l / 2 + .5) * i_ + s * (w / 2 + .5) * k_)) for i_, k_ in ((1, 1), (1, -1), (-1, -1), (-1, 1))], fill=1)
            cx, cy = int((x - x0) * K) - 40, int((z - z0) * K) - 40; taken[cy:cy + 80, cx:cx + 80] |= np.asarray(t) > 0
# Short ones have no clear direction: they stand like their nearest long neighbour.
for o in out:
    if o[4] / o[3] < 1.55:
        near = sorted((math.hypot(q[0] - o[0], q[1] - o[1]), q[2]) for q in out if q is not o and q[4] / q[3] > 1.8)
        if near and near[0][0] < 40: o[2] = round(near[0][1], 3)
# No cows, bales or bushes in the living room, and no herd on the camping.
C = np.array([o[:5] for o in out]); inside = lambda x, z: 0 <= (z - z0) * K < M.shape[0] and 0 <= (x - x0) * K < M.shape[1] and M[int((z - z0) * K), int((x - x0) * K)]
hit = lambda x, z, r: len(C) and (np.hypot(C[:, 0] - x, C[:, 1] - z) < C[:, 4] / 2 + r).any()
for k in v["green"]: v["green"][k] = [g for g in v["green"][k] if not hit(g[0], g[1], .3) and not (k[:3] in ("cow", "bal", "sta") and inside(g[0], g[1]))]
v["trees"] = [t for t in v["trees"] if not hit(t[0], t[1], -2.2)]
# A board at the water side of every camping that has a name.
R = np.array(j["route"]); names = {}
for n in ("vlak", "multivlak"):
    for f in json.load(open(os.path.join(RAW, f"park_{n}.json"), encoding="utf8")):
        q = f["properties"]
        if not q.get("naamnl") or not any(w in (q.get("typefunctioneelgebied") or "") for w in ("camping", "caravan", "vakantie", "bungalow")): continue
        P = np.array([(a[0] - OX, OY - a[1]) for r in rings(f) for a in r]); e = np.array([np.hypot(R[:, 0] - p[0], R[:, 1] - p[1]).min() for p in P])
        near = [P[i] for i in np.argsort(e)[:1]]; mid = P.mean(0)
        if near and e.min() < 700 and q["naamnl"] not in names: p = near[0] + (mid - near[0]) / np.hypot(*(mid - near[0])) * 3; r = R[np.argmin(np.hypot(R[:, 0] - p[0], R[:, 1] - p[1]))]; names[q["naamnl"]] = [q["naamnl"], round(float(p[0]), 1), round(float(p[1]), 1), round(math.atan2(r[0] - p[0], r[1] - p[1]), 3)]
v["parks"] = list(names.values()); print([n[:3] for n in v["parks"]])
v["chalets"] = out; json.dump(v, open(vf, "w"), separators=(",", ":")); print(NAME, len(parks), "parken,", len(out), "chalets")
if len(sys.argv) > 1:
    d = ImageDraw.Draw(im)
    for x, z, a, w, l, _ in out:
        u, s = np.array([math.sin(a), math.cos(a)]), np.array([math.cos(a), -math.sin(a)]); q = [((x - x0) * K + e[0], (z - z0) * K + e[1]) for e in (K * (u * l / 2 * i + s * w / 2 * k) for i, k in ((1, 1), (1, -1), (-1, -1), (-1, 1)))]; d.line(q + q[:1], fill=(255, 40, 0), width=3)
    b = [float(t) for t in sys.argv[2:6]]; im.crop([int((b[0] - x0) * K), int((b[1] - z0) * K), int((b[2] - x0) * K), int((b[3] - z0) * K)]).resize((1500, int(1500 * (b[3] - b[1]) / (b[2] - b[0])))).save(sys.argv[1], quality=80)
