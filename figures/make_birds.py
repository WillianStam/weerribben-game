"""Water birds of the Weerribben, low in triangles. Facing -z, water line at y = 0, metres.
uv.x: 0 body, 1/2 open left/right wing, 3 legs, 4 folded wings (only seen when not flying); uv.y: height of the shoulder."""
import json, math, os, zlib
import numpy as np
V = lambda *a: np.array(a, float); unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
class M:
    def __init__(s): s.v, s.n, s.c, s.u, s.f = [], [], [], [], []
    def loft(s, pts, rad, col, limb=0, joint=0., seg=8):
        """col: one colour or one per ring."""
        pts = [V(*p) for p in pts]; rad = [r if isinstance(r, tuple) else (r, r) for r in rad]; n0 = len(s.v); one = not isinstance(col[0], tuple)
        for i, p in enumerate(pts):
            t = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]); x = V(1, 0, 0); x = unit(x - t * np.dot(x, t)); y = np.cross(t, x); y = y if y[1] >= 0 else -y
            for k in range(seg): a = 2 * math.pi * k / seg; d = x * math.cos(a) + y * math.sin(a); s.v.append(p + x * math.cos(a) * rad[i][0] + y * math.sin(a) * rad[i][1]); s.n.append(d); s.c.append(col if one else col[i]); s.u.append((limb, joint))
        for i in range(len(pts) - 1):
            for k in range(seg): a, b = n0 + i * seg + k, n0 + i * seg + (k + 1) % seg; s.f += [(a, b, b + seg), (a, b + seg, a + seg)]
    def ball(s, c, r, col, limb=0, joint=0.): s.loft([(c[0], c[1], c[2] + r[2] * z) for z in (-.98, -.7, 0, .7, .98)], [(r[0] * q, r[1] * q) for q in (.2, .71, 1, .71, .2)], col, limb, joint, 7)
    def wing(s, side, root, span, chord, col, tip, joint):
        """Two panels, slightly swept."""
        n0 = len(s.v); X = V(side, 0, 0); P = [(0, -.5, col), (0, .5, col), (.5, -.62, col), (.5, .42, tip), (1, -.30, tip), (1, .10, tip)]
        for a, b, c in P: s.v.append(V(*root) + X * a * span + V(0, .02 * a, b * chord)); s.n.append(V(0, 1, 0)); s.c.append(c); s.u.append((1 if side < 0 else 2, joint))
        s.f += [tuple(n0 + i for i in t) for t in ((0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4))]
def duck(kind):
    m = M(); k = dict(drake=((.55, .54, .52), (.30, .17, .11), (.06, .26, .16), (.80, .68, .15), (.36, .33, .30)), hen=((.42, .31, .20), (.40, .29, .19), (.38, .28, .18), (.62, .38, .14), (.33, .24, .16)), coot=((.09, .09, .10),) * 3 + ((.90, .88, .82), (.08, .08, .09)))[kind]; body, breast, head, beak, wing = k
    m.loft([(0, .08, -.24), (0, .07, -.18), (0, .06, -.05), (0, .07, .10), (0, .12, .22), (0, .16, .30)], [(.03, .03), (.085, .08), (.115, .10), (.105, .09), (.055, .045), (.012, .010)], [breast, breast, body, body, (.10, .10, .10) if kind == "drake" else body, (.85, .84, .80) if kind == "drake" else body])
    m.loft([(0, .12, -.19), (0, .19, -.215), (0, .245, -.225)], [.050, .034, .036], [(.88, .87, .83) if kind == "drake" else breast, head, head]); m.ball((0, .270, -.245), (.043, .042, .056), head); m.loft([(0, .262, -.285), (0, .254, -.355)], [(.022, .014), (.024, .006)], beak, seg=5)
    if kind == "coot": m.ball((0, .297, -.292), (.016, .024, .012), beak)
    for s in (-1, 1): m.loft([(s * .085, .115, -.10), (s * .098, .120, .02), (s * .055, .135, .18)], [(.026, .060), (.030, .062), (.012, .020)], wing, 4); m.wing(s, (s * .05, .13, -.02), .40, .20, wing, (.16, .15, .15) if kind != "drake" else (.24, .24, .27), .13)
    return m
def chick():
    m = M(); y = (.82, .66, .22); m.ball((0, .045, 0), (.045, .045, .070), y); m.ball((0, .100, -.055), (.032, .032, .036), (.62, .48, .18)); m.loft([(0, .096, -.088), (0, .092, -.112)], [(.012, .008), (.010, .003)], (.35, .25, .15), seg=4); return m
def swan():
    m = M(); w = (.93, .93, .90); m.loft([(0, .16, -.50), (0, .15, -.38), (0, .14, -.10), (0, .17, .22), (0, .25, .48), (0, .32, .62)], [(.05, .05), (.17, .16), (.23, .20), (.20, .18), (.09, .08), (.02, .02)], w)
    m.loft([(0, .24, -.40), (0, .42, -.50), (0, .62, -.47), (0, .78, -.44), (0, .86, -.50)], [.085, .055, .045, .042, .045], w); m.ball((0, .865, -.545), (.050, .050, .080), w); m.loft([(0, .858, -.60), (0, .835, -.70)], [(.030, .024), (.026, .010)], (.90, .42, .10), seg=6); m.ball((0, .888, -.600), (.018, .018, .020), (.06, .06, .06))
    for s in (-1, 1): m.loft([(s * .15, .28, -.22), (s * .20, .32, .06), (s * .10, .38, .44)], [(.05, .13), (.06, .14), (.02, .04)], (.96, .96, .94), 4); m.wing(s, (s * .10, .28, -.05), 1.05, .42, w, w, .28)
    return m
def heron():
    m = M(); g = (.52, .56, .60); d = (.16, .18, .22); w = (.88, .88, .86); m.loft([(0, .92, -.26), (0, .88, -.14), (0, .82, .06), (0, .74, .28), (0, .69, .42)], [(.04, .05), (.085, .10), (.10, .115), (.06, .07), (.02, .02)], [w, g, g, g, d])
    m.loft([(0, .93, -.22), (0, 1.08, -.34), (0, 1.24, -.26), (0, 1.40, -.28)], [.050, .034, .028, .030], w); m.ball((0, 1.425, -.315), (.034, .034, .065), w); m.loft([(0, 1.452, -.34), (0, 1.455, -.26), (0, 1.42, -.14)], [.012, .016, .004], d, seg=4); m.loft([(0, 1.420, -.37), (0, 1.400, -.56)], [(.016, .014), (.003, .003)], (.80, .62, .20), seg=5)
    for s in (-1, 1): m.loft([(s * .045, .78, .06), (s * .05, .42, .10), (s * .05, .0, .05)], [.014, .011, .011], (.45, .40, .26), 3, .78, 4); m.loft([(s * .075, .88, -.12), (s * .095, .84, .08), (s * .04, .72, .36)], [(.024, .085), (.030, .10), (.01, .03)], g, 4); m.wing(s, (s * .06, .90, 0), .90, .40, g, d, .90)
    return m
if __name__ == "__main__":
    OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "figures"); blob = b""; meta = {}
    for name, m in dict(drake=duck("drake"), hen=duck("hen"), coot=duck("coot"), chick=chick(), swan=swan(), heron=heron()).items():
        n = len(m.v); c = np.hstack([np.array(m.c, float), np.ones((n, 1))]); meta[name] = [len(blob), n, len(m.f)]
        for a in (m.v, m.n, m.u, c): blob += np.array(a, "<f4").tobytes()
        blob += np.array(m.f, "<i4").tobytes(); print(name, n, len(m.f))
    json.dump({"size": len(blob), "birds": meta}, open(os.path.join(OUT, "birds.json"), "w")); open(os.path.join(OUT, "birds.bin"), "wb").write(zlib.compress(blob, 9))
