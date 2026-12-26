"""Turns the raw map layers into the compact files the game loads: game/map/tiles.bin (PNG) and game/map/map.json.
Game coordinates are metres: x = RD x - 200800 (east), z = 520450 - RD y (south)."""
import json, os, heapq, math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
H = os.path.dirname(os.path.abspath(__file__)); from place import NAME, OX, OY, RAW, OUT
X0, Z0, X1, Z1 = -950, -650, 1450, 950
FINE, CELL = 0.5, 2
W, HH = int((X1 - X0) / FINE), int((Z1 - Z0) / FINE)
load = lambda n: json.load(open(os.path.join(RAW, n + ".json")))
loc = lambda c: (c[0] - OX, OY - c[1])
def polys(f):
    g = f["geometry"]; return [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"] if g["type"] == "MultiPolygon" else []
def live(fs): return [f for f in fs if not f["properties"].get("eind_registratie")]
def raster(fs):
    im = Image.new("L", (W, HH)); out = np.zeros((HH, W), bool); pix = lambda c: ((loc(c)[0] - X0) / FINE, (loc(c)[1] - Z0) / FINE)
    for f in fs:
        for p in polys(f):
            pts = [pix(c) for c in p[0]]; xs = [a for a, _ in pts]; ys = [b for _, b in pts]
            if max(xs) < 0 or max(ys) < 0 or min(xs) > W or min(ys) > HH: continue
            x0, y0 = max(int(min(xs)) - 1, 0), max(int(min(ys)) - 1, 0); x1, y1 = min(int(max(xs)) + 2, W), min(int(max(ys)) + 2, HH)
            t = Image.new("1", (x1 - x0, y1 - y0)); d = ImageDraw.Draw(t)
            d.polygon([(a - x0, b - y0) for a, b in pts], fill=1)
            for h in p[1:]: d.polygon([(a - x0, b - y0) for a, b in map(pix, h)], fill=0)
            out[y0:y1, x0:x1] |= np.array(t)
    return out
def signed(m): return (nd.distance_transform_edt(~m) - nd.distance_transform_edt(m)) * FINE
def minrect(pts):
    p = np.array(pts); best = None
    for a, b in zip(p, np.roll(p, -1, 0)):
        e = b - a; n = np.hypot(*e)
        if n < 0.3: continue
        u = e / n; v = np.array([-u[1], u[0]]); s, t = p @ u, p @ v; A = np.ptp(s) * np.ptp(t)
        if best is None or A < best[0]: best = (A, u * (s.max() + s.min()) / 2 + v * (t.max() + t.min()) / 2, u, np.ptp(s), np.ptp(t))
    return best
def inside(c, m=0): return X0 + m < c[0] < X1 - m and Z0 + m < c[1] < Z1 - m

decks = [f for f in live(load("bgt_overbruggingsdeel")) if polys(f)]
print("brugdelen", len(decks), {str(f["properties"].get(k)) for f in decks for k in f["properties"] if k.startswith("type")})
# The detailed map (BGT) follows the aerial photo closely and has the small ditches; dry trenches are left out.
bgt = [f for f in live(load("bgt_waterdeel")) if "greppel" not in " ".join(str(v) for v in f["properties"].values()) and polys(f)]
# Still on the map at (245,-188), but the aerial photo only shows two rows of piles: the water stays open there.
gone = lambda f: NAME == "belt" and all(abs(loc(c)[0] - 245) < 4 and -196 < loc(c)[1] < -179 for c in polys(f)[0][0])
water = raster(bgt) | nd.binary_erosion(raster(load("waterdeel_vlak")), iterations=5); bridge_m = raster(decks)
# Water under a bridge is missing in the source: close it, but only below the deck itself.
water |= bridge_m & nd.binary_dilation(water, iterations=10); water = nd.binary_closing(water, iterations=2) | water
if NAME == "zwartsluis":          # the chamber of the lock: 6 m wide in real life, here every boat has to fit
    a_, b_ = np.array([-268.4, 182.0]), np.array([-261.6, 223.0]); yy, xx = np.mgrid[0:HH, 0:W]; p_ = np.stack([xx * FINE + X0, yy * FINE + Z0], -1) - a_; t_ = np.clip((p_ @ (b_ - a_)) / ((b_ - a_) @ (b_ - a_)), 0, 1); water |= np.hypot(*(p_ - t_[..., None] * (b_ - a_)).transpose(2, 0, 1)) < 3.9
if NAME == "kalenberg":           # two ditches of the lap that are only three metres wide: a little more room
    im_ = Image.new("1", (W, HH)); d_ = ImageDraw.Draw(im_)
    for l_ in ([(-662, 366), (-637, 392), (-500, 406), (-428, 416), (-385, 460), (-325, 512)], [(-18, 536), (12, 556), (70, 590)]): d_.line([((a - X0) / FINE, (b - Z0) / FINE) for a, b in l_], fill=1, width=12)
    water |= np.array(im_)
sd = signed(water); road = signed(raster(load("wegdeel_vlak")))
forest = nd.gaussian_filter(raster([f for f in load("terrein_vlak") if "bos" in str(f["properties"]["typelandgebruik"])]).astype(np.float32), 6)

# ---- buildings
B = []
sheds = [f for f in live(load("bgt_overigbouwwerk")) if "schuur" in " ".join(str(v) for v in f["properties"].values())]
for f in live(load("bgt_pand")) + sheds:
    for p in polys(f):
        r = minrect([loc(c) for c in p[0][:-1]])
        if r is None or r[0] < 9 or not inside(r[1], 5): continue
        A, c, u, a, b = r
        if a < b: u, a, b = np.array([-u[1], u[0]]), b, a           # u points along the long side
        B.append([round(float(c[0]), 1), round(float(c[1]), 1), round(math.atan2(u[0], u[1]), 3), round(float(b), 1), round(float(a), 1), "NL.IMBAG.Pand." + str(f["properties"]["bag_pnd"]) if f["properties"].get("bag_pnd") else ""])
bm = np.zeros((HH, W), bool)
for b in B: bm[min(int((b[1] - Z0) / FINE), HH - 1), min(int((b[0] - X0) / FINE), W - 1)] = 1
near_house = nd.distance_transform_edt(~bm) * FINE
# ---- bridges over water: centre, direction along the road, length, width
bridge_m = raster([f for f in decks if not gone(f)]); lab, n = nd.label(nd.binary_dilation(bridge_m, iterations=2)); R = []
for i, sl in enumerate(nd.find_objects(lab), 1):
    ys, xs = np.nonzero((lab[sl] == i) & bridge_m[sl])
    if len(xs) < 16: continue
    ys, xs = ys + sl[0].start, xs + sl[1].start
    if (sd[ys, xs] < -0.8).sum() < 8: continue
    p = np.stack([xs * FINE + X0, ys * FINE + Z0], 1); r = min((lambda u: (np.ptp(p @ u) * np.ptp(p @ [-u[1], u[0]]), a, u))(np.array([math.cos(a), math.sin(a)])) for a in np.linspace(0, math.pi / 2, 46))[1]
    u = np.array([math.cos(r), math.sin(r)]); v = np.array([-u[1], u[0]]); s, t = p @ u, p @ v; c = u * (s.max() + s.min()) / 2 + v * (t.max() + t.min()) / 2
    # The bank lies at the ends of the deck: that gives the direction of the road.
    at = lambda q: sd[int(np.clip((q[1] - Z0) / FINE, 0, HH - 1)), int(np.clip((q[0] - X0) / FINE, 0, W - 1))]
    eu = min(at(c + u * k * (np.ptp(s) / 2 + 1.5)) for k in (1, -1)); ev = min(at(c + v * k * (np.ptp(t) / 2 + 1.5)) for k in (1, -1))
    L, Wd = (np.ptp(s), np.ptp(t)) if eu > ev else (np.ptp(t), np.ptp(s)); d = u if eu > ev else v
    R.append([round(float(c[0]), 1), round(float(c[1]), 1), round(math.atan2(d[0], d[1]), 3), round(float(L) + 1.5, 1), round(max(float(Wd), 1.6), 1)])
print("gebouwen", len(B), "bruggen", len(R))

# ---- the lap: cheapest path through the middle of the water, past fixed waypoints
px = lambda a, b: (198800 + a / 0.4 - OX, OY - (522300 - b / 0.4))
WAY = [px(806, 800), px(742, 752), px(731, 700), px(880, 665), px(1010, 654), px(1099, 660), px(1100, 700), px(1200, 800), px(1090, 950), px(1010, 1010), px(945, 965), px(900, 900), px(860, 815)]
if NAME == "giethoorn": WAY = [(-545, -450), (-560, -250), (-530, -50), (-478, 105), (-438, 250), (-402, 375), (-300, 402), (-172, 440), (-190, 590), (-228, 690), (-180, 750), (-105, 705), (-62, 620), (-40, 545), (10, 502), (400, 488), (795, 390), (709, 215), (507, -112), (330, -390), (225, -560), (0, -582), (-300, -590), (-505, -522)]
if NAME == "beulaker": WAY = [(725, 690), (712, 560), (650, 300), (590, 100), (540, -60), (515, -230), (440, -300), (300, -440), (170, -420), (60, -330), (-350, -450), (-700, -300), (-750, 100), (-500, 450), (-150, 650), (120, 760), (240, 812), (330, 835), (400, 815), (427, 785), (440, 745), (455, 700), (470, 640), (590, 550), (650, 610)]
if NAME == "zwartsluis": WAY = [(315, 217), (407, 156), (530, 54), (601, -68), (683, -111), (846, -91), (938, -79), (985, -125), (1035, -180), (1015, -225), (968, -205), (930, -110), (922, -48), (866, 105), (785, 268), (715, 411), (683, 554), (642, 666), (509, 626), (326, 503), (121, 462), (-83, 493), (-236, 585), (-328, 687), (-379, 779), (-440, 799), (-486, 768), (-450, 666), (-379, 574), (-246, 467), (-83, 427), (70, 406), (172, 330), (254, 268)]
if NAME == "kalenberg": WAY = [(-150, 5), (0, 20), (110, 80), (240, 120), (330, 170), (270, 356), (194, 470), (108, 588), (30, 565), (-10, 510), (0, 430), (-60, 420), (-160, 568), (-250, 650), (-330, 720), (-480, 705), (-420, 590), (-350, 500), (-428, 416), (-500, 406), (-637, 392), (-690, 335), (-560, 220), (-430, 80), (-330, -30), (-270, -75), (-210, -20)]
G = 2; g = sd[::int(G / FINE), ::int(G / FINE)]; gh, gw = g.shape
cell = lambda p: (int(round((p[1] - Z0) / G)), int(round((p[0] - X0) / G)))
def snap(p):
    r, c = cell(p); k = 14; w = g[r - k:r + k + 1, c - k:c + k + 1]; yy, xx = np.mgrid[-k:k + 1, -k:k + 1]; s = np.maximum(w, -8) + 0.12 * np.hypot(yy, xx); i = np.unravel_index(np.argmin(s), s.shape); return r - k + i[0], c - k + i[1]
def path(a, b):
    D = {a: 0}; P = {}; q = [(0, a)]
    while q:
        d, u = heapq.heappop(q)
        if u == b: break
        if d > D[u]: continue
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            v = (u[0] + dy, u[1] + dx)
            if not (0 <= v[0] < gh and 0 <= v[1] < gw) or g[v] > -0.8: continue
            nd_ = d + math.hypot(dy, dx) * (1 + 12 * math.exp(g[v] * 0.7))
            if nd_ < D.get(v, 1e9): D[v] = nd_; P[v] = u; heapq.heappush(q, (nd_, v))
    if b not in P: raise SystemExit(f"geen vaarweg {a} -> {b}")
    o = [b]
    while o[-1] != a: o.append(P[o[-1]])
    return o[::-1]
S = [snap(p) for p in WAY]; loop = []
for a, b in zip(S, S[1:] + S[:1]): loop += path(a, b)[:-1]
P = np.array([(c * G + X0, r * G + Z0) for r, c in loop], float)
def resample(P, step):
    Q = np.vstack([P, P[:1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(Q, axis=0).T))]; n = int(s[-1] / step); t = np.linspace(0, s[-1], n, endpoint=False); return np.stack([np.interp(t, s, Q[:, 0]), np.interp(t, s, Q[:, 1])], 1)
val = lambda P: nd.map_coordinates(sd, [(P[:, 1] - Z0) / FINE, (P[:, 0] - X0) / FINE], order=1)
P = resample(P, 4)
for _ in range(900 if NAME == "beulaker" else 0):         # wide sweeps on the big lake, but not closer to the bank than 18 m
    N = P * 0.4 + 0.3 * (np.roll(P, 1, 0) + np.roll(P, -1, 0)); v = val(N); P = np.where(((v < -18) | (v <= val(P)))[:, None], N, P)
for _ in range(6 if NAME == "beulaker" else 60):
    N = P * 0.4 + 0.3 * (np.roll(P, 1, 0) + np.roll(P, -1, 0)); ok = val(N) < np.minimum(-2.2, val(P) * 0.75); P = np.where(ok[:, None], N, P)
P = resample(P, 4); P = np.roll(P, -30 if NAME == "beulaker" else 0, 0); clear = -val(P)      # start on the straight bit
# Too tight at speed: widen the channel to at least 4.2 m on both sides of the line. The rest stays as mapped.
near = np.ones((HH, W), bool)
for i in range(len(P)):
    for t in np.linspace(0, 1, 9): q = P[i] * (1 - t) + P[(i + 1) % len(P)] * t; near[int((q[1] - Z0) / FINE), int((q[0] - X0) / FINE)] = 0
sd = np.minimum(sd, nd.distance_transform_edt(near) * FINE - 4.2); print("verruimd: %.0f m van de ronde" % ((clear < 4.2).sum() * 4)); clear = -val(P); print("ronde %.0f m, krapste halve breedte %.1f m" % (len(P) * 4, clear.min()))

# ---- reeds: along natural banks and in patches on the open water, never in the village or on the racing line
rng = np.random.default_rng(3); c = sd[::4, ::4]
def blob(sig): n = nd.gaussian_filter(rng.standard_normal(c.shape), sig); return n / n.std()
width = nd.maximum_filter(-c, 9); belt = np.clip(width * 0.32, 0.8, 3.0)
reed = (c > -belt) & (c < 1.4) & (blob(5) > -0.7)
if NAME != "zwartsluis": reed |= (c > -26) & (c < 0) & (width > 14) & (blob(7) > 1.0)
reed &= near_house[::4, ::4] > 24
line = np.ones(c.shape, bool)
for x, z in P: line[int((z - Z0) / CELL), int((x - X0) / CELL)] = 0
reed &= nd.distance_transform_edt(line) * CELL > 5.0
# ---- timber bank protection: where the map has it (damwand, kademuur, walbescherming), and along the wider water between the houses
dam = Image.new("L", (c.shape[1], c.shape[0]), 1); dd = ImageDraw.Draw(dam)
for f in live(load("bgt_scheiding_lijn")):
    if any(k in str(f["properties"]) for k in ("damwand", "kademuur", "walbescherming")):
        g = f["geometry"]; [dd.line([((loc(q)[0] - X0) / CELL, (loc(q)[1] - Z0) / CELL) for q in l], fill=0) for l in ([g["coordinates"]] if g["type"] == "LineString" else g["coordinates"])]
dam = nd.distance_transform_edt(np.array(dam)) * CELL
hard = ((dam < 5) | (near_house[::4, ::4] < 34)) & (nd.maximum_filter(-c, 9) > 1.7) & (np.abs(c) < 9) & (width < 15)
hard &= nd.binary_opening(hard, iterations=1)
enc = lambda a, k: np.clip(a * k + 128, 0, 255).astype(np.uint8)
t = np.dstack([enc(c, 8), enc(road[::4, ::4], 8), np.clip(forest[::4, ::4] * 255, 0, 255).astype(np.uint8), np.where(hard, 0, 64 + np.clip(nd.gaussian_filter(reed.astype(np.float32), 0.6) * 191, 0, 191)).astype(np.uint8)])
Image.fromarray(t, "RGBA").save(os.path.join(OUT, "tiles.png"), optimize=True); os.replace(os.path.join(OUT, "tiles.png"), os.path.join(OUT, "tiles.bin"))

# ---- things we add for the game: ramps, logs
T = np.roll(P, -2, 0) - np.roll(P, 2, 0); T /= np.hypot(*T.T)[:, None]; n = len(P)
bend = np.array([max(abs(T[i][0] * T[(i + k) % n][1] - T[i][1] * T[(i + k) % n][0]) for k in range(-6, 12)) for i in range(n)])
bd = np.array([min(math.hypot(x - b[0], z - b[1]) for b in R) for x, z in P])
ramps, logs, last = [], [], 5
for i in range(8, n - 6):
    if i - last < 34 or bd[i] < 30 or bend[i] > 0.3 or clear[i] < (7.0 if NAME == "kalenberg" else 3.6): continue
    d = T[i]; side = np.array([-d[1], d[0]]); 
    if NAME == "belt" and clear[i] < 6.5 and len(logs) * 3 <= len(ramps): logs.append([*(round(float(v), 1) for v in P[i]), round(math.atan2(-d[0], -d[1]), 3), round(float(clear[i]) + 1.5, 1)])
    else:
        off = side * (0.0 if clear[i] < 5 else (1 if len(ramps) % 2 else -1) * min(clear[i] - 3.5, 3)); q = P[i] + off; ramps.append([round(float(q[0]), 1), round(float(q[1]), 1), round(float(d[0]), 3), round(float(d[1]), 3)])
    last = i
# Ramps may not throw you against a bridge, except the ones made to jump over a road bridge.
ramps = [q for q in ramps if min(((b[0] - q[0]) * q[2] + (b[1] - q[1]) * q[3] if 0 < (b[0] - q[0]) * q[2] + (b[1] - q[1]) * q[3] and abs((b[0] - q[0]) * q[3] - (b[1] - q[1]) * q[2]) < 14 else 99) for b in R) > 55]
keep = []
for b in R:
    i = int(np.argmin(np.hypot(P[:, 0] - b[0], P[:, 1] - b[1]))); on = math.hypot(P[i][0] - b[0], P[i][1] - b[1]) < 6; ang = abs(math.sin(b[2]) * T[i][0] + math.cos(b[2]) * T[i][1])
    if on and ang > 0.75: continue                                  # lies along the canal: a jetty, not a bridge
    keep.append(b)
    back = i - int(round((b[4] / 2 + 9) / 4)); off = 1.2
    if on and b[4] > 5 and bend[back] < 0.30 and all(math.hypot(P[back][0] - q[0], P[back][1] - q[1]) > 40 for q in ramps + logs):
        d = T[back]; q = P[back] + np.array([-d[1], d[0]]) * off; ramps.append([round(float(q[0]), 1), round(float(q[1]), 1), round(float(d[0]), 3), round(float(d[1]), 3)]); print("schans over brug bij", b[:2])
R = keep
# ---- what each bridge looks like, read by eye from the 8 cm aerial photo; the deck height comes from the height map (AHN)
FIX = {(538, -218): [538.2, -218.6, 0.07, 14.5, 5.4, "draw", -1], (-135, -142): [-135.3, -141.8, 0.124, 14.0, 5.4, "draw", 1], (-744, 289): [-744.3, 289.0, -1.187, 46.0, 5.3, "road", 0],
       (-511, 75): [-511.2, 75.2, 0.24, 14.9, 1.8, "foot", 0], (663, -200): [663.0, -199.5, 0.53, 16.7, 1.9, "foot", 0], (-652, 349): [-651.6, 349.2, -1.222, 15.1, 2.3, "pier", 0]}
if NAME != "belt": FIX = {}
if NAME == "zwartsluis":          # the bridge over the Arembergersluis, the lattice bridge at the Kolksluis, the bridge in the main road over the Meppelerdiep
    FIX = {(-262.8, 213.8): [-262.9, 211.6, -1.38, 11.5, 5.4, "road", 0], (277.5, 252.9): [277.5, 252.9, 0.559, 14.4, 6.4, "draw", 1], (720.6, 421.9): [727.5, 415.0, 1.22, 36.0, 13.0, "road", 0]}
if NAME == "kalenberg": FIX = {(207.2, 121.7): [207.2, 121.7, -0.314, 14.5, 2.8, "draw", 1]}      # the white drawbridge in the middle of the village
from fetch_bridges import deck_height
def dress(b):
    f = next((v for k, v in FIX.items() if math.hypot(k[0] - b[0], k[1] - b[1]) < 5), None); f = f or [*b, "road" if b[4] > 4 else "foot" if b[3] >= 10 else "path", 0]
    on = min(math.hypot(x - b[0], z - b[1]) for x, z in P) < 6; real = deck_height(f) + 0.78          # the water lies about 0.78 m below NAP
    if on or f[5] == "draw" or (real > 1.3 and f[5] != "path"): h = min(max(real, 2.45), 2.9)                                  # raised where the boat and driver would not fit
    else: h = min(max(real, 0.8), 1.5)
    print("brug", f[:2], f[5], "echt %.2f spel %.2f" % (real, h), "op ronde" if on else ""); return [*f[:5], round(h, 2), f[5], f[6], round(real, 2)]
R = [dress(b) for b in R]
used = [b for b in R if min(math.hypot(x - b[0], z - b[1]) for x, z in P) < 6]
def gap(b):
    u = np.array([math.sin(b[2]), math.cos(b[2])]); r = P - np.array(b[:2]); a = np.maximum(np.abs(r @ u) - b[4] / 2, 0); c_ = np.maximum(np.abs(r @ [u[1], -u[0]]) - b[3] / 2, 0); return np.hypot(a, c_).min()
if NAME == "zwartsluis":                                      # a whole town: only what you can see from the water, or a phone gives up
    w_ = nd.binary_opening(sd[::2, ::2] < 0, iterations=3); l_, _ = nd.label(nd.binary_dilation(w_, iterations=2)); q_ = P[0]; keep_ = l_ == l_[int((q_[1] - Z0)), int((q_[0] - X0))]
    q_ = (-400, -300); keep_ |= l_ == l_[int(q_[1] - Z0), int(q_[0] - X0)]; far_ = nd.distance_transform_edt(~keep_)
    B = [b for b in B if (lambda d: d < 24 and b[3] * b[4] > 14 or d < 44 and b[3] * b[4] > 55 or d < 110 and b[3] * b[4] > 600)(far_[int(np.clip(b[1] - Z0, 0, far_.shape[0] - 1)), int(np.clip(b[0] - X0, 0, far_.shape[1] - 1))])]
B = [b for b in B if gap(b) > 3.6]; print("gebouwen over", len(B))
# ---- circuit for riding behind the boat: a big smooth loop on the open lake with its own ramps
best = None
for cx in {"belt": range(900, 1300, 20), "beulaker": range(-500, 0, 40)}.get(NAME, ()):
    for cz in range(-100, 400, 25):
        for a in (110, 135, 160, 190):
            for b in (170, 210, 250, 300):
                t = np.linspace(0, 2 * math.pi, 90, endpoint=False); E = np.stack([cx + a * np.cos(t), cz + b * np.sin(t)], 1)
                O = np.vstack([E, np.stack([cx + (a + 16) * np.cos(t), cz + (b + 16) * np.sin(t)], 1)])
                if O[:, 0].max() > X1 - 60 or val(O).max() > -10: continue
                if best is None or a * b > best[0]: best = (a * b, cx, cz, a, b)
_, cx, cz, a, b = best or (0, 0, 0, 400, 400); t = np.linspace(0, 2 * math.pi, 2000, endpoint=False); C = resample(np.stack([cx + a * np.cos(t), cz + b * np.sin(t)], 1), 4)
D = np.roll(C, -1, 0) - np.roll(C, 1, 0); D /= np.hypot(*D.T)[:, None]; park = []
ramps = [q for q in ramps if best is None or np.hypot(C[:, 0] - q[0], C[:, 1] - q[1]).min() > 24]
for k, i in enumerate(range(22, len(C) - 8, 21)):
    q = C[i] + np.array([-D[i][1], D[i][0]]) * (5.5 if k % 2 else -5.5); park.append([round(float(v), 3) for v in (*q, *D[i])])
if best is None: C, park = [], []                             # no open lake here, so no riding behind the boat
print("plankparcours %.0f m, midden %d,%d, %d schansen" % (len(C) * 4, cx, cz, len(park)))
json.dump(dict(park=park, circuit=[[round(float(a), 1), round(float(b), 1)] for a, b in C], min=[X0, Z0], size=[X1 - X0, Z1 - Z0], cell=CELL, houses=B, bridges=R, route=[[round(float(a), 1), round(float(b), 1)] for a, b in P], ramps=ramps, logs=logs), open(os.path.join(OUT, "map.json"), "w"), separators=(",", ":"))
print("schansen", len(ramps), "boomstammen", len(logs), "bruggen op route", len(used), used); print({f: os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)})
# ---- picture to check by eye
im = np.zeros((*c.shape, 3), np.uint8); im[:] = (170, 190, 120); im[forest[::4, ::4] > .5] = (110, 150, 80); im[c < 0] = (80, 140, 190); im[reed] = (200, 170, 70); im[road[::4, ::4] < 0] = (80, 80, 80)
I = Image.fromarray(im); d = ImageDraw.Draw(I); q = lambda p: ((p[0] - X0) / CELL, (p[1] - Z0) / CELL)
d.line([q(p) for p in P] + [q(P[0])], fill=(255, 255, 255))
for b in B: a = q(b); d.rectangle([a[0] - 2, a[1] - 2, a[0] + 2, a[1] + 2], fill=(170, 40, 30))
for b in R: a = q(b); d.ellipse([a[0] - 3, a[1] - 3, a[0] + 3, a[1] + 3], fill=(255, 0, 220))
for r in ramps: a = q(r); d.ellipse([a[0] - 3, a[1] - 3, a[0] + 3, a[1] + 3], fill=(255, 120, 0))
for r in logs: a = q(r); d.ellipse([a[0] - 3, a[1] - 3, a[0] + 3, a[1] + 3], fill=(60, 30, 0))
a = q(P[0]); d.ellipse([a[0] - 6, a[1] - 6, a[0] + 6, a[1] + 6], outline=(255, 0, 0)); I.save(os.path.join(RAW, "check.png"))

photo = Image.open(os.path.join(RAW, "photo.png")).resize((c.shape[1], c.shape[0]), Image.LANCZOS)
g_ = np.asarray(photo, np.float32); land = (c > 0.5)[..., None].astype(np.float32); k_ = lambda x: nd.gaussian_filter(x, (2.2, 2.2, 0))
Image.fromarray(np.clip(k_(g_ * land) / np.maximum(k_(land), 0.02), 0, 255).astype(np.uint8)).save(os.path.join(OUT, "ground.jpg"), quality=78)
mini = Image.fromarray(im).copy(); m = np.array(mini); m[c < 0] = (62, 128, 158); m[(c >= 0) & (road[::4, ::4] >= 0) & (forest[::4, ::4] <= .5)] = (150, 168, 92); mini = Image.fromarray(m); d = ImageDraw.Draw(mini)
for b in B: a = q(b); d.rectangle([a[0] - 2, a[1] - 2, a[0] + 2, a[1] + 2], fill=(150, 62, 44))
for b in R:
    a = q(b); u = (math.sin(b[2]) * b[3] / 4, math.cos(b[2]) * b[3] / 4); d.line([a[0] - u[0], a[1] - u[1], a[0] + u[0], a[1] + u[1]], fill=(240, 236, 220), width=3)
d.line([q(p) for p in P] + [q(P[0])], fill=(255, 176, 60), width=2)
mini.quantize(64).save(os.path.join(OUT, "minimap.png"), optimize=True)
np.savez_compressed(os.path.join(RAW, "state.npz"), sd=sd.astype(np.float32), c=c.astype(np.float32), hard=hard, road=road.astype(np.float32), route=P)
