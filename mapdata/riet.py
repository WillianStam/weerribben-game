"""Tidies the reed. In the ditches no tuft stands loose in the water any more, and where a side ditch begins the bank
bends inwards: a little bay with reed on both sides, so you can see from afar that you can turn off there.
Works on game/<place>/tiles.bin; the first run keeps the old file in raw/, so running it again changes nothing. python riet.py [place]"""
import json, math, os, shutil, sys
import numpy as np
from io import BytesIO
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from place import OUT, RAW, NAME
from slootjes import open_up
OLD = os.path.join(RAW, "tiles_voor_riet.bin"); F = os.path.join(OUT, "tiles.bin")
if not os.path.exists(OLD): shutil.copy(F, OLD)
T = np.array(Image.open(BytesIO(open(OLD, "rb").read())).convert("RGBA")); j = json.load(open(os.path.join(OUT, "map.json"), encoding="utf8")); VO = os.path.join(RAW, "village_voor_riet.json"); VF = os.path.join(OUT, "village.json")
if not os.path.exists(VO): shutil.copy(VF, VO)
v = json.load(open(VO, encoding="utf8"))
X0, Z0 = j["min"]; C = j["cell"]; c = (T[..., 0].astype(float) - 128) / 8; road = (T[..., 1].astype(float) - 128) / 8; hard = T[..., 3] == 0; reed = T[..., 3].astype(float); H, W = c.shape
before = c.copy(); c, dug = open_up(c, j["houses"])
zz, xx = np.mgrid[0:H, 0:W]; px, pz = X0 + xx * C, Z0 + zz * C
def val(q, a=None):
    q = np.asarray(q, float); one = q.ndim == 1; q = np.atleast_2d(q); r = nd.map_coordinates(c if a is None else a, [(q[:, 1] - Z0) / C, (q[:, 0] - X0) / C], order=1, mode="nearest"); return float(r[0]) if one else r
# ---- how wide is the water you are in: the biggest circle that fits and that you are part of
wide = np.maximum(-c, 0)
for r in (1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 8, 9, 10, 12, 14, 15.8): wide = np.where((nd.distance_transform_edt(-c < r) * C <= r + .5) & (c < .5), np.maximum(wide, r), wide)
# ---- junctions: a circle around a spot in the middle of the water that meets water three times or more
ridge = (-c >= nd.maximum_filter(-c, 3) - .01) & (c < -1.4) & (c > -13); a = np.linspace(0, 2 * math.pi, 96, endpoint=False); found = []
for z, x in zip(*np.nonzero(ridge)):
    p = np.array([X0 + x * C, Z0 + z * C]); w = -c[z, x]; ring = val(p + (w + 8) * np.stack([np.cos(a), np.sin(a)], 1)) < -1.0; k = np.flatnonzero(ring & ~np.roll(ring, 1)); arcs = []
    if len(k) < 3: continue
    # Only water that hangs together right here counts, not the next ditch behind a strip of land.
    n_ = int((w + 9) / C) + 1; z0, x0 = max(z - n_, 0), max(x - n_, 0); box = c[z0:z + n_ + 1, x0:x + n_ + 1]; dist = np.hypot(px[z0:z + n_ + 1, x0:x + n_ + 1] - p[0], pz[z0:z + n_ + 1, x0:x + n_ + 1] - p[1]); loc_, _ = nd.label((box < -.4) & (dist < w + 9.5), np.ones((3, 3))); mine = loc_ == loc_[z - z0, x - x0]
    for s in k:
        n = 1
        while n < 96 and ring[(s + n) % 96]: n += 1
        m = a[s] + (n - 1) / 2 * (a[1] - a[0]); q = p + (w + 8) * np.array([math.cos(m), math.sin(m)])
        iz, ix = int(round((q[1] - Z0) / C)) - z0, int(round((q[0] - X0) / C)) - x0
        if not mine[max(iz - 1, 0):iz + 2, max(ix - 1, 0):ix + 2].any(): continue
        # It has to go on for a while, and be wide enough to sail in.
        go, d = q, m; ok = True
        for _ in range(7):
            t = d + np.linspace(-1.1, 1.1, 23); s_ = val(go + 4 * np.stack([np.cos(t), np.sin(t)], 1)); i = int(np.argmin(s_ + .25 * np.abs(t - d))); d = t[i]; go = go + 4 * np.array([math.cos(d), math.sin(d)])
            if s_[i] > -1.05: ok = False; break
        if ok: arcs.append((m, max(1.0, -val(q))))
    if len(arcs) >= 3: found.append((w, p, arcs))
found.sort(key=lambda f: -f[0]); MOUTH = []
for w, p, arcs in found:
    big = sorted(arcs, key=lambda q: -q[1])
    for m, half in big[2:] if len(big) > 2 else []:
        u = np.array([math.cos(m), math.sin(m)]); q = p + u * (w + 1.0)
        if all(np.hypot(*(q - o[0])) > 9 for o in MOUTH): MOUTH.append((q, u, half, w))
# ---- ditches that leave the open lake
lake = nd.distance_transform_edt(-c < 10) * C <= 10.5; small = (c < -1.0) & ~lake; L, n = nd.label(small, np.ones((3, 3))); edge = small & nd.binary_dilation(lake, iterations=2); size = nd.sum(small, L, range(n + 1)); E, m = nd.label(edge, np.ones((3, 3)))
for i in range(1, m + 1):
    ys, xs = np.nonzero(E == i); l = L[ys[0], xs[0]]
    if size[l] < 60 or len(xs) > 40: continue
    q = np.array([X0 + xs.mean() * C, Z0 + ys.mean() * C]); d = nd.distance_transform_edt(~lake); g = np.array([val(q + [3, 0], d) - val(q - [3, 0], d), val(q + [0, 3], d) - val(q - [0, 3], d)]); g = g / max(np.hypot(*g), 1e-6); half = -float(c[ys, xs].min())
    if half < 6 and all(np.hypot(*(q - o[0])) > 9 for o in MOUTH): MOUTH.append((q, g, max(half, 1.0), 10))
# ---- keep away from what stands on the bank
THING = np.array([(b[0], b[1], max(b[3], b[4]) / 2 + 2) for b in j["houses"]] + [(b[0], b[1], b[3] / 2 + 3) for b in j["bridges"]] + [(q[0], q[1], 1.5) for q in v["trees"]] + [(b[0], b[1], 4) for b in v["blocks"]]); done = 0; new = c.copy(); near = np.full(c.shape, 99.0); inside = np.full(c.shape, 99.0)
for q, u, half, w in MOUTH:
    # Would the bay break through to other water? Then the bank stays as it is.
    b0, b1, b2, b3 = [int(k) for k in (max((q[1] - Z0 - 18) / C, 0), (q[1] - Z0 + 18) / C, max((q[0] - X0 - 18) / C, 0), (q[0] - X0 + 18) / C)]; near_, _ = nd.label(c[b0:b1, b2:b3] < .2, np.ones((3, 3))); touch = np.hypot(px[b0:b1, b2:b3] - q[0] - u[0] * 1.5, pz[b0:b1, b2:b3] - q[1] - u[1] * 1.5) < half + 5.5
    R = min(half + 2.7, 7.0) if len(set(near_[touch]) - {0}) == 1 else half; d = np.hypot(px - q[0], pz - q[1])
    free = lambda o, r: (np.hypot(THING[:, 0] - o[0], THING[:, 1] - o[1]) > THING[:, 2] + r).all() and not hard[(np.hypot(px - o[0], pz - o[1]) < r + 1.5)].any() and (road[np.hypot(px - o[0], pz - o[1]) < r + 1] > 1.8).all()
    near = np.minimum(near, d - half); hit = False
    for f, r in ((-.5, R), (2.0, R - 1.0), (4.5, R - 2.1)):
        o = q + u * f; r = max(r, half)
        if R > half and free(o, r): new = np.minimum(new, np.hypot(px - o[0], pz - o[1]) - r); hit = True
        inside = np.minimum(inside, np.hypot(px - o[0], pz - o[1]) - r)
    done += hit
c2 = np.where(new < c, np.maximum(new, -16), c)
# ---- trees that would stand in the water go; the timber along the bank moves along with it
tree = val(np.array([t[:2] for t in v["trees"]]), c2); was = val(np.array([t[:2] for t in v["trees"]]), before); lost = [k for k in range(len(tree)) if tree[k] < .5 and was[k] >= .3]; v["trees"] = [t for k, t in enumerate(v["trees"]) if k not in set(lost)]; moved = 0
for b in v["bank"]:
    p = np.array(b[:2]); d0 = val(p, before)
    for _ in range(6):
        e = val(p, c2) - max(d0, -.6)
        if e > -.12: break
        g = np.array([val(p + [1, 0], c2) - val(p - [1, 0], c2), val(p + [0, 1], c2) - val(p - [0, 1], c2)]); g = g / max(np.hypot(*g), 1e-6); p = p - g * e * .8
    if np.hypot(*(p - b[:2])) > .1: b[0], b[1] = round(float(p[0]), 2), round(float(p[1]), 2); moved += 1
wet_ = lambda q: val(np.array(q[:2], float), c2) < .4 and val(np.array(q[:2], float), before) >= .4
gone_ = 0
for k, l in v["green"].items():
    if isinstance(l, list) and l and isinstance(l[0], list) and len(l[0]) >= 2 and not isinstance(l[0][0], list): keep = [q for q in l if not wet_(q)]; gone_ += len(l) - len(keep); v["green"][k] = keep
print("  uit de tuinen", gone_, "van", {k: len(l) for k, l in v["green"].items()})
json.dump(v, open(VF, "w"), separators=(",", ":")); print(NAME, "bomen weg", len(lost), "beschoeiing verzet", moved)
# ---- the reed itself
out = reed.copy(); body = 64 + 191.0; w2 = np.maximum(wide, np.maximum(-c2, 0)); most = np.clip(.30 * w2, .5, 3.0)
out[(c2 < -most) & ((w2 < 13) | (NAME != "beulaker")) & ~hard] = 64                   # only a fringe along the bank, as on the aerial photo
wet = (out > 120) & (c2 < -.3); G, n = nd.label((out > 120), np.ones((3, 3))); land = np.zeros(n + 1, bool); land[np.unique(G[(out > 120) & (c2 > -.8)])] = True
out[(out > 120) & ~land[G] & (w2 < 15)] = 64                                          # nothing that does not touch the bank
area = nd.sum(out > 120, G, range(n + 1)); out[(out > 120) & ~land[G] & ((area[G] < 50) | (NAME != "beulaker"))] = 64      # only on the biggest lake a real reed island may lie by itself
flank = (inside > .2) & (near < 11) & (c2 > -1.3) & (c2 < 1.6) & ~hard & (road > 2.5); out[flank & ~((wide < 2.6) & (c2 < 0))] = body       # a good clump on both sides
out[(inside < .2) & ~hard] = 64                                                       # and an open gap between them
out[((w2 < 2.6) & (c2 < -.2) | dug) & ~hard] = 64                                             # and a narrow ditch is all water
T2 = T.copy(); T2[..., 0] = np.clip(c2 * 8 + 128, 0, 255).astype(np.uint8); T2[..., 3] = np.where(hard, 0, np.clip(out, 64, 255)).astype(np.uint8)
Image.fromarray(T2, "RGBA").save(F + ".png", optimize=True); os.replace(F + ".png", F)
print(NAME, "afslagen %d, met inham %d; riet in het water %.0f -> %.0f m2" % (len(MOUTH), done, ((reed > 150) & (c < 0)).sum() * C * C, ((out > 150) & (c2 < 0)).sum() * C * C))
json.dump([[round(float(k), 1) for k in (*q, *u, h)] for q, u, h, w in MOUTH], open(os.path.join(RAW, "afslagen.json"), "w"))
if len(sys.argv) > 1 and sys.argv[1] == "beeld":
    def pic(d, r): im = np.zeros((H, W, 3), np.uint8); im[:] = (150, 170, 95); im[d < 0] = (60, 120, 150); im[r > 150] = (215, 180, 90); im[hard & (d > -1)] = (90, 70, 60); return Image.fromarray(im)
    a_, b_ = pic(before, reed), pic(c2, out); dr = ImageDraw.Draw(b_); [dr.point((round((q[0] - X0) / C), round((q[1] - Z0) / C)), fill=(255, 0, 0)) for q, *_ in MOUTH]; box = tuple(int(k) for k in sys.argv[2].split(",")); S = Image.new("RGB", (1800, 900)); [S.paste(i.crop(box).resize((896, 896), 0), (k * 904, 0)) for k, i in enumerate((a_, b_))]; S.save(sys.argv[3])
for n_, a_ in (("voor", before), ("na", c2)):
    G, n = nd.label(a_ < -.8, np.ones((3, 3))); s_ = nd.sum(a_ < -.8, G, range(1, n + 1)); print("  %s: %.1f km2 diep genoeg, waarvan %.0f%% aan elkaar, %d losse stukken" % (n_, s_.sum() * C * C / 1e6, 100 * s_.max() / s_.sum(), n))
