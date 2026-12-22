"""Small things for gardens and land, low in triangles. They stand on y = 0 and face -z; a segment of hedge or fence runs 1 m along z."""
import math
import numpy as np
from shapes import Mesh, V, PLAIN, PLANKS, THATCH
LEAF = 10; WHITE, WOOD, DARK = (.88, .87, .82), (.46, .38, .28), (.20, .17, .13)
def turn(p, a): c, s = math.cos(a), math.sin(a); return V(p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)
def leafy(m, c, r, col, seg=7, rows=4): m.ball(c, r, col, seg, rows, a=LEAF * 10 / 255)
def hydrangea(col, n=13):
    m = Mesh(); rng = np.random.default_rng(n); leafy(m, (0, .38, 0), (.52, .42, .52), (.26, .40, .18), 8, 4)
    for i in range(n):
        a = i * 2.4; h = .22 + .62 * ((i * 7) % n) / n; r = .50 * math.sqrt(max(0, 1 - ((h - .38) / .46) ** 2)); m.ball((math.cos(a) * r, h, math.sin(a) * r), .135, V(*col) * rng.uniform(.82, 1.1), 5, 3)
    return m
def rose():
    m = Mesh(); leafy(m, (0, .36, 0), (.36, .38, .36), (.22, .36, .15), 7, 4)
    for i in range(10): a = i * 2.4; h = .25 + .5 * ((i * 3) % 10) / 10; r = .36 * math.sqrt(max(0, 1 - ((h - .36) / .42) ** 2)); m.ball((math.cos(a) * r, h, math.sin(a) * r), .065, (.82, .16, .20) if i % 3 else (.93, .62, .58), 5, 3)
    return m
def lavender():
    m = Mesh(); leafy(m, (0, .14, 0), (.40, .18, .40), (.42, .48, .34), 7, 3)
    for i in range(22): a = i * 2.4; r = .36 * math.sqrt((i + .5) / 22); b = V(math.cos(a) * r, .2, math.sin(a) * r); m.bar(b, b * V(1.35, 1, 1.35) + V(0, .34, 0), .05, (.46, .36, .66) if i % 2 else (.55, .44, .74))
    return m
def hedge(): m = Mesh(); m.box((0, .62, 0), (.62, 1.26, 1.04), (.24, .36, .15), LEAF, None, "y"); return m
def low(): m = Mesh(); m.box((0, .24, 0), (.36, .50, 1.03), (.20, .33, .13), LEAF, None, "y"); return m
def picket():
    m = Mesh()
    for y in (.28, .66): m.box((.03, y, 0), (.03, .07, 1.02), WHITE, PLAIN, None, "zZ")
    for k in range(6): z = -.417 + k / 6; m.box((0, .44, z), (.025, .84, .085), WHITE, PLAIN, None, "yY"); m.quad([(-.012, .86, z - .042), (-.012, .86, z + .042), (-.012, .93, z), (-.012, .93, z)], V(-1, 0, 0), WHITE)
    m.box((.04, .45, -.5), (.09, 1.0, .09), WHITE); return m
def picket_far(): m = Mesh(); m.box((0, .28, 0), (.03, .10, 1.02), WHITE, PLAIN, None, "zZy"); m.box((0, .68, 0), (.03, .34, 1.02), (.70, .72, .62), PLAIN, None, "zZy"); return m
def ball(): m = Mesh(); m.tube([(0, 0, 0), (0, .3, 0)], [.17, .22], (.60, .36, .25), 8); leafy(m, (0, .68, 0), .42, (.20, .34, .14), 9, 6); return m
def pot():
    m = Mesh(); m.tube([(0, 0, 0), (0, .34, 0), (0, .36, 0)], [.17, .25, .25], (.62, .36, .24), 9); leafy(m, (0, .42, 0), (.28, .16, .28), (.26, .42, .16), 7, 3)
    for i in range(11): a = i * 2.4; r = .27 * math.sqrt((i + .5) / 11); m.ball((math.cos(a) * r, .55 - r * .3, math.sin(a) * r), .07, (.88, .20, .24) if i % 3 else (.95, .55, .60), 5, 3)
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
    for p, r in (((0, 2.25, 0), .95), ((.62, 1.9, .2), .66), ((-.55, 2.0, .35), .66), ((.05, 1.95, -.65), .68)): leafy(m, p, (r, r * .82, r), (.27, .40, .16), 8, 5)
    for i in range(12): a = i * 2.4; m.ball((math.cos(a) * 1.02, 1.62 + .10 * (i % 7), math.sin(a) * 1.02), .07, (.80, .20, .12), 5, 3)
    return m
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
