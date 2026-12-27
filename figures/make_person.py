"""Builds the figure every skipper, rider, tourist and officer is made of, in loose parts (cap, beard, vest...).
Run: python figures/make_person.py -> game/figures/person.bin + person.json. The poses are made in game/scripts/person.gd.
Standing upright facing -z, arms a little out. uv = (colour slot, first bone), uv2 = (second bone, its share)."""
import json, math, os, zlib
import numpy as np
V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
SKIN, TOP, LEGS, SHOE, HAIR, CAP, MESH, DARK, ACCENT, LIGHT = range(10)
HIPS, CHEST, HEAD, UL, FL, HL, UR, FR, HR, TL, SL, OL, TR, SR, OR, TAIL = range(16)
A = math.radians(35); UP, FORE, THIGH, SHIN = .28, .255, .43, .42
J = {HIPS: V(0, .95, 0), CHEST: V(0, 1.12, 0), HEAD: V(0, 1.50, 0), TAIL: V(0, 1.60, .09)}
for s, (u, f, h, t, k, o) in ((-1, (UL, FL, HL, TL, SL, OL)), (1, (UR, FR, HR, TR, SR, OR))):
    d = V(s * math.sin(A), -math.cos(A), 0); J[u] = V(s * .185, 1.405, 0); J[f] = J[u] + d * UP; J[h] = J[f] + d * FORE
    J[t] = V(s * .095, .93, 0); J[k] = J[t] - V(0, THIGH, 0); J[o] = J[k] - V(0, SHIN, 0)
PARTS = {}

class Part:
    def __init__(s, name): s.v, s.f, s.uv, s.uv2 = [], [], [], []; PARTS[name] = s
    def grid(s, rings, slot, bones, close=True, ends=(True, True)):
        """rings: arrays of points; bones: per ring (a, b, share of b)."""
        n0 = len(s.v); m = len(rings[0])
        for r, (a, b, w) in zip(rings, bones):
            for p in r: s.v.append(p); s.uv.append((slot, a)); s.uv2.append((b, w))
        for i in range(len(rings) - 1):
            for k in range(m if close else m - 1):
                a, b = n0 + i * m + k, n0 + i * m + (k + 1) % m; s.f += [(a, b, b + m), (a, b + m, a + m)]
        for e, i in ((ends[0], 0), (ends[1], len(rings) - 1)):
            if not e: continue
            c = len(s.v); a, b, w = bones[i]; s.v.append(np.mean(rings[i], 0)); s.uv.append((slot, a)); s.uv2.append((b, w)); o = n0 + i * m
            s.f += [(c, o + (k + 1) % m, o + k) if i == 0 else (c, o + k, o + (k + 1) % m) for k in range(m)]
    def loft(s, pts, rad, slot, bones, seg=10, side=None, round_=(True, True), ends=(True, True)):
        pts = [np.asarray(p, float) for p in pts]; rad = [r if isinstance(r, tuple) else (r, r) for r in rad]; bones = bones if isinstance(bones, list) else [bones] * len(pts)
        bones = [b if isinstance(b, tuple) else (b, b, 0) for b in bones]
        for e, i, j in ((0, 0, 1), (1, -1, -2)):
            if round_[e]:
                a = unit(pts[i] - pts[j]); r = rad[i]; m = min(r); new = [(pts[i] + a * m * k, tuple(q * math.sqrt(1 - k * k) for q in r)) for k in (.55, .92)]
                if e == 0: pts = [p for p, _ in new[::-1]] + pts; rad = [q for _, q in new[::-1]] + rad; bones = [bones[0]] * 2 + bones
                else: pts += [p for p, _ in new]; rad += [q for _, q in new]; bones = bones + [bones[-1]] * 2
        rings = []; side = V(1, 0, 0) if side is None else side
        for i, p in enumerate(pts):
            t = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]); x = unit(side - t * np.dot(side, t)); side = x; y = np.cross(t, x)
            rings.append([p + x * math.cos(q) * rad[i][0] + y * math.sin(q) * rad[i][1] for q in np.linspace(0, 2 * math.pi, seg, False)])
        s.grid(rings, slot, bones, True, ends)
    def ball(s, c, r, slot, bone, seg=12, rings=7, lo=-1., hi=1.):
        r = r if isinstance(r, tuple) else (r, r, r); c = np.asarray(c, float); R = []
        for z in np.sin(np.linspace(math.asin(lo), math.asin(hi), rings)):
            q = math.sqrt(max(1 - z * z, 1e-4)); R.append([c + V(r[0] * q * math.cos(a), r[1] * z, -r[2] * q * math.sin(a)) for a in np.linspace(0, 2 * math.pi, seg, False)])
        s.grid(R, slot, [(bone, bone, 0)] * rings)
    def done(s):
        v = np.array(s.v); f = np.array(s.f); n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); vn = np.zeros_like(v)
        for k in range(3): np.add.at(vn, f[:, k], n)
        return v, vn / np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9), np.array(s.uv, float), np.array(s.uv2, float), f

def ring_stack(part, rows, slot, bones, seg=14, square=2.3, ends=(True, True)):
    """rows: y, half width, half depth, z offset; slightly squared cross-section."""
    R = []
    for y, rx, rz, z in rows:
        r = []
        for a in np.linspace(0, 2 * math.pi, seg, False):
            c, q = math.cos(a), math.sin(a); r.append(V(rx * math.copysign(abs(c) ** (2 / square), c), y, z - rz * math.copysign(abs(q) ** (2 / square), q)))
        R.append(r)
    part.grid(R, slot, bones, True, ends)

spine = lambda y: (HIPS, CHEST, float(np.clip((y - 1.0) / .20, 0, 1)))
# ---------------------------------------------------------------- body
TR_ = [(.95, .160, .120, 0), (1.02, .166, .130, -.008), (1.10, .170, .138, -.014), (1.19, .180, .137, -.010), (1.28, .195, .131, 0), (1.35, .200, .121, .004), (1.40, .184, .106, .006), (1.435, .148, .090, .008), (1.462, .106, .076, .008), (1.485, .070, .062, .006)]
p = Part("torso"); rows = TR_
ring_stack(p, rows, TOP, [spine(r[0]) for r in rows], 16)
p.loft([(0, 1.45, .005), (0, 1.50, 0), (0, 1.56, -.008)], [.062, .056, .058], SKIN, [CHEST, (CHEST, HEAD, .6), HEAD], 10, round_=(False, False))
p = Part("pelvis"); rows = [(.845, .120, .095, .005), (.875, .160, .120, .004), (.92, .176, .130, .002), (.98, .177, .134, -.003), (1.03, .180, .138, -.008)]
ring_stack(p, rows, LEGS, [(HIPS, HIPS, 0)] * 4 + [spine(1.03)], 16)
p = Part("belt"); ring_stack(p, [(1.015, .184, .141, -.008), (1.055, .185, .143, -.010)], DARK, [spine(1.02), spine(1.05)], 16); p.loft([(0, 1.035, -.148), (0, 1.035, -.158)], [(.022, .018)] * 2, LIGHT, HIPS, 8, round_=(False, False))
# ---------------------------------------------------------------- head: jaw, cheeks, skull
p = Part("head"); rows = [(1.520, .045, .045, -.030), (1.533, .070, .075, -.030), (1.560, .088, .096, -.024), (1.600, .100, .108, -.014), (1.645, .108, .115, -.004), (1.690, .110, .118, .002), (1.735, .102, .110, .006), (1.770, .078, .086, .008), (1.790, .040, .045, .008)]
ring_stack(p, rows, SKIN, [(HEAD, HEAD, 0)] * len(rows), 14, 2.15)
p.loft([(0, 1.672, -.112), (0, 1.645, -.134), (0, 1.627, -.136), (0, 1.618, -.112)], [.011, .017, .021, .012], SKIN, HEAD, 8)
for s in (-1, 1): p.ball((s * .110, 1.645, .006), (.014, .032, .022), SKIN, HEAD, 8, 5)
p = Part("eyes")
for s in (-1, 1): p.ball((s * .042, 1.668, -.112), (.019, .016, .010), LIGHT, HEAD, 8, 5); p.ball((s * .041, 1.667, -.1200), (.0105, .0118, .0055), DARK, HEAD, 8, 4); p.loft([(s * .020, 1.678, -.1175), (s * .042, 1.6845, -.1215), (s * .064, 1.677, -.111)], [.0055, .0072, .0050], SKIN, HEAD, 6); p.loft([(s * .017, 1.7035, -.1195), (s * .044, 1.7105, -.1185), (s * .073, 1.700, -.1045)], [.0050, .0068, .0032], HAIR, HEAD, 6)
p.loft([(-.036, 1.5925, -.1165), (-.017, 1.5850, -.1245), (0, 1.5830, -.1265), (.017, 1.5850, -.1245), (.036, 1.5925, -.1165)], [.0030, .0060, .0072, .0060, .0030], SKIN, HEAD, 6)
p = Part("shades")
for s in (-1, 1): p.loft([(s * .046, 1.666, -.110), (s * .044, 1.666, -.126)], [(.038, .028)] * 2, DARK, HEAD, 12); p.loft([(s * .080, 1.676, -.105), (s * .110, 1.676, -.055), (s * .116, 1.670, .01)], [.006] * 3, DARK, HEAD, 5)
p.loft([(-.014, 1.675, -.122), (.014, 1.675, -.122)], [.006] * 2, DARK, HEAD, 5)
p = Part("beard"); rows = [(1.455, .025, .020, -.110), (1.485, .055, .040, -.090), (1.520, .080, .068, -.062), (1.560, .097, .097, -.036), (1.600, .1055, .109, -.021), (1.632, .108, .108, -.008)]
R = []
for y, rx, rz, z in rows: R.append([V(rx * math.cos(a), y, z - rz * math.sin(a) * 1.05) for a in np.linspace(-.25, math.pi + .25, 13)])
for i in (5,): R[i] = [q if abs(q[0]) > .075 else q * V(1, 0, 1) + V(0, 1.603, -.002) for q in R[i]]
p.grid(R, HAIR, [(HEAD, HEAD, 0)] * len(R), False, (False, False)); p.ball((0, 1.462, -.108), (.030, .022, .024), HAIR, HEAD, 8, 5)
for s in (-1, 1): p.loft([(0, 1.609, -.131), (s * .030, 1.603, -.127), (s * .060, 1.580, -.108)], [.011, .013, .007], HAIR, HEAD, 6)
# ---------------------------------------------------------------- hair and hats
def skull(part, slot, lo, grow, back=0.0, cut=None):
    c = V(0, 1.672, .004); R = []
    for z in np.sin(np.linspace(math.asin(lo), math.pi / 2, 7)):
        q = math.sqrt(max(1 - z * z, .002)); r = []
        for a in np.linspace(0, 2 * math.pi, 16, False): r.append(c + V((.112 + grow) * q * math.cos(a), (.122 + grow) * z, -(.120 + grow) * q * math.sin(a) + back))
        R.append(r)
    part.grid(R, slot, [(HEAD, HEAD, 0)] * 7)
def mane(part, grow, front, side, back, puff=.010, hat=False):
    """Hair with a real hairline: high over the forehead, down past the ears and into the neck, in ridges like combed locks."""
    c = V(0, 1.672, .004); N = 26; R = []
    for t in (-1, 0, .12, .28, .46, .64, .80, .92, 1.0):
        r = []
        for k, a in enumerate(np.linspace(0, 2 * math.pi, N, False)):
            q = math.sin(a); line = side + (front - side) * max(q, 0) ** 1.4 + (back - side) * max(-q, 0) ** .7 + .007 * math.sin(k * 2.9) * (q > .15)
            u = max(t, 0); up = math.asin(np.clip(line / .124, -.98, .98)); e = up + (math.pi / 2 - up) * u
            g = (grow if t >= 0 else -.004) + (.0045 * math.sin(k * 2.42 + u * 4) + puff * max(q, 0) ** 2 * math.sin(math.pi * min(1, u * 1.6 + .15))) * (t >= 0) * (1 - .6 * u ** 3)
            if t >= 0: g = max(g, .015 * min(1, u * 3))
            if hat: g += (-.008 - g) * float(np.clip((.120 * math.sin(e) - .012) / .022, 0, 1))  # flat under a hat
            w = math.sqrt(max(1 - (1.0 if e > 0 else .58) * math.sin(e) ** 2, .0015)); r.append(c + V((.111 + g) * w * math.cos(a), (.126 + g) * math.sin(e), -(.119 + g) * w * q + .007 * max(-q, 0) * (e > 0)))
        R.append(r)
    part.grid(R, HAIR, [(HEAD, HEAD, 0)] * len(R), True, (False, True))
p = Part("hair"); mane(p, .008, .050, .0, -.10, .004, True)
p = Part("crop"); mane(p, .014, .058, .004, -.112, .014)  # without a hat: fuller, combed to one side
for k in range(7):
    x = -.078 + .024 * k; h = .012 * math.cos((x - .01) * 16)
    p.loft([(x * .8, 1.786 + h, .020), (x, 1.800 + h, -.045), (x + .016, 1.788 + h, -.098), (x + .034, 1.752 + h * .5, -.124 + .5 * abs(x + .034) ** 1.5)], [.012, .021, .019, .005], HAIR, HEAD, 6)
p = Part("mullet")  # follows the head at the top and swings free lower down
rows = [(1.70, 1.0, 0, 0), (1.63, 1.02, .006, .12), (1.56, .98, .014, .4), (1.49, .88, .024, .75), (1.42, .70, .034, 1), (1.36, .42, .040, 1)]
for lay in (0, 1):
    R = [[V((.113 + .006 * lay) * w * math.cos(a), y, .010 + z + (.113 + .008 * lay) * -math.sin(a) * (1 - .035 * i)) for a in np.linspace(math.pi * .97, math.pi * 2.03, 13)] for i, (y, w, z, b) in enumerate(rows)]
    p.grid([r[::-1] for r in R] if lay == 0 else R, HAIR, [(HEAD, TAIL, r[3]) for r in rows], False, (False, False))
def locks(p, n, wide, tip, long_mid, flick, thick, seed, start=1.700):  # strands side by side, each with its own length and its own turn at the end
    import random; q = random.Random(seed)
    for k in range(n):
        f = k / (n - 1) * 2 - 1; a = math.pi * 1.5 + f * wide; c, d = math.cos(a), -math.sin(a); low = tip - long_mid * (1 - f * f) - q.uniform(0, .045); out = flick * q.uniform(.5, 1.3); lean = q.uniform(-.020, .020) + f * .010
        at_ = lambda y, r, u: V((.112 * r + out * u) * c + lean * u, y, .010 + (.114 * r + out * u) * d + .020 * u * (1 - f * f))
        mid = (1.60 + low) / 2; t = thick * q.uniform(.85, 1.2)
        P = [at_(start, 1.0, 0), at_(1.60, 1.10, 0), at_(mid + .04, 1.10, .25), at_(mid - .05, 1.00, .55), at_(low + .035, .94, .9), at_(low, .98, 1.5)]
        p.loft(P, [(t * .85, .012), (t * 1.15, .020), (t * 1.15, .022), (t, .020), (t * .62, .013), (t * .12, .003)], HAIR, [HEAD, (HEAD, TAIL, .15), (HEAD, TAIL, .6), TAIL, TAIL, TAIL], 6, V(-d, 0, c), (False, False), (False, True))
locks(p, 9, 1.42, 1.420, .115, .030, .026, 4); locks(p, 6, .95, 1.470, .080, .042, .024, 9)
def long_(name, hat):
    p = Part(name); rows = [(1.75, 1.0, 0, 0), (1.68, 1.07, .008, .1), (1.60, 1.10, .016, .3), (1.51, 1.13, .026, .7), (1.42, 1.17, .034, 1), (1.34, 1.12, .038, 1), (1.27, .92, .040, 1)]; mane(p, .014, .062, .010, -.06, .010, hat); n = 2 if hat else 0
    for s in (-1, 1): p.loft([(s * .012, 1.792, -.060), (s * .062, 1.768, -.104), (s * .104, 1.690, -.080), (s * .121, 1.620, -.040), (s * .126, 1.520, -.018), (s * .112, 1.440, -.020)][n:], [.013, .020, .017, .019, .017, .005][n:], HAIR, [HEAD, HEAD, HEAD, (HEAD, TAIL, .2), (HEAD, TAIL, .5), (HEAD, TAIL, .8)][n:], 7)
    if hat: rows = [(1.685, 1.02, .004, .1)] + rows[2:]
    for lay in (0, 1):
        R = [[V((.115 + .010 * lay) * w * math.cos(a) * (1 + .030 * math.sin(k * 2.4 + i * .5)), y - (.035 * (k % 2) + .02 * math.sin(k) if y < 1.3 else 0), .005 + z - (.115 + .02 * lay) * math.sin(a) * (1 + .045 * math.sin(k * 2.4 + i * .5))) for k, a in enumerate(np.linspace(math.pi * .93, math.pi * 2.07, 19))] for i, (y, w, z, b) in enumerate(rows)]
        p.grid([r[::-1] for r in R] if lay == 0 else R, HAIR, [(HEAD, TAIL, r[3]) for r in rows], False, (False, False))
long_("long", False); long_("langrand", True)
def peak(part, slot, y, out, wide, drop):
    top = []; bot = []
    for t in (0, .5, 1):
        a = np.linspace(-1, 1, 9); r = [V(k * wide * (1 - .10 * t), y - drop * t - .016 * k * k * (1 + t), -.108 * math.sqrt(max(1 - (k * .85) ** 2, 0)) - out * t * math.sqrt(max(1 - .75 * k * k, 0))) for k in a]; top.append(r); bot.append([q - V(0, .010, 0) for q in r])
    part.grid(top, slot, [(HEAD, HEAD, 0)] * 3, False, (False, False)); part.grid([r[::-1] for r in bot], slot, [(HEAD, HEAD, 0)] * 3, False, (False, False)); part.grid([bot[2], top[2]], slot, [(HEAD, HEAD, 0)] * 2, False, (False, False))
p = Part("cap"); R = []; c = V(0, 1.700, .004)
for i, z in enumerate(np.linspace(0, 1, 7)): R.append([c + V(.123 * math.sqrt(max(1 - z * z, .002)) * math.cos(a), .108 * z, -.128 * math.sqrt(max(1 - z * z, .002)) * math.sin(a)) for a in np.linspace(0, math.pi, 10)])
p.grid(R, CAP, [(HEAD, HEAD, 0)] * 7, False, (False, False)); R = [[q * V(1, 1, 0) + V(0, 0, .004 + .128 * math.sqrt(max(1 - z * z, .002)) * -math.sin(a)) for q, a in zip([c + V(.123 * math.sqrt(max(1 - z * z, .002)) * math.cos(a), .108 * z, 0) for a in np.linspace(math.pi, 2 * math.pi, 10)], np.linspace(math.pi, 2 * math.pi, 10))] for z in np.linspace(0, 1, 7)]
p.grid(R, MESH, [(HEAD, HEAD, 0)] * 7, False, (False, False)); peak(p, CAP, 1.712, .095, .098, .016); p.ball((0, 1.808, .004), .010, CAP, HEAD, 6, 4); p.loft([(0, 1.752, -.111), (0, 1.755, -.121)], [(.030, .024)] * 2, LIGHT, HEAD, 10)
p = Part("straw"); skull(p, CAP, .32, .016); R = [[V(r * math.cos(a), y, .004 - r * 1.05 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 18, False)] for r, y in ((.118, 1.715), (.17, 1.708), (.235, 1.698), (.236, 1.690), (.17, 1.699), (.118, 1.704))]; p.grid(R[::-1], CAP, [(HEAD, HEAD, 0)] * 6, True, (False, False))
ring_stack(p, [(1.712, .127, .135, .004), (1.735, .126, .134, .004)], ACCENT, [(HEAD, HEAD, 0)] * 2, 16, 2.0, (False, False))
p = Part("officer"); ring_stack(p, [(1.700, .121, .128, .004), (1.735, .124, .131, .004), (1.748, .150, .158, -.002), (1.772, .152, .160, -.006), (1.792, .110, .115, -.004), (1.798, .02, .02, 0)], TOP, [(HEAD, HEAD, 0)] * 6, 16, 2.0); ring_stack(p, [(1.703, .1235, .1305, .004), (1.728, .1255, .1325, .004)], LIGHT, [(HEAD, HEAD, 0)] * 2, 16, 2.0, (False, False)); peak(p, DARK, 1.714, .056, .095, .012); p.ball((0, 1.752, -.150), (.014, .016, .008), ACCENT, HEAD, 8, 4)
# ---------------------------------------------------------------- arms and hands
def arms():
    for s, (u, f, h) in ((-1, (UL, FL, HL)), (1, (UR, FR, HR))):
        d = unit(J[f] - J[u]); yield s, u, f, h, d, V(-s, 0, 0) - d * np.dot(V(-s, 0, 0), d)
sl, ba, fo = Part("sleeves"), Part("bare"), Part("forearms"); hands, flat, cu = Part("fists"), Part("palms"), Part("cuffs")
for s, u, f, h, d, inn in arms():
    inn = unit(inn); S, E, W = J[u], J[f], J[h]; Z = V(0, 0, 1)
    for part, slot, r in ((sl, TOP, (.046, .062, .061, .056, .053, .052, .054)), (ba, SKIN, (.042, .056, .054, .049, .045, .043, .040))):
        part.loft([S + V(-s * .052, .020, .002), S + d * .018, S + d * .11, E - d * .07, E - d * .015, E + d * .03, E + d * .065], r, slot, [(CHEST, u, .45), (CHEST, u, .8), u, (u, f, .08), (u, f, .42), (u, f, .82), f], 10, Z, (True, False), (True, True))
    fo.loft([E - d * .02, E + d * .05, E + d * .11, W - d * .05, W + d * .01], [.040, .045, .042, .031, .028], SKIN, [(u, f, .5), f, f, f, (f, h, .5)], 10, Z)
    cu.loft([E + d * .06, W - d * .02], [(.052), (.041)], TOP, f, 10, Z)
    for part, curl in ((hands, True), (flat, False)):
        part.loft([W, W + d * .035, W + d * .075, W + d * .092], [(.026, .020), (.040, .019), (.043, .017), (.040, .014)], SKIN, [(f, h, .5), h, h, h], 8, Z)
        for k in range(4):
            z = Z * (-.030 + .020 * k); a = W + d * .088 + z; L = (.9, 1, .97, .8)[k]
            P = [a, a + d * .026 + inn * .012, a + d * .022 + inn * .042, a - d * .006 + inn * .050] if curl else [a, a + d * .03 * L + inn * .002, a + d * .058 * L + inn * .006, a + d * .078 * L + inn * .012]
            part.loft(P, [.0115, .0115, .0105, .009], SKIN, h, 5)
        a = W + d * .025 - Z * .030; part.loft([a, a + d * .028 - Z * .014 + inn * .018, a + d * .05 + inn * .046] if curl else [a, a + d * .03 - Z * .028 + inn * .006, a + d * .055 - Z * .040 + inn * .012], [.014, .0125, .010], SKIN, h, 6)
# ---------------------------------------------------------------- legs and feet
lo, sh, ca, bo, sn, bf = Part("trousers"), Part("shorts"), Part("calves"), Part("boots"), Part("sneakers"), Part("feet")
for s, t, k, o in ((-1, TL, SL, OL), (1, TR, SR, OR)):
    H, K, F = J[t], J[k], J[o]; Dn = V(0, -1, 0); hip = [(HIPS, t, .45), (HIPS, t, .85), t]
    lo.loft([H + V(-s * .012, .005, 0), H + Dn * .06, H + Dn * .16, K - Dn * .07, K, K + Dn * .06, K + Dn * .20, F - Dn * .04], [(.082, .098), (.088, .098), (.080, .088), .064, .061, .060, .058, .061], LEGS, hip + [(t, k, .1), (t, k, .5), (t, k, .9), k, k], 12, round_=(True, False))
    sh.loft([H + V(-s * .012, .005, 0), H + Dn * .06, H + Dn * .16, K - Dn * .10, K - Dn * .055], [(.082, .098), (.090, .100), (.088, .096), .081, .082], LEGS, hip + [t, (t, k, .12)], 12, round_=(True, False))
    ca.loft([K - Dn * .16, K - Dn * .05, K, K + Dn * .05, K + Dn * .13, F - Dn * .10, F], [.062, .054, .052, .047, .052, .034, .031], SKIN, [t, (t, k, .15), (t, k, .5), (t, k, .85), k, k, (k, o, .5)], 10)
    for part, slot, top, r in ((bo, SHOE, .20, .071), (sn, SHOE, .0, .045), (bf, SKIN, .0, .033)):
        part.loft([F - Dn * (top + .02), F - Dn * .02, F + Dn * .028], [r, r * .92, r * .85], slot, [k if top else (k, o, .5), (k, o, .55), o], 10, round_=(False, True))
        w = 1.0 if part is not bf else .82; y = F[1] - .038
        part.loft([V(F[0], y, .045), V(F[0], y + .004, 0), V(F[0] + s * .006, y - .004, -.09), V(F[0] + s * .012, y - .010, -.165)], [(.038 * w, .036), (.043 * w, .042), (.050 * w, .034), (.044 * w, .024)], slot, o, 10)
        if part is not bf: part.loft([V(F[0], .012, .070), V(F[0] + s * .006, .012, -.09), V(F[0] + s * .012, .012, -.190)], [(.040, .012), (.054, .012), (.040, .012)], DARK if part is bo else LIGHT, o, 10)
# ---------------------------------------------------------------- for whoever dresses up in the shed
p = Part("krul"); skull(p, HAIR, -.05, .030, .012)
import random as _r; _r.seed(3)
for k in range(46):
    a = _r.uniform(math.pi * .92, math.pi * 2.08) if k < 24 else _r.uniform(0, 2 * math.pi); z = _r.uniform(-.55, .45) if k < 24 else _r.uniform(.45, .98); q = math.sqrt(1 - z * z); p.ball((.142 * q * math.cos(a), 1.690 + .142 * z, .016 - .145 * q * math.sin(a)), (.044, .040, .044), HAIR, HEAD, 7, 5)
p = Part("krulrand")
for k in range(26): a = math.pi * (.98 + 1.04 * (k % 13) / 12); p.ball((.128 * math.cos(a), 1.575 + .062 * (k // 13) + .01 * (k % 2), .012 - .130 * math.sin(a)), (.036, .038, .036), HAIR, HEAD, 7, 5)
for name, hat in (("staart", False), ("staartrand", True)):
    p = Part(name); mane(p, .010, .060, .004, -.08, .004, hat)
    p.ball((0, 1.700, .148), (.026, .026, .022), ACCENT, HEAD, 9, 6); p.loft([(0, 1.700, .150), (0, 1.690, .200), (0, 1.600, .235), (0, 1.480, .225), (0, 1.380, .200)], [.024, .040, .046, .036, .010], HAIR, [HEAD, (HEAD, TAIL, .3), (HEAD, TAIL, .7), TAIL, TAIL], 9)
p = Part("snor")
for s in (-1, 1): p.loft([(0, 1.611, -.133), (s * .034, 1.606, -.129), (s * .066, 1.592, -.112), (s * .086, 1.606, -.096)], [.014, .017, .011, .004], HAIR, HEAD, 7)
p = Part("muts"); skull(p, CAP, .06, .020, .004); ring_stack(p, [(1.672, .128, .136, .004), (1.680, .136, .144, .004), (1.716, .137, .145, .004), (1.724, .128, .136, .004)], MESH, [(HEAD, HEAD, 0)] * 4, 18, 2.0, (False, False)); p.ball((0, 1.832, .004), (.036, .034, .036), MESH, HEAD, 10, 7)
p = Part("schipper"); ring_stack(p, [(1.700, .122, .129, .004), (1.742, .125, .132, .004), (1.756, .156, .164, .000), (1.782, .160, .168, .004), (1.806, .120, .126, .008), (1.812, .02, .02, .008)], LIGHT, [(HEAD, HEAD, 0)] * 6, 18, 2.0); ring_stack(p, [(1.702, .1245, .1315, .004), (1.738, .1265, .1335, .004)], DARK, [(HEAD, HEAD, 0)] * 2, 18, 2.0, (False, False)); peak(p, DARK, 1.712, .056, .092, .008); p.ball((0, 1.752, -.158), (.026, .022, .010), CAP, HEAD, 9, 6)
p = Part("slip")
for s, t, k in ((-1, TL, SL), (1, TR, SR)): H, K = J[t], J[k]; Dn = V(0, -1, 0); p.loft([H + V(-s * .012, .005, 0), H + Dn * .05, H + Dn * .08], [(.082, .098), (.088, .098), (.080, .090)], LEGS, [(HIPS, t, .45), (HIPS, t, .7), (HIPS, t, .85)], 12, round_=(True, False)); p.loft([H + Dn * .04, H + Dn * .16, K - Dn * .10], [(.080, .090), (.074, .082), .060], SKIN, [(HIPS, t, .7), t, t], 12, round_=(False, False))
# ---------------------------------------------------------------- things to wear
body = lambda y: next((a + (b - a) * (y - y0) / (y1 - y0) for (y0, *a), (y1, *b) in zip([(r[0], *r[1:]) for r in TR_], TR_[1:]) if y0 <= y <= y1), None)
def at(y, a, off):
    rx, rz, z = [np.interp(y, [r[0] for r in TR_], [r[i] for r in TR_]) for i in (1, 2, 3)]; c, q = math.cos(a), math.sin(a)
    return V((rx + off) * math.copysign(abs(c) ** .87, c), y, z - (rz + off) * math.copysign(abs(q) ** .87, q))
p = Part("bib"); H = math.pi / 2
p.grid([[at(y, H + k * w, .008) for k in np.linspace(1, -1, 9)][::-1] for y, w in ((1.00, 1.25), (1.06, 1.05), (1.14, .72), (1.24, .62), (1.32, .60))], LEGS, [spine(y) for y in (1.0, 1.06, 1.14, 1.24, 1.32)], False, (False, False))
p.grid([[at(y, -H + k * w, .008) for k in np.linspace(-1, 1, 7)] for y, w in ((1.00, 1.3), (1.08, 1.0), (1.17, .45))], LEGS, [spine(y) for y in (1.0, 1.08, 1.17)], False, (False, False))
for s in (-1, 1):
    P = [at(1.30, H - s * .50, .010), at(1.38, H - s * .46, .012), at(1.44, H - s * .55, .014) + V(s * .004, 0, 0), V(s * .092, 1.474, .008), at(1.43, -H + s * .55, .014), at(1.32, -H + s * .40, .012), at(1.16, -H + s * .06, .012)]
    p.loft(P, [(.018, .005)] * 7, LEGS, [spine(q[1]) for q in P], 6, V(1, 0, 0)); p.ball(at(1.305, H - s * .50, .017), (.010, .010, .006), LIGHT, CHEST, 7, 4)
p.loft([at(1.17, H, .012), at(1.27, H, .012)], [(.050, .004)] * 2, LEGS, CHEST, 6)
p = Part("vest"); Y = (1.03, 1.05, 1.14, 1.24, 1.34, 1.40, 1.435); O = (.010, .034, .038, .040, .036, .028, .010)
ring = lambda y, o: [at(y, a, o) for a in np.linspace(0, 2 * math.pi, 18, False)]
p.grid([ring(y, o) for y, o in zip(Y, O)], ACCENT, [spine(y) for y in Y], True, (False, False))
for y in (1.10, 1.25): p.grid([ring(y - .014, .041), ring(y - .012, .046), ring(y + .012, .046), ring(y + .014, .041)], DARK, [spine(y)] * 4, True, (False, False)); p.loft([at(y, H, .046), at(y, H, .056)], [(.022, .015)] * 2, LIGHT, CHEST, 8, round_=(False, False))
p.loft([at(1.05, H, .034), at(1.24, H, .042), at(1.40, H, .030)], [(.006, .006)] * 3, DARK, CHEST, 5)
p = Part("blok")  # the old kind: two blocks on your chest and a collar round your neck
for s_ in (-1, 1): p.loft([at(1.10, H - s_ * .46, .030), at(1.20, H - s_ * .46, .040), at(1.34, H - s_ * .46, .040), at(1.41, H - s_ * .50, .030)], [(.052, .034), (.066, .042), (.066, .042), (.050, .032)], ACCENT, [spine(1.10), spine(1.20), CHEST, CHEST], 10, V(1, 0, 0)); p.loft([V(s_ * .085, 1.420, -.110), V(s_ * .125, 1.475, -.03), V(s_ * .105, 1.500, .055), V(0, 1.510, .095)], [.036, .042, .044, .046], ACCENT, CHEST, 9)
p.grid([ring(y, o) for y, o in ((1.125, .012), (1.13, .017), (1.155, .017), (1.16, .012))], DARK, [spine(1.14)] * 4, True, (False, False)); p.loft([at(1.142, H, .018), at(1.142, H, .030)], [(.022, .015)] * 2, LIGHT, CHEST, 8, round_=(False, False))
p = Part("stripes")  # reflective bands on an officer's jacket
for y in (1.08, 1.27): p.grid([ring(y - .018, .008), ring(y + .018, .008)], LIGHT, [spine(y)] * 2, True, (False, False))
p = Part("radio"); p.loft([at(1.33, H - .75, .012), at(1.40, H - .72, .016)], [(.018, .012)] * 2, DARK, CHEST, 6)

if __name__ == "__main__":
    OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "figures"); blob = b""; meta = {"joints": [list(np.round(J[i], 5)) for i in range(16)], "parts": {}}
    for name, part in PARTS.items():
        v, n, uv, uv2, f = part.done(); m = int(len(v)); assert np.isfinite(v).all() and f.max() < m
        meta["parts"][name] = [len(blob), m, len(f)]; blob += v.astype("<f4").tobytes() + n.astype("<f4").tobytes() + uv.astype("<f4").tobytes() + uv2.astype("<f4").tobytes() + f[:, ::-1].astype("<i4").tobytes()
        print("%-9s %4d hoekpunten %4d driehoeken" % (name, m, len(f)))
    meta["size"] = len(blob); open(os.path.join(OUT, "person.bin"), "wb").write(zlib.compress(blob, 9)); json.dump(meta, open(os.path.join(OUT, "person.json"), "w"))
