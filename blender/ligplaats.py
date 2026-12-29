# De boten die aan de kant liggen (naar game/figures/garden.bin): een roeiboot, een sloep onder een zeil en een rietpunter.
# Draai met de python van Blender (numpy en zstandard), vanuit de projectmap. Mag vaker: de modellen worden vervangen.
import json, numpy as np, zstandard as z
B, J = 'game/figures/garden.bin', 'game/figures/garden.json'
K = lambda k: k / 25.5
PLAIN, WOOD, REED, HULL, SAIL = 1.0, K(7), K(21), K(23), K(24)
Z = np.array([-2.80, -2.35, -1.6, -.6, .5, 1.6, 2.70]); F = np.array([.05, .42, .78, .97, 1.0, .96, .84])

class Mesh:
    def __init__(s): s.P, s.N, s.U, s.C, s.I = [], [], [], [], []
    def tri(s, a, b, c):
        n = s.N[a] + s.N[b] + s.N[c]
        if np.cross(s.P[b] - s.P[a], s.P[c] - s.P[a]) @ n > 0: b, c = c, b
        s.I.extend([a, b, c])
    def sheet(s, g, tint, kind, uv=lambda p, i, k: (p[2], p[1]), out=None):
        """A grid of points; the normal looks along out (a function of the point), so inside and outside come right."""
        g = np.array(g, float); n, m, _ = g.shape; b = len(s.P)
        di, dk = np.gradient(g, axis=0), np.gradient(g, axis=1)
        for i in range(n):
            for k in range(m):
                q = np.cross(di[i, k], dk[i, k]); q = q / max(np.linalg.norm(q), 1e-6)
                o = out(g[i, k]) if out else np.array([0, 1, 0])
                if q @ o < 0: q = -q
                s.P.append(g[i, k]); s.N.append(q); s.U.append(uv(g[i, k], i, k)); s.C.append([*tint, kind])
        for i in range(n - 1):
            for k in range(m - 1):
                a = b + i * m + k; s.tri(a, a + 1, a + m); s.tri(a + 1, a + m + 1, a + m)
    def box(s, mid, size, tint, kind=PLAIN, taper=1.0, turn=0.0, tilt=0.0):
        """taper: how wide the top is next to the bottom."""
        h = np.array(size) / 2; mid = np.array(mid, float)
        ry = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])
        rx = np.array([[1, 0, 0], [0, np.cos(tilt), -np.sin(tilt)], [0, np.sin(tilt), np.cos(tilt)]])
        for ax in range(3):
            for sg in (-1, 1):
                if ax == 1 and sg == -1: continue
                b = len(s.P); n = np.zeros(3); n[ax] = sg; e, f = [(1, 2), (0, 2), (0, 1)][ax]
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3); p[ax] = sg; p[e] = u; p[f] = v
                    if p[1] > 0: p[0] *= taper; p[2] *= taper
                    s.P.append(mid + ry @ (rx @ (p * h))); s.N.append(ry @ (rx @ n)); s.U.append((p[2] * h[2] + p[0] * h[0], p[1] * h[1])); s.C.append([*tint, kind])
                s.tri(b, b + 1, b + 2); s.tri(b, b + 2, b + 3)
    def rod(s, a, b, r, tint, kind=PLAIN, sides=5, r2=None, uv=1.0):
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a)
        q = np.cross(d, [0, 1, 0] if abs(d[1]) < .9 else [1, 0, 0]); q /= np.linalg.norm(q); t = np.cross(d, q); k0 = len(s.P)
        for p, w, y in ((a, r, 0), (b, r if r2 is None else r2, np.linalg.norm(b - a))):
            for k in range(sides + 1):
                o = np.cos(k / sides * 2 * np.pi) * q + np.sin(k / sides * 2 * np.pi) * t
                s.P.append(p + o * w); s.N.append(o); s.U.append((k / sides * uv, y)); s.C.append([*tint, kind])
        for k in range(sides):
            e = k0 + k; s.tri(e, e + 1, e + sides + 1); s.tri(e + 1, e + sides + 2, e + sides + 1)
    def hull(s, wide, side, rise, tint, kind, rim, inside, floor=.06):
        w = wide * F; top = side + rise * np.clip((-Z - .2) / 2.6, 0, 1) ** 2 + .04 * np.clip(Z / 2.7, 0, 1); low = -.17 + .34 * np.clip((-Z - 1.3) / 1.5, 0, 1) ** 2
        s.top, s.w = top, w
        for g in (-1, 1):
            out = lambda p, g=g: np.array([g, -.25, -.2 if p[2] < -2 else 0])
            s.sheet([[(g*w[i], top[i], Z[i]), (g*w[i]*.95, top[i]*.45, Z[i]), (g*w[i]*.74, low[i], Z[i])] for i in range(7)], tint, kind, out=out)
            s.sheet([[(g*(w[i]-.045), top[i]-.01, Z[i]), (g*max(w[i]*.72, .01), max(floor, low[i]+.05), Z[i])] for i in range(7)], inside, WOOD if inside[0] > .2 else PLAIN, out=lambda p, g=g: np.array([-g, .3, 0]))
            # The edge you sit on, a hand wide.
            s.sheet([[(g*(w[i]+.035), top[i]-.03, Z[i]-.02), (g*(w[i]+.03), top[i]+.025, Z[i]-.02), (g*max(w[i]-.06, 0), top[i]+.02, Z[i])] for i in range(7)], rim, PLAIN, out=lambda p, g=g: np.array([g*.4, 1, 0]))
        s.sheet([[(-w[i]*.72, max(floor, low[i]+.05), Z[i]), (w[i]*.72, max(floor, low[i]+.05), Z[i])] for i in range(1, 7)], inside, WOOD, uv=lambda p, i, k: (p[2], p[0]))
        e = 6      # the transom
        for d, t, kk in ((.0, tint, kind), (-.05, inside, PLAIN)):
            s.sheet([[(-w[e], top[e], Z[e]+d), (w[e], top[e], Z[e]+d)], [(-w[e]*.95, top[e]*.45, Z[e]+d), (w[e]*.95, top[e]*.45, Z[e]+d)], [(-w[e]*.74, low[e], Z[e]+d), (w[e]*.74, low[e], Z[e]+d)]], t, kk, uv=lambda p, i, k: (p[0], p[1]), out=lambda p, d=d: np.array([0, 0, 1 if d == 0 else -1]))
        s.rod((0, low[0]-.02, Z[0]+.01), (0, top[0]+.05, Z[0]-.01), w[0]*1.15, rim, sides=5)      # the stem
        s.box((0, top[e]+.02, Z[e]-.02), (w[e]*2+.06, .06, .10), rim)
    def motor(s, y, cap, band):
        s.box((0, y+.02, 2.80), (.16, .16, .10), (.13, .13, .14))
        s.box((0, y+.17, 2.87), (.20, .13, .29), (.16, .16, .17), taper=1.08)
        s.box((0, y+.30, 2.87), (.23, .15, .33), cap, taper=.72)
        s.box((0, y+.225, 2.87), (.236, .03, .336), band)
        s.box((0, y-.42, 2.86), (.07, .86, .13), (.15, .15, .16))
        s.rod((0, y+.16, 2.75), (.12, y+.24, 2.32), .018, (.10, .10, .11), sides=4)
    def fenders(s, wide, tint):
        for g in (-1, 1):
            for zz in (-1.05, 1.05):
                x = g * (wide * np.interp(zz, Z, F) + .055)
                s.rod((x, .14, zz), (x, .46, zz), .055, tint, sides=6); s.rod((x, .46, zz), (x - g*.05, np.interp(zz, Z, s.top), zz), .009, (.80, .76, .66), sides=3)
    def data(s): return np.concatenate([np.asarray(a, '<f4').ravel() for a in (s.P, s.N, s.U, s.C)]).tobytes() + np.asarray(s.I, '<u4').tobytes()

rng = np.random.default_rng(5)
# A rowing boat with a small engine: benches, oars, a bucket to bail with.
a = Mesh(); a.hull(.74, .58, .22, (.80, .80, .78), HULL, (.44, .32, .20), (.50, .38, .25)); a.fenders(.74, (.09, .09, .10))
for zz in (-1.35, .1, 1.75): a.box((0, .47, zz), (2*(.74*np.interp(zz, Z, F)-.06), .045, .26), (.56, .43, .28), WOOD)
for g in (-1, 1): a.rod((g*.22, .53, -1.5), (g*.30, .53, 1.35), .022, (.72, .58, .38), sides=4); a.box((g*.31, .53, 1.62), (.14, .02, .56), (.72, .58, .38), WOOD)
a.rod((.18, .09, .95), (.18, .33, .95), .10, (.72, .22, .14), sides=7, r2=.13)
a.rod((-.2, .08, -.7), (-.2, .15, -.7), .19, (.66, .58, .42), sides=8, r2=.15)       # a coil of rope
a.motor(.62, (.52, .54, .56), (.62, .13, .10))
# A sloop under a cover, over a pole from bow to stern.
b = Mesh(); b.hull(.90, .72, .20, (.84, .83, .79), HULL, (.46, .33, .21), (.30, .28, .25)); b.fenders(.90, (.13, .17, .30))
top, w = b.top, b.w
ridge = [1.0, 1.04, 1.05, 1.06, 1.06, 1.05, .97]
b.sheet([[(x*(w[i]+.055), (top[i]-.13) if abs(x) == 1 and y == 0 else (top[i]+.045 if y == 1 else ridge[i]), Z[i] + (-.03 if i == 0 else .05 if i == 6 else 0)) for x, y in ((-1, 0), (-1, 1), (-.5, 2), (0, 2), (.5, 2), (1, 1), (1, 0))] for i in range(7)],
        (.80, .80, .80), SAIL, uv=lambda p, i, k: (p[2], p[0]), out=lambda p: np.array([p[0], .6, 0]))
g = np.array(b.P[-49:]).reshape(7, 7, 3)
for i in range(7):
    for k in (2, 4): b.P[len(b.P)-49+i*7+k] = np.array([g[i, k, 0], (g[i, 3, 1] + top[i]) * .5 - .015 - .03 * (i % 2), g[i, k, 2]])
for i in (0, 6): b.sheet([[(-w[i]-.055, top[i]+.045, Z[i]+(.05 if i else -.03)), (0, ridge[i], Z[i]+(.05 if i else -.03)), (w[i]+.055, top[i]+.045, Z[i]+(.05 if i else -.03))], [(-w[i]-.055, top[i]-.13, Z[i]+(.05 if i else -.03)), (0, top[i]-.13, Z[i]+(.05 if i else -.03)), (w[i]+.055, top[i]-.13, Z[i]+(.05 if i else -.03))]], (.70, .70, .70), SAIL, uv=lambda p, i, k: (p[0], p[1]), out=lambda p: np.array([0, 0, np.sign(p[2])]))
b.motor(.74, (.10, .10, .11), (.70, .70, .72))
# The tarred punt of the reed cutters, some of them loaded.
c = Mesh(); c.hull(.90, .66, .30, (.115, .105, .095), WOOD, (.34, .25, .16), (.27, .21, .15)); c.fenders(.90, (.66, .15, .10))
for zz in (-1.75, 1.95): c.box((0, .55, zz), (2*(.9*np.interp(zz, Z, F)-.06), .05, .34), (.42, .32, .21), WOOD)
c.rod((-.68, .72, -2.0), (-.60, .75, 2.55), .024, (.62, .50, .33), sides=4)            # the pole to push with
for x, y in ((-.40, .28), (0, .27), (.40, .28), (-.21, .60), (.21, .61), (0, .90)):
    t = rng.uniform(.88, 1.12); tint = np.clip(np.array([.84, .73, .51]) * t, 0, 1); d = rng.uniform(-.05, .05, 2)
    c.rod((x + d[0], y, 1.62 + d[1]), (x - d[0], y, -1.30 + d[1]), .205, tint, REED, 7, .15, 1.1)
    c.rod((x + d[0]*.4, y, .38), (x, y, .32), .197, (.42, .33, .20), REED, 7)
    c.rod((x - d[0], y, -1.30 + d[1]), (x - d[0]*1.6, y + .02, -1.72), .15, np.clip(np.array([.56, .48, .41]) * t, 0, 1), REED, 7, .24, 1.1)
    k0 = len(c.P); c.P.append(np.array([x + d[0], y, 1.62 + d[1]])); c.N.append(np.array([0, 0, 1.])); c.U.append((.5, .5)); c.C.append([*tint * .8, REED])
    for k in range(8): q = k / 7 * 2 * np.pi; c.P.append(np.array([x + d[0] + .205*np.cos(q), y + .205*np.sin(q), 1.62 + d[1]])); c.N.append(np.array([0, 0, 1.])); c.U.append((k * .16, .6)); c.C.append([*tint * .8, REED])
    for k in range(7): c.tri(k0, k0 + 1 + k, k0 + 2 + k)

j = json.load(open(J)); raw = z.ZstdDecompressor().decompress(open(B, 'rb').read(), max_output_size=j['size']); out, heads, at = b'', [], 0
for h in j['meshes']:
    size = h[3]*48 + h[4]*4
    if not h[0].startswith('moored'): out += raw[at:at+size]; heads.append(h)
    at += size
for k, m in enumerate((a, b, c)):
    p = np.array(m.P); print('moored%d' % k, len(p), 'hoekpunten', len(m.I)//3, 'driehoeken', p.min(0).round(2), p.max(0).round(2))
    out += m.data(); heads.append(['moored%d' % k, 0, 0, len(m.P), len(m.I)])
j['size'], j['meshes'] = len(out), heads
data = z.ZstdCompressor(level=19).compress(out); open(B, 'wb').write(data); json.dump(j, open(J, 'w')); print('ingepakt', len(data))
