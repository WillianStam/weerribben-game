"""Small mesh kit: triangles with a position, normal, uv (metres), colour and a surface kind that the village shader knows."""
import math
import numpy as np
PLAIN, BRICK, THATCH, TILES, WINDOW, DOOR, TAR, PLANKS, SHEET, STONE, LEAF, CLINKER, SHUTTER, SOLAR, GATE, LOGS, BLOOM, LINTEL = range(18)
V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
def area2(p): x, y = p[:, 0], p[:, 1]; return float(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1)))
def ears(pts, holes=()):
    """Triangulates a 2D polygon with holes; returns the points and index triples."""
    pts = np.array(pts, float); pts = pts if area2(pts) > 0 else pts[::-1]
    for h in holes:
        h = np.array(h, float); h = h if area2(h) < 0 else h[::-1]
        d = np.hypot(*(pts[:, None] - h[None]).transpose(2, 0, 1)); i, j = np.unravel_index(np.argmin(d), d.shape)
        pts = np.vstack([pts[:i + 1], h[j:], h[:j + 1], pts[i:]])
    ix = list(range(len(pts))); out = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(ix) > 3:
        best = None
        for k in range(len(ix)):
            i, j, l = ix[k - 1], ix[k], ix[(k + 1) % len(ix)]; a, b, c = pts[i], pts[j], pts[l]; s = cr(a, b, c)
            if s <= 1e-9:
                if abs(s) <= 1e-9: best = (k, None); break
                continue
            if any(cr(a, b, q) > 1e-9 and cr(b, c, q) > 1e-9 and cr(c, a, q) > 1e-9 for q in (pts[m] for m in ix if m not in (i, j, l))): continue
            best = (k, (i, j, l)); break
        if best is None: best = (0, (ix[-1], ix[0], ix[1]))
        if best[1]: out.append(best[1])
        ix.pop(best[0])
    if len(ix) == 3: out.append(tuple(ix))
    return pts, out
class Mesh:
    def __init__(s): s.v, s.n, s.t, s.c = [], [], [], []
    def tri(s, p, nrm, uv, col, kind=PLAIN, a=None):
        """nrm: one normal or three. The order of the corners is fixed here (Godot: clockwise from outside)."""
        p = np.asarray(p, float); nn = np.asarray(nrm, float); m = nn if nn.ndim == 1 else nn.mean(0); o = [0, 1, 2] if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), m) < 0 else [0, 2, 1]
        for i in o: s.v.append(p[i]); s.n.append(nn if nn.ndim == 1 else nn[i]); s.t.append(uv[i]); s.c.append((*col, kind * 10 / 255 if a is None else a))
    def quad(s, p, nrm, col, kind=PLAIN, uv=None, a=None):
        """Corners in order around."""
        p = [np.asarray(q, float) for q in p]
        if uv is None: L, W = np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[3] - p[0]); uv = [(0, 0), (L, 0), (L, W), (0, W)]
        for t in ((0, 1, 2), (0, 2, 3)): s.tri([p[i] for i in t], nrm if np.ndim(nrm) == 1 else [nrm[i] for i in t], [uv[i] for i in t], col, kind, a)
    def poly(s, rings, nrm, col, kind=PLAIN, up=None):
        """Flat polygon in 3D. up: direction of v in the texture."""
        n = unit(np.asarray(nrm, float)); w = V(0, 1, 0) if up is None else up; w = w - n * np.dot(w, n); w = unit(w) if np.linalg.norm(w) > 1e-3 else V(1, 0, 0); u = np.cross(w, n); o = rings[0][0]
        f = lambda r: [(np.dot(q - o, u), np.dot(q, w)) for q in r]; pts, T = ears(f(rings[0]), [f(r) for r in rings[1:]]); base = np.dot(o, w)
        for t in T: s.tri([o + u * pts[i][0] + w * (pts[i][1] - base) for i in t], n, [tuple(pts[i]) for i in t], col, kind)
    def box(s, c, size, col, kind=PLAIN, ax=None, skip=""):
        """ax: the three directions (x, y, z) as rows. skip: faces left out, from 'xXyYzZ' (capital = positive side)."""
        c = np.asarray(c, float); ax = np.eye(3) if ax is None else np.asarray(ax, float); h = np.asarray(size, float) / 2
        for i in range(3):
            j, k = ((2, 1) if i == 0 else (0, 2) if i == 1 else (0, 1))
            for sg in (-1, 1):
                if "xyz"[i].upper() in skip and sg > 0 or "xyz"[i] in skip and sg < 0: continue
                o = c + ax[i] * h[i] * sg; J, K = ax[j] * h[j], ax[k] * h[k]; s.quad([o - J - K, o + J - K, o + J + K, o - J + K], ax[i] * sg, col, kind)
    def bar(s, a, b, w, col, kind=PLAIN, h=None):
        """Beam from a to b with a square (or w x h) section."""
        a, b = np.asarray(a, float), np.asarray(b, float); d = unit(b - a); side = np.cross(V(0, 1, 0), d); side = unit(side) if np.linalg.norm(side) > 1e-3 else V(1, 0, 0); s.box((a + b) / 2, (w, h or w, np.linalg.norm(b - a)), col, kind, [side, np.cross(d, side), d])
    def tube(s, P, R, col, seg=6, limb=0.0, pivot=0.0, a=1.0, caps=True):
        P = [np.asarray(p, float) for p in P]; R = [r if np.ndim(r) else (r, r) for r in R]; rings = []
        for i, p in enumerate(P):
            d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); x = np.cross(d, V(0, 0, 1)); x = unit(x) if np.linalg.norm(x) > 0.2 else unit(np.cross(V(1, 0, 0), d)) ; z = np.cross(x, d); rings.append([(p + x * math.cos(q) * R[i][0] + z * math.sin(q) * R[i][1], unit(x * math.cos(q) + z * math.sin(q))) for q in np.linspace(0, 2 * math.pi, seg, endpoint=False)])
        for A, B in zip(rings, rings[1:]):
            for k in range(seg): l = (k + 1) % seg; s.quad([A[k][0], A[l][0], B[l][0], B[k][0]], [A[k][1], A[l][1], B[l][1], B[k][1]], col, uv=[(limb, pivot)] * 4, a=a)
        if caps:
            for ring, p, d in ((rings[0], P[0], P[0] - P[1]), (rings[-1], P[-1], P[-1] - P[-2])):
                for k in range(seg): s.tri([p, ring[k][0], ring[(k + 1) % seg][0]], unit(d), [(limb, pivot)] * 3, col, a=a)
    def ball(s, c, r, col, seg=8, rows=5, limb=0.0, pivot=0.0, a=1.0):
        c = np.asarray(c, float); r = np.asarray(r if np.ndim(r) else (r, r, r), float); q = lambda i, k: V(math.sin(math.pi * i / rows) * math.cos(2 * math.pi * k / seg), math.cos(math.pi * i / rows), math.sin(math.pi * i / rows) * math.sin(2 * math.pi * k / seg))
        for i in range(rows):
            for k in range(seg):
                N = [q(i, k), q(i, k + 1), q(i + 1, k + 1), q(i + 1, k)]
                if i > 0: s.tri([c + N[j] * r for j in (0, 1, 2)], [N[j] for j in (0, 1, 2)], [(limb, pivot)] * 3, col, a=a)
                if i < rows - 1: s.tri([c + N[j] * r for j in (0, 2, 3)], [N[j] for j in (0, 2, 3)], [(limb, pivot)] * 3, col, a=a)
    def arrays(s, mid=(0, 0, 0)):
        r = lambda a, k: (np.round(np.array(a, np.float64) * k) / k).astype("<f4"); return r(np.array(s.v) - np.array(mid), 128), r(s.n, 64), r(s.t, 64), r(s.c, 255)
