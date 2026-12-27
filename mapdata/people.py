"""Walkers, a cyclist and moored boats, low in triangles. uv.x = limb (1/2 legs, 3/4 arms, 5 wheel), uv.y = height of the joint; colour alpha 0 = takes the colour of the coat. They face -z."""
import math
import numpy as np
from shapes import Mesh, V, PLAIN, PLANKS
SKIN, JEANS, SHOE = (.80, .58, .45), (.17, .22, .33), (.10, .09, .08)
def head(m, hd, skin, hair, style="kort", cap=None, warm=False):
    """A face you can look into: eyes, brows, nose, ears and a mouth, and hair with a style."""
    rows = [(-.136, .036, .040, -.036), (-.122, .062, .070, -.032), (-.088, .080, .093, -.022), (-.040, .090, .104, -.010), (.010, .093, .108, .0), (.055, .090, .106, .004), (.095, .072, .088, .006), (.118, .036, .046, .008)]
    m.tube([hd + V(0, y, z) for y, _, _, z in rows], [(rx, rz) for _, rx, rz, _ in rows], skin, 10); m.ball(hd + V(0, -.012, -.114), (.013, .024, .020), skin, 5, 4); m.box(hd + V(0, -.066, -.111), (.040, .008, .010), (.60, .28, .25))
    for s in (-1, 1):
        m.ball(hd + V(s * .093, -.005, .008), (.013, .028, .020), skin, 5, 4); m.ball(hd + V(s * .036, .018, -.095), (.017, .012, .012), (.94, .93, .90), 6, 4); m.ball(hd + V(s * .035, .017, -.1055), (.008, .010, .005), (.10, .07, .05), 5, 3)
        m.box(hd + V(s * .037, .043, -.1005), (.036, .008, .014), tuple(.7 * c for c in hair))
    if style != "kaal": m.ball(hd + V(0, .045, .022), (.107, .106, .121), hair, 10, 6)
    m.ball(hd + V(0, -.030, .046), (.084, .072, .068), hair, 8, 5)
    if style == "lang":
        m.tube([hd + V(0, .05, .050), hd + V(0, -.08, .060), hd + V(0, -.20, .075), hd + V(0, -.27, .085)], [(.098, .060), (.108, .055), (.098, .042), (.060, .022)], hair, 8)
        for s in (-1, 1): m.tube([hd + V(s * .070, .075, -.060), hd + V(s * .098, .0, -.035), hd + V(s * .100, -.16, -.010)], [.022, .024, .012], hair, 5)
    elif style == "staart": m.ball(hd + V(0, .050, .135), (.024, .024, .020), (.85, .30, .30), 5, 4); m.tube([hd + V(0, .05, .14), hd + V(0, .0, .20), hd + V(0, -.14, .20), hd + V(0, -.24, .17)], [.022, .038, .032, .010], hair, 6)
    elif style == "knot": m.ball(hd + V(0, .080, .110), .050, hair, 7, 5)
    # A woolly hat for the winter: limb 11 stays folded away until it snows, 12 is its light rim.
    if warm: m.ball(hd + V(0, .062, .010), (.119, .104, .132), (1, 1, 1), 10, 5, 11); m.tube([hd + V(0, .040, .010), hd + V(0, .082, .010)], [(.122, .134), (.120, .132)], (1, 1, 1), 11, 12, caps=False); m.ball(hd + V(0, .172, .010), .034, (1, 1, 1), 6, 4, 12)
    if cap: m.ball(hd + V(0, .058, .012), (.115, .100, .130), cap, 10, 5); m.box(hd + V(0, .056, -.140), (.125, .012, .095), cap)
def body(m, hip, lean, legs, coat=(1, 1, 1), hair=(.30, .20, .12), hat=None, seg=9, skin=SKIN, style="kort", warm=False):
    up = V(0, math.cos(lean), -math.sin(lean)); H = V(0, hip, 0) if np.ndim(hip) == 0 else V(*hip); ch = H + up * .40; hd = H + up * .76 + V(0, 0, -.02)
    m.tube([H - up * .08, H + up * .05], [(.150, .11), (.162, .120)], legs, seg); m.tube([H + up * .02, H + up * .14, H + up * .30, H + up * .42, H + up * .49, H + up * .55], [(.165, .125), (.162, .125), (.184, .128), (.192, .120), (.140, .100), (.066, .066)], coat, seg, a=0.0)
    m.tube([H + up * .52, H + up * .68], [.052, .054], skin, 7); head(m, hd, skin, hair, style, hat, warm); return H, up, ch
def hand(m, at, d, skin, limb=0.0, pivot=0.0, s=1):
    """An open hand: a palm, four fingers next to each other and a thumb. It hangs with the thumb in front."""
    at, d, w = V(*at), V(*d) / np.linalg.norm(d), V(0, -.24, -.97)
    m.tube([at - d * .015, at + d * .035, at + d * .085], [.027, (.018, .034), (.017, .036)], skin, 6, limb, pivot)
    for i in range(4):
        o = w * (i - 1.5) * -.0175; tip = [.140, .160, .165, .150][i]
        m.tube([at + d * .075 + o, at + d * tip + o * 1.15], [.0105, .0075], skin, 4, limb, pivot)
    m.tube([at + d * .022 + w * .022, at + d * .062 + w * .050 + V(s * -.008, 0, 0), at + d * .092 + w * .055 + V(s * -.010, 0, 0)], [.013, .012, .008], skin, 4, limb, pivot)
def dog(m, x, fur=(.72, .50, .28), white=(.92, .88, .80)):
    """Trots along on its own legs: 8 and 9 are pairs, 10 is a tail that wags."""
    m.tube([(x, .36, .26), (x, .37, .10), (x, .36, -.14), (x, .39, -.24)], [(.075, .085), (.085, .095), (.095, .110), (.070, .080)], fur, 7); m.ball((x, .33, -.20), (.072, .085, .070), white, 6, 4)
    m.tube([(x, .40, -.22), (x, .52, -.31)], [.062, .058], fur, 6); m.ball((x, .555, -.345), (.068, .066, .078), fur, 8, 5); m.tube([(x, .535, -.38), (x, .525, -.475)], [.040, .030], white, 6); m.ball((x, .538, -.480), (.016, .014, .012), (.06, .05, .05), 5, 3)
    for s in (-1, 1): m.ball((x + s * .032, .575, -.405), .010, (.06, .05, .05), 5, 3); m.tube([(x + s * .050, .605, -.330), (x + s * .082, .575, -.325), (x + s * .085, .505, -.345)], [(.022, .012), (.028, .012), (.014, .008)], tuple(.7 * c for c in fur), 5)
    for s in (-1, 1):
        for z, l in ((-.17, 8 if s < 0 else 9), (.21, 9 if s < 0 else 8)): m.tube([(x + s * .050, .34, z), (x + s * .052, .17, z + (.02 if z > 0 else 0)), (x + s * .052, .035, z)], [.040, .026, .022], fur, 5, l); m.ball((x + s * .052, .022, z - .015), (.026, .020, .036), white, 5, 3, l)
    m.tube([(x, .42, .30), (x, .54, .38), (x, .62, .37)], [.024, .020, .008], fur, 5, 10); m.tube([(x, .435, -.255), (x, .455, -.268)], [.070, .068], (.80, .14, .12), 7)
#         legs,             coat's shirt sleeves short, hair,        style,   cap,            skin
FOLK = [(JEANS,             False, (.30, .20, .12), "kort",   None,            SKIN),
        ((.36, .32, .26),   False, (.64, .62, .58), "kaal",   None,            (.82, .60, .50)),
        (JEANS,             True,  (.24, .16, .10), "kort",   (.75, .16, .12), (.70, .47, .35)),
        ((.90, .88, .82),   True,  (.13, .09, .07), "staart", None,            (.50, .32, .23)),
        ((.27, .25, .22),   False, (.56, .30, .14), "lang",   None,            (.86, .66, .56))]
def walker(kind):
    m = Mesh(); legs, short, hair, style, cap, skin = FOLK[kind]; H, up, ch = body(m, .92, .04, legs, hair=hair, hat=cap, skin=skin, style=style, warm=True)
    for s in (-1, 1):
        l = 1 if s < 0 else 2; m.tube([(s * .085, .92, 0), (s * .092, .72, -.005), (s * .095, .50, -.015), (s * .097, .32, .010), (s * .098, .10, .01)], [.086, .080, .062, .058, .050], legs, 7, l, .92); m.tube([(s * .10, .045, .06), (s * .10, .045, -.03), (s * .10, .035, -.155)], [(.045, .045), (.050, .045), (.042, .030)], SHOE if kind != 3 else (.88, .86, .82), 6, l, .92)
        l = 3 if s < 0 else 4
        if kind == 4 and s < 0:                                              # this one holds the lead
            m.tube([(-.135, 1.415, .002), (-.182, 1.385, 0), (-.25, 1.12, -.02)], [.034, .054, .050], (1, 1, 1), 7, a=0.0); m.tube([(-.25, 1.12, -.02), (-.27, 1.00, -.22)], [.046, .038], (1, 1, 1), 6, a=0.0); m.ball((-.27, .99, -.26), (.036, .042, .045), skin, 6, 4); m.tube([(-.27, .98, -.27), (-.36, .66, -.29), (-.46, .455, -.27)], [.006] * 3, (.12, .10, .09), 4); continue
        e = (s * .25, 1.10, .01); w = (s * .245, .88, -.06); m.tube([(s * .135, 1.415, .002), (s * .182, 1.385, 0), (s * .216, 1.28, .002), e], [.034, .054, .055, .046 if not short else .050], (1, 1, 1), 7, l, 1.36, 0.0)
        m.tube([e, w], [.042, .034] if short else [.046, .040], skin if short else (1, 1, 1), 6, l, 1.36, 1.0 if short else 0.0); hand(m, w, (-s * .04, -1, -.18), skin, l, 1.36, s)
    if kind == 1: m.tube([(0, 1.02, .16), (0, 1.20, .19), (0, 1.38, .15)], [(.13, .07), (.14, .09), (.11, .06)], (.20, .30, .22), 8); [m.tube([(s * .11, 1.41, .06), (s * .12, 1.36, -.125), (s * .13, 1.12, -.10)], [.016] * 3, (.16, .22, .17), 4) for s in (-1, 1)]
    if kind == 3: m.tube([(0, 1.02, 0), (0, .80, 0), (0, .60, 0)], [(.170, .130), (.215, .180), (.265, .235)], (1, 1, 1), 11, a=0.0, caps=False)
    if kind == 4: dog(m, -.46)
    return m
def cyclist(kind=0):
    m = Mesh(); fr = [(.08, .10, .10), (.62, .16, .20)][kind]; skin = [SKIN, (.84, .62, .52)][kind]; legs = [JEANS, (.24, .30, .46)][kind]
    for z in (-.56, .54):
        P = [(0, .35 + .33 * math.sin(a), z + .33 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 17)]
        for a, b in zip(P, P[1:]): m.bar(a, b, .035, (.05, .05, .05))
        for a in (0, math.pi / 3, 2 * math.pi / 3): d = V(0, math.sin(a), math.cos(a)) * .31; m.bar(V(0, .35, z) - d, V(0, .35, z) + d, .012, (.6, .6, .6))
    for a, b in (((0, .35, .54), (0, .32, .05)), ((0, .32, .05), (0, .92, .22)), ((0, .35, .54), (0, .80, .19)), ((0, .32, .05), (0, .80, -.38)), ((0, .35, -.56), (0, 1.05, -.36)), ((0, .50, .10), (0, .85, -.38))): m.bar(a, b, .035, fr)
    m.bar((-.27, 1.08, -.26), (-.05, 1.10, -.38), .03, fr); m.bar((.27, 1.08, -.26), (.05, 1.10, -.38), .03, fr); m.box((0, .95, .24), (.16, .06, .25), (.12, .08, .06)); m.box((0, .74, .62), (.12, .03, .36), fr); m.box((.0, .60, .84), (.05, .05, .02), (.9, .1, .08))
    for s in (-1, 1): m.box((s * .14, .56, .62), (.09, .30, .34), (.16, .15, .13))
    H, up, ch = body(m, (0, 1.02, .20), .16, legs, hair=[(.62, .42, .22), (.86, .85, .84)][kind], skin=skin, style=["kort", "knot"][kind], warm=True)
    for s in (-1, 1):
        l = 6 if s < 0 else 7; m.tube([(s * .09, 1.00, .17), (s * .11, .78, -.20)], [.085, .062], legs, 6, l, 0); m.tube([(s * .11, .78, -.20), (s * .11, .36, .03)], [.060, .045], legs, 6, l, 0); m.tube([(s * .11, .30, .08), (s * .11, .29, -.13)], [(.045, .04), (.04, .03)], SHOE, 5, l, 0)
        sh = H + up * .43 + V(s * .185, 0, 0); m.tube([sh + V(-s * .05, .045, .01), sh, sh + V(s * .05, -.20, -.16), (s * .25, 1.11, -.24)], [.034, .055, .048, .038], (1, 1, 1), 6, a=0.0); m.ball((s * .25, 1.11, -.26), .042, skin, 5, 4)
    if kind == 1:                                                            # a crate of flowers over the front wheel
        m.box((0, .98, -.66), (.44, .20, .32), (.62, .44, .26), PLANKS); m.bar((0, .72, -.56), (0, .90, -.64), .03, fr)
        for i in range(13): x = -.16 + .08 * (i % 5); z = -.76 + .09 * (i // 5); h = 1.13 + .035 * ((i * 7) % 3); m.ball((x, h, z), .042, [(.92, .30, .42), (.96, .80, .24), (.94, .92, .90), (.62, .36, .74)][i % 4], 5, 4); m.ball((x + .02, h - .05, z + .02), (.05, .03, .05), (.28, .46, .20), 5, 3)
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
