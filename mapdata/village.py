"""Builds everything that stands in the village from open data: houses with their real shape (3DBAG), bridges, jetties, timber banks,
paths and the lines people walk along. Run after build.py. Writes game/map/village.bin (meshes) and game/map/village.json."""
import collections, json, math, os, sys, zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from shapes import *
import people
H = os.path.dirname(os.path.abspath(__file__)); from place import NAME, OX, OY, RAW as RAWDIR, OUT
X0, Z0 = -950, -650
load = lambda n: json.load(open(os.path.join(RAWDIR, n + ".json"))); live = lambda fs: [f for f in fs if not f["properties"].get("eind_registratie")]
S = np.load(os.path.join(RAWDIR, "state.npz")); sd, c, hard, road, P = S["sd"], S["c"], S["hard"], S["road"], S["route"]; MAP = json.load(open(os.path.join(OUT, "map.json")))
rng = np.random.default_rng(11); pick = lambda *a: a[rng.integers(len(a))]
def at(a, x, z, cell): return float(nd.map_coordinates(a, [[(z - Z0) / cell], [(x - X0) / cell]], order=1, mode="nearest")[0])
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(max((x - a) / (b - a), 0), 1))
hf = hard.astype(np.float32); water = lambda x, z: at(c, x, z, 2); to_route = lambda x, z: float(np.hypot(P[:, 0] - x, P[:, 1] - z).min())
def land(x, z):
    """Same shape of the ground as the shader draws."""
    d, k = water(x, z), at(hf, x, z, 2); soft = max(-1.5, d * .75) if d < 0 else .38 * smooth(0, 3.5, d); firm = -1.3 + 1.68 * smooth(-1.0, -.1, d); return soft + (firm - soft) * k + (.22 * (1 - smooth(-.5, 1.5, at(road, x, z, .5))) if d > 0 else 0)
BIG, SMALL = collections.defaultdict(Mesh), collections.defaultdict(Mesh); CH = 90
def chunk(D, x, z): return D[(math.floor(x / CH), math.floor(z / CH))]

# ---------------------------------------------------------------- houses
Image.MAX_IMAGE_PIXELS = None; AIR = Image.open(os.path.join(RAWDIR, "photo25.jpg")); AIRPX = lambda x, z: ((x + 950) * 4, (z + 650) * 4)
def seen(ring):
    """Middle colour of a roof plane on the aerial photo, a little inside its edges."""
    q = [AIRPX(p[0], p[2]) for p in ring]; xs, ys = zip(*q); x0, y0 = int(min(xs)), int(min(ys)); w, h = int(max(xs)) - x0 + 2, int(max(ys)) - y0 + 2
    m = Image.new("L", (w, h)); ImageDraw.Draw(m).polygon([(a - x0, b - y0) for a, b in q], fill=1); a = np.array(m) > 0; e = nd.binary_erosion(a, iterations=2); a = e if e.sum() > 12 else a
    px = np.asarray(AIR.crop((x0, y0, x0 + w, y0 + h)))[a]; return np.median(px, 0) if len(px) else np.array([90, 90, 90.])
def normal(r): n = sum(np.cross(a, b) for a, b in zip(r, np.roll(r, -1, 0))); return unit(n)
key = lambda p: tuple(int(round(v * 20)) for v in p)
def house(h, raw, i):
    x, z = h[0], h[1]; m = chunk(BIG, x, z); A = raw["a"]; g = A["b3_h_maaiveld"] or 0; year = A["oorspronkelijkbouwjaar"] or 1960; base = min(max(land(x, z), .38), .6)
    F = [(k, [np.array([[p[0] - OX, p[2] - g + base, OY - p[1]] for p in ring]) for ring in face]) for k, face in raw["f"] if k in "RW"]
    roofs = [(r, (lambda n: n if n[1] > 0 else -n)(normal(r[0]))) for k, r in F if k == "R"]; walls = [r for k, r in F if k == "W"]
    if not roofs: return False
    size = [np.linalg.norm(sum(np.cross(a, b) for a, b in zip(r[0], np.roll(r[0], -1, 0)))) / 2 for r, _ in roofs]; col = [seen(r[0]) for r, _ in roofs]; top = max(r[0][:, 1].max() for r, _ in roofs) - base
    sloped = [k for k in range(len(roofs)) if roofs[k][1][1] < .97 and size[k] > 3]; main = sloped or range(len(roofs))
    # The sunny side tells the material: orange tiles, tan thatch, or dark tiles and sheets.
    lit = max(main, key=lambda k: col[k].sum() * min(size[k], 25)); C = col[lit]; warm = C[0] / max(C[2], 1); steep = math.degrees(math.acos(min(1, roofs[lit][1][1]))); foot = sum(s * n[1] for s, (_, n) in zip(size, roofs)); home = foot > 48 and top > 4.2
    kind, name = (TILES, "rood") if warm > 1.18 and C[0] - C[1] > 18 else (THATCH, "riet") if warm > 1.035 and steep > 34 and home and C.mean() > 130 else (TILES, "donker") if home and steep > 18 else (SHEET, "plaat")
    tone = C / 255; tone = tone / max(tone.max(), .2); shade = min(max(C.mean() / 150, .55), 1.2)
    paint = {"rood": V(.68, .40, .29) * (.8 + .3 * shade), "riet": V(.50, .41, .27) * (.75 + .3 * shade), "donker": V(.20, .205, .22) * (.7 + .6 * shade), "plaat": (V(.42, .42, .42) * .5 + tone * .25) * shade}[name]; paint = paint * .75 + paint.mean() * tone * .25
    old = year < 1945; whole = np.array([p for r, _ in roofs for p in r[0]]); mid = whole.mean(0); q = whole[:, [0, 2]] - mid[[0, 2]]; ax = np.linalg.svd(q, full_matrices=False)[2][0]; span = np.abs(q @ ax).max()
    # The living end of a farm faces the nearest path or canal; the barn end behind it is tarred timber.
    e = [at(road, mid[0] + ax[0] * span * s, mid[2] + ax[1] * span * s, .5) + abs(water(mid[0] + ax[0] * span * s, mid[2] + ax[1] * span * s)) * .3 for s in (-1, 1)]; ax = ax if e[1] < e[0] else -ax
    brick = pick((.42, .28, .23), (.45, .29, .23), (.38, .27, .23)) if old or name == "riet" else pick((.53, .37, .29), (.60, .50, .39), (.48, .32, .26), (.64, .57, .47)); white = home and rng.random() < .09; brick = (.84, .82, .76) if white else brick
    # --- roof planes, with the eaves pushed outwards
    count = collections.Counter()
    for r, n in roofs:
        for ring in r:
            for a, b in zip(ring, np.roll(ring, -1, 0)): count[frozenset((key(a), key(b)))] += 1
    edge = (.42 if name == "riet" else .32) if home else .18; ridge = (.54, .32, .24) if name in ("riet", "rood") else (.13, .13, .14)
    for r, n in roofs:
        flat = n[1] > .985; new = []; R0 = r[0]
        # Direction of travel decides which side is outside.
        turn = np.dot(sum(np.cross(a, b) for a, b in zip(R0, np.roll(R0, -1, 0))), n) > 0; N = len(R0); D = []
        for k in range(N):
            a, b = R0[k], R0[(k + 1) % N]; d = b - a; L = np.linalg.norm(d); d = d / max(L, 1e-6); out = np.cross(d, n) * (1 if turn else -1); D.append((d, out, (.08 if flat else edge) if count[frozenset((key(a), key(b)))] < 2 and L > .05 else 0.0, L))
        for k in range(N):
            (d1, o1, e1, _), (d2, o2, e2, _) = D[k - 1], D[k]; M = np.array([o1, o2, n]); det = np.linalg.det(M)
            if abs(det) > .25: s = np.linalg.solve(M, V(e1, e2, 0))
            else: s = unit(o1 + o2) * max(e1, e2) if e1 and e2 else o1 * e1 + o2 * e2
            new.append(R0[k] + s * min(1, .95 / max(np.linalg.norm(s), 1e-6)))
        up = V(n[0], 0, n[2]) * -1 + V(0, 1, 0) * 1e-3; m.poly([np.array(new)] + r[1:], n, paint if not flat else (.30, .30, .30), kind if not flat else STONE, V(0, 1, 0) if not flat else V(0, 0, 1))
        for k in range(N):
            d, o, ed, L = D[k]; a, b = new[k], new[(k + 1) % N]
            if ed and L > .3: t = .30 if name == "riet" else .17; m.quad([a, b, b - V(0, t, 0), a - V(0, t, 0)], unit(V(o[0], 0, o[2]) + 1e-6), paint * .8 if name == "riet" else (.86, .85, .80) if home else (.30, .27, .22), THATCH if name == "riet" else PLAIN)
            elif home and not flat and L > 1.2 and abs(d[1]) < .08 and key(R0[k]) < key(R0[(k + 1) % N]) and o[1] > .2: m.bar(R0[k] - d * .22 + V(0, .03, 0), R0[(k + 1) % N] + d * .22 + V(0, .03, 0), .30, ridge, PLAIN, .16)
    # --- white boards along a gable, with an ornament on the point; gutters with a pipe under tiles; solar panels
    if home:
        ds = chunk(SMALL, x, z); ends = [r[0][np.argmax(r[0][:, 1])] for r in walls if len(r[0]) in (3, 5, 6, 7) and r[0][:, 1].max() > base + top - .35][:2]
        for p in ends:
            o_ = p - V(mid[0], p[1], mid[2]); o_ = unit(o_) if np.linalg.norm(o_) > .5 else V(1, 0, 0)
            if name == "riet" or old: ds.box(p + o_ * (edge + .03) - V(0, .12, 0), (.09, .85, .09), (.90, .89, .84), PLAIN, [o_, V(0, 1, 0), np.cross(o_, V(0, 1, 0))])
        for r, n in roofs:
            if n[1] > .97 or name == "riet": continue
            lowest = r[0][:, 1].min(); E = [(a, b) for a, b in zip(r[0], np.roll(r[0], -1, 0)) if max(a[1], b[1]) < lowest + .12 and np.linalg.norm(b - a) > 2.5]
            for a, b in E:
                f_ = unit(V(n[0], 0, n[2])) * (edge + .06); ds.bar(a + f_ - V(0, .10, 0), b + f_ - V(0, .10, 0), .13, (.46, .47, .47), PLAIN, .11); c0 = min((a, b), key=lambda q: q[0] + q[2]); f1 = unit(V(n[0], 0, n[2])); ds.bar(V(c0[0], base - .1, c0[2]) + f1 * .10, V(c0[0], a[1] - .12, c0[2]) + f1 * .10, .09, (.46, .47, .47))
            if n[2] < -.1 or name == "riet": continue
            L_ = np.ptp(r[0] @ unit(np.cross(n, V(0, 1, 0)))); u_ = unit(np.cross(V(0, 1, 0), n)); w_ = np.cross(n, u_); H_ = np.ptp(r[0] @ w_)
            if L_ > 5.5 and H_ > 3.2 and rng.random() < (.42 if year > 1965 else .14):
                c1 = r[0].mean(0); k_ = min(int((L_ - 2) / 1.05), 7); rows = 2 if H_ > 4.6 else 1; ds.quad([c1 + n * .10 + u_ * a * k_ * .525 + w_ * b * rows * .82 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], n, (.05, .07, .13), SOLAR, [(0, 0), (k_, 0), (k_, rows), (0, rows)])
    # --- walls with windows and one door
    best = None; W = []
    for r in walls:
        n = normal(r[0]); lo = r[0][:, 1].min(); foot_ = r[0][r[0][:, 1] < lo + .15]
        if len(foot_) < 2: continue
        u = unit(V(n[2], 0, -n[0])); s = r[0] @ u; o = r[0][np.argmin(s)]; o = V(o[0], base, o[2]); L = np.ptp(s); mid_ = r[0].mean(0); out = n
        away = np.dot((mid_ - mid)[[0, 2]], n[[0, 2]])
        if away < 0: out = -n
        ground = lo < base + .6; barn = (old or (name == "riet" and year < 1965)) and home and span > 7.5 and np.dot((mid_ - mid)[[0, 2]], ax) < -.1 * span; W.append([r, out, u, o, L, ground, barn])
        sc = at(road, mid_[0] + out[0] * 3, mid_[2] + out[2] * 3, .5) - (2 if L > 2.4 else -9)
        if ground and not barn and L > 1.6 and (best is None or sc < best[0]): best = (sc, len(W) - 1)
    shutters = old and home and name != "plaat" and rng.random() < .75; D_ = chunk(SMALL, x, z)
    trim = pick((.13, .30, .19), (.13, .30, .19), (.12, .20, .32), (.40, .10, .09)) if home else (.16, .30, .20)
    leaf_ = [(.24, .50, .36), (.30, .46, .66), (.72, .24, .19), (.90, .72, .30), (.50, .64, .62), (.86, .85, .80), (.24, .50, .36), (.62, .40, .26)][(i * 5 + 2) % 8]   # the colour of the front door
    top_ = tuple(min(1., c * 1.16) for c in brick)
    def lintel(pane, s0, s1, y): pane(s0 - .10, s1 + .10, y, y + .21, top_, LINTEL, .02)
    for k, (r, out, u, o, L, ground, barn) in enumerate(W):
        shed = not home; m.poly(r, out, (pick((.15, .13, .11), (.11, .12, .12)) if barn else (.20, .16, .12) if name != "plaat" or i % 3 else (.20, .28, .22)) if shed or barn else brick, TAR if shed or barn else BRICK, V(0, 1, 0))
        ring = [(np.dot(p - o, u), p[1] - base) for p in r[0]]
        def fits(s0, s1, y0, y1, g=.18):
            for px, py in ((s0 - g, y1 + g), (s1 + g, y1 + g), (s0 - g, max(y0, .3)), (s1 + g, max(y0, .3))):
                ins = False
                for (ax_, ay), (bx, by) in zip(ring, ring[1:] + ring[:1]):
                    if (ay > py) != (by > py) and px < (bx - ax_) * (py - ay) / (by - ay) + ax_: ins = not ins
                if not ins: return False
            return True
        def pane(s0, s1, y0, y1, col, kd, off=.035): p = lambda s, y: o + u * s + V(0, y, 0) + out * off; m.quad([p(s0, y0), p(s1, y0), p(s1, y1), p(s0, y1)], out, col, kd, [(0, 0), (1, 0), (1, 1), (0, 1)] if kd != LINTEL else None)
        door = best and best[1] == k; w = 1.15 if old else 1.5; cols = int(L / (2.7 if not barn else 4.5)); 
        if shed: cols = min(cols, 1)
        for j in range(max(cols, 1 if door else 0)):
            s = L * (j + .5) / max(cols, 1); isdoor = door and j == max(cols, 1) // 2
            if ground and isdoor and fits(s - .5, s + .5, 0, 2.15, .1):
                tall = 2.55 if home and fits(s - .5, s + .5, 0, 2.55, .1) else 2.15; pane(s - .5, s + .5, 0, tall, leaf_ if home else trim, DOOR)
                if home:
                    if fits(s - .6, s + .6, 0, tall + .22, .04): lintel(pane, s - .5, s + .5, tall)
                    f0 = o + u * s + out * .5; D_.box(f0 + V(0, .06, 0), (1.5, .14, .9), (.55, .53, .50), STONE, [u, V(0, 1, 0), out], "y"); lamp_ = o + u * (s + .82) + out * .12; D_.box(lamp_ + V(0, 1.95, 0), (.16, .26, .18), (.95, .82, .50), PLAIN, [u, V(0, 1, 0), out]); D_.box(lamp_ + V(0, 2.11, 0), (.22, .06, .24), DARK, PLAIN, [u, V(0, 1, 0), out]); DOORS.append((f0, out, i)); WREATHS.append([round(float(q), 2) for q in (*(o + u * s + out * .09 + V(0, 1.55, 0)), math.atan2(-out[0], -out[2]))])
                    # A letter box beside the path, and with one in three a bench against the wall.
                    lb = f0 + out * 1.5 + u * 1.05; D_.box(lb + V(0, .50, 0), (.07, 1.0, .07), DARK, PLAIN, [u, V(0, 1, 0), out]); D_.box(lb + V(0, 1.10, 0), (.26, .30, .38), [(.16, .30, .22), (.52, .13, .10), (.14, .20, .34)][i % 3], PLAIN, [u, V(0, 1, 0), out])
                    if i % 3 == 0 and s > 3.2:
                        b0 = o + u * (s - 2.1) + out * .34
                        for q in (-.55, .55): D_.box(b0 + u * q + V(0, .22, 0), (.07, .44, .40), DARK, PLAIN, [u, V(0, 1, 0), out])
                        D_.box(b0 + V(0, .46, 0), (1.45, .06, .44), (.44, .33, .22), PLANKS, [u, V(0, 1, 0), out]); D_.box(b0 + V(0, .80, 0) - out * .20, (1.45, .34, .05), (.44, .33, .22), PLANKS, [u, V(0, 1, 0), out])
                    LAMPS.append([round(float(q), 1) for q in lamp_ + V(0, 1.95, 0)] + [1])
            elif ground and barn and L > 5 and j == cols // 2 and fits(s - 1.5, s + 1.5, 0, 2.7, .1): pane(s - 1.5, s + 1.5, 0, 2.7, trim, GATE)
            elif ground and not (shed and k % 3) and fits(s - w / 2, s + w / 2, .85, 2.2):
                pane(s - w / 2, s + w / 2, .85, 2.2, (.90, .89, .85) if not barn else (.16, .14, .12), WINDOW)
                if home and not barn:
                    if fits(s - w / 2 - .1, s + w / 2 + .1, .85, 2.42, .04): lintel(pane, s - w / 2, s + w / 2, 2.2)
                    D_.box(o + u * s + V(0, .80, 0) + out * .07, (w + .16, .08, .16), (.58, .56, .52), PLAIN, [u, V(0, 1, 0), out], "z")
                    if shutters and L / max(cols, 1) > w + 1.15:
                        for t in (-1, 1):
                            c_ = s + t * (w / 2 + .32)
                            if fits(c_ - .27, c_ + .27, .85, 2.2, .04): pane(c_ - .27, c_ + .27, .84, 2.21, trim, SHUTTER, .06)
            if home and fits(s - .5, s + .5, 3.35, 4.5): pane(s - .5, s + .5, 3.35, 4.5, (.90, .89, .85), WINDOW); lintel(pane, s - .5, s + .5, 4.5) if fits(s - .6, s + .6, 3.35, 4.72, .04) and not barn else 0; D_.box(o + u * s + V(0, 3.31, 0) + out * .06, (1.12, .07, .13), (.58, .56, .52), PLAIN, [u, V(0, 1, 0), out], 'z')
        if home and cols % 2 == 0 and fits(L / 2 - .5, L / 2 + .5, 3.35, 4.5) and L < 9: pane(L / 2 - .5, L / 2 + .5, 3.35, 4.5, (.90, .89, .85), WINDOW)
    if home and name != "plaat" and top > 5:
        hi = whole[whole[:, 1] > whole[:, 1].max() - .25]; t = hi[np.argmax((hi[:, [0, 2]] - mid[[0, 2]]) @ ax)]; t = t + (V(mid[0], t[1], mid[2]) - t) * .22; m.box(t + V(0, .25, 0), (.62, 1.5, .62), brick, BRICK, [V(ax[0], 0, ax[1]), V(0, 1, 0), V(-ax[1], 0, ax[0])]); m.box(t + V(0, 1.03, 0), (.74, .10, .74), (.30, .28, .26)); SMOKE.append([round(float(q), 1) for q in t + V(0, 1.35, 0)])
        for q in (-.15, .15): m.tube([tuple(t + V(ax[0] * q, 1.06, ax[1] * q)), tuple(t + V(ax[0] * q, 1.34, ax[1] * q))], [.095, .075], (.55, .27, .17), 7)
    STAT[name] += 1; return True
DARK = (.19, .16, .13)
STAT = collections.Counter(); LAMPS = []; DOORS = []; SMOKE = []; WREATHS = []
def simple(h):
    x, z, yaw, w, l = h[:5]; m = chunk(BIG, x, z); u, v = V(math.sin(yaw), 0, math.cos(yaw)), V(math.cos(yaw), 0, -math.sin(yaw)); o = V(x, max(land(x, z), .35), z); e = min(2.2, w * .7); t = e + min(w * .38, 1.6); q = lambda a, y, b: o + u * a + V(0, y, 0) + v * b; col = pick((.15, .13, .11), (.22, .17, .12), (.17, .25, .19)); rc = pick((.42, .20, .13), (.24, .24, .25), (.36, .36, .35))
    for s in (-1, 1):
        m.quad([q(-l / 2, -.4, s * w / 2), q(l / 2, -.4, s * w / 2), q(l / 2, e, s * w / 2), q(-l / 2, e, s * w / 2)], v * s, col, TAR); m.poly([np.array([q(s * l / 2, -.4, -w / 2), q(s * l / 2, -.4, w / 2), q(s * l / 2, e, w / 2), q(s * l / 2, t, 0), q(s * l / 2, e, -w / 2)])], u * s, col, TAR, V(0, 1, 0))
        n = unit(v * s * (t - e) + V(0, w / 2, 0)); m.quad([q(-l / 2 - .15, e - .08, s * (w / 2 + .15)), q(l / 2 + .15, e - .08, s * (w / 2 + .15)), q(l / 2 + .15, t, 0), q(-l / 2 - .15, t, 0)], n, rc, SHEET)
RAW = load("bag3d"); done = 0
if NAME == "belt": import nieuwbouw; nieuwbouw.add(MAP["houses"], RAW, OX, OY); json.dump(MAP, open(os.path.join(OUT, "map.json"), "w"), separators=(",", ":"))
for i, h in enumerate(MAP["houses"]):
    r = RAW.get(h[5] if len(h) > 5 else ""); key_ = h[5] if len(h) > 5 else ""
    if r and r.get("f") and r["a"]["b3_dak_type"] != "unknown":
        if key_ not in STAT: STAT[key_] = 1; done += house(h, r, i)
    else: simple(h)
print("huizen met echte vorm", done, "eenvoudige schuren", len(MAP["houses"]) - done, {k: v for k, v in STAT.items() if not k.startswith("NL")})

# ---------------------------------------------------------------- bridges
WHITE, WOOD, DARK = (.86, .85, .80), (.40, .34, .27), (.19, .16, .13)
def local(b): u, v = V(math.sin(b[2]), 0, math.cos(b[2])), V(math.cos(b[2]), 0, -math.sin(b[2])); return lambda a, y, s: V(b[0], 0, b[1]) + u * a + V(0, y, 0) + v * s
REACH = {"path": 2.4, "pier": 1.0, "foot": 4.0, "road": 9.0, "draw": 8.0}
def hump(b, a):
    """The footbridges of Giethoorn are high in the middle, so that a loaded punt fits under them."""
    if NAME != "giethoorn" or b[6] not in ("path", "foot"): return 0.
    return min(.075 * b[3], .55) * max(0., 1 - (2 * a / b[3]) ** 2)
DRAWS = []
def bridge(b):
    kind, L, w, D = b[6], b[3], b[4], b[5]; m = chunk(BIG, b[0], b[1]); q = local(b); ax = [q(0, 0, 1) - q(0, 0, 0), V(0, 1, 0), q(1, 0, 0) - q(0, 0, 0)]; h = L / 2; low = kind == "road" and D < 1.6; re = REACH[kind] if not low else 3.0; wide = kind in ("road", "draw")
    top, tk = ((.27, .265, .26), STONE) if wide else ((.33, .27, .21) if kind == "foot" else (.50, .46, .40), PLANKS)
    arched = hump(b, 0) > 0; N = max(6, round(L / .8)); cuts = [(-h + L * k / N, -h + L * (k + 1) / N) for k in range(N)] if arched else []; Y = lambda a: D + hump(b, min(max(a, -h), h))
    still = m; leaf = None
    if kind == "draw":                                                       # the leaf goes up: its own mesh, from the posts to the other abutment
        sd_ = b[7]; leaf = Mesh(); hinge, free = sd_ * 5.9, -sd_ * 5.0
        leaf.box(q((hinge + free) / 2, D - .06, 0), (w, .12, 10.9), top, tk, ax)
        for a0, a1 in ((sd_ * h, hinge), (free, -sd_ * h)): m.box(q((a0 + a1) / 2, D - .06, 0), (w, .12, abs(a1 - a0)), top, tk, ax)
    elif not arched: m.box(q(0, D - .06, 0), (w, .12, L), top, tk, ax)
    for a, e in cuts:
        n = unit(np.cross(q(e, Y(e), w / 2) - q(a, Y(a), w / 2), q(a, Y(a), -w / 2) - q(a, Y(a), w / 2))); n = n if n[1] > 0 else -n
        m.quad([q(a, Y(a), -w / 2), q(a, Y(a), w / 2), q(e, Y(e), w / 2), q(e, Y(e), -w / 2)], n, top, tk); m.quad([q(a, Y(a) - .12, -w / 2), q(a, Y(a) - .12, w / 2), q(e, Y(e) - .12, w / 2), q(e, Y(e) - .12, -w / 2)], -n, DARK, tk)
    for s in (-1, 1):                                                       # slope down to the bank, with grassy sides under a road
        e = q(s * (h + re), 0, 0); g = max(land(e[0], e[2]), .3) + .04; n = unit(np.cross(q(s * h, D, w / 2) - q(s * h, D, -w / 2), q(s * (h + re), g, 0) - q(s * h, D, 0))); n = n if n[1] > 0 else -n
        m.quad([q(s * h, D, -w / 2), q(s * h, D, w / 2), q(s * (h + re), g, w / 2), q(s * (h + re), g, -w / 2)], n, top, tk)
        for t in (-1, 1):
            if wide: m.quad([q(s * h, D, t * w / 2), q(s * (h + re), g, t * w / 2), q(s * (h + re), g - .3, t * (w / 2 + .2)), q(s * h, -.2, t * (w / 2 + (D * .9 if D > 1.6 else .4)))], unit(ax[0] * t + V(0, .8, 0)), (.36, .50, .20), LEAF)
            else: m.quad([q(s * h, D, t * w / 2), q(s * (h + re), g, t * w / 2), q(s * (h + re), g - .3, t * w / 2), q(s * h, D - .35, t * w / 2)], ax[0] * t, DARK if kind == "foot" else WHITE)
    def rail(a0, a1, tall, rows, col=WHITE, gap=1.9, off=.06, th=.07):
        for t in (-1, 1):
            n = max(1, round(abs(a1 - a0) / gap)); z = t * (w / 2 + off)
            for k in range(n + 1): p = a0 + (a1 - a0) * k / n; m.bar(q(p, Y(p) - .2, z), q(p, Y(p) + tall, z), th, col)
            for y in rows:
                for c0, c1 in cuts or [(a0, a1)]: m.bar(q(c0 - .05, Y(c0) + y, z), q(c1 + .05, Y(c1) + y, z), th, col, PLAIN, th * 1.4)
    def slope_rail(s, tall, col=WHITE):                                      # the railing follows the slope and turns outwards at the end
        for t in (-1, 1): a, e = q(s * h, D, t * (w / 2 + .06)), q(s * (h + re * .8), D + (.45 - D) * .8, t * (w / 2 + .28)); m.bar(a + V(0, tall, 0), e + V(0, tall, 0), .07, col); m.bar(a + V(0, tall * .5, 0), e + V(0, tall * .5, 0), .06, col); m.bar(e - V(0, .4, 0), e + V(0, tall + .05, 0), .10, col)
    piles = lambda a, col=DARK: [m.bar(q(a, -1.2, t * w * .42), q(a, D - .1, t * w * .42), .20, col) for t in (-1, 1)] + [m.bar(q(a, D - .24, -w * .55), q(a, D - .24, w * .55), .16, col)]
    if kind == "path":
        rail(-h, h, .92, (.90, .48), th=.065); [slope_rail(s, .9) for s in (-1, 1)]
        for t in (-1, 1): [m.bar(q(c0, Y(c0) - .12, t * (w / 2 + .03)), q(c1, Y(c1) - .12, t * (w / 2 + .03)), .10, WHITE, PLAIN, .26) for c0, c1 in cuts or [(-h, h)]]
        piles(-h + .4); piles(h - .4)
    elif kind == "foot":
        pale = (.76, .74, .68); rail(-h, h, 1.0, (.98, .55), pale); [slope_rail(s, .95, pale) for s in (-1, 1)]
        for t in (-1, 1): [m.bar(q(c0, Y(c0) - .22, t * w * .42), q(c1, Y(c1) - .22, t * w * .42), .16, DARK, PLAIN, .30) for c0, c1 in cuts or [(-h, h)]]
        [piles(a) for a in (-h + .5, -h + 2.2, h - 2.2, h - .5)]
    elif kind == "pier": [piles(a) for a in np.linspace(-h + .5, h - .5, 6)]
    else:
        for t in (-1, 1) if leaf else ():
            for a0, a1, m in ((sd_ * h, hinge, still), (hinge, free, leaf), (free, -sd_ * h, still)): m.bar(q(a0, D - .16, t * w / 2), q(a1, D - .16, t * w / 2), .22, (.10, .10, .10), PLAIN, .42)
        m = still
        for t in (-1, 1) if not leaf else (): m.bar(q(-h, D - .16, t * w / 2), q(h, D - .16, t * w / 2), .22, WHITE if kind == "road" else (.10, .10, .10), PLAIN, .42)
        for s in (-1, 1):                                                    # brick abutments with a pale coping
            if low: break
            a = s * (h - .4) if kind == "road" else s * min(h - .5, 5.4); m.box(q(a, D / 2 - .75, 0), (w + .5, D + 1.0, .9), (.40, .30, .26), BRICK, ax); m.box(q(a, D - .20, 0), (w + .62, .12, 1.0), (.62, .60, .56), STONE, ax)
            for t in (-1, 1): m.bar(q(a - s * .62, -1.2, t * (w / 2 + .1)), q(a - s * .62, 1.5, t * (w / 2 + .1)), .26, DARK)
        if leaf:
            for a0, a1, m in ((sd_ * h, hinge, still), (hinge, free, leaf), (free, -sd_ * h, still)): rail(a0, a1, 1.0, (.98, .52), th=.08)
            m = still
        else: rail(-h, h, .85, (.83, .42), th=.09)
        if not low: [slope_rail(s, .9) for s in (-1, 1)]
    if kind == "draw":                                                       # drawbridge: dark posts, green balance beams, rods down to the leaf
        beam, rods = Mesh(), Mesh(); s = b[7]; ap, tip, y = s * 5.9, -s * .7, D + 5.2; green, post = (.52, .64, .58), (.09, .11, .10); half = w / 2 + .16
        for t in (-1, 1):
            z = t * half; m.bar(q(ap, -.2, z), q(ap, y, z), .34, post); m.bar(q(ap + s * 1.5, D - .1, z), q(ap, y - 1.7, z), .20, post); beam.bar(q(ap + s * 4.2, y - .28, z), q(tip, y + .22, z), .24, green, PLAIN, .42); rods.bar(q(tip, y + .15, z), q(tip, D, z), .06, green)
        m.bar(q(ap, y - .25, -half), q(ap, y - .25, half), .34, post, PLAIN, .40); beam.box(q(ap + s * 3.7, y - .25, 0), (w + .6, .46, .9), green, PLAIN, ax); beam.bar(q(tip, y + .22, -half), q(tip, y + .22, half), .16, green)
        low_, up_ = q(ap, D, 0), q(ap, y, 0); DRAWS.append(dict(at=[b[0], b[1]], leaf=[round(float(c), 3) for c in low_], beam=[round(float(c), 3) for c in up_], axis=[round(float(c), 4) for c in ax[0]], side=s, arm=6.6, parts=(leaf, beam, rods)))
[bridge(b) for b in MAP["bridges"]]

# ---------------------------------------------------------------- jetties, benches, bollards, lamps
def minrect(pts):
    p = np.array(pts); best = None
    for a, b in zip(p, np.roll(p, -1, 0)):
        n = np.hypot(*(b - a))
        if n < .3: continue
        u = (b - a) / n; v = np.array([-u[1], u[0]]); s, t = p @ u, p @ v; A = np.ptp(s) * np.ptp(t)
        if best is None or A < best[0]: best = (A, u * (s.max() + s.min()) / 2 + v * (t.max() + t.min()) / 2, u, np.ptp(s), np.ptp(t))
    return best
BLOCK, jet = [], 0                                                          # x, z, yaw, width, length, top: low things that stop the boat
for f in live(load("bgt_kunstwerkdeel_vlak")):
    if "steiger" not in str(f["properties"]): continue
    g = f["geometry"]
    for p in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
        r = np.array([[q[0] - OX, OY - q[1]] for q in p[0][:-1]]); m2 = r.mean(0)
        if not (-930 < m2[0] < 1430 and -630 < m2[1] < 930) or len(r) < 3: continue
        dense = np.vstack([a + (b - a) * t for a, b in zip(r, np.roll(r, -1, 0)) for t in np.linspace(0, 1, 6)[:-1]])
        if min(to_route(*q) for q in dense) < 3.6: continue
        m = chunk(SMALL, *m2); y = .52; A, mid, u, a, b = minrect(r); jet += 1; tint = V(.42, .37, .30) * rng.uniform(.8, 1.15)
        m.poly([np.array([[q[0], y, q[1]] for q in r])], V(0, 1, 0), tint, PLANKS, V(u[0], 0, u[1]) if a > b else V(-u[1], 0, u[0])); area = abs(area2(r)) / 2
        for p0, p1 in zip(r, np.roll(r, -1, 0)):
            L = np.hypot(*(p1 - p0)); o = V(-(p1 - p0)[1], 0, (p1 - p0)[0]); o = unit(o) if L > 0 else V(1, 0, 0); q3 = lambda q, h: V(q[0], h, q[1]); o = o if np.dot(o[[0, 2]], (p0 + p1) / 2 - m2) > 0 else -o; m.quad([q3(p0, y), q3(p1, y), q3(p1, y - .2), q3(p0, y - .2)], o, tint * .6)
            for t in np.arange(.2, L, 2.6):
                q = p0 + (p1 - p0) * t / L
                if water(*q) < -.2: m.bar(V(q[0], -1.2, q[1]), V(q[0], y + .12, q[1]), .16, DARK)
        if area / max(A, .1) > .72 and water(*m2) < 0: u, a, b = (u, a, b) if a > b else (np.array([-u[1], u[0]]), b, a); BLOCK.append([round(float(mid[0]), 1), round(float(mid[1]), 1), round(math.atan2(u[0], u[1]), 3), round(float(b), 1), round(float(a), 1), .62])
pts = lambda n, w: [(f["geometry"]["coordinates"][0] - OX, OY - f["geometry"]["coordinates"][1]) for f in live(load(n)) if w in str(f["properties"])]; box_in = lambda q: -940 < q[0] < 1440 and -640 < q[1] < 940
for x, z in filter(box_in, pts("bgt_straatmeubilair", "bolder")): y = max(land(x, z), .2); chunk(SMALL, x, z).tube([(x, y - .3, z), (x, y + .42, z), (x, y + .5, z)], [.09, .09, .12], DARK, 7)
def bench(x, z, table=False):
    m = chunk(SMALL, x, z); y = land(x, z); g = np.array([water(x + 1, z) - water(x - 1, z), water(x, z + 1) - water(x, z - 1)]); a = math.atan2(-g[0], -g[1]); f = V(math.sin(a), 0, math.cos(a)); s = V(f[2], 0, -f[0]); o = V(x, y, z); A = [s, V(0, 1, 0), f]
    if table: m.box(o + V(0, .74, 0), (1.8, .06, .75), WOOD, PLANKS, A); [m.box(o + f * t * .7 + V(0, .44, 0), (1.8, .05, .26), WOOD, PLANKS, A) for t in (-1, 1)]; [m.box(o + s * t * .6 + V(0, .36, 0), (.08, .72, 1.3), DARK, PLAIN, A) for t in (-1, 1)]
    else: m.box(o + V(0, .45, 0), (1.7, .06, .42), WOOD, PLANKS, A); m.box(o - f * .24 + V(0, .75, 0), (1.7, .34, .05), WOOD, PLANKS, A); [m.box(o + s * t * .7 + V(0, .3, -.0), (.08, .6, .4), DARK, PLAIN, A) for t in (-1, 1)]
[bench(*q) for q in filter(box_in, pts("bgt_straatmeubilair", "'bank'"))]; [bench(*q, True) for q in filter(box_in, pts("bgt_straatmeubilair", "picknicktafel"))]
for x, z in filter(box_in, pts("bgt_paal", "lichtmast")): m = chunk(SMALL, x, z); y = land(x, z); m.tube([(x, y, z), (x, y + 4.2, z)], [.06, .04], (.12, .20, .16), 6); m.box((x, y + 4.3, z), (.34, .26, .34), (.92, .90, .78)); LAMPS.append([round(float(q), 1) for q in (x, y + 4.3, z)] + [0])

# ---------------------------------------------------------------- timber bank along the drawn water line
LEVEL = -.55; seg = {}; ny, nx = c.shape
for j in range(ny - 1):
    row = c[j:j + 2] - LEVEL
    for i in np.nonzero(((row[0, :-1] > 0).astype(int) + (row[0, 1:] > 0) + (row[1, 1:] > 0) + (row[1, :-1] > 0)) % 4 != 0)[0]:
        if not hard[j:j + 2, i:i + 2].any(): continue
        v = [row[0, i], row[0, i + 1], row[1, i + 1], row[1, i]]; cr = []
        for k, (a, b, nm) in enumerate((((0, 0), (1, 0), (j, i, 0)), ((1, 0), (1, 1), (j, i + 1, 1)), ((0, 1), (1, 1), (j + 1, i, 0)), ((0, 0), (0, 1), (j, i, 1)))):
            p, q = [(0, 1), (1, 2), (3, 2), (0, 3)][k]; va, vb = v[p], v[q]
            if (va > 0) != (vb > 0): t = va / (va - vb); cr.append((nm, (X0 + 2 * (i + a[0] + (b[0] - a[0]) * t), Z0 + 2 * (j + a[1] + (b[1] - a[1]) * t))))
        for e, f in zip(cr[::2], cr[1::2]):
            for a, b in ((e, f), (f, e)): seg.setdefault(a[0], [a[1], []])[1].append(b[0])
left = set(seg); lines = []
while left:
    s = next((k for k in left if len([n for n in seg[k][1] if n in left]) < 2), None) or next(iter(left)); L = [s]; left.discard(s)
    while True:
        n = next((n for n in seg[L[-1]][1] if n in left), None)
        if n is None: break
        L.append(n); left.discard(n)
    closed = L[0] in seg[L[-1]][1] and len(L) > 4; lines.append(np.array([seg[k][0] for k in L] + ([seg[L[0]][0]] if closed else [])))
BANK, MOOR = [], []; bridges = [(b, local(b)) for b in MAP["bridges"]]
for L in lines:
    if len(L) < 3: continue
    for _ in range(2): L[1:-1] = L[1:-1] * .5 + (L[:-2] + L[2:]) * .25
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; n = max(1, round(s[-1] / 2)); t = np.linspace(0, s[-1], n + 1); Q = np.stack([np.interp(t, s, L[:, 0]), np.interp(t, s, L[:, 1])], 1); last = -9
    for k, (a, b) in enumerate(zip(Q, Q[1:])):
        m2 = (a + b) / 2; d = b - a; l = np.hypot(*d)
        if l < .3: continue
        o = np.array([-d[1], d[0]]) / l
        if water(*(m2 + o * .8)) > water(*(m2 - o * .8)): o = -o
        BANK.append([round(float(m2[0]), 2), round(float(m2[1]), 2), round(math.atan2(o[0], o[1]), 3), round(float(l) / 2, 3)])
        q = m2 + o * 1.15; clear = to_route(*q)
        if k - last > 4 and rng.random() < .08 and clear > 4.3 and water(*(m2 + o * 3.2)) < -1.0 and all(math.hypot(q[0] - b_[0], q[1] - b_[1]) > b_[3] / 2 + 4 for b_ in MAP["bridges"]) and all(math.hypot(q[0] - w[0], q[1] - w[1]) > w[4] / 2 + 3.5 for w in BLOCK):
            yaw = math.atan2(d[0], d[1]) + (math.pi if rng.random() < .5 else 0); MOOR.append([round(float(q[0]), 2), round(float(q[1]), 2), round(yaw, 3), int(rng.integers(3))]); BLOCK.append([*MOOR[-1][:3], 1.9, 5.4, .8]); last = k
if NAME == "zwartsluis":                                                     # the water before the lock lies lower: nothing moored there
    by_lock = lambda q: 88 < q[1] < 262 and -335 < q[0] < -225; MOOR = [q for q in MOOR if not by_lock(q)]; BLOCK = [q for q in BLOCK if not (q[5] == .8 and by_lock(q))]
print("beschoeiing %d m, steigers %d, boten %d, blokken %d" % (sum(b[3] * 2 for b in BANK), jet, len(MOOR), len(BLOCK)))

# ---------------------------------------------------------------- paths, and the network that people follow
def deck(x, z):
    """Height of a bridge at a point, or None; and the point moved onto the middle of a narrow one."""
    for b, q in bridges:
        u, v = np.array([math.sin(b[2]), math.cos(b[2])]), np.array([math.cos(b[2]), -math.sin(b[2])]); r = np.array([x - b[0], z - b[1]]); a, s = r @ u, r @ v; low = b[6] == "road" and b[5] < 1.6; re = 3.0 if low else REACH[b[6]]
        if abs(a) > b[3] / 2 + re or abs(s) > max(b[4] / 2, 1.1) + 1.2: continue
        k = min(max((b[3] / 2 + re - abs(a)) / re, 0), 1); e = b[5] * k + .42 * (1 - k) + hump(b, a); lim = max(b[4] / 2 - .55, .15); s2 = s + (min(max(s, -lim), lim) - s) * min(1, k * 1.6); p = np.array(b[:2]) + u * a + v * s2; return e, p
    return None
NODES, EDGES, idx = [], [], {}; strips = 0
def node(p):
    k = (round(p[0] * 2), round(p[2] * 2))
    if k not in idx: idx[k] = len(NODES); NODES.append([])
    return idx[k]
def curb(a, b, half):
    """The shader needs to know where the edge of a path is: half the width (dm) sits in steps of 8 in the second number."""
    c = 8. * round(half * 10); return [(a, c - half), (a, c + half), (b, c + half), (b, c - half)]
def run(p3, narrow, use):
    global strips
    if len(p3) < 3: return
    p3 = np.array(p3); s = np.r_[0, np.cumsum(np.hypot(np.diff(p3[:, 0]), np.diff(p3[:, 2])))]; y = np.array([max(p3[:, 1] - .30 * np.abs(s - t)) for t in s]); y = np.maximum(p3[:, 1], y); p3[:, 1] = y
    if narrow:
        half = .8 if use == "voet" else 1.0; D = np.gradient(p3[:, [0, 2]], axis=0); D /= np.maximum(np.hypot(*D.T), 1e-6)[:, None]; S_ = np.stack([-D[:, 1], 0 * D[:, 0], D[:, 0]], 1); g = (.50, .485, .45)
        for k in range(len(p3) - 1):
            a, b = p3[k], p3[k + 1]; m = chunk(SMALL, a[0], a[2]); h = V(0, .05, 0); l, r, r2, l2 = a - S_[k] * half + h, a + S_[k] * half + h, b + S_[k + 1] * half + h, b - S_[k + 1] * half + h
            if deck(a[0], a[2]) and deck(b[0], b[2]): continue
            m.quad([l, r, r2, l2], V(0, 1, 0), g, CLINKER, curb(s[k], s[k + 1], half)); strips += 1
            if max(a[1] - land(a[0], a[2]), b[1] - land(b[0], b[2])) > .12:
                for e, f, o, o2 in ((l, l2, -S_[k], -S_[k + 1]), (r, r2, S_[k], S_[k + 1])): de, df = e[1] - land(e[0], e[2]) + .2, f[1] - land(f[0], f[2]) + .2; m.quad([e, f, f + o2 * df * .9 - V(0, df, 0), e + o * de * .9 - V(0, de, 0)], unit(o + V(0, 1.1, 0)), (.40, .55, .22), LEAF)
    e = len(EDGES); EDGES.append([[round(float(v), 2) for v in q] for q in p3]); NODES[node(p3[0])].append([e, 0]); NODES[node(p3[-1])].append([e, 1])
for f in load("wegdeel_hartlijn"):
    g = f["geometry"]; pr = f["properties"]; use = "voet" if "voet" in pr["hoofdverkeersgebruik"] else "fiets" if "fiets" in pr["hoofdverkeersgebruik"] else "weg"; thin = pr["verhardingsbreedteklasse"] == "< 2 meter"
    for l in ([g["coordinates"]] if g["type"] == "LineString" else g["coordinates"]):
        q = np.array([[p[0] - OX, OY - p[1]] for p in l]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; n = max(2, round(s[-1] / 2)); t = np.linspace(0, s[-1], n + 1); q = np.stack([np.interp(t, s, q[:, 0]), np.interp(t, s, q[:, 1])], 1); cur = []
        for x, z in q:
            ok = -935 < x < 1435 and -635 < z < 935; dk = deck(x, z) if ok else None
            if dk: e, p = dk; cur.append([p[0], max(e, land(*p)), p[1]]); continue
            if ok and -2.5 < water(x, z) < 1.3:                             # the two maps differ a little: keep the path off the water
                for _ in range(6):
                    gr = np.array([water(x + 1, z) - water(x - 1, z), water(x, z + 1) - water(x, z - 1)]); gr = gr / max(np.hypot(*gr), 1e-6)
                    if water(x, z) >= 1.3: break
                    x, z = x + gr[0] * .5, z + gr[1] * .5
            if ok and water(x, z) > .5: cur.append([x, land(x, z), z])
            else: run(cur, thin, use); cur = []
        run(cur, thin, use)
WALK = {(round(p[0]), round(p[2])) for e in EDGES for p in e}; NEAR = {(a + i, b + j) for a, b in WALK for i in (-1, 0, 1) for j in (-1, 0, 1)}; TREES = []
for x, z, h in load("trees"):
    if not (-945 < x < 1445 and -645 < z < 945): continue
    g = np.array([water(x + 1, z) - water(x - 1, z), water(x, z + 1) - water(x, z - 1)]); g = g / max(np.hypot(*g), 1e-6)
    for _ in range(8):                                                      # crowns hang over the water, trunks do not stand in it
        if water(x, z) > .8: break
        x, z = x + g[0] * .5, z + g[1] * .5
    if water(x, z) < .5 or at(road, x, z, .5) < .4 or (round(x), round(z)) in NEAR or to_route(x, z) < 4.8: continue
    if any(abs((x - b[0]) * math.sin(b[2]) + (z - b[1]) * math.cos(b[2])) < b[3] / 2 + 6 and abs((x - b[0]) * math.cos(b[2]) - (z - b[1]) * math.sin(b[2])) < b[4] / 2 + 1.5 for b in MAP["bridges"]): continue
    TREES.append([round(x, 1), round(z, 1), h])
print("looplijnen", len(EDGES), "padstukken", strips, "bomen", len(TREES))

# ---------------------------------------------------------------- gardens, meadows and reed land
from build_cover import cover
COVER, homes = cover(sd, c, road, MAP, H), [h for h in MAP["houses"] if h[3] * h[4] > 48]
cov = lambda x, z, k: at(COVER[..., k], x, z, 2); GREEN = collections.defaultdict(list); grng = np.random.default_rng(23)
HOUSES = np.array([[h[0], h[1], math.sin(h[2]), math.cos(h[2]), h[3] / 2, h[4] / 2] for h in MAP["houses"]])
def in_house(x, z, g):
    r = np.array([x, z]) - HOUSES[:, :2]; a = np.abs(r[:, 0] * HOUSES[:, 2] + r[:, 1] * HOUSES[:, 3]); b = np.abs(r[:, 0] * HOUSES[:, 3] - r[:, 1] * HOUSES[:, 2]); return bool(((a < HOUSES[:, 5] + g) & (b < HOUSES[:, 4] + g)).any())
TAKEN = {}; lanes = 0
def free(x, z, gap, house=.45):
    if not (-940 < x < 1440 and -640 < z < 940) or water(x, z) < .75 or at(road, x, z, .5) < .55 or in_house(x, z, house) or to_route(x, z) < 4.4: return False
    if (round(x), round(z)) in WALK or any(abs((x - b[0]) * math.sin(b[2]) + (z - b[1]) * math.cos(b[2])) < b[3] / 2 + 5 and abs((x - b[0]) * math.cos(b[2]) - (z - b[1]) * math.sin(b[2])) < b[4] / 2 + 1.0 for b in MAP["bridges"]): return False
    i, j = int(x // 4), int(z // 4); return all(math.hypot(x - q[0], z - q[1]) > max(gap, q[2]) for a in (-1, 0, 1) for b in (-1, 0, 1) for q in TAKEN.get((i + a, j + b), ()))
def put(kind, x, z, yaw=0., size=1., gap=.6):
    TAKEN.setdefault((int(x // 4), int(z // 4)), []).append((x, z, gap)); GREEN[kind].append([round(float(x), 2), round(float(z), 2), round(float(yaw), 2), round(float(size), 2)])
# A brick path from every front door to the road, and what stands against the wall beside it.
for f0, out, i in DOORS:
    m = chunk(SMALL, f0[0], f0[2]); p = f0 + out * .4; line = [p]; good = False; o2 = out[[0, 2]]
    for k in range(18):
        q = line[-1] + out * .8
        if water(q[0], q[2]) < 1.0 or in_house(q[0], q[2], -.1) and k > 1: break
        line.append(q)
        if at(road, q[0], q[2], .5) < .15: good = True; break
    if not good: line = line[:4]
    sd_ = V(out[2], 0, -out[0]); line = [V(q[0], land(q[0], q[2]) + .045, q[2]) for q in line]
    for k, (a, b) in enumerate(zip(line, line[1:])): m.quad([a - sd_ * .6, a + sd_ * .6, b + sd_ * .6, b - sd_ * .6], V(0, 1, 0), (.46, .36, .31), CLINKER, curb(k * .8, k * .8 + .8, .6)); TAKEN.setdefault((int(b[0] // 4), int(b[2] // 4)), []).append((b[0], b[2], 1.1)); lanes += 1
    wall = f0 - out * .5; A_ = [sd_, V(0, 1, 0), out]; g_ = land(f0[0], f0[2]); r_ = grng.random()
    if r_ < .45:                                                           # wheelie bins
        for t in range(1 + int(r_ * 5)): c_ = wall + sd_ * (1.75 + t * .68) + out * .42; m.box(V(c_[0], g_ + .52, c_[2]), (.52, .95, .58), ((.16, .18, .19), (.13, .26, .16), (.14, .24, .38))[t % 3], PLAIN, A_); m.box(V(c_[0], g_ + 1.03, c_[2]) + out * .03, (.56, .08, .66), ((.10, .11, .12), (.10, .20, .12), (.72, .42, .10))[t % 3], PLAIN, A_)
    elif r_ < .8: c_ = wall + sd_ * 2.5 + out * .30; m.box(V(c_[0], g_ + .33, c_[2]), (1.9, .62, .5), (.52, .40, .27), LOGS, A_); m.box(V(c_[0], g_ + .67, c_[2]), (2.1, .06, .66), (.20, .17, .13), PLAIN, A_)
print("voordeuren", len(DOORS), "tuinpadstukken", lanes)
for h in homes:
    x0, z0, yaw, w, l = h[:5]; u, v = np.array([math.sin(yaw), math.cos(yaw)]), np.array([math.cos(yaw), -math.sin(yaw)]); C0 = np.array([x0, z0]); wet = -np.array([water(x0 + 2, z0) - water(x0 - 2, z0), water(x0, z0 + 2) - water(x0, z0 - 2)]); wet = wet / max(np.hypot(*wet), 1e-6); far = water(x0, z0)
    style = grng.choice(["hedge", "hedge", "picket", "low"]); bloom = grng.choice(["hydrangea0", "hydrangea1", "hydrangea2", "rose", "lavender"], 2, replace=False)
    # Beds along the walls: runs of the same plant, with gaps for doors.
    for p, d, n, L in ((C0 + v * (w / 2 + .85), u, v, l), (C0 - v * (w / 2 + .85), u, -v, l), (C0 + u * (l / 2 + .85), v, u, w), (C0 - u * (l / 2 + .85), v, -u, w)):
        s = -L / 2 + .8; kind = grng.choice(bloom); run_ = grng.random() < .7
        while s < L / 2 - .6:
            q = p + d * s
            if run_ and free(*q, .7, .3): put(kind, *q, grng.uniform(0, 6.3), grng.uniform(.75, 1.15), .7)
            s += grng.uniform(.95, 1.35)
            if grng.random() < .16: s += 1.6; run_ = not run_; kind = grng.choice(bloom)
    # Hedge or fence on both sides of the plot, from beside the house down to the water.
    side = np.array([-wet[1], wet[0]]); half = abs(u @ side) * l / 2 + abs(v @ side) * w / 2; deep = abs(u @ wet) * l / 2 + abs(v @ wet) * w / 2
    if far < 34:
        for sg in (-1, 1):
            if grng.random() < .2: continue
            off = half + grng.uniform(2.2, 4.5); s = -deep
            while s < far - 1.2:
                q = C0 + side * sg * off + wet * s
                if free(*q, .9): put(style, *q, math.atan2(wet[0], wet[1]), 1, .5)
                s += 1.0
    # Things on the lawn between the house and the water.
    lawn = C0 + wet * (deep + min(4.5, max(2.6, (far - deep) * .45)))
    for kind, chance, gap in (("terrace", .55, 2.2), ("laundry", .22, 2.2), ("trampoline", .16, 2.4), ("flagpole", .16, 1.0), ("ball", .8, .8), ("ball", .5, .8), ("pot", .6, .6), ("apple", .55, 2.4), ("apple", .3, 2.4)):
        if grng.random() > chance: continue
        for _ in range(10):
            q = lawn + side * grng.uniform(-half - 1.5, half + 1.5) + wet * grng.uniform(-2.5, 3.5)
            if free(*q, gap, 1.0 if gap > 1 else .5): put(kind, *q, math.atan2(-wet[0], -wet[1]) + grng.normal(0, .3), grng.uniform(.85, 1.15) if kind in ("ball", "apple", "pot") else 1, gap); break
# A hedge or a fence between the footpath and the front garden, open in front of the house.
for e in EDGES:
    pts_ = np.array(e)[:, [0, 2]]
    if len(pts_) < 4: continue
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(pts_, axis=0).T))]
    for t in np.arange(1, s[-1] - 1, 1.0):
        q = np.array([np.interp(t, s, pts_[:, 0]), np.interp(t, s, pts_[:, 1])]); d = np.array([np.interp(t + .5, s, pts_[:, 0]), np.interp(t + .5, s, pts_[:, 1])]) - q; d = d / max(np.hypot(*d), 1e-6); n = np.array([-d[1], d[0]])
        k = min(range(len(homes)), key=lambda i: (homes[i][0] - q[0]) ** 2 + (homes[i][1] - q[1]) ** 2); r = np.array(homes[k][:2]) - q; along = abs(r @ d); away = abs(r @ n)
        if away > 17 or away < 5 or along > 11 or along < 1.1 or k % 5 == 0: continue
        p = q + n * np.sign(r @ n) * 1.75
        if free(*p, .8, 1.2): put(["hedge", "picket", "low", "hedge", "low"][k * 7 % 5], *p, math.atan2(d[0], d[1]), 1, .5)
# Flower tubs along the timber bank in the village.
for b in BANK:
    if grng.random() < .05 and min(math.hypot(b[0] - h[0], b[1] - h[1]) for h in homes) < 16:
        q = np.array(b[:2]) - np.array([math.sin(b[2]), math.cos(b[2])]) * 1.0
        if free(*q, 1.0): put("pot", *q, grng.uniform(0, 6), grng.uniform(.9, 1.2), .8)
# What lies about in a yard: a kitchen garden, gnomes, a bath full of flowers, chickens, a canoe, a dead tractor. Straight into the village mesh.
import garden
yrng = np.random.default_rng(77); YARDS = []; YARD = {"veg": (garden.veg(), 2.3), "gnomes": (garden.gnomes(), 1.1), "tub": (garden.tub(), 1.0), "hens": (garden.hens(), 1.9), "rack": (garden.rack(), 2.3), "tractor": (garden.tractor(), 1.9), "stork": (garden.stork(), 1.2)}
def yard(kind, x, z, yaw): src, gap = YARD[kind]; garden.add(chunk(BIG if kind in ("stork", "tractor") else SMALL, x, z), src, x, z, yaw, land(x, z)); TAKEN.setdefault((int(x // 4), int(z // 4)), []).append((x, z, gap + .4)); STAT["erf " + kind] += 1; YARDS.append((to_route(x, z), kind, round(float(x)), round(float(z))))
for h in homes:
    x0, z0, yaw, w, l = h[:5]; big = max(w, l) / 2
    for kind, chance in (("veg", .32), ("gnomes", .30), ("tub", .22), ("hens", .20), ("rack", .20), ("tractor", .10)):
        if yrng.random() > chance: continue
        for _ in range(26):
            a = yrng.uniform(0, 2 * math.pi); r = big + yrng.uniform(1.5, 8); q = np.array([x0 + math.cos(a) * r, z0 + math.sin(a) * r]); gap = YARD[kind][1]
            if to_route(*q) < 26 and free(*q, gap, gap * .8) and all(free(*(q + np.array(d) * gap * .8), .5) for d in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                w_ = -np.array([water(q[0] + 2, q[1]) - water(q[0] - 2, q[1]), water(q[0], q[1] + 2) - water(q[0], q[1] - 2)]); yard(kind, *q, math.atan2(-w_[0], -w_[1]) + yrng.normal(0, .35)); break
nests = []
for _ in range(6000):
    i = yrng.integers(len(P)); a = yrng.uniform(0, 6.3); r = yrng.uniform(10, 24); x, z = P[i][0] + math.cos(a) * r, P[i][1] + math.sin(a) * r
    if len(nests) < 7 and -930 < x < 1430 and -630 < z < 930 and cov(x, z, 1) < .1 and cov(x, z, 0) < .1 and water(x, z) > 2.5 and free(x, z, 3, 6) and all(math.hypot(x - n[0], z - n[1]) > 260 for n in nests): nests.append((x, z)); yard("stork", x, z, yrng.uniform(0, 6.3))
print("erf", {k: v for k, v in STAT.items() if k.startswith("erf")}); print("dichtbij", {k: min((y for y in YARDS if y[1] == k), default=(0, 0, "geen"))[2:] for k in YARD})
# Cows and bales in the meadows, stacks of cut reed where the reed has been mown; only where you can see them from the water.
for kind, layer, tries, gap in (("cow", 2, 5000, 5), ("bale", 2, 900, 9), ("stack", 3, 9000, 6)):
    for _ in range(tries):
        i = grng.integers(len(P)); a = grng.uniform(0, 6.3); r = grng.uniform(8, 60); x, z = P[i][0] + math.cos(a) * r, P[i][1] + math.sin(a) * r
        if -930 < x < 1430 and -630 < z < 930 and cov(x, z, layer) > .7 and cov(x, z, 1) < .1 and water(x, z) > 2.5 and free(x, z, gap, 3) and len(GREEN[kind] if kind != "cow" else GREEN["cow0"] + GREEN["cow1"]) < {"cow": 110, "bale": 40, "stack": 130}[kind]:
            for _k in range(grng.integers(2, 6) if kind == "cow" else 1):
                q = (x + grng.normal(0, 5) * (_k > 0), z + grng.normal(0, 5) * (_k > 0))
                if free(*q, 3, 3) and cov(*q, layer) > .6: put(kind if kind != "cow" else "cow" + str(grng.integers(2)), *q, grng.uniform(0, 6.3), grng.uniform(.9, 1.1), 3)
print("tuinen en land", {k: len(v) for k, v in GREEN.items()})
import garden

# ---------------------------------------------------------------- loose models that are drawn many times
def bank():
    m = Mesh(); w = (.42, .37, .31); m.quad([(-1, .43, -.06), (1, .43, -.06), (1, .43, .20), (-1, .43, .20)], V(0, 1, 0), (.68, .66, .61), PLANKS, [(0, 0), (2, 0), (2, .13), (0, .13)]); m.quad([(-1, .43, .20), (1, .43, .20), (1, .35, .20), (-1, .35, .20)], V(0, 0, 1), (.52, .49, .43))
    m.box((0, .20, .13), (2, .13, .07), w, PLAIN, None, "xXz"); m.quad([(-1, .40, -.03), (1, .40, -.03), (1, -.9, -.03), (-1, -.9, -.03)], V(0, 0, 1), (.10, .08, .06), TAR)
    for x in (-.8, -.4, 0, .4, .8): m.box((x, -.22, .05), (.11, 1.16, .11), V(*w) * (.8 + .1 * (int(x * 10) % 3)), PLAIN, None, "zyY")
    m.quad([(-1, .41, -.95), (1, .41, -.95), (1, .41, -.06), (-1, .41, -.06)], V(0, 1, 0), (.39, .51, .22), STONE); return m
def bank_far(): m = Mesh(); m.quad([(-1, .43, -.8), (1, .43, -.8), (1, .43, .2), (-1, .43, .2)], V(0, 1, 0), (.41, .51, .25)); m.quad([(-1, .43, .2), (1, .43, .2), (1, -.5, .1), (-1, -.5, .1)], V(0, 0, 1), (.20, .17, .13)); return m
MODELS = {"bank": bank(), "bank_far": bank_far(), "walker0": people.walker(0), "walker1": people.walker(1), "walker2": people.walker(2), "cyclist": people.cyclist(), "moored0": people.moored(0), "moored1": people.moored(1), "moored2": people.moored(2), **garden.models()}
blob, head = b"", []
for name, group in (("big", BIG), ("small", SMALL)):
    for (i, j), m in sorted(group.items()):
        if m.v: mid = ((i + .5) * CH, 0, (j + .5) * CH); head.append([name, mid[0], mid[2], len(m.v)]); blob += b"".join(a.tobytes() for a in m.arrays(mid))
for i, d in enumerate(DRAWS):                                              # the moving parts of the drawbridges, each around its own hinge
    for name, m, o in zip(("leaf", "beam", "rods"), d.pop("parts"), (d["leaf"], d["beam"], d["leaf"])): head.append([name + str(i), 0, 0, len(m.v)]); blob += b"".join(a.tobytes() for a in m.arrays(np.array(o)))
for name, m in MODELS.items(): head.append([name, 0, 0, len(m.v)]); blob += b"".join(a.tobytes() for a in m.arrays())
pack = zlib.compress(blob, 9); open(os.path.join(OUT, "village.bin"), "wb").write(pack)
json.dump(dict(size=len(blob), meshes=head, bank=BANK, moored=MOOR, blocks=BLOCK, trees=TREES, green=GREEN, lamps=LAMPS, smoke=SMOKE, wreaths=WREATHS, draws=DRAWS, nodes=NODES, edges=EDGES), open(os.path.join(OUT, "village.json"), "w"), separators=(",", ":"))
n = lambda k: sum(h[3] for h in head if h[0] == k) // 3
print({k: n(k) for k in dict.fromkeys(h[0] for h in head)}, "ruw %.1f MB, klein %.2f MB, json %.2f MB" % (len(blob) / 1e6, len(pack) / 1e6, os.path.getsize(os.path.join(OUT, "village.json")) / 1e6))
