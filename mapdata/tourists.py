"""The visitors of Giethoorn: sun hats, cameras, a phone on a stick, and a guide with an umbrella in the air.
Writes game/figures/tourists.bin and .json, laid out like village.bin."""
import json, math, os, zlib
import numpy as np
from people import body, hand, walker, cyclist, JEANS, SKIN
from shapes import Mesh, V
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "figures")
def legs(m, col, shoe, bare=False):
    for s in (-1, 1):
        l = 1 if s < 0 else 2
        m.tube([(s * .09, .92, 0), (s * .10, .54, -.015)], [.088, .070], col, 6, l, .92); m.tube([(s * .10, .56, -.012), (s * .10, .10, .01)], [.056, .045] if bare else [.068, .048], SKIN if bare else col, 6, l, .92); m.tube([(s * .10, .045, .05), (s * .10, .04, -.15)], [(.05, .045), (.045, .035)], shoe, 5, l, .92)
def arm(m, s, pts=None):
    """Without points: hangs and swings. With points: stays where it is."""
    if pts is None:
        l = 3 if s < 0 else 4; m.tube([(s * .135, 1.415, .002), (s * .184, 1.385, 0), (s * .218, 1.27, .002), (s * .252, 1.10, .01)], [.034, .055, .055, .050], (1, 1, 1), 6, l, 1.36, 0.0); m.tube([(s * .26, 1.10, .01), (s * .25, .88, -.06)], [.044, .038], SKIN, 6, l, 1.36); hand(m, (s * .25, .88, -.06), (-s * .04, -1, -.18), SKIN, l, 1.36, s); return
    m.tube([(s * .135, 1.415, .002), (s * .186, 1.380, -.005), pts[0]], [.034, .056, .050], (1, 1, 1), 6, a=0.0); m.tube([pts[0], pts[1]], [.044, .038], SKIN, 6); m.ball(pts[1], .045, SKIN, 5, 4)
def camera(m, at): x, y, z = at; m.box((x, y, z), (.15, .10, .08), (.07, .07, .08)); m.tube([(x, y, z - .03), (x, y, z - .12)], [.042, .046], (.12, .12, .13), 8)
def brim(m, hd, r, col, band): m.tube([hd + V(0, .045, .02), hd + V(0, .062, .02)], [r, r * .94], col, 12); m.tube([hd + V(0, .06, .02), hd + V(0, .10, .02)], [.118, .114], band, 10); m.ball(hd + V(0, .09, .02), (.112, .085, .118), col, 9, 5)
def tourist(k):
    m = Mesh(); short = k in (0, 2); lg = [(.70, .64, .50), (.86, .84, .78), (.30, .34, .30), (.20, .22, .28)][k]
    H, up, ch = body(m, .92, .04, lg, hair=[(.12, .09, .07), (.62, .44, .22), (.14, .10, .08), (.40, .24, .12)][k], style=["kort", "lang", "kort", "kort"][k], warm=k == 3); hd = H + up * .76 + V(0, 0, -.02); legs(m, lg, [(.90, .90, .88), (.80, .30, .25), (.92, .92, .90), (.10, .09, .08)][k], short)
    if k == 0:                                                              # a photo of everything
        brim(m, hd, .17, (.80, .74, .56), (.45, .36, .22)); arm(m, -1, [(-.25, 1.22, -.22), (-.08, 1.52, -.32)]); arm(m, 1, [(.25, 1.22, -.22), (.08, 1.52, -.32)]); camera(m, (0, 1.57, -.30)); m.tube([(0, 1.00, .17), (0, 1.36, .18)], [(.14, .08), (.13, .07)], (.86, .42, .12), 6)
    elif k == 1:                                                            # big hat, long skirt
        brim(m, hd, .29, (.93, .86, .66), (.78, .22, .26)); m.tube([H + V(0, .02, 0), H + V(0, -.46, 0)], [(.17, .13), (.27, .24)], (1, 1, 1), 10, a=0.0); arm(m, -1); arm(m, 1); camera(m, (0, 1.17, -.19))
    elif k == 2:                                                            # a phone on a stick
        m.ball(hd + V(0, .06, .0), (.112, .09, .125), (.92, .92, .90), 8, 5); m.box(hd + V(0, .055, -.14), (.17, .02, .12), (.92, .92, .90)); arm(m, -1); arm(m, 1, [(.32, 1.30, -.26), (.30, 1.46, -.48)]); m.tube([(.30, 1.42, -.44), (.26, 1.98, -.98)], [.012, .010], (.15, .15, .16), 5); m.box((.26, 2.03, -1.02), (.085, .16, .02), (.06, .06, .07)); m.tube([(0, 1.02, .17), (0, 1.36, .18)], [(.14, .09), (.13, .07)], (.16, .30, .44), 6)
    else:                                                                   # follow the yellow umbrella
        arm(m, -1); arm(m, 1, [(.29, 1.46, -.14), (.25, 1.74, -.16)]); m.tube([(.25, 1.62, -.16), (.25, 2.52, -.16)], [.014, .012], (.20, .16, .12), 5); n = 10; c = V(.25, 2.56, -.16)
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n; p, q = c + V(.56 * math.cos(a), -.20, .56 * math.sin(a)), c + V(.56 * math.cos(b), -.20, .56 * math.sin(b)); col = (.96, .76, .10) if i % 2 else (.90, .88, .80); nn = V(math.cos((a + b) / 2) * .4, 1, math.sin((a + b) / 2) * .4)
            m.tri([c, p, q], nn, [(0, 0)] * 3, col, a=1.0); m.tri([c, p, q], -nn, [(0, 0)] * 3, col, a=1.0)
        m.box((0, 1.20, -.15), (.09, .12, .015), (.95, .95, .92))
    return m
def paint(m):
    """Only plain white marked 0 takes the colour of the coat; boxes and beams keep their own."""
    m.c = [(*c[:3], 1.0) if c[3] == 0 and c[:3] != (1, 1, 1) else c for c in m.c]; return m
blob, head = b"", []
for name, m in [("tour%d" % k, tourist(k)) for k in range(4)] + [("walker%d" % k, walker(k)) for k in range(5)] + [("cyclist%d" % k, cyclist(k)) for k in range(2)]: paint(m); head.append([name, 0, 0, len(m.v)]); blob += b"".join(a.tobytes() for a in m.arrays())
open(os.path.join(OUT, "tourists.bin"), "wb").write(zlib.compress(blob, 9)); json.dump(dict(size=len(blob), meshes=head), open(os.path.join(OUT, "tourists.json"), "w")); print([(h[0], h[3] // 3) for h in head], len(zlib.compress(blob, 9)))
