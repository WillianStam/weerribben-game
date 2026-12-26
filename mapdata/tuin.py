"""Plants for the gardens, and the animals in the meadows: finer versions of the ones in garden.py, the same on every map.
Writes game/figures/garden.bin and .json, laid out like village.bin. world.gd puts them in place of the simple ones."""
import json, math, os, zlib
import numpy as np
import garden
from garden import LEAF, PETAL, DARK, turn
from shapes import Mesh, V, THATCH, unit
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "figures")
A = lambda kind: kind * 10 / 255
HIDE = 18                                                                   # red: where the patches are, green: 0 hide, 1 bare skin
GOLD = 2.39996
def leaf(m, p, out, s, k, n, col):
    """One leaf: widest just below the middle. uv.x = -3 tells the shader that it is loose."""
    q = p + out * k * .55; m.quad([p, q + s * k * .36, p + out * k * 1.3, q - s * k * .36], n, col, LEAF, [(-3, 0)] * 4)
def tufts(m, c, r, col, n, size, seed=1, low=-.55, up=.35):
    """Leaves standing out from a round bush, so that its edge is not a ball."""
    rng = np.random.default_rng(seed); c = V(*c); r = V(*r)
    for i in range(n):
        y = low + (1 - low) * (i + .5) / n; q = math.sqrt(max(0, 1 - y * y)); a = i * GOLD + rng.uniform(-.3, .3); d = V(math.cos(a) * q, y, math.sin(a) * q); p = c + d * r * .93
        out = unit(d + V(rng.uniform(-.5, .5), up + rng.uniform(-.3, .3), rng.uniform(-.5, .5))); s = unit(np.cross(out, d + V(.01, .02, .03))); k = size * rng.uniform(.75, 1.3)
        leaf(m, p - out * k * .2, out, s, k, unit(d + V(0, .5, 0)), V(*col) * rng.uniform(.8, 1.35))
def leafy(m, c, r, col, seg=7, rows=4): m.ball(c, r, col, seg, rows, a=A(LEAF))
def hydrangea(col, seed):
    m = Mesh(); rng = np.random.default_rng(seed); leafy(m, (0, .36, 0), (.46, .38, .46), (.20, .33, .13), 7, 4); tufts(m, (0, .37, 0), (.50, .42, .50), (.30, .47, .19), 60, .115, seed)
    n = 14
    for i in range(n):
        y = -.12 + 1.02 * (i + .5) / n; q = math.sqrt(max(0, 1 - y * y)); a = i * GOLD + rng.uniform(-.2, .2); r = rng.uniform(.105, .15); c = V(math.cos(a) * q * .53, .39 + y * .44, math.sin(a) * q * .53)
        tint = V(*col) * rng.uniform(.85, 1.08) + (V(.10, -.02, .04) if i % 4 == 0 else V(0, 0, 0)); m.ball(c, (r, r * .78, r), np.clip(tint, 0, 1), 6, 4, a=PETAL)
    return m
def rose():
    m = Mesh(); rng = np.random.default_rng(3); leafy(m, (0, .34, 0), (.29, .32, .29), (.17, .29, .12), 6, 4); tufts(m, (0, .37, 0), (.35, .38, .35), (.23, .38, .16), 60, .095, 3)
    for i in range(13):
        y = -.2 + 1.15 * (i + .5) / 13; q = math.sqrt(max(0, 1 - y * y)); a = i * GOLD; c = V(math.cos(a) * q * .39, .38 + y * .41, math.sin(a) * q * .39); k = rng.uniform(.045, .068)
        m.ball(c, (k, k * .85, k), V(.80, .13, .17) * rng.uniform(.85, 1.15) if i % 4 else (.93, .62, .58), 5, 3, a=PETAL)
    return m
def lavender():
    m = Mesh(); rng = np.random.default_rng(5); leafy(m, (0, .11, 0), (.32, .15, .32), (.40, .46, .33), 7, 3); tufts(m, (0, .12, 0), (.36, .20, .36), (.44, .51, .37), 36, .13, 5, 0, .8)
    for i in range(34):
        a = i * GOLD; r = .32 * math.sqrt((i + .5) / 34); d = unit(V(math.cos(a) * r * 1.5, 1, math.sin(a) * r * 1.5)); b = V(math.cos(a) * r, .20, math.sin(a) * r); h = rng.uniform(.22, .34); c = V(.45, .35, .66) * rng.uniform(.85, 1.2)
        m.tube([b + d * h * .35, b + d * h * .62, b + d * (h + .10)], [.006, .024, .003], c, 3, a=PETAL, caps=False)
    return m
def hedge():
    """A metre of hedge; the leaves stick out along the edges, where you see them."""
    m = garden.hedge(); rng = np.random.default_rng(7); _twigs(m, rng, .31, 1.25, 44, .085, (.36, .52, .22)); return m
def low():
    m = garden.low(); rng = np.random.default_rng(8); _twigs(m, rng, .18, .49, 30, .06, (.32, .49, .20)); return m
def _twigs(m, rng, x, y, n, k, col):
    for i in range(n):
        s = 1 if i % 2 else -1; z = -.52 + 1.04 * (i + .5) / n; t = rng.uniform(0, 1)
        if i % 3: p, d = V(s * x * (1 - .10 * t), y - .02, z), V(s * .45, 1, rng.uniform(-.6, .6))
        else: p, d = V(s * x, y * rng.uniform(.25, .95), z), V(s, .5, rng.uniform(-.6, .6))
        d = unit(d); w = unit(V(rng.uniform(-.4, .4), 0, 1)); q = k * rng.uniform(.6, 1.3); leaf(m, p - d * q * .3, d, w, q, unit(V(s * .6, 1, 0)), V(*col) * rng.uniform(.75, 1.25))
def ball():
    m = Mesh(); m.tube([(0, 0, 0), (0, .27, 0), (0, .27, 0), (0, .32, 0)], [.165, .215, .24, .24], (.60, .36, .25), 9); m.tube([(0, .3, 0), (0, .45, 0)], [.03, .03], (.32, .25, .18), 5, caps=False); leafy(m, (0, .70, 0), .39, (.24, .39, .16), 9, 6); tufts(m, (0, .70, 0), (.41, .41, .41), (.31, .48, .20), 90, .07, 6, -.95, .1); return m
def pot():
    m = Mesh(); rng = np.random.default_rng(9); m.tube([(0, 0, 0), (0, .28, 0), (0, .28, 0), (0, .35, 0)], [.16, .225, .255, .255], (.62, .36, .24), 10); leafy(m, (0, .40, 0), (.25, .12, .25), (.24, .38, .15), 7, 3); tufts(m, (0, .39, 0), (.29, .17, .29), (.30, .47, .19), 46, .10, 9, -.1, .2)
    for i in range(13):
        a = i * GOLD; r = .30 * math.sqrt((i + .5) / 13); k = rng.uniform(.045, .07); m.ball((math.cos(a) * r, .58 - r * .35 + rng.uniform(-.02, .04), math.sin(a) * r), (k, k * .8, k), V(.86, .17, .20) * rng.uniform(.85, 1.1) if i % 4 else (.95, .55, .60), 5, 3, a=PETAL)
    return m
def apple():
    m = Mesh(); B = (.36, .30, .23); m.tube([(0, -.1, 0), (.05, .7, .02), (0, 1.35, 0)], [.12, .085, .07], B, 7); rng = np.random.default_rng(12); lobes = []
    for a in (.4, 2.5, 4.6): m.tube([(0, 1.2, 0), (math.cos(a) * .45, 1.75, math.sin(a) * .45), (math.cos(a) * .8, 2.2, math.sin(a) * .8)], [.06, .045, .02], B, 5, caps=False)
    for i in range(9): a = i * GOLD; h = (i + .5) / 9; r = .95 * math.sqrt(max(.04, 1 - (h * 1.6 - .65) ** 2)); lobes.append((V(math.cos(a) * r, 1.62 + 1.15 * h, math.sin(a) * r), rng.uniform(.42, .58), .80 + .30 * h))
    lobes.append((V(0, 2.2, 0), .72, .8))
    for i, (c, k, t) in enumerate(lobes): leafy(m, c, (k, k * .8, k), V(.24, .37, .14) * t, 6, 4); tufts(m, c, (k, k * .8, k), V(.30, .46, .18) * t, 54, .115, 20 + i, -.7, .15)
    for i in range(16):
        c, k, _ = lobes[i % 9]; d = unit(V(c[0], 0, c[2])); d = unit(turn(d, rng.uniform(-.8, .8)) + V(0, rng.uniform(-.7, .3), 0)); m.ball(c + d * k * .98, .062, V(.80, .17, .11) if i % 3 else V(.78, .56, .16), 5, 4)
    return m
def bale():
    """Round bale of silage in pale plastic wrap, with the folds of it at the ends."""
    m = Mesh(); C = V(.73, .79, .68); m.tube([(-.60, .61, 0), (-.54, .61, 0), (0, .61, 0), (.54, .61, 0), (.60, .61, 0)], [.52, .60, .615, .60, .52], C, 18, caps=False)
    for s in (-1, 1):
        for k in range(18):
            a, b = 2 * math.pi * k / 18, 2 * math.pi * (k + 1) / 18; p = lambda t, r, x: V(s * x, .61 + math.cos(t) * r, math.sin(t) * r); m.tri([p(a, .52, .60), p(b, .52, .60), p(0, 0, .56)], V(s, 0, 0), [(0, 0)] * 3, C * (.94 if k % 2 else .80))
    return m
def stack():
    """Bundles of cut reed set up against each other to dry: plumes on top, tied with a rope."""
    m = Mesh(); T = A(THATCH); rng = np.random.default_rng(14)
    for k in range(11):
        a = k * 2 * math.pi / 11 + rng.uniform(-.1, .1); d = V(math.cos(a), 0, math.sin(a)); col = V(.68, .57, .36) * rng.uniform(.88, 1.1); tip = d * rng.uniform(.16, .26)
        m.tube([d * .82, d * .47 + V(0, .85, 0), d * .20 + V(0, 1.62, 0)], [.18, .13, .10], col, 6, a=T, caps=False)
        for q in range(5):
            b = d * .18 + V(rng.uniform(-.09, .09), 1.58, rng.uniform(-.09, .09)); e = b + tip * .8 + V(rng.uniform(-.14, .14), rng.uniform(.45, .72), rng.uniform(-.14, .14)); m.tube([b, b * .4 + e * .6, e], [.022, .040, .004], V(.42, .33, .27) * rng.uniform(.85, 1.25), 3, a=T, caps=False)
    m.tube([(0, 1.36, 0), (0, 1.42, 0)], [.40, .385], (.30, .24, .16), 12, caps=False); return m
# ---- Animals. They face -z.
def skin(m, P, R, field, seg=12, caps=True):
    """A body with a patch value per corner; the shader turns that into sharp black or brown patches."""
    n = len(m.v); m.tube(P, R, (0, 0, 0), seg, a=A(HIDE), caps=caps); m.c[n:] = [(field(p), 0, 0, A(HIDE)) for p in m.v[n:]]
def patches(seed, much):
    rng = np.random.default_rng(seed); K = [(rng.normal(size=3) * 2.6, rng.uniform(0, 6.3)) for _ in range(6)]
    return lambda p: float(np.clip(.5 + much + .22 * sum(math.sin(np.dot(k, p) + f) for k, f in K) / 1.6, 0, 1))
PINK = (.84, .62, .55, 0.0); HORN = (.30, .27, .24)
def pink(m, c, r, seg=7, rows=4): m.ball(c, r, PINK[:3], seg, rows)
def cow(graze):
    m = Mesh(); f = patches(3 if graze else 8, .02); white = lambda p: 0.; dark = lambda p: 1.
    skin(m, [(0, 1.10, 1.04), (0, 1.09, .94), (0, 1.05, .72), (0, .99, .36), (0, .97, 0), (0, 1.00, -.36), (0, 1.05, -.62), (0, 1.10, -.80)], [(.10, .12), (.21, .23), (.28, .32), (.33, .38), (.345, .40), (.30, .37), (.24, .32), (.17, .25)], f, 13)
    skin(m, [(0, 1.31, .92), (0, 1.34, .5), (0, 1.325, 0), (0, 1.335, -.5), (0, 1.28, -.78)], [(.05, .03), (.06, .04), (.05, .03), (.06, .035), (.03, .02)], f, 6)      # spine
    for s in (-1, 1): skin(m, [(s * .19, 1.36, .80), (s * .22, 1.12, .86), (s * .19, .82, .90)], [(.05, .05), (.10, .20), (.07, .12)], f, 7)                              # hips
    for s in (-1, 1):
        for z, kn, t in ((-.56, .015, .3 if graze and s > 0 else 0), (.84, -.03, 0)):
            legs = lambda p: 0. if p[1] < .55 else f(p) * .55; skin(m, [(s * .19, .88, z), (s * .185, .62, z + kn), (s * .18, .44, z + kn * 2 - t * .25), (s * .18, .16, z + kn - t * .55), (s * .18, .07, z - t * .6)], [(.105, .13), (.068, .085), (.055, .062), (.042, .045), (.052, .058)], legs, 7, False); m.tube([(s * .18, .085, z - .01 - t * .6), (s * .18, 0, z - .03 - t * .6)], [(.052, .060), (.062, .076)], HORN, 7)
    pink(m, (0, .70, .56), (.15, .13, .19), 8, 5); [pink(m, (x, .57, z), (.022, .055, .022), 5, 3) for x in (-.07, .07) for z in (.48, .64)]
    m_tail(m, (0, 1.30, 1.02), .62, white)
    if graze: neck, poll, nose = [(0, 1.12, -.72), (0, .98, -1.00), (0, .66, -1.33)], V(0, .60, -1.36), V(0, .15, -1.56)
    else: neck, poll, nose = [(0, 1.16, -.72), (0, 1.30, -.95), (0, 1.46, -1.17)], V(0, 1.50, -1.20), V(0, 1.30, -1.62)
    side = lambda p: 1. if f(p) > .3 or True else 0.; skin(m, neck, [(.17, .27), (.12, .20), (.095, .14)], side, 10)
    d = unit(nose - poll); u = unit(np.cross(V(1, 0, 0), d)); u = u if u[1] * (0 if graze else 1) + u[2] * (-1 if graze else 0) > 0 else -u; at = lambda x, y, z: poll + V(x, 0, 0) + u * y + d * z; L = np.linalg.norm(nose - poll)
    blaze = lambda p: 0. if np.dot(p - poll, u) > .062 and abs(p[0]) < .05 else 1.
    skin(m, [at(0, .02, -.10), at(0, .03, 0), at(0, .02, L * .35), at(0, .0, L * .70), at(0, -.01, L * .92)], [(.06, .06), (.115, .115), (.10, .11), (.072, .078), (.070, .066)], blaze, 10); m.ball(at(0, -.015, L * .97), (.074, .060, .066), (.70, .54, .50), 8, 5)
    for s in (-1, 1):
        m.ball(at(s * .030, .012, L * .97 + .055), (.014, .016, .014), DARK, 5, 3); m.ball(at(s * .098, .045, L * .24), (.018, .026, .026), (.03, .025, .02), 6, 4)
        e = at(s * .11, .045, .0); m.tube([e, e + V(s * .10, .02, 0) - d * .02, e + V(s * .20, -.02, 0) - d * .02], [(.025, .025), (.030, .062), (.008, .012)], (.10, .085, .08), 6); m.box(e + V(s * .13, -.045, 0) + u * .02, (.045, .055, .012), (.92, .78, .12))
    return m
def m_tail(m, at, l, f):
    p = V(*at); skin(m, [p, p + V(0, -.02, .06), p + V(0, -l * .5, .09), p + V(0, -l, .07)], [.030, .026, .018, .014], f, 5, False); skin(m, [p + V(0, -l * .95, .07), p + V(0, -l * 1.15, .08), p + V(0, -l * 1.4, .07)], [.016, .045, .008], lambda q: 1., 6)
def sheep(graze=True):
    """Texel sheep: a woolly barrel with a white face."""
    m = Mesh(); W, F = (.86, .82, .72), (.90, .87, .82); rng = np.random.default_rng(21); K = A(19)
    m.tube([(0, .60, .52), (0, .62, .46), (0, .60, .20), (0, .59, -.10), (0, .62, -.36), (0, .66, -.48)], [(.10, .10), (.20, .20), (.26, .25), (.26, .25), (.21, .22), (.12, .13)], W, 11, a=K)
    for i in range(60):
        a = i * GOLD; z = -.42 + .90 * (i + .5) / 60; q = math.cos(a); y = math.sin(a)
        if y < -.75: continue
        k = .84 if abs(z) < .28 else .62; m.ball((q * .235 * k, .60 + y * .225 * k, z), .088 * rng.uniform(.8, 1.2), V(*W) * rng.uniform(.93, 1.08), 5, 3, a=K)
    for s in (-1, 1):
        for z in (-.30, .36): m.tube([(s * .11, .46, z), (s * .11, .22, z + .01), (s * .11, .05, z), (s * .11, 0, z - .01)], [.052, .028, .024, .032], F, 6); m.tube([(s * .11, .04, z - .01), (s * .11, 0, z - .015)], [.030, .034], DARK, 6)
    neck, poll, nose = (V(0, .52, -.60), V(0, .33, -.70), V(0, .09, -.80)) if graze else (V(0, .80, -.56), V(0, .92, -.64), V(0, .84, -.88)); m.tube([(0, .66, -.40), neck, poll], [(.15, .16), (.115, .12), (.085, .09)], W, 9, a=K); d = nose - poll
    m.tube([poll - d * .15, poll + d * .15, poll + d * .65, nose], [(.055, .06), (.078, .085), (.058, .062), (.036, .034)], F, 8); m.ball(nose, (.030, .024, .026), (.36, .26, .25), 6, 4)
    for s in (-1, 1): e = poll + V(s * .06, .02, .01); m.tube([e, e + V(s * .08, .015, .0), e + V(s * .15, -.015, 0)], [(.014, .014), (.018, .034), (.004, .006)], F, 5); m.ball(poll + d * .32 + V(s * .066, .01, -.01), .014, (.04, .035, .03), 5, 3)
    m.tube([(0, .66, .52), (0, .52, .56), (0, .44, .55)], [.045, .035, .02], W, 5, a=K); return m
def lamb(): m = Mesh(); garden.add(m, sheep(False), 0, 0, 0, 0, .58); return m
def models(): return {"hydrangea0": hydrangea((.40, .48, .82), 13), "hydrangea1": hydrangea((.86, .48, .62), 14), "hydrangea2": hydrangea((.92, .91, .84), 12), "rose": rose(), "lavender": lavender(), "hedge": hedge(), "low": low(), "ball": ball(), "pot": pot(), "apple": apple(), "bale": bale(), "stack": stack(), "cow0": cow(True), "cow1": cow(False), "sheep0": sheep(True), "sheep1": sheep(False), "lamb": lamb()}
if __name__ == "__main__":
    blob, head = b"", []
    for name, m in models().items(): head.append([name, 0, 0, len(m.v)]); blob += b"".join(a.tobytes() for a in m.arrays())
    pack = zlib.compress(blob, 9); open(os.path.join(OUT, "garden.bin"), "wb").write(pack); json.dump(dict(size=len(blob), meshes=head), open(os.path.join(OUT, "garden.json"), "w"), separators=(",", ":")); print([(h[0], h[3] // 3) for h in head], len(pack))
