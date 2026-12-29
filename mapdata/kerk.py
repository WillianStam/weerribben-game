"""The little church of Belt-Schutsloot. Its shape in the 3D register is broken (loose pieces of roof in the air), so this takes that
building out of village.bin and puts one in with the same plan and the same heights: a nave, a side wing, a porch and a small white
bell turret. Run after village.py, with the python of Blender (it has zstandard):  <blender>/python/bin/python mapdata/kerk.py"""
import json, math, os, sys, zlib
import numpy as np, zstandard
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import *
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "map"); CH = 90
O, U, W = V(-136, 0, -103), V(.98639, 0, -.1644), V(-.1644, 0, -.98639)      # u across the nave, v along it to the north
BASE = .42; q = lambda u, v, y: O + U * u + W * v + V(0, BASE + y, 0)
vf = os.path.join(D, "village.json"); j = json.load(open(vf, encoding="utf8")); b = open(os.path.join(D, "village.bin"), "rb").read()
raw = zstandard.ZstdDecompressor().decompress(b, max_output_size=j["size"]) if b[:4] == b"\x28\xb5\x2f\xfd" else zlib.decompress(b)
# ---------------------------------------------------------------- the new one
big, small = Mesh(), Mesh()
E0, R0, UE, UW, UR = 4.95, 9.5, -.1, -9.1, -4.6; S, N, P = -14.5, 10.75, 14.8; WS, WN, WR, WU = -3.2, 5.65, 1.22, -13.0; PE, PW, PR, E1, R1 = -2.4, -6.6, -4.5, 3.4, 5.9
BR, TOP, SLATE, WHITE, DARK = (.46, .27, .21), (.56, .36, .28), (.17, .175, .19), (.88, .87, .82), (.10, .11, .12)
def wall(pts, out): big.poly([np.array(pts)], out, BR, BRICK, V(0, 1, 0))
wall([q(UE, S, -.6), q(UE, N, -.6), q(UE, N, E0), q(UE, S, E0)], U)
for v, s in ((S, -1), (N, 1)): wall([q(UE, v, -.6), q(UE, v, E0), q(UR, v, R0), q(UW, v, E0), q(UW, v, -.6)], W * s)
wall([q(UW, S, -.6), q(UW, WS, -.6), q(UW, WS, E0), q(UW, S, E0)], -U); wall([q(UW, WN, -.6), q(UW, N, -.6), q(UW, N, E0), q(UW, WN, E0)], -U)
wall([q(WU, WS, -.6), q(WU, WS, E0), q(WU, WR, R0), q(WU, WN, E0), q(WU, WN, -.6)], -U)
for v, s in ((WS, -1), (WN, 1)): wall([q(WU, v, -.6), q(UW, v, -.6), q(UW, v, E0), q(WU, v, E0)], W * s)
for u, s in ((PE, 1), (PW, -1)): wall([q(u, N, -.6), q(u, P, -.6), q(u, P, E1), q(u, N, E1)], U * s)
wall([q(PE, P, -.6), q(PE, P, E1), q(PR, P, R1), q(PW, P, E1), q(PW, P, -.6)], W)
def roof(pts):
    pts = np.array(pts); n = unit(np.cross(pts[1] - pts[0], pts[2] - pts[0])); n = n if n[1] > 0 else -n; big.poly([pts], n, SLATE, TILES, V(0, 1, 0))
k, o = (R0 - E0) / (UE - UR), .38; lo = E0 - o * k; g = .30; kw = (R0 - E0) / (WN - WR); low = E0 - o * kw; kp = (R1 - E1) / (PE - PR); lp = E1 - .3 * kp
roof([q(UE + o, S - g, lo), q(UE + o, N + g, lo), q(UR, N + g, R0), q(UR, S - g, R0)])
roof([q(UW - o, S - g, lo), q(UW - o, WS - o, lo), q(UR, WR, R0), q(UR, S - g, R0)]); roof([q(UW - o, WN + o, lo), q(UW - o, N + g, lo), q(UR, N + g, R0), q(UR, WR, R0)])
roof([q(WU - g, WS - o, low), q(UW - o, WS - o, low), q(UR, WR, R0), q(WU - g, WR, R0)]); roof([q(WU - g, WN + o, low), q(UW - o, WN + o, low), q(UR, WR, R0), q(WU - g, WR, R0)])
roof([q(PE + .3, N, lp), q(PE + .3, P + g, lp), q(PR, P + g, R1), q(PR, N, R1)]); roof([q(PW - .3, N, lp), q(PW - .3, P + g, lp), q(PR, P + g, R1), q(PR, N, R1)])
RIDGE = (.12, .12, .13)
for a, c in ((q(UR, S - g, R0 + .03), q(UR, N + g, R0 + .03)), (q(WU - g, WR, R0 + .03), q(UR, WR, R0 + .03)), (q(PR, N, R1 + .03), q(PR, P + g, R1 + .03))): big.bar(a, c, .28, RIDGE, PLAIN, .15)
# White boards along the gables, gutters along the eaves.
def verge(a, c): big.bar(a - V(0, .10, 0), c - V(0, .10, 0), .06, WHITE, PLAIN, .24)
for v in (S - g, N + g): verge(q(UE + o, v, lo), q(UR, v, R0)); verge(q(UW - o, v, lo), q(UR, v, R0))
verge(q(WU - g, WS - o, low), q(WU - g, WR, R0)); verge(q(WU - g, WN + o, low), q(WU - g, WR, R0)); verge(q(PE + .3, P + g, lp), q(PR, P + g, R1)); verge(q(PW - .3, P + g, lp), q(PR, P + g, R1))
for a, c, h in (((UE + o, S - g), (UE + o, N + g), lo), ((UW - o, S - g), (UW - o, WS - o), lo), ((UW - o, WN + o), (UW - o, N + g), lo), ((WU - g, WS - o), (UW - o, WS - o), low), ((WU - g, WN + o), (UW - o, WN + o), low), ((PE + .3, N), (PE + .3, P + g), lp), ((PW - .3, N), (PW - .3, P + g), lp)):
    small.bar(q(*a, h - .03), q(*c, h - .03), .14, (.46, .47, .47), PLAIN, .11)
# ---------------------------------------------------------------- pointed windows with leaded glass, a door, buttresses
def arch(w, y0, y1, grow=0.): h = w / 2 + grow; n = 6; return [(-h, y0 - grow), (h, y0 - grow)] + [(h * math.cos(t) if t < math.pi / 2 else -h * math.cos(math.pi - t), y1 + (h * 1.35) * math.sin(t) ** .85) for t in np.linspace(0, math.pi, 2 * n + 1)]
def window(at, along, out, w, y0, y1, glass=True):
    f = lambda pts, off: np.array([at + along * s + V(0, y, 0) + out * off for s, y in pts])
    small.poly([f(arch(w, y0, y1, .16), .02)], out, TOP, PLAIN, V(0, 1, 0)); small.poly([f(arch(w, y0, y1, .05), .035)], out, WHITE, PLAIN, V(0, 1, 0)); small.poly([f(arch(w, y0, y1), .05)], out, (.10, .13, .16) if glass else (.13, .30, .19), PLAIN, V(0, 1, 0))
    if not glass:
        for s in (-.55, 0, .55): small.quad(f([(s * w * .6 - .02, y0), (s * w * .6 + .02, y0), (s * w * .6 + .02, y1), (s * w * .6 - .02, y1)], .06), out, (.07, .17, .11))
        return
    rows = max(2, round((y1 - y0) / .62)); tint = ((.45, .30, .10), (.14, .30, .42), (.40, .13, .12), (.16, .33, .20))
    for r in range(rows):
        for c in (-1, 1):
            if (r * 3 + c) % 4 != 1: continue
            a, d = y0 + (y1 - y0) * r / rows, y0 + (y1 - y0) * (r + 1) / rows; s0, s1 = sorted((0, c * w * .5)); small.quad(f([(s0 + .04, a + .04), (s1 - .04, a + .04), (s1 - .04, d - .04), (s0 + .04, d - .04)], .06), out, tint[(r + c) % 4])
    small.quad(f([(-.025, y0), (.025, y0), (.025, y1 + w * .55), (-.025, y1 + w * .55)], .07), out, WHITE)
    for r in range(1, rows + 1): y = y0 + (y1 - y0) * r / rows; small.quad(f([(-w / 2, y - .02), (w / 2, y - .02), (w / 2, y + .02), (-w / 2, y + .02)], .07), out, WHITE)
for i in range(6): window(q(UE, S + 2.1 + i * 4.2, 0), W, U, 1.05, 1.55, 3.35)
for i in range(7): c = q(UE + .18, S + .15 + i * 4.16, 0); small.box(c + V(0, 1.55, 0), (.42, 4.2, .42), BR, BRICK, [U, V(0, 1, 0), W], "xY"); small.quad([c + U * .24 - W * .24 + V(0, 3.6, 0), c + U * .24 + W * .24 + V(0, 3.6, 0), c - U * .2 + W * .24 + V(0, 4.15, 0), c - U * .2 - W * .24 + V(0, 4.15, 0)], unit(U + V(0, 1, 0)), (.55, .53, .49))
for v in (S + 2.2, S + 5.8, S + 9.2, WN + 2.5): window(q(UW, v, 0), W, -U, 1.05, 1.55, 3.35)
for u in (-1.9, 1.9): window(q(UR + u, S, 0), U, -W, .95, 1.5, 3.5)
window(q(UR, S, 0), U, -W, 1.25, 2.2, 5.0); window(q(WU, WR, 0), W, -U, 1.5, 1.9, 4.6)
for v in (-1.0, 1.0): window(q(-11.1, WS if v < 0 else WN, 0), U, W * v, .9, 1.55, 3.3)
window(q(PR, P, 0), U, W, 1.5, .02, 1.95, False); small.box(q(PR, P + .5, -.02), (2.3, .18, 1.1), (.55, .53, .50), STONE, [U, V(0, 1, 0), W], "y"); window(q(PR, N, 0), U, W, .8, 6.7, 7.4)
# ---------------------------------------------------------------- the bell turret
T = q(UR, 9.3, 0); ax = [U, V(0, 1, 0), W]
big.box(T + V(0, 9.75, 0), (1.55, 1.9, 1.55), WHITE, PLAIN, ax, "y")
for a in (-1, 1):
    for c in (-1, 1): big.box(T + U * a * .62 + W * c * .62 + V(0, 11.35, 0), (.17, 1.4, .17), WHITE, PLAIN, ax, "yY")
big.box(T + V(0, 12.1, 0), (1.62, .16, 1.62), WHITE, PLAIN, ax); small.ball(T + V(0, 11.42, 0), (.30, .34, .30), (.42, .33, .14), 8, 5); small.tube([tuple(T + V(0, 11.05, 0)), tuple(T + V(0, 11.3, 0))], [.40, .30], (.42, .33, .14), 8)
c4 = [T + U * a * .98 + W * c * .98 + V(0, 12.16, 0) for a, c in ((1, 1), (-1, 1), (-1, -1), (1, -1))]; tip = T + V(0, 15.3, 0)
for i in range(4): a, c = c4[i], c4[(i + 1) % 4]; n = unit(np.cross(c - a, tip - a)); n = n if n[1] > 0 else -n; big.poly([np.array([a, c, tip])], n, SLATE, TILES, V(0, 1, 0))
small.tube([tuple(tip - V(0, .1, 0)), tuple(tip + V(0, 1.1, 0))], [.045, .03], (.62, .50, .20), 5); small.box(tip + V(0, .78, 0), (.55, .06, .05), (.62, .50, .20), PLAIN, ax)
# ---------------------------------------------------------------- the old one out, the new one in
RD = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "raw", "bag3d.json")))["NL.IMBAG.Pand.1708100000027336"]; ring = [f[0] for kk, f in RD["f"] if kk == "G"][0]
FOOT = np.array([((p[0] - 200800 + 136) * .98639 + (p[1] - 520450 - 103) * .1644, -(p[0] - 200800 + 136) * .1644 + (p[1] - 520450 - 103) * .98639) for p in ring])
def inside(uv, gap):
    a, c = FOOT, np.roll(FOOT, -1, 0); ins = np.zeros(len(uv), bool); d = np.full(len(uv), 1e9)
    for (x0, y0), (x1, y1) in zip(a, c):
        hit = (y0 > uv[:, 1]) != (y1 > uv[:, 1]); ins ^= hit & (uv[:, 0] < (x1 - x0) * (uv[:, 1] - y0) / (y1 - y0 + 1e-12) + x0)
        L = max((x1 - x0) ** 2 + (y1 - y0) ** 2, 1e-9); t = np.clip(((uv[:, 0] - x0) * (x1 - x0) + (uv[:, 1] - y0) * (y1 - y0)) / L, 0, 1); d = np.minimum(d, np.hypot(uv[:, 0] - x0 - t * (x1 - x0), uv[:, 1] - y0 - t * (y1 - y0)))
    return ins | (d < gap)
at, out, gone = 0, [], 0; cell = (math.floor(-136 / CH), math.floor(-103 / CH)); mid = ((cell[0] + .5) * CH, (cell[1] + .5) * CH); put = set()
for h in j["meshes"]:
    n = h[3]; A = [np.frombuffer(raw, "<f4", n * w, at + s * n).reshape(-1, w) for w, s in ((3, 0), (3, 12), (2, 24), (4, 32))]; at += n * 48
    if h[0] in ("big", "small"):
        Q = A[0].reshape(-1, 3, 3) + np.array([h[1], 0, h[2]]); c = Q.mean(1); uv = np.stack([(c[:, 0] + 136) * .98639 - (c[:, 2] + 103) * .1644, -(c[:, 0] + 136) * .1644 - (c[:, 2] + 103) * .98639], 1)
        far = np.stack([(Q[..., 0] + 136) * .98639 - (Q[..., 2] + 103) * .1644, -(Q[..., 0] + 136) * .1644 - (Q[..., 2] + 103) * .98639], 2).reshape(-1, 2); all_in = inside(far, 1.25).reshape(-1, 3).all(1)
        off = all_in & ((Q[..., 1].max(1) > .75) | (np.ptp(Q[..., 1], axis=1) > .05)); gone += off.sum(); keep = np.repeat(~off, 3); A = [a[keep] for a in A]
        if (h[1], h[2]) == mid: new = (big if h[0] == "big" else small).arrays((mid[0], 0, mid[1])); A = [np.vstack([a, x.reshape(-1, a.shape[1])]) for a, x in zip(A, new)]; put.add(h[0])
        h[3] = len(A[0])
    out += [a.astype("<f4").tobytes() for a in A]
assert put == {"big", "small"} and at == len(raw)
near = lambda p: bool(inside(np.array([[(p[0] + 136) * .98639 - (p[-2 if len(p) == 3 else 2] + 103) * .1644, -(p[0] + 136) * .1644 - (p[2] + 103) * .98639]]), 1.2)[0])
for key in ("lamps", "smoke", "wreaths"): n0 = len(j[key]); j[key] = [p for p in j[key] if not near(p)]; print(key, n0, "->", len(j[key]))
blob = b"".join(out); j["size"] = len(blob); par = zstandard.ZstdCompressionParameters.from_level(22, window_log=26, enable_ldm=True)
open(os.path.join(D, "village.bin"), "wb").write(zstandard.ZstdCompressor(compression_params=par).compress(blob)); json.dump(j, open(vf, "w", encoding="utf8"), separators=(",", ":"), ensure_ascii=False)
print("eruit", int(gone), "driehoeken, erin", len(big.v) // 3, "+", len(small.v) // 3)
