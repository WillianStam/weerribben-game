"""Walkers, a cyclist and moored boats, low in triangles. uv.x = limb (1/2 legs, 3/4 arms, 5 wheel), uv.y = height of the joint; colour alpha 0 = takes the colour of the coat. They face -z."""
import math
import numpy as np
from shapes import Mesh, V, PLAIN, PLANKS
SKIN, JEANS, SHOE = (.80, .58, .45), (.17, .22, .33), (.10, .09, .08)
def body(m, hip, lean, legs, coat=(1, 1, 1), hair=(.30, .20, .12), hat=None, seg=7):
    up = V(0, math.cos(lean), -math.sin(lean)); H = V(0, hip, 0) if np.ndim(hip) == 0 else V(*hip); ch = H + up * .40; hd = H + up * .76 + V(0, 0, -.02)
    m.tube([H - up * .08, H + up * .05], [(.15, .11), (.17, .125)], legs, seg); m.tube([H + up * .02, H + up * .22, ch, H + up * .54], [(.175, .13), (.175, .13), (.20, .13), (.09, .08)], coat, seg, a=0.0)
    m.tube([H + up * .52, H + up * .64], [.055, .055], SKIN, 5); m.ball(hd, (.095, .125, .11), SKIN, 8, 6); m.ball(hd + V(0, .045, .025), (.105, .10, .115), hat or hair, 8, 5); return H, up, ch
def walker(kind):
    m = Mesh(); legs = JEANS if kind != 1 else (.36, .32, .26); H, up, ch = body(m, .92, .04, legs, hair=(.62, .60, .56) if kind == 1 else (.30, .20, .12), hat=(.75, .16, .12) if kind == 2 else None)
    for s in (-1, 1):
        l = 1 if s < 0 else 2; m.tube([(s * .09, .92, 0), (s * .10, .50, -.015), (s * .10, .10, .01)], [.085, .065, .048], legs, 6, l, .92); m.tube([(s * .10, .045, .05), (s * .10, .04, -.15)], [(.05, .045), (.045, .035)], SHOE, 5, l, .92)
        l = 3 if s < 0 else 4; m.tube([(s * .21, 1.36, 0), (s * .26, 1.10, .01), (s * .25, .88, -.06)], [.060, .050, .040], (1, 1, 1), 6, l, 1.36, 0.0); m.ball((s * .25, .84, -.07), .045, SKIN, 5, 4, l, 1.36)
    if kind == 1: m.tube([(0, 1.02, .16), (0, 1.36, .17)], [(.13, .08), (.12, .07)], (.20, .30, .22), 6)
    return m
def cyclist():
    m = Mesh(); fr = (.08, .10, .10)
    for z in (-.56, .54):
        P = [(0, .35 + .33 * math.sin(a), z + .33 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 17)]
        for a, b in zip(P, P[1:]): m.bar(a, b, .035, (.05, .05, .05))
        for a in (0, math.pi / 3, 2 * math.pi / 3): d = V(0, math.sin(a), math.cos(a)) * .31; m.bar(V(0, .35, z) - d, V(0, .35, z) + d, .012, (.6, .6, .6))
    for a, b in (((0, .35, .54), (0, .32, .05)), ((0, .32, .05), (0, .92, .22)), ((0, .35, .54), (0, .80, .19)), ((0, .32, .05), (0, .80, -.38)), ((0, .35, -.56), (0, 1.05, -.36)), ((0, .50, .10), (0, .85, -.38))): m.bar(a, b, .035, fr)
    m.bar((-.27, 1.08, -.26), (-.05, 1.10, -.38), .03, fr); m.bar((.27, 1.08, -.26), (.05, 1.10, -.38), .03, fr); m.box((0, .95, .24), (.16, .06, .25), (.12, .08, .06)); m.box((0, .74, .62), (.12, .03, .36), fr); m.box((.0, .60, .84), (.05, .05, .02), (.9, .1, .08))
    for s in (-1, 1): m.box((s * .14, .56, .62), (.09, .30, .34), (.16, .15, .13))
    H, up, ch = body(m, (0, 1.02, .20), .16, JEANS)
    for s in (-1, 1):
        l = 6 if s < 0 else 7; m.tube([(s * .09, 1.00, .17), (s * .11, .78, -.20)], [.085, .062], JEANS, 6, l, 0); m.tube([(s * .11, .78, -.20), (s * .11, .36, .03)], [.060, .045], JEANS, 6, l, 0); m.tube([(s * .11, .30, .08), (s * .11, .29, -.13)], [(.045, .04), (.04, .03)], SHOE, 5, l, 0)
        sh = H + up * .46 + V(s * .20, 0, 0); m.tube([sh, sh + V(s * .05, -.20, -.16), (s * .25, 1.11, -.24)], [.058, .048, .038], (1, 1, 1), 6, a=0.0); m.ball((s * .25, 1.11, -.26), .042, SKIN, 5, 4)
    return m
def moored(kind):
    """0: open punter, 1: sloop under a blue cover, 2: tarred boat under a black cover. Bow at -z, 5.2 m long."""
    m = Mesh(); col = [(.20, .30, .22), (.86, .85, .80), (.07, .07, .08)][kind]; inner = (.40, .29, .19); cover = [None, (.05, .14, .52), (.10, .10, .12)][kind]; L, B = 5.4, .88 if kind else .72; R = []
    for u in np.linspace(0, 1, 9):
        w = B * (1 - max(0, (u - .45) / .55) ** 2.3) * (1 - .22 * max(0, (.3 - u) / .3) ** 2) + .02; sheer = .50 + .28 * u ** 3 + (.12 if kind else 0); keel = -.22 + .55 * max(0, (u - .72) / .28) ** 2; z = L / 2 - L * u
        R.append((V(0, keel, z), V(w * .72, keel + .04, z), V(w, sheer, z - .10 * u), sheer, w))
    ridge = [V(0, r[3] + .10 + .26 * math.sin(math.pi * min(max(i / 8, .06), .94)), r[2][2]) for i, r in enumerate(R)]
    for i, (A, C) in enumerate(zip(R, R[1:])):
        for s in (-1, 1):
            f = lambda p: p * V(s, 1, 1); m.quad([f(A[1]), f(C[1]), f(C[2]), f(A[2])], V(s, -.15, -.1), col); m.bar(f(A[2]), f(C[2]), .07, (.32, .24, .16) if kind != 1 else (.75, .73, .68))
            if cover: m.quad([f(A[2]) + V(0, .04, 0), f(C[2]) + V(0, .04, 0), ridge[i + 1], ridge[i]], V(s * .45, .9, 0), cover)
            else: m.quad([f(A[1]) * V(.95, 1, 1) + V(0, .05, 0), f(C[1]) * V(.95, 1, 1) + V(0, .05, 0), f(C[2]), f(A[2])], V(-s, .3, 0), inner)
        if not cover: m.quad([A[1] * V(-1, 1, 1) + V(0, .08, 0), A[1] + V(0, .08, 0), C[1] + V(0, .08, 0), C[1] * V(-1, 1, 1) + V(0, .08, 0)], V(0, 1, 0), inner, PLANKS)
    a = R[0]; m.quad([a[1] * V(-1, 1, 1), a[1], a[2], a[2] * V(-1, 1, 1)], V(0, 0, 1), col)
    if not cover:
        for z in (1.5, .1, -1.1): m.box((0, .40, z), (1.30, .05, .26), inner)
    if kind != 2: m.box((0, .80, 2.82), (.26, .36, .34), (.62, .63, .64) if kind == 0 else (.10, .10, .11)); m.box((0, .25, 2.86), (.10, .9, .12), (.12, .12, .13))
    for z in (-1.0, 1.0):
        for s in (-1, 1): m.tube([(s * (B + .07), .12, z), (s * (B + .07), .52, z)], [.085, .085], (.07, .07, .08) if kind != 2 else (.72, .12, .08), 6)
    return m
