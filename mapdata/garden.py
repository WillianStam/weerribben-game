"""Small things for gardens and land, low in triangles. They stand on y = 0 and face -z; a segment of hedge or fence runs 1 m along z."""
import math
import numpy as np
from shapes import Mesh, V, PLAIN, PLANKS, THATCH, BLOOM
LEAF = 10; PETAL = BLOOM * 10 / 255; WHITE, WOOD, DARK = (.88, .87, .82), (.46, .38, .28), (.20, .17, .13)
def turn(p, a): c, s = math.cos(a), math.sin(a); return V(p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)
def leafy(m, c, r, col, seg=7, rows=4): m.ball(c, r, col, seg, rows, a=LEAF * 10 / 255)
def hydrangea(col, n=13):
    m = Mesh(); rng = np.random.default_rng(n); leafy(m, (0, .38, 0), (.52, .42, .52), (.26, .40, .18), 8, 4)
    for i in range(n):
        a = i * 2.4; h = .22 + .62 * ((i * 7) % n) / n; r = .50 * math.sqrt(max(0, 1 - ((h - .38) / .46) ** 2)); m.ball((math.cos(a) * r, h, math.sin(a) * r), .135, V(*col) * rng.uniform(.82, 1.1), 5, 3, a=PETAL)
    return m
def rose():
    m = Mesh(); leafy(m, (0, .36, 0), (.36, .38, .36), (.22, .36, .15), 7, 4)
    for i in range(10): a = i * 2.4; h = .25 + .5 * ((i * 3) % 10) / 10; r = .36 * math.sqrt(max(0, 1 - ((h - .36) / .42) ** 2)); m.ball((math.cos(a) * r, h, math.sin(a) * r), .065, (.82, .16, .20) if i % 3 else (.93, .62, .58), 5, 3, a=PETAL)
    return m
def lavender():
    m = Mesh(); leafy(m, (0, .14, 0), (.40, .18, .40), (.42, .48, .34), 7, 3)
    for i in range(22): a = i * 2.4; r = .36 * math.sqrt((i + .5) / 22); b = V(math.cos(a) * r, .2, math.sin(a) * r); m.bar(b, b * V(1.35, 1, 1.35) + V(0, .34, 0), .05, (.46, .36, .66) if i % 2 else (.55, .44, .74), BLOOM)
    return m
def hedge(): m = Mesh(); m.box((0, .62, 0), (.62, 1.26, 1.04), (.32, .46, .20), LEAF, None, "y"); return m
def low(): m = Mesh(); m.box((0, .24, 0), (.36, .50, 1.03), (.28, .43, .18), LEAF, None, "y"); return m
def picket():
    m = Mesh()
    for y in (.28, .66): m.box((.03, y, 0), (.03, .07, 1.02), WHITE, PLAIN, None, "zZ")
    for k in range(6): z = -.417 + k / 6; m.box((0, .44, z), (.025, .84, .085), WHITE, PLAIN, None, "yY"); m.quad([(-.012, .86, z - .042), (-.012, .86, z + .042), (-.012, .93, z), (-.012, .93, z)], V(-1, 0, 0), WHITE)
    m.box((.04, .45, -.5), (.09, 1.0, .09), WHITE); return m
def picket_far(): m = Mesh(); m.box((0, .28, 0), (.03, .10, 1.02), WHITE, PLAIN, None, "zZy"); m.box((0, .68, 0), (.03, .34, 1.02), (.70, .72, .62), PLAIN, None, "zZy"); return m
def ball(): m = Mesh(); m.tube([(0, 0, 0), (0, .3, 0)], [.17, .22], (.60, .36, .25), 8); leafy(m, (0, .68, 0), .42, (.28, .44, .19), 9, 6); return m
def pot():
    m = Mesh(); m.tube([(0, 0, 0), (0, .34, 0), (0, .36, 0)], [.17, .25, .25], (.62, .36, .24), 9); leafy(m, (0, .42, 0), (.28, .16, .28), (.26, .42, .16), 7, 3)
    for i in range(11): a = i * 2.4; r = .27 * math.sqrt((i + .5) / 11); m.ball((math.cos(a) * r, .55 - r * .3, math.sin(a) * r), .07, (.88, .20, .24) if i % 3 else (.95, .55, .60), 5, 3, a=PETAL)
    return m
def terrace():
    m = Mesh(); m.box((0, .03, 0), (3.4, .06, 3.0), (.62, .60, .56), PLANKS, None, "y"); m.tube([(0, .05, 0), (0, 2.35, 0)], [.03, .03], WOOD, 6); m.tube([(0, .74, 0), (0, .79, 0)], [.62, .62], WOOD, 12)
    top = V(0, 2.55, 0); rim = [V(math.cos(a) * 1.45, 2.05, math.sin(a) * 1.45) for a in np.linspace(0, 2 * math.pi, 9)]
    for k, (a, b) in enumerate(zip(rim, rim[1:])): m.tri([top, a, b], (a + b) / 2 * V(1, 0, 1) + V(0, 2.5, 0), [(0, 0)] * 3, (.85, .33, .20) if k % 2 else (.93, .90, .82)); m.quad([a, b, b - V(0, .16, 0), a - V(0, .16, 0)], (a + b) * V(1, 0, 1), (.85, .33, .20) if k % 2 else (.93, .90, .82))
    for k in range(4):
        a = .5 + k * math.pi / 2; q = lambda p: turn(V(*p) + V(0, 0, 1.05), a); ax = [turn(V(1, 0, 0), a), V(0, 1, 0), turn(V(0, 0, 1), a)]; m.box(q((0, .45, 0)), (.44, .04, .42), WHITE, PLAIN, ax); m.box(q((0, .72, .20)), (.44, .42, .04), WHITE, PLAIN, ax)
        for sx in (-.19, .19):
            for sz in (-.17, .17): m.bar(q((sx, .05, sz)), q((sx, .45, sz)), .035, WHITE)
    m.tube([(.2, .79, .1), (.2, .96, .1)], [.05, .02], (.20, .42, .20), 6); m.box((-.2, .84, -.12), (.2, .10, .14), (.80, .62, .20)); return m
def laundry():
    m = Mesh(); cols = [(.90, .89, .85), (.75, .22, .18), (.20, .36, .58), (.92, .78, .36), (.86, .86, .88), (.36, .50, .34)]
    for x in (-1.9, 1.9): m.bar((x, 0, 0), (x, 1.95, 0), .08, WOOD); m.bar((x, 1.85, -.4), (x, 1.85, .4), .06, WOOD)
    for z in (-.32, .32): m.bar((-1.9, 1.86, z), (1.9, 1.86, z), .012, (.8, .8, .8))
    for i in range(9): x = -1.55 + (i % 5) * .75 + (.3 if i > 4 else 0); w, h, z = .5 - .1 * (i % 2), .85 - .25 * (i % 3), -.32 if i < 5 else .32; m.quad([(x, 1.86, z), (x + w, 1.86, z), (x + w * .95, 1.86 - h, z + .06), (x + .02, 1.86 - h, z + .08)], V(0, .1, -1), cols[i % 6])
    return m
def trampoline():
    m = Mesh(); R = 1.75; ring = [V(math.cos(a), 0, math.sin(a)) for a in np.linspace(0, 2 * math.pi, 15)]
    for a, b in zip(ring, ring[1:]): m.tri([V(0, .72, 0), a * (R - .25) + V(0, .75, 0), b * (R - .25) + V(0, .75, 0)], V(0, 1, 0), [(0, 0)] * 3, (.06, .06, .07)); m.quad([a * (R - .25) + V(0, .78, 0), b * (R - .25) + V(0, .78, 0), b * R + V(0, .76, 0), a * R + V(0, .76, 0)], V(0, 1, 0), (.10, .36, .66)); m.quad([a * R + V(0, .78, 0), b * R + V(0, .78, 0), b * R + V(0, .66, 0), a * R + V(0, .66, 0)], a + b, (.08, .30, .56))
    for a in ring[:-1:2]: m.bar(a * (R - .05), a * (R - .05) + V(0, .7, 0), .05, (.60, .62, .64)); m.bar(a * R + V(0, .7, 0), a * R + V(0, 2.4, 0), .045, (.12, .13, .15))
    for a, b in zip(ring[::2], ring[2::2]): m.bar(a * R + V(0, 2.38, 0), b * R + V(0, 2.38, 0), .03, (.12, .13, .15)); m.bar(a * R + V(0, 1.6, 0), b * R + V(0, 1.6, 0), .012, (.12, .13, .15))
    return m
def flagpole():
    m = Mesh(); m.tube([(0, 0, 0), (0, 6.2, 0)], [.055, .035], WHITE, 6); m.ball((0, 6.25, 0), .08, (.85, .68, .20), 6, 4)
    for k, c in enumerate(((.70, .10, .12), (.92, .92, .90), (.10, .20, .48))):
        X = np.linspace(0, 1.6, 6); f = lambda x, y: V(x, y - .10 * x * x * .4, .10 * math.sin(x * 4.2)); y = 6.0 - .33 * k
        for a, b in zip(X, X[1:]): m.quad([f(a, y), f(b, y), f(b, y - .33), f(a, y - .33)], V(.2 * math.cos(a * 4.2), 0, 1), c)
    return m
def apple():
    m = Mesh(); m.tube([(0, -.1, 0), (.05, .8, .02), (0, 1.5, 0)], [.11, .08, .06], (.36, .30, .23), 6)
    for a in (.4, 2.5, 4.6): m.tube([(0, 1.25, 0), (math.cos(a) * .42, 1.75, math.sin(a) * .42), (math.cos(a) * .7, 2.2, math.sin(a) * .7)], [.05, .04, .02], (.36, .30, .23), 5)
    for i in range(13): a = i * 2.4; h = i / 12; r = 1.02 * math.sqrt(max(.05, 1 - (h * 1.7 - .75) ** 2)); k = .40 + .13 * ((i * 5) % 4) / 3; leafy(m, (math.cos(a) * r, 1.62 + 1.25 * h, math.sin(a) * r), (k, k * .78, k), V(.27, .40, .16) * (.82 + .32 * h), 6, 4)
    leafy(m, (0, 2.2, 0), (.75, .60, .75), (.22, .34, .13), 7, 4)
    for i in range(14): a = i * 2.4 + .7; h = .12 + .7 * ((i * 5) % 14) / 14; r = 1.36 * math.sqrt(max(.05, 1 - (h * 1.7 - .75) ** 2)); m.ball((math.cos(a) * r, 1.52 + 1.1 * h, math.sin(a) * r), .075, (.82, .20, .12), 5, 3)
    return m
# ---- What lies about in a yard. These go straight into the village mesh.
def veg():
    """Kitchen garden: cabbages, beans on sticks, a scarecrow that has seen better days."""
    m = Mesh(); m.box((0, .07, 0), (3.6, .14, 2.6), (.23, .16, .11), STONE_, None, "y")
    for s in (-1, 1): m.box((s * 1.84, .11, 0), (.08, .24, 2.7), WOOD, PLANKS, None, "y"); m.box((0, .11, s * 1.34), (3.7, .24, .08), WOOD, PLANKS, None, "y")
    for i in range(7): m.ball((-1.5 + i * .5, .22, -.95), (.17, .14, .17), (.40, .58, .30) if i % 3 else (.42, .26, .42), 6, 3)
    for i in range(9): leafy(m, (-1.55 + i * .39, .20, -.35), (.13, .12, .13), (.34, .54, .18), 5, 3)
    for i in range(6):
        x = -1.45 + i * .42
        for s in (-1, 1): m.bar((x, .1, .75 + s * .32), (x, 1.75, .75), .03, (.62, .50, .32))
        leafy(m, (x, .85, .75), (.17, .68, .24), (.26, .44, .15), 5, 4)
    m.bar((-1.42, 1.70, .75), (.68, 1.70, .75), .03, (.62, .50, .32))
    m.bar((1.35, 0, .55), (1.35, 1.75, .55), .06, WOOD); m.bar((.75, 1.35, .55), (1.95, 1.35, .55), .05, WOOD); m.box((1.35, 1.12, .55), (.46, .62, .20), (.62, .20, .16)); m.box((1.0, 1.32, .55), (.36, .16, .15), (.62, .20, .16)); m.box((1.70, 1.32, .55), (.36, .16, .15), (.62, .20, .16))
    m.ball((1.35, 1.66, .55), .15, (.86, .74, .50), 7, 5); m.tube([(1.35, 1.74, .55), (1.35, 1.76, .55)], [.30, .28], (.45, .33, .18), 9); m.tube([(1.35, 1.75, .55), (1.38, 1.98, .55)], [.16, .09], (.45, .33, .18), 8); return m
def gnome():
    m = Mesh(); m.tube([(0, 0, 0), (0, .10, 0), (0, .34, 0), (0, .40, 0)], [.12, .15, .11, .07], (.16, .34, .60), 8); m.ball((0, .47, 0), .10, (.90, .66, .52), 7, 5); m.tube([(0, .50, 0), (0, .60, .01), (.02, .82, .05)], [.115, .09, .005], (.80, .12, .10), 8)
    m.ball((0, .40, -.07), (.09, .13, .06), (.92, .92, .90), 6, 4); m.ball((0, .48, -.10), .026, (.88, .48, .40), 5, 3); m.bar((.17, 0, -.05), (.17, .72, -.05), .02, WOOD)
    for s in (-1, 1): m.ball((s * .06, .03, -.06), (.05, .035, .09), DARK, 5, 3); m.ball((s * .14, .28, -.04), .045, (.90, .66, .52), 5, 3)
    return m
def gnomes(): m = Mesh(); [add(m, gnome(), x, z, a, 0, k) for x, z, a, k in ((0, 0, .1, 1.1), (.55, .25, -.4, .9), (-.5, .3, .5, 1.0))]; m.box((0, .02, .1), (1.8, .04, 1.2), (.52, .54, .48), STONE_, None, "y"); return m
def tub():
    """Grandmother's bath, now a flower bed."""
    m = Mesh(); n = 14; ring = lambda y, rx, rz: [V(math.cos(a) * rx, y, math.sin(a) * rz) for a in np.linspace(0, 2 * math.pi, n + 1)]
    for lo, hi, c in ((ring(.14, .52, .26), ring(.60, .80, .38), WHITE), (ring(.60, .80, .38), ring(.64, .86, .43), WHITE), (ring(.64, .86, .43), ring(.61, .74, .32), WHITE)):
        for k in range(n): m.quad([lo[k], lo[k + 1], hi[k + 1], hi[k]], (lo[k] + lo[k + 1]) * V(1, 0, 1) + V(0, .1, 0), c)
    for x in (-.45, .45):
        for z in (-.2, .2): m.tube([(x, 0, z), (x * .95, .20, z * .9)], [.05, .035], (.70, .58, .30), 5)
    m.tube([(.86, .62, 0), (.86, .92, 0), (.66, .96, 0)], [.025, .025, .02], (.72, .74, .75), 5); leafy(m, (0, .66, 0), (.70, .16, .32), (.26, .42, .16), 9, 4)
    for i in range(20): a = i * 2.4; r = math.sqrt((i + .5) / 20); m.ball((math.cos(a) * r * .66, .82 - r * .12, math.sin(a) * r * .30), .06, ((.92, .72, .20), (.86, .30, .22), (.95, .92, .88), (.62, .34, .66))[i % 4], 5, 3)
    return m
def tractor():
    """Old red tractor that has not moved since 1987."""
    m = Mesh(); R, G, K = (.62, .16, .11), (.52, .53, .52), (.07, .07, .075); m.box((0, .98, -.55), (.56, .52, 1.55), R); m.box((0, 1.27, -.55), (.44, .08, 1.45), V(*R) * .85); m.box((0, .98, -1.34), (.46, .44, .05), (.80, .78, .70)); m.box((0, .72, .35), (.42, .36, 1.1), G)
    for k in range(5): m.box((0, .80 + k * .085, -1.375), (.42, .02, .03), K)
    for s in (-1, 1):
        for (x, y, z, r, w) in ((.72, .74, .62, .74, .30), (.60, .42, -1.05, .42, .18)):
            c = V(s * x, y, z); m.tube([c - V(w / 2, 0, 0), c - V(w / 2 - .03, 0, 0), c + V(w / 2 - .03, 0, 0), c + V(w / 2, 0, 0)], [r * .9, r, r, r * .9], K, 14); m.tube([c - V(w / 2 + .01, 0, 0), c + V(w / 2 + .01, 0, 0)], [r * .58] * 2, (.80, .62, .20), 12)
            for k in range(12): a = k * math.pi / 6; q = c + V(0, math.cos(a), math.sin(a)) * r; m.box(q, (w, .05, .10), K, PLAIN, [V(1, 0, 0), V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))])
        P = [V(s * .72, .74 + .86 * math.sin(a), .62 + .86 * math.cos(a)) for a in np.linspace(.3, 2.6, 7)]
        for a, b in zip(P, P[1:]): m.quad([a - V(.2, 0, 0), a + V(.2, 0, 0), b + V(.2, 0, 0), b - V(.2, 0, 0)], (a + b) / 2 - V(s * .72, .74, .62), R)
        m.tube([(s * .20, 1.18, -1.38), (s * .20, 1.18, -1.46)], [.07, .09], (.90, .86, .66), 8)
    m.tube([(.16, 1.3, -.75), (.16, 1.95, -.75)], [.035, .045], DARK, 6); m.box((0, 1.12, .62), (.46, .06, .40), DARK); m.box((0, 1.30, .83), (.46, .32, .05), DARK)
    m.tube([(0, 1.2, -.02), (0, 1.52, .20)], [.02, .02], K, 5); W = [V(0, 1.54, .22) + V(math.cos(a), .55 * math.sin(a), .83 * math.sin(a)) * .20 for a in np.linspace(0, 2 * math.pi, 11)]; m.tube(W, [.018] * 11, K, 4, caps=False)
    for x, z in ((-.9, .3), (.95, -.2), (-.7, -1.3), (.8, 1.2)): leafy(m, (x, .16, z), (.32, .30, .32), (.36, .50, .18), 6, 3)
    return m
def hen(c, comb=True):
    m = Mesh(); m.ball((0, .26, 0), (.12, .13, .18), c, 7, 5); m.tube([(0, .30, -.12), (0, .46, -.19)], [.075, .05], c, 6); m.ball((0, .49, -.20), .055, c, 6, 4); m.tube([(0, .49, -.24), (0, .48, -.30)], [.02, .004], (.90, .62, .16), 4); m.tube([(0, .30, .12), (0, .46, .27)], [.09, .02], V(*c) * .8, 5)
    m.box((0, .55, -.20), (.015, .06, .09), (.80, .10, .08)); [m.bar((s * .05, 0, 0), (s * .05, .16, 0), .018, (.88, .62, .18)) for s in (-1, 1)]; return m
def hens():
    m = Mesh(); W2 = (.40, .28, .20); m.box((0, .75, .3), (1.5, .8, 1.0), W2, PLANKS)
    for s in (-1, 1): m.quad([(-.88, 1.10, .3 + s * .68), (.88, 1.10, .3 + s * .68), (.88, 1.55, .3), (-.88, 1.55, .3)], V(0, 1, s), (.24, .30, .26)); m.tri([(s * .75, 1.15, -.2), (s * .75, 1.15, .8), (s * .75, 1.53, .3)], V(s, 0, 0), [(0, 0), (1, 0), (.5, .5)], W2, PLANKS)
    for x in (-.65, .65):
        for z in (-.12, .72): m.bar((x, 0, z), (x, .4, z), .07, DARK)
    m.box((-.25, .72, -.21), (.34, .44, .02), (.05, .04, .04)); m.box((.35, .85, -.21), (.36, .28, .02), WHITE); m.quad([(-.42, .50, -.22), (-.08, .50, -.22), (-.08, .02, -1.05), (-.42, .02, -1.05)], V(0, 1, -.5), WOOD, PLANKS)
    for x, z, a, c in ((.7, -.9, .4, (.62, .32, .16)), (1.3, -.3, 2.0, (.88, .86, .80)), (-.9, -1.2, -.8, (.58, .28, .14)), (.1, -1.7, 1.2, (.16, .15, .16)), (-1.4, -.2, 3.5, (.86, .84, .78))): add(m, hen(c), x, z, a, 0, 1)
    return m
def rack():
    """An upside-down canoe on trestles, with somebody's paint pots underneath."""
    m = Mesh(); C_ = (.20, .44, .40); Y = np.linspace(-2.2, 2.2, 9); q = lambda y, a: V(math.cos(a) * .40 * (1 - abs(y / 2.25) ** 2.4), .92 + .34 * math.sin(a) * (1 - .5 * abs(y / 2.25) ** 3), y); A = np.linspace(0, math.pi, 7)
    for a, b in zip(Y, Y[1:]):
        for s, t in zip(A, A[1:]): m.quad([q(a, s), q(b, s), q(b, t), q(a, t)], V(math.cos((s + t) / 2), math.sin((s + t) / 2) + .1, 0), C_)
    for z in (-1.2, 1.2):
        m.bar((-.55, .88, z), (.55, .88, z), .08, WOOD)
        for s in (-1, 1): m.bar((s * .45, .88, z), (s * .55, 0, z - .22), .06, WOOD); m.bar((s * .45, .88, z), (s * .55, 0, z + .22), .06, WOOD)
    for x, z, c in ((-.2, .3, (.20, .44, .40)), (.15, .1, (.80, .78, .74)), (.05, -.4, (.75, .26, .16))): m.tube([(x, 0, z), (x, .2, z)], [.10, .10], G_, 8); m.tube([(x, .2, z), (x, .21, z)], [.085, .085], c, 8)
    return m
G_ = (.60, .62, .63); STONE_ = 9
def stork():
    """Nest on a pole, with the two storks at home."""
    m = Mesh(); rng = np.random.default_rng(4); W, K, R = (.92, .91, .87), (.08, .08, .09), (.82, .26, .12); m.tube([(0, -.2, 0), (0, 7.4, 0)], [.16, .12], (.42, .34, .26), 7); m.tube([(0, 7.35, 0), (0, 7.45, 0)], [.62, .66], WOOD, 10)
    for a in (0, 1.57, 3.14, 4.71): m.bar((math.cos(a) * .1, 6.7, math.sin(a) * .1), (math.cos(a) * .55, 7.35, math.sin(a) * .55), .06, WOOD)
    m.tube([(0, 7.42, 0), (0, 7.62, 0), (0, 7.90, 0), (0, 7.86, 0)], [.56, .80, .76, .50], (.40, .32, .22), 12)
    for i in range(34): a = rng.uniform(0, 6.3); p = V(math.cos(a) * .72, rng.uniform(7.5, 7.95), math.sin(a) * .72); d = V(-math.sin(a), rng.uniform(-.25, .35), math.cos(a)) * rng.uniform(.25, .5) + V(math.cos(a), 0, math.sin(a)) * rng.uniform(-.05, .2); m.bar(p - d, p + d, .025, V(.44, .35, .24) * rng.uniform(.7, 1.2))
    def bird(x, z, a, up):
        b = Mesh(); h = .62 if up else .12; b.ball((0, h + .16, 0), (.17, .18, .34), W, 8, 5); b.ball((0, h + .17, .20), (.15, .12, .30), K, 7, 4); b.tube([(0, h + .22, -.24), (0, h + .46, -.40), (0, h + .72, -.38)], [.09, .055, .045], W, 6); b.ball((0, h + .76, -.40), (.065, .06, .085), W, 6, 4); b.tube([(0, h + .76, -.46), (0, h + .70, -.82)], [.028, .006], R, 5)
        if up: [b.bar((s * .07, 0, .02), (s * .07, h + .05, .02), .025, R) for s in (-1, 1)]
        add(m, b, x, z, a, 7.86, 1)
    bird(.12, .1, .5, True); bird(-.25, -.12, -1.3, False); return m
def add(m, o, x, z, yaw, y=0., k=1.):
    """Puts a copy of one mesh into another."""
    p = V(x, y, z); m.v += [turn(np.asarray(v) * k, yaw) + p for v in o.v]; m.n += [turn(n, yaw) for n in o.n]; m.t += o.t; m.c += o.c

def cow(graze):
    m = Mesh(); W, K = (.90, .88, .84), (.09, .08, .08)
    m.tube([(0, 1.02, .98), (0, 1.02, .80), (0, 1.00, .1), (0, 1.02, -.55), (0, 1.06, -.86)], [(.14, .20), (.31, .34), (.36, .40), (.30, .37), (.16, .25)], W, 9)
    for p, r in (((.24, 1.12, .55), (.14, .24, .30)), ((-.25, 1.08, .0), (.14, .28, .34)), ((.22, 1.10, -.52), (.13, .26, .22)), ((0, 1.33, .2), (.22, .09, .34)), ((-.2, 1.1, .72), (.14, .2, .18))): m.ball(p, r, K, 7, 5)
    for x in (-.19, .19):
        for z in (-.62, .74): m.tube([(x, .80, z), (x, .42, z + .02), (x, 0, z)], [.10, .06, .055], W, 5)
    m.ball((0, .66, .60), (.14, .12, .18), (.86, .62, .56), 6, 4); m.tube([(0, 1.25, .98), (0, 1.0, 1.12), (0, .55, 1.08)], [.03, .02, .04], W, 4)
    n, hd = (V(0, .55, -1.38), V(0, .22, -1.62)) if graze else (V(0, 1.42, -1.16), V(0, 1.34, -1.56)); m.tube([(0, 1.10, -.76), n], [(.15, .24), (.10, .14)], K, 7); m.tube([n + (n - hd) * .3, (n + hd) / 2, hd], [(.12, .12), (.12, .12), (.085, .08)], K, 7); m.ball(hd, (.09, .08, .09), (.80, .62, .56), 6, 4)
    for s in (-1, 1): m.ball(n + V(s * .19, .04, 0), (.10, .04, .05), K, 5, 3)
    return m
def bale():
    m = Mesh(); m.tube([(-.62, .62, 0), (-.60, .62, 0), (.60, .62, 0), (.62, .62, 0)], [.56, .63, .63, .56], (.72, .78, .66), 13); return m
def stack():
    """Bundles of cut reed set up against each other to dry."""
    m = Mesh()
    for k in range(7): a = k * 2 * math.pi / 7; d = V(math.cos(a), 0, math.sin(a)); m.tube([d * .78, d * .42 + V(0, .85, 0), d * .16 + V(0, 1.62, 0)], [.23, .15, .12], (.66, .55, .34), 6, a=THATCH * 10 / 255); m.tube([d * .16 + V(0, 1.6, 0), d * .02 + V(0, 2.15, 0)], [.13, .20], (.44, .33, .25), 6, a=THATCH * 10 / 255)
    m.tube([(0, 1.36, 0), (0, 1.44, 0)], [.40, .38], (.30, .24, .16), 8, caps=False); return m
def models():
    r = {"hydrangea0": hydrangea((.38, .48, .80)), "hydrangea1": hydrangea((.86, .50, .62), 14), "hydrangea2": hydrangea((.92, .91, .84), 12), "rose": rose(), "lavender": lavender(), "hedge": hedge(), "low": low(), "picket": picket(), "picket_far": picket_far(), "ball": ball(), "pot": pot(), "terrace": terrace(), "laundry": laundry(), "trampoline": trampoline(), "flagpole": flagpole(), "apple": apple(), "cow0": cow(True), "cow1": cow(False), "bale": bale(), "stack": stack()}
    print("tuinmodellen", {k: len(m.v) // 3 for k, m in r.items()}); return r
