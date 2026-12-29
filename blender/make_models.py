"""Builds the game models. Run: blender -b --factory-startup -P make_models.py -- <name>, see MODELS"""
import bpy, sys, math, os, random
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "models")
WHAT = sys.argv[sys.argv.index("--") + 1]
random.seed(4); rng = np.random.default_rng(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
PARTS = []
SEGMENTS = [1 if WHAT in ("boat", "punter", "console", "fluister", "zwaan", "visser", "rubber", "sloep", "ski", "moeras", "ton", "koffer", "speed", "politie", "politieski", "rondvaart", "zeilboot", "jol", "kano", "kanadees", "sup", "berta", "koepont", "tjalk", "gitaar") else 2]   # around the edge of a box
GROUP = [""]; PIVOT = {}   # parts that move on their own in the game: motor, wheel, flag
FLAT = False                # one material with vertex colours: for everything that is not your own boat

# ---------------------------------------------------------------- textures
def noise(n, cells, octaves=4):
    """Seamless value noise, 0..1."""
    out = np.zeros((n, n)); amp = 1.0; tot = 0
    for o in range(octaves):
        c = min(cells * 2 ** o, n); g = rng.random((c, c))
        x = np.arange(n) * c / n; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); j = (i + 1) % c
        r0 = g[np.ix_(i, i)] * (1 - f) + g[np.ix_(i, j)] * f
        r1 = g[np.ix_(j, i)] * (1 - f) + g[np.ix_(j, j)] * f
        out += amp * (r0 * (1 - f[:, None]) + r1 * f[:, None]); tot += amp; amp *= 0.5
    return out / tot

def image(name, rgb):
    n = rgb.shape[0]; im = bpy.data.images.new(name, n, n)
    px = np.ones((n, n, 4), np.float32); px[..., :3] = np.clip(rgb, 0, 1)
    im.pixels.foreach_set(px.ravel()); im.pack(); return im

def tint(base, v): return np.array(base)[None, None, :] * v[..., None]

def tex_brick():
    n = 256; y, x = np.mgrid[0:n, 0:n]; row = y // 16; xs = (x + (row % 2) * 16) % n
    b = xs // 32; mortar = ((y % 16) < 2) | ((xs % 32) < 2)
    shade = 0.72 + 0.45 * rng.random((16, 8))[row, b]
    c = tint((0.56, 0.27, 0.19), shade * (0.85 + 0.3 * noise(n, 32)))
    c[mortar] = np.array((0.62, 0.57, 0.50)) * 0.9
    return image("brick", c)

def tex_thatch():
    n = 256; streak = rng.random((8, n)); streak = np.repeat(streak, n // 8, 0)
    v = 0.55 + 0.3 * streak + 0.35 * noise(n, 6) + 0.15 * rng.random((n, n))
    v *= 1 - 0.09 * ((np.arange(n) % 64) < 5)[:, None]
    c = tint((0.44, 0.36, 0.25), v); moss = np.clip(noise(n, 5) * 2.6 - 1.45, 0, 1)[..., None] * 0.6
    return image("thatch", c * (1 - moss) + tint((0.30, 0.36, 0.15), v) * moss)

def tex_thatch_dark():
    """Thatch for the edge of a roof you stand right in front of: bundles of cut reed."""
    n = 256; x = np.arange(n); v = 0.45 + 0.45 * np.repeat(rng.random((16, n)), n // 16, 0) + 0.35 * noise(n, 8) + 0.25 * rng.random((n, n))
    v *= 1 - 0.22 * ((np.arange(n) % 32) < 4)[:, None]
    return image("thatch", tint((0.27, 0.215, 0.14), v))

def tex_wood(name, base):
    n = 256; x = np.arange(n); plank = x // 43
    v = 0.8 + 0.25 * rng.random(7)[plank][None, :] + 0.25 * (np.repeat(rng.random((4, n)), n // 4, 0) - 0.5) + 0.2 * (noise(n, 8) - 0.5)
    v = v * np.where((x % 43) < 2, 0.45, 1.0)[None, :]
    return image(name, tint(base, v))

def tex_paint(name, base):
    n = 256; v = 0.88 + 0.22 * noise(n, 6); c = tint(base, v)
    scr = noise(n, 24, 3); chip = np.clip((scr - 0.68) * 14, 0, 1)[..., None]
    return image(name, c * (1 - chip) + tint((0.50, 0.46, 0.40), v) * chip)

def tex_plaid():
    n = 128; a = ((np.arange(n) // 16) % 2).astype(float); line = ((np.arange(n) % 32) == 8)
    m = (a[None, :] + a[:, None]) / 2
    c = tint((0.70, 0.13, 0.10), 1 - 0.72 * m); c[line, :] = (0.85, 0.75, 0.55); c[:, line] = (0.85, 0.75, 0.55)
    return image("plaid", c)

def tex_denim():
    n = 128; return image("denim", tint((0.17, 0.27, 0.44), 0.8 + 0.25 * noise(n, 5) + 0.18 * rng.random((n, n))))

def tex_bark():
    import schors
    return image("bark", schors.bark(256)[::-1])

def tex_wake(L):
    """The deck of the wakeboard ramp: paint that was bright once, with the scratches of every boat that went up it."""
    n = 512; v, u = np.mgrid[0:n, 0:n] / (n - 1.0); x = (u - 0.5) * 3.0; y = (v - 0.5) * L; ax = np.abs(x)
    c = np.ones((n, n, 3)) * np.array((0.76, 0.75, 0.69))
    for k in range(5):
        top = -2.6 + k * 0.88 + 0.55 * (1 - ax / 1.42)
        c[(y < top) & (y > top - 0.42) & (ax < 1.42)] = (0.80, 0.33, 0.10) if k % 2 == 0 else (0.07, 0.40, 0.42)
    edge = y > L / 2 - 0.62; chk = ((np.floor((x + 1.5) / 0.3) + np.floor((y - L / 2 + 0.62) / 0.31)) % 2) < 1
    c[edge & chk] = (0.10, 0.11, 0.12)
    c *= (0.84 + 0.30 * noise(n, 5))[..., None]
    # Scratches run up the ramp, most of them where the keel and the bottom of a boat go.
    lines = np.repeat(rng.random((16, n)), n // 16, 0) * 0.6 + rng.random((1, n)) * 0.4
    track = 0.55 * np.exp(-(x / 0.16) ** 2) + 0.38 * np.exp(-((ax - 0.62) / 0.24) ** 2) + 0.12
    worn = np.clip((lines * 0.55 + noise(n, 7, 5) * 0.75 + track - 1.08) * 5.0, 0, 1)[..., None]
    wood = tint((0.47, 0.37, 0.25), 0.75 + 0.5 * np.repeat(rng.random((8, n)), n // 8, 0))
    c = c * (1 - worn) + wood * worn
    # Sheets of plywood with screws, and green where the water comes.
    for q in (-L / 6, L / 6): c[np.abs(y - q) < 0.012] *= 0.35
    c[np.abs(x) < 0.006] *= 0.45
    for q in (-L / 2 + 0.10, -L / 6 - 0.10, -L / 6 + 0.10, L / 6 - 0.10, L / 6 + 0.10):
        for p in np.linspace(-1.4, 1.4, 8): c[(x - p) ** 2 + (y - q) ** 2 < 0.0004] = (0.30, 0.24, 0.18)
    wet = np.clip(((-L / 2 + 1.15) - y) * 1.2 + (noise(n, 9) - 0.5) * 1.6, 0, 1)[..., None] * 0.8
    c = c * (1 - wet) + tint((0.20, 0.27, 0.12), 0.7 + 0.6 * noise(n, 20)) * wet
    return image("wake", c * 0.64)   # the sun in the game is bright

MATS = {}
def mat(name, color=(1, 1, 1), rough=0.7, metal=0.0, tex=None, glow=0.0):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in color], 1)
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*[c ** 2.2 for c in color], 1); b.inputs["Emission Strength"].default_value = glow
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = tex; nt.links.new(t.outputs[0], b.inputs["Base Color"])
    MATS[name] = m; return m

# ---------------------------------------------------------------- geometry
def obj(name, verts, faces, m, uv=1.0, bevel=0.0, smooth=35, mats=None, idx=None, uvs=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces)
    for x in (mats or [m]): me.materials.append(x)
    if idx: me.polygons.foreach_set("material_index", idx)
    me.validate(); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    import bmesh
    if uvs is None:
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    if bevel:
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = SEGMENTS[0] if bevel < 0.03 else 2; mod.limit_method = "ANGLE"
        dg = bpy.context.evaluated_depsgraph_get(); new = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = new; me = new
    layer = me.uv_layers.new(name="UVMap") if not me.uv_layers else me.uv_layers[0]
    for p in me.polygons:
        n = p.normal; ax = max(range(3), key=lambda k: abs(n[k]))
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index; c = me.vertices[vi].co
            layer.data[li].uv = uvs[vi] if uvs else ((c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y))[0:2]
            if not uvs: layer.data[li].uv = layer.data[li].uv * uv
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(smooth))
    o["group"] = GROUP[0]; PARTS.append(o); return o

def melt(first, voxel=0.012, tris=1800, soft=9):
    """Everything made since PARTS[first] flows together into one skin, like clay. Each bit keeps the colour of the piece it came from."""
    from mathutils.bvhtree import BVHTree
    old = PARTS[first:]; del PARTS[first:]; v, f, mats, idx = [], [], [], []
    for o in old:
        n = len(v); v += [tuple(q.co) for q in o.data.vertices]
        for q in o.data.polygons:
            m = o.data.materials[q.material_index]
            if m not in mats: mats.append(m)
            f.append([n + i for i in q.vertices]); idx.append(mats.index(m))
    tree = BVHTree.FromPolygons(v, f); me = bpy.data.meshes.new("vel"); me.from_pydata(v, [], f); me.update(); t = bpy.data.objects.new("vel", me); bpy.context.collection.objects.link(t)
    a = t.modifiers.new("r", "REMESH"); a.mode = "VOXEL"; a.voxel_size = voxel; b = t.modifiers.new("s", "SMOOTH"); b.factor = 0.5; b.iterations = soft; c = t.modifiers.new("d", "DECIMATE"); dg = bpy.context.evaluated_depsgraph_get()
    c.ratio = 1.0; many = sum(len(q.vertices) - 2 for q in t.evaluated_get(dg).data.polygons); c.ratio = min(1.0, tris / many); dg.update(); new = bpy.data.meshes.new_from_object(t.evaluated_get(dg)); V = [tuple(q.co) for q in new.vertices]; F = [tuple(q.vertices) for q in new.polygons]; mi = [idx[tree.find_nearest(q.center)[2]] for q in new.polygons]
    for o in old + [t]: bpy.data.objects.remove(o, do_unlink=True)
    o = obj("vel", V, F, None, mats=mats, idx=mi, smooth=80)
    if len(mats) > 1: even(o)
    return o

def even(o):
    """Where two colours meet the edge zigzagged along the triangles: single teeth change sides, and then the line is pulled straight."""
    import bmesh
    b = bmesh.new(); b.from_mesh(o.data)
    for _ in range(3):
        turn = []
        for t in b.faces:
            near = [q.material_index for e in t.edges for q in e.link_faces if q is not t]
            for m in set(near):
                if m != t.material_index and near.count(m) >= 2: turn.append((t, m)); break
        for t, m in turn: t.material_index = m
    line = {}
    for e in b.edges:
        if len(e.link_faces) == 2 and e.link_faces[0].material_index != e.link_faces[1].material_index:
            for v in e.verts: line.setdefault(v, []).append(e.other_vert(v))
    for _ in range(6):
        to = {v: v.co * 0.4 + (n[0].co + n[1].co) * 0.3 for v, n in line.items() if len(n) == 2}
        for v, p in to.items(): v.co = v.co.lerp(p, 0.8)
    b.to_mesh(o.data); b.free(); o.data.update()

def group(name, pivot, fn):
    old = GROUP[0]; GROUP[0] = name; PIVOT[name] = Vector(pivot); fn(); GROUP[0] = old

def box(c, s, m, bevel=0.015, rot=None, uv=1.0):
    x, y, z = [k / 2 for k in s]
    v = [Vector((a * x, b * y, d * z)) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
    if rot: r = Matrix.Rotation(rot[1], 3, rot[0]); v = [r @ p for p in v]
    v = [p + Vector(c) for p in v]
    return obj("box", v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, uv, bevel)

def tube(pts, rad, m, seg=10, flat=(1, 1), round_ends=True, uv=1.0, jitter=0.0):
    """Smooth loft along points. Radii per point; ends are rounded."""
    pts = [Vector(p) for p in pts]; rad = list(rad)
    if round_ends:
        a = (pts[0] - pts[1]).normalized(); b = (pts[-1] - pts[-2]).normalized()
        P, R = [], []
        for k in (0.98, 0.8, 0.45): P.append(pts[0] + a * rad[0] * k); R.append(rad[0] * math.sqrt(1 - k * k))
        P += pts; R += rad
        for k in (0.45, 0.8, 0.98): P.append(pts[-1] + b * rad[-1] * k); R.append(rad[-1] * math.sqrt(1 - k * k))
        pts, rad = P, R
    v, f, prev = [], [], None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = prev if prev is not None else (Vector((1, 0, 0)) if abs(t.x) < 0.8 else Vector((0, 1, 0)))
        s = (s - t * s.dot(t)).normalized(); prev = s; q = t.cross(s)
        for k in range(seg):
            a = k * 2 * math.pi / seg; r = rad[i] * (1 + jitter * (random.random() - 0.5))
            v.append(p + s * math.cos(a) * r * flat[0] + q * math.sin(a) * r * flat[1])
    for i in range(len(pts) - 1):
        for k in range(seg):
            a, b = i * seg + k, i * seg + (k + 1) % seg; f.append((a, b, b + seg, a + seg))
    f += [tuple(range(seg)), tuple(range(len(v) - seg, len(v)))]
    return obj("tube", v, f, m, uv, smooth=60)

def soft(pts, rad, n=3):
    """More points along a line, so a bend is round instead of a corner."""
    pts = [Vector(p) for p in pts]; P, R = [], []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(n):
            t = k / n; P.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); R.append(rad[i] + (rad[i + 1] - rad[i]) * (t * t * (3 - 2 * t)))
    return P + [pts[-1]], R + [rad[-1]]

def decal(shape, sx, low, high, m, n=4, rows=3, off=0.012):
    """Paint on a hull that follows its curve. low and high: (how far down the side, from, to), along 0..1."""
    v = []
    for j in range(rows):
        t = j / (rows - 1); s = low[0] + (high[0] - low[0]) * t; a = low[1] + (high[1] - low[1]) * t; b = low[2] + (high[2] - low[2]) * t
        for i in range(n):
            u = a + (b - a) * i / (n - 1); x, y, z = shape(u, s, 0); x1, y1, z1 = shape(u + 0.01, s, 0); x2, y2, z2 = shape(u, min(1, s + 0.02), 0)
            q = Vector((x1 - x, y1 - y, z1 - z)).cross(Vector((x2 - x, y2 - y, z2 - z))); q = q.normalized() if q.length > 1e-9 else Vector((1, 0, 0)); q = q if q.x > 0 else -q
            v.append(((x + q.x * off) * sx, y + q.y * off, z + q.z * off))
    f = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(rows - 1) for i in range(n - 1)]
    obj("decal", v, [q if sx > 0 else q[::-1] for q in f], m, smooth=80, uvs=[(0, 0)] * len(v))

def strake(shape, s, r, m, u0=0.0, u1=0.97, n=12):
    """A rubbing strip along both sides of a hull."""
    for sx in (-1, 1):
        L = [shape(u0 + (u1 - u0) * i / (n - 1), s, 0) for i in range(n)]; tube([(sx * (x + r * 0.35), y, z) for x, y, z in L], [r] * n, m, 5, round_ends=False)

def ball(c, r, m, seg=14, rings=9, cut=None):
    r = (r, r, r) if not isinstance(r, tuple) else r; v, f = [], []
    for i in range(rings + 1):
        a = math.pi * i / rings
        for k in range(seg):
            b = 2 * math.pi * k / seg; z = math.cos(a)
            if cut is not None: z = max(z, cut)
            v.append((c[0] + r[0] * math.sin(a) * math.cos(b), c[1] + r[1] * math.sin(a) * math.sin(b), c[2] + r[2] * z))
    for i in range(rings):
        for k in range(seg):
            a, b = i * seg + k, i * seg + (k + 1) % seg; f.append((a, b, b + seg, a + seg))
    return obj("ball", v, f, m, smooth=60)

# ---------------------------------------------------------------- boat
def hull(shape=None, mats=None, rim=0.045):
    N, S = 26, 9
    def dinghy(u, s, inner):
        beam = 0.88 * (1 - max(0, (u - 0.42) / 0.58) ** 2.3) * (0.93 + 0.07 * min(1, u * 4)) + 0.025
        sheer = 0.56 + 0.34 * u ** 2.6; keel = -0.16 + 0.62 * max(0, (u - 0.68) / 0.32) ** 2.3
        if inner: beam = max(0.004, beam - 0.07); keel += 0.12
        a = s * math.pi / 2; z = keel + (sheer - keel) * (1 - math.cos(a)) ** 0.8; x = beam * math.sin(a) ** 0.7
        if inner: z = max(z, 0.06 if u < 0.85 else z)
        return x, -2.0 + 4.4 * u + 0.12 * z * u + (0.07 * (1 - u) if inner else 0), z
    own = shape is None; shape = shape or dinghy
    v, f, idx = [], [], []
    W = 2 * S - 1
    for inner in (0, 1):
        for i in range(N):
            for k in range(W):
                s = (k - (S - 1)) / (S - 1); x, y, z = shape(i / (N - 1), abs(s), inner); v.append((math.copysign(x, s) if s else 0, y, z))
    off = N * W
    for i in range(N - 1):
        for k in range(W - 1):
            a = i * W + k; s = abs((k + 0.5 - (S - 1)) / (S - 1))
            f.append((a, a + 1, a + W + 1, a + W)); idx.append(0 if s < 0.5 else (1 if s < 0.88 else 2))
            f.append((off + a, off + a + W, off + a + W + 1, off + a + 1)); idx.append(3)
    for i in range(N - 1):
        for k in (0, W - 1): a = i * W + k; f.append((a, a + W, off + a + W, off + a)); idx.append(2)
    for k in range(W - 1):
        f.append((k, off + k, off + k + 1, k + 1)); idx.append(1)
        a = (N - 1) * W + k; f.append((a, a + 1, off + a + 1, off + a)); idx.append(1)
    mid = S - 1
    for base in (0, off):
        f.append(tuple(base + k for k in range(W))); idx.append(1 if base == 0 else 3)
    mats = mats or [mat("bottom", tex=tex_paint("bottom", (0.42, 0.13, 0.10)), rough=0.6), mat("paint", tex=tex_paint("paint", (0.13, 0.36, 0.33)), rough=0.4),
            mat("cream", tex=tex_paint("cream", (0.90, 0.84, 0.68)), rough=0.45), mat("inside", tex=tex_paint("inside", (0.62, 0.62, 0.56)), rough=0.7)]
    obj("hull", v, f, None, 0.6, mats=mats, idx=idx, smooth=50)
    for sx in (-1, 1):
        line = []
        for i in range(0, N, 2):
            x, y, z = shape(i / (N - 1), 1, 0); line.append((sx * x, y, z + 0.015))
        x, y, z = shape(1, 1, 0); line.append((0, y + 0.03, z + 0.015))
        tube(line, [rim] * len(line), mat("wood", tex=tex_wood("wood", (0.60, 0.40, 0.23))), 8)
    if own: tube([(0, -1.95, -0.17), (0, 0.8, -0.18), (0, 1.5, -0.08)], [0.03, 0.035, 0.03], mats[0], 6)

def outboard(y=-2.05, z=0.60, k=1.0, stripe=(0.90, 0.42, 0.10), body=(0.10, 0.11, 0.13), tiller=0.62, name="motor"):
    """Hangs on the transom at (0, y, z) and turns around that point."""
    def make():
        dark = mat("motor", body, 0.3); steel = mat("steel", (0.60, 0.62, 0.63), 0.35, 0.8); band = mat("stripe", stripe, 0.4); black = mat("rubber", (0.06, 0.06, 0.07), 0.8); P = lambda a, b, c: (a * k, y + b * k, z + c * k)
        box(P(0, -0.20, 0.33), (0.31 * k, 0.50 * k, 0.24 * k), dark, 0.075 * k); box(P(0, -0.23, 0.46), (0.25 * k, 0.38 * k, 0.10 * k), dark, 0.045 * k); box(P(0, -0.20, 0.265), (0.325 * k, 0.515 * k, 0.045 * k), band, 0.012 * k); box(P(0, -0.20, 0.19), (0.27 * k, 0.42 * k, 0.09 * k), black, 0.03 * k)
        box(P(0, -0.455, 0.36), (0.17 * k, 0.03 * k, 0.09 * k), black, 0.008 * k); box(P(0, 0.055, 0.35), (0.07 * k, 0.03 * k, 0.05 * k), band, 0.008 * k)
        for sx in (-1, 1): box(P(sx * 0.157, -0.22, 0.355), (0.012 * k, 0.26 * k, 0.045 * k), band, 0)
        tube([P(0, -0.18, 0.18), P(0, -0.20, -0.25), P(0, -0.22, -0.78)], [0.085 * k, 0.065 * k, 0.05 * k], dark, 10, (0.7, 1.4)); box(P(0, -0.30, -0.62), (0.20 * k, 0.40 * k, 0.018 * k), dark, 0.006 * k)
        tube([P(0, -0.04, -0.82), P(0, -0.20, -0.82), P(0, -0.40, -0.82)], [0.035 * k, 0.062 * k, 0.045 * k], dark, 9); box(P(0, -0.20, -0.95), (0.018 * k, 0.16 * k, 0.20 * k), dark, 0.006 * k)
        for a in (0, 2.09, 4.19): box(P(math.sin(a) * 0.09, -0.43, -0.82 + math.cos(a) * 0.09), (0.075 * k, 0.02 * k, 0.17 * k), steel, 0.005, ("Y", a))
        box(P(0, 0.0, 0.0), (0.21 * k, 0.13 * k, 0.24 * k), steel, 0.015)
        for sx in (-1, 1): tube([P(sx * 0.07, 0.08, -0.03), P(sx * 0.07, 0.13, -0.03)], [0.022 * k] * 2, black, 7)
        if tiller: tube([P(0, 0.02, 0.21), P(0, tiller * 0.55, 0.26)], [0.024, 0.021], dark, 8); tube([P(0, tiller * 0.55, 0.26), P(0, tiller, 0.27)], [0.027, 0.027], black, 9)
    group(name, (0, y, z), make)

def moved(fn, off, k=1.0):
    n = len(PARTS); fn()
    for o in PARTS[n:]:
        for v in o.data.vertices: v.co = v.co * k + Vector(off)

def krat(x, y, z):
    """Beer crate on the floor, a part of its own: in the game it slides about."""
    def make():
        c = mat("crate", (0.80, 0.55, 0.12), 0.6); g = mat("bottle", (0.10, 0.42, 0.20), 0.12); w = mat("caps", (0.86, 0.82, 0.70), 0.5)
        for s in (-1, 1): box((x + s * 0.21, y, z + 0.13), (0.025, 0.34, 0.26), c, 0.008); box((x, y + s * 0.16, z + 0.13), (0.42, 0.025, 0.26), c, 0.008)
        box((x, y, z + 0.015), (0.42, 0.32, 0.03), c, 0.0)
        for i in range(4):
            for j in range(3): a, b = x - 0.15 + i * 0.10, y - 0.10 + j * 0.10; tube([(a, b, z + 0.03), (a, b, z + 0.21), (a, b, z + 0.27), (a, b, z + 0.33)], [0.04, 0.04, 0.017, 0.015], g, 5, round_ends=False); tube([(a, b, z + 0.33), (a, b, z + 0.345)], [0.018] * 2, w, 5, round_ends=False)
    group("krat", (x, y, z), make)

def punter():
    def shape(u, s, inner):
        beam = 0.72 * (1 - max(0, (u - 0.42) / 0.58) ** 2.2) * (1 - 0.38 * max(0, (0.3 - u) / 0.3) ** 2) + 0.02
        sheer = 0.46 + 0.62 * max(0, (u - 0.55) / 0.45) ** 2 + 0.16 * max(0, (0.3 - u) / 0.3) ** 2; keel = -0.08 + 0.66 * max(0, (u - 0.72) / 0.28) ** 1.8 + 0.12 * max(0, (0.2 - u) / 0.2) ** 2
        if inner: beam = max(0.004, beam - 0.05); keel += 0.07
        k = max(0, (s - 0.5) / 0.5); return beam * (min(1, s / 0.5) * 0.74 + 0.26 * k), -2.9 + 6.2 * u + 0.18 * u * k + (0.05 * (1 - u) if inner else 0), keel + (max(sheer, keel + 0.05) - keel) * k
    tarw = mat("tarwood", tex=tex_wood("tarwood", (0.23, 0.17, 0.12)), rough=0.75); warm = mat("warmwood", tex=tex_wood("warmwood", (0.55, 0.37, 0.21)), rough=0.7)
    hull(shape, [tarw, tarw, mat("band", (0.16, 0.38, 0.24), 0.6), warm], 0.03); wood = MATS["wood"]
    outboard(-2.93, 0.56, 0.92, (0.75, 0.74, 0.70), (0.16, 0.24, 0.20), 0.50)
    def wide(y, z):
        """How far the inside reaches at this place and height."""
        best = 0.05
        for q in range(41):
            x, yy, zz = shape((y + 2.9) / 6.2, q / 40, 1)
            if zz <= z: best = x
        return best
    def board(y0, y1, z, m, thick=0.045, n=6):
        """A board that follows the sides, plank by plank."""
        for i in range(n):
            c0, c1 = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n - 0.012; w0, w1 = wide(c0, z) + 0.01, wide(c1, z) + 0.01
            obj("board", [(-w0, c0, z), (w0, c0, z), (w1, c1, z), (-w1, c1, z), (-w0, c0, z + thick), (w0, c0, z + thick), (w1, c1, z + thick), (-w1, c1, z + thick)], [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, 0.6)
    board(-2.35, -1.95, 0.31, wood, n=3); board(0.06, 0.34, 0.31, wood, n=2); board(1.95, 2.95, 0.60, warm, n=7); board(-2.84, -2.30, 0.50, warm, n=4)
    # Ribs: bent oak from one side to the other, with a knee at the top.
    for y in (-1.75, -1.05, -0.35, 0.65, 1.25, 1.80):
        line = []
        for q in range(-9, 10): x, yy, zz = shape((y + 2.9) / 6.2, abs(q) / 9 * 0.97, 1); line.append((math.copysign(max(0, x - 0.022), q) if q else 0, y, zz + 0.022))
        tube(line, [0.030] * len(line), wood, 5)
    for k in range(5): box((-0.36 + k * 0.18, -1.25, 0.045), (0.16, 1.35, 0.025), warm, 0.004)      # floor boards
    for sx in (-1, 1): tube([(sx * 0.66, 0.95, 0.52), (sx * 0.66, 0.95, 0.66)], [0.02, 0.02], MATS["steel"], 6)
    krat(0.0, -1.35, 0.055)
    # Sheaves of reed: tight at the butt, loose at the plumes, each tied twice.
    pale = mat("reed", (0.76, 0.63, 0.36), 0.95); dim = mat("reeddim", (0.62, 0.49, 0.26), 0.95); plume = mat("plume", (0.42, 0.30, 0.20), 0.95); rope = mat("rope", (0.36, 0.27, 0.16), 0.95)
    spots = [(0.0, 0.0)] + [(0.052, k * 1.047) for k in range(6)] + [(0.100, k * 0.698 + 0.2) for k in range(9)]
    for i, (x, z, y) in enumerate([(-0.31, 0.20, -0.72), (0.0, 0.19, -0.80), (0.31, 0.20, -0.70), (-0.16, 0.42, -0.62), (0.17, 0.43, -0.74)]):
        for q, (r, a) in enumerate(spots):
            a += i; dx, dz = math.cos(a) * r, math.sin(a) * r; k = 1 - 0.09 * (q % 4)
            tube([(x + dx * 1.12, y + 0.05 * (q % 3), z + dz * 1.12), (x + dx * 0.94, y + 0.42, z + dz * 0.94), (x * 0.93 + dx * 0.98, y + 1.55, z + 0.02 + dz * 0.98), (x * 0.84 + dx * 1.5, y + 2.05 * k + 0.1, z + 0.05 + dz * 1.4)], [0.034, 0.033, 0.030, 0.010], pale if q % 3 else dim, 5, round_ends=False)
            if q % 2 == 0: tube([(x * 0.84 + dx * 1.45, y + 2.0 * k + 0.05, z + 0.05 + dz * 1.4), (x * 0.82 + dx * 1.8, y + 2.0 * k + 0.22, z + 0.08 + dz * 1.6), (x * 0.80 + dx * 2.4, y + 2.0 * k + 0.42, z + 0.09 + dz * 1.9)], [0.010, 0.030, 0.004], plume, 5, round_ends=False)
        for at, r in ((0.42, 0.133), (1.55, 0.133)): tube([(x * (1 - at * 0.045), y + at - 0.02, z + at * 0.012), (x * (1 - at * 0.045), y + at + 0.02, z + at * 0.012)], [r, r], rope, 9, round_ends=False)
    # The pole every punter is pushed along with, iron fork at the end.
    tube([(-0.53, -1.55, 0.50), (-0.53, 0.4, 0.53), (-0.36, 1.90, 0.70)], [0.022, 0.024, 0.020], warm, 7)
    for s in (-1, 1): tube([(-0.36, 1.89, 0.70), (-0.36 + s * 0.045, 1.99, 0.71), (-0.35 + s * 0.05, 2.11, 0.72)], [0.012, 0.012, 0.007], MATS["steel"], 5)

def console():
    def shape(u, s, inner):
        beam = 1.08 * (1 - max(0, (u - 0.4) / 0.6) ** 2.5) + 0.03; sheer = 0.78 + 0.30 * u ** 2.2; keel = -0.22 + 0.80 * max(0, (u - 0.66) / 0.34) ** 2.2
        if inner: beam = max(0.004, beam - 0.14); keel = max(keel + 0.15, 0.16)
        a = s * math.pi / 2; z = keel + (sheer - keel) * (1 - math.cos(a)) ** 0.85; return beam * math.sin(a) ** 0.62, -2.5 + 5.6 * u + 0.25 * z * u + (0.12 * (1 - u) if inner else 0), max(z, 0.18) if inner and u < 0.9 else z
    white = mat("gel", (0.90, 0.90, 0.87), 0.18); mat("wood", (0.50, 0.34, 0.20)); hull(shape, [mat("antifoul", (0.12, 0.13, 0.15), 0.5), mat("navy", (0.07, 0.17, 0.33), 0.15), white, mat("deck", (0.70, 0.69, 0.64), 0.6)], 0.05); strake(shape, 0.80, 0.030, white)
    for y in (-1.75, -1.35, -0.45, -0.05, 0.85, 1.2): box((0, y, 0.166), (1.30 - max(0, y) * 0.25, 0.022, 0.012), mat("teak", (0.55, 0.38, 0.22)), 0)
    steel = mat("steel", (0.60, 0.62, 0.63), 0.35, 0.8); dark = mat("motor", (0.10, 0.11, 0.13), 0.3); seat = mat("seat", (0.86, 0.82, 0.74), 0.6)
    outboard(-2.50, 0.86, 1.22, (0.90, 0.42, 0.10), (0.90, 0.90, 0.88), 0)
    box((0, 0.35, 0.62), (0.78, 0.62, 0.95), white, 0.06); box((0, 0.22, 1.12), (0.72, 0.42, 0.10), dark, 0.03, ("X", 0.45)); 
    glass = mat("screen", (0.42, 0.56, 0.62)); G = [(-0.40, 0.42, 1.10), (-0.33, 0.66, 1.10), (0.33, 0.66, 1.10), (0.40, 0.42, 1.10)]; H = [(-0.37, 0.28, 1.46), (-0.30, 0.50, 1.56), (0.30, 0.50, 1.56), (0.37, 0.28, 1.46)]
    obj("ruit", G + H + [(x * 0.97, y - 0.012, z) for x, y, z in G + H], [(k, k + 1, k + 5, k + 4) for k in range(3)] + [(k + 12, k + 13, k + 9, k + 8) for k in range(3)] + [(4, 5, 13, 12), (5, 6, 14, 13), (6, 7, 15, 14)], glass, smooth=20); tube(H, [0.014] * 4, steel, 5); [tube([G[k], H[k]], [0.011] * 2, steel, 5) for k in range(4)]
    def wheel():
        c = Vector((0, -0.03, 1.12)); n = Vector((0, -0.92, 0.39)); u = Vector((1, 0, 0)); w = Vector((0, 0.39, 0.92))
        tube([c + (u * math.cos(a) + w * math.sin(a)) * 0.19 for a in np.linspace(0, 6.2832, 21)], [0.018] * 21, dark, 7, round_ends=False)
        for a in (1.57, 3.66, 5.76): tube([c, c + (u * math.cos(a) + w * math.sin(a)) * 0.18], [0.016, 0.012], steel, 6)
        ball(tuple(c + n * 0.01), 0.04, dark, 8, 6)
    group("wheel", (0, -0.03, 1.12), wheel); tube([(0, 0.04, 1.10), (0, 0.14, 1.06)], [0.03, 0.03], dark, 8)
    group("throttle", (0.30, 0.16, 1.15), lambda: (tube([(0.30, 0.16, 1.15), (0.30, 0.14, 1.27)], [0.014, 0.012], steel, 6), ball((0.30, 0.14, 1.28), 0.028, dark, 8, 6)))
    for sx in (-1, 1): box((sx * 0.20, 0.23, 1.185), (0.13, 0.10, 0.02), mat("gauge", (0.85, 0.86, 0.82), 0.3), 0.008, ("X", 0.45))
    tube([(-0.36, -1.62, 2.10), (-0.40, -1.72, 3.05)], [0.012, 0.005], white, 5)
    for sx in (-1, 1):
        for y in (-1.4, 0.2): tube([(sx * 1.16, y, 0.38), (sx * 1.17, y, 0.80)], [0.10, 0.10], mat("fender", (0.93, 0.93, 0.90), 0.4), 10)
    box((0, -0.95, 0.50), (0.95, 0.5, 0.62), seat, 0.06); box((0, -1.17, 0.95), (0.95, 0.10, 0.35), seat, 0.04); box((0, 1.65, 0.45), (1.0, 0.75, 0.35), seat, 0.06)
    for sx in (-1, 1): tube([(sx * 0.42, -1.75, 0.3), (sx * 0.40, -1.65, 1.95), (sx * 0.30, -1.62, 2.12)], [0.03] * 3, steel, 8); tube([(sx * 0.80, 0.9, 1.0), (sx * 0.70, 1.7, 1.24), (sx * 0.35, 2.55, 1.32), (0, 2.78, 1.34)], [0.02] * 4, steel, 6)
    krat(0.0, 1.05, 0.165); tube([(-0.30, -1.62, 2.12), (0.30, -1.62, 2.12)], [0.03, 0.03], steel, 8); tube([(0, -1.62, 2.12), (0, -1.62, 2.24)], [0.045, 0.045], dark, 8)

# ---------------------------------------------------------------- boards behind the boat (length along y, top at z = 0)
def deck(L, W, thick, rocker, col, edge, tip=0.5, pw=2.6, n=17, art=None, bands=()):
    """Rounded board. tip: how pointed the ends are; most points lie there. art: a third colour on these stretches."""
    v, f = [], []; ring = 10
    for i in range(n):
        u = math.sin(math.pi * (i / (n - 1) - 0.5)); w = max(W * (1 - abs(u) ** pw) ** tip, 0.02); y = u * L; h = rocker * abs(u) ** 2.4
        for k in range(ring): a = 2 * math.pi * k / ring; v.append((w * math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), y, h - thick / 2 + thick / 2 * math.copysign(abs(math.sin(a)) ** 0.7, math.sin(a))))
    idx = []
    for i in range(n - 1):
        for k in range(ring): f.append((i * ring + k, i * ring + (k + 1) % ring, (i + 1) * ring + (k + 1) % ring, (i + 1) * ring + k)); idx.append(2 if art and i in bands and k in (1, 2, 3) else 0 if k in (1, 2, 3) else 1)
    f += [tuple(range(ring)), tuple(range((n - 1) * ring, n * ring))]; idx += [1, 1]; obj("deck", v, f, None, mats=[col, edge, art or col], idx=idx, smooth=50)

def plank():
    a = mat("wood1", (0.62, 0.43, 0.25)); b = mat("wood2", (0.52, 0.34, 0.19)); r = mat("rope", (0.72, 0.60, 0.40))
    deck(0.80, 0.27, 0.035, 0.17, a, b, 0.45, 5)
    for x in (-0.09, 0.09): box((x, 0, 0.001), (0.008, 1.15, 0.004), b, 0)
    for y in (-0.42, 0.44): box((0, y, 0.012), (0.46, 0.07, 0.022), b, 0.006)
    for y in (-0.20, 0.17): x = -0.10 if y < 0 else 0.10; tube([(x - 0.10, y, 0.0), (x - 0.06, y, 0.10), (x + 0.06, y, 0.10), (x + 0.10, y, 0.0)], [0.018] * 4, r, 6)

def kneeboard():
    deck(0.74, 0.30, 0.085, 0.10, mat("lime", (0.56, 0.74, 0.10)), mat("black", (0.09, 0.09, 0.10)), 0.42, 3.2, 19, mat("teal", (0.08, 0.46, 0.50)), (3, 14))
    pad = mat("pad", (0.16, 0.17, 0.20))
    for s in (-1, 1): ball((s * 0.12, 0.02, 0.0), (0.11, 0.16, 0.035), pad, 12, 6); ball((s * 0.12, -0.34, 0.01), (0.09, 0.15, 0.03), pad, 10, 6)
    tube([(-0.31, 0.10, -0.03), (-0.24, 0.10, 0.17), (0, 0.10, 0.215), (0.24, 0.10, 0.17), (0.31, 0.10, -0.03)], [0.03] * 5, mat("orange", (0.93, 0.42, 0.07)), 8, (0.45, 1.3))

def wakeboard():
    deck(0.71, 0.215, 0.028, 0.085, mat("blue", (0.10, 0.36, 0.62)), mat("orange", (0.93, 0.42, 0.07)), 0.40, 3.4, 21, mat("white", (0.92, 0.92, 0.90)), (4, 15))
    boot = mat("black", (0.09, 0.09, 0.10)); w = mat("white", (0.92, 0.92, 0.90))
    for y in (-0.26, 0.26):
        box((0, y, 0.014), (0.30, 0.17, 0.025), boot, 0.01)
        tube([(-0.02, y, 0.03), (-0.02, y, 0.14), (-0.03, y, 0.25)], [0.075, 0.078, 0.082], boot, 12); tube([(-0.03, y, 0.06), (0.15, y, 0.045)], [0.062, 0.045], boot, 10)
        for z in (0.12, 0.20): tube([(-0.022, y, z - 0.012), (-0.024, y, z + 0.012)], [0.086, 0.086], w, 12, round_ends=False)
    for y in (-0.62, 0.62): box((0, y, 0.0), (0.012, 0.10, 0.12), boot, 0.003)

def band():
    rub = mat("rubber", (0.075, 0.075, 0.08), 0.8); rope = mat("rope", (0.86, 0.72, 0.30)); red = mat("cover", (0.80, 0.14, 0.10)); w = mat("white", (0.92, 0.92, 0.90)); n = 28
    tube([(0.50 * math.cos(a), 0.50 * math.sin(a), 0.16) for a in np.linspace(0, 2 * math.pi, n + 1)], [0.235] * (n + 1), rub, 12, (1, 0.86), round_ends=False)
    ball((0, 0, 0.12), (0.42, 0.42, 0.06), red, 16, 6); PARTS[-1].data.materials[0] = red
    for k in range(8): a = k * math.pi / 4 + 0.2; c = Vector((math.cos(a), math.sin(a), 0)); tube([c * 0.27 + Vector((0, 0, 0.10)), c * 0.36 + Vector((0, 0, 0.33)), c * 0.52 + Vector((0, 0, 0.375)), c * 0.68 + Vector((0, 0, 0.31)), c * 0.745 + Vector((0, 0, 0.14))], [0.016] * 5, rope, 5)
    for sx in (-1, 1): tube([(sx * 0.13, 0.48, 0.36), (sx * 0.14, 0.50, 0.44), (sx * 0.30, 0.42, 0.44), (sx * 0.31, 0.40, 0.35)], [0.02] * 4, w, 6)
    box((0, -0.74, 0.22), (0.05, 0.03, 0.09), w, 0.01)

def deur():
    """Somebody's front door, letterbox and all. The end with the window is bent up a little: it was left out in the rain."""
    g = mat("deur", (0.05, 0.26, 0.20), 0.45); d = mat("deur2", (0.035, 0.18, 0.145), 0.5); brass = mat("brass", (0.90, 0.66, 0.22), 0.3); w = mat("white", (0.92, 0.92, 0.90)); glass = mat("glas", (0.18, 0.42, 0.50), 0.15); m = mat("mat", (0.30, 0.17, 0.075), 0.95); rope = mat("rope", (0.86, 0.72, 0.30)); wood = mat("wood1", (0.62, 0.43, 0.25))
    def up(y): return 0.0 if y < 0.42 else 0.30 * (y - 0.42) ** 1.5
    ys = [-0.98, -0.6, -0.2, 0.2, 0.42, 0.6, 0.78, 0.98]
    for a, b in zip(ys, ys[1:]):
        t = math.atan2(up(b) - up(a), b - a); c = ((a + b) / 2, (up(a) + up(b)) / 2)
        box((0, c[0], c[1]), (0.76, (b - a) / math.cos(t) + 0.006, 0.05), g, 0.008, ("X", t))
    # Two panels, with their edges standing up.
    for y0, y1 in ((-0.88, -0.30), (-0.02, 0.36)):
        for sx in (-1, 1):
            x = sx * 0.18; box((x, (y0 + y1) / 2, 0.026), (0.26, y1 - y0, 0.010), d, 0.004)
            for q in (-1, 1): box((x + q * 0.135, (y0 + y1) / 2, 0.030), (0.022, y1 - y0 + 0.02, 0.018), g, 0.005)
            for y in (y0, y1): box((x, y, 0.030), (0.29, 0.022, 0.018), g, 0.005)
    # The window, on the part that is bent.
    t = math.atan2(up(0.90) - up(0.60), 0.30)
    box((0, 0.75, up(0.75) + 0.026), (0.54, 0.30, 0.012), w, 0.006, ("X", t)); box((0, 0.75, up(0.75) + 0.040), (0.46, 0.22, 0.010), glass, 0.0, ("X", t)); box((0, 0.75, up(0.75) + 0.046), (0.022, 0.24, 0.010), w, 0.0, ("X", t))
    # Letterbox, knob, bell and the number.
    box((0, -0.16, 0.030), (0.30, 0.085, 0.014), brass, 0.006); box((0, -0.16, 0.038), (0.23, 0.040, 0.012), mat("black", (0.09, 0.09, 0.10)), 0.004)
    tube([(0.315, 0.10, 0.02), (0.315, 0.10, 0.070)], [0.012, 0.012], brass, 8); ball((0.315, 0.10, 0.085), (0.034, 0.034, 0.026), brass, 12, 6)
    def bar(x, y, a, b): box((x, y, 0.036), (a, b, 0.012), w, 0.0)
    bar(-0.055, 0.485, 0.016, 0.085)
    for y in (0.450, 0.485, 0.520): bar(0.03, y, 0.056, 0.015)
    bar(0.055, 0.485, 0.015, 0.085)
    # The doormat has stayed on, for the grip, with a rope across it for your foot.
    box((0, -0.48, 0.040), (0.50, 0.32, 0.022), m, 0.008)
    for y in (-0.60, -0.36): box((0, y, 0.052), (0.42, 0.014, 0.006), wood, 0.0)
    for y, z in ((0.18, 0.01), (-0.48, 0.03)): tube([(0.17 * math.cos(q * math.pi / 8), y, z + 0.125 * math.sin(q * math.pi / 8)) for q in range(9)], [0.016] * 9, rope, 6)
    for y in (-0.80, 0.30): box((-0.385, y, 0.0), (0.02, 0.13, 0.055), brass, 0.004)

def surf():
    """Short, wide at the back and with a pointed nose; somebody drew a sun on it."""
    v, f = [], []; ring = 10; n = 21; L = 0.80; W = 0.265; thick = 0.055
    top = mat("white", (0.92, 0.92, 0.90)); rim = mat("orange", (0.93, 0.42, 0.07)); teal = mat("teal", (0.08, 0.46, 0.50)); pad = mat("pad", (0.16, 0.17, 0.20))
    for i in range(n):
        u = math.sin(math.pi * (i / (n - 1) - 0.5)); y = u * L
        w = max(W * ((1 - abs(u) ** 2.0) ** 0.72 if u > 0 else (1 - abs(u) ** 5.0) ** 0.42), 0.02); h = 0.17 * max(u, 0) ** 2.6 + 0.03 * max(-u, 0) ** 2
        for k in range(ring): a = 2 * math.pi * k / ring; v.append((w * math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), y, h - thick / 2 + thick / 2 * math.copysign(abs(math.sin(a)) ** 0.7, math.sin(a))))
    idx = []
    for i in range(n - 1):
        for k in range(ring): f.append((i * ring + k, i * ring + (k + 1) % ring, (i + 1) * ring + (k + 1) % ring, (i + 1) * ring + k)); idx.append((2 if i in (13, 15) else 0) if k in (1, 2, 3) else 1)
    f += [tuple(range(ring)), tuple(range((n - 1) * ring, n * ring))]; idx += [1, 1]; obj("deck", v, f, None, mats=[top, rim, teal], idx=idx, smooth=50)
    # Grip under the back foot, a stringer down the middle, and three fins.
    for x in (-0.095, 0.0, 0.095): box((x, -0.44, 0.004), (0.080, 0.34, 0.012), pad, 0.004)
    box((0, -0.62, 0.014), (0.26, 0.030, 0.030), pad, 0.008); box((0, 0.02, 0.001), (0.010, 0.52, 0.004), teal, 0)
    for a in range(8): t = a * math.pi / 4; box((0.075 * math.cos(t), 0.27 + 0.075 * math.sin(t), 0.008), (0.045, 0.012, 0.004), rim, 0, ("Z", t))
    ball((0, 0.27, 0.004), (0.042, 0.042, 0.007), rim, 14, 5)
    for x, y in ((-0.15, -0.55), (0.15, -0.55), (0, -0.70)): box((x, y, -0.085), (0.010, 0.10, 0.11), teal, 0.003, ("X", -0.35))

def banaan():
    yel = mat("yellow", (0.94, 0.66, 0.05), 0.45); tip = mat("tip", (0.30, 0.22, 0.08), 0.6); seam = mat("orange", (0.90, 0.52, 0.04), 0.5); w = mat("white", (0.92, 0.92, 0.90)); blk = mat("rubber", (0.075, 0.075, 0.08), 0.8)
    body = [(0, -2.05, 0.52), (0, -1.95, 0.46), (0, -1.6, 0.38), (0, -0.8, 0.34), (0, 0.2, 0.34), (0, 1.0, 0.36), (0, 1.6, 0.46), (0, 2.05, 0.66), (0, 2.35, 0.90)]
    tube(body, [0.10, 0.20, 0.27, 0.30, 0.30, 0.29, 0.26, 0.20, 0.12], yel, 14, uv=1.0); tube([(0, 2.33, 0.88), (0, 2.46, 1.02)], [0.115, 0.07], tip, 10); tube([(0, -2.04, 0.515), (0, -2.12, 0.57)], [0.09, 0.05], tip, 10)
    for sx in (-1, 1):
        tube([(sx * 0.44, -1.75, 0.16), (sx * 0.46, -1.2, 0.12), (sx * 0.46, 1.0, 0.12), (sx * 0.40, 1.65, 0.20), (sx * 0.28, 1.95, 0.32)], [0.11, 0.15, 0.15, 0.13, 0.08], yel, 12)
        tube([(sx * 0.275, -1.6, 0.42), (sx * 0.295, -0.8, 0.40), (sx * 0.295, 0.9, 0.42), (sx * 0.25, 1.6, 0.52)], [0.014] * 4, seam, 5)
    for y in (-1.35, -0.55, 0.25, 1.05): tube([(-0.17, y + 0.42, 0.60), (-0.12, y + 0.44, 0.72), (0.12, y + 0.44, 0.72), (0.17, y + 0.42, 0.60)], [0.020] * 4, w, 6); box((0, y + 0.42, 0.635), (0.36, 0.08, 0.02), blk, 0.008)
    tube([(-0.26, 1.7, 0.36), (0, 2.25, 0.42), (0.26, 1.7, 0.36)], [0.022] * 3, blk, 6)

def verhuizing():
    """A flat barge and what somebody owns: each piece a group of its own, standing on its own middle."""
    def part(name): GROUP[0] = name; PIVOT[name] = Vector((0, 0, 0))
    SEGMENTS[0] = 1
    part("schuit"); tar = mat("tar", (0.13, 0.15, 0.17)); plank = mat("plank", (0.60, 0.44, 0.27)); dark = mat("plank2", (0.50, 0.36, 0.22)); rim = mat("rim", (0.16, 0.38, 0.30)); rope = mat("rope", (0.80, 0.70, 0.50)); tyre = mat("rubber", (0.075, 0.075, 0.08), 0.8); steel = mat("steel", (0.70, 0.72, 0.73))
    v = [(sx * 1.02, y, z) for y, z in ((-2.75, 0.36), (-2.35, -0.14), (2.35, -0.14), (2.75, 0.36)) for sx in (-1, 1)]
    obj("hull", v, [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (0, 2, 4, 6), (1, 7, 5, 3), (0, 6, 7, 1)], tar)
    for k in range(18): box((0, -2.55 + k * 0.30, 0.385), (1.98, 0.28, 0.05), plank if k % 3 else dark, 0.006)
    for sx in (-1, 1): box((sx * 1.02, 0, 0.36), (0.09, 5.55, 0.13), rim, 0.02)
    for sy in (-1, 1): box((0, sy * 2.75, 0.36), (2.1, 0.09, 0.13), rim, 0.02); cleat(0.7, sy * 2.62, 0.41, steel); cleat(-0.7, sy * 2.62, 0.41, steel)
    for sx in (-1, 1):
        for y in (-1.7, 0, 1.7): loop((sx * 1.12, y, 0.17), 0.17, 0.065, tyre, 11, "yz", seg=5)
    coil((0.55, 2.35, 0.42), rope, 0.16)
    part("bed"); ticking = mat("ticking", (0.90, 0.88, 0.80)); blue = mat("blue", (0.30, 0.44, 0.62)); wood = mat("wood", (0.45, 0.28, 0.15))
    box((0, 0, 0.12), (1.30, 1.90, 0.14), wood, 0.02); box((0, 0, 0.27), (1.34, 1.94, 0.18), ticking, 0.05)
    for y in (-0.7, -0.35, 0, 0.35, 0.7): box((0, y, 0.27), (1.345, 0.07, 0.185), blue, 0.05)
    part("bank"); red = mat("sofa", (0.66, 0.20, 0.16), 0.9); red2 = mat("sofa2", (0.76, 0.27, 0.21), 0.9); wh = mat("white", (0.90, 0.89, 0.84))
    box((0, 0.05, 0.22), (1.75, 0.72, 0.22), red, 0.05); box((0, 0.38, 0.55), (1.75, 0.20, 0.62), red, 0.08)
    for sx in (-1, 1): box((sx * 0.88, 0.04, 0.38), (0.20, 0.80, 0.50), red, 0.08); box((sx * 0.39, -0.02, 0.38), (0.75, 0.62, 0.15), red2, 0.05); box((sx * 0.39, 0.25, 0.62), (0.72, 0.14, 0.42), red2, 0.06, ((1, 0, 0), -0.15))
    box((0.55, 0.12, 0.60), (0.36, 0.12, 0.34), mat("cushion", (0.92, 0.72, 0.22)), 0.05, ((1, 0, 0), -0.4))
    for sx in (-1, 1):
        for y in (-0.25, 0.36): tube([(sx * 0.80, y, 0.0), (sx * 0.80, y, 0.12)], [0.03, 0.04], wood, 6)
    part("piano"); blk = mat("lak", (0.16, 0.09, 0.06), 0.25); ivory = mat("ivory", (0.94, 0.92, 0.84)); gold = mat("brass", (0.80, 0.60, 0.22), 0.3, 0.7)
    box((0, 0.14, 0.60), (1.42, 0.36, 1.20), blk, 0.02); box((0, 0.12, 1.21), (1.50, 0.46, 0.04), blk, 0.01); box((0, -0.16, 0.66), (1.42, 0.32, 0.10), blk, 0.015); box((0, -0.18, 0.722), (1.24, 0.20, 0.025), ivory, 0.004)
    for k in range(17):
        if k % 7 not in (2, 6): box((-0.57 + k * 0.071, -0.145, 0.74), (0.032, 0.12, 0.022), blk, 0.002)
    for sx in (-1, 1): box((sx * 0.66, -0.26, 0.32), (0.08, 0.10, 0.62), blk, 0.012); box((sx * 0.66, -0.10, 0.04), (0.10, 0.50, 0.08), blk, 0.012); tube([(sx * 0.42, -0.05, 0.98), (sx * 0.42, -0.12, 0.98), (sx * 0.42, -0.12, 1.06)], [0.012] * 3, gold, 6); tube([(sx * 0.42, -0.12, 1.06), (sx * 0.42, -0.12, 1.16)], [0.018] * 2, ivory, 6)
    box((0, -0.045, 0.98), (0.44, 0.012, 0.26), ivory, 0.002, ((1, 0, 0), 0.15))
    for sx in (-1, 0, 1): box((sx * 0.09, -0.08, 0.10), (0.05, 0.14, 0.015), gold, 0.003)
    part("palm"); pot = mat("pot", (0.72, 0.36, 0.20)); leaf = mat("leaf", (0.24, 0.50, 0.18)); leaf2 = mat("leaf2", (0.36, 0.60, 0.22))
    tube([(0, 0, 0.0), (0, 0, 0.26)], [0.12, 0.17], pot, 12, round_ends=False); tube([(0, 0, 0.24), (0, 0, 0.29)], [0.19, 0.19], pot, 12, round_ends=False); tube([(0, 0, 0.27), (0, 0, 0.275)], [0.155, 0.155], mat("earth", (0.20, 0.13, 0.08)), 10, round_ends=False)
    for k in range(9):
        a = k * 2.4; r = 0.42 + 0.06 * (k % 3); h = 0.66 + 0.05 * (k % 4); c, s_ = math.cos(a), math.sin(a)
        tube([(0.02 * c, 0.02 * s_, 0.26), (r * 0.4 * c, r * 0.4 * s_, h), (r * 0.8 * c, r * 0.8 * s_, h + 0.02), (r * c, r * s_, h - 0.16)], [0.012, 0.05, 0.055, 0.008], leaf if k % 2 else leaf2, 5, flat=(1, 0.3))
    part("koelkast"); wt = mat("fridge", (0.80, 0.88, 0.84), 0.35); gr = mat("grey", (0.42, 0.44, 0.45))
    box((0, 0, 0.80), (0.66, 0.62, 1.52), wt, 0.07); box((0, -0.32, 0.52), (0.62, 0.05, 0.92), wt, 0.02); box((0, -0.32, 1.26), (0.62, 0.05, 0.50), wt, 0.02)
    for z in (0.78, 1.16): tube([(0.22, -0.345, z - 0.11), (0.22, -0.39, z - 0.08), (0.22, -0.39, z + 0.08), (0.22, -0.345, z + 0.11)], [0.014] * 4, steel, 6)
    for x, z, c in ((-0.18, 1.32, (0.90, 0.30, 0.20)), (-0.05, 1.18, (0.95, 0.75, 0.15)), (-0.20, 0.80, (0.25, 0.50, 0.75))): box((x, -0.35, z), (0.08, 0.012, 0.08), mat("mag%d" % (z * 100), c), 0.003)
    box((-0.02, -0.349, 0.62), (0.16, 0.006, 0.21), ivory, 0.001)
    for sx in (-1, 1):
        for y in (-0.22, 0.22): box((sx * 0.26, y, 0.025), (0.07, 0.07, 0.05), gr, 0.005)
    part("klok"); wal = mat("walnut", (0.42, 0.23, 0.11), 0.4)
    box((0, 0, 0.18), (0.48, 0.34, 0.36), wal, 0.02); box((0, 0, 0.80), (0.34, 0.26, 0.90), wal, 0.012); box((0, 0, 1.43), (0.46, 0.32, 0.42), wal, 0.02); box((0, 0, 1.67), (0.52, 0.36, 0.06), wal, 0.015)
    ball((0, 0, 1.75), 0.05, gold, 8, 6)
    for sx in (-1, 1): ball((sx * 0.22, 0, 1.73), 0.035, gold, 8, 6)
    box((0, -0.134, 0.80), (0.20, 0.01, 0.66), mat("glass", (0.14, 0.12, 0.10), 0.2), 0.002); tube([(0, -0.145, 1.10), (0, -0.145, 0.66)], [0.008] * 2, gold, 5); tube([(0, -0.142, 0.62), (0, -0.152, 0.62)], [0.065] * 2, gold, 12)
    tube([(0, -0.160, 1.43), (0, -0.166, 1.43)], [0.155] * 2, ivory, 18, round_ends=False); loop((0, -0.168, 1.43), 0.158, 0.014, gold, 19, "xz"); box((0, -0.172, 1.48), (0.014, 0.006, 0.10), blk, 0); box((0.035, -0.172, 1.43), (0.08, 0.006, 0.014), blk, 0)

# ---------------------------------------------------------------- other boats. Seats are listed in game/scripts/traffic.gd
def shell(L, B, sheer, bow, mats, back=0.25, flat=0.6, keel=-0.16, rim=0.03, floor=0.06, point=2.2, rise=0.72, rimmat=None):
    def shape(u, s, inner):
        beam = B * (1 - max(0, (u - 0.45) / 0.55) ** point) * (1 - back * max(0, (0.25 - u) / 0.25) ** 2) + 0.02; top = sheer + bow * u ** 3; k = keel + (top - 0.18 - keel) * max(0, (u - rise) / (1 - rise)) ** 2
        if inner: beam = max(0.004, beam - 0.05); k = max(k + 0.05, floor)
        t = max(0, (s - flat) / (1 - flat)); return beam * (min(1, s / flat) * 0.82 + 0.18 * t ** 0.6), -L / 2 + L * u + 0.10 * t * u + (0.05 * (1 - u) if inner else 0), k + (max(top, k + 0.05) - k) * t
    if rimmat: MATS["wood"] = rimmat
    else: mat("wood", (0.45, 0.30, 0.18))
    hull(shape, mats, rim); return shape

def loop(c, r, th, m, n=17, plane="xz", tilt=0.0, seg=6):
    """Ring: steering wheel, lifebuoy, coil of rope."""
    q = [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 6.2832, n)]
    P = [(c[0] + x, c[1] - y * math.sin(tilt), c[2] + y * math.cos(tilt)) if plane == "xz" else (c[0] + x, c[1] + y, c[2]) if plane == "xy" else (c[0], c[1] + x, c[2] + y) for x, y in q]; tube(P, [th] * n, m, seg, round_ends=False)
def coil(c, m, r=0.16, n=3):
    for k in range(n): loop((c[0], c[1], c[2] + k * 0.03), r - k * 0.012, 0.018, m, 13, "xy", seg=5)
def fend(x, y, z, m, rope, top, h=0.34): tube([(x, y, z), (x, y, z + 0.04), (x, y, z + h - 0.04), (x, y, z + h)], [0.05, 0.085, 0.085, 0.04], m, 9); tube([(x, y, z + h), (x * 0.96, y, top)], [0.009] * 2, rope, 4)
def cleat(x, y, z, m): box((x, y, z + 0.03), (0.03, 0.05, 0.05), m, 0.004); box((x, y, z + 0.06), (0.025, 0.17, 0.02), m, 0.004)
def bottle(x, y, z, m, cap): tube([(x, y, z), (x, y, z + 0.14), (x, y, z + 0.18), (x, y, z + 0.24)], [0.036, 0.036, 0.015, 0.014], m, 7); tube([(x, y, z + 0.24), (x, y, z + 0.255)], [0.017] * 2, cap, 6)

def fluister():
    """Rented electric boat: light polyester, benches along the sides, a slow engine."""
    white = mat("white", (0.86, 0.87, 0.84)); green = mat("green", (0.20, 0.42, 0.30)); inn = mat("inn", (0.72, 0.74, 0.71)); grey = mat("grey", (0.42, 0.44, 0.45))
    sh = shell(4.9, 0.92, 0.55, 0.18, [green, white, white, inn], rimmat=grey); [decal(sh, sx, (0.84, 0.03, 0.97), (0.93, 0.03, 0.97), green, 24, 3) for sx in (-1, 1)]; strake(sh, 0.78, 0.018, grey); seat = mat("seat", (0.30, 0.44, 0.52))
    for sx in (-1, 1): box((sx * 0.61, -0.62, 0.33), (0.34, 2.0, 0.10), seat, 0.03); box((sx * 0.58, -0.62, 0.17), (0.24, 1.9, 0.22), inn, 0.01)
    box((0, 1.38, 0.42), (0.62, 0.42, 0.06), inn, 0.02); box((0, -1.85, 0.38), (1.15, 0.36, 0.10), seat, 0.03)
    outboard(-2.44, 0.52, 0.75, (0.25, 0.60, 0.80), (0.86, 0.87, 0.84), 0.62); box((0.12, 1.38, 0.52), (0.18, 0.14, 0.14), mat("bag", (0.85, 0.30, 0.20)), 0.02)
    # A number on the bow, a stripe, fenders, a battery box, a picnic basket and a life jacket: hired for the day.
    rope = mat("rope", (0.80, 0.70, 0.50)); steel = mat("steel", (0.70, 0.72, 0.73)); dark = mat("dark", (0.12, 0.13, 0.15)); orange = mat("orange", (0.92, 0.42, 0.08)); wick = mat("wick", (0.62, 0.45, 0.24))
    for sx in (-1, 1):
        for y in (-1.5, 0.3): fend(sx * 1.02, y, 0.20, green, rope, 0.56)
        for y in (-2.1, 1.7): cleat(sx * (0.80 if y < 0 else 0.55), y, 0.58 if y < 0 else 0.64, steel)
        for k in range(5): box((sx * 0.61, -1.45 + k * 0.40, 0.385), (0.33, 0.02, 0.012), inn, 0)
    box((0, -1.35, 0.17), (0.42, 0.34, 0.24), dark, 0.02); box((0, -1.35, 0.30), (0.44, 0.36, 0.03), white, 0.01); tube([(0.05, -1.5, 0.28), (0.1, -1.9, 0.2), (0.05, -2.36, 0.55)], [0.012] * 3, dark, 5)
    box((-0.12, 0.55, 0.17), (0.46, 0.30, 0.22), wick, 0.03); tube([(-0.12, 0.40, 0.26), (-0.12, 0.42, 0.42), (-0.12, 0.68, 0.42), (-0.12, 0.70, 0.26)], [0.012] * 4, wick, 5); box((-0.20, 0.55, 0.295), (0.22, 0.31, 0.012), mat("cloth", (0.80, 0.20, 0.18)), 0.004); bottle(0.03, 0.55, 0.20, mat("glassg", (0.12, 0.34, 0.16)), orange)
    box((0.60, 0.10, 0.43), (0.28, 0.36, 0.08), orange, 0.03); coil((0, 1.75, 0.50), rope, 0.13); tube([(-0.35, -0.9, 0.14), (-0.30, 1.0, 0.16)], [0.018] * 2, wick, 6); box((-0.29, 1.2, 0.165), (0.14, 0.42, 0.02), wick, 0.006)

def sloep():
    navy = mat("navy", (0.10, 0.20, 0.33)); cream = mat("cream", (0.88, 0.84, 0.72)); teak = mat("teak", (0.58, 0.38, 0.21)); rope = mat("rope", (0.80, 0.70, 0.50))
    sh = shell(6.0, 1.12, 0.72, 0.34, [mat("red", (0.42, 0.13, 0.10)), navy, cream, teak], 0.22, 0.5, -0.20, 0.055, 0.10, 2.0, rimmat=rope); cu = mat("cushion", (0.78, 0.76, 0.68))
    box((0, 1.90, 0.80), (0.72, 0.8, 0.04), teak, 0.01); box((0, -2.55, 0.66), (1.55, 0.55, 0.05), teak, 0.01)
    for sx in (-1, 1): box((sx * 0.70, -0.9, 0.42), (0.40, 2.3, 0.26), teak, 0.01); box((sx * 0.70, -0.9, 0.59), (0.42, 2.3, 0.08), cu, 0.03)
    box((0, -1.05, 0.42), (0.50, 0.75, 0.62), teak, 0.03); box((0, 0.95, 0.42), (1.1, 0.42, 0.30), teak, 0.01); box((0, 0.95, 0.60), (1.15, 0.42, 0.08), cu, 0.03)
    tube([(0.32, -1.45, 0.45), (0.32, -1.45, 1.02)], [0.03] * 2, teak, 7); group("wheel", (0.32, -1.52, 1.05), lambda: (loop((0.32, -1.52, 1.05), 0.2, 0.018, teak, 17), [tube([(0.32, -1.52, 1.05), (0.32 + 0.19 * math.cos(a), -1.52, 1.05 + 0.19 * math.sin(a))], [0.014, 0.010], teak, 5) for a in (1.57, 3.66, 5.76)])); krat(0.0, 0.25, 0.105)
    tube([(0, -2.8, 0.70), (0, -3.05, 1.75)], [0.018] * 2, teak, 6)
    for k, c in enumerate([(0.13, 0.25, 0.52), (0.93, 0.92, 0.88), (0.72, 0.12, 0.13)]): box((0, -3.32, 1.30 + k * 0.13), (0.012, 0.58, 0.13), mat("f%d" % k, c), 0)
    # Spray hood folded down, planks, instrument panel, fenders, lamps, bollard, bucket: a boat somebody polishes every Saturday.
    steel = mat("steel", (0.76, 0.78, 0.79)); dark = mat("dark", (0.12, 0.13, 0.15)); w = mat("white", (0.92, 0.92, 0.88)); hood = mat("hood", (0.14, 0.24, 0.36))
    for k in range(5): box((-0.28 + 0.14 * k, 1.90, 0.825), (0.012, 0.76, 0.008), dark, 0)
    for k in range(4): box((0, -2.75 + 0.13 * k, 0.69), (1.5, 0.012, 0.006), dark, 0)
    tube(*soft([(-1.02, 0.62, 0.86), (-0.93, 1.18, 0.92), (-0.55, 1.46, 0.93), (0, 1.52, 0.93), (0.55, 1.46, 0.93), (0.93, 1.18, 0.92), (1.02, 0.62, 0.86)], [0.06, 0.085, 0.10, 0.10, 0.10, 0.085, 0.06], 2), hood, 8); [loop((x, y, 0.93), 0.108, 0.010, cu, 11, pl, seg=4) for x, y, pl in ((-0.28, 1.50, 'yz'), (0.28, 1.50, 'yz'))]; strake(sh, 0.90, 0.026, rope)
    box((0.14, -1.44, 0.66), (0.20, 0.03, 0.14), dark, 0.01)
    for x in (0.09, 0.19): tube([(x, -1.455, 0.67), (x, -1.47, 0.67)], [0.035] * 2, w, 10)
    for sx in (-1, 1):
        for y in (-1.9, -0.3, 1.1): fend(sx * (1.17 if y < 1 else 1.08), y, 0.24, w if y != -0.3 else navy, rope, 0.80 if y < 1 else 0.92)
        for y in (-2.45, 2.3): cleat(sx * (0.88 if y < 0 else 0.42), y, 0.78 if y < 0 else 1.04, steel)
        tube([(sx * 0.16, 2.80, 1.12), (sx * 0.20, 2.80, 1.12)], [0.035] * 2, mat("port" if sx < 0 else "stb", (0.8, 0.1, 0.1) if sx < 0 else (0.1, 0.6, 0.25)), 8)
    tube([(0, 2.55, 1.02), (0, 2.55, 1.24)], [0.05, 0.06], steel, 9); tube([(-0.10, 2.55, 1.17), (0.10, 2.55, 1.17)], [0.022] * 2, steel, 7); coil((0, 2.12, 0.84), rope, 0.17, 4)
    tube([(-0.30, 0.10, 0.12), (-0.30, 0.10, 0.36)], [0.10, 0.13], steel, 10); bottle(0.10, 0.95, 0.64, mat("glassg", (0.12, 0.34, 0.16)), w); [tube([(x, 0.98, 0.64), (x, 0.98, 0.70), (x, 0.98, 0.76)], [0.02, 0.008, 0.03], w, 7) for x in (0.24, 0.34)]

def kano():
    red = mat("red", (0.72, 0.16, 0.10)); shell(4.6, 0.42, 0.32, 0.16, [red, red, red, mat("inn", (0.70, 0.62, 0.45))], 1.0, 0.55, -0.10, 0.018, 0.0, 1.8, 0.80, mat("teak", (0.58, 0.38, 0.21)))
    for y in (-1.1, 0.85): box((0, y, 0.20), (0.58 if y > 0 else 0.50, 0.24, 0.03), MATS["teak"], 0.01)
    box((0, -0.15, 0.13), (0.34, 0.5, 0.24), mat("bag", (0.18, 0.36, 0.52)), 0.06)

def kanadees():
    """Your own canoe: canvas over cedar ribs, two woven seats, and everything for a day on the water."""
    paint = mat("verf", (0.10, 0.34, 0.27)); cream = mat("cream", (0.90, 0.85, 0.70)); cedar = mat("cedar", (0.70, 0.46, 0.25)); ash = mat("ash", (0.52, 0.32, 0.16)); rope = mat("rope", (0.80, 0.70, 0.50)); dark = mat("dark", (0.12, 0.13, 0.15)); cane = mat("cane", (0.86, 0.72, 0.44))
    sh = shell(5.4, 0.54, 0.38, 0.24, [paint, paint, paint, cedar], 1.0, 0.55, -0.12, 0.022, 0.0, 2.0, 0.80, ash)
    strake(sh, 0.80, 0.020, cream)
    # Ribs you see on the inside, two seats of cane, and the yoke to carry it by.
    for k in range(11):
        y = -1.75 + k * 0.35; b = 0.44 * (1 - max(0, (abs(y) - 0.5) / 2.4) ** 1.7)
        tube([(b * math.sin(a), y, 0.225 - 0.215 * math.cos(a)) for a in np.linspace(-1.25, 1.25, 9)], [0.013] * 9, ash, 5, round_ends=False)
    for y, w in ((-1.45, 0.62), (1.10, 0.70)):
        for d in (-0.16, 0.16): box((0, y + d, 0.285), (w + 0.12, 0.045, 0.035), ash, 0.008)
        for x in (-w / 2 + 0.07, w / 2 - 0.07): box((x, y, 0.285), (0.045, 0.30, 0.035), ash, 0.006)
        box((0, y, 0.292), (w - 0.14, 0.28, 0.014), cane, 0)
        for k in range(5): box((-0.18 + 0.09 * k, y, 0.301), (0.014, 0.28, 0.006), ash, 0)
        for k in range(4): box((0, y - 0.09 + 0.06 * k, 0.302), (w - 0.14, 0.010, 0.006), rope, 0)
    for y, w in ((-0.25, 0.98), (2.02, 0.42), (-2.10, 0.36)): tube([(-w / 2, y, 0.37), (-w * 0.2, y, 0.36), (w * 0.2, y, 0.36), (w / 2, y, 0.37)], [0.026, 0.020, 0.020, 0.026], ash, 7)
    # A canvas pack, a rolled blanket, a lantern, a thermos, a spare paddle and a rope at the bow.
    pack = mat("pack", (0.62, 0.50, 0.28)); strap = mat("strap", (0.36, 0.20, 0.10)); red = mat("red", (0.76, 0.18, 0.13))
    box((0.02, 0.26, 0.21), (0.46, 0.34, 0.40), pack, 0.07); box((0.02, 0.26, 0.41), (0.47, 0.36, 0.07), pack, 0.03)
    for x in (-0.11, 0.15): box((x, 0.265, 0.30), (0.035, 0.375, 0.31), strap, 0.006)
    tube([(-0.26, 0.55, 0.15), (0.26, 0.55, 0.15)], [0.105] * 2, red, 12); [tube([(x, 0.55, 0.15), (x + 0.03, 0.55, 0.15)], [0.109] * 2, cream, 12, round_ends=False) for x in (-0.17, 0.0, 0.14)]
    tube([(-0.17, -0.55, 0.05), (-0.17, -0.55, 0.09)], [0.075] * 2, dark, 10); tube([(-0.17, -0.55, 0.10), (-0.17, -0.55, 0.22)], [0.055, 0.050], mat("glas", (0.98, 0.86, 0.48)), 10); tube([(-0.17, -0.55, 0.22), (-0.17, -0.55, 0.28)], [0.070, 0.03], dark, 10); loop((-0.17, -0.55, 0.32), 0.065, 0.006, dark, 13, "xz", seg=4)
    tube([(0.16, -0.62, 0.05), (0.16, -0.62, 0.27)], [0.05] * 2, mat("thermos", (0.14, 0.36, 0.52)), 10); tube([(0.16, -0.62, 0.27), (0.16, -0.62, 0.34)], [0.042] * 2, cream, 10)
    tube([(0.33, -1.0, 0.10), (0.36, 0.75, 0.16)], [0.017] * 2, ash, 7); box((0.365, 1.02, 0.175), (0.15, 0.52, 0.018), mat("blad", (0.88, 0.60, 0.16)), 0.008, ((1, 0, 0), 0.03))
    coil((0, 1.62, 0.07), rope, 0.11, 3)
    # Ends decked over, with a bronze-coloured handle.
    for y, z in ((2.42, 0.60), (-2.42, 0.385)): tube([(0, y - 0.07, z), (0, y + 0.07, z + 0.02)], [0.018] * 2, mat("brass", (0.80, 0.60, 0.22)), 7)

def sup():
    deck(1.62, 0.39, 0.12, 0.16, mat("sea", (0.20, 0.62, 0.62)), mat("white", (0.92, 0.92, 0.90)), 0.42, 3.0, 21); box((0, -0.22, 0.012), (0.50, 0.95, 0.014), mat("pad", (0.30, 0.34, 0.36)), 0.004)
    box((0, 1.0, 0.05), (0.26, 0.30, 0.10), mat("bag", (0.90, 0.60, 0.15)), 0.03)

def rondvaart():
    """Open tour boat with a canvas roof, the kind that leaves from the village."""
    blue = mat("blue", (0.13, 0.30, 0.46)); white = mat("white", (0.90, 0.90, 0.86)); teak = mat("teak", (0.55, 0.37, 0.21)); steel = mat("steel", (0.70, 0.72, 0.73))
    sh = shell(10.5, 1.30, 0.80, 0.22, [mat("red", (0.42, 0.13, 0.10)), blue, white, mat("inn", (0.60, 0.60, 0.56))], 0.12, 0.72, -0.25, 0.06, 0.12, 3.2, 0.82, white)
    for y in np.linspace(-2.9, 2.7, 7): w = 1.95 if y < 2.5 else 1.5; box((0, y, 0.46), (w, 0.34, 0.06), teak, 0.01); box((0, y - 0.20, 0.72), (w, 0.04, 0.34), teak, 0.01)
    for sx in (-1, 1):
        for y in (-4.1, -1.6, 0.9, 3.3): tube([(sx * 1.16, y, 0.75), (sx * 1.10, y, 2.05)], [0.022] * 2, steel, 6)
    v = [(1.28 * math.cos(a), y, 2.00 + 0.26 * math.sin(a)) for y in (-4.4, 3.6) for a in np.linspace(0, math.pi, 9)]; f = [(k, k + 1, k + 10, k + 9) for k in range(8)]; w = [(x, y, z + 0.05) for x, y, z in v]
    obj("roof", v + w, [q[::-1] for q in f] + [tuple(18 + i for i in q) for q in f] + [(k, k + 1, k + 19, k + 18) for k in range(8)] + [(9 + k, 27 + k, 28 + k, 10 + k) for k in range(8)], None, mats=[mat("canvas", (0.76, 0.70, 0.55)), blue], idx=[0] * 32, smooth=60)
    for y in (-4.1, -1.6, 0.9, 3.3): tube([(1.20 * math.cos(a), y, 1.985 + 0.25 * math.sin(a)) for a in np.linspace(0.05, math.pi - 0.05, 9)], [0.022] * 9, steel, 5, round_ends=False)
    strake(sh, 0.955, 0.030, blue); [strake(sh, 0.93, 0.014, teak)]
    for sx in (-1, 1): box((sx * 1.27, -0.4, 1.97), (0.02, 7.9, 0.16), blue, 0)
    # Lifebuoys, bunting, a counter with coffee, lamps and a bell for the guide.
    ring = mat("buoy", (0.90, 0.36, 0.08)); rope = mat("rope", (0.80, 0.70, 0.50)); dark = mat("dark", (0.12, 0.13, 0.15)); brass = mat("brass", (0.80, 0.60, 0.22)); flags = [mat("fl%d" % k, c) for k, c in enumerate([(0.80, 0.16, 0.14), (0.95, 0.94, 0.90), (0.12, 0.28, 0.56), (0.95, 0.68, 0.12)])]
    for sx in (-1, 1):
        for y in (-3.2, 2.1): loop((sx * 1.36, y, 0.60), 0.23, 0.055, ring, 17, "yz"); [box((sx * 1.36, y + 0.23 * math.cos(a), 0.60 + 0.23 * math.sin(a)), (0.13, 0.08, 0.13), white, 0.02) for a in (0.8, 2.35, 3.9, 5.5)]
        for k in range(16): y = -4.1 + k * 0.49; z = 1.86 - 0.05 * math.sin((y + 4.1) * 2.5) ** 2; obj("bunt", [(sx * 1.29, y, z), (sx * 1.29, y + 0.30, z), (sx * 1.29, y + 0.15, z - 0.26)], [(0, 1, 2), (2, 1, 0)], flags[k % 4])
        for y in (-4.6, 4.1): cleat(sx * (1.05 if y < 0 else 0.62), y, 0.86 if y < 0 else 0.98, steel)
        for y in (-1.6, 0.9): fend(sx * 1.38, y, 0.18, mat("fnd", (0.12, 0.20, 0.34)), rope, 0.82, 0.42)
    tube([(0, 4.55, 0.98), (0, 4.55, 2.35)], [0.02] * 2, teak, 6)
    for k, c in enumerate([2, 1, 0]): box((0, 4.22, 1.86 + k * 0.14), (0.012, 0.62, 0.14), flags[c], 0)
    box((0.55, -3.45, 0.50), (0.55, 0.36, 0.75), teak, 0.02); tube([(0.45, -3.45, 0.88), (0.45, -3.45, 1.12)], [0.07, 0.055], steel, 9); [tube([(x, -3.40, 0.88), (x, -3.40, 0.96)], [0.03, 0.036], white, 7) for x in (0.60, 0.69, 0.78)]
    ball((-1.02, -3.6, 1.62), (0.09, 0.09, 0.10), brass, 9, 6); tube([(-1.02, -3.6, 1.70), (-1.08, -3.6, 1.84)], [0.012] * 2, brass, 5); coil((0, 3.9, 0.90), rope, 0.18, 4); ball((0, -4.45, 2.22), 0.07, mat("lamp", (1.0, 0.92, 0.70)), 8, 6)
    box((0, -3.75, 0.55), (0.7, 0.4, 0.85), white, 0.04); tube([(0.2 * math.cos(a), -3.98, 1.02 + 0.2 * math.sin(a)) for a in np.linspace(0, 6.283, 17)], [0.018] * 17, teak, 6, round_ends=False)

def politie():
    """Patrol boat: white and grey RIB with the red and blue slanted stripes, blue light on the arch. Lettering is added in the game."""
    grey = mat("tube", (0.88, 0.89, 0.90)); dark = mat("dark", (0.10, 0.11, 0.13)); white = mat("white", (0.92, 0.92, 0.90)); steel = mat("steel", (0.70, 0.72, 0.73)); red = mat("sred", (0.80, 0.14, 0.12)); blue = mat("sblue", (0.06, 0.18, 0.52))
    shell(5.9, 0.92, 0.50, 0.22, [dark, white, white, mat("inn", (0.36, 0.38, 0.40))], 0.05, 0.45, -0.30, 0.02, 0.14, 2.6, rimmat=dark)
    side = [(-3.05, 1.02, 0.52), (-2.6, 1.05, 0.52), (0.6, 1.05, 0.54), (1.7, 0.90, 0.60), (2.5, 0.52, 0.70), (2.85, 0.0, 0.76)]
    line = [(x, y, z) for y, x, z in side] + [(-x, y, z) for y, x, z in side[-2::-1]]; tube(*soft(line, [0.23] * len(line), 3), grey, 12)
    for sx in (-1, 1):
        for k in range(7):
            y = -2.0 + k * 0.50; v = [(sx * (1.05 + 0.246 * math.cos(a)), y + d + 0.30 * math.sin(a), 0.53 + 0.246 * math.sin(a)) for a in np.linspace(-0.75, 0.95, 6) for d in (0, 0.20)]
            obj("stripe", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(5)], red if k % 2 else blue, smooth=80)
        tube([(sx * 0.80, -2.05, 0.35), (sx * 0.76, -1.95, 2.05), (sx * 0.55, -1.92, 2.28)], [0.035] * 3, steel, 8)
    tube([(-0.55, -1.92, 2.28), (0.55, -1.92, 2.28)], [0.035] * 2, steel, 8); box((0, -1.92, 2.34), (0.95, 0.24, 0.06), dark, 0.02)
    box((0, 0.30, 0.62), (0.80, 0.62, 1.00), white, 0.06); box((0, 0.18, 1.15), (0.74, 0.40, 0.10), dark, 0.03, ("X", 0.45)); box((0, 0.56, 1.38), (0.82, 0.03, 0.50), mat("screen", (0.25, 0.36, 0.42)), 0.01, ("X", 0.35))
    group("wheel", (0, -0.08, 1.14), lambda: tube([(0.18 * math.cos(a), -0.08 + 0.07 * math.sin(a), 1.14 + 0.165 * math.sin(a)) for a in np.linspace(0, 6.2832, 17)], [0.018] * 17, dark, 6, round_ends=False))
    box((0, -1.05, 0.52), (0.42, 1.25, 0.62), dark, 0.06); box((0, -1.05, 0.88), (0.36, 1.20, 0.12), mat("saddle", (0.22, 0.24, 0.27)), 0.05)
    outboard(-2.98, 0.72, 1.25, (0.06, 0.18, 0.52), (0.10, 0.11, 0.13), 0)
    # Seams and grab lines on the tubes, handrails, radar, spotlights, loudspeaker, aerials, radio, extinguisher, lifebuoy, bow locker.
    black = mat("rubber", (0.06, 0.06, 0.07)); lamp = mat("lamp", (1.0, 0.96, 0.80)); orange = mat("orange", (0.95, 0.42, 0.06)); yellow = mat("neon", (0.80, 0.92, 0.12)); gauge = mat("gauge", (0.30, 0.75, 0.60))
    for sx in (-1, 1):
        P = soft(line, [0.23] * len(line), 3)[0]; P = P[:len(P) // 2 + 1]; rub = []
        for k, q in enumerate(P): d = P[min(k + 1, len(P) - 1)] - P[max(k - 1, 0)]; d = Vector((d.y, -d.x, 0)).normalized(); rub.append((sx * (q.x + d.x * 0.235), q.y + d.y * 0.235, q.z))
        tube(rub, [0.026] * len(rub), dark, 5)
        for a, b in ((-1.9, -1.1), (-0.9, -0.1), (0.1, 0.9)): tube([(sx * 1.02, a, 0.75), (sx * 1.06, (a + b) / 2, 0.80), (sx * 1.02, b, 0.75)], [0.014] * 3, black, 5); [box((sx * 1.02, y, 0.755), (0.09, 0.07, 0.03), black, 0.008) for y in (a, b)]
        tube([(sx * 0.42, 0.05, 1.12), (sx * 0.45, 0.42, 1.42), (sx * 0.45, 0.62, 1.66)], [0.018] * 3, steel, 6); tube([(sx * 0.34, -1.92, 2.38), (sx * 0.34, -1.76, 2.38)], [0.085, 0.10], dark, 10); tube([(sx * 0.34, -1.76, 2.38), (sx * 0.34, -1.75, 2.38)], [0.09] * 2, lamp, 10)
        for y in (-0.55, -1.15, -1.62): tube([(sx * 0.20, y, 0.92), (sx * 0.20, y, 1.05), (sx * 0.06, y, 1.05)], [0.013] * 3, steel, 5)
        box((sx * 0.415, 0.30, 0.72), (0.012, 0.46, 0.13), yellow, 0); cleat(sx * 0.55, 1.75, 0.92, steel)
    tube([(0, -1.92, 2.37), (0, -1.92, 2.50)], [0.05] * 2, steel, 8); tube([(0, -1.92, 2.50), (0, -1.92, 2.53), (0, -1.92, 2.62), (0, -1.92, 2.66)], [0.10, 0.24, 0.24, 0.10], white, 16)
    for x, h_ in ((-0.52, 1.25), (0.52, 0.85)): tube([(x, -1.95, 2.30), (x * 1.06, -2.10, 2.30 + h_)], [0.014, 0.005], black, 5)
    tube([(0.66, -1.90, 2.12), (0.66, -1.72, 2.12)], [0.03, 0.10], steel, 10); box((-0.17, 0.165, 1.205), (0.26, 0.20, 0.02), gauge, 0.006, ("X", 0.45)); box((0.17, 0.165, 1.205), (0.22, 0.18, 0.02), black, 0.006, ("X", 0.45)); box((0.33, -0.02, 0.95), (0.08, 0.05, 0.16), black, 0.01); tube([(0.33, -0.03, 0.88), (0.30, -0.06, 0.72), (0.34, 0.0, 0.62)], [0.008] * 3, black, 4)
    tube([(-0.46, -0.02, 0.30), (-0.46, -0.02, 0.62)], [0.065, 0.065], mat("fire", (0.80, 0.08, 0.06)), 9); loop((0, -1.70, 1.25), 0.24, 0.05, orange, 17); [box((0.24 * math.cos(a), -1.70, 1.25 + 0.24 * math.sin(a)), (0.10, 0.12, 0.10), white, 0.02) for a in (0.8, 2.35, 3.9, 5.5)]
    box((0, 1.35, 0.40), (0.85, 0.75, 0.34), white, 0.05); box((0, 1.35, 0.60), (0.80, 0.70, 0.06), mat("saddle", (0.22, 0.24, 0.27)), 0.03); coil((0, 2.15, 0.62), mat("rope", (0.80, 0.70, 0.50)), 0.15, 4)

def politieski():
    """Jet ski of the water police."""
    white = mat("white", (0.92, 0.92, 0.90)); dark = mat("dark", (0.10, 0.11, 0.13)); grey = mat("tube", (0.80, 0.82, 0.84)); red = mat("sred", (0.80, 0.14, 0.12)); blue = mat("sblue", (0.06, 0.18, 0.52)); black = mat("rubber", (0.06, 0.06, 0.07))
    sh = shell(3.0, 0.52, 0.42, 0.10, [dark, white, white, dark], 0.05, 0.5, -0.14, 0.02, 0.10, 2.4, rimmat=black)
    tube(*soft([(0, -1.25, 0.46), (0, -0.5, 0.60), (0, 0.25, 0.66), (0, 0.9, 0.60), (0, 1.40, 0.44)], [0.24, 0.27, 0.31, 0.33, 0.12], 2), white, 14, (1.12, 0.72))
    tube(*soft([(0, -1.15, 0.74), (0, -0.62, 0.80), (0, -0.40, 0.78), (0, 0.10, 0.80)], [0.14, 0.18, 0.16, 0.13], 2), dark, 12, (1.05, 0.62)); box((0, 0.62, 0.92), (0.40, 0.46, 0.18), dark, 0.07, ("X", -0.35))
    obj("screen", [(-0.24, 0.62, 1.00), (0.24, 0.62, 1.00), (0.17, 0.44, 1.24), (-0.17, 0.44, 1.24)], [(0, 1, 2, 3)], mat("screen", (0.25, 0.36, 0.42)))
    group("wheel", (0, 0.42, 0.98), lambda: (tube([(-0.38, 0.34, 1.04), (-0.12, 0.42, 1.02), (0.12, 0.42, 1.02), (0.38, 0.34, 1.04)], [0.026] * 4, black, 8), box((0, 0.42, 1.02), (0.16, 0.10, 0.08), dark, 0.02)))
    for sx in (-1, 1):
        box((sx * 0.37, -0.35, 0.26), (0.20, 1.5, 0.04), black, 0.01)
        for k in range(6):
            decal(sh, sx, (0.60, 0.12 + k * 0.10, 0.17 + k * 0.10), (0.96, 0.17 + k * 0.10, 0.22 + k * 0.10), red if k % 2 else blue)
    lamp = mat("lamp", (1.0, 0.96, 0.80)); yellow = mat("neon", (0.80, 0.92, 0.12)); rope = mat("rope", (0.80, 0.70, 0.50))
    for sx in (-1, 1):
        ball((sx * 0.20, 1.24, 0.56), (0.085, 0.12, 0.055), lamp, 9, 6); box((sx * 0.30, 0.10, 0.56), (0.02, 0.62, 0.08), yellow, 0.004); tube([(sx * 0.36, 0.38, 1.05), (sx * 0.47, 0.44, 1.18)], [0.012] * 2, black, 5); box((sx * 0.50, 0.45, 1.21), (0.15, 0.03, 0.09), dark, 0.01); tube([(sx * 0.18, -1.30, 0.42), (sx * 0.18, -1.52, 0.46)], [0.02] * 2, grey, 6)
    for y in (-0.95, -0.55, -0.15): box((0, y, 0.885 - 0.08 * abs(y + 0.4)), (0.26, 0.02, 0.012), grey, 0.004)
    tube([(0.14, -1.18, 0.62), (0.15, -1.22, 1.75)], [0.01, 0.004], black, 4); box((0, -1.02, 0.90), (0.26, 0.16, 0.14), mat("orange", (0.95, 0.42, 0.06)), 0.03)
    tube([(0, -1.22, 0.6), (0, -1.25, 1.35)], [0.022] * 2, grey, 7); box((0, -1.25, 1.36), (0.30, 0.14, 0.05), dark, 0.01); tube([(0, -1.48, 0.12), (0, -1.62, 0.12)], [0.09, 0.075], dark, 10)

def heli():
    """Police helicopter: glass nose, tail boom, skids, a searchlight; the two rotors turn in the game."""
    white = mat("white", (0.92, 0.92, 0.90)); blue = mat("sblue", (0.06, 0.18, 0.52)); red = mat("sred", (0.80, 0.14, 0.12)); dark = mat("dark", (0.10, 0.11, 0.13)); glass = mat("glass", (0.12, 0.20, 0.25)); steel = mat("steel", (0.55, 0.57, 0.58)); lamp = mat("lamp", (1.0, 0.96, 0.80))
    tube([(0, 2.35, -0.25), (0, 1.9, -0.05), (0, 0.9, 0.12), (0, -0.4, 0.18), (0, -1.5, 0.38), (0, -2.1, 0.52)], [0.42, 0.82, 1.05, 1.02, 0.62, 0.34], white, 18, (0.92, 1.0))
    ball((0, 1.62, 0.12), (0.90, 1.02, 0.84), glass, 18, 10); box((0, 1.1, -0.55), (1.72, 1.7, 0.5), white, 0.18)
    tube([(0, -1.9, 0.50), (0, -3.6, 0.72), (0, -5.3, 0.92)], [0.34, 0.22, 0.13], white, 12); obj("fin", [(0.03, -4.9, 0.9), (0.03, -5.6, 0.95), (0.03, -5.95, 2.05), (0.03, -5.55, 2.05), (-0.03, -4.9, 0.9), (-0.03, -5.6, 0.95), (-0.03, -5.95, 2.05), (-0.03, -5.55, 2.05)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (3, 2, 6, 7)], blue); box((0, -4.6, 0.86), (1.7, 0.42, 0.05), blue, 0.01)
    for sx in (-1, 1):
        for k in range(8):
            y = -1.2 + k * 0.30; obj("stripe", [(sx * 0.99, y, -0.25), (sx * 0.99, y + 0.16, -0.25), (sx * 0.985, y + 0.36, 0.12), (sx * 0.985, y + 0.20, 0.12)], [(0, 1, 2, 3)], red if k % 2 else blue)
        tube([(sx * 1.05, 2.0, -1.38), (sx * 1.05, 1.6, -1.52), (sx * 1.05, -1.3, -1.52)], [0.05] * 3, dark, 8)
        for y in (1.0, -0.7): tube([(sx * 0.55, y, -0.72), (sx * 1.05, y, -1.50)], [0.04] * 2, dark, 7)
        box((sx * 0.93, 0.25, 0.35), (0.10, 0.85, 0.55), glass, 0.04)
    # Doors with seams and handles, exhaust, camera ball, winch, aerials, steps, blue light and the pilot behind the glass.
    black = mat("rubber", (0.06, 0.06, 0.07)); beacon = mat("beacon", (0.10, 0.30, 1.0)); suit = mat("suit", (0.10, 0.14, 0.26)); skin = mat("skin", (0.80, 0.58, 0.44))
    for sx in (-1, 1):
        tube([(sx * 0.98, -0.25, -0.35), (sx * 1.02, -0.25, 0.30), (sx * 0.80, -0.25, 0.78), (sx * 0.80, 0.72, 0.78), (sx * 1.02, 0.72, 0.30), (sx * 0.98, 0.72, -0.35)], [0.012] * 6, steel, 4); box((sx * 1.045, -0.10, 0.05), (0.03, 0.14, 0.035), black, 0.005)
        tube([(sx * 0.30, -1.05, 1.18), (sx * 0.42, -1.45, 1.24)], [0.12, 0.13], steel, 10); tube([(sx * 0.42, -1.44, 1.24), (sx * 0.42, -1.46, 1.24)], [0.10] * 2, black, 10); tube([(sx * 1.05, 0.2, -1.36), (sx * 1.05, 0.8, -1.36)], [0.06] * 2, black, 6)
        box((sx * 0.30, 0.55, 1.18), (0.10, 0.35, 0.22), black, 0.03); box((sx * 0.84, -4.6, 1.02), (0.05, 0.40, 0.36), blue, 0.01)
    tube([(1.0, 0.25, 0.92), (1.42, 0.25, 0.98)], [0.05, 0.06], dark, 8); tube([(1.40, 0.25, 0.95), (1.40, 0.25, 0.70)], [0.01] * 2, steel, 4); ball((0, -1.1, -0.72), 0.17, dark, 10, 7); ball((0, -2.6, 0.92), 0.09, beacon, 9, 6); ball((0, 0.3, -0.86), 0.08, beacon, 9, 6)
    for y, z in ((-2.3, 0.85), (-3.0, 0.86)): tube([(0, y, z), (0, y - 0.12, z + 0.45)], [0.012, 0.006], black, 4)
    box((0, -0.35, 1.18), (0.80, 1.7, 0.42), white, 0.16); tube([(0, -0.1, 1.2), (0, -0.1, 1.72)], [0.09, 0.07], steel, 10)
    ball((0, 1.55, -0.90), 0.20, dark, 12, 8); ball((0, 1.68, -0.96), 0.15, lamp, 12, 8)
    def rotor():
        ball((0, -0.1, 1.76), (0.20, 0.20, 0.10), dark, 10, 6)
        for a in (0, math.pi / 2, math.pi, -math.pi / 2): c, d = math.cos(a), math.sin(a); obj("blade", [(c * r + d * w, -0.1 + d * r - c * w, 1.77 - 0.004 * r * r) for r, w in ((0.15, -0.09), (4.7, -0.11), (4.7, 0.11), (0.15, 0.09))], [(0, 1, 2, 3)], dark)
    group("rotor", (0, -0.1, 1.76), rotor)
    group("tail", (0.16, -5.62, 1.45), lambda: [obj("blade", [(0.16, -5.62 + math.cos(a) * r - math.sin(a) * w, 1.45 + math.sin(a) * r + math.cos(a) * w) for r, w in ((0.05, -0.05), (0.75, -0.07), (0.75, 0.07), (0.05, 0.05))], [(0, 1, 2, 3)], dark) for a in (0, 2.094, 4.189)])

def visser():
    """Working boat of an eel fisherman: tarred steel, fyke nets and fish boxes."""
    tar = mat("tar", (0.21, 0.23, 0.22)); gr = mat("gr", (0.20, 0.40, 0.30)); sh = shell(5.4, 0.86, 0.56, 0.22, [tar, gr, tar, mat("inn", (0.47, 0.49, 0.44))], 0.1, 0.65, -0.14, 0.03, rimmat=mat("rust", (0.52, 0.34, 0.21))); strake(sh, 0.90, 0.024, MATS["rust"])
    for k in range(7): box((0, -2.0 + k * 0.42, 0.075), (1.30, 0.36, 0.02), mat("grate", (0.40, 0.36, 0.30)), 0)
    box((0, -1.55, 0.36), (1.45, 0.36, 0.05), mat("teak", (0.50, 0.36, 0.22)), 0.01); outboard(-2.68, 0.60, 0.95, (0.60, 0.16, 0.12), (0.30, 0.32, 0.34), 0.66)
    for x, y, c in ((-0.29, 0.75, (0.15, 0.38, 0.62)), (0.29, 0.75, (0.80, 0.52, 0.12)), (-0.32, 0.20, (0.80, 0.52, 0.12))): m = mat("box%.2f" % c[0], c); box((x, y, 0.22), (0.50, 0.44, 0.26), m, 0.01); box((x, y, 0.355), (0.46, 0.36, 0.01), tar, 0)
    net = mat("net", (0.30, 0.26, 0.18))
    for k in range(4): a = 1.35 + k * 0.17; r = 0.36 - k * 0.045; tube([(0.05 + r * math.cos(t), a, 0.38 + r * math.sin(t)) for t in np.linspace(0, 6.283, 15)], [0.026] * 15, net, 5, round_ends=False)
    ball((0.05, 1.6, 0.30), (0.33, 0.45, 0.18), net, 10, 6)
    for x in (-0.55, 0.55): tube([(x, -0.6, 0.45), (x * 1.05, 2.2, 0.75)], [0.03, 0.026], mat("pole", (0.42, 0.33, 0.23)), 6)
    # Winch on a post, floats, a tub of eels, oilskins, a lantern and old tyres.
    steel = mat("steel", (0.56, 0.57, 0.56)); cork = mat("cork", (0.86, 0.42, 0.10)); rope = mat("rope", (0.72, 0.60, 0.40)); tyre = mat("tyre", (0.07, 0.07, 0.075)); oil = mat("oil", (0.92, 0.70, 0.10)); eel = mat("eel", (0.10, 0.13, 0.09)); lamp = mat("lamp", (1.0, 0.86, 0.50))
    tube([(0.62, 0.95, 0.10), (0.62, 0.95, 1.55), (0.72, 0.95, 1.72), (1.15, 0.95, 1.72)], [0.045, 0.045, 0.04, 0.035], steel, 8); tube([(1.12, 0.95, 1.72), (1.12, 0.95, 1.05)], [0.008] * 2, rope, 4); tube([(0.52, 0.95, 0.72), (0.72, 0.95, 0.72)], [0.09, 0.09], tar, 10); tube([(0.50, 0.95, 0.72), (0.46, 0.95, 0.72), (0.46, 0.95, 0.90)], [0.014] * 3, steel, 5)
    for k in range(7): a = k * 0.9; ball((-0.30 + 0.15 * math.cos(a), 1.62 + 0.24 * math.sin(a), 0.46 + 0.02 * (k % 2)), 0.062, cork, 8, 5)
    tube([(0.28, -0.30, 0.08), (0.28, -0.30, 0.42)], [0.24, 0.28], mat("tub", (0.24, 0.42, 0.56)), 14, round_ends=False); box((0.28, -0.30, 0.36), (0.34, 0.34, 0.01), tar, 0)
    for k in range(5): a = k * 1.3; tube([(0.28 + 0.16 * math.cos(a + t * 0.8), -0.30 + 0.16 * math.sin(a + t * 0.8), 0.39 + 0.025 * math.sin(t * 2 + k)) for t in (0, 1, 2, 3)], [0.012, 0.026, 0.024, 0.008], eel, 6)
    box((-0.42, -1.55, 0.42), (0.42, 0.30, 0.07), oil, 0.03); tube([(-0.60, -2.25, 0.62), (-0.60, -2.25, 1.35)], [0.016] * 2, steel, 6); box((-0.60, -2.25, 1.42), (0.11, 0.11, 0.15), lamp, 0.02); box((-0.60, -2.25, 1.51), (0.15, 0.15, 0.03), tar, 0.01)
    for sx in (-1, 1):
        for y in (-1.2, 0.5): loop((sx * 0.95, y, 0.28), 0.16, 0.055, tyre, 15, "yz"); tube([(sx * 0.95, y, 0.46), (sx * 0.86, y, 0.60)], [0.01] * 2, rope, 4)
        cleat(sx * 0.72, -2.2, 0.60, steel)
    coil((0, 2.1, 0.62), rope, 0.15, 4)

def vlot():
    """Raft on barrels where friends hang out: crate wood, an old sofa, a parasol and a barbecue."""
    w1 = mat("wood1", (0.55, 0.40, 0.25)); w2 = mat("wood2", (0.46, 0.33, 0.20)); drum = mat("drum", (0.13, 0.34, 0.58)); w = mat("white", (0.90, 0.88, 0.82)); red = mat("red", (0.80, 0.18, 0.12)); green = mat("sofa", (0.36, 0.42, 0.22))
    for x in (-1.9, -0.65, 0.65, 1.9): tube([(x, -1.7, -0.02), (x, 1.7, -0.02)], [0.27] * 2, drum, 12)
    for k in range(15): box((-2.4 + k * 0.343, 0, 0.32), (0.325, 4.0, 0.05), w1 if k % 3 else w2, 0.008)
    for y in (-1.7, 0, 1.7): box((0, y, 0.265), (5.0, 0.12, 0.08), w2, 0)
    box((-0.2, -1.35, 0.55), (1.8, 0.75, 0.36), green, 0.07); box((-0.2, -1.70, 0.92), (1.8, 0.22, 0.55), green, 0.08)
    for x in (-1.12, 0.72): box((x, -1.38, 0.72), (0.22, 0.75, 0.45), green, 0.07)
    tube([(1.55, 0.9, 0.34), (1.55, 0.9, 2.75)], [0.03] * 2, w, 7); n = 16
    v = [(1.55, 0.9, 2.85)] + [(1.55 + 1.35 * math.cos(a), 0.9 + 1.35 * math.sin(a), 2.42) for a in np.linspace(0, 2 * math.pi, n, False)]; obj("parasol", v, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)], None, mats=[red, w], idx=[(k // 2) % 2 for k in range(n)], smooth=20)
    dark = mat("dark", (0.10, 0.10, 0.11)); ball((-1.75, 1.05, 0.95), (0.30, 0.30, 0.20), dark, 14, 8)
    for a in (0.4, 2.5, 4.6): tube([(-1.75 + 0.12 * math.cos(a), 1.05 + 0.12 * math.sin(a), 0.85), (-1.75 + 0.30 * math.cos(a), 1.05 + 0.30 * math.sin(a), 0.35)], [0.018] * 2, dark, 5)
    box((0.95, -0.55, 0.50), (0.45, 0.32, 0.32), mat("cool", (0.16, 0.40, 0.66)), 0.03); box((0.95, -0.55, 0.68), (0.47, 0.34, 0.06), w, 0.02)
    # What five friends bring: speaker, crates as a table, bottles, a rubber ring, lights on a wire, a duck and a sign.
    crate = mat("crate", (0.92, 0.66, 0.10)); gl = mat("glassg", (0.12, 0.34, 0.16)); duck = mat("duck", (0.98, 0.80, 0.12)); pink = mat("pink", (0.95, 0.45, 0.62)); warm = mat("lamp", (1.0, 0.86, 0.50)); steel = mat("steel", (0.70, 0.72, 0.73))
    box((-0.15, -0.30, 0.47), (0.46, 0.34, 0.26), crate, 0.02); box((-0.15, -0.30, 0.61), (0.80, 0.50, 0.03), w1, 0.006); [bottle(x, y, 0.625, gl, w) for x, y in ((-0.38, -0.20), (-0.05, -0.38), (0.10, -0.22), (0.16, -0.36))]; box((-0.24, -0.38, 0.65), (0.24, 0.18, 0.05), red, 0.01)
    box((-1.75, -1.35, 0.60), (0.36, 0.30, 0.52), dark, 0.03); [tube([(-1.75, -1.19, z), (-1.75, -1.175, z)], [r] * 2, steel, 12) for z, r in ((0.48, 0.12), (0.72, 0.07))]
    loop((1.65, -1.45, 0.42), 0.36, 0.13, pink, 19, "xy", seg=9); ball((0.30, 1.25, 0.46), (0.17, 0.23, 0.13), duck, 11, 7); ball((0.30, 1.40, 0.66), 0.10, duck, 10, 7); tube([(0.30, 1.48, 0.65), (0.30, 1.56, 0.64)], [0.035, 0.012], mat("bill", (0.92, 0.40, 0.05)), 6)
    for x, y in ((-2.35, 1.85), (-2.35, -1.85), (2.35, -1.85), (2.35, 1.85)): tube([(x, y, 0.30), (x, y, 2.05)], [0.03, 0.025], w2, 6)
    for a, b in (((-2.35, 1.85), (-2.35, -1.85)), ((-2.35, -1.85), (2.35, -1.85)), ((2.35, -1.85), (2.35, 1.85))):
        P = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 2.02 - 1.1 * t * (1 - t)) for t in np.linspace(0, 1, 9)]; tube(P, [0.008] * 9, dark, 4); [ball((x, y, z - 0.06), 0.045, warm, 6, 4) for x, y, z in P[1:-1]]
    tyre = mat("tyre", (0.07, 0.07, 0.075))
    for x, y in ((-1.4, 2.08), (0.2, 2.08), (1.8, 2.08), (-1.0, -2.08), (1.0, -2.08)): tube([(x + 0.22 * math.cos(a), y, 0.18 + 0.22 * math.sin(a)) for a in np.linspace(0, 6.283, 17)], [0.075] * 17, tyre, 7, round_ends=False)

def sail(c, a, r0, r1, w, wood, cloth, y=0.0):
    """One arm of a windmill in the x-z plane, with a lattice on one side."""
    u = Vector((math.cos(a), 0, math.sin(a))); v = Vector((-math.sin(a), 0, math.cos(a))); C = Vector(c); tube([C, C + u * r1], [0.07 * r1 / 3, 0.035 * r1 / 3], wood, 5)
    n = max(5, int((r1 - r0) / 0.42)); P = lambda r, s: C + u * r + v * s
    for k in range(n + 1): r = r0 + (r1 - r0) * k / n; tube([P(r, 0), P(r, w)], [0.012 * r1 / 3] * 2, wood, 4)
    for s in (w * 0.5, w): tube([P(r0, s), P(r1, s)], [0.012 * r1 / 3] * 2, wood, 4)
    q = [P(r0, 0.02), P(r1 * 0.97, 0.02), P(r1 * 0.97, w * 0.96), P(r0, w * 0.96)]; obj("sail", [tuple(p + Vector((0, y, 0))) for p in q], [(0, 1, 2, 3), (3, 2, 1, 0)], cloth)

def tjasker():
    """The little slanted mill of the Weerribben: sails on one end of a barrel with a screw, that lifts water out of the reed bed."""
    wood = mat("wood", (0.40, 0.31, 0.22)); pale = mat("pale", (0.62, 0.52, 0.38)); cloth = mat("cloth", (0.80, 0.74, 0.62)); dark = mat("dark", (0.16, 0.13, 0.10)); tilt = 0.52
    tube([(0, 0, -0.8), (0, 0, 2.55)], [0.13, 0.11], dark, 8)                    # the pole it turns around
    for a in (0.5, 2.6, 4.7): tube([(1.0 * math.cos(a), 1.0 * math.sin(a), -0.1), (0, 0, 1.4)], [0.07, 0.06], wood, 6)
    A = Vector((0, 1.55, 3.35)); B = Vector((0, -2.35, 0.35)); d = (A - B).normalized(); tube([B, B + d * 3.2], [0.30, 0.30], pale, 12); [tube([B + d * t, B + d * (t + 0.07)], [0.32, 0.32], dark, 12) for t in (0.1, 1.1, 2.1, 3.0)]
    tube([B + d * 3.1, A + d * 0.25], [0.10, 0.09], wood, 8)
    for sx in (-1, 1): tube([(sx * 0.38, -2.5, 0.05), (sx * 0.38, 1.05, 2.72)], [0.055, 0.05], wood, 6); tube([(sx * 0.38, 1.05, 2.72), (sx * 0.05, 1.05, 3.0)], [0.05, 0.05], wood, 6); tube([(sx * 0.38, -0.05, 1.86), (0, 0, 1.95)], [0.05] * 2, wood, 6)
    box((0, -2.6, 0.18), (1.3, 0.9, 0.36), wood, 0.02); box((0, -3.6, 0.10), (0.7, 1.6, 0.22), wood, 0.02)
    def make():
        n = len(PARTS); [sail((0, 0, 0), a, 0.55, 2.55, 0.52, wood, cloth) for a in (0.3, 0.3 + math.pi / 2, 0.3 + math.pi, 0.3 - math.pi / 2)]; ball((0, 0, 0), 0.16, dark, 9, 6)
        R = Vector((0, 1, 0)).rotation_difference(d).to_matrix()
        for o in PARTS[n:]:
            for v in o.data.vertices: v.co = R @ v.co + A + d * 0.2
    group("sails", tuple(A + d * 0.2), make)

def molen():
    """Spinnenkop: small hollow post mill on a thatched skirt, for draining the polder."""
    tar = mat("tar", (0.13, 0.12, 0.11)); tar2 = mat("tar2", (0.19, 0.17, 0.15)); wood = mat("wood", (0.42, 0.33, 0.23)); reed = mat("reed", (0.46, 0.37, 0.23)); reed2 = mat("reed2", (0.39, 0.31, 0.19)); white = mat("white", (0.90, 0.89, 0.84)); green = mat("green", (0.13, 0.32, 0.20)); cloth = mat("cloth", (0.86, 0.80, 0.68)); red = mat("red", (0.62, 0.14, 0.10)); brick = mat("brick", (0.46, 0.27, 0.20)); brick2 = mat("brick2", (0.56, 0.36, 0.27)); steel = mat("steel", (0.40, 0.42, 0.43)); glass = mat("glass", (0.34, 0.44, 0.48))
    def frustum(z0, r0, z1, r1, m, n=4, turn=math.pi / 4):
        v = [(r * math.cos(turn + k * 2 * math.pi / n), r * math.sin(turn + k * 2 * math.pi / n), z) for z, r in ((z0, r0), (z1, r1)) for k in range(n)]; obj("fr", v, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)] + [tuple(range(n, 2 * n))], m, smooth=10)
    q = math.sqrt(0.5); frustum(-0.4, 3.35, 0.6, 3.25, brick)
    for k in range(4): frustum(-0.05 + 0.18 * k, 3.33 - 0.018 * k, 0.0 + 0.18 * k, 3.33 - 0.018 * k, brick2)
    # The skirt: layers of thatch, each hanging a little over the one below.
    for k in range(6): z = 0.55 + 0.58 * k; w = 3.42 - 0.335 * k; frustum(z, w + 0.06, z + 0.62, w - 0.36, reed if k % 2 else reed2)
    frustum(4.0, 1.55, 4.25, 1.55, white); frustum(4.25, 1.9, 7.0, 1.72, tar)
    for k in range(9):                                                       # weatherboards, every board a shadow line
        z = 4.32 + 0.295 * k; w = 1.9 - 0.18 * (z - 4.25) / 2.75; frustum(z, w + 0.045, z + 0.05, w + 0.03, tar2)
    obj("roof", [(-1.5, -1.75, 6.9), (1.5, -1.75, 6.9), (1.5, 1.75, 6.9), (-1.5, 1.75, 6.9), (0, -1.75, 8.4), (0, 1.85, 8.4)], [(0, 3, 5, 4), (2, 1, 4, 5), (1, 0, 4), (3, 2, 5)], reed)
    for sx in (-1, 1):
        for k in range(1, 4): f = k / 4; tube([(sx * 1.53 * (1 - f), -1.78, 6.92 + 1.5 * f), (sx * 1.53 * (1 - f), 1.80, 6.92 + 1.5 * f)], [0.035] * 2, reed2, 5)
    tube([(0, -1.82, 8.44), (0, 1.90, 8.44)], [0.13, 0.13], reed2, 7); tube([(0, 1.86, 8.4), (0, 1.90, 8.95)], [0.05, 0.02], white, 6); ball((0, 1.90, 9.0), 0.09, mat("gold", (0.90, 0.68, 0.16)), 8, 5)
    for sx in (-1, 1): tube([(sx * 1.55, 1.82, 6.85), (0, 1.90, 8.45)], [0.06, 0.06], white, 5); tube([(sx * 1.35, 1.32, 4.25), (sx * 1.22, 1.22, 7.0)], [0.05] * 2, white, 5); tube([(sx * 1.35, -1.32, 4.25), (sx * 1.22, -1.22, 7.0)], [0.05] * 2, white, 5)
    # Tail with its ladder and the winch that turns the mill to the wind.
    tube([(0, -1.3, 6.2), (0, -3.6, 3.2), (0, -5.3, 0.55)], [0.12, 0.11, 0.10], green, 7)
    for sx in (-1, 1): tube([(sx * 0.42, -1.4, 4.4), (sx * 0.42, -4.55, 0.35)], [0.055, 0.055], green, 6); tube([(sx * 0.95, -1.4, 6.6), (sx * 0.06, -4.9, 1.1)], [0.055, 0.05], green, 6); tube([(sx * 0.42, -1.4, 5.25), (sx * 0.42, -4.55, 1.2)], [0.028] * 2, white, 5)
    for k in range(13): f = (k + 0.5) / 13; box((0, -1.4 - 3.15 * f, 4.4 - 4.05 * f), (0.84, 0.20, 0.045), wood, 0.004)
    tube([(-0.35, -5.25, 0.62), (0.35, -5.25, 0.62)], [0.08] * 2, wood, 8); loop((0.42, -5.25, 0.62), 0.46, 0.035, green, 17, "yz"); [tube([(0.42, -5.25, 0.62), (0.42, -5.25 + 0.46 * math.cos(a), 0.62 + 0.46 * math.sin(a))], [0.022] * 2, green, 5) for a in np.linspace(0, 5.236, 6)]
    for a in range(9): b = a * 2 * math.pi / 9; x, y = 5.4 * math.sin(b), -5.4 * math.cos(b); tube([(x, y, -0.3), (x, y, 0.42)], [0.09, 0.08], wood, 7)
    box((0, -1.36, 5.4), (0.78, 0.06, 1.62), white, 0.01); box((0, -1.39, 5.4), (0.66, 0.05, 1.50), green, 0.01); box((0.22, -1.43, 5.35), (0.05, 0.03, 0.14), steel, 0.004)
    for sx in (-1, 1):                                                      # little windows with shutters, on three sides
        o = 1.27 * sx; box((o, 0, 5.75), (0.06, 0.62, 0.62), white, 0.01); box((o + 0.02 * sx, 0, 5.75), (0.05, 0.48, 0.48), glass, 0); box((o + 0.045 * sx, 0, 5.75), (0.02, 0.04, 0.48), white, 0); box((o + 0.045 * sx, 0, 5.75), (0.02, 0.48, 0.04), white, 0)
        for sy in (-1, 1): box((o + 0.02 * sx, sy * 0.48, 5.75), (0.05, 0.30, 0.62), green, 0.008)
    box((0, 1.36, 5.55), (0.5, 0.05, 0.5), white, 0.01); box((0, 1.39, 5.55), (0.38, 0.03, 0.38), glass, 0); box((0, 1.40, 7.30), (1.15, 0.06, 0.40), red, 0.01); box((0, 1.44, 7.30), (0.95, 0.03, 0.05), white, 0)
    # Door in the skirt under its own little roof, a millstone and a bench.
    box((0, 2.36, 1.05), (1.14, 0.30, 2.1), white, 0.02); box((0, 2.52, 1.0), (0.92, 0.06, 1.95), green, 0.02); box((0, 2.56, 1.0), (0.05, 0.02, 1.9), tar, 0); box((0, 2.46, 2.25), (1.5, 0.62, 0.14), reed2, 0.05, ("X", -0.35)); box((0, 2.95, 0.06), (1.3, 0.8, 0.14), brick2, 0.02)
    tube([(1.55, 2.62, 0.55), (1.60, 2.76, 0.52)], [0.52, 0.52], mat("stone", (0.62, 0.60, 0.56)), 18, round_ends=False); tube([(1.60, 2.77, 0.52), (1.605, 2.79, 0.518)], [0.10] * 2, tar, 9)
    box((-1.65, 2.80, 0.46), (1.15, 0.32, 0.05), wood, 0.01); [box((-1.65 + o * 0.45, 2.80, 0.22), (0.06, 0.28, 0.46), wood, 0.006) for o in (-1, 1)]
    # Water wheel in its housing beside the skirt.
    box((-3.15, 0, 0.75), (0.62, 2.7, 1.5), tar2, 0.03); box((-3.15, 0, 1.56), (0.80, 2.9, 0.10), wood, 0.02); [box((-3.48, -1.0 + k * 0.5, 0.75), (0.03, 0.05, 1.4), tar, 0) for k in range(5)]
    tube([(0, 1.1, 7.55), (0, 2.35, 7.62)], [0.17, 0.15], wood, 8); box((0, 1.95, 7.60), (0.34, 0.08, 0.34), steel, 0.02)
    group("sails", (0, 2.30, 7.62), lambda: ([sail((0, 2.30, 7.62), a, 1.0, 5.6, 0.95, wood, cloth) for a in (0.4, 0.4 + math.pi / 2, 0.4 + math.pi, 0.4 - math.pi / 2)], ball((0, 2.36, 7.62), 0.24, red, 9, 6)))

def toren():
    """Lookout tower for bird watchers."""
    wood = mat("wood", (0.44, 0.35, 0.25)); dark = mat("dark", (0.30, 0.23, 0.16)); reed = mat("reed", (0.48, 0.39, 0.24)); sign = mat("sign", (0.16, 0.36, 0.24)); white = mat("white", (0.9, 0.89, 0.84)); H = 5.2
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx * 1.75, sy * 1.75, -0.4), (sx * 1.35, sy * 1.35, H + 2.3)], [0.12, 0.09], dark, 7)
        for a, b in ((0.3, 2.6), (2.6, 4.9)): tube([(sx * 1.7, -1.7, a), (sx * 1.5, 1.5, b)], [0.05] * 2, wood, 5); tube([(sx * 1.7, 1.7, a), (sx * 1.5, -1.5, b)], [0.05] * 2, wood, 5)
        for z in (0.45, 0.80, 1.1): box((sx * 1.5, 0, H + z), (0.05, 3.1, 0.12), wood, 0)
    for z in (0.45, 0.80, 1.1): box((0, 1.5, H + z), (3.1, 0.05, 0.12), wood, 0)
    for k in range(12): box((-1.52 + k * 0.276, 0, H), (0.26, 3.2, 0.06), wood, 0.005)
    for k in range(15): z = 0.32 * k + 0.2; box((-0.9, -3.9 + k * 0.17, z), (0.9, 0.24, 0.045), wood, 0.004)
    for x in (-1.35, -0.45): tube([(x, -4.1, 0.0), (x, -1.45, H)], [0.06] * 2, dark, 5); tube([(x, -4.1, 0.95), (x, -1.45, H + 0.95)], [0.035] * 2, wood, 5)
    obj("roof", [(-2.1, -2.1, H + 2.2), (2.1, -2.1, H + 2.2), (2.1, 2.1, H + 2.2), (-2.1, 2.1, H + 2.2), (0, 0, H + 3.7)], [(1, 0, 4), (2, 1, 4), (3, 2, 4), (0, 3, 4), (0, 1, 2, 3)], reed)
    tube([(2.4, -2.6, 0), (2.4, -2.6, 1.5)], [0.05] * 2, dark, 6); box((2.4, -2.66, 1.25), (0.95, 0.05, 0.6), sign, 0.01); box((2.4, -2.69, 1.25), (0.7, 0.01, 0.06), white, 0); box((2.4, -2.69, 1.10), (0.5, 0.01, 0.05), white, 0)

def eend():
    """Rubber duck, big enough to see from a boat."""
    duck = mat("duck", (0.98, 0.76, 0.06)); bill = mat("bill", (0.94, 0.38, 0.04)); eye = mat("eye", (0.05, 0.05, 0.06)); white = mat("white", (0.96, 0.96, 0.94))
    ball((0, -0.05, 0.22), (0.46, 0.60, 0.36), duck, 18, 11); ball((0, 0.30, 0.74), (0.31, 0.31, 0.29), duck, 16, 10); tube([(0, 0.18, 0.42), (0, 0.27, 0.62)], [0.27, 0.24], duck, 12)
    tube([(0, -0.52, 0.34), (0, -0.70, 0.50), (0, -0.78, 0.62)], [0.20, 0.12, 0.03], duck, 9)
    for sx in (-1, 1):
        ball((sx * 0.42, -0.08, 0.32), (0.10, 0.34, 0.20), duck, 10, 7); ball((sx * 0.155, 0.545, 0.80), (0.062, 0.045, 0.075), white, 9, 6); ball((sx * 0.165, 0.578, 0.80), (0.034, 0.026, 0.045), eye, 7, 5)
    ball((0, 0.62, 0.68), (0.13, 0.13, 0.035), bill, 10, 5); ball((0, 0.60, 0.645), (0.10, 0.10, 0.028), bill, 10, 5)

def klomp():
    """A wooden shoe that has gone sailing: one smooth last with a turned-up toe, a real opening with a thick rim, heel and carved sole."""
    y = mat("klomp", (0.96, 0.70, 0.12)); y2 = mat("klomp2", (0.86, 0.56, 0.08)); red = mat("rood", (0.80, 0.10, 0.08)); dark = mat("hol", (0.20, 0.12, 0.06)); inn = mat("hout", (0.72, 0.50, 0.28)); green = mat("groen", (0.12, 0.44, 0.20)); white = mat("wit", (0.96, 0.95, 0.89))
    # Rings along the shoe: y, half width, bottom, top.  Behind y = -0.02 the top is open.
    R = [(-1.02, 0.13, 0.12, 0.42), (-0.98, 0.23, 0.03, 0.52), (-0.86, 0.31, 0.0, 0.57), (-0.62, 0.345, 0.0, 0.55), (-0.36, 0.34, 0.015, 0.52), (-0.10, 0.35, 0.04, 0.54), (0.10, 0.375, 0.04, 0.60), (0.32, 0.385, 0.02, 0.60), (0.54, 0.36, 0.01, 0.55), (0.74, 0.30, 0.03, 0.50), (0.92, 0.215, 0.10, 0.48), (1.06, 0.135, 0.22, 0.51), (1.15, 0.075, 0.38, 0.60), (1.18, 0.032, 0.56, 0.69), (1.16, 0.010, 0.70, 0.73)]
    n = 24; pt = lambda r, a, g=0.0: (((r[1] + g) * math.copysign(abs(math.cos(a)) ** 0.82, math.cos(a))), r[0], (r[2] + r[3]) / 2 + ((r[3] - r[2]) / 2 + g) * math.copysign(abs(math.sin(a)) ** 0.82, math.sin(a)))
    v = [pt(r, 2 * math.pi * k / n) for r in R for k in range(n)]; f = []; idx = []
    hole = lambda i, k: 1 <= i < 5 and 0.30 < ((k + 0.5) / n) * 2 < 0.70
    for i in range(len(R) - 1):
        for k in range(n):
            if hole(i, k): continue
            f.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k)); idx.append(1 if ((k + 0.5) / n) > 0.62 and ((k + 0.5) / n) < 0.88 else 0)
    f += [tuple(range(n)), tuple(range((len(R) - 1) * n, len(R) * n))]; idx += [0, 0]; obj("klomp", v, f, None, mats=[y, y2], idx=idx, smooth=70)
    # The rim of the opening and the inside.
    a0, a1 = 0.30 * math.pi, 0.70 * math.pi; q = [pt(R[i], a0) for i in range(1, 6)] + [pt(R[5], a0 + (a1 - a0) * t) for t in (0.33, 0.66)] + [pt(R[i], a1) for i in range(5, 0, -1)] + [pt(R[1], a1 - (a1 - a0) * t) for t in (0.33, 0.66)]; tube(q + q[:2], [0.045] * (len(q) + 2), y, 8, round_ends=False)
    ball((0, -0.52, 0.44), (0.285, 0.50, 0.36), inn, 18, 10, None); [setattr(p, "use_smooth", True) for p in PARTS[-1].data.polygons]; o = PARTS[-1]
    for p in o.data.vertices: p.co.z = min(p.co.z, 0.30)
    ball((0, -0.45, 0.305), (0.25, 0.44, 0.012), dark, 18, 6)
    box((0, -0.68, 0.0), (0.44, 0.46, 0.13), y2, 0.04); box((0, 0.30, 0.0), (0.50, 0.50, 0.10), y2, 0.04)
    # Painted like the ones on the mat by the back door.
    for yy, w, z in ((0.115, 0.377, 0.60), (0.20, 0.381, 0.602)): r = (yy, w, 0.03, z); tube([pt(r, t, 0.004) for t in np.linspace(-0.10 * math.pi, 1.10 * math.pi, 25)], [0.018] * 25, red if yy < 0.15 else white, 6)
    for k in range(6): t = k * math.pi / 3; ball((0.10 * math.cos(t), 0.46 + 0.10 * math.sin(t), 0.578 - 0.03 * math.sin(t) - 0.012 * abs(math.cos(t))), (0.058, 0.058, 0.018), red if k % 2 else white, 9, 5)
    ball((0, 0.46, 0.588), (0.05, 0.05, 0.02), y, 9, 5)
    for sx in (-1, 1): ball((sx * 0.22, 0.42, 0.535), (0.085, 0.036, 0.022), green, 9, 5); ball((sx * 0.17, 0.62, 0.505), (0.036, 0.080, 0.022), green, 9, 5)

def post():
    """A bottle that has been at sea for a while, with a letter in it."""
    glass = mat("glass", (0.30, 0.66, 0.46)); dark = mat("dark", (0.10, 0.30, 0.20)); cork = mat("cork", (0.72, 0.50, 0.28)); paper = mat("paper", (0.96, 0.90, 0.72)); red = mat("red", (0.86, 0.14, 0.10))
    tube([(0, -0.95, 0.10), (0, -0.90, 0.12), (0, -0.30, 0.16), (0, 0.10, 0.20), (0, 0.38, 0.24), (0, 0.52, 0.27), (0, 0.86, 0.33)], [0.20, 0.31, 0.32, 0.32, 0.22, 0.115, 0.105], glass, 18); tube([(0, 0.80, 0.318), (0, 0.90, 0.336)], [0.14, 0.14], dark, 14); tube([(0, 0.88, 0.332), (0, 1.06, 0.365)], [0.092, 0.105], cork, 12)
    tube([(0, -0.62, 0.142), (0, 0.02, 0.196)], [0.327, 0.327], paper, 18); tube([(0, -0.34, 0.165), (0, -0.25, 0.172)], [0.335, 0.335], red, 18); ball((0, -0.29, 0.50), (0.09, 0.09, 0.035), red, 12, 6)

def hoepel():
    """A lifebuoy, half on its side in the water, with the rope around it."""
    white = mat("wit", (0.96, 0.95, 0.90)); red = mat("rood", (0.90, 0.16, 0.08)); rope = mat("touw", (0.78, 0.64, 0.38))
    tilt = lambda a, r, z=0.0: (r * math.cos(a), r * math.sin(a) * 0.94 - z * 0.34, 0.34 + r * math.sin(a) * 0.34 + z * 0.94)
    for q in range(4):
        a = q * math.pi / 2; tube([tilt(a + 0.30 + k * 0.97 / 9, 0.62) for k in range(10)], [0.215] * 10, white, 12); tube([tilt(a - 0.32 + k * 0.64 / 6, 0.62) for k in range(7)], [0.232] * 7, red, 12)
        tube([tilt(a + k * math.pi / 2 / 10, 0.86 + 0.13 * math.sin(k * math.pi / 10), 0.03) for k in range(11)], [0.030] * 11, rope, 6); tube([tilt(a - 0.05 + k * 0.05, 0.62) for k in range(3)], [0.25] * 3, rope, 12)

def kaplaars():
    """One rubber boot, adrift on its back: a green shaft with a pale rim, and the toe in the air."""
    green = mat("groen", (0.13, 0.30, 0.16)); sole = mat("zool", (0.62, 0.20, 0.08)); rim = mat("rand", (0.93, 0.88, 0.72)); dark = mat("donker", (0.04, 0.05, 0.05))
    t = 0.42; at = lambda y, z: (0, y * math.cos(t) - z * math.sin(t), 0.16 + y * math.sin(t) + z * math.cos(t))
    tube([at(-0.95, 0.02), at(-0.60, 0.0), at(-0.10, -0.02), at(0.16, 0.0)], [0.300, 0.280, 0.250, 0.255], green, 16, round_ends=False)
    tube([at(-0.99, 0.02), at(-0.86, 0.015)], [0.325, 0.320], rim, 16, round_ends=False); tube([at(-1.000, 0.02), at(-0.985, 0.02)], [0.265, 0.265], dark, 16, round_ends=False)
    tube([at(0.20, -0.16), at(0.18, 0.12), at(0.16, 0.42), at(0.15, 0.62), at(0.15, 0.74)], [0.235, 0.262, 0.236, 0.205, 0.090], green, 16)
    tube([at(0.40, -0.20), at(0.40, 0.10), at(0.37, 0.42), at(0.34, 0.66), at(0.31, 0.78)], [0.120, 0.150, 0.150, 0.130, 0.060], sole, 14)

def snackbar():
    """A chip shop on oil drums, with hatches on both sides and the biggest portion of chips in the province on its roof."""
    wood = mat("wood", (0.42, 0.31, 0.20)); wood2 = mat("wood2", (0.34, 0.25, 0.16)); red = mat("rood", (0.78, 0.10, 0.08)); white = mat("wit", (0.93, 0.92, 0.86)); drum = mat("vat", (0.10, 0.28, 0.52)); steel = mat("staal", (0.62, 0.64, 0.66), 0.35, 0.6); dark = mat("donker", (0.07, 0.06, 0.06)); chip = mat("friet", (0.96, 0.70, 0.18)); chip2 = mat("friet2", (0.88, 0.56, 0.12)); mayo = mat("mayo", (0.98, 0.95, 0.80)); teal = mat("teal", (0.10, 0.40, 0.38)); rub = mat("rubber", (0.06, 0.06, 0.07)); bulb = mat("lampje", (1.0, 0.82, 0.45), glow=2.6)
    W, L, H = 1.75, 2.5, 3.05
    for sx in (-1, 1):
        for y in (-3.4, -1.15, 1.15, 3.4): tube([(sx * 2.35, y - 0.95, 0.02), (sx * 2.35, y + 0.95, 0.02)], [0.42, 0.42], drum, 14); [tube([(sx * 2.35, y + o - 0.03, 0.02), (sx * 2.35, y + o + 0.03, 0.02)], [0.44, 0.44], drum, 14) for o in (-0.45, 0.45)]
        tube([(sx * 3.02, -4.4, 0.42), (sx * 3.02, 4.4, 0.42)], [0.11, 0.11], wood2, 7)
        for y in (-3.3, 0, 3.3): loop((sx * 3.18, y, 0.22), 0.27, 0.10, rub, 16, "yz")
    for k in range(22): y = -4.3 + k * 0.41; box((0, y, 0.50), (6.1, 0.385, 0.09), wood if k % 3 else wood2, 0.008)
    # The hut: striped boards, an open hatch with a counter on either side.
    for sx in (-1, 1):
        for k in range(12):
            y = -L + (k + 0.5) * 2 * L / 12; q = red if k % 2 else white
            if abs(y) < 1.45: box((sx * W, y, 0.95), (0.07, 0.417, 0.82), q, 0.004); box((sx * W, y, 2.86), (0.07, 0.417, 0.40), q, 0.004)
            else: box((sx * W, y, 1.80), (0.07, 0.417, 2.52), q, 0.004)
        box((sx * (W + 0.16), 0, 1.40), (0.55, 3.1, 0.08), wood, 0.012); [tube([(sx * (W + 0.03), y, 0.95), (sx * (W + 0.36), y, 1.36)], [0.03] * 2, wood2, 5) for y in (-1.3, 1.3)]
        for k in range(8): y = -1.54 + k * 0.44; obj("luifel", [(sx * W, y - 0.22, 2.78), (sx * W, y + 0.22, 2.78), (sx * (W + 1.05), y + 0.22, 2.36), (sx * (W + 1.05), y - 0.22, 2.36), (sx * (W + 1.05), y + 0.19, 2.20), (sx * (W + 1.05), y - 0.19, 2.20)], [f for q in ((0, 1, 2, 3), (3, 2, 4, 5)) for f in (q, q[::-1])], red if k % 2 else white, smooth=5)
        for k, c in enumerate((red, chip, mayo)): tube([(sx * (W + 0.22), 0.95 + k * 0.15, 1.44), (sx * (W + 0.22), 0.95 + k * 0.15, 1.62), (sx * (W + 0.22), 0.95 + k * 0.15, 1.72)], [0.045, 0.045, 0.012], c, 8)
    for sy in (-1, 1):
        for k in range(8): box((-W + (k + 0.5) * 2 * W / 8, sy * L, 1.80), (2 * W / 8, 0.07, 2.52), white if k % 2 else red, 0.004)
        box((0, sy * (L + 0.06), 2.45), (2.7, 0.07, 0.72), teal, 0.015); box((0, sy * (L + 0.04), 2.45), (2.84, 0.05, 0.86), white, 0.015)
    box((0, 0, 0.95), (3.2, 4.8, 0.75), steel, 0.02); box((0, -1.1, 1.38), (0.8, 1.5, 0.12), dark, 0.01); [box((0, y, 1.46), (0.55, 0.45, 0.06), chip2, 0.01) for y in (-1.45, -0.75)]
    box((0, 0, H + 0.06), (2 * W + 0.5, 2 * L + 0.5, 0.14), wood2, 0.02); box((0, 0, H + 0.16), (2 * W + 0.62, 2 * L + 0.62, 0.07), white, 0.01)
    tube([(0.9, -1.9, H), (0.9, -1.9, H + 1.1)], [0.14, 0.14], steel, 10); ball((0.9, -1.9, H + 1.25), (0.24, 0.24, 0.09), steel, 10, 5)
    # The chips: a paper cone as high as a man, leaning a little.
    lean = 0.16; o = Vector((0, 0.35, H + 0.2)); at = lambda x, y, z: tuple(o + Vector((x, y - z * lean, z)))
    tube([at(0, 0, 0), at(0, 0, 0.9), at(0, 0, 1.95)], [0.34, 0.68, 1.02], white, 22, round_ends=False)
    for k in range(11): a = k * 2 * math.pi / 11; tube([at(0.36 * math.cos(a), 0.36 * math.sin(a), 0.05), at(1.03 * math.cos(a), 1.03 * math.sin(a), 1.92)], [0.05, 0.13], red, 6, round_ends=False)
    rn = random.Random(5)
    for k in range(30):
        a = k * 2.4; r = 0.86 * math.sqrt((k + 0.5) / 30); h = 2.55 + 0.75 * (1 - r) + rn.uniform(-0.25, 0.3); q = rn.uniform(0.06, 0.24); tube([at(r * math.cos(a) * 0.85, r * math.sin(a) * 0.85, 1.35), at(r * math.cos(a) * (1 + q), r * math.sin(a) * (1 + q), h)], [0.125, 0.125], chip if k % 3 else chip2, 4)
    ball(at(0.05, 0.1, 2.75), (0.52, 0.50, 0.30), mayo, 14, 8); ball(at(0.12, 0.05, 3.02), (0.30, 0.28, 0.22), mayo, 12, 7); tube([at(0.10, 0.05, 3.1), at(0.05, 0.0, 3.34)], [0.12, 0.02], mayo, 8)
    tube([at(-0.45, 0, 2.6), at(-0.62, 0, 4.1)], [0.035, 0.03], wood, 6)
    for k, c in enumerate((red, white, drum)): box(at(-0.25, 0, 3.92 - k * 0.17), (0.72, 0.03, 0.17), c, 0.003)
    # A terrace at both ends, and lamps on strings.
    P = [(sx * 2.85, y, 3.35) for sx in (-1, 1) for y in (-4.2, 0, 4.2)]
    for x, y, z in P: tube([(x, y, 0.5), (x, y, z)], [0.055, 0.045], wood2, 6)
    for a, b in ((P[0], P[1]), (P[1], P[2]), (P[3], P[4]), (P[4], P[5]), (P[0], P[3]), (P[2], P[5])):
        c = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 3.35 - 0.45 * 4 * t * (1 - t)) for t in np.linspace(0, 1, 8)]; tube(c, [0.012] * 8, dark, 4); [ball((x, y, z - 0.09), 0.075, bulb, 7, 5) for x, y, z in c[1:-1]]
    for sy, sx in ((1, -1), (-1, 1)):
        x, y = sx * 1.3, sy * 3.55; tube([(x, y, 0.55), (x, y, 1.18)], [0.05] * 2, steel, 6); tube([(x, y, 1.17), (x, y, 1.21)], [0.48, 0.48], white, 14); tube([(x, y, 1.2), (x, y, 2.75)], [0.03] * 2, wood, 6)
        for k in range(8): a, b = k * math.pi / 4, (k + 1) * math.pi / 4; f = (0, 1, 2); obj("parasol", [(x, y, 2.85), (x + 1.15 * math.cos(a), y + 1.15 * math.sin(a), 2.42), (x + 1.15 * math.cos(b), y + 1.15 * math.sin(b), 2.42)], [f, f[::-1]], red if k % 2 else white, smooth=5)
        for d in (-0.85, 0.85): box((x + d, y, 0.92), (0.36, 0.36, 0.06), teal, 0.01); [tube([(x + d + p, y + q, 0.5), (x + d + p, y + q, 0.9)], [0.022] * 2, steel, 5) for p in (-0.14, 0.14) for q in (-0.14, 0.14)]

def spuiterij():
    """Paint shop on posts in the water: you sail straight through."""
    wood = mat("wood", (0.36, 0.28, 0.20)); tin = mat("tin", (0.52, 0.55, 0.56)); rust = mat("rust", (0.50, 0.27, 0.15)); board = mat("board", (0.10, 0.34, 0.33)); white = mat("white", (0.90, 0.89, 0.84)); dark = mat("dark", (0.13, 0.13, 0.14))
    cans = [mat("c%d" % k, c) for k, c in enumerate([(0.86, 0.14, 0.12), (0.98, 0.72, 0.10), (0.14, 0.36, 0.76), (0.90, 0.34, 0.60), (0.24, 0.62, 0.24)])]; W, L, H = 2.55, 4.0, 3.0
    for sx in (-1, 1):
        for y in (-L, -L / 3, L / 3, L): tube([(sx * W, y, -1.6), (sx * W, y, H)], [0.12, 0.10], wood, 7); tube([(sx * W, y, H - 0.8), (sx * (W - 0.8), y, H)], [0.05] * 2, wood, 5)
        tube([(sx * W, -L - 0.2, H), (sx * W, L + 0.2, H)], [0.09] * 2, wood, 6); box((sx * (W + 0.35), 0, 0.42), (0.75, 2 * L, 0.07), wood, 0.005)
        for k in range(9): y = -3.5 + k * 0.85; h = 0.24 if k % 3 else 0.34; tube([(sx * (W + 0.38), y, 0.46), (sx * (W + 0.38), y, 0.46 + h)], [0.11, 0.11], cans[(k + (sx > 0) * 2) % 5], 10); tube([(sx * (W + 0.38), y, 0.46 + h), (sx * (W + 0.38), y, 0.47 + h)], [0.09] * 2, dark, 9)
        for k in range(5): y = -2.8 + k * 1.4; q = cans[(k * 2 + (sx > 0)) % 5]; box((sx * (W - 0.02), y, 1.75), (0.03, 0.9, 0.85), q, 0.01); [tube([(sx * (W - 0.04), y + o, 1.36), (sx * (W - 0.04), y + o, 1.36 - d)], [0.04, 0.015], q, 5) for o, d in ((-0.3, 0.35), (0.05, 0.6), (0.32, 0.25))]
    n = 26
    for sx in (-1, 1):                                                      # corrugated roof with a rusty sheet here and there
        v, f = [], []
        for k in range(n + 1): y = -L - 0.35 + (2 * L + 0.7) * k / n; z = 0.05 * (1 if k % 2 else -1); v += [(0, y, H + 1.15 + z), (sx * (W + 0.65), y, H - 0.12 + z)]
        for k in range(n): q = (2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2); f += [q, q[::-1]]
        obj("roof", v, f, tin, smooth=20)
    for sy in (-1, 1): box((0, sy * (L + 0.10), H + 0.27), (4.5, 0.08, 0.66), board, 0.01); box((0, sy * (L + 0.08), H + 0.27), (4.66, 0.07, 0.80), white, 0.01); tube([(-W, sy * L, H), (W, sy * L, H)], [0.08] * 2, wood, 6)
    for y in (-1.6, 1.6): tube([(0, y, H + 1.0), (0, y, 2.62)], [0.012] * 2, dark, 4); tube([(0, y, 2.62), (0, y, 2.50)], [0.05, 0.20], dark, 10); ball((0, y, 2.48), 0.08, mat("lamp", (1.0, 0.92, 0.66)), 8, 5)

def sneeuwpop():
    """Snowman with a captain's cap, a carrot and a paddle."""
    snow = mat("snow", (0.93, 0.95, 0.98)); coal = mat("coal", (0.05, 0.05, 0.06)); carrot = mat("carrot", (0.96, 0.44, 0.06)); scarf = mat("scarf", (0.78, 0.12, 0.10)); wood = mat("wood", (0.36, 0.25, 0.15)); navy = mat("navy", (0.08, 0.14, 0.30)); gold = mat("gold", (0.92, 0.70, 0.18))
    ball((0, 0, 0.40), (0.56, 0.56, 0.48), snow, 16, 10); ball((0, 0, 1.02), (0.41, 0.41, 0.38), snow, 15, 9); ball((0, 0, 1.52), (0.28, 0.28, 0.27), snow, 14, 9)
    tube([(0, 0.25, 1.51), (0, 0.42, 1.49), (0, 0.60, 1.46)], [0.055, 0.038, 0.008], carrot, 8)
    for sx in (-1, 1): ball((sx * 0.10, 0.245, 1.60), 0.036, coal, 8, 6); tube([(sx * 0.34, 0, 1.10), (sx * 0.62, 0.08, 1.30), (sx * 0.86, 0.12, 1.34 + 0.12 * sx)], [0.030, 0.024, 0.014], wood, 6); tube([(sx * 0.70, 0.10, 1.32), (sx * 0.80, 0.16, 1.46)], [0.016, 0.008], wood, 5)
    for k in range(5): a = (k - 2) * 0.28; ball((math.sin(a) * 0.15, 0.262 - abs(k - 2) * 0.008, 1.425 + abs(k - 2) * 0.022), 0.020, coal, 6, 4)
    for z in (0.86, 1.02, 1.17): ball((0, 0.40 - abs(z - 1.02) * 0.25, z), 0.036, coal, 8, 6)
    tube([(math.cos(a) * 0.27, math.sin(a) * 0.27, 1.30) for a in [k * math.tau / 14 for k in range(15)]], [0.105] * 15, scarf, 7); tube([(0.15, 0.27, 1.28), (0.20, 0.40, 1.10), (0.22, 0.42, 0.88)], [0.10, 0.12, 0.10], scarf, 6)
    tube([(0, 0, 1.70), (0, 0, 1.78)], [0.25, 0.26], navy, 16); tube([(0, 0, 1.78), (0, 0.02, 1.84), (0, 0.02, 1.91)], [0.27, 0.33, 0.30], snow, 16); ball((0, 0.24, 1.72), (0.20, 0.13, 0.022), coal, 12, 5); ball((0, 0.265, 1.79), 0.040, gold, 8, 5)

def kerstboom():
    """Spruce of real branches, one ring above the other, with snow on their backs, a string of lights and a star."""
    green = mat("green", (0.045, 0.17, 0.085)); tip = mat("greentip", (0.10, 0.32, 0.13)); deep = mat("greendeep", (0.018, 0.065, 0.040)); snow = mat("snow", (0.90, 0.93, 0.97)); wood = mat("wood", (0.30, 0.20, 0.12)); gold = mat("gold", (1.0, 0.80, 0.25)); lights = [mat("l%d" % k, c) for k, c in enumerate([(1.0, 0.25, 0.15), (1.0, 0.80, 0.30), (0.25, 0.60, 1.0), (0.35, 0.95, 0.40)])]
    tube([(0, 0, -0.2), (0, 0, 0.7)], [0.13, 0.11], wood, 8); tube([(0, 0, 0.42), (0, 0, 0.55), (0, 0, 3.1)], [0.20, 0.62, 0.03], deep, 9)
    # Every tooth is a side twig that points outwards: far out at its tip, and back in right behind it.
    S = (0.08, 0.36, 0.37, 0.54, 0.55, 0.70, 0.71, 0.84, 0.85, 1.0); W = (0.03, 0.150, 0.040, 0.165, 0.040, 0.145, 0.032, 0.100, 0.022, 0.0); rings = 12
    for t in range(rings):
        u = t / (rings - 1); z = 0.62 + 2.55 * u ** 0.93; R = 1.34 * (1 - u) ** 0.86 + 0.17; n = max(5, round(14 - 8 * u))
        for k in range(n):
            a = (k + 0.5 * (t % 2)) * math.tau / n + 0.13 * math.sin(k * 5 + t * 3); r = R * (1 + 0.09 * math.sin(k * 7.3 + t * 2.1)); ca, sa = math.cos(a), math.sin(a); wide = (0.62 + 1.05 * r) * (1.0 if n > 6 else 1.1)
            def at(s, side, up=0.0):
                # Out and down, and the point of it a little up again.
                h = z + 0.13 * r - 0.56 * r * s + 0.30 * r * s * s + up + 0.05 * math.sin(k * 3.1 + t); return (ca * r * s - sa * side, sa * r * s + ca * side, h)
            v = []; f = []; idx = []
            for s, w_ in zip(S, W): v += [at(s, 0, 0.022), at(s, w_ * wide, 0.022 - 0.42 * w_ * wide), at(s, -w_ * wide, 0.022 - 0.42 * w_ * wide)]
            for i in range(len(S) - 1):
                for q in ((i * 3, i * 3 + 3, i * 3 + 4, i * 3 + 1), (i * 3 + 3, i * 3, i * 3 + 2, i * 3 + 5)):
                    f.append(q[::-1]); idx.append(1 if i > 5 or (i % 2 == 0 and i > 2 and (k + t) % 3 == 0) else 0)
                    if t < 3: f.append(q); idx.append(0)
            obj("tak", v, f, None, mats=[green, tip], idx=idx, smooth=0)
            if (k * 3 + t) % 5:
                sv = []; sf = []
                for i, s in enumerate((0.30, 0.52, 0.74, 0.93)): b_ = (0.012, 0.050, 0.062, 0.008)[i] * wide * (0.75 + 0.35 * math.sin(k * 4.7 + t)); sv += [at(s, 0, 0.050), at(s, b_, 0.012), at(s, -b_, 0.012)]
                for i in range(3): sf += [(i * 3 + 1, i * 3 + 4, i * 3 + 3, i * 3), (i * 3, i * 3 + 3, i * 3 + 5, i * 3 + 2)]
                obj("sneeuw", sv, sf, snow, smooth=60)
            if (k + t) % 2 == 0 and t < rings - 1: ball(at(1.0, 0, -0.03), 0.068 - 0.022 * u, lights[(k // 2 + t) % 4], 7, 5)
    v = []; f = []
    for k in range(10): a = k * math.tau / 10 + math.pi / 2; w = 0.24 if k % 2 == 0 else 0.10; v.append((math.cos(a) * w, 0, 3.40 + math.sin(a) * w))
    v += [(0, 0.06, 3.40), (0, -0.06, 3.40)]
    for k in range(10): j = (k + 1) % 10; f += [(k, j, 10), (j, k, 11)]
    obj("star", [(y, x, z) for x, y, z in v], [q[::-1] for q in f], gold, smooth=0)
    obj("star", v, f, gold, smooth=0)

def canvas(name, rows, m):
    """Cloth between rows of points, seen from both sides."""
    n = len(rows[0]); v = [p for r in rows for p in r]; f = [(i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k) for i in range(len(rows) - 1) for k in range(n - 1)]
    obj(name, v + [(x + 0.012, y, z) for x, y, z in v], f + [tuple(len(v) + i for i in q[::-1]) for q in f], m)

def zeilboot():
    """Small open sailing boat with a gaff sail, the kind you hire with a deposit and lose the deposit with."""
    red = mat("red", (0.42, 0.13, 0.10)); hull = mat("hull", (0.52, 0.27, 0.11)); teak = mat("teak", (0.62, 0.40, 0.21)); w = mat("cloth", (0.93, 0.90, 0.82)); spar = mat("spar", (0.66, 0.45, 0.24)); rope = mat("rope", (0.80, 0.70, 0.50)); brown = mat("tan", (0.60, 0.24, 0.12))
    sh = shell(5.6, 1.02, 0.62, 0.34, [red, hull, mat("white", (0.92, 0.91, 0.86)), teak], 0.25, 0.55, -0.22, 0.05, 0.08, 2.0, rimmat=teak)
    strake(sh, 0.62, 0.014, teak); strake(sh, 0.76, 0.014, teak)
    for z in (1.5, 2.2, 2.9, 3.6): loop((0, 0.94, z), 0.085 - z * 0.004, 0.012, rope, 9, "xy", seg=4)
    for y in (-1.7, -0.3, 0.95): box((0, y, 0.44), (1.6 if y < 0.9 else 1.35, 0.30, 0.05), teak, 0.01)
    box((0, 2.0, 0.76), (0.95, 1.0, 0.04), teak, 0.01)
    tube([(0, 0.95, 0.1), (0, 0.95, 5.6)], [0.07, 0.045], spar, 8); tube([(0, 2.7, 0.95), (0, 3.5, 1.10)], [0.05, 0.03], spar, 7)
    def boom():
        a = 0.36; d = lambda r, z, b=0.0: (r * math.sin(a) + b, 0.95 - r * math.cos(a), z)
        tube([d(0.05, 1.15), d(3.0, 1.22)], [0.045, 0.035], spar, 7); tube([d(0.05, 4.0), d(1.75, 5.9)], [0.04, 0.028], spar, 7)
        rows = []
        for i in range(6):
            t = i / 5; z0 = 1.24 + t * 2.74; z1 = 1.30 + t * 4.55; long = 2.95 * (1 - t) + 1.70 * t
            rows.append([d(0.08 + (long - 0.08) * k / 5, z0 + (z1 - z0) * k / 5, 0.20 * math.sin(math.pi * k / 5) * (1 - 0.4 * t)) for k in range(6)])
        canvas("grootzeil", rows, w)
        for i in (2, 4): r = rows[i]; tube([(x + 0.02, y, z) for x, y, z in r], [0.012] * 6, brown, 4, round_ends=False)
    group("sail", (0, 0.95, 1.2), boom)
    canvas("fok", [[(0.0 + 0.30 * math.sin(math.pi * k / 4) * (1 - i / 5) + 0.42 * k / 4 * (1 - i / 5), 3.35 + (1.15 - 3.35) * k / 4 * (1 - i / 5) - 2.35 * i / 5, 1.15 + 3.6 * i / 5) for k in range(5)] for i in range(6)], w)
    for p, q in (((0, 3.45, 1.08), (0, 0.97, 5.0)), ((-0.95, 0.6, 0.7), (0, 0.95, 5.0)), ((0.95, 0.6, 0.7), (0, 0.95, 5.0))): tube([p, q], [0.010] * 2, rope, 4)
    box((0, 0.95, 5.72), (0.012, 0.50, 0.20), mat("flag", (0.85, 0.25, 0.10)), 0); tube([(0, -2.62, 0.72), (0, -1.75, 0.92)], [0.03, 0.022], teak, 6); box((0, -2.82, 0.36), (0.05, 0.34, 0.95), teak, 0.01)
    for sx in (-1, 1): fend(sx * 1.02, -0.6, 0.22, mat("fnd", (0.12, 0.20, 0.34)), rope, 0.72, 0.30)
    coil((0, 2.05, 0.80), rope, 0.15, 4); box((0.35, -0.95, 0.24), (0.34, 0.44, 0.28), mat("bag", (0.90, 0.62, 0.14)), 0.05)

def jol():
    """Your own sailing dinghy. Mast, sail, pennant and rudder are parts of their own: the mast comes down at a bridge."""
    paint = mat("verf", (0.13, 0.36, 0.44)); cream = mat("cream", (0.92, 0.88, 0.76)); teak = mat("teak", (0.62, 0.40, 0.21)); w = mat("cloth", (0.94, 0.90, 0.80)); tan = mat("tan", (0.70, 0.27, 0.13)); spar = mat("spar", (0.72, 0.50, 0.27)); rope = mat("rope", (0.80, 0.70, 0.50)); brass = mat("brass", (0.80, 0.60, 0.22)); dark = mat("dark", (0.13, 0.13, 0.15))
    sh = shell(5.0, 1.00, 0.58, 0.30, [paint, paint, cream, teak], 0.25, 0.55, -0.22, 0.045, 0.08, 2.0, rimmat=teak)
    strake(sh, 0.62, 0.014, teak); strake(sh, 0.78, 0.014, teak)
    for y in (-1.45, -0.15, 0.95): box((0, y, 0.42), (1.6 if y < 0.9 else 1.35, 0.28, 0.05), teak, 0.01)
    box((0, 1.80, 0.70), (0.92, 0.90, 0.04), teak, 0.01); tube([(0, 0.95, 0.06), (0, 0.95, 0.80)], [0.085, 0.075], spar, 9); tube([(-0.13, 0.95, 0.80), (0.13, 0.95, 0.80)], [0.028] * 2, brass, 7)
    box((0, 0.15, 0.36), (0.07, 1.15, 0.60), teak, 0.01)                     # the case of the centreboard
    coil((0, 1.85, 0.75), rope, 0.14, 4); box((0.45, -0.60, 0.20), (0.32, 0.42, 0.26), mat("bag", (0.90, 0.62, 0.14)), 0.05); tube([(-0.42, -0.72, 0.09), (-0.42, -0.72, 0.34)], [0.12, 0.13], mat("emmer", (0.76, 0.18, 0.13)), 10)
    for sx in (-1, 1): fend(sx * 1.00, -0.6, 0.20, mat("fnd", (0.12, 0.20, 0.34)), rope, 0.68, 0.28)
    def mast():
        tube([(0, 0.95, 0.80), (0, 0.95, 5.0)], [0.060, 0.034], spar, 8)
        for z in (1.02, 4.55): tube([(0, 0.95, z - 0.03), (0, 0.95, z + 0.03)], [0.072 if z < 2 else 0.05] * 2, brass, 8)
        canvas("fok", [[(0.26 * math.sin(math.pi * k / 4) * (1 - i / 5) + 0.38 * k / 4 * (1 - i / 5), 2.30 + (1.10 - 2.30) * k / 4 * (1 - i / 5) - 1.30 * i / 5, 1.00 + 3.0 * i / 5) for k in range(5)] for i in range(6)], w)
        for p, q in (((0, 2.36, 0.84), (0, 0.97, 4.4)), ((-0.93, 0.6, 0.66), (0, 0.95, 4.4)), ((0.93, 0.6, 0.66), (0, 0.95, 4.4))): tube([p, q], [0.010] * 2, rope, 4)
    group("mast", (0, 0.95, 0.80), mast)
    def boom():
        d = lambda r, z, b=0.0: (b, 0.95 - r, z)
        tube([d(0.05, 1.30), d(2.65, 1.36)], [0.040, 0.030], spar, 7); tube([d(0.05, 3.6), d(1.45, 5.3)], [0.036, 0.024], spar, 7)
        rows = []
        for i in range(8):
            t = i / 7; z0 = 1.38 + t * 2.22; z1 = 1.44 + t * 3.72; long = 2.60 * (1 - t) + 1.42 * t
            rows.append([d(0.08 + (long - 0.08) * k / 6, z0 + (z1 - z0) * k / 6, 0.22 * math.sin(math.pi * k / 6) * (1 - 0.35 * t)) for k in range(7)])
        canvas("grootzeil", rows[:6], tan); canvas("top", rows[5:], w)
        for i in (1, 3, 5): r = rows[i]; tube([(x + 0.02, y, z) for x, y, z in r], [0.011] * 7, dark, 4, round_ends=False)
    group("sail", (0, 0.95, 1.30), boom)
    group("flag", (0, 0.95, 5.06), lambda: obj("wimpel", [(0, 0.95, 5.00), (0, 0.95, 5.20), (0, 0.72, 5.03), (0, 0.72, 5.17), (0, 0.48, 5.06), (0, 0.48, 5.14), (0, 0.27, 5.10)], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 6)], mat("oranje", (0.95, 0.42, 0.08)), bevel=0))
    def rudder():
        box((0, -2.52, 0.32), (0.045, 0.30, 0.90), teak, 0.01); tube([(0, -2.46, 0.76), (0, -2.0, 0.84), (0, -1.58, 0.86)], [0.028, 0.022, 0.024], spar, 7)
    group("motor", (0, -2.44, 0.72), rudder)

def vlieger(c):
    """The kite of a surfer, 9 metres wide, at the end of its lines. The middle is the hand of the surfer; up is where it pulls."""
    white = mat("wit", (0.96, 0.95, 0.92)); col = mat("doek", c); dark = mat("buis", tuple(q * 0.45 for q in c)); line = mat("lijn", (0.80, 0.80, 0.82)); R, H, N = 4.3, 16.0, 16
    def at(k, t):                                                            # k: from tip to tip, t: front to back
        a = (k / N - 0.5) * 2.5; chord = 1.55 * math.cos(a * 0.86) ** 0.7 + 0.12
        return (R * math.sin(a), chord * (0.42 - t) - 0.5 * (1 - math.cos(a)), H + R * (math.cos(a) - 1) * 0.92 + 0.20 * math.sin(math.pi * t) * math.cos(a))
    for k in range(N):                                                       # panels in two colours
        v = [at(k + i, t) for t in (0, 0.33, 0.66, 1) for i in (0, 1)]; f = [(2 * j, 2 * j + 1, 2 * j + 3, 2 * j + 2) for j in range(3)]
        low = [(x, y, z - 0.03) for x, y, z in v]; obj("doek", v + low, f + [tuple(8 + i for i in q[::-1]) for q in f], col if (k // 2) % 2 == 0 or k in (7, 8) else white, smooth=80)
    tube([at(k, 0.02) for k in range(N + 1)], [0.05 + 0.09 * math.sin(math.pi * k / N) for k in range(N + 1)], dark, 6)
    for k in (3, 6, 8, 10, 13): tube([at(k, t) for t in (0.05, 0.4, 0.95)], [0.07, 0.06, 0.03], dark, 5)
    for k, t, x in ((0, 0.5, -0.24), (N, 0.5, 0.24), (6, 0.0, -0.03), (10, 0.0, 0.03)): tube([(x, 0, 0), at(k, t)], [0.012] * 2, line, 3, round_ends=False)
    tube([(-0.27, 0, 0), (0.27, 0, 0)], [0.018] * 2, dark, 6)

def windsurf(c):
    """Board with a sail, leaning on nobody."""
    white = mat("wit", (0.94, 0.93, 0.90)); col = mat("doek", c); dark = mat("mast", (0.13, 0.14, 0.17)); glass = mat("ruit", (0.62, 0.78, 0.84)); grip = mat("grip", (0.25, 0.27, 0.30))
    n, v, f, idx = 15, [], [], []
    for i in range(n):
        u = i / (n - 1); y = -1.25 + 2.55 * u; w = 0.34 * (1 - abs(u * 2 - 0.95) ** 2.6 if u > 0.45 else 1 - (0.45 - u) ** 2 * 1.6) + 0.015; w = max(w, 0.02); r = 0.16 * max(0, u - 0.6) ** 1.6 * 2.4
        for x, z in ((-w, 0.05), (-w * 0.8, 0.10), (w * 0.8, 0.10), (w, 0.05), (w * 0.7, 0.0), (-w * 0.7, 0.0)): v.append((x, y, z + r))
    for i in range(n - 1):
        for k in range(6): a, b = i * 6 + k, i * 6 + (k + 1) % 6; f.append((a, b, b + 6, a + 6)); idx.append(1 if k == 1 and 1 < i < 8 else 0)
    f += [tuple(range(6)), tuple((n - 1) * 6 + k for k in range(6))[::-1]]; idx += [0, 0]; obj("plank", v, f, None, mats=[white, grip], idx=idx, smooth=50)
    box((0, -1.05, -0.14), (0.02, 0.20, 0.30), dark, 0.0)
    def rig():
        mast = lambda t: (0.0, 0.18 - 0.55 * t ** 2.2, 0.12 + 4.35 * t)
        tube([mast(t / 8) for t in range(9)], [0.030 - 0.0016 * t for t in range(9)], dark, 7)
        rows = []
        for i in range(8):
            t = 0.09 + 0.91 * i / 7; mx, my, mz = mast(t); long = (2.05 * (1 - t) ** 0.55 + 0.34) if t < 0.985 else 0.30; droop = -0.10 if i == 0 else 0.10 * (1 - t)
            rows.append([(0.17 * math.sin(math.pi * k / 5) * (1 - 0.5 * t), my - long * k / 5, mz + droop * k / 5) for k in range(6)])
        for i, m in enumerate((white, col, glass, glass, col, white, col)): canvas("zeil%d" % i, rows[i:i + 2], m)
        for i in (2, 4, 6): tube([(x + 0.01, y, z) for x, y, z in rows[i]], [0.010] * 6, dark, 3, round_ends=False)
        for sx in (-1, 1): tube([(0, 0.18, 1.42), (sx * 0.17, -0.35, 1.42), (sx * 0.20, -1.1, 1.40), (0, -1.75, 1.40)], [0.018] * 4, dark, 6)
    group("sail", (0, 0.18, 0.12), rig)

def tjalk():
    """A flat-bottomed sailing barge of eighteen metres with brown sails: this is how the peat left the Wieden."""
    tar = mat("teer", (0.13, 0.12, 0.12)); green = mat("groen", (0.12, 0.30, 0.22)); white = mat("wit", (0.90, 0.88, 0.80)); oak = mat("eik", (0.55, 0.36, 0.19)); deck = mat("dek", (0.62, 0.50, 0.34)); brown = mat("zeil", (0.37, 0.14, 0.09)); seam = mat("naad", (0.26, 0.09, 0.06)); rope = mat("touw", (0.78, 0.68, 0.48)); glass = mat("ruit", (0.30, 0.42, 0.48), 0.2); red = mat("rood", (0.72, 0.13, 0.10)); blue = mat("blauw", (0.12, 0.24, 0.52)); hatch = mat("luik", (0.30, 0.44, 0.40))
    def shape(u, s, inner):                                                  # full and round at both ends
        e = abs(u * 2 - 1); B = 2.05 * (1 - e ** 4.2) ** 0.62 + 0.05; top = 0.98 + 0.62 * max(0, u * 2 - 1) ** 2.4 + 0.42 * max(0, 1 - u * 2) ** 2.6; k = -0.45 + (top + 0.25) * max(0, (e - 0.82) / 0.18) ** 1.8
        if inner: B = max(0.01, B - 0.12); k = max(k, top - 0.24)
        t = max(0, (s - 0.62) / 0.38); return B * (min(1, s / 0.62) * 0.90 + 0.10 * t ** 0.5), -8.6 + 17.2 * u, k + (max(top, k + 0.04) - k) * t
    MATS["wood"] = oak; hull(shape, [tar, tar, green, deck], 0.075); strake(shape, 0.86, 0.045, white, 0.02, 0.98); strake(shape, 0.70, 0.05, oak, 0.04, 0.96)
    box((0, 0.4, 1.10), (2.75, 7.2, 0.42), oak, 0.03)                         # the hold under its hatches
    for i in range(9): box((-0.72, -2.8 + 0.8 * i, 1.38), (1.52, 0.76, 0.06), hatch, 0.01, rot=("Y", -0.16)); box((0.72, -2.8 + 0.8 * i, 1.38), (1.52, 0.76, 0.06), hatch, 0.01, rot=("Y", 0.16))
    box((0, -4.55, 1.32), (2.5, 2.0, 0.90), white, 0.04); box((0, -4.55, 1.82), (2.75, 2.25, 0.10), green, 0.03)   # the cabin
    for sx in (-1, 1):
        for y in (-5.05, -4.1): box((sx * 1.26, y, 1.42), (0.03, 0.46, 0.34), glass, 0.0); box((sx * 1.262, y, 1.42), (0.02, 0.56, 0.44), green, 0.0)
    box((0.45, -5.56, 1.40), (0.62, 0.03, 0.74), green, 0.0); tube([(-0.75, -4.2, 1.85), (-0.75, -4.2, 2.45)], [0.09, 0.09], tar, 8)
    for x, c in ((-0.9, red), (0.0, mat("geel", (0.95, 0.75, 0.15)))): box((x, -5.3, 1.96), (0.30, 0.26, 0.16), oak, 0.0); [ball((x + dx, -5.3 + dy, 2.10), (0.09, 0.09, 0.09), c, 7, 5) for dx, dy in ((-0.08, 0), (0.08, 0.05), (0, -0.07))]
    for sx in (-1, 1):                                                       # leeboards, like two big wooden wings
        n = 9; rim = [(1.5 * math.sin(a) * (0.62 if a > math.pi else 1), 1.05 * math.cos(a)) for a in [math.tau * i / 14 for i in range(14)]]; x = sx * 2.24
        v = [(x + d, 0.9 - y * 1.05 * 1.0, 0.45 + z * 0.9) for d in (0.0, sx * 0.09) for y, z in [(p[0], p[1]) for p in rim]]; m = len(rim); obj("zwaard", v, [tuple(range(m)), tuple(range(m, 2 * m))[::-1]] + [(i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m)], oak, bevel=0.0)
        tube([(x, 0.9, 1.15), (sx * 1.9, 0.9, 1.10)], [0.06, 0.06], tar, 6)
    box((0, -9.05, 0.55), (0.10, 0.95, 1.75), oak, 0.02); box((0, -9.05, 1.38), (0.12, 0.99, 0.10), white, 0.0); tube([(0, -9.2, 1.62), (0, -7.6, 1.80), (0, -6.5, 1.95)], [0.07, 0.055, 0.045], oak, 7)
    tube([(0, 3.9, 0.7), (0, 3.9, 9.0), (0, 3.9, 12.2)], [0.17, 0.13, 0.07], oak, 9); ball((0, 3.9, 12.3), (0.12, 0.12, 0.12), mat("goud", (0.95, 0.72, 0.18)), 8, 6)
    box((0, 3.45, 11.95), (0.02, 1.0, 0.34), red, 0.0); tube([(0, 8.3, 1.60), (0, 10.4, 2.05)], [0.10, 0.06], oak, 7)
    def big():
        a = 0.30; d = lambda r, z, b=0.0: (r * math.sin(a) + b, 3.9 - r * math.cos(a), z); rows = []
        tube([d(0.1, 2.35), d(8.1, 2.60)], [0.10, 0.08], oak, 7); tube([d(0.1, 8.6), d(2.2, 10.3), d(4.6, 11.0)], [0.09, 0.08, 0.05], oak, 7)
        for i in range(8):
            t = i / 7; z0 = 2.5 + t * 6.0; long = 7.9 * (1 - t) + 4.5 * t; z1 = 2.75 * (1 - t) + 10.9 * t
            rows.append([d(0.22 + (long - 0.22) * k / 7, z0 + (z1 - z0) * (k / 7) ** (1 + 0.25 * t), 0.55 * math.sin(math.pi * k / 7) * (1 - 0.3 * t)) for k in range(8)])
        canvas("grootzeil", rows, brown)
        for i in (1, 3, 5): tube([(x + 0.03, y, z) for x, y, z in rows[i]], [0.022] * 8, seam, 4, round_ends=False)
    group("sail", (0, 3.9, 2.35), big)
    canvas("fok", [[(0.5 * math.sin(math.pi * k / 5) * (1 - i / 6) + 0.75 * k / 5 * (1 - i / 6), 10.2 + (4.2 - 10.2) * k / 5 * (1 - i / 6) - 6.1 * i / 6, 2.15 + 7.0 * i / 6 - 0.0 * k) for k in range(6)] for i in range(7)], brown)
    for p, q in (((0, 10.35, 2.05), (0, 3.95, 9.6)), ((-1.95, 3.0, 1.1), (0, 3.9, 9.4)), ((1.95, 3.0, 1.1), (0, 3.9, 9.4)), ((-1.9, 2.2, 1.1), (0, 3.9, 9.4)), ((1.9, 2.2, 1.1), (0, 3.9, 9.4))): tube([p, q], [0.022] * 2, rope, 4)
    tube([(0, -8.7, 1.4), (0, -9.3, 3.5)], [0.035, 0.025], oak, 6)
    for i, c in enumerate((red, white, blue)): canvas("vlag%d" % i, [[(0.05 * math.sin(k * 1.4), -9.0 - 0.18 * (1 - j - i) - 0.27 * k, 3.35 - 0.24 * (i + j) - 0.05 * k) for k in range(5)] for j in (0, 1)], c)
    for sx in (-1, 1):
        for y in (6.6, -6.7): tube([(sx * 1.25, y, 1.1), (sx * 1.25, y, 1.55)], [0.09, 0.09], tar, 7)
    coil((0.5, 6.0, 1.28), rope, 0.28, 4); tube([(0, 7.2, 1.35), (0, 7.2, 1.95)], [0.13, 0.13], tar, 8); tube([(-0.55, 7.2, 1.72), (0.55, 7.2, 1.72)], [0.09, 0.09], oak, 8)

def schip():
    """An inland cargo ship of forty-six metres with an open hold full of potatoes, a house at the back and a small car on the roof."""
    blue = mat("rompblauw", (0.07, 0.15, 0.27)); red = mat("menie", (0.50, 0.13, 0.09)); white = mat("wit", (0.88, 0.87, 0.82)); grey = mat("dekgrijs", (0.36, 0.38, 0.38)); green = mat("luik", (0.20, 0.36, 0.30)); glass = mat("ruit", (0.06, 0.10, 0.13)); black = mat("zwart", (0.05, 0.05, 0.06)); steel = mat("staal", (0.58, 0.60, 0.60)); wood = mat("deurhout", (0.42, 0.25, 0.13)); spud = mat("pieper", (0.66, 0.50, 0.27)); dirt = mat("klei", (0.47, 0.35, 0.20)); car = mat("autorood", (0.80, 0.16, 0.10)); yellow = mat("geel", (0.93, 0.70, 0.12)); cloth = mat("doek", (0.86, 0.32, 0.12))
    def shape(u, s, inner):
        e = max(0, (u - 0.87) / 0.13); a = max(0, (0.05 - u) / 0.05); B = 3.30 * (1 - e ** 2.3) ** 0.75 * (1 - 0.30 * a * a) + 0.05; top = 1.62 + 1.15 * max(0, (u - 0.80) / 0.20) ** 1.8 + 0.30 * max(0, (0.16 - u) / 0.16) ** 1.4; k = -0.70 + 0.9 * e ** 3 + 0.8 * a
        if inner: B = max(0.01, B - 0.14); k = max(k, top - 0.32)
        t = min(1, s / 0.45); return B * t ** 0.35, -23.0 + 45.6 * u + 0.55 * e * s, k + (max(top, k + 0.05) - k) * max(0, (s - 0.30) / 0.70) ** 1.05
    MATS["wood"] = grey; hull(shape, [red, blue, white, grey], 0.08); strake(shape, 0.88, 0.09, black, 0.02, 0.93); strake(shape, 0.60, 0.05, black, 0.03, 0.90)
    # The hold: walls, and a heap in it.
    for sx in (-1, 1): box((sx * 2.55, 2.2, 1.98), (0.14, 29.0, 1.30), green, 0.02); box((sx * 2.55, 2.2, 2.65), (0.30, 29.2, 0.08), white, 0.0)
    for y in (-12.3, 16.7): box((0, y, 1.98), (5.2, 0.14, 1.30), green, 0.02); box((0, y, 2.65), (5.4, 0.30, 0.08), white, 0.0)
    for y in range(-11, 17, 3):
        for sx in (-1, 1): box((sx * 2.68, y, 1.98), (0.12, 0.14, 1.26), white, 0.0)
    n, w = 27, 7; v = []
    for i in range(n):
        for k in range(w):
            x = -2.48 + 4.96 * k / (w - 1); y = -12.2 + 24.2 * i / (n - 1); c = 1 - (x / 2.48) ** 2; e = min(1, i / 3, (n - 1 - i) / 3); v.append((x, y, 1.9 + (1.15 + 0.35 * math.sin(i * 0.9) + 0.18 * math.sin(i * 2.3 + k)) * c * (0.35 + 0.65 * e)))
    obj("hoop", v, [(i * w + k, i * w + k + 1, (i + 1) * w + k + 1, (i + 1) * w + k) for i in range(n - 1) for k in range(w - 1)], dirt)
    for _ in range(210):
        i, k = random.uniform(1, n - 2), random.uniform(0.6, w - 1.6); a = v[int(i) * w + int(k)]; b = v[int(i + 1) * w + int(k + 1)]; q = [(p + r) / 2 for p, r in zip(a, b)]; ball((q[0] + random.uniform(-0.3, 0.3), q[1] + random.uniform(-0.4, 0.4), q[2] + 0.08), (random.uniform(0.15, 0.26), random.uniform(0.18, 0.32), 0.15), spud, 6, 4)
    for i in range(3): box((0, 12.9 + 1.25 * i, 2.74), (5.3, 1.18, 0.10), steel if i % 2 else green, 0.02)        # the last hatches are still on it
    # The house and the wheelhouse.
    box((0, -15.6, 2.50), (4.9, 5.2, 1.70), white, 0.06); box((0, -15.6, 3.38), (5.2, 5.5, 0.12), grey, 0.03)
    for sx in (-1, 1):
        for y in (-17.4, -16.0, -14.6): box((sx * 2.46, y, 2.72), (0.04, 0.72, 0.62), glass, 0.0); box((sx * 2.47, y, 2.38), (0.10, 0.80, 0.10), wood, 0.0)
        box((sx * 2.50, -13.7, 2.62), (0.05, 0.62, 1.36), wood, 0.0)
    box((0, -18.7, 3.30), (3.5, 2.5, 3.30), white, 0.06); box((0, -18.7, 5.02), (4.1, 3.1, 0.14), blue, 0.03)
    for x in (-1.12, 0, 1.12): box((x, -17.43, 4.30), (0.98, 0.04, 0.86), glass, 0.0); box((x, -19.97, 4.30), (0.98, 0.04, 0.80), glass, 0.0)
    for sx in (-1, 1): box((sx * 1.77, -18.3, 4.30), (0.04, 1.30, 0.86), glass, 0.0); box((sx * 1.78, -19.4, 3.9), (0.05, 0.62, 1.66), wood, 0.0)
    for y, x in ((-13.02, -1.6), (-13.02, 0.0), (-13.02, 1.6)): box((x, y, 2.72), (0.95, 0.04, 0.60), glass, 0.0)
    # The car on the roof, with a crane to get it ashore.
    for a, b, m in (((0.75, -14.9, 3.86), (1.45, 3.3, 0.46), car), ((0.75, -15.1, 4.27), (1.26, 1.75, 0.42), glass), ((0.75, -15.1, 4.50), (1.22, 1.55, 0.06), car)): box(a, b, m, 0.08)
    for sx in (-1, 1):
        for y in (-13.9, -15.95): tube([(0.75 + sx * 0.64, y, 3.70), (0.75 + sx * 0.80, y, 3.70)], [0.27, 0.27], black, 10)
        ball((0.75 + sx * 0.5, -13.26, 3.92), (0.12, 0.06, 0.09), yellow, 7, 5)
    tube([(-1.6, -13.7, 3.4), (-1.6, -13.7, 5.7), (-1.1, -13.2, 6.2), (1.2, -12.6, 6.5)], [0.13, 0.12, 0.10, 0.06], yellow, 8)
    # Washing on a line, a bench, a satellite dish: somebody lives here.
    for y in (-20.8, -22.2): tube([(-1.2 if y > -21 else 1.2, y, 1.9), (-1.2 if y > -21 else 1.2, y, 3.7)], [0.04, 0.04], steel, 5)
    tube([(-1.2, -20.8, 3.6), (1.2, -22.2, 3.6)], [0.012] * 2, white, 4)
    for q, c in ((0.18, white), (0.36, cloth), (0.52, blue), (0.70, yellow), (0.85, white)): x, y = -1.2 + 2.4 * q, -20.8 - 1.4 * q; box((x, y, 3.27), (0.34, 0.03, 0.62), c, 0.0, ("Z", -0.53))
    tube([(1.3, -19.9, 5.1), (1.3, -19.9, 5.6)], [0.03] * 2, steel, 5); ball((1.3, -19.7, 5.7), (0.36, 0.10, 0.36), white, 10, 6); tube([(-1.2, -18.4, 5.1), (-1.2, -18.4, 7.4)], [0.05, 0.03], white, 6); box((-1.2, -18.4, 6.7), (0.9, 0.10, 0.10), white, 0.0)
    # The bow: a winch, bollards, two anchors, a mast with a flag.
    tube([(-0.7, 18.8, 2.45), (0.7, 18.8, 2.45)], [0.30, 0.30], black, 10); tube([(0, 20.3, 2.3), (0, 20.3, 5.4)], [0.07, 0.04], white, 7); box((0, 20.0, 5.05), (0.03, 0.75, 0.48), cloth, 0.0)
    for sx in (-1, 1):
        for y in (17.8, -11.5, -21.6): [tube([(sx * 2.85 if y != 17.8 else sx * 2.3, y + d, 1.6), (sx * 2.85 if y != 17.8 else sx * 2.3, y + d, 2.35)], [0.11, 0.13], black, 8) for d in (-0.3, 0.3)]
        box((sx * 2.62, 19.6, 1.62), (0.16, 0.24, 1.10), black, 0.02, ("Z", -sx * 0.5)); box((sx * 2.66, 19.6, 1.18), (0.18, 0.90, 0.20), black, 0.02, ("Z", -sx * 0.5))
        for y in (-9, -2, 6, 13): ball((sx * 3.42, y, 0.95), (0.24, 0.55, 0.55), black, 10, 6)

def boei(c):
    """Channel buoy; a cormorant thinks it is his."""
    m = mat("buoy", c); w = mat("white", (0.92, 0.92, 0.88)); bird = mat("bird", (0.05, 0.06, 0.07)); beak = mat("beak", (0.85, 0.62, 0.20))
    red_ = c[0] > c[1]; m2 = mat("buoy2", tuple(x * 0.72 for x in c), 0.6); weed = mat("wier", (0.10, 0.17, 0.05), 0.9); moss = mat("alg", (0.26, 0.36, 0.10), 0.95); rub = mat("rubber", (0.05, 0.05, 0.055), 0.9); steel = mat("verzinkt", (0.55, 0.57, 0.58), 0.5)
    # The drum: welded in two halves, a rubber ring round it, and green where the water comes and goes.
    tube([(0, 0, -0.5), (0, 0, -0.12), (0, 0, 0.26), (0, 0, 0.36), (0, 0, 0.40)], [0.48, 0.60, 0.62, 0.55, 0.40], m, 20)
    tube([(0, 0, -0.30), (0, 0, 0.02), (0, 0, 0.055)], [0.568, 0.622, 0.624], weed, 20, round_ends=False)
    for k in range(13): a = k * math.tau / 13; h = 0.05 + 0.05 * abs(math.sin(k * 2.3)); ball((0.607 * math.cos(a), 0.607 * math.sin(a), 0.05), (0.10, 0.10, h), moss if k % 3 else weed, 6, 4)
    loop((0, 0, 0.23), 0.625, 0.048, rub, 22, "xy", seg=6)
    for k in range(4): a = k * math.tau / 4 + 0.4; loop((0.47 * math.cos(a), 0.47 * math.sin(a), 0.42), 0.060, 0.016, steel, 9, "yz" if k % 2 else "xz", seg=4)
    # The cage, with two plates through the middle so that you can tell the colour from the other side of the lake.
    top = 1.36
    for k in range(4):
        a = k * math.tau / 4 + math.pi / 4; q = lambda r_, z_, a=a: (r_ * math.cos(a), r_ * math.sin(a), z_); a2 = a + math.tau / 4
        tube([q(0.40, 0.36), q(0.25, top)], [0.034, 0.030], m, 6)
        tube([q(0.365, 0.62), (0.285 * math.cos(a2), 0.285 * math.sin(a2), 1.14)], [0.016] * 2, m2, 4)
        x0_, x1_ = 0.345, 0.225
        obj("plaat", [q(0.02, 0.46), q(x0_, 0.46), q(x1_, top - 0.04), q(0.02, top - 0.04)] + [(x + 0.012 * math.sin(a), y - 0.012 * math.cos(a), z_) for x, y, z_ in (q(0.02, 0.46), q(x0_, 0.46), q(x1_, top - 0.04), q(0.02, top - 0.04))], [(0, 1, 2, 3), (7, 6, 5, 4), (1, 5, 6, 2)], m2 if k % 2 else m)
    for z_, r_ in ((0.62, 0.365), (1.14, 0.285)): loop((0, 0, z_), r_, 0.022, m, 16, "xy", seg=5)
    tube([(0, 0, top - 0.03), (0, 0, top + 0.02)], [0.30, 0.30], m2, 16, round_ends=False)
    # Its number, on both sides.
    G = {"7": ["111", "001", "010", "010", "010"], "4": ["101", "101", "111", "001", "001"]}["4" if red_ else "7"]
    for s in (-1, 1):
        box((0, s * 0.345, 0.88), (0.36, 0.022, 0.46), w, 0.012)
        for r_, row in enumerate(G):
            for k_, on_ in enumerate(row):
                if on_ == "1": box((s * (k_ - 1) * -0.085, s * 0.360, 1.04 - r_ * 0.078), (0.086, 0.010, 0.079), rub, 0)
    # What stands on top tells you on which side to pass: a can or a cone.
    if red_:
        tube([(0, 0, top + 0.02), (0, 0, 1.80)], [0.27, 0.27], m, 18, round_ends=False); loop((0, 0, 1.79), 0.262, 0.018, m2, 16, "xy", seg=4)
        for k, l_ in enumerate((0.22, 0.13, 0.17, 0.09)): a = 2.2 + 0.5 * k; tube([(0.273 * math.cos(a), 0.273 * math.sin(a), 1.80), (0.275 * math.cos(a), 0.275 * math.sin(a), 1.80 - l_)], [0.034, 0.012], w, 5)
    else:
        tube([(0, 0, top + 0.02), (0, 0, 1.96)], [0.33, 0.035], m, 18); tube([(0, 0, 1.92), (0, 0, 2.02), (0, 0, 2.10)], [0.050, 0.055, 0.030], mat("lampgroen", (0.45, 1.0, 0.60), 0.3), 9)
    if c[0] > c[1]:
        ball((0, 0, 2.02), (0.13, 0.20, 0.22), bird, 9, 6); tube([(0, 0.10, 2.12), (0, 0.17, 2.38), (0, 0.13, 2.52)], [0.07, 0.045, 0.05], bird, 7); tube([(0, 0.16, 2.53), (0, 0.30, 2.52)], [0.02, 0.008], beak, 5); tube([(0, -0.10, 1.95), (0, -0.36, 1.78)], [0.06, 0.03], bird, 6)
        for sx in (-1, 1): canvas("wing", [[(sx * 0.10, 0.05, 2.14), (sx * 0.10, -0.14, 1.95)], [(sx * 0.42, 0.02, 2.28), (sx * 0.42, -0.10, 1.90)], [(sx * 0.62, -0.04, 2.10), (sx * 0.58, -0.10, 1.86)]], bird)

def kerktoren():
    """What is left of a drowned village: the top of a church tower with its bell, and the ridge of one farmhouse."""
    brick = mat("brick", (0.50, 0.26, 0.19)); old = mat("old", (0.40, 0.23, 0.18)); stone = mat("stone", (0.74, 0.70, 0.60)); slate = mat("slate", (0.24, 0.27, 0.32)); slate2 = mat("slate2", (0.18, 0.21, 0.25)); moss = mat("moss", (0.24, 0.34, 0.14)); weed = mat("weed", (0.13, 0.22, 0.10)); wood = mat("wood", (0.33, 0.26, 0.19)); bronze = mat("bronze", (0.86, 0.70, 0.30)); gold = mat("gold", (0.90, 0.70, 0.22)); dark = mat("dark", (0.05, 0.05, 0.06)); reed = mat("reed", (0.44, 0.35, 0.22)); bird = mat("bird", (0.05, 0.06, 0.07)); beak = mat("beak", (0.85, 0.62, 0.20)); white = mat("white", (0.90, 0.89, 0.85))
    rnd = random.Random(7); W = 2.0; H = 5.0
    # Shaft, with a green band where the water comes and goes, and stones at the corners.
    box((0, 0, -0.3), (2 * W, 2 * W, 2.6), brick, 0); box((0, 0, 0.18), (2 * W + 0.06, 2 * W + 0.06, 0.62), weed, 0); box((0, 0, 0.62), (2 * W + 0.04, 2 * W + 0.04, 0.34), moss, 0); box((0, 0, 1.42), (2 * W + 0.16, 2 * W + 0.16, 0.16), stone, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((sx * (W - 0.42), sy * (W - 0.42), 3.2), (0.84, 0.84, 3.6), brick, 0)
            for k in range(9): long = k % 2; box((sx * (W - (0.24 if long else 0.15)), sy * (W - (0.15 if long else 0.24)), 1.68 + k * 0.38), (0.54 if long else 0.36, 0.36 if long else 0.54, 0.20), stone, 0.015)
    # Arches: a row of bricks round every opening.
    for s in range(4):
        c, d = [(1, 0), (0, 1), (-1, 0), (0, -1)][s]; q = lambda u, out, z: (c * out - d * u, d * out + c * u, z)
        for k in range(9):
            a = math.pi * (k + 0.5) / 9; box(q(math.cos(a) * 1.16, W - 0.12, 3.62 + math.sin(a) * 1.02), (0.30, 0.30, 0.42), old if k % 2 else stone, 0.01, rot=((c, d, 0), a - math.pi / 2))
        box(q(0, W - 0.2, 4.86), (2.4 if c == 0 else 0.4, 0.4 if c == 0 else 2.4, 0.36), brick, 0); box(q(0, W - 0.16, 1.62), (2.5 if c == 0 else 0.5, 0.5 if c == 0 else 2.5, 0.18), stone, 0.02)
        for sx in (-1, 1): box(q(sx * 1.0, W - 0.2, 4.52), (0.5 if c == 0 else 0.4, 0.4 if c == 0 else 0.5, 0.5), brick, 0)
        # Clock face: it stopped at the hour of the storm.
        if s in (1, 3): tube([q(0, W + 0.02, 5.32), q(0, W + 0.10, 5.32)], [0.60, 0.60], slate2, 18, round_ends=False); [box(q(math.cos(a) * 0.48, W + 0.11, 5.32 + math.sin(a) * 0.48), (0.07, 0.03, 0.07), gold, 0) for a in [k * math.pi / 6 for k in range(12)]]; tube([q(0, W + 0.12, 5.32), q(0.12, W + 0.12, 5.66)], [0.03, 0.02], gold, 5); tube([q(0, W + 0.12, 5.32), q(-0.24, W + 0.12, 5.16)], [0.035, 0.025], gold, 5)
    box((0, 0, 1.46), (3.2, 3.2, 0.10), wood, 0); box((0, 0, 5.35), (2 * W - 0.1, 2 * W - 0.1, 0.75), brick, 0); box((0, 0, 5.78), (2 * W + 0.36, 2 * W + 0.36, 0.16), stone, 0.03)
    # Spire: eight sides, slates gone here and there so the ribs show.
    R = lambda z: 2.35 * (1 - (z - 5.86) / 7.6); P = lambda k, z: (R(z) * math.cos(math.pi / 8 + k * math.pi / 4), R(z) * math.sin(math.pi / 8 + k * math.pi / 4), z); Z = [5.86 + k * 0.76 for k in range(11)]
    for i in range(10):
        for k in range(8):
            if (i, k) in ((2, 1), (3, 1), (3, 2), (5, 5), (1, 6)): continue
            o = 0.05 * (i % 2); a, b, c, d = P(k, Z[i]), P(k + 1, Z[i]), P(k + 1, Z[i + 1] if i < 9 else 13.40), P(k, Z[i + 1] if i < 9 else 13.40); obj("sl", [a, b, c, d], [(0, 1, 2, 3)], slate if (i * 3 + k * 5) % 4 else slate2)
    for k in range(8): tube([P(k, 5.86), P(k, 13.3)], [0.055, 0.03], wood, 4, round_ends=False)
    for z in (7.4, 8.2, 9.7): [tube([[x * 0.97 for x in P(k, z)][:2] + [z], [x * 0.97 for x in P(k + 1, z)][:2] + [z]], [0.04] * 2, wood, 4, round_ends=False) for k in range(8)]
    tube([(0, 0, 13.2), (0, 0, 14.6)], [0.05, 0.03], dark, 5); ball((0, 0, 13.75), 0.15, gold, 9, 6)
    # The cock on top.
    ball((0, 0, 14.75), (0.07, 0.24, 0.14), gold, 9, 6); tube([(0, 0.16, 14.82), (0, 0.28, 15.02)], [0.08, 0.05], gold, 6); tube([(0, 0.30, 15.02), (0, 0.42, 14.98)], [0.03, 0.005], gold, 4); obj("tail", [(0, -0.15, 14.75), (0, -0.52, 14.86), (0, -0.50, 15.16), (0, -0.28, 15.10)], [(0, 1, 2, 3)], gold); box((0, 0.27, 15.12), (0.02, 0.14, 0.08), gold, 0)
    # The bell on its beam, with a piece of rope that nobody pulls.
    box((0, 0, 4.55), (3.5, 0.24, 0.24), wood, 0.02); tube([(0.95, 0, 4.5), (0.98, 0.05, 2.9), (1.02, 0.02, 1.6)], [0.025] * 3, reed, 5)
    group("bell", (0, 0, 4.5), lambda: (tube([(0, 0, 4.05), (0, 0, 3.95), (0, 0, 3.75), (0, 0, 3.37), (0, 0, 3.07), (0, 0, 2.97)], [0.12, 0.38, 0.46, 0.54, 0.74, 0.80], bronze, 16, round_ends=False), tube([(0, 0, 3.27), (0, 0, 3.31)], [0.60, 0.59], gold, 16, round_ends=False), tube([(0, 0, 3.25), (0, 0, 2.87)], [0.03, 0.03], dark, 5), ball((0, 0, 2.85), 0.13, dark, 8, 5), box((0, 0, 4.13), (0.5, 0.18, 0.2), wood, 0.01)))
    # The farmhouse beside it: thatch full of moss, a chimney, a stove pipe. (Blender y points forward: -z in the game.)
    x0, y0 = -8.5, -6.0
    for s in (-1, 1): obj("thatch", [(x0 + s * 1.9, y0 - 3.9, -0.6), (x0 + s * 1.9, y0 + 3.9, -0.6), (x0, y0 + 3.3, 1.75), (x0, y0 - 3.1, 1.75)], [(0, 1, 2, 3)], reed)
    for s in (-1, 1): obj("hip", [(x0 - 1.9, y0 + s * 3.9, -0.6), (x0 + 1.9, y0 + s * 3.9, -0.6), (x0, y0 + s * 3.2, 1.75)], [(0, 1, 2)], reed)
    tube([(x0, y0 - 3.1, 1.76), (x0, y0 + 3.3, 1.76)], [0.16, 0.16], moss, 7); box((x0, y0 + 1.6, 1.9), (0.62, 0.62, 1.5), brick, 0.01); box((x0, y0 + 1.6, 2.68), (0.76, 0.76, 0.12), stone, 0.02)
    for k in range(16): s = rnd.choice((-1, 1)); h = rnd.uniform(0.05, 0.9); ball((x0 + s * 1.9 * (1 - (h * 1.55 + 0.6) / 2.35), y0 + rnd.uniform(-2.8, 2.8), h * 1.55), (0.24, 0.34, 0.12), moss, 7, 4)
    # Cormorants own the place now.
    for bx, by, bz, t in ((x0, y0 - 1.4, 1.90, 0.4), (x0, y0 - 2.4, 1.90, -0.5), (x0, y0 + 1.6, 2.76, 1.4), (1.9, 1.9, 5.88, 0.8)):
        f = (math.sin(t), math.cos(t)); ball((bx, by, bz + 0.24), (0.13, 0.17, 0.24), bird, 8, 5); tube([(bx, by, bz + 0.40), (bx + f[0] * 0.08, by + f[1] * 0.08, bz + 0.66), (bx + f[0] * 0.05, by + f[1] * 0.05, bz + 0.80)], [0.075, 0.045, 0.05], bird, 6); tube([(bx + f[0] * 0.08, by + f[1] * 0.08, bz + 0.81), (bx + f[0] * 0.23, by + f[1] * 0.23, bz + 0.80)], [0.02, 0.006], beak, 4)
    for k in range(7): ball((rnd.uniform(-1.9, 1.9), rnd.choice((-1, 1)) * 2.12, 1.52), (0.16, 0.05, 0.10), white, 6, 4)


def patches(o, spots, seed=0):
    """Dark patches with a flowing edge: the corners nearest to an edge slide onto it, so the colour does not follow the squares."""
    import bmesh
    from mathutils import noise
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.triangulate(b, faces=b.faces[:]); off = Vector((seed * 3.1, seed * 1.7, 0))
    def f(p): return max(w * (1.0 + 0.45 * noise.noise(p * 5.0 + off)) - (p - q).length for q, w in spots)
    b.verts.ensure_lookup_table(); val = {v: f(v.co) for v in b.verts}; new = {}
    for v in b.verts:
        best = None
        for e in v.link_edges:
            w = e.other_vert(v)
            if val[v] * val[w] < 0:
                t = val[v] / (val[v] - val[w])
                if t < 0.5 and (best is None or t < best[0]): best = (t, v.co.lerp(w.co, t))
        if best: new[v] = best[1]
    for v, p in new.items(): v.co = p; val[v] = 0.0
    for t in b.faces: t.material_index = 1 if sum(val[v] for v in t.verts) > 0 else 0; t.smooth = True
    b.to_mesh(o.data); b.free(); o.data.update()

def cow(at, yaw=0.0, stand=True, dark=(0.08, 0.07, 0.07), wheel=None, seed=0, k0=1.0):
    """Friesian cow, nose towards +y. stand=False: up on her hind legs behind the wheel."""
    W = mat("cowwhite", (0.90, 0.88, 0.83)); K = mat("cowdark%d" % int(dark[0] * 100), dark); P = mat("pink", (0.84, 0.58, 0.52)); H = mat("horn", (0.80, 0.72, 0.56)); hoof = mat("hoof", (0.16, 0.13, 0.11)); eye = mat("eye", (0.03, 0.03, 0.04)); tag = mat("tag", (0.96, 0.78, 0.10)); brass = mat("brass", (0.80, 0.58, 0.18)); strap = mat("strap", (0.50, 0.14, 0.10))
    first = len(PARTS); wheel = wheel and [at[k] + (w - at[k]) / k0 for k, w in enumerate(wheel)]
    c, si = math.cos(yaw), math.sin(yaw); pitch = 0.0 if stand else 1.05; base = Vector((0, -0.62, 0.92))
    def T(p, body=True):
        p = Vector(p)
        if body and pitch: q = p - base; p = base + Vector((q.x, q.y * math.cos(pitch) - q.z * math.sin(pitch), q.y * math.sin(pitch) + q.z * math.cos(pitch)))
        return Vector((at[0] + p.x * c - p.y * si, at[1] + p.x * si + p.y * c, at[2] + p.z))
    r = random.Random(seed)
    def B(p, k, m, seg=8, rings=5):                                        # a ball that turns with the body
        o = ball((0, 0, 0), k, m, seg, rings)
        for v in o.data.vertices: v.co = T(Vector(p) + v.co)
        return o
    trunk = [((0, -0.98, 1.02), 0.20), ((0, -0.86, 1.03), 0.31), ((0, -0.45, 0.98), 0.36), ((0, 0.05, 0.95), 0.39), ((0, 0.50, 0.99), 0.35), ((0, 0.82, 1.06), 0.27)]
    ys = np.linspace(-0.98, 0.82, 17); fz = lambda y, q: float(np.interp(y, [p[1] for p, _ in trunk], q))
    o = tube([T((0, y, fz(y, [p[2] for p, _ in trunk]))) for y in ys], [fz(y, [q for _, q in trunk]) for y in ys], W, 18)
    o.data.materials.append(K); spots = [(T((math.sin(a) * 0.30, y, 0.98 + math.cos(a) * 0.32)), w) for a, y, w in ((-1.2, 0.42, 0.30), (0.4, 0.10, 0.27), (1.5, 0.55, 0.26), (-0.9, -0.38, 0.24), (1.4, -0.35, 0.31), (0.2, -0.78, 0.24)) for a, y, w in ((a + r.uniform(-0.35, 0.35), y + r.uniform(-0.12, 0.12), w * r.uniform(0.85, 1.15)),)]
    patches(o, spots, seed)
    print("koe", sum(len(f.vertices) - 2 for o in PARTS[first:] for f in o.data.polygons))
    B((0, -0.45, 0.62), (0.17, 0.21, 0.13), P); [B((sx * 0.07, -0.45 + sy * 0.07, 0.49), (0.022, 0.022, 0.05), P, 6, 4) for sx in (-1, 1) for sy in (-1, 1)]
    for sx in (-1, 1):
        if stand:
            for y, b in ((-0.76, -0.07), (0.60, 0.03)): tube([T(q) for q in ((sx * 0.21, y, 0.86), (sx * 0.21, y + 0.02, 0.62), (sx * 0.20, y + b, 0.44), (sx * 0.20, y, 0.12))], [0.13, 0.095, 0.062, 0.050], W, 7); tube([T((sx * 0.20, y + 0.01, 0.10)), T((sx * 0.20, y + 0.02, 0.0))], [0.062, 0.074], hoof, 7, round_ends=False)
        else:
            tube([T(q, False) for q in ((sx * 0.22, -0.66, 0.96), (sx * 0.24, -0.42, 0.62), (sx * 0.23, -0.60, 0.34), (sx * 0.22, -0.52, 0.10))], [0.17, 0.12, 0.07, 0.055], W, 7); tube([T((sx * 0.22, -0.50, 0.10), False), T((sx * 0.22, -0.47, 0.0), False)], [0.064, 0.076], hoof, 7, round_ends=False)
            s0 = T((sx * 0.20, 0.52, 0.86)); h = Vector((at[0] + sx * wheel[0], wheel[1], wheel[2])); mid = (s0 + h) / 2 + Vector((sx * 0.12, 0, -0.10)); tube([s0, mid, h - (h - mid).normalized() * 0.07], [0.12, 0.075, 0.055], W, 7); tube([h - (h - mid).normalized() * 0.08, h], [0.062, 0.07], hoof, 7, round_ends=False)
    # Neck and head; when she stands up her head stays level.
    n0 = T((0, 0.74, 1.12)); fw = Vector((-si, c, 0)); up = Vector((0, 0, 1)); side = Vector((c, si, 0)); n1 = n0 + (fw * 0.42 + up * 0.34 if stand else fw * 0.20 + up * 0.40)
    tube([n0 - (n1 - n0) * 0.3, (n0 + n1) / 2, n1], [0.24, 0.19, 0.155], K, 9); h2 = n1 + fw * 0.40 - up * 0.15
    tube([n1 - fw * 0.02 + up * 0.02, n1 + fw * 0.20 - up * 0.06, h2], [0.165, 0.13, 0.105], K, 9); tube([n1 + fw * 0.10 + up * 0.110, n1 + fw * 0.36 - up * 0.01], [0.05, 0.04], W, 7); tube([h2 - fw * 0.03, h2 + fw * 0.06 - up * 0.02], [0.112, 0.105], P, 9)
    def dot(p, k, m, seg=8, rings=5):
        o = ball((0, 0, 0), k, m, seg, rings)
        for v in o.data.vertices: v.co = p + side * v.co.x + fw * v.co.y + up * v.co.z
    for sx in (-1, 1):
        dot(h2 + fw * 0.145 + side * sx * 0.045 - up * 0.01, (0.018, 0.014, 0.022), eye, 6, 4); e = n1 + fw * 0.13 + side * sx * 0.125 + up * 0.045; dot(e, (0.030, 0.042, 0.042), W); dot(e + side * sx * 0.016 + fw * 0.012, (0.020, 0.028, 0.030), eye)
        q = n1 + side * sx * 0.13 + up * 0.08; tube([q, q + side * sx * 0.13 + up * 0.01, q + side * sx * 0.26 - up * 0.04], [0.035, 0.062, 0.018], K, 7, (1, 0.45)); dot(q + side * sx * 0.17 + fw * 0.035 - up * 0.01, (0.035, 0.008, 0.030), tag, 6, 4)
        tube([n1 + side * sx * 0.08 + up * 0.13, n1 + side * sx * 0.16 + up * 0.22, n1 + side * sx * 0.14 + up * 0.32], [0.030, 0.022, 0.008], H, 7)
    m0 = (n0 + n1) / 2; dot(m0 - up * 0.22 + fw * 0.05, (0.055, 0.055, 0.065), brass); dot(m0 - up * 0.145 + fw * 0.03, (0.05, 0.03, 0.03), strap)
    tube([T((0, -0.97, 1.18)), T((0.02, -1.10, 1.02)), T((0.05, -1.10, 0.62)), T((0.05, -1.08, 0.50))], [0.030, 0.024, 0.018, 0.016], W, 6); tube([T((0.05, -1.08, 0.52)), T((0.06, -1.07, 0.36)), T((0.06, -1.06, 0.26))], [0.030, 0.050, 0.010], K, 7)
    for o in PARTS[first:]:
        for v in o.data.vertices: v.co = Vector(at) + (v.co - Vector(at)) * k0

def straw(at, k, m, n=26, seed=3):
    r = random.Random(seed); ball(at, k, m, 10, 5)
    for _ in range(n): a = r.uniform(0, 6.28); d = r.uniform(0.3, 1.0); x, y = at[0] + math.cos(a) * d * k[0], at[1] + math.sin(a) * d * k[1]; z = at[2] + k[2] * math.sqrt(max(0, 1 - d * d)); b = r.uniform(0, 6.28); tube([(x, y, z), (x + 0.16 * math.cos(b), y + 0.16 * math.sin(b), z + r.uniform(0.02, 0.10))], [0.010, 0.006], m, 3, round_ends=False)

def koepont():
    """Cattle barge: three cows on their way to the meadow, with the farmer behind them."""
    tar = mat("tar", (0.13, 0.12, 0.11)); green = mat("green", (0.10, 0.30, 0.19)); cream = mat("cream", (0.86, 0.81, 0.66)); wood = mat("deckwood", (0.50, 0.38, 0.25)); rail = mat("rail", (0.62, 0.50, 0.34)); steel = mat("steel", (0.62, 0.64, 0.65)); hay = mat("hay", (0.82, 0.68, 0.30)); rope = mat("rope", (0.80, 0.70, 0.50)); zinc = mat("zinc", (0.58, 0.61, 0.62)); dark = mat("dark", (0.09, 0.09, 0.10))
    L, W, S = 4.0, 1.32, 0.44                                                # flat-bottomed, square ends that rise
    prof = [(-L, 0.40), (-L + 0.9, -0.16), (L - 1.2, -0.16), (L, 0.52)]
    v = [(sx * W, y, z) for y, z in prof for sx in (-1, 1)] + [(sx * W, y, S + (0.14 if abs(y) == L else 0)) for y, _ in prof for sx in (-1, 1)]
    obj("bottom", v, [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(3)] + [(2 * k + o, 2 * k + 2 + o, 2 * k + 10 + o, 2 * k + 8 + o) for k in range(3) for o in (0, 1)] + [(0, 1, 9, 8), (6, 7, 15, 14)], tar, smooth=10)
    for sx in (-1, 1): box((sx * (W + 0.02), 0, S - 0.05), (0.08, 2 * L - 1.2, 0.16), green, 0.02); box((sx * (W + 0.02), 0, S + 0.06), (0.12, 2 * L - 0.6, 0.05), cream, 0.01)
    for sy in (-1, 1): box((0, sy * (L - 0.02), S + 0.10), (2 * W + 0.12, 0.12, 0.10), cream, 0.02)
    for k in range(27): box((0, -L + 0.25 + k * 0.288, 0.26), (2 * W - 0.08, 0.27, 0.05), wood, 0)
    posts = [-2.35, -1.05, 0.25, 1.55, 2.85]
    for sx in (-1, 1):
        for y in posts: tube([(sx * (W - 0.06), y, 0.28), (sx * (W - 0.06), y, 1.42)], [0.045, 0.040], rail, 6, round_ends=False)
        for z in (0.72, 1.04, 1.36): tube([(sx * (W - 0.06), posts[0] - 0.1, z), (sx * (W - 0.06), 0.3, z + 0.012), (sx * (W - 0.06), posts[-1] + 0.1, z)], [0.034] * 3, rail, 5, round_ends=False)
    for y in (posts[0], posts[-1]):                                         # gates, tied with rope
        for z in (0.72, 1.04, 1.36): box((0, y, z), (2 * W - 0.16, 0.045, 0.10), rail, 0.008)
        box((0, y + 0.03, 1.04), (0.09, 0.03, 0.80), rail, 0.006, ("Y", 0.9)); loop((W - 0.08, y, 1.36), 0.07, 0.014, rope, 11)
    cow((-0.62, -1.15, 0.29), 0.10, seed=1); cow((0.60, -0.55, 0.29), -0.16, seed=5, dark=(0.34, 0.16, 0.08)); cow((-0.36, 1.35, 0.29), -0.30, seed=9)
    straw((0.62, 1.75, 0.30), (0.50, 0.72, 0.30), hay); straw((-0.55, -2.0, 0.29), (0.5, 0.26, 0.09), hay, 12, 8)
    box((0.0, 3.30, 0.42), (1.5, 0.42, 0.26), zinc, 0.03); box((0, 3.30, 0.545), (1.38, 0.32, 0.02), mat("water", (0.16, 0.28, 0.34)), 0)
    for x, h in ((-0.95, 0.52), (0.98, 0.52)): tube([(x, -2.78, 0.28), (x, -2.78, 0.66), (x, -2.78, 0.74), (x, -2.78, 0.84)], [0.15, 0.15, 0.10, 0.10], zinc, 12); tube([(x, -2.78, 0.84), (x, -2.78, 0.89)], [0.12, 0.12], steel, 12); [tube([(x + o * 0.14, -2.78, 0.62), (x + o * 0.21, -2.78, 0.68), (x + o * 0.13, -2.78, 0.76)], [0.012] * 3, steel, 5) for o in (-1, 1)]
    tube([(1.05, -3.35, 0.28), (1.08, -3.30, 1.75)], [0.022, 0.020], rail, 6); [tube([(1.08 + o, -3.30, 1.70), (1.08 + o * 1.3, -3.28, 2.02)], [0.010, 0.006], steel, 4) for o in (-0.07, 0, 0.07)]; tube([(0.98, -3.30, 1.71), (1.18, -3.30, 1.71)], [0.012] * 2, steel, 4)
    outboard(-L - 0.03, 0.56, 1.0, (0.86, 0.72, 0.20), (0.14, 0.24, 0.16), 0.75)
    for sx in (-1, 1):
        for y in (-2.9, 0.2, 2.6): loop((sx * (W + 0.11), y, 0.30), 0.20, 0.075, dark, 11, "yz", seg=5)
        cleat(sx * (W - 0.12), 3.72, S + 0.12, steel)
    coil((0.85, 3.55, 0.30), rope, 0.17, 4)

def berta():
    """A stolen boat with a cow at the wheel."""
    red = mat("red", (0.72, 0.13, 0.10)); cream = mat("cream", (0.90, 0.86, 0.74)); teak = mat("teak", (0.58, 0.38, 0.21)); rope = mat("rope", (0.80, 0.70, 0.50)); steel = mat("steel", (0.72, 0.74, 0.75)); dark = mat("dark", (0.08, 0.08, 0.09)); hay = mat("hay", (0.82, 0.68, 0.30)); glass = mat("shades", (0.05, 0.05, 0.07)); zinc = mat("zinc", (0.58, 0.61, 0.62)); yellow = mat("yellow", (0.95, 0.72, 0.12))
    shell(5.2, 1.02, 0.62, 0.36, [mat("low", (0.10, 0.16, 0.24)), red, cream, teak], 0.16, 0.55, -0.18, 0.045, 0.08, 2.1, rimmat=teak)
    for k in range(5): box((0, -2.0 + k * 0.62, 0.10), (1.45, 0.56, 0.03), teak, 0.008)
    box((0, 0.42, 0.55), (0.62, 0.34, 0.92), cream, 0.05); box((0, 0.44, 1.03), (0.72, 0.42, 0.06), teak, 0.02); box((0, 0.60, 1.22), (0.70, 0.03, 0.34), mat("glass", (0.42, 0.58, 0.64)), 0.01, ("X", -0.35)); box((0, 0.235, 0.86), (0.40, 0.03, 0.16), dark, 0.01)
    loop((0, 0.12, 1.12), 0.25, 0.024, dark, 19, "xz", 0.35); [tube([(0, 0.12, 1.12), (0.25 * math.cos(a), 0.12 - 0.25 * math.sin(a) * 0.34, 1.12 + 0.25 * math.sin(a) * 0.94)], [0.013] * 2, steel, 5) for a in (0.5, 2.6, 4.7)]; tube([(0, 0.24, 1.06), (0, 0.12, 1.12)], [0.03, 0.04], steel, 7)
    cow((0, -0.50, 0.12), 0.0, False, wheel=(0.22, 0.10, 1.20), seed=5, k0=0.84)
    outboard(-2.57, 0.60, 1.05, (0.95, 0.72, 0.12), (0.12, 0.13, 0.15), 0.0)
    straw((0, 1.55, 0.42), (0.46, 0.62, 0.42), hay, 34); straw((-0.52, -1.75, 0.13), (0.30, 0.35, 0.20), hay, 14, 7)
    for x in (0.42, 0.68): tube([(x, -1.95, 0.12), (x, -1.95, 0.46), (x, -1.95, 0.53), (x, -1.95, 0.62)], [0.12, 0.12, 0.08, 0.08], zinc, 11); tube([(x, -1.95, 0.62), (x, -1.95, 0.66)], [0.095] * 2, steel, 11)
    for sx in (-1, 1):
        for y in (-1.6, 0.1): loop((sx * 1.08, y, 0.36), 0.19, 0.07, dark, 12, "yz", seg=6)
        for k in range(3): box((sx * 1.005, -1.05 + k * 0.38, 0.50), (0.05, 0.24, 0.05), yellow, 0.01)
        cleat(sx * 0.60, 1.75, 0.80, steel)
    tube([(-0.80, -2.35, 0.60), (-0.86, -2.60, 1.90)], [0.018, 0.012], teak, 6)
    for k, c in enumerate([(0.13, 0.25, 0.52), (0.93, 0.92, 0.88), (0.72, 0.12, 0.13)]): box((-0.88, -2.88, 1.42 + k * 0.13), (0.012, 0.56, 0.13), mat("f%d" % k, c), 0)


def boat():
    hull(); outboard(-2.03, 0.62, 1.0, tiller=0.66); wood = MATS["wood"]
    box((0, -1.2, 0.36), (1.50, 0.42, 0.05), wood, 0.012); box((0, 0.35, 0.36), (1.56, 0.34, 0.05), wood, 0.012)
    box((0, -0.4, 0.05), (1.0, 2.9, 0.03), wood, 0.008); box((0, 1.65, 0.56), (0.85, 0.5, 0.04), wood, 0.01)
    mat("bottle", (0.10, 0.42, 0.20), 0.12); mat("mesh", (0.90, 0.87, 0.80), 0.9)
    # Crate with bottles, jerrycan, cool box, rope, car tyres as fenders and a flag.
    krat(0.0, -0.2, 0.065)
    box((-0.42, -0.75, 0.25), (0.20, 0.34, 0.38), mat("can", (0.72, 0.10, 0.08), 0.4), 0.04); tube([(-0.42, -0.86, 0.47), (-0.42, -0.64, 0.47)], [0.02, 0.02], MATS["can"], 6)
    box((-0.35, 0.85, 0.22), (0.38, 0.52, 0.32), mat("coolbox", (0.16, 0.40, 0.66), 0.5), 0.03); box((-0.35, 0.85, 0.41), (0.40, 0.54, 0.07), MATS["mesh"], 0.02)
    rope = mat("rope", (0.72, 0.60, 0.40), 0.95); pts = [(0.25 + (0.17 - k * 0.0012) * math.cos(k * 0.45), 1.05 + (0.17 - k * 0.0012) * math.sin(k * 0.45), 0.09 + k * 0.0011) for k in range(70)]; tube(pts, [0.02] * 70, rope, 5)
    tyre = mat("tyre", (0.07, 0.07, 0.075), 0.9)
    for sx in (-1, 1):
        for y in (-0.75, 0.55):
            pts = [(sx * 0.955, y + 0.19 * math.cos(a), 0.36 + 0.19 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 19)]; tube(pts, [0.065] * 19, tyre, 8, round_ends=False)
            tube([(sx * 0.95, y, 0.53), (sx * 0.88, y, 0.63)], [0.014, 0.014], rope, 5)
    for sx in (-1, 1):    # oars on the thwarts
        tube([(sx * 0.66, -0.75, 0.43), (sx * 0.60, 1.35, 0.60)], [0.022, 0.02], wood, 6); box((sx * 0.585, 1.62, 0.625), (0.13, 0.55, 0.02), wood, 0.008)
    tube([(-0.62, -1.9, 0.55), (-0.66, -2.05, 1.75)], [0.018, 0.013], wood, 6);
    v, uvs = [], []; c = 9
    for z in range(4):
        for k in range(c): v.append((-0.66 + 0.05 * math.sin(k * 0.9), -2.05 - k * 0.085, 1.30 + z * 0.14 - 0.012 * k)); uvs.append((k / 8, z / 3))
    f = [(z * c + k, z * c + k + 1, (z + 1) * c + k + 1, (z + 1) * c + k) for z in range(3) for k in range(c - 1)]
    fl = [mat("fl_b", (0.13, 0.25, 0.52), 0.9), mat("fl_w", (0.93, 0.92, 0.88), 0.9), mat("fl_r", (0.72, 0.12, 0.13), 0.9)]
    for m in fl: m.use_backface_culling = False
    group("flag", (-0.66, -2.05, 1.5), lambda: obj("flag", v, f, None, mats=fl, idx=[z for z in range(3) for _ in range(c - 1)], uvs=uvs, smooth=80))

# ---------------------------------------------------------------- where you tinker: the longer you are at it, the better the place
# Seen from +x. The boat lies along y on the trestles, 0.85 m up. Groups extra1..4 appear with the stars of the story.
def bok(y, z, m, w=1.0):
    """Trestle."""
    box((0, y, z - 0.05), (w * 2, 0.10, 0.10), m, 0.01)
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx * w * 0.78, y, z - 0.08), (sx * w * 0.88, y + sy * 0.30, 0)], [0.04, 0.04], m, 5)
        box((sx * w * 0.84, y, z * 0.42), (0.04, 0.42, 0.06), m, 0.005)

def blik(x, y, z, m, dark, r=0.11, h=0.22): tube([(x, y, z), (x, y, z + h)], [r, r], m, 10, round_ends=False); tube([(x, y, z + h), (x, y, z + h + 0.012)], [r * 0.88] * 2, dark, 10, round_ends=False)

def plaat(c, s, m): box(c, s, m, 0.0)

def lampjes(P, n, sag, cord, bulbs):
    for a, b in zip(P, P[1:]):
        a = Vector(a); b = Vector(b); q = [a.lerp(b, k / n) - Vector((0, 0, sag * 4 * (k / n) * (1 - k / n))) for k in range(n + 1)]; tube(q, [0.012] * (n + 1), cord, 4)
        for k in range(1, n): ball(q[k] - Vector((0, 0, 0.07)), 0.055, bulbs[k % len(bulbs)], 7, 5)

def werk_bos():
    """A clearing in the wood: two logs, a toolbox and good intentions."""
    bark = mat("bark", (0.30, 0.22, 0.15)); cut = mat("cut", (0.72, 0.55, 0.34)); green = mat("green", (0.24, 0.34, 0.14)); fern = mat("fern", (0.20, 0.42, 0.14)); red = mat("red", (0.72, 0.12, 0.09)); dark = mat("dark", (0.10, 0.10, 0.11)); steel = mat("steel", (0.58, 0.60, 0.62)); tarp = mat("tarp", (0.16, 0.36, 0.62)); rope = mat("rope", (0.74, 0.62, 0.42)); stone = mat("stone", (0.42, 0.42, 0.40)); fire = mat("fire", (1.0, 0.55, 0.10)); core = mat("core", (1.0, 0.88, 0.35)); soil = mat("soil", (0.30, 0.22, 0.14)); wood = mat("wood", (0.52, 0.37, 0.22)); mush = mat("mush", (0.80, 0.16, 0.10)); white = mat("white", (0.93, 0.91, 0.86)); check = mat("check", (0.62, 0.30, 0.14))
    v = [(0, 0, 0.012)]; n = 26                                                   # trodden earth
    for k in range(n): a = k * math.tau / n; r = 2.6 + 0.32 * math.sin(a * 3 + 1) + 0.20 * math.sin(a * 5); v.append((math.cos(a) * r, math.sin(a) * r * 1.25, 0.012))
    obj("soil", v, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)], soil)
    for y in (-0.55, 0.55):                                                       # two stumps carry the plank
        tube([(0, y, 0), (0, y, 0.10), (0, y, 0.66)], [0.30, 0.24, 0.22], bark, 12, round_ends=False, jitter=0.10); tube([(0, y, 0.66), (0, y, 0.68)], [0.21, 0.21], cut, 12, round_ends=False)
    tube([(-1.5, -2.6, 0.22), (-1.7, -0.6, 0.24), (-1.6, 1.4, 0.20)], [0.22, 0.24, 0.20], bark, 10, jitter=0.10)      # to sit on
    for y in (-2.62, 1.42): tube([(-1.6, y, 0.21), (-1.6, y + (0.02 if y > 0 else -0.02), 0.21)], [0.20] * 2, cut, 10, round_ends=False)
    box((0.95, -1.30, 0.16), (0.30, 0.55, 0.24), red, 0.02); tube([(0.95, -1.46, 0.28), (0.95, -1.40, 0.38), (0.95, -1.20, 0.38), (0.95, -1.14, 0.28)], [0.014] * 4, steel, 5)        # toolbox
    tube([(0.80, -0.55, 0.03), (0.98, -0.15, 0.03)], [0.02, 0.02], wood, 6); box((1.0, -0.10, 0.04), (0.20, 0.07, 0.06), dark, 0.006, ("Z", 0.42))                                   # hammer
    box((0.75, 0.95, 0.02), (0.13, 0.62, 0.006), steel, 0.0, ("Z", 0.7)); box((0.98, 1.24, 0.03), (0.13, 0.16, 0.04), wood, 0.008, ("Z", 0.7))                                       # saw
    for k in range(9): a = k * 2.4; tube([(0.4 + 0.35 * math.cos(a), 0.2 + 0.7 * math.sin(a), 0.03), (0.46 + 0.35 * math.cos(a), 0.28 + 0.7 * math.sin(a), 0.05)], [0.02, 0.012], cut, 4)
    for x, y, k in ((-2.7, -3.6, 1.0), (-3.0, 2.6, 1.2), (-2.2, 3.9, 0.9), (1.3, -3.6, 0.8), (-3.4, -0.9, 1.1), (1.6, 3.0, 0.7), (-2.4, -5.0, 1.2), (-2.6, 5.2, 1.1)):                 # ferns
        f_, v_ = [], []
        for i in range(9):
            a = i * 0.70; d = Vector((math.cos(a), math.sin(a), 0)); w = Vector((-math.sin(a), math.cos(a), 0)) * 0.10 * k; c = Vector((x, y, 0)); b = len(v_)
            for t, h, q in ((0, 0, 0.5), (0.35, 0.52, 1.0), (0.75, 0.55, 0.8), (1.05, 0.28, 0.1)): v_ += [c + d * t * k + Vector((0, 0, h * k)) - w * q, c + d * t * k + Vector((0, 0, h * k)) + w * q]
            for j in range(3): r = (b + j * 2, b + j * 2 + 1, b + j * 2 + 3, b + j * 2 + 2); f_ += [r]
        obj("fern", v_ + [(p[0], p[1], p[2] - 0.006) for p in v_], f_ + [tuple(len(v_) + i for i in q[::-1]) for q in f_], fern, smooth=60)
    for x, y in ((-1.15, 1.75), (-1.05, 1.95), (-1.30, 1.98)): tube([(x, y, 0), (x, y, 0.13)], [0.025, 0.022], white, 6); ball((x, y, 0.13), (0.085, 0.085, 0.07), mush, 9, 6, 0.0)
    def one():                                                                    # fire with a kettle
        for k in range(9): a = k * math.tau / 9; ball((-0.2 + 0.42 * math.cos(a), -3.0 + 0.42 * math.sin(a), 0.06), (0.13, 0.11, 0.10), stone, 7, 5)
        for a in (0.3, 1.4, 2.5): tube([(-0.2 - 0.32 * math.cos(a), -3.0 - 0.32 * math.sin(a), 0.07), (-0.2 + 0.32 * math.cos(a), -3.0 + 0.32 * math.sin(a), 0.13)], [0.05, 0.045], bark, 6)
        for k in range(5): a = k * 1.26; tube([(-0.2 + 0.10 * math.cos(a), -3.0 + 0.10 * math.sin(a), 0.10), (-0.2 + 0.12 * math.cos(a + 0.5), -3.0 + 0.12 * math.sin(a + 0.5), 0.32), (-0.2, -3.0 + 0.04 * math.sin(a), 0.52 + 0.08 * math.sin(k * 2))], [0.09, 0.06, 0.008], fire if k % 2 else core, 6)
        for k in range(3): a = k * 2.09 + 0.5; tube([(-0.2 + 0.62 * math.cos(a), -3.0 + 0.62 * math.sin(a), 0), (-0.2, -3.0, 1.45)], [0.025, 0.02], bark, 5)
        tube([(-0.2, -3.0, 1.42), (-0.2, -3.0, 0.98)], [0.008] * 2, dark, 4); ball((-0.2, -3.0, 0.82), (0.17, 0.17, 0.15), dark, 12, 8); tube([(-0.2, -2.84, 0.82), (-0.2, -2.70, 0.93)], [0.035, 0.018], dark, 6)
    group("extra1", (0, 0, 0), one)
    def two():                                                                    # tarpaulin between the trees
        rows = []
        for i in range(7):
            u = i / 6; rows.append([(-2.5 + 2.6 * u, -2.3 + 4.6 * w, 2.35 + 0.75 * math.sin(math.pi * min(u * 1.1, 1.0)) - 0.22 * math.sin(math.pi * w) - 0.25 * u) for w in [k / 6 for k in range(7)]])
        canvas("tarp", rows, tarp)
        for x, y, z in ((0.1, -2.3, 2.3), (0.1, 2.3, 2.3)): tube([(x, y, z), (x + 0.02, y, 0)], [0.035, 0.045], bark, 6); tube([(x, y, z), (x + 1.0, y * 1.25, 0.05)], [0.010] * 2, rope, 4)
        for y in (-2.3, 2.3): tube([(-2.5, y, 2.35), (-3.3, y * 1.2, 2.9)], [0.010] * 2, rope, 4)
    group("extra2", (0, 0, 0), two)
    def three():                                                                  # crate of beer, cool box and a hunting chair
        for s in (-1, 1): box((-0.75 + s * 0.17, 2.55, 0.17), (0.03, 0.48, 0.30), mat("krat", (0.88, 0.62, 0.10)), 0.004); box((-0.75, 2.55 + s * 0.23, 0.17), (0.36, 0.03, 0.30), mat("krat"), 0.004)
        box((-0.75, 2.55, 0.05), (0.34, 0.46, 0.04), mat("krat"), 0.0)
        for i in range(3):
            for j in range(4): bottle(-0.86 + i * 0.11, 2.38 + j * 0.115, 0.08, green, white)
        box((-1.0, 3.35, 0.45), (0.50, 0.55, 0.05), check, 0.01); box((-1.26, 3.35, 0.78), (0.05, 0.55, 0.62), check, 0.01, ("Y", -0.18))
        for sy in (-1, 1): tube([(-1.24, 3.35 + sy * 0.28, 0), (-0.76, 3.35 + sy * 0.28, 0.46)], [0.018] * 2, steel, 5); tube([(-0.76, 3.35 + sy * 0.28, 0), (-1.24, 3.35 + sy * 0.28, 0.46), (-1.34, 3.35 + sy * 0.28, 1.08)], [0.018] * 3, steel, 5)
    group("extra3", (0, 0, 0), three)
    def four(): lampjes([(-3.0, -4.6, 2.9), (-2.7, 0, 3.1), (-3.0, 4.6, 2.9)], 11, 0.35, dark, [core, fire, white, red])
    group("extra4", (0, 0, 0), four)

def werk_gras():
    """A patch of grass by the water: two crates, a plank and a towel."""
    kr = mat("krat", (0.66, 0.43, 0.07)); wood = mat("wood", (0.58, 0.44, 0.28)); dark = mat("dark", (0.10, 0.10, 0.11)); red = mat("red", (0.56, 0.09, 0.07)); white = mat("white", (0.93, 0.92, 0.88)); blue = mat("blue", (0.15, 0.36, 0.62)); green = mat("green", (0.24, 0.40, 0.14)); steel = mat("steel", (0.62, 0.64, 0.66)); rope = mat("rope", (0.78, 0.68, 0.46)); core = mat("core", (1.0, 0.75, 0.25), 0.5); yellow = mat("yellow", (0.95, 0.78, 0.18)); stone = mat("stone", (0.44, 0.43, 0.41)); bark = mat("bark", (0.30, 0.22, 0.15))
    def krat(x, y, z):
        for s in (-1, 1): box((x + s * 0.19, y, z + 0.16), (0.03, 0.52, 0.32), kr, 0.004); box((x, y + s * 0.25, z + 0.16), (0.40, 0.03, 0.32), kr, 0.004)
        box((x, y, z + 0.02), (0.38, 0.50, 0.03), kr, 0.0)
    for y in (-0.55, 0.55): krat(0, y, 0); krat(0, y, 0.33)
    for k in range(150):                                                         # tufts
        a = k * 2.39996; r = 1.0 + 0.36 * math.sqrt(k * 3.0); x, y = math.cos(a) * r, math.sin(a) * r; h = 0.10 + 0.07 * (k % 4) / 3
        v = []
        for j in range(4): b = j * 1.7 + k; v += [(x + 0.05 * math.cos(b), y + 0.05 * math.sin(b), 0), (x + 0.05 * math.cos(b + 0.7), y + 0.05 * math.sin(b + 0.7), 0), (x + 0.13 * math.cos(b), y + 0.13 * math.sin(b), h)]
        obj("tuft", v, [(3 * j + q, 3 * j + (q + 1) % 3, 3 * j + (q + 2) % 3) for j in range(4) for q in (0,)] + [(3 * j + 2, 3 * j + 1, 3 * j) for j in range(4)], green)
    for k in range(5): box((-1.75, -1.0 + k * 0.42, 0.016), (0.85, 0.42, 0.012), (red, white, blue)[k % 3], 0.0)          # towel
    box((0.95, -1.05, 0.12), (0.26, 0.48, 0.22), red, 0.02); tube([(0.95, -1.2, 0.23), (0.95, -1.15, 0.32), (0.95, -0.95, 0.32), (0.95, -0.9, 0.23)], [0.013] * 4, steel, 5)
    tube([(0.85, 0.9 + 0.17 * math.cos(k * 0.5), 0.04 + 0.002 * k) if False else (0.85 + 0.17 * math.sin(k * 0.5), 0.9 + 0.17 * math.cos(k * 0.5), 0.03 + 0.002 * k) for k in range(38)], [0.016] * 38, rope, 5)
    def one():
        for k in range(9): a = k * math.tau / 9; ball((-0.2 + 0.42 * math.cos(a), -3.0 + 0.42 * math.sin(a), 0.06), (0.13, 0.11, 0.10), stone, 7, 5)
        for a in (0.3, 1.4, 2.5): tube([(-0.2 - 0.32 * math.cos(a), -3.0 - 0.32 * math.sin(a), 0.07), (-0.2 + 0.32 * math.cos(a), -3.0 + 0.32 * math.sin(a), 0.13)], [0.05, 0.045], bark, 6)
        for k in range(5): a = k * 1.26; tube([(-0.2 + 0.10 * math.cos(a), -3.0 + 0.10 * math.sin(a), 0.10), (-0.2 + 0.12 * math.cos(a + 0.5), -3.0 + 0.12 * math.sin(a + 0.5), 0.32), (-0.2, -3.0, 0.55)], [0.09, 0.06, 0.008], core, 6)
    group("extra1", (0, 0, 0), one)
    def two():
        tube([(-1.9, 0.1, 0), (-1.9, 0.1, 2.5)], [0.03, 0.025], white, 8)
        for k in range(8): a, b = k * math.tau / 8, (k + 1) * math.tau / 8; q = [(-1.9, 0.1, 2.62), (-1.9 + 1.5 * math.cos(a), 0.1 + 1.5 * math.sin(a), 2.05), (-1.9 + 1.5 * math.cos(b), 0.1 + 1.5 * math.sin(b), 2.05)]; obj("parasol", q + [(x, y, z - 0.012) for x, y, z in q], [(0, 1, 2), (5, 4, 3)], red if k % 2 else white)
    group("extra2", (0, 0, 0), two)
    def three():
        krat(-0.8, 2.4, 0)
        for i in range(3):
            for j in range(4): bottle(-0.91 + i * 0.11, 2.23 + j * 0.115, 0.05, green, white)
        box((-1.35, 3.1, 0.42), (0.50, 0.55, 0.05), blue, 0.01); box((-1.61, 3.1, 0.76), (0.05, 0.55, 0.62), blue, 0.01, ("Y", -0.18))
        for sy in (-1, 1): tube([(-1.59, 3.1 + sy * 0.28, 0), (-1.11, 3.1 + sy * 0.28, 0.43)], [0.018] * 2, steel, 5); tube([(-1.11, 3.1 + sy * 0.28, 0), (-1.59, 3.1 + sy * 0.28, 0.43)], [0.018] * 2, steel, 5)
    group("extra3", (0, 0, 0), three)
    def four():
        for y in (-3.8, 3.8): tube([(-2.6, y, 0), (-2.6, y, 2.6)], [0.04, 0.035], wood, 6)
        lampjes([(-2.6, -3.8, 2.55), (-2.6, 0, 2.7), (-2.6, 3.8, 2.55)], 11, 0.35, dark, [core, red, white, yellow])
    group("extra4", (0, 0, 0), four)

def werk_hok():
    """A small shed with the doors open: the tube, the pump and forty years of rope."""
    tar = mat("tar", (0.17, 0.14, 0.12)); red = mat("rood", (0.46, 0.13, 0.09)); beam = mat("beam", (0.40, 0.28, 0.18)); floor = mat("floor", (0.50, 0.39, 0.27)); inner = mat("inner", (0.52, 0.38, 0.25)); inner2 = mat("inner2", (0.46, 0.33, 0.21)); white = mat("white", (0.92, 0.91, 0.87)); dark = mat("dark", (0.10, 0.10, 0.11)); steel = mat("steel", (0.62, 0.64, 0.66)); rope = mat("rope", (0.78, 0.68, 0.46)); blue = mat("blue", (0.15, 0.36, 0.62)); yellow = mat("yellow", (0.95, 0.78, 0.18)); warm = mat("warm", (1.0, 0.85, 0.55), 0.5); green = mat("green", (0.20, 0.40, 0.25)); orange = mat("orange", (0.92, 0.42, 0.10)); roof = mat("roof", (0.52, 0.26, 0.18)); r2 = mat("rubber", (0.13, 0.13, 0.14))
    W, L, H = 1.7, 2.1, 2.15
    for k in range(14): box((-W + (k + 0.5) * 2 * W / 14, 0, -0.03), (2 * W / 14 - 0.012, 2 * L, 0.07), floor, 0.0)
    for k in range(17): y = -L + (k + 0.5) * 2 * L / 17; box((-W, y, H / 2), (0.05, 2 * L / 17 - 0.012, H), inner if k % 3 else inner2, 0.0)
    plaat((-W - 0.04, 0, H / 2), (0.04, 2 * L, H), red)
    for s in (-1, 1):
        for k in range(11):
            x = -W + (k + 0.5) * 2 * W / 11; box((x, s * L, H / 2), (2 * W / 11 - 0.012, 0.05, H), inner if k % 3 else inner2, 0.0); box((x, s * (L + 0.04), H / 2), (2 * W / 11 - 0.012, 0.04, H), red, 0.0)
        box((W, s * L, H / 2), (0.12, 0.12, H), white, 0.0)
        # The door stands open against the outside.
        for k in range(5): box((W + 0.03, s * (L + 0.16 + k * 0.19), 1.0), (0.05, 0.178, 1.95), red, 0.0)
        for z in (0.35, 1.7): box((W + 0.07, s * (L + 0.54), z), (0.04, 0.95, 0.10), white, 0.0)
        box((W + 0.07, s * (L + 0.54), 1.02), (0.04, 1.55, 0.09), white, 0.0, ("X", s * 0.98))
        v = [(-W - 0.3, 0, H + 1.12), (W + 0.35, 0, H + 1.12), (W + 0.35, s * (L + 0.35), H - 0.12), (-W - 0.3, s * (L + 0.35), H - 0.12)]; v += [(a, b, c + 0.09) for a, b, c in v]; obj("dak", v, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], roof)
        for k in range(1, 9): t = k / 9; box((0.02, s * (L + 0.35) * t, H + 1.23 - 1.24 * t), (2 * W + 0.65, 0.035, 0.03), roof, 0.0, ("X", -s * 0.47))
    obj("gevel", [(-W, -L, H), (-W, L, H), (-W, 0, H + 1.1)], [(0, 1, 2), (2, 1, 0)], inner); box((W, 0, H), (0.12, 2 * L, 0.12), white, 0.0)
    box((-1.42, 0.0, 1.55), (0.42, 3.4, 0.04), beam, 0.004)                       # shelf with old friends
    for k, m in enumerate((blue, yellow, green, white, orange)): blik(-1.42, -1.45 + k * 0.27, 1.57, m, dark, 0.09, 0.18)
    ball((-1.42, 0.35, 1.72), 0.15, orange, 12, 8); ball((-1.42, 0.75, 1.72), (0.14, 0.14, 0.17), white, 12, 8); ball((-1.42, 1.15, 1.70), (0.13, 0.13, 0.15), orange, 12, 8)
    for y in (-1.5, -1.2, 1.45): tube([(-W + 0.10, y + 0.17 * math.cos(k * 0.5), 1.15 + 0.22 * math.sin(k * 0.5)) for k in range(38)], [0.020] * 38, rope if y > 0 or y < -1.4 else blue, 5)
    box((-0.95, 1.65, 0.05), (0.26, 0.34, 0.05), dark, 0.01); tube([(-0.95, 1.65, 0.05), (-0.95, 1.65, 0.62)], [0.055, 0.05], blue, 10); tube([(-0.95, 1.65, 0.62), (-0.95, 1.65, 0.92)], [0.014] * 2, steel, 6); tube([(-0.95, 1.47, 0.92), (-0.95, 1.83, 0.92)], [0.022] * 2, dark, 6)     # pump
    tube([(-0.95, 1.58, 0.10), (-0.6, 1.2, 0.03), (-0.2, 1.35, 0.03), (0.1, 0.9, 0.15)], [0.018] * 4, r2, 6)
    for y in (-0.45, 0.45): box((0, y, 0.16), (0.95, 0.10, 0.32), beam, 0.01)
    for x, y, a in ((-1.45, -1.75, 0.10), (-1.3, -1.85, 0.05)): tube([(x, y, 0.05), (x - 0.12, y + a, 1.95)], [0.026, 0.022], beam, 6); box((x - 0.01, y, 0.25), (0.16, 0.03, 0.5), white, 0.01)
    box((-1.35, 0.95, 0.24), (0.50, 0.70, 0.46), beam, 0.01); tube([(-1.35, 0.95, 0.48), (-1.35, 0.95, 0.60)], [0.30, 0.30], r2, 16)
    def one():
        box((-1.42, 1.45, 1.70), (0.16, 0.36, 0.22), blue, 0.03); [tube([(-1.335, 1.45 + o, 1.69), (-1.325, 1.45 + o, 1.69)], [0.07, 0.065], dark, 10, round_ends=False) for o in (-0.09, 0.09)]
    group("extra1", (0, 0, 0), one)
    def two():
        for s in (-1, 1): box((W - 0.25, s * 1.55, 0.44), (0.42, 0.42, 0.05), beam, 0.01); [tube([(W - 0.25 + a * 0.16, s * 1.55 + b * 0.16, 0.42), (W - 0.25 + a * 0.2, s * 1.55 + b * 0.2, 0)], [0.022] * 2, beam, 5) for a in (-1, 1) for b in (-1, 1)]
    group("extra2", (0, 0, 0), two)
    def three():
        box((-1.35, -0.45, 0.42), (0.52, 0.55, 0.82), white, 0.04); box((-1.07, -0.25, 0.52), (0.03, 0.03, 0.30), steel, 0.005); plaat((-1.085, -0.52, 0.62), (0.01, 0.16, 0.14), yellow)
    group("extra3", (0, 0, 0), three)
    def four(): lampjes([(W + 0.12, -L, H + 0.02), (W + 0.12, 0, H + 0.12), (W + 0.12, L, H + 0.02)], 9, 0.10, dark, [warm, mat("lred", (0.9, 0.2, 0.1), 0.5), yellow])
    group("extra4", (0, 0, 0), four)

def werk_winkel():
    """The water sports shop: boards on the wall, wetsuits on a rail, and a boy who calls everything sick."""
    fl = mat("fl", (0.54, 0.42, 0.29)); fl2 = mat("fl2", (0.49, 0.38, 0.26)); wall = mat("wall", (0.90, 0.91, 0.90)); teal = mat("teal", (0.05, 0.34, 0.38)); orange = mat("orange", (0.95, 0.45, 0.10)); dark = mat("dark", (0.09, 0.10, 0.11)); steel = mat("steel", (0.62, 0.64, 0.66)); white = mat("white", (0.95, 0.95, 0.94)); yellow = mat("yellow", (0.98, 0.80, 0.15)); pink = mat("pink", (0.90, 0.22, 0.45)); lime = mat("lime", (0.55, 0.78, 0.15)); blue = mat("blue", (0.12, 0.35, 0.75)); warm = mat("warm", (1.0, 0.95, 0.85), 0.4); wood = mat("wood", (0.58, 0.42, 0.26)); glass = mat("pane", (0.55, 0.78, 0.86)); gold = mat("gold", (0.85, 0.62, 0.20), 0.3)
    W, L, H = 2.4, 4.3, 3.2; C = [orange, blue, lime, pink, yellow, white, teal]
    for k in range(18): box((-W + (k + 0.5) * 2 * W / 18, 0, -0.03), (2 * W / 18 - 0.01, 2 * L, 0.07), fl if k % 3 else fl2, 0.0)
    plaat((-W, 0, H / 2), (0.10, 2 * L, H), wall); plaat((-W + 0.06, 0, 2.86), (0.03, 2 * L, 0.34), teal)
    for s in (-1, 1):
        plaat((0, s * L, 0.35), (2 * W, 0.10, 0.70), teal); plaat((0, s * L, 1.85), (2 * W, 0.03, 2.3), glass); plaat((0, s * L, H - 0.1), (2 * W, 0.10, 0.25), teal)
        for x in (-W, 0, W): box((x, s * L, H / 2), (0.09, 0.12, H), white, 0.0)
    plaat((0.1, 0, H + 0.08), (2 * W + 0.7, 2 * L + 0.4, 0.16), dark); box((W + 0.42, 0, H - 0.02), (0.12, 2 * L + 0.4, 0.62), teal, 0.0); box((W + 0.49, 0, H - 0.29), (0.03, 2 * L + 0.4, 0.06), orange, 0.0)
    def board(x, y, z, l, w, a, b, fins=True):                                     # stands against the wall, seen from +x
        n = 14; v = []
        for sx in (0, 0.035):
            for k in range(n): t = k * math.tau / n; cy, cz = math.cos(t), math.sin(t); v.append((x + sx + 0.05 * abs(cz) ** 3, y + w / 2 * math.copysign(abs(cy) ** 0.6, cy), z + l / 2 * math.copysign(abs(cz) ** 0.75, cz)))
        obj("board", v, [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], a, smooth=40)
        for s in (-1, 1): box((x + 0.05, y, z + s * l * 0.17), (0.05, w * 0.72, 0.13), b, 0.015)
        box((x + 0.043, y, z), (0.012, w * 0.30, l * 0.12), b, 0.0)
    for k in range(7): board(-W + 0.10, -3.5 + k * 0.62, 1.72, 1.38, 0.43, C[k], dark if k % 2 else C[(k + 3) % 7])
    for r in range(2):
        for k in range(3): board(-W + 0.10, 1.35 + k * 0.72, 1.05 + r * 1.05, 0.90, 0.52, C[(k * 2 + r + 1) % 7], dark)
    box((-W + 0.24, -1.6, 0.94), (0.30, 4.6, 0.05), wood, 0.005); box((-W + 0.24, 2.05, 0.48), (0.30, 2.4, 0.05), wood, 0.005)
    for k in range(9): box((-W + 0.24, -3.6 + k * 0.5, 1.02 - 0.55), (0.26, 0.34, 0.20 + 0.05 * (k % 3)), C[(k * 3) % 7], 0.01)
    box((-W + 0.24, -1.6, 0.35), (0.34, 4.6, 0.05), wood, 0.005)
    for y0 in (3.25,):                                                             # rail with wetsuits
        for s in (-1, 1): tube([(-1.2, y0 + s * 0.85, 0), (-1.2, y0 + s * 0.85, 1.75)], [0.025] * 2, steel, 6); box((-1.2, y0 + s * 0.85, 0.02), (0.5, 0.05, 0.04), steel, 0.0)
        tube([(-1.2, y0 - 0.85, 1.75), (-1.2, y0 + 0.85, 1.75)], [0.022] * 2, steel, 6)
        for k in range(7):
            y = y0 - 0.70 + k * 0.23; c = C[(k * 2 + 1) % 7]; box((-1.2, y, 1.30), (0.42, 0.07, 0.62), dark, 0.03); [box((-1.2 + s * 0.25, y, 1.32), (0.12, 0.06, 0.55), c, 0.025, ("Y", s * 0.12)) for s in (-1, 1)]; [box((-1.2 + s * 0.11, y, 0.68), (0.16, 0.065, 0.68), dark, 0.025) for s in (-1, 1)]
    box((-1.0, -3.35, 0.48), (0.65, 1.25, 0.96), teal, 0.02); box((-1.0, -3.35, 0.99), (0.80, 1.40, 0.06), wood, 0.01); box((-0.95, -3.05, 1.17), (0.28, 0.32, 0.30), dark, 0.02); box((-0.95, -3.6, 1.05), (0.16, 0.24, 0.05), white, 0.005)
    tube([(0, 0, 0), (0, 0, 0.04)], [0.75, 0.72], dark, 24, round_ends=False)     # the stand in the middle
    for y in (-0.5, 0.5): box((0, y, 0.36), (0.12, 0.10, 0.70), steel, 0.01); box((0, y, 0.71), (0.40, 0.14, 0.05), dark, 0.01)
    for y in (-2.9, 0, 2.9):
        for x in (-1.2, 1.0): tube([(x, y, H), (x, y, H - 0.2)], [0.08, 0.10], dark, 10); tube([(x, y, H - 0.21), (x, y, H - 0.23)], [0.085] * 2, warm, 10, round_ends=False)
    def one():
        for k in range(4): box((1.55, -3.3 + k * 0.1, 0.55 + 0.0 * k), (0.40, 0.06, 1.1), C[k], 0.03)
        box((1.55, -3.15, 0.05), (0.5, 0.6, 0.08), wood, 0.01)
    group("extra1", (0, 0, 0), one)
    def two():
        for y in (-1.9, 1.9): tube([(1.2, y, 0), (1.2, y, 0.42)], [0.10, 0.10], dark, 10); ball((1.2, y, 0.55), (0.42, 0.42, 0.22), orange if y > 0 else pink, 14, 8)
    group("extra2", (0, 0, 0), two)
    def three():
        box((-1.62, 0.55, 1.55), (0.05, 1.10, 0.66), dark, 0.02) if False else box((-W + 0.10, 3.75, 1.75), (0.05, 0.85, 0.52), dark, 0.02); plaat((-W + 0.13, 3.75, 1.75), (0.01, 0.78, 0.45), blue); ball((-W + 0.14, 3.68, 1.72), (0.01, 0.16, 0.06), white, 8, 5)
        tube([(-0.95, -2.78, 1.02), (-0.95, -2.78, 1.12)], [0.035, 0.04], white, 8)
    group("extra3", (0, 0, 0), three)
    def four():
        for k in range(13): y = -L + 0.3 + k * (2 * L - 0.6) / 12; v = [(W + 0.5, y - 0.18, H - 0.34), (W + 0.5, y + 0.18, H - 0.34), (W + 0.5, y, H - 0.72)]; obj("vlag", v + [(a - 0.01, b, c) for a, b, c in v], [(0, 1, 2), (5, 4, 3)], C[k % 7])
        for k in range(4): y = -3.85 + k * 0.17; tube([(-1.2, y, 1.02), (-1.2, y, 1.05), (-1.2, y, 1.12), (-1.2, y, 1.26)], [0.05, 0.018, 0.025, 0.07], gold, 10, round_ends=False)
    group("extra4", (0, 0, 0), four)

def gereedschap(x, y, z, steel, wood, dark):
    """Tools on the wall, seen from +x."""
    for k in range(4): yy = y + k * 0.20; h = 0.24 + 0.05 * (k % 3); tube([(x, yy, z), (x, yy, z - h)], [0.016, 0.016], steel, 5); tube([(x, yy, z + 0.02), (x, yy, z + 0.05)], [0.04, 0.03], steel, 7)     # spanners
    box((x, y + 0.98, z - 0.10), (0.012, 0.20, 0.42), steel, 0.0, ("X", 0.10)); box((x, y + 0.98, z + 0.20), (0.03, 0.22, 0.14), wood, 0.01)                                                                       # saw
    tube([(x, y + 1.32, z + 0.10), (x, y + 1.32, z - 0.30)], [0.018] * 2, wood, 6); box((x, y + 1.32, z + 0.12), (0.05, 0.22, 0.07), dark, 0.008)
    tube([(x, y + 1.62, z + 0.10), (x, y + 1.62, z - 0.28)], [0.022, 0.012], wood, 6); box((x, y + 1.62, z - 0.34), (0.035, 0.11, 0.16), mat("haar", (0.85, 0.76, 0.55)), 0.006)

def werk_schuur():
    """An old boathouse, open on the long side, with everything where it was put down last."""
    tar = mat("tar", (0.17, 0.14, 0.12)); beam = mat("beam", (0.40, 0.28, 0.18)); floor = mat("floor", (0.50, 0.39, 0.27)); floor2 = mat("floor2", (0.44, 0.34, 0.23)); inner = mat("inner", (0.46, 0.33, 0.21)); inner2 = mat("inner2", (0.40, 0.28, 0.18)); thatch = mat("thatch", tex=tex_thatch_dark(), rough=1.0); white = mat("white", (0.92, 0.90, 0.84)); sky = mat("pane", (0.66, 0.80, 0.86)); steel = mat("steel", (0.60, 0.62, 0.64)); dark = mat("dark", (0.10, 0.10, 0.11)); red = mat("red", (0.72, 0.12, 0.09)); blue = mat("blue", (0.14, 0.32, 0.60)); yellow = mat("yellow", (0.94, 0.70, 0.14)); green = mat("green", (0.16, 0.40, 0.24)); rope = mat("rope", (0.74, 0.62, 0.42)); drip = mat("drip", (0.78, 0.74, 0.66)); warm = mat("warm", (1.0, 0.88, 0.55)); gold = mat("gold", (0.92, 0.70, 0.20))
    W, L = 2.7, 4.9
    for k in range(22): x = -W + (k + 0.5) * 2 * W / 22; box((x, 0, -0.03), (2 * W / 22 - 0.012, 2 * L, 0.07), floor if k * 7 % 3 else floor2, 0.0)
    plaat((0, 0, -0.10), (2 * W, 2 * L, 0.08), dark)
    for k in range(28): y = -L + (k + 0.5) * 2 * L / 28; box((-W, y, 1.55), (0.06, 2 * L / 28 - 0.014, 3.1), inner if k * 5 % 3 else inner2, 0.0)
    plaat((-W - 0.05, 0, 1.55), (0.05, 2 * L, 3.1), tar)
    for s in (-1, 1):
        for k in range(14):
            x = -W + (k + 0.5) * 2 * W / 14; h = 3.1 + 1.55 * (1 - abs(x) / W); box((x, s * L, h / 2), (2 * W / 14 - 0.014, 0.06, h), inner2 if k * 5 % 3 else inner, 0.0); box((x, s * (L + 0.05), h / 2), (2 * W / 14, 0.05, h), tar, 0.0)
        tube([(W, s * (L - 0.05), 0), (W, s * (L - 0.05), 3.05)], [0.11, 0.10], beam, 7)
    for y in (-L + 0.1, -1.7, 1.7, L - 0.1):
        box((0, y, 3.02), (2 * W, 0.14, 0.16), beam, 0.01)
        for s in (-1, 1): tube([(s * W, y, 3.05), (0, y, 4.62)], [0.07, 0.07], beam, 5)
    box((W, 0, 3.08), (0.16, 2 * L, 0.18), beam, 0.01)
    for s in (-1, 1):
        v = [(0, -L - 0.4, 4.72), (0, L + 0.4, 4.72), (s * (W + 0.55), L + 0.4, 2.92), (s * (W + 0.55), -L - 0.4, 2.92)]; v += [(a, b, c + 0.26) for a, b, c in v]
        obj("roof", v, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], thatch, smooth=20)
    tube([(0, -L - 0.42, 4.98), (0, L + 0.42, 4.98)], [0.16, 0.16], tar, 8)
    for y in (-2.9, 2.6):                                                         # windows in the back
        plaat((-W + 0.035, y, 1.95), (0.02, 1.0, 0.8), sky)
        for s in (-1, 0, 1): box((-W + 0.05, y + s * 0.52, 1.95), (0.05, 0.05, 0.9), white, 0.005)
        for s in (-1, 0, 1): box((-W + 0.05, y, 1.95 + s * 0.42), (0.05, 1.08, 0.05), white, 0.005)
    for y in (-1.3, 1.3): bok(y, 0.85, beam)
    box((-2.25, -0.35, 0.86), (0.72, 2.3, 0.07), beam, 0.01)                      # workbench under the tools
    for y in (-1.4, 0.7):
        for x in (-2.5, -2.0): box((x, y, 0.42), (0.09, 0.09, 0.84), beam, 0.005)
    box((-2.05, -1.15, 0.97), (0.16, 0.12, 0.16), blue, 0.01); tube([(-1.98, -1.15, 1.02), (-1.72, -1.15, 1.02)], [0.02] * 2, steel, 6); box((-1.85, -1.15, 1.02), (0.05, 0.16, 0.12), blue, 0.008)       # vice
    for k, m in enumerate((red, yellow, green, white)): blik(-2.35 + 0.10 * (k % 2), -0.30 + k * 0.25, 0.90, m, dark, 0.09, 0.18)
    gereedschap(-W + 0.07, -1.25, 1.95, steel, beam, dark)
    for x, y, r in ((0.7, 0.6, 0.22), (-0.6, -0.8, 0.16), (1.1, -0.5, 0.12), (0.4, 1.9, 0.14), (-0.8, 1.2, 0.20)): tube([(x, y, 0.008), (x, y, 0.012)], [r, r * 0.9], drip, 9, round_ends=False)
    for y, m in ((3.6, blue), (3.9, blue)): tube([(-2.2, y, 0.1), (-2.5, y + 0.1, 2.7)], [0.028, 0.024], beam, 6); box((-2.15, y - 0.02, 0.32), (0.04, 0.17, 0.62), m, 0.01)                                # oars
    tube([(-W + 0.12, 4.25 + 0.19 * math.cos(k * 0.5), 1.75 + 0.25 * math.sin(k * 0.5)) for k in range(38)], [0.022] * 38, rope, 5)
    def lamp(y): tube([(0, y, 4.55), (0, y, 2.75)], [0.012] * 2, dark, 4); tube([(0, y, 2.75), (0, y, 2.60)], [0.05, 0.24], green, 12); ball((0, y, 2.58), 0.08, warm, 8, 6)
    lamp(0.0)
    def one():                                                                    # radio, coffee and a calendar
        box((-2.35, 0.62, 1.04), (0.16, 0.42, 0.24), red, 0.03); [tube([(-2.27, 0.62 + o, 1.03), (-2.255, 0.62 + o, 1.03)], [0.08, 0.075], dark, 10, round_ends=False) for o in (-0.11, 0.11)]; tube([(-2.35, 0.80, 1.16), (-2.38, 0.98, 1.60)], [0.007] * 2, steel, 4)
        tube([(-2.05, 0.35, 0.90), (-2.05, 0.35, 1.01)], [0.045] * 2, white, 9); plaat((-W + 0.05, 1.35, 1.75), (0.01, 0.50, 0.68), white); plaat((-W + 0.06, 1.35, 1.90), (0.01, 0.46, 0.32), blue)
    group("extra1", (0, 0, 0), one)
    def two():                                                                    # stove
        tube([(-2.05, -3.9, 0.30), (-2.05, -3.9, 1.05)], [0.27, 0.27], dark, 14); tube([(-2.05, -3.9, 1.05), (-2.05, -3.9, 3.9)], [0.075] * 2, dark, 9); box((-1.79, -3.9, 0.62), (0.04, 0.26, 0.24), mat("gloed", (1.0, 0.46, 0.08)), 0.01)
        for a in range(3): tube([(-2.05 + 0.2 * math.cos(a * 2.1), -3.9 + 0.2 * math.sin(a * 2.1), 0.30), (-2.05 + 0.26 * math.cos(a * 2.1), -3.9 + 0.26 * math.sin(a * 2.1), 0)], [0.03] * 2, dark, 5)
        for r in range(3):
            for k in range(5 - r): tube([(-2.45, -3.30 + k * 0.17 + r * 0.085, 0.10 + r * 0.15), (-2.0, -3.30 + k * 0.17 + r * 0.085, 0.10 + r * 0.15)], [0.078] * 2, beam, 7)
    group("extra2", (0, 0, 0), two)
    def three():                                                                  # fridge with one kind of drink, and a cabinet of paint
        box((-2.25, 2.0, 0.62), (0.62, 0.62, 1.22), white, 0.05); box((-1.92, 2.20, 0.75), (0.04, 0.04, 0.42), steel, 0.01); plaat((-1.935, 1.90, 0.95), (0.01, 0.16, 0.16), yellow); plaat((-1.935, 1.98, 0.62), (0.01, 0.12, 0.18), red)
        for r in range(3):
            box((-2.45, 3.05, 0.35 + r * 0.50), (0.42, 1.1, 0.04), beam, 0.005)
            for k in range(4): blik(-2.40, 2.65 + k * 0.26, 0.37 + r * 0.50, (red, blue, yellow, green, white)[(k + r * 2) % 5], dark, 0.10, 0.20)
        for s in (-1, 1): box((-2.45, 3.05 + s * 0.56, 0.75), (0.42, 0.04, 1.5), beam, 0.005)
    group("extra3", (0, 0, 0), three)
    def four():                                                                   # lights along the beam and cups on a shelf
        lampjes([(W + 0.12, -L, 3.0), (W + 0.12, 0, 3.0), (W + 0.12, L, 3.0)], 10, 0.16, dark, [warm, red, warm, yellow])
        box((-W + 0.16, 0.0, 2.62), (0.24, 2.0, 0.04), beam, 0.005)
        for k in range(5): y = -0.8 + k * 0.4; h = 0.20 + 0.06 * (k % 3); tube([(-W + 0.16, y, 2.64), (-W + 0.16, y, 2.67), (-W + 0.16, y, 2.68 + h * 0.4), (-W + 0.16, y, 2.68 + h)], [0.06, 0.02, 0.03, 0.09], gold, 9, round_ends=False)
    group("extra4", (0, 0, 0), four)

def werk_zaak():
    """A real dealer: clean tiles, glass, spotlights and a price without a price."""
    tile = mat("tile", (0.50, 0.52, 0.55)); tile2 = mat("tile2", (0.43, 0.45, 0.49)); wall = mat("wall", (0.93, 0.93, 0.92)); navy = mat("navy", (0.07, 0.15, 0.32)); glass = mat("pane", (0.60, 0.78, 0.86)); steel = mat("steel", (0.62, 0.65, 0.68)); dark = mat("dark", (0.10, 0.11, 0.13)); red = mat("red", (0.72, 0.10, 0.09)); teak = mat("teak", (0.60, 0.40, 0.22)); warm = mat("warm", (1.0, 0.95, 0.78)); gold = mat("gold", (0.92, 0.70, 0.20)); leaf = mat("leaf", (0.16, 0.40, 0.18)); white = mat("white", (0.97, 0.97, 0.96)); orange = mat("orange", (0.94, 0.46, 0.10)); roof = mat("roof", (0.30, 0.33, 0.37))
    W, L, H = 3.4, 6.2, 4.1
    for i in range(8):
        for j in range(15): plaat((-W + (i + 0.5) * 2 * W / 8, -L + (j + 0.5) * 2 * L / 15, -0.03), (2 * W / 8 - 0.015, 2 * L / 15 - 0.015, 0.07), tile if (i + j) % 2 else tile2)
    plaat((0, 0, -0.09), (2 * W, 2 * L, 0.08), steel)
    plaat((-W, 0, 0.55), (0.10, 2 * L, 1.10), wall); plaat((-W, 0, 3.55), (0.10, 2 * L, 1.10), wall); box((-W + 0.06, 0, 3.02), (0.03, 2 * L, 0.10), orange, 0.0)
    plaat((-W, 0, 2.05), (0.03, 2 * L, 1.90), glass)
    for k in range(8): y = -L + k * 2 * L / 7; box((-W, y, 2.05), (0.12, 0.09, 1.92), navy, 0.0)
    for s in (-1, 1):
        plaat((0, s * L, 0.30), (2 * W, 0.10, 0.60), navy); plaat((0, s * L, 2.05), (2 * W, 0.03, 2.95), glass); plaat((0, s * L, 3.8), (2 * W, 0.10, 0.60), wall)
        for x in (-W, -W / 3, W / 3, W): box((x, s * L, 2.05), (0.10, 0.12, H), navy, 0.0)
    plaat((-0.25, 0, H + 0.08), (2 * W + 0.7, 2 * L + 0.5, 0.18), roof); box((W + 0.12, 0, H - 0.18), (0.14, 2 * L + 0.5, 0.72), navy, 0.0); box((W + 0.20, 0, H - 0.50), (0.03, 2 * L + 0.5, 0.06), orange, 0.0)
    for y in (-4.2, -1.4, 1.4, 4.2):
        for x in (-1.6, 1.4): tube([(x, y, H), (x, y, H - 0.22)], [0.10, 0.13], dark, 10); tube([(x, y, H - 0.30), (x, y, H - 0.32)], [0.11, 0.10], warm, 10, round_ends=False)
    for y in (-1.45, 1.15):                                                       # cradle for the boat
        box((0, y, 0.12), (2.1, 0.14, 0.14), steel, 0.01)
        for s in (-1, 1): tube([(s * 0.95, y, 0.15), (s * 0.80, y, 0.72)], [0.05, 0.05], steel, 7); box((s * 0.74, y, 0.76), (0.34, 0.30, 0.07), dark, 0.02, ("Y", -s * 0.55)); tube([(s * 1.0, y - 0.07, 0.07), (s * 1.0, y + 0.07, 0.07)], [0.075] * 2, dark, 9)
        box((0, y, 0.42), (0.20, 0.24, 0.10), dark, 0.01)
    for s in (-1, 1): box((s * 0.62, -0.15, 0.12), (0.10, 2.6, 0.10), steel, 0.01)
    box((-2.6, 4.2, 0.50), (0.75, 1.9, 1.0), white, 0.04); box((-2.6, 4.2, 1.03), (0.90, 2.05, 0.06), teak, 0.01); box((-2.35, 4.5, 1.26), (0.05, 0.50, 0.34), dark, 0.01); tube([(-2.4, 4.5, 1.06), (-2.4, 4.5, 1.15)], [0.10, 0.03], dark, 8)      # counter
    for y in (-5.4, 5.6): tube([(-2.6, y, 0), (-2.6, y, 0.45)], [0.20, 0.27], white, 12); [tube([(-2.6, y, 0.45), (-2.6 + 0.25 * math.cos(k * 1.05), y + 0.25 * math.sin(k * 1.05), 1.15), (-2.6 + 0.55 * math.cos(k * 1.05), y + 0.55 * math.sin(k * 1.05), 1.35 + 0.2 * (k % 2))], [0.03, 0.075, 0.01], leaf, 5, (1, 0.35)) for k in range(6)]
    tube([(2.2, -2.6, 0), (2.2, -2.6, 0.95)], [0.03] * 2, steel, 7); tube([(2.2, -2.6, 0), (2.2, -2.6, 0.02)], [0.18, 0.18], steel, 12); box((2.2, -2.6, 1.12), (0.03, 0.56, 0.40), white, 0.01, ("Y", -0.25))                                    # price card
    def one():                                                                    # outboards in three sizes
        for y, k, c in ((-4.6, 0.75, (0.90, 0.42, 0.10)), (-3.5, 0.95, (0.75, 0.10, 0.10)), (-2.35, 1.2, (0.10, 0.30, 0.70))):
            n = len(PARTS); STRIPE = mat("stripe%d" % int(k * 100), c); d2 = mat("kap", (0.12, 0.13, 0.15))
            box((0, -0.20, 0.33), (0.31, 0.50, 0.26), d2, 0.075); box((0, -0.20, 0.265), (0.325, 0.515, 0.05), STRIPE, 0.012); box((0, -0.20, 0.16), (0.26, 0.40, 0.12), dark, 0.03); tube([(0, -0.18, 0.12), (0, -0.20, -0.25), (0, -0.22, -0.78)], [0.085, 0.065, 0.05], d2, 9, (0.7, 1.4)); tube([(0, -0.04, -0.82), (0, -0.20, -0.82), (0, -0.40, -0.82)], [0.035, 0.062, 0.045], d2, 8)
            for a in (0, 2.09, 4.19): box((math.sin(a) * 0.09, -0.43, -0.82 + math.cos(a) * 0.09), (0.075, 0.02, 0.17), steel, 0.0, ("Y", a))
            for o in PARTS[n:]:
                for v in o.data.vertices: v.co = v.co * k + Vector((-2.55, y, 1.25))
            box((-2.55, y + 0.10, 1.18), (0.50, 0.07, 0.24), teak, 0.01)
            for s in (-1, 1): tube([(-2.55 + s * 0.2, y + 0.10, 1.1), (-2.55 + s * 0.3, y + 0.32, 0)], [0.03] * 2, steel, 6); tube([(-2.55 + s * 0.2, y + 0.10, 1.1), (-2.55 + s * 0.3, y - 0.38, 0)], [0.03] * 2, steel, 6)
    group("extra1", (0, 0, 0), one)
    def two():                                                                    # carpet and a rope on brass posts
        plaat((1.0, 0, 0.012), (4.0, 7.6, 0.012), red)
        P = [(2.75, y, 0.92) for y in (-3.6, -1.2, 1.2, 3.6)]
        for x, y, z in P: tube([(x, y, 0.02), (x, y, z)], [0.028] * 2, gold, 8); ball((x, y, z + 0.05), 0.06, gold, 9, 6); tube([(x, y, 0.01), (x, y, 0.04)], [0.17, 0.15], gold, 12, round_ends=False)
        for a, b in zip(P, P[1:]): tube([(2.75, a[1] + (b[1] - a[1]) * k / 8, 0.88 - 0.95 * (k / 8) * (1 - k / 8)) for k in range(9)], [0.028] * 9, navy, 6)
    group("extra2", (0, 0, 0), two)
    def three():                                                                  # coffee, sofa and a table with a model boat
        box((-2.75, 1.2, 0.26), (0.85, 2.0, 0.34), navy, 0.07); box((-3.08, 1.2, 0.62), (0.22, 2.0, 0.60), navy, 0.07); [box((-2.75, 1.2 + s * 1.02, 0.42), (0.85, 0.18, 0.42), navy, 0.06) for s in (-1, 1)]
        box((-2.55, 3.55, 1.24), (0.30, 0.30, 0.38), dark, 0.03); [tube([(-2.35, 3.80 + k * 0.12, 1.06), (-2.35, 3.80 + k * 0.12, 1.14)], [0.03, 0.038], white, 8) for k in range(3)]
    group("extra3", (0, 0, 0), three)
    def four():                                                                   # flags along the front and gold cups on the counter
        for k in range(17): y = -L + 0.4 + k * (2 * L - 0.8) / 16; c = (orange, white, navy)[k % 3]; v = [(W + 0.22, y - 0.19, H - 0.56), (W + 0.22, y + 0.19, H - 0.56), (W + 0.22, y, H - 0.98)]; obj("vlag", v + [(a - 0.008, b, c_) for a, b, c_ in v], [(0, 1, 2), (5, 4, 3)], c, smooth=0)
        for k in range(4): y = 4.9 - k * 0.24; h = 0.26 + 0.07 * (k % 2); tube([(-2.7, y, 1.06), (-2.7, y, 1.09), (-2.7, y, 1.10 + h * 0.4), (-2.7, y, 1.10 + h)], [0.07, 0.022, 0.035, 0.10], gold, 10, round_ends=False)
    group("extra4", (0, 0, 0), four)

def weidemolen():
    """Small iron windmill that keeps one meadow dry: four legs, four blades, a tail."""
    iron = mat("iron", (0.40, 0.43, 0.42)); blade = mat("blade", (0.74, 0.76, 0.74)); green = mat("green", (0.16, 0.34, 0.24)); con = mat("con", (0.52, 0.51, 0.47)); H = 3.1
    tube([(0, 0, -0.3), (0, 0, 0.22)], [0.55, 0.52], con, 12, round_ends=False)
    leg = [(sx * 0.62, sy * 0.62) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for x, y in leg: tube([(x, y, 0), (x * 0.18, y * 0.18, H)], [0.032, 0.028], iron, 5)
    for h in (0.8, 1.6, 2.4):
        k = 1 - 0.82 * h / H; q = [(x * k, y * k, h) for x, y in leg]
        for a, b in zip(q, q[1:] + q[:1]): tube([a, b], [0.016] * 2, iron, 4)
    tube([(0, 0, 0.1), (0, 0, H)], [0.03, 0.03], iron, 6); box((0, -0.02, H + 0.10), (0.20, 0.46, 0.22), green, 0.03)
    tube([(0, -0.20, H + 0.10), (0, -1.55, H + 0.16)], [0.022, 0.018], iron, 5); box((0, -1.75, H + 0.18), (0.02, 0.62, 0.62), green, 0.004)
    def sails():
        tube([(0, 0.20, H + 0.10), (0, 0.42, H + 0.10)], [0.05, 0.07], iron, 8)
        for k in range(4):
            a = k * math.pi / 2; d = Vector((math.cos(a), 0, math.sin(a))); w = Vector((-math.sin(a), 0, math.cos(a))); c = Vector((0, 0.36, H + 0.10)); tube([c, c + d * 1.45], [0.022, 0.014], iron, 5)
            q = [c + d * 0.42 + w * 0.02, c + d * 1.45 + w * 0.02, c + d * 1.45 + w * 0.36 + Vector((0, 0.12, 0)), c + d * 0.42 + w * 0.26 + Vector((0, 0.16, 0))]; obj("vane", q + [v + Vector((0, 0.01, 0)) for v in q], [(0, 1, 2, 3), (7, 6, 5, 4)], blade, smooth=0)
    group("sails", (0, 0.36, H + 0.10), sails)

def speeltuin():
    """Swing, slide and a spring chicken, the way every village school has them."""
    red = mat("red", (0.80, 0.16, 0.10)); blue = mat("blue", (0.14, 0.36, 0.68)); yellow = mat("yellow", (0.95, 0.74, 0.14)); steel = mat("steel", (0.66, 0.68, 0.70)); wood = mat("wood", (0.55, 0.40, 0.25)); dark = mat("dark", (0.12, 0.12, 0.13)); sand = mat("sand", (0.78, 0.69, 0.50))
    sand = mat("speelzand", (0.60, 0.50, 0.35), 1.0); sand2 = mat("speelzand2", (0.50, 0.41, 0.28), 1.0); log_ = [mat("rand%d" % k, c, 0.9) for k, c in enumerate(((0.42, 0.28, 0.16), (0.34, 0.22, 0.12), (0.48, 0.34, 0.20)))]; kop = mat("kops", (0.72, 0.54, 0.34), 0.9)
    # Sand that small feet have pushed around, inside a rim of short posts. No two of the same height.
    rim = lambda a, q: (math.cos(a) * 4.2 * q * (1 + 0.05 * math.sin(3 * a)), math.sin(a) * 3.1 * q * (1 + 0.05 * math.cos(2 * a)))
    m_, v, f, ix = 26, [(0, 0, 0.07)], [], []
    for r_, q in enumerate((0.33, 0.66, 1.0)):
        for k in range(m_): x, y = rim(k * math.tau / m_, q); v.append((x, y, 0.06 + (0.035 * math.sin(x * 2.3 + y * 1.4) + 0.025 * math.sin(y * 3.7) if r_ < 2 else -0.02)))
    for k in range(m_): f.append((0, 1 + k, 1 + (k + 1) % m_)); ix.append(0)
    for r_ in range(2):
        for k in range(m_): j = (k + 1) % m_; f.append((1 + r_ * m_ + k, 1 + (r_ + 1) * m_ + k, 1 + (r_ + 1) * m_ + j, 1 + r_ * m_ + j)); ix.append(1 if (k * 5 + r_) % 7 == 0 else 0)
    obj("sand", v, f, None, mats=[sand, sand2], idx=ix, smooth=60)
    for k in range(52):
        x, y = rim(k * math.tau / 52, 1.02); h = 0.24 + 0.05 * math.sin(k * 2.7)
        if k in (38, 39, 40): continue                 # the way in
        tube([(x, y, -0.1), (x, y, h)], [0.165, 0.155], log_[(k * 5) % 3], 7, round_ends=False); tube([(x, y, h), (x, y, h + 0.004)], [0.150] * 2, kop, 7, round_ends=False)
    for x in (-3.0, 0.2):
        for s in (-1, 1): tube([(x + 0.05 * s, -0.6 + s * 0.85, -0.05), (x, -0.6 + s * 0.02, 2.36)], [0.085, 0.070], wood, 8)
        tube([(x, -0.6 - 0.46, 1.10), (x, -0.6 + 0.46, 1.10)], [0.045] * 2, wood, 7); ball((x, -0.6, 2.40), (0.12, 0.12, 0.10), red, 10, 6)
    tube([(-3.2, -0.6, 2.32), (0.4, -0.6, 2.32)], [0.085] * 2, wood, 9)
    # A seesaw, one end down as always, and a castle that somebody will be back for.
    tube([(-1.5, 1.55, 0.0), (-1.5, 1.55, 0.46)], [0.17, 0.12], blue, 9); box((-1.5, 1.55, 0.50), (2.5, 0.24, 0.07), yellow, 0.02, ("Y", 0.24))
    for s in (-1, 1): z_ = 0.50 - s * 0.95 * math.sin(0.24); tube([(-1.5 + s * 0.92, 1.45, z_ + 0.03), (-1.5 + s * 0.92, 1.45, z_ + 0.26), (-1.5 + s * 0.92, 1.65, z_ + 0.26), (-1.5 + s * 0.92, 1.65, z_ + 0.03)], [0.020] * 4, red, 6)
    cx, cy = 0.95, -1.85
    tube([(cx, cy, 0.04), (cx, cy, 0.20)], [0.42, 0.34], sand2, 12, round_ends=False); tube([(cx, cy, 0.18), (cx, cy, 0.52)], [0.17, 0.13], sand2, 10, round_ends=False); tube([(cx, cy, 0.52), (cx, cy, 0.70)], [0.15, 0.01], sand2, 10)
    for k in range(4): a = k * math.tau / 4 + 0.5; x, y = cx + 0.30 * math.cos(a), cy + 0.30 * math.sin(a); tube([(x, y, 0.10), (x, y, 0.34)], [0.10, 0.08], sand, 8, round_ends=False); tube([(x, y, 0.34), (x, y, 0.45)], [0.09, 0.008], sand, 8)
    tube([(cx, cy, 0.66), (cx, cy, 0.92)], [0.010] * 2, wood, 4); box((cx + 0.08, cy, 0.87), (0.16, 0.012, 0.09), red, 0.002)
    tube([(cx + 0.75, cy + 0.15, 0.06), (cx + 0.75, cy + 0.15, 0.30)], [0.10, 0.14], blue, 11, round_ends=False); loop((cx + 0.75, cy + 0.15, 0.31), 0.14, 0.014, w_ := mat("wit_", (0.92, 0.92, 0.88)), 14, "xy", seg=4)
    tube([(cx - 0.55, cy + 0.35, 0.10), (cx - 0.30, cy + 0.52, 0.11)], [0.018] * 2, yellow, 6); box((cx - 0.64, cy + 0.29, 0.10), (0.18, 0.13, 0.025), yellow, 0.01, ("Z", 0.6))
    for x, a in ((-2.1, 0.25), (-0.7, -0.1)):
        for s in (-1, 1): tube([(x + s * 0.22, -0.6, 2.28), (x + s * 0.22, -0.6 + math.sin(a) * 1.75, 2.28 - math.cos(a) * 1.75)], [0.016] * 2, steel, 5)
        box((x, -0.6 + math.sin(a) * 1.77, 2.28 - math.cos(a) * 1.77), (0.54, 0.22, 0.05), red, 0.015)
    for sx in (-1, 1):
        for y in (0.7, 1.4): tube([(2.2 + sx * 0.32, y, 0), (2.2 + sx * 0.32, y, 2.2 if y > 1 else 2.2)], [0.062] * 2, wood, 7)
    box((2.2, 1.05, 1.45), (0.74, 0.80, 0.06), wood, 0.005); [box((2.2 + s * 0.27, 1.05, 2.36), (0.66, 1.14, 0.06), red, 0.01, ("Y", s * 0.55)) for s in (-1, 1)]; [box((2.2 + s * 0.34, 1.05, 1.72), (0.05, 0.72, 0.34), (blue, yellow)[s > 0], 0.01) for s in (-1, 1)]
    for k in range(5): tube([(1.88, 1.48 + 0.1 * (4 - k) * 0.6, 0.25 + k * 0.28), (2.52, 1.48 + 0.1 * (4 - k) * 0.6, 0.25 + k * 0.28)], [0.030] * 2, wood, 6)
    rows = [[(2.2 + x, y, z + up) for x, up in ((-0.27, 0.16), (-0.24, 0), (0.24, 0), (0.27, 0.16))] for y, z in ((0.66, 1.46), (0.2, 1.22), (-0.8, 0.52), (-1.3, 0.28), (-1.7, 0.24))]
    v = [p for r in rows for p in r]; f = [(i * 4 + k, i * 4 + k + 1, (i + 1) * 4 + k + 1, (i + 1) * 4 + k) for i in range(4) for k in range(3)]; obj("slide", v + [(a, b, c - 0.012) for a, b, c in v], f + [tuple(len(v) + i for i in q[::-1]) for q in f], yellow)
    tube([(3.4, -0.2 + 0.07 * math.cos(k), 0.05 + 0.015 * k) for k in range(24)], [0.018] * 24, steel, 4); ball((3.4, -0.2, 0.62), (0.16, 0.34, 0.20), red, 10, 7); ball((3.4, 0.10, 0.92), 0.13, red, 9, 6); tube([(3.4, 0.2, 0.92), (3.4, 0.33, 0.90)], [0.04, 0.008], yellow, 5)

# ---------------------------------------------------------------- animals of the nature card; the small ones larger than life, or you would never see them
def _wing(side, root, span, chord, m, tip=None, bend=0.12, sweep=0.0, fingers=0):
    """Flat wing from the root outwards; side -1 left, 1 right."""
    n = 6; v, f, ids = [], [], []
    for i in range(n + 1):
        u = i / n; x = root[0] + side * span * u; c = chord * (1 - 0.35 * u ** 2) if fingers else chord * (1 - 0.72 * u ** 1.8); z = root[2] + bend * math.sin(u * 2.4); y = root[1] - sweep * u * u
        v += [(x, y + c * 0.42, z), (x, y - c * 0.58, z - 0.01)]
    for i in range(n): f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)); ids.append(1 if tip and i >= n - 2 else 0)
    w = [(a, b, c - 0.006) for a, b, c in v]; k = len(v)
    obj("wing", v + w, f + [tuple(k + i for i in q[::-1]) for q in f], None, mats=[m, tip or m], idx=ids * 2, smooth=60)
    for q in range(fingers): y = v[-2][1] - (v[-2][1] - v[-1][1]) * (q + 0.5) / fingers; x = v[-1][0]; tube([(x - side * 0.08, y, v[-1][2]), (x + side * (0.30 - 0.03 * abs(q - 2)), y - 0.05 * q + 0.06, v[-1][2] + 0.07)], [0.045, 0.012], tip or m, 5, (1, 0.25))

def ijsvogel():
    """Kingfisher on a bare branch over the water."""
    blue = mat("blue", (0.05, 0.42, 0.78)); light = mat("light", (0.20, 0.72, 0.92)); orange = mat("orange", (0.94, 0.45, 0.10)); white = mat("white", (0.95, 0.94, 0.90)); dark = mat("dark", (0.08, 0.08, 0.10)); bark = mat("bark", (0.33, 0.25, 0.18))
    tube([(-1.5, -0.1, -0.7), (-0.9, 0, 0.35), (-0.2, 0.05, 0.72), (0.5, 0, 0.86), (1.0, -0.1, 1.05)], [0.055, 0.045, 0.035, 0.022, 0.008], bark, 7, jitter=0.2); tube([(-0.55, 0.0, 0.55), (-0.45, 0.25, 0.85), (-0.5, 0.35, 1.1)], [0.02, 0.012, 0.004], bark, 5)
    def bird():
        z = 0.80; ball((0, 0, z + 0.16), (0.105, 0.125, 0.165), orange, 12, 8); ball((0, -0.045, z + 0.19), (0.115, 0.105, 0.165), blue, 12, 8); ball((0, 0.045, z + 0.37), (0.098, 0.115, 0.095), blue, 12, 8); tube([(0, -0.10, z + 0.26), (0, -0.145, z + 0.08), (0, -0.17, z - 0.06)], [0.05, 0.04, 0.02], light, 7)
        tube([(0, 0.13, z + 0.365), (0, 0.24, z + 0.355), (0, 0.36, z + 0.35)], [0.032, 0.022, 0.004], dark, 7)
        for s in (-1, 1): ball((s * 0.072, 0.085, z + 0.345), (0.035, 0.05, 0.035), orange, 8, 5); ball((s * 0.075, 0.095, z + 0.39), 0.018, dark, 7, 5); ball((s * 0.082, 0.015, z + 0.335), (0.02, 0.035, 0.03), white, 7, 5); tube([(s * 0.03, 0.03, z + 0.03), (s * 0.035, 0.05, z - 0.03)], [0.012] * 2, orange, 5)
        ball((0, 0.115, z + 0.30), (0.05, 0.03, 0.03), white, 8, 5)
    group("dier", (0, 0, 0), bird)

def otter():
    """Swims on its belly: broad flat head, wet back and a long tail."""
    fur = mat("fur", (0.27, 0.18, 0.115)); pale = mat("pale", (0.76, 0.66, 0.52)); dark = mat("dark", (0.06, 0.05, 0.05)); whisk = mat("whisk", (0.90, 0.87, 0.80)); first = len(PARTS)
    tube([(0, 0.50, 0.05), (0, 0.24, 0.05), (0, -0.04, 0.09), (0, -0.32, 0.07), (0, -0.55, 0.02), (0, -0.82, -0.01), (0.05, -1.10, 0.0), (0.12, -1.32, 0.01)], [0.105, 0.130, 0.150, 0.145, 0.100, 0.066, 0.040, 0.014], fur, 12)
    tube([(0, 0.44, 0.05), (0, 0.60, 0.11), (0, 0.72, 0.15)], [0.10, 0.092, 0.095], fur, 11); ball((0, 0.76, 0.165), (0.118, 0.125, 0.088), fur, 12, 8); ball((0, 0.62, 0.075), (0.080, 0.16, 0.055), pale, 10, 7)
    for s in (-1, 1):
        ball((s * 0.040, 0.862, 0.140), (0.052, 0.056, 0.044), pale, 9, 6); ball((s * 0.075, 0.76, 0.130), (0.045, 0.07, 0.045), pale, 8, 5); ball((s * 0.102, 0.705, 0.215), (0.026, 0.014, 0.024), fur, 7, 5)
        tube([(s * 0.10, 0.36, 0.02), (s * 0.20, 0.43, -0.03), (s * 0.24, 0.52, -0.05)], [0.050, 0.036, 0.034], fur, 7); tube([(s * 0.10, -0.42, 0.02), (s * 0.23, -0.52, -0.02), (s * 0.25, -0.66, -0.03)], [0.060, 0.040, 0.042], fur, 7)
    ball((0, 0.845, 0.175), (0.045, 0.055, 0.035), fur, 9, 6); melt(first, 0.013, 1500, 7)
    ball((0, 0.915, 0.170), (0.027, 0.018, 0.017), dark, 8, 6)
    for s in (-1, 1):
        ball((s * 0.060, 0.838, 0.205), 0.015, dark, 7, 5)
        for k in range(3): tube([(s * 0.055, 0.89, 0.140 - 0.012 * k), (s * 0.17, 0.92 - 0.03 * k, 0.145 - 0.03 * k)], [0.0035, 0.0015], whisk, 3)

def otternest():
    """Six left boots upright on a raft of reed, and in every boot an otter pup that can come up (pup_0 to pup_5)."""
    green = mat("groen", (0.20, 0.42, 0.22)); sole = mat("zool", (0.62, 0.20, 0.08)); rim = mat("rand", (0.93, 0.88, 0.72)); dark = mat("donker", (0.04, 0.05, 0.05)); straw = mat("stro", (0.80, 0.64, 0.30)); straw2 = mat("stro2", (0.66, 0.50, 0.22))
    fur = mat("fur", (0.46, 0.31, 0.19)); pale = mat("pale", (0.86, 0.76, 0.60)); shine = mat("shine", (1, 1, 1))
    for k in range(26):
        x = -1.5 + k * 0.12; L = math.sqrt(max(0.1, 1.62 ** 2 - x * x)); tube([(x, -L * random.uniform(0.85, 1.05), 0.05 + 0.05 * (k % 2)), (x + random.uniform(-0.08, 0.08), L * random.uniform(0.85, 1.05), 0.05 + 0.05 * (k % 2))], [0.085, 0.06], straw if k % 3 else straw2, 4, round_ends=False)
    for y in (-0.7, 0.7): tube([(-1.5, y, 0.17), (0, y, 0.19), (1.5, y, 0.17)], [0.04] * 3, straw2, 5)
    for k in range(6):
        a = k * math.pi / 3 + 0.26; c, n = math.cos(a), math.sin(a); X, Y = c * 0.86, n * 0.86; H = 0.98 + 0.08 * (k % 3)
        at = lambda out, side, z: (X + c * out - n * side, Y + n * out + c * side, z)
        tube([at(0, 0, 0.22), at(0, 0, 0.55), at(0, 0, H)], [0.200, 0.205, 0.250], green, 11, round_ends=False); loop(at(0, 0, H), 0.25, 0.035, rim, 12, "xy", seg=4); ball(at(0, 0, H - 0.005), (0.24, 0.24, 0.012), dark, 11, 3)
        tube([at(-0.06, 0, 0.30), at(0.18, 0.02, 0.30), at(0.42, 0.05, 0.27)], [0.170, 0.185, 0.150], green, 8); tube([at(-0.08, 0, 0.17), at(0.18, 0.02, 0.17), at(0.44, 0.05, 0.17)], [0.150, 0.165, 0.150], sole, 7, flat=(1, 0.45))
        def pup():
            z = H - 0.12; tube([at(0, 0, z - 0.42), at(0, 0, z - 0.05)], [0.13, 0.155], fur, 10); ball(at(0.02, 0, z + 0.14), (0.185, 0.185, 0.165), fur, 11, 7); ball(at(0.14, 0, z + 0.09), (0.095, 0.095, 0.07), pale, 10, 7); ball(at(0.225, 0, z + 0.125), 0.034, dark, 7, 5); ball(at(0.09, 0, z - 0.10), (0.10, 0.10, 0.13), pale, 9, 6)
            for s in (-1, 1): ball(at(0.145, s * 0.085, z + 0.19), 0.036, dark, 8, 6); ball(at(0.172, s * 0.078, z + 0.205), 0.012, shine, 5, 4); ball(at(-0.02, s * 0.155, z + 0.26), 0.048, fur, 7, 5); ball(at(0.155, s * 0.13, z - 0.02), (0.05, 0.05, 0.035), fur, 7, 5)
        group("pup_%d" % k, (X, Y, H), pup)

def ringslang():
    """Grass snake with its yellow collar, drawing an S over the water."""
    green = mat("green", (0.30, 0.36, 0.25)); dark = mat("dark", (0.07, 0.07, 0.07)); yellow = mat("yellow", (0.95, 0.82, 0.25))
    P = [(0.14 * math.sin(k * 0.62) * min(1, k / 3), 0.55 - k * 0.115, 0.03 + (0.13 if k == 0 else 0.07 if k == 1 else 0)) for k in range(17)]; tube(P, [0.034, 0.036] + [0.042] * 9 + [0.036, 0.030, 0.023, 0.016, 0.010, 0.004], green, 8)
    ball((0, 0.62, 0.17), (0.050, 0.085, 0.034), green, 10, 7); tube([(0, 0.545, 0.150), (0, 0.515, 0.140)], [0.044, 0.044], yellow, 9); tube([(0, 0.505, 0.136), (0, 0.480, 0.126)], [0.043, 0.043], dark, 9)
    for s in (-1, 1): ball((s * 0.036, 0.655, 0.182), 0.011, dark, 6, 4); tube([(0, 0.70, 0.165), (s * 0.012, 0.77, 0.165)], [0.004, 0.002], mat("red", (0.75, 0.12, 0.10)), 3)

def roerdomp():
    """Bittern pretending to be reed: beak straight up, streaks down its throat, looking at you past its own beak."""
    buff = mat("buff", (0.74, 0.58, 0.34)); brown = mat("brown", (0.42, 0.28, 0.15)); black = mat("dark", (0.12, 0.09, 0.07)); leg = mat("leg", (0.52, 0.58, 0.30)); beak = mat("beak", (0.72, 0.66, 0.36)); gold = mat("goud", (0.95, 0.75, 0.15)); first = len(PARTS)
    ball((0, -0.06, 0.52), (0.135, 0.19, 0.21), buff, 12, 9); tube([(0, 0.00, 0.58), (0, 0.055, 0.78), (0, 0.075, 0.96), (0, 0.055, 1.13)], [0.135, 0.105, 0.078, 0.058], buff, 11); ball((0, 0.05, 1.17), (0.055, 0.066, 0.072), buff, 10, 7)
    for s in (-1, 1): ball((s * 0.095, -0.11, 0.53), (0.060, 0.185, 0.20), brown, 11, 8); tube([(s * 0.07, -0.18, 0.42), (s * 0.05, -0.30, 0.28)], [0.055, 0.020], brown, 7); tube([(s * 0.055, -0.03, 0.38), (s * 0.062, -0.045, 0.28)], [0.050, 0.026], buff, 7)
    tube([(0, -0.06, 0.78), (0, -0.02, 0.98), (0, 0.005, 1.14)], [0.055, 0.045, 0.030], brown, 8); melt(first, 0.012, 1300, 7)
    tube([(0, 0.055, 1.22), (0, 0.075, 1.42)], [0.024, 0.004], beak, 7); ball((0, 0.030, 1.208), (0.042, 0.046, 0.040), black, 10, 7)
    for s in (-1, 1):
        ball((s * 0.043, 0.088, 1.195), 0.014, gold, 7, 5); ball((s * 0.046, 0.097, 1.196), 0.0075, black, 5, 4); tube([(s * 0.034, 0.105, 1.165), (s * 0.052, 0.075, 1.10), (s * 0.058, 0.080, 1.00)], [0.006, 0.010, 0.003], black, 5)
        tube([(s * 0.062, -0.045, 0.29), (s * 0.07, -0.05, 0.17), (s * 0.06, 0, 0.01)], [0.018, 0.017, 0.014], leg, 6); [tube([(s * 0.06, 0.0, 0.012), (s * 0.06 + a, 0.13 if a else 0.16, 0.008)], [0.012, 0.004], leg, 4) for a in (-0.06, 0, 0.06)]
        for k in range(3): tube([(s * (0.010 + 0.036 * k), 0.128 - 0.018 * k, 0.60), (s * (0.010 + 0.030 * k), 0.155 - 0.014 * k, 0.78), (s * (0.009 + 0.022 * k), 0.150 - 0.012 * k, 0.95), (s * (0.007 + 0.016 * k), 0.112 - 0.01 * k, 1.09)], [0.004, 0.011, 0.009, 0.004], brown, 4)
        on = lambda y, z: (s * (0.095 + 0.056 * math.sqrt(max(0, 1 - ((y + 0.11) / 0.185) ** 2 - ((z - 0.53) / 0.20) ** 2))), y, z)
        for k in range(9): y = 0.0 - 0.052 * (k % 5) - 0.02 * (k > 4); z = 0.60 - 0.13 * (k > 4) - 0.012 * (k % 5); tube([on(y, z), on(y - 0.012, z - 0.045), on(y - 0.02, z - 0.085)], [0.004, 0.008, 0.003], black, 4)

def ree():
    """Roe deer, standing, looking up."""
    coat = mat("coat", (0.62, 0.39, 0.21)); pale = mat("pale", (0.92, 0.88, 0.79)); dark = mat("dark", (0.08, 0.07, 0.07)); horn = mat("horn", (0.42, 0.33, 0.24)); first = len(PARTS)
    tube([(0, -0.46, 0.80), (0, -0.28, 0.83), (0, -0.02, 0.785), (0, 0.20, 0.775), (0, 0.36, 0.80)], [0.125, 0.155, 0.150, 0.158, 0.115], coat, 13); tube([(0, 0.30, 0.82), (0, 0.42, 0.97), (0, 0.50, 1.12), (0, 0.55, 1.23)], [0.125, 0.082, 0.062, 0.055], coat, 11)
    ball((0, -0.545, 0.81), (0.085, 0.05, 0.10), pale, 10, 7); tube([(0, 0.20, 0.665), (0, -0.05, 0.665), (0, -0.28, 0.70)], [0.075, 0.075, 0.06], pale, 9); ball((0, 0.50, 1.10), (0.035, 0.05, 0.06), pale, 8, 6)
    ball((0, 0.58, 1.285), (0.064, 0.085, 0.066), coat, 11, 8); tube([(0, 0.62, 1.270), (0, 0.72, 1.225), (0, 0.785, 1.200)], [0.052, 0.036, 0.028], coat, 9); ball((0, 0.755, 1.185), (0.026, 0.045, 0.016), pale, 8, 5)
    for s in (-1, 1):
        ball((s * 0.075, -0.36, 0.77), (0.075, 0.13, 0.155), coat, 10, 8); ball((s * 0.080, 0.27, 0.755), (0.058, 0.09, 0.13), coat, 10, 8)
        tube([(s * 0.085, 0.28, 0.72), (s * 0.085, 0.285, 0.56), (s * 0.082, 0.30, 0.38), (s * 0.080, 0.30, 0.20), (s * 0.080, 0.31, 0.07)], [0.055, 0.038, 0.028, 0.019, 0.021], coat, 8); tube([(s * 0.088, -0.38, 0.72), (s * 0.088, -0.36, 0.56), (s * 0.084, -0.46, 0.40), (s * 0.080, -0.435, 0.20), (s * 0.080, -0.42, 0.07)], [0.085, 0.050, 0.030, 0.020, 0.021], coat, 8)
    melt(first, 0.0115, 2000, 6); ball((0, 0.808, 1.208), (0.024, 0.018, 0.018), dark, 8, 6)
    for s in (-1, 1):
        ball((s * 0.055, 0.625, 1.300), (0.012, 0.018, 0.017), dark, 7, 5); tube([(s * 0.045, 0.545, 1.325), (s * 0.105, 0.530, 1.415), (s * 0.145, 0.530, 1.505)], [0.018, 0.042, 0.005], coat, 8, (1, 0.45)); tube([(s * 0.062, 0.560, 1.345), (s * 0.108, 0.550, 1.415), (s * 0.140, 0.545, 1.485)], [0.008, 0.026, 0.004], pale, 7, (1, 0.35))
        tube([(s * 0.030, 0.565, 1.335), (s * 0.045, 0.545, 1.46), (s * 0.052, 0.565, 1.57)], [0.014, 0.011, 0.004], horn, 6); tube([(s * 0.043, 0.548, 1.45), (s * 0.048, 0.605, 1.52)], [0.009, 0.003], horn, 5); tube([(s * 0.049, 0.555, 1.51), (s * 0.055, 0.51, 1.56)], [0.008, 0.003], horn, 5)
        for y in (0.31, -0.42): tube([(s * 0.080, y, 0.055), (s * 0.080, y + 0.018, 0.0)], [0.022, 0.026], dark, 6)

def hond():
    """Kooikerhondje, the spaniel of the duck decoys here: sitting (zit), stretched out to jump and swim (loop, one metre to the side), and a loose head, ears and tail."""
    red = mat("rood", (0.70, 0.31, 0.09)); w = mat("wit", (0.95, 0.92, 0.85)); black = mat("dark", (0.07, 0.055, 0.05)); pink = mat("tong", (0.90, 0.42, 0.42)); cloth = mat("doek", (0.72, 0.10, 0.09)); dot = mat("stip", (0.97, 0.93, 0.84)); shine = mat("shine", (1, 1, 1))
    def sit():
        first = len(PARTS)
        tube([(0, -0.17, 0.15), (0, -0.10, 0.27), (0, 0.00, 0.41), (0, 0.045, 0.53)], [0.145, 0.150, 0.125, 0.088], red, 13); ball((0, 0.075, 0.36), (0.098, 0.082, 0.165), w, 12, 9); ball((0, 0.0, 0.20), (0.10, 0.12, 0.10), w, 11, 7)
        for s in (-1, 1):
            ball((s * 0.115, -0.12, 0.125), (0.078, 0.150, 0.122), red, 11, 8); tube([(s * 0.135, -0.08, 0.035), (s * 0.145, 0.075, 0.032)], [0.040, 0.036], w, 8)
            tube([(s * 0.068, 0.055, 0.35), (s * 0.068, 0.100, 0.19), (s * 0.068, 0.112, 0.04)], [0.050, 0.036, 0.034], w, 9); ball((s * 0.068, 0.140, 0.028), (0.040, 0.055, 0.028), w, 9, 6)
        melt(first, 0.0125, 1500, 5)
    def run():
        first = len(PARTS); X = 1.0
        tube([(X, -0.29, 0.37), (X, -0.12, 0.385), (X, 0.10, 0.375), (X, 0.25, 0.43), (X, 0.33, 0.52)], [0.105, 0.128, 0.142, 0.115, 0.085], red, 13); ball((X, 0.24, 0.36), (0.095, 0.10, 0.12), w, 11, 8); ball((X, -0.02, 0.28), (0.09, 0.22, 0.07), w, 11, 7)
        for s in (-1, 1):
            x = X + s * 0.080; ball((x, -0.27, 0.34), (0.06, 0.11, 0.12), red, 10, 7)
            tube([(x, 0.20, 0.32), (x, 0.36, 0.235), (x, 0.52, 0.215)], [0.052, 0.036, 0.034], w, 8); tube([(x, -0.30, 0.30), (x, -0.44, 0.235), (x, -0.60, 0.200)], [0.060, 0.036, 0.034], w, 8)
        melt(first, 0.0125, 1300, 5)
    def head():
        first = len(PARTS)
        tube([(0, 0.035, 0.52), (0, 0.075, 0.63)], [0.084, 0.072], w, 11); ball((0, 0.100, 0.705), (0.086, 0.096, 0.078), red, 13, 9); ball((0, 0.158, 0.735), (0.022, 0.070, 0.046), w, 9, 6)
        tube([(0, 0.160, 0.683), (0, 0.225, 0.668), (0, 0.275, 0.660)], [0.055, 0.043, 0.036], w, 10); melt(first, 0.010, 1100, 5)
        ball((0, 0.312, 0.677), (0.022, 0.016, 0.017), black, 8, 6); tube([(0, 0.235, 0.632), (0, 0.285, 0.618), (0, 0.300, 0.590)], [0.018, 0.020, 0.014], pink, 7, (1, 0.35))
        for s in (-1, 1): ball((s * 0.046, 0.176, 0.722), (0.015, 0.013, 0.017), black, 8, 6); ball((s * 0.049, 0.189, 0.729), 0.0045, shine, 5, 4)
        tube([(0.082 * math.cos(a), 0.045 + 0.082 * math.sin(a), 0.548 + 0.012 * math.sin(a)) for a in [k * math.pi / 6 for k in range(13)]], [0.020] * 13, cloth, 6, round_ends=False)
        obj("doek", [(-0.085, 0.105, 0.545), (0.085, 0.105, 0.545), (0, 0.165, 0.390), (0, 0.140, 0.540)], [(0, 2, 3), (3, 2, 1), (3, 2, 0), (1, 2, 3)], cloth, smooth=0)
        for a, b, c in ((-0.028, 0.142, 0.505), (0.028, 0.142, 0.505), (0, 0.160, 0.455)): ball((a, b, c), (0.010, 0.006, 0.010), dot, 6, 4)
    def ear(s):
        tube([(s * 0.060, 0.090, 0.755), (s * 0.103, 0.088, 0.715), (s * 0.118, 0.095, 0.650)], [0.024, 0.040, 0.036], red, 9, (0.5, 1)); tube([(s * 0.118, 0.095, 0.632), (s * 0.119, 0.099, 0.585)], [0.030, 0.014], black, 7, (0.5, 1))
    def tail():
        tube([(0, -0.265, 0.13), (0, -0.345, 0.185)], [0.032, 0.046], red, 8); tube(*soft([(0, -0.350, 0.19), (0, -0.425, 0.29), (0, -0.425, 0.42), (0, -0.365, 0.515)], [0.050, 0.068, 0.060, 0.012], 2), w, 9)
    group("zit", (0, 0, 0), sit); group("loop", (1.0, 0, 0), run); group("kop", (0, 0.04, 0.54), head)
    for s in (-1, 1): group("oor_" + ("l" if s < 0 else "r"), (s * 0.060, 0.09, 0.755), lambda: ear(s))
    group("staart", (0, -0.26, 0.13), tail)

def gans():
    """The goose of farmer Harm: body with legs (lijf), a neck that can point at you (hals), and two wings for when you looked."""
    w = mat("wit", (0.93, 0.92, 0.88)); shade = mat("veer", (0.80, 0.80, 0.78)); org = mat("oranje", (0.96, 0.46, 0.06)); black = mat("dark", (0.05, 0.05, 0.06)); shine = mat("stip", (0.97, 0.95, 0.90))
    def body():
        first = len(PARTS)
        tube([(0, -0.40, 0.44), (0, -0.28, 0.41), (0, -0.05, 0.38), (0, 0.16, 0.42), (0, 0.25, 0.50)], [0.045, 0.125, 0.185, 0.155, 0.085], w, 14); ball((0, 0.02, 0.34), (0.150, 0.230, 0.120), w, 12, 8)
        melt(first, 0.013, 1500, 5)
        v = [(-0.06, -0.36, 0.45), (0.06, -0.36, 0.45), (0.085, -0.52, 0.485), (0, -0.55, 0.495), (-0.085, -0.52, 0.485)]; obj("staart", v + [(a, b, c - 0.016) for a, b, c in v], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, 5 + i, 5 + (i + 1) % 5, (i + 1) % 5) for i in range(5)], shade)
        for s in (-1, 1):
            ball((s * 0.150, -0.075, 0.43), (0.045, 0.265, 0.110), shade, 13, 8); ball((s * 0.158, -0.02, 0.455), (0.043, 0.180, 0.080), w, 12, 7)
            tube([(s * 0.075, 0.0, 0.28), (s * 0.080, 0.005, 0.03)], [0.026, 0.017], org, 7)
            v = [(s * 0.080, -0.045, 0.022), (s * 0.080 - 0.070, 0.105, 0.010), (s * 0.080, 0.125, 0.010), (s * 0.080 + 0.070, 0.105, 0.010)]; obj("poot", v + [(a, b, 0.0) for a, b, c in v], [(3, 2, 1, 0), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], org)
    def neck():
        first = len(PARTS)
        tube(*soft([(0, 0.18, 0.46), (0, 0.27, 0.60), (0, 0.265, 0.78), (0, 0.285, 0.925)], [0.100, 0.066, 0.050, 0.052], 2), w, 12); ball((0, 0.320, 0.955), (0.056, 0.078, 0.057), w, 12, 9)
        melt(first, 0.009, 1100, 5)
        tube([(0, 0.375, 0.955), (0, 0.420, 0.945), (0, 0.480, 0.928)], [0.038, 0.032, 0.017], org, 9, (1, 0.72)); ball((0, 0.388, 0.985), (0.021, 0.026, 0.020), org, 8, 6); tube([(0, 0.385, 0.922), (0, 0.440, 0.908), (0, 0.468, 0.905)], [0.024, 0.021, 0.012], org, 7, (1, 0.5))
        for s in (-1, 1):
            ball((s * 0.048, 0.342, 0.972), (0.012, 0.015, 0.016), black, 8, 6); ball((s * 0.055, 0.350, 0.979), 0.0042, shine, 5, 4)
            tube([(s * 0.030, 0.372, 1.004), (s * 0.056, 0.330, 0.988)], [0.007, 0.007], black, 5)
    group("lijf", (0, 0, 0), body); group("hals", (0, 0.19, 0.47), neck)
    group("vleugel_l", (-0.10, 0.03, 0.50), lambda: _wing(-1, (-0.09, 0.03, 0.50), 0.82, 0.40, w, shade, 0.08, 0.10, 4)); group("vleugel_r", (0.10, 0.03, 0.50), lambda: _wing(1, (0.09, 0.03, 0.50), 0.82, 0.40, w, shade, 0.08, 0.10, 4))

def ballon():
    """Hot-air balloon, basket at the origin: the envelope in broad stripes, a burner, and two who enjoy themselves."""
    c = [mat("oranje", (0.94, 0.40, 0.09)), mat("creme", (0.96, 0.90, 0.74)), mat("teal", (0.10, 0.44, 0.44)), mat("creme", (0.96, 0.90, 0.74))]
    wick = mat("riet", (0.33, 0.21, 0.10)); wick2 = mat("riet2", (0.26, 0.16, 0.08)); wick3 = mat("riet3", (0.39, 0.26, 0.13)); dark = mat("dark", (0.16, 0.12, 0.10)); steel = mat("staal", (0.62, 0.64, 0.66), 0.4, 0.5); rope = mat("touw", (0.80, 0.70, 0.50)); skin = mat("huid", (0.85, 0.60, 0.46)); red = mat("rood", (0.75, 0.14, 0.10)); blue = mat("blauw", (0.12, 0.24, 0.52))
    prof = [(1.15, 5.2), (1.9, 6.2), (3.6, 8.2), (5.4, 10.4), (6.9, 13.0), (7.5, 15.6), (7.1, 18.0), (5.7, 20.2), (3.5, 21.7), (1.2, 22.4), (0.02, 22.5)]
    n = 24
    for k in range(4):
        v = []; f = []
        for g in range(n):
            if g // 2 % 4 != k: continue
            for r, z in prof:
                for e in range(3):
                    # Every gore bulges a little between its two seams.
                    a = (g + e * 0.5) * math.tau / n; q = r * (1.0 if e != 1 else 1.035); v.append((math.cos(a) * q, math.sin(a) * q, z))
            b = len(v) - 3 * len(prof)
            for i in range(len(prof) - 1):
                for e in (0, 1): p = b + i * 3 + e; f.append((p, p + 1, p + 4, p + 3))
        obj("doek%d" % k, v, f, c[k], smooth=60)
    v = [(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, z) for r, z in ((1.15, 5.2), (0.95, 4.5)) for i in range(n)]
    obj("rok", v, [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)], dark)
    # The basket: four walls you can look into, with a leather rim.
    for x, y, sx, sy in ((0.72, 0, 0.09, 1.5), (-0.72, 0, 0.09, 1.5), (0, 0.72, 1.5, 0.09), (0, -0.72, 1.5, 0.09)):
        # Woven: willow in and out of the uprights, row after row.
        long = sx > sy; out = 0.018
        for i in range(8):
            for j in range(6):
                o = out if (i + j) % 2 else -out; q = -0.63 + j * 0.252; z = 0.18 + i * 0.12; side = 1 if (y if long else x) > 0 else -1
                c_ = [wick, wick2, wick3][(i * 3 + j * 5) % 3]
                box((q, y + o * side, z) if long else (x + o * side, q, z), (0.249, 0.07, 0.116) if long else (0.07, 0.249, 0.116), c_, 0.0)
        box((x, y, 1.12), (sx + 0.08, sy + 0.08, 0.10), dark, 0.03); box((x, y, 0.10), (sx + 0.03, sy + 0.03, 0.12), dark, 0.02)
    box((0, 0, 0.08), (1.4, 1.4, 0.08), dark, 0.0)
    for x in (-1, 1):
        for y in (-1, 1):
            tube([(x * 0.70, y * 0.70, 1.1), (x * 0.45, y * 0.45, 2.5)], [0.035] * 2, steel, 5); tube([(x * 0.45, y * 0.45, 2.5), (x * 0.72, y * 0.72, 4.55)], [0.018] * 2, rope, 4)
    # The burner: an open frame with two cross bars, a can with a coil of pipe round it and a blackened rim.
    soot = mat("roet", (0.07, 0.065, 0.06)); brass = mat("koper", (0.72, 0.42, 0.16), 0.35, 0.6)
    grey = mat("pot", (0.36, 0.38, 0.40), 0.45, 0.5)
    tube([(0, 0, 2.36), (0, 0, 2.48), (0, 0, 2.56)], [0.06, 0.09, 0.19], brass, 10, round_ends=False)
    tube([(0, 0, 2.56), (0, 0, 2.62), (0, 0, 2.94)], [0.19, 0.225, 0.245], grey, 14, round_ends=False)
    # Open at the top: a rim, and the black inside.
    tube([(0, 0, 2.93), (0, 0, 2.98)], [0.258, 0.258], soot, 14, round_ends=False)
    tube([(0.262 * math.cos(i * math.tau / 11), 0.262 * math.sin(i * math.tau / 11), 2.64 + i * 0.0080) for i in range(34)], [0.015] * 34, brass, 4)
    for s in (-1, 1):
        tube([(s * 0.47, -0.50, 2.5), (s * 0.47, 0.50, 2.5)], [0.034] * 2, steel, 6); tube([(-0.50, s * 0.47, 2.5), (0.50, s * 0.47, 2.5)], [0.034] * 2, steel, 6)
        tube([(-0.47, s * 0.10, 2.5), (0.47, s * 0.10, 2.5)], [0.024] * 2, steel, 5)
        # A gas bottle in the corner with its hose up the pole, a sandbag over the side and a loop of rope.
        tube([(s * 0.52, -s * 0.52, 0.14), (s * 0.52, -s * 0.52, 0.20), (s * 0.52, -s * 0.52, 0.88), (s * 0.52, -s * 0.52, 0.97)], [0.11, 0.135, 0.135, 0.06], steel, 10); tube([(s * 0.52, -s * 0.52, 0.97), (s * 0.52, -s * 0.52, 1.04)], [0.045] * 2, brass, 6)
        tube([(s * 0.52, -s * 0.52, 1.02), (s * 0.60, -s * 0.60, 1.4), (s * 0.44, -s * 0.44, 2.40), (s * 0.05, -s * 0.03, 2.42)], [0.016] * 4, soot, 5)
        for y in (-0.34, 0.30): tube([(s * 0.86, y, 0.52), (s * 0.87, y, 0.60), (s * 0.86, y, 0.80), (s * 0.84, y, 0.88)], [0.075, 0.105, 0.090, 0.030], rope, 8); tube([(s * 0.84, y, 0.87), (s * 0.80, y, 1.17)], [0.010] * 2, dark, 4)
    def volk():
        for x, y, m, lift in ((-0.32, -0.15, red, 0.0), (0.30, 0.18, blue, 0.08)):
            tube([(x, y, 0.15), (x, y, 0.90 + lift), (x, y, 1.35 + lift), (x, y, 1.48 + lift)], [0.19, 0.20, 0.22, 0.09], m, 9); ball((x, y, 1.66 + lift), (0.15, 0.16, 0.18), skin, 10, 8); ball((x, y, 1.74 + lift), (0.165, 0.175, 0.13), dark, 10, 6)
            tube([(x + 0.2 * (1 if x > 0 else -1), y, 1.36 + lift), (x + 0.42 * (1 if x > 0 else -1), y - 0.1, 1.62 + lift), (x + 0.45 * (1 if x > 0 else -1), y - 0.12, 1.95 + lift)], [0.07, 0.055, 0.05], skin, 6)
    # Only for the balloon far away; in your own basket real people stand, see mand.gd.
    group("volk", (0, 0, 0), volk)


def zeearend():
    """White-tailed eagle: a flying door."""
    brown = mat("brown", (0.30, 0.21, 0.14)); pale = mat("pale", (0.62, 0.51, 0.36)); white = mat("white", (0.95, 0.94, 0.90)); yellow = mat("yellow", (0.96, 0.76, 0.18)); dark = mat("dark", (0.12, 0.09, 0.07))
    tube([(0, -0.40, 0), (0, -0.10, 0), (0, 0.25, 0.01), (0, 0.44, 0.03)], [0.09, 0.15, 0.14, 0.09], brown, 11); ball((0, 0.52, 0.04), (0.085, 0.11, 0.08), pale, 10, 7); tube([(0, 0.60, 0.04), (0, 0.70, 0.03), (0, 0.74, -0.02)], [0.040, 0.030, 0.006], yellow, 7)
    v = [(math.sin(a) * r, -0.42 - math.cos(a) * r, 0) for a, r in ((-0.9, 0.05), (-0.62, 0.40), (-0.3, 0.46), (0, 0.48), (0.3, 0.46), (0.62, 0.40), (0.9, 0.05))]; obj("tail", v + [(a, b, c - 0.012) for a, b, c in v], [tuple(range(7)), tuple(range(13, 6, -1))], white, smooth=0)
    for s in (-1, 1): ball((s * 0.055, 0.575, 0.07), 0.013, dark, 6, 4); tube([(s * 0.05, -0.18, -0.12), (s * 0.05, -0.34, -0.13)], [0.03, 0.02], yellow, 5)
    group("wing_l", (-0.10, 0.10, 0.05), lambda: _wing(-1, (-0.08, 0.10, 0.05), 1.05, 0.52, brown, dark, 0.10, 0.05, 5)); group("wing_r", (0.10, 0.10, 0.05), lambda: _wing(1, (0.08, 0.10, 0.05), 1.05, 0.52, brown, dark, 0.10, 0.05, 5))

def vuurvlinder():
    """Large copper: only lives here in the Netherlands."""
    fire = mat("fire", (0.90, 0.17, 0.015)); dark = mat("dark", (0.12, 0.08, 0.07)); grey = mat("grey", (0.62, 0.64, 0.66)); k = 3.0
    tube([(0, -0.045 * k, 0), (0, 0, 0), (0, 0.035 * k, 0.004)], [0.006 * k, 0.009 * k, 0.007 * k], dark, 7)
    for s in (-1, 1): tube([(0, 0.035 * k, 0), (s * 0.018 * k, 0.075 * k, 0.015 * k)], [0.0016 * k, 0.001 * k], dark, 3)
    def flow(pts, n=4):
        """A round line through these points."""
        out = []; m = len(pts); q = [Vector((*p, 0)) for p in pts]
        for i in range(m):
            p0, p1, p2, p3 = q[i - 1], q[i], q[(i + 1) % m], q[(i + 2) % m]
            for j in range(n if i else 1): t = j / n; out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        return out
    def wing(s):
        # Fore wing: long and rounded at the tip. Hind wing: round, with an orange band along the edge.
        for y0, back, pts in ((0.012, False, ((0, 0), (0.022, 0.040), (0.058, 0.066), (0.082, 0.058), (0.078, 0.026), (0.050, -0.006))), (-0.010, True, ((0, 0), (0.044, 0.008), (0.066, -0.016), (0.060, -0.046), (0.034, -0.064), (0.010, -0.048)))):
            v = [Vector((s * p.x * k, (y0 + p.y) * k, 0.002)) for p in flow(pts)]; n = len(v); c = sum(v, Vector()) / n; at = v[0].lerp(c, 0.55)
            def ring(f, z): return [at + (q - at) * f + Vector((0, 0, z)) for q in v]
            fan = lambda name, w, m, up: obj(name, [at + Vector((0, 0, w[0].z - 0.002))] + w, [((0, i + 1, (i + 1) % n + 1) if up else (0, (i + 1) % n + 1, i + 1)) for i in range(n)], m, smooth=0)
            fan("rim", v, dark, True); fan("w", ring(0.90, 0.004), fire, True); fan("u", ring(0.96, -0.001), grey, False)
            if back: fan("deep", ring(0.66, 0.007), mat("deep", (0.30, 0.09, 0.03)), True)
            else: ball((s * 0.044 * k, (y0 + 0.030) * k, 0.007), (0.0045 * k, 0.0075 * k, 0.001), dark, 7, 3); ball((s * 0.028 * k, (y0 + 0.018) * k, 0.007), (0.003 * k, 0.005 * k, 0.001), dark, 6, 3)
    group("wing_l", (0, 0, 0), lambda: wing(-1)); group("wing_r", (0, 0, 0), lambda: wing(1))

def ooievaar():
    """Stork in the meadow, looking for frogs."""
    white = mat("white", (0.95, 0.94, 0.90)); black = mat("dark", (0.08, 0.08, 0.09)); red = mat("red", (0.86, 0.24, 0.11)); first = len(PARTS)
    ball((0, 0.02, 0.79), (0.135, 0.225, 0.145), white, 13, 9); tube([(0, 0.15, 0.83), (0, 0.255, 0.95), (0, 0.285, 1.07), (0, 0.265, 1.18)], [0.105, 0.066, 0.049, 0.043], white, 11); ball((0, 0.295, 1.235), (0.052, 0.072, 0.054), white, 11, 8); ball((0, 0.215, 0.90), (0.060, 0.05, 0.09), white, 9, 7)
    tube([(0, -0.18, 0.76), (0, -0.33, 0.70)], [0.09, 0.035], white, 9)
    for s in (-1, 1): ball((s * 0.110, -0.03, 0.815), (0.045, 0.20, 0.105), white, 11, 8); tube([(s * 0.118, -0.06, 0.745), (s * 0.095, -0.24, 0.715), (s * 0.050, -0.43, 0.675)], [0.050, 0.058, 0.014], black, 9, (0.6, 1)); tube([(s * 0.058, 0.0, 0.70), (s * 0.060, 0.0, 0.58)], [0.058, 0.026], white, 8)
    melt(first, 0.012, 1500, 6)
    for s in (-1, 1):                                                       # the long black feathers, folded over each other towards the tail
        for i in range(6): tube([(s * 0.150, 0.09 - 0.04 * i, 0.775 - 0.006 * i), (s * (0.162 - 0.008 * i), -0.08 - 0.045 * i, 0.740 + 0.006 * i), (s * (0.075 + 0.006 * i), -0.36 - 0.022 * i, 0.690 + 0.012 * i)], [0.024, 0.044, 0.008], black, 6, (0.35, 1))
    tube([(0, 0.355, 1.232), (0, 0.50, 1.175), (0, 0.655, 1.118)], [0.025, 0.017, 0.004], red, 8)
    for s in (-1, 1):
        ball((s * 0.044, 0.330, 1.248), (0.010, 0.016, 0.014), black, 7, 5); y = 0.10 * (s > 0); tube([(s * 0.060, 0.0, 0.59), (s * 0.060, -0.025 + y * 0.3, 0.32), (s * 0.060, 0.01 + y, 0.012)], [0.016, 0.019, 0.013], red, 7)
        for a in (-0.055, 0, 0.055): tube([(s * 0.060, 0.01 + y, 0.012), (s * 0.060 + a, 0.12 + y - abs(a) * 0.5, 0.008)], [0.012, 0.005], red, 5)
        tube([(s * 0.060, 0.01 + y, 0.012), (s * 0.060, -0.05 + y, 0.008)], [0.011, 0.005], red, 5)

def speed():
    """Speedboat from the eighties: needle nose, white leather and a stripe that promises too much."""
    paint = mat("verf", (0.78, 0.12, 0.16)); w = mat("white", (0.93, 0.92, 0.89)); dark = mat("dark", (0.10, 0.11, 0.13)); lea = mat("leer", (0.90, 0.86, 0.78)); steel = mat("steel", (0.78, 0.80, 0.81)); gold = mat("goud", (0.92, 0.66, 0.16)); screen = mat("screen", (0.22, 0.32, 0.38))
    sh = shell(5.9, 0.98, 0.60, 0.16, [w, paint, w, mat("vloer", (0.40, 0.42, 0.46))], 0.10, 0.5, -0.20, 0.035, 0.08, 2.0, 0.60, steel)
    for sx in (-1, 1): decal(sh, sx, (0.70, 0.05, 0.80), (0.77, 0.02, 0.92), gold, 21, 3, 0.014); decal(sh, sx, (0.80, 0.03, 0.60), (0.835, 0.02, 0.70), w, 16, 2, 0.014)
    v = []; n = 9
    for i in range(n):
        u = i / (n - 1); y = 0.45 + 2.35 * u; b = 0.96 * (1 - max(0, ((y + 2.95) / 5.9 - 0.45) / 0.55) ** 2.0) + 0.01; z = 0.66 + 0.14 * u ** 2; v += [(-b, y, z), (-b * 0.45, y, z + 0.13 * (1 - u * 0.6)), (0, y, z + 0.17 * (1 - u * 0.6)), (b * 0.45, y, z + 0.13 * (1 - u * 0.6)), (b, y, z)]
    obj("dek", v, [(i * 5 + k, i * 5 + k + 1, i * 5 + k + 6, i * 5 + k + 5) for i in range(n - 1) for k in range(4)], None, mats=[w, paint, gold], idx=[1 if k in (1, 2) else 0 for i in range(n - 1) for k in range(4)], smooth=60)
    for sx in (-1, 1): tube([(sx * 0.03 + sx * 0.10, 0.55, 0.835), (sx * 0.06, 2.4, 0.895)], [0.022, 0.012], gold, 5, (1, 0.4))
    obj("ruit", [(-0.84, 0.30, 0.70), (-0.45, 0.62, 0.80), (0.45, 0.62, 0.80), (0.84, 0.30, 0.70), (-0.76, 0.12, 0.98), (-0.40, 0.36, 1.10), (0.40, 0.36, 1.10), (0.76, 0.12, 0.98)], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6)], screen)
    tube([(-0.76, 0.12, 0.98), (-0.40, 0.36, 1.10), (0.40, 0.36, 1.10), (0.76, 0.12, 0.98)], [0.014] * 4, steel, 5); box((0, 0.42, 0.62), (1.60, 0.14, 0.30), dark, 0.03)
    for x in (0.20, 0.36, 0.52): tube([(x, 0.345, 0.68), (x, 0.335, 0.68)], [0.05] * 2, w, 10)
    def wheel(): loop((0.36, 0.20, 0.72), 0.17, 0.017, dark, 17, "xz", 0.35); [tube([(0.36, 0.20, 0.72), (0.36 + 0.16 * math.cos(a), 0.20 - 0.16 * math.sin(a) * math.sin(0.35), 0.72 + 0.16 * math.sin(a) * math.cos(0.35))], [0.014, 0.010], steel, 5) for a in (1.57, 3.66, 5.76)]
    group("wheel", (0.36, 0.20, 0.72), wheel)
    for x in (-0.38, 0.38): box((x, -0.52, 0.30), (0.56, 0.52, 0.22), lea, 0.06); box((x, -0.80, 0.60), (0.56, 0.16, 0.56), lea, 0.06, ("X", 0.12)); box((x, -0.71, 0.62), (0.30, 0.03, 0.40), paint, 0.01, ("X", 0.12))
    box((0, -1.50, 0.42), (1.45, 0.46, 0.30), lea, 0.07); box((0, -1.80, 0.62), (1.55, 0.18, 0.34), lea, 0.06); box((0, -2.30, 0.60), (1.45, 0.80, 0.10), w, 0.04)
    for sx in (-1, 1): tube([(sx * 0.62, -1.95, 0.62), (sx * 0.56, -2.25, 1.05), (sx * 0.50, -2.35, 1.12)], [0.03] * 3, steel, 7); cleat(sx * 0.72, -2.5, 0.64, steel); cleat(sx * 0.40, 1.7, 0.80, steel)
    tube([(-0.50, -2.35, 1.12), (0.50, -2.35, 1.12)], [0.03] * 2, steel, 7); outboard(-2.92, 0.70, 1.15, (0.78, 0.12, 0.16), (0.93, 0.92, 0.89), 0)
    krat(0.0, -1.05, 0.085)

def rubber():
    """Rubber boat with a hard bottom: fat grey tubes and one bench."""
    paint = mat("verf", (0.90, 0.40, 0.08)); grey = mat("grijs", (0.30, 0.33, 0.36)); w = mat("white", (0.88, 0.88, 0.85)); dark = mat("dark", (0.10, 0.11, 0.13)); rope = mat("rope", (0.86, 0.82, 0.70)); plank_ = mat("plank", (0.60, 0.44, 0.26))
    def shape(u, s, inner):
        b = 0.70 * (1 - max(0, (u - 0.5) / 0.5) ** 2.4) + 0.03; k = -0.20 + 0.48 * max(0, (u - 0.65) / 0.35) ** 2
        if inner: b = max(0.004, b - 0.05); k = max(k + 0.05, 0.04)
        return b * min(1, s * 1.5), -2.0 + 3.9 * u, k + (0.30 - k) * max(0, (s - 0.4) / 0.6)
    MATS["wood"] = grey; hull(shape, [w, w, w, mat("vloer", (0.52, 0.54, 0.54))], 0.02)
    path = [(-0.80, -2.25, 0.36), (-0.80, -1.0, 0.36), (-0.80, 0.4, 0.38), (-0.72, 1.2, 0.43), (-0.46, 1.85, 0.52), (0, 2.10, 0.58), (0.46, 1.85, 0.52), (0.72, 1.2, 0.43), (0.80, 0.4, 0.38), (0.80, -1.0, 0.36), (0.80, -2.25, 0.36)]
    tube(*soft(path, [0.13] + [0.235] * 9 + [0.13], 2), paint, 12)
    for sx in (-1, 1):
        for y in (-1.5, -0.4, 0.7): tube([(sx * 0.80, y - 0.07, 0.365), (sx * 0.80, y + 0.07, 0.367)], [0.243] * 2, grey, 14, round_ends=False)
        P = [(sx * 0.98, -1.9 + 0.35 * k, 0.50 - 0.05 * (k % 2)) for k in range(9)]; tube(P, [0.011] * 9, rope, 4); box((sx * 0.80, -0.95, 0.60), (0.12, 0.34, 0.03), dark, 0.01)
    box((0, -1.95, 0.32), (1.20, 0.09, 0.62), plank_, 0.02); box((0, -0.35, 0.42), (1.25, 0.30, 0.05), plank_, 0.01); box((0, 1.15, 0.36), (0.80, 0.70, 0.04), plank_, 0.01)
    outboard(-2.02, 0.62, 1.05, (0.95, 0.95, 0.92), (0.10, 0.11, 0.13), 0.62); krat(0.0, 0.35, 0.05); tube([(0.45, -1.4, 0.10), (0.45, -1.4, 0.34)], [0.13] * 2, mat("tank", (0.75, 0.12, 0.10)), 11); coil((0, 1.2, 0.39), rope, 0.14)

def zwaan():
    """Pedal boat in the shape of a swan that somebody has put an engine in."""
    w = mat("verf", (0.95, 0.94, 0.90)); sh = mat("schaduw", (0.70, 0.75, 0.82)); bill = mat("snavel", (0.94, 0.44, 0.08)); dark = mat("dark", (0.07, 0.07, 0.08)); seat = mat("seat", (0.86, 0.40, 0.50)); steel = mat("steel", (0.62, 0.64, 0.66)); inn = mat("inn", (0.70, 0.76, 0.78))
    shell(3.8, 0.98, 0.52, 0.10, [sh, w, w, inn], 0.30, 0.5, -0.14, 0.05, 0.08, 2.6, rimmat=w)
    for sx in (-1, 1):                                                       # wings: long feathers under a round shoulder
        for k in range(6): u = k / 5; tube(*soft([(sx * (1.00 + 0.02 * k), 0.15 - 0.20 * k, 0.60 + 0.05 * k), (sx * (1.06 + 0.015 * k), -0.45 - 0.20 * k, 0.60 + 0.075 * k), (sx * (0.98 - 0.01 * k), -0.98 - 0.17 * k, 0.72 + 0.10 * k)], [0.13, 0.15, 0.03], 2), sh if k % 2 else w, 7, (0.45, 1.1))
        ball((sx * 1.02, -0.10, 0.70), (0.13, 0.50, 0.27), w, 12, 7)
    for x, h in ((-0.42, 0.86), (-0.22, 1.02), (0, 1.12), (0.22, 1.02), (0.42, 0.86)): tube(*soft([(x * 0.6, -1.45, 0.48), (x * 1.0, -1.85, 0.66), (x * 1.35, -2.12, h)], [0.20, 0.17, 0.03], 2), w if abs(x) != 0.22 else sh, 7, (1, 0.6))
    neck = [(0, 1.22, 0.40), (0, 1.62, 0.80), (0, 1.74, 1.22), (0, 1.55, 1.62), (0, 1.40, 1.94), (0, 1.50, 2.16), (0, 1.70, 2.16), (0, 1.88, 2.09)]; tube(*soft(neck, [0.36, 0.25, 0.185, 0.155, 0.150, 0.180, 0.185, 0.10], 3), w, 12)
    tube(*soft([(0, 1.86, 2.10), (0, 2.05, 2.05), (0, 2.26, 1.99)], [0.105, 0.085, 0.035], 2), bill, 9, (1.15, 0.65)); ball((0, 1.90, 2.19), (0.07, 0.09, 0.06), dark, 9, 6)
    for sx in (-1, 1): ball((sx * 0.150, 1.74, 2.20), (0.03, 0.05, 0.05), dark, 9, 6); ball((sx * 0.172, 1.755, 2.218), 0.013, w, 5, 4)
    tube([(0, 1.545, 1.60), (0, 1.505, 1.70)], [0.185] * 2, seat, 12); [tube([(sx * 0.02, 1.70, 1.60), (sx * 0.13, 1.72, 1.66), (sx * 0.22, 1.72, 1.65)], [0.03, 0.09, 0.07], seat, 7, (1, 0.6)) for sx in (-1, 1)]; ball((0, 1.72, 1.62), 0.045, seat, 7, 5)
    box((0, -0.55, 0.36), (1.35, 0.50, 0.12), seat, 0.05); box((0, -0.85, 0.66), (1.35, 0.12, 0.52), seat, 0.05, ("X", 0.12)); box((0, 0.35, 0.22), (0.24, 0.40, 0.22), sh, 0.03)
    def wheel(): tube([(0, 0.20, 0.62), (0, 0.10, 0.84)], [0.018] * 2, steel, 6); tube([(-0.22, 0.06, 0.86), (0.22, 0.06, 0.86)], [0.022] * 2, dark, 7)
    group("wheel", (0, 0.20, 0.62), wheel); tube([(0, 0.35, 0.30), (0, 0.20, 0.62)], [0.03, 0.025], steel, 7)
    for sx in (-1, 1): tube([(sx * 0.12, 0.35, 0.24), (sx * 0.28, 0.42, 0.24)], [0.02] * 2, steel, 5); box((sx * 0.30, 0.42, 0.24), (0.14, 0.09, 0.03), dark, 0.008)
    outboard(-1.92, 0.56, 0.72, (0.86, 0.40, 0.50), (0.95, 0.94, 0.90), 0); krat(0.0, 0.88, 0.085)

def ski():
    """Water scooter, the kind you hear before you see it."""
    paint = mat("verf", (0.12, 0.62, 0.56)); dark = mat("dark", (0.10, 0.11, 0.13)); w = mat("white", (0.92, 0.92, 0.88)); black = mat("rubber", (0.06, 0.06, 0.07)); hot = mat("roze", (0.94, 0.26, 0.50)); lamp = mat("lamp", (1.0, 0.96, 0.80))
    sh = shell(3.0, 0.52, 0.42, 0.10, [dark, w, paint, dark], 0.05, 0.5, -0.14, 0.02, 0.10, 2.4, rimmat=black)
    tube(*soft([(0, -1.25, 0.46), (0, -0.5, 0.60), (0, 0.25, 0.66), (0, 0.9, 0.60), (0, 1.40, 0.44)], [0.24, 0.27, 0.31, 0.33, 0.12], 2), paint, 14, (1.12, 0.72)); tube(*soft([(0, -1.15, 0.74), (0, -0.62, 0.80), (0, -0.40, 0.78), (0, 0.10, 0.80)], [0.14, 0.18, 0.16, 0.13], 2), dark, 12, (1.05, 0.62))
    box((0, 0.62, 0.92), (0.40, 0.46, 0.18), paint, 0.07, ("X", -0.35)); obj("screen", [(-0.22, 0.62, 1.00), (0.22, 0.62, 1.00), (0.14, 0.46, 1.18), (-0.14, 0.46, 1.18)], [(0, 1, 2, 3)], mat("screen", (0.22, 0.32, 0.38)))
    group("wheel", (0, 0.42, 0.98), lambda: (tube([(-0.38, 0.34, 1.04), (-0.12, 0.42, 1.02), (0.12, 0.42, 1.02), (0.38, 0.34, 1.04)], [0.026] * 4, black, 8), box((0, 0.42, 1.02), (0.16, 0.10, 0.08), dark, 0.02)))
    for sx in (-1, 1):
        box((sx * 0.37, -0.35, 0.26), (0.20, 1.5, 0.04), black, 0.01); ball((sx * 0.20, 1.24, 0.56), (0.085, 0.12, 0.055), lamp, 9, 6)
        for k in range(3): decal(sh, sx, (0.62, 0.10 + k * 0.17, 0.20 + k * 0.17), (0.96, 0.20 + k * 0.17, 0.27 + k * 0.17), hot if k % 2 == 0 else w)
        box((sx * 0.46, -0.35, 0.44), (0.05, 1.3, 0.03), paint, 0.01)
        tube([(sx * 0.30, -0.4, 0.56), (sx * 0.30, 0.6, 0.62)], [0.022] * 2, hot, 6, (0.5, 1))
    tube([(0, -1.48, 0.12), (0, -1.62, 0.12)], [0.09, 0.075], dark, 10); tube([(-0.18, -1.22, 0.70), (0, -1.34, 0.74), (0.18, -1.22, 0.70)], [0.018] * 3, w, 6)

def eiland():
    """The big raft of the summer: blue drums, a bar, a slide and everybody you know. Lies along x."""
    w1 = mat("wood1", (0.62, 0.46, 0.29)); w2 = mat("wood2", (0.50, 0.36, 0.22)); drum = mat("drum", (0.10, 0.30, 0.62)); lid = mat("lid", (0.07, 0.20, 0.44)); w = mat("white", (0.92, 0.90, 0.84)); dark = mat("dark", (0.10, 0.10, 0.11)); red = mat("red", (0.82, 0.20, 0.14)); yel = mat("yel", (0.96, 0.74, 0.14)); crate = mat("crate", (0.90, 0.64, 0.10)); gl = mat("glassg", (0.12, 0.34, 0.16)); steel = mat("steel", (0.70, 0.72, 0.73)); teal = mat("teal", (0.12, 0.52, 0.50)); reed = mat("riet", (0.70, 0.58, 0.34)); rope = mat("rope", (0.80, 0.70, 0.50)); warm = mat("lamp", (1.0, 0.86, 0.50)); sofa = mat("sofa", (0.62, 0.30, 0.20))
    for y in (-3.25, -1.1, 1.1, 3.25):
        for k in range(10): x = -5.4 + k * 1.2; tube([(x - 0.52, y, 0.02), (x - 0.50, y, 0.02), (x + 0.50, y, 0.02), (x + 0.52, y, 0.02)], [0.27, 0.32, 0.32, 0.27], drum, 11, round_ends=False); tube([(x - 0.18, y, 0.02), (x - 0.14, y, 0.02)], [0.335] * 2, lid, 11, round_ends=False)
    for k in range(34): box((-5.94 + k * 0.36, 0, 0.42), (0.342, 7.6, 0.055), w1 if k % 3 else w2, 0)
    for y in (-3.3, -1.1, 1.1, 3.3): box((0, y, 0.36), (12.1, 0.14, 0.08), w2, 0)
    # Bar with a thatched roof, stools in front of it.
    for x, y in ((-5.4, 3.3), (-2.4, 3.3), (-5.4, 1.9), (-2.4, 1.9)): tube([(x, y, 0.44), (x, y, 2.75)], [0.05] * 2, w2, 7)
    obj("dak", [(-5.9, 3.8, 2.62), (-1.9, 3.8, 2.62), (-1.9, 1.35, 2.62), (-5.9, 1.35, 2.62), (-4.9, 2.6, 3.6), (-2.9, 2.6, 3.6)], [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (3, 2, 1, 0)], reed); tube([(-5.0, 2.6, 3.58), (-2.8, 2.6, 3.58)], [0.11] * 2, w2, 7)
    box((-3.9, 1.95, 0.95), (3.0, 0.42, 1.0), w2, 0.02); box((-3.9, 1.90, 1.48), (3.2, 0.62, 0.07), w1, 0.02); [box((-5.05 + k * 0.58, 1.72, 0.95), (0.50, 0.03, 0.85), [teal, yel, red, w][k % 4], 0.01) for k in range(5)]
    for k in range(4): x = -5.0 + k * 0.75; tube([(x, 1.10, 0.45), (x, 1.10, 1.02)], [0.05, 0.035], steel, 7); tube([(x, 1.10, 1.02), (x, 1.10, 1.10)], [0.19] * 2, red, 12); loop((x, 1.10, 0.68), 0.15, 0.014, steel, 13, "xy", seg=4)
    for k in range(7): bottle(-5.2 + k * 0.42 + 0.05 * (k % 3), 1.95 + 0.07 * (k % 2), 1.52, gl, w)
    for k in range(3): box((-5.3 + 0.52 * k, 3.35, 0.60), (0.46, 0.34, 0.28), crate, 0.01); box((-5.3 + 0.52 * k, 3.35, 0.90), (0.46, 0.34, 0.28), crate, 0.01)
    # Slide into the water, with a ladder.
    for sx in (-1, 1): tube([(4.4 + sx * 0.38, -1.6, 0.44), (4.4 + sx * 0.38, -1.6, 2.65)], [0.045] * 2, steel, 6)
    for k in range(6): tube([(4.02, -1.62, 0.70 + k * 0.34), (4.78, -1.62, 0.70 + k * 0.34)], [0.028] * 2, steel, 5)
    q = [(-1.6, 2.45), (-2.1, 2.42), (-2.9, 1.80), (-3.7, 1.05), (-4.5, 0.62), (-5.2, 0.52)]; v = []
    for y, z in q: v += [(3.98, y, z + 0.24), (4.02, y, z), (4.78, y, z), (4.82, y, z + 0.24)]
    f = [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for i in range(5) for k in range(3)]; obj("glij", v, f, yel, smooth=60); obj("glij2", [(a, b, c - 0.03) for a, b, c in v], [t[::-1] for t in f], yel, smooth=60); tube([(4.4, -3.6, 0.45), (4.4, -3.6, 1.10)], [0.05] * 2, steel, 6)
    # Lounge: sofas round a table of crates, a carpet, speakers and a parasol.
    box((1.4, 0.6, 0.455), (4.2, 3.0, 0.02), mat("kleed", (0.60, 0.16, 0.18)), 0); box((1.4, 0.6, 0.462), (3.8, 2.6, 0.02), mat("kleed2", (0.84, 0.72, 0.50)), 0)
    for (x, y, sx_, sy_, bx, by) in ((1.4, 2.25, 2.4, 0.85, 0, 0.36), (-0.75, 0.6, 0.85, 2.0, -0.36, 0)): box((x, y, 0.68), (sx_, sy_, 0.36), sofa, 0.07); box((x + bx, y + by, 1.02), (sx_ if by else 0.22, 0.22 if by else sy_, 0.55), sofa, 0.07)
    box((1.3, 0.55, 0.62), (0.95, 0.70, 0.28), crate, 0.02); box((1.3, 0.55, 0.78), (1.25, 0.85, 0.04), w1, 0.01); [bottle(1.3 + a, 0.55 + b, 0.80, gl, w) for a, b in ((-0.4, 0.2), (-0.1, -0.2), (0.2, 0.15), (0.45, -0.2))]; box((1.15, 0.45, 0.83), (0.30, 0.30, 0.05), red, 0.01)
    for x in (-1.6, 3.6): box((x, 3.25, 0.98), (0.62, 0.50, 1.10), dark, 0.03); [tube([(x, 2.995, z), (x, 2.975, z)], [r] * 2, steel, 13, round_ends=False) for z, r in ((0.78, 0.20), (1.26, 0.13))]
    tube([(3.2, 0.9, 0.44), (3.2, 0.9, 3.1)], [0.035] * 2, w, 7); n = 16; v = [(3.2, 0.9, 3.25)] + [(3.2 + 1.7 * math.cos(a), 0.9 + 1.7 * math.sin(a), 2.72) for a in np.linspace(0, 2 * math.pi, n, False)]; obj("parasol", v, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)], None, mats=[teal, w], idx=[(k // 2) % 2 for k in range(n)], smooth=20)
    ball((-1.9, -2.6, 1.00), (0.34, 0.34, 0.22), dark, 14, 8); [tube([(-1.9 + 0.12 * math.cos(a), -2.6 + 0.12 * math.sin(a), 0.9), (-1.9 + 0.32 * math.cos(a), -2.6 + 0.32 * math.sin(a), 0.44)], [0.02] * 2, dark, 5) for a in (0.4, 2.5, 4.6)]
    for x, y, c in ((-4.4, -1.4, teal), (-3.1, -1.6, yel)): box((x, y, 0.52), (0.72, 1.9, 0.12), c, 0.04); box((x, y + 0.80, 0.68), (0.70, 0.55, 0.08), c, 0.03, ("X", 0.6))
    # Flag, lights along poles, tyres round the edge, ladder, a sign.
    P = [(-5.9, -3.7), (-5.9, 3.7), (5.9, 3.7), (5.9, -3.7)]
    for x, y in P: tube([(x, y, 0.4), (x, y, 2.6)], [0.045, 0.035], w2, 6)
    for a, b in zip(P, P[1:]):
        m = 13; q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 2.56 - 2.2 * t * (1 - t)) for t in np.linspace(0, 1, m)]; tube(q, [0.010] * m, dark, 4); [ball((x, y, z - 0.07), 0.055, warm, 6, 4) for x, y, z in q[1:-1]]
    tube([(5.9, 3.7, 2.6), (5.9, 3.7, 4.6)], [0.03, 0.02], w, 6); [box((5.35, 3.7, 4.40 - k * 0.22), (1.1, 0.02, 0.22), c, 0) for k, c in enumerate((red, w, mat("blauw", (0.12, 0.24, 0.55))))]
    tyre = mat("tyre", (0.07, 0.07, 0.075))
    for x in (-4.8, -2.4, 0, 2.4): loop((x, 3.92, 0.22), 0.26, 0.09, tyre, 15, "xz"); loop((x, -3.92, 0.22), 0.26, 0.09, tyre, 15, "xz")
    for sx in (-1, 1): tube([(0.9 + sx * 0.25, -3.75, 0.95), (0.9 + sx * 0.25, -3.95, 0.85), (0.9 + sx * 0.25, -3.95, -0.6)], [0.025] * 3, steel, 6)
    for z in (0.2, -0.1): tube([(0.65, -3.95, z), (1.15, -3.95, z)], [0.022] * 2, steel, 5)

def _vlag(m, paal):
    """The pole at the corner of the raft with a cloth on it."""
    paal(-3.55, 2.85, 3.0); v = [(-3.50 + 1.15 * i / 6, 2.85 + 0.07 * math.sin(i * 1.4), 2.92 - 0.02 * i - z) for z in (0, 0.72) for i in range(7)]; f = [(i, i + 1, i + 8, i + 7) for i in range(6)]
    obj("tray", v, f + [q[::-1] for q in f], m, smooth=60)


def bouwsel():
    """The raft you build yourselves in one summer. Every job adds a piece, and every piece is a group of its own."""
    def part(name): GROUP[0] = name; PIVOT[name] = Vector((0, 0, 0))
    SEGMENTS[0] = 1; Z = 0.45
    old = mat("old", (0.52, 0.40, 0.28)); old2 = mat("old2", (0.43, 0.33, 0.24)); new = mat("new", (0.74, 0.55, 0.33)); new2 = mat("new2", (0.66, 0.47, 0.27)); beam = mat("beam", (0.36, 0.26, 0.17)); drum = mat("drum", (0.10, 0.34, 0.68)); lid = mat("lid", (0.07, 0.22, 0.48)); w = mat("white", (0.93, 0.91, 0.85)); dark = mat("dark", (0.11, 0.11, 0.12)); red = mat("red", (0.82, 0.17, 0.13)); yel = mat("yel", (0.96, 0.74, 0.14)); crate = mat("crate", (0.92, 0.66, 0.10)); gl = mat("glassg", (0.12, 0.36, 0.18)); steel = mat("steel", (0.70, 0.72, 0.73)); teal = mat("teal", (0.12, 0.52, 0.50)); rope = mat("rope", (0.82, 0.72, 0.52)); gold = mat("gold", (0.95, 0.70, 0.18)); blue = mat("blauw", (0.14, 0.32, 0.72)); warm = mat("lamp", (1.0, 0.88, 0.52)); reed = mat("riet", (0.76, 0.63, 0.38)); reed2 = mat("riet2", (0.62, 0.50, 0.29)); tyre = mat("tyre", (0.075, 0.075, 0.08))
    def vat(x, y, L=1.06): tube([(x - L / 2 - 0.02, y, 0.04), (x - L / 2, y, 0.04), (x + L / 2, y, 0.04), (x + L / 2 + 0.02, y, 0.04)], [0.27, 0.31, 0.31, 0.27], drum, 12, round_ends=False); [tube([(x + d, y, 0.04), (x + d + 0.05, y, 0.04)], [0.325] * 2, lid, 12, round_ends=False) for d in (-0.24, 0.19)]
    def paal(x, y, h=2.6, m=None, r=0.045): tube([(x, y, 0.36), (x, y, h)], [r, r * 0.8], m or beam, 7)
    # What you start with: a few drums, some old planks and hope.
    part("begin")
    for y in (-1.15, 1.15): vat(-1.25, y); vat(1.25, y)
    for y in (-1.35, 0, 1.35): box((0, y, 0.34), (4.2, 0.12, 0.10), beam, 0)
    for k in range(13): j = 0.09 * math.sin(k * 5.1); box((-1.86 + k * 0.31, j, 0.42), (0.27, 3.05 + 0.24 * math.sin(k * 2.7), 0.05), old if k % 3 else old2, 0.006, ((0, 0, 1), 0.012 * math.sin(k * 3.3)))
    part("koffer"); box((0.05, -0.10, 0.63), (0.98, 0.62, 0.36), red, 0.05); [box((0.05 + sx * 0.33, -0.10, 0.635), (0.07, 0.635, 0.375), dark, 0.02) for sx in (-1, 1)]; [tube([(0.05 + sx * 0.12, -0.41, 0.66), (0.05 + sx * 0.10, -0.47, 0.66)], [0.016] * 2, steel, 5) for sx in (-1, 1)]; tube([(-0.05, -0.47, 0.66), (0.15, -0.47, 0.66)], [0.024] * 2, dark, 6); [box((x, y, 0.817), (0.17, 0.12, 0.006), c, 0, ((0, 0, 1), r)) for x, y, c, r in ((-0.10, 0.05, yel, 0.3), (0.16, -0.22, teal, -0.2), (0.17, 0.06, w, 0.1))]; bottle(-0.14, -0.24, 0.82, gl, w); bottle(0.02, -0.02, 0.82, gl, w)
    part("kratten")
    for x, y, r in ((-1.02, -0.25, 0.2), (1.02, -0.62, -0.25)):
        for z in (0.58, 0.86): box((x, y, z), (0.48, 0.38, 0.26), crate, 0.015, ((0, 0, 1), r)); box((x, y, z + 0.02), (0.30, 0.39, 0.07), beam, 0, ((0, 0, 1), r))
        box((x, y, 1.02), (0.46, 0.36, 0.07), teal if x < 0 else red, 0.03, ((0, 0, 1), r))
    # Six drums more, a strip of deck and a board to jump off.
    part("vaten")
    for y in (-2.55, 2.55): vat(-2.7, y); vat(0, y); vat(2.75, y)
    for y in (-2.7, 0.0, 2.7): box((0, y, 0.355), (7.3, 0.12, 0.09), beam, 0)
    for k in range(18): box((2.93, -2.86 + k * 0.336, 0.42), (1.50, 0.30, 0.05), old if k % 4 else old2, 0.006)
    box((3.1, -4.05, 0.625), (0.52, 3.15, 0.07), teal, 0.012); box((3.1, -5.42, 0.627), (0.535, 0.32, 0.076), w, 0.012)
    for y in (-2.62, -2.92): box((3.1, y, 0.52), (0.62, 0.12, 0.16), beam, 0)
    # The name of the raft: a board with a suitcase on it, and a flag.
    part("naam"); _vlag(yel, paal); [box((-2.98, 2.85 + s * 0.085, 2.50), (0.44, 0.012, 0.26), red, 0) for s in (-1, 1)]; [box((-2.98, 2.85 + s * 0.085, 2.66), (0.16, 0.014, 0.05), dark, 0) for s in (-1, 1)]
    # Other flags for the same pole, once you live there.
    part("naam_piraat"); _vlag(dark, paal)
    for s in (-1, 1):
        y = 2.85 + s * 0.088; box((-2.98, y, 2.60), (0.27, 0.014, 0.23), w, 0); box((-2.98, y, 2.45), (0.17, 0.014, 0.10), w, 0); [box((-2.98 + d * 0.065, y + s * 0.008, 2.60), (0.07, 0.012, 0.08), dark, 0) for d in (-1, 1)]
        [box((-2.98, y - s * 0.004, 2.36), (0.52, 0.010, 0.055), w, 0, ("Y", a)) for a in (-0.35, 0.35)]
    part("naam_oranje"); _vlag(mat("oranje", (0.98, 0.45, 0.06)), paal); [box((-2.98, 2.85 + s * 0.088, 2.50 + z), (0.40 - abs(z) * 0.6, 0.014, 0.10), w, 0) for s in (-1, 1) for z in (-0.18, -0.02, 0.14)]
    part("naam_kikker"); green = mat("kikkergroen", (0.36, 0.66, 0.20)); _vlag(mat("lucht", (0.55, 0.80, 0.90)), paal)
    for s in (-1, 1):
        y = 2.85 + s * 0.088; box((-2.98, y, 2.48), (0.50, 0.014, 0.28), green, 0); box((-2.98, y + s * 0.008, 2.42), (0.34, 0.012, 0.035), dark, 0)
        for d in (-1, 1): box((-2.98 + d * 0.16, y, 2.66), (0.15, 0.014, 0.13), green, 0); box((-2.98 + d * 0.16, y + s * 0.008, 2.67), (0.08, 0.012, 0.08), w, 0); box((-2.98 + d * 0.16, y + s * 0.012, 2.67), (0.035, 0.012, 0.045), dark, 0)
    part("naam_bier"); _vlag(red, paal)
    for s in (-1, 1): y = 2.85 + s * 0.088; box((-3.02, y, 2.47), (0.27, 0.014, 0.32), yel, 0); box((-3.02, y, 2.68), (0.33, 0.016, 0.11), w, 0); box((-2.83, y, 2.49), (0.13, 0.013, 0.20), w, 0); box((-2.845, y + s * 0.004, 2.49), (0.07, 0.013, 0.12), red, 0)
    # What may float beside it: a flamingo to lie on, a slide, and a tub with hot water.
    X, Y = -2.3, -4.85
    part("flamingo"); pink = mat("flamingo", (0.97, 0.42, 0.58)); pink2 = mat("flamingo2", (0.99, 0.62, 0.72)); loop((X, Y, 0.20), 0.92, 0.33, pink, 25, "xy", seg=12)
    tube([(X, Y - 0.86, 0.36), (X, Y - 1.10, 0.85), (X, Y - 0.92, 1.35), (X, Y - 0.98, 1.72), (X, Y - 1.22, 1.80)], [0.21, 0.17, 0.145, 0.15, 0.17], pink, 12); tube([(X, Y - 1.30, 1.79), (X, Y - 1.46, 1.68), (X, Y - 1.50, 1.54)], [0.105, 0.085, 0.03], w, 9); tube([(X, Y - 1.475, 1.62), (X, Y - 1.50, 1.52)], [0.070, 0.02], dark, 8)
    for s in (-1, 1): ball((X + s * 0.145, Y - 1.18, 1.86), 0.035, dark, 7, 5); ball((X + s * 0.92, Y + 0.12, 0.50), (0.17, 0.52, 0.26), pink2, 10, 7)
    ball((X, Y + 0.98, 0.58), (0.30, 0.22, 0.34), pink2, 10, 7); tube([(X, Y, 0.06), (X, Y, 0.10)], [0.80] * 2, pink2, 18, round_ends=False); tube([(X + 0.3, Y + 0.95, 0.3), (X + 0.2, -3.45, 0.30), (X + 0.1, -3.05, 0.45)], [0.018] * 3, rope, 5)
    part("glijbaan"); X = -2.3; n = 9; q = [(-2.75 - 2.75 * t, 1.72 - 1.62 * t + 0.16 * math.sin(2 * math.pi * t) + 0.22 * max(0, t - 0.72) ) for t in np.linspace(0, 1, n)]
    v = [(X + a, y, z + b) for y, z in q for a, b in ((-0.36, 0.20), (-0.30, 0.0), (0.30, 0.0), (0.36, 0.20))]; f = [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for i in range(n - 1) for k in range(3)]
    obj("tray", v, f + [k[::-1] for k in f], None, mats=[yel, blue], idx=[1 if k % 3 == 1 else 0 for k in range(len(f))] * 2, smooth=60)
    for s in (-1, 1): tube([(X + s * 0.33, -1.95, 0.44), (X + s * 0.33, -2.72, 1.74), (X + s * 0.33, -2.60, 2.30), (X + s * 0.33, -2.30, 1.95)], [0.035] * 4, red, 7); tube([(X + s * 0.30, -2.80, 0.44), (X + s * 0.30, -2.80, 1.66)], [0.04] * 2, beam, 6)
    for k in range(5): box((X, -2.05 - k * 0.135, 0.66 + k * 0.235), (0.64, 0.11, 0.04), new, 0.004)
    part("hottub"); X, Y = -2.3, -4.55
    for s in (-1, 1): vat(X, Y + s * 0.80, 2.1)
    for k in range(7): box((X - 1.05 + k * 0.35, Y, 0.40), (0.33, 2.45, 0.05), old if k % 3 else old2, 0.005)
    for k in range(20): a = k * 2 * math.pi / 20; box((X + 0.86 * math.cos(a), Y + 0.86 * math.sin(a), 0.84), (0.07, 0.268, 0.84), new if k % 2 else new2, 0.004, ("Z", a))
    for z in (0.60, 1.10): loop((X, Y, z), 0.905, 0.022, steel, 25, "xy", seg=4)
    obj("tray", [(X + 0.85 * math.cos(k * math.pi / 10), Y + 0.85 * math.sin(k * math.pi / 10), 1.12) for k in range(20)], [tuple(range(20))], mat("badwater", (0.42, 0.80, 0.82))); ball((X + 0.30, Y - 0.50, 1.17), (0.09, 0.12, 0.07), yel, 9, 6); ball((X + 0.30, Y - 0.56, 1.27), 0.058, yel, 8, 6); box((X + 0.30, Y - 0.63, 1.26), (0.05, 0.05, 0.02), red, 0)
    tube([(X - 0.92, Y - 0.80, 0.42), (X - 0.92, Y - 0.80, 1.02)], [0.20] * 2, dark, 12, round_ends=False); tube([(X - 0.92, Y - 0.80, 1.0), (X - 0.92, Y - 0.80, 2.15)], [0.065] * 2, dark, 9, round_ends=False); tube([(X - 0.92, Y - 0.80, 2.18), (X - 0.92, Y - 0.80, 2.27)], [0.13, 0.02], dark, 9, round_ends=False)
    part("banden")
    for x in (-3.0, -1.5, 0.0, 1.5): loop((x, -3.12, 0.22), 0.27, 0.09, tyre, 15, "xz"); loop((x, 3.12, 0.22), 0.27, 0.09, tyre, 15, "xz")
    for y in (-1.6, 0, 1.6): loop((-3.86, y, 0.22), 0.27, 0.09, tyre, 15, "yz"); loop((3.86, y, 0.22), 0.27, 0.09, tyre, 15, "yz")
    # A cable drum on its side with the tea tray of your grandmother.
    part("theeblad"); X, Y = 1.55, 0.35; [tube([(X, Y, z), (X, Y, z + 0.05)], [0.40] * 2, new2, 18, round_ends=False) for z in (0.45, 0.88)]; tube([(X, Y, 0.48), (X, Y, 0.90)], [0.17] * 2, beam, 10, round_ends=False)
    tube([(X, Y, 0.935), (X, Y, 0.95), (X, Y, 0.985)], [0.30, 0.31, 0.335], steel, 20, round_ends=False); tube([(X, Y, 0.986), (X, Y, 0.989)], [0.30] * 2, w, 20, round_ends=False); ball((X, Y + 0.04, 1.08), (0.105, 0.105, 0.09), blue, 12, 7); tube([(X + 0.09, Y + 0.04, 1.07), (X + 0.19, Y + 0.04, 1.13)], [0.024, 0.014], blue, 6); [tube([(X + a, Y + b, 0.99), (X + a, Y + b, 1.055)], [0.034, 0.045], w, 9, round_ends=False) for a, b in ((-0.16, -0.10), (0.03, -0.19), (0.19, -0.10))]
    part("bank"); s1 = mat("sofa", (0.28, 0.46, 0.34)); s2 = mat("sofa2", (0.36, 0.55, 0.41))
    box((0, 1.18, 0.66), (2.15, 0.82, 0.30), s1, 0.06); box((0, 1.52, 0.98), (2.15, 0.24, 0.66), s1, 0.09)
    for sx in (-1, 1): box((sx * 1.08, 1.14, 0.80), (0.24, 0.88, 0.52), s1, 0.09)
    for k in (-1, 0, 1): box((k * 0.64, 1.08, 0.83), (0.61, 0.66, 0.15), s2, 0.05); box((k * 0.64, 1.38, 1.05), (0.59, 0.14, 0.44), s2, 0.06, ((1, 0, 0), -0.15))
    box((-0.75, 1.22, 1.04), (0.38, 0.13, 0.36), yel, 0.05, ((1, 0, 0), -0.4)); box((0.80, 1.22, 1.04), (0.36, 0.13, 0.34), red, 0.05, ((1, 0, 0), -0.35))
    part("vuurkorf"); X, Y = -1.62, -1.02; tube([(X, Y, 0.70), (X, Y, 0.74), (X, Y, 1.02)], [0.18, 0.24, 0.32], dark, 12, round_ends=False); [tube([(X + 0.22 * math.cos(a), Y + 0.22 * math.sin(a), 0.74), (X + 0.30 * math.cos(a), Y + 0.30 * math.sin(a), 0.44)], [0.018] * 2, dark, 5) for a in (0.5, 2.6, 4.7)]; [tube([(X - 0.20 * math.cos(a), Y - 0.20 * math.sin(a), 1.00), (X + 0.20 * math.cos(a), Y + 0.20 * math.sin(a), 1.10)], [0.045] * 2, beam, 6) for a in (0.2, 1.2, 2.3)]; tube([(X, Y, 1.02), (X, Y, 1.04)], [0.29] * 2, mat("gloed", (1.0, 0.42, 0.08)), 12, round_ends=False)
    # A real floor, from wood that belonged to somebody else.
    part("vloer")
    for k in range(18):
        y = -2.86 + k * 0.336
        for a, b in ((-3.72, -2.10),): box(((a + b) / 2, y, 0.422), (b - a, 0.322, 0.055), new if (k * 7) % 5 else new2, 0.006)
        if abs(y) > 1.62: box((0.04, y, 0.422), (4.24, 0.322, 0.055), new2 if (k * 3) % 4 == 0 else new, 0.006)
    for sx in (-1, 1): box((sx * 3.74, 0, 0.40), (0.07, 6.1, 0.13), beam, 0.01)
    for sy in (-1, 1): box((0 if sy > 0 else -0.55, sy * 3.05, 0.40), (7.5 if sy > 0 else 6.4, 0.07, 0.13), beam, 0.01)
    # The sign of the brigadier: 6 km an hour, face up.
    part("bord"); box((-2.75, -1.15, 0.455), (0.95, 0.95, 0.02), old2, 0); tube([(-2.75, -1.15, 0.466), (-2.75, -1.15, 0.490)], [0.40] * 2, red, 22, round_ends=False); tube([(-2.75, -1.15, 0.491), (-2.75, -1.15, 0.496)], [0.315] * 2, w, 22, round_ends=False); loop((-2.75, -1.24, 0.500), 0.085, 0.028, dark, 13, "xy", seg=5); tube([(-2.838, -1.24, 0.500), (-2.825, -1.10, 0.500), (-2.755, -1.00, 0.500), (-2.68, -0.985, 0.500)], [0.028] * 4, dark, 5)
    part("licht"); paal(3.55, 2.85, 2.25); tube([(3.55, 2.85, 2.25), (3.55, 2.85, 2.31)], [0.15] * 2, dark, 12, round_ends=False); tube([(3.55, 2.85, 2.31), (3.55, 2.85, 2.44), (3.55, 2.85, 2.53)], [0.13, 0.125, 0.07], mat("zwaai", (0.12, 0.36, 1.0)), 12)
    part("motor"); box((-0.6, -3.10, 0.46), (0.62, 0.10, 0.44), beam, 0.01); moved(lambda: outboard(-3.17, 0.64, 0.95, (0.96, 0.74, 0.14), (0.16, 0.40, 0.34), 0.66), (-0.6, 0, 0))
    part("hangmat"); paal(-3.52, -2.75, 1.9); paal(-3.52, 1.35, 1.9); n = 13; v = []
    for i in range(n):
        u = i / (n - 1); y = -2.45 + 3.5 * u; z = 1.62 - 1.02 * math.sin(math.pi * u) ** 0.75; b = 0.10 + 0.36 * math.sin(math.pi * u) ** 0.6; v += [(-3.52 - b, y, z + 0.20 * b), (-3.52, y, z), (-3.52 + b, y, z + 0.20 * b)]
    f = [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for i in range(n - 1) for k in range(2)]; obj("tray", v, f, None, mats=[red, w], idx=[(q // 2) % 2 for q in range(len(f))], smooth=60); obj("tray", [(a, b, c - 0.02) for a, b, c in v], [q[::-1] for q in f], None, mats=[red, w], idx=[(q // 2) % 2 for q in range(len(f))], smooth=60); tube([(-3.52, -2.75, 1.78), (-3.52, -2.45, 1.64)], [0.014] * 2, rope, 4); tube([(-3.52, 1.05, 1.64), (-3.52, 1.35, 1.78)], [0.014] * 2, rope, 4)
    # Everything that hung on a washing line on Monday.
    part("was"); paal(2.15, 2.85, 2.2, r=0.035); n = 9; q = [(2.15 + 1.4 * i / (n - 1), 2.85, 2.14 - 0.35 * math.sin(math.pi * i / (n - 1)) * 0.6) for i in range(n)]; tube(q, [0.009] * n, rope, 4)
    def doek(x, z, pts, m): v = [(x + a, 2.85, z + b) for a, b in pts]; f = [tuple(range(len(v)))]; obj("tray", v, f, m); obj("tray", [(a, b - 0.012, c) for a, b, c in v], [f[0][::-1]], m)
    doek(2.45, 2.02, [(-0.20, 0), (0.20, 0), (0.20, -0.16), (0.05, -0.30), (-0.05, -0.30), (-0.20, -0.16)], red); doek(2.86, 1.95, [(-0.17, 0), (0.17, 0), (0.19, -0.62), (0.03, -0.62), (0, -0.25), (-0.03, -0.62), (-0.19, -0.62)], blue); doek(3.28, 2.02, [(-0.16, 0), (0.16, 0), (0.30, -0.14), (0.22, -0.24), (0.16, -0.18), (0.16, -0.55), (-0.16, -0.55), (-0.16, -0.18), (-0.22, -0.24), (-0.30, -0.14)], yel)
    part("dak")
    for x in (-1.75, 1.75): paal(x, 0.35, 2.45); paal(x, 2.80, 2.45); box((x, 1.57, 2.44), (0.09, 2.7, 0.09), beam, 0)
    H = 3.42; r_ = random.Random(4)
    for s in (-1, 1):
        n = 15; v = []
        for j, (y, z) in enumerate(((0.0, H), (0.85, 2.92), (1.75, 2.36))):
            for i in range(n): x = -2.15 + 4.3 * i / (n - 1); v.append((x, 1.57 + s * (y + (0.07 * r_.random() if j == 2 else 0)), z + (0.03 * r_.random() if j else 0)))
        for (y, z) in ((1.70, 2.22), (0.80, 2.76), (0.0, H - 0.18)): v += [(-2.12 + 4.24 * i / (n - 1), 1.57 + s * y, z) for i in range(n)]
        f = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(5) for i in range(n - 1)]
        f += [(0, n, 4 * n, 5 * n), (n, 2 * n, 3 * n, 4 * n), (n - 1, 6 * n - 1, 5 * n - 1, 2 * n - 1), (2 * n - 1, 5 * n - 1, 4 * n - 1, 3 * n - 1)]
        obj("riet", v, f, None, mats=[reed, reed2], idx=[1 if q % 5 == 2 or q >= 28 else 0 for q in range(len(f))], smooth=25)
    tube([(-2.2, 1.57, H + 0.02), (2.2, 1.57, H + 0.02)], [0.12] * 2, reed2, 8); [loop((x, 1.57, H + 0.02), 0.128, 0.018, rope, 11, "yz", seg=4) for x in (-1.6, -0.55, 0.55, 1.6)]
    # The tenants under the floor have their own front door by now.
    part("otter"); fur = mat("fur", (0.40, 0.27, 0.17)); snout = mat("snout", (0.78, 0.66, 0.52)); X, Y = 2.80, 1.55
    for k in range(15): a = k * 2 * math.pi / 15; tube([(X + 0.42 * math.cos(a), Y + 0.42 * math.sin(a), 0.46), (X + 0.50 * math.cos(a + 0.5), Y + 0.50 * math.sin(a + 0.5), 0.62)], [0.07, 0.05], reed if k % 2 else reed2, 5)
    tube([(X, Y, 0.455), (X, Y, 0.47)], [0.40] * 2, dark, 14, round_ends=False)
    for dx, dy, h, a in ((-0.15, -0.08, 0.74, 0.2), (0.15, -0.04, 0.70, -0.3), (0.0, 0.17, 0.78, 0.0)):
        ball((X + dx, Y + dy, h), (0.105, 0.12, 0.10), fur, 10, 7); tube([(X + dx, Y + dy, 0.46), (X + dx, Y + dy, h - 0.03)], [0.10, 0.08], fur, 8); ball((X + dx + a * 0.1, Y + dy - 0.09, h - 0.03), (0.06, 0.06, 0.045), snout, 8, 5); ball((X + dx + a * 0.1, Y + dy - 0.145, h - 0.015), 0.018, dark, 6, 4)
        for s in (-1, 1): ball((X + dx + s * 0.042 + a * 0.1, Y + dy - 0.10, h + 0.03), 0.014, dark, 5, 4); ball((X + dx + s * 0.085, Y + dy, h + 0.075), 0.026, fur, 6, 4)
    part("piano"); blk = mat("lak", (0.24, 0.12, 0.07)); X, Y = -2.72, 2.25; ivory = mat("ivory", (0.94, 0.92, 0.84))
    box((X, Y + 0.14, 1.05), (1.42, 0.36, 1.20), blk, 0.02); box((X, Y + 0.12, 1.66), (1.50, 0.46, 0.04), blk, 0.01); box((X, Y - 0.16, 1.11), (1.42, 0.32, 0.10), blk, 0.015); box((X, Y - 0.18, 1.172), (1.24, 0.20, 0.025), ivory, 0.004); box((X, Y - 0.045, 1.43), (0.44, 0.012, 0.26), ivory, 0.002, ((1, 0, 0), 0.15))
    for k in range(17):
        if k % 7 not in (2, 6): box((X - 0.57 + k * 0.071, Y - 0.145, 1.19), (0.032, 0.12, 0.022), dark, 0.002)
    for sx in (-1, 1): box((X + sx * 0.66, Y - 0.26, 0.77), (0.08, 0.10, 0.62), blk, 0.012); tube([(X + sx * 0.42, Y - 0.12, 1.43), (X + sx * 0.42, Y - 0.12, 1.61)], [0.02] * 2, ivory, 6)
    # A toll gate, for whoever wants to come on board.
    part("tol"); paal(-3.5, -2.88, 1.35, red, 0.06); box((-2.95, -2.98, 1.22), (1.45, 0.07, 0.12), w, 0.01); [box((-3.42 + k * 0.40, -2.98, 1.22), (0.19, 0.075, 0.125), red, 0.008) for k in range(4)]; box((-2.75, -2.95, 0.62), (0.40, 0.28, 0.32), beam, 0.02); box((-2.75, -2.95, 0.72), (0.42, 0.30, 0.05), gold, 0.006); box((-2.75, -2.95, 0.785), (0.12, 0.03, 0.012), dark, 0)
    part("bel"); paal(-1.95, -2.80, 2.15, r=0.055); box((-1.72, -2.80, 2.10), (0.55, 0.08, 0.08), beam, 0.01); tube([(-1.52, -2.80, 2.02), (-1.52, -2.80, 1.97), (-1.52, -2.80, 1.84), (-1.52, -2.80, 1.74)], [0.05, 0.11, 0.135, 0.19], gold, 14, round_ends=False); tube([(-1.52, -2.80, 1.84), (-1.52, -2.80, 1.45)], [0.012] * 2, rope, 4); ball((-1.52, -2.80, 1.70), 0.04, dark, 7, 5)
    part("lampjes"); P = [(-3.7, -2.95), (-3.7, 2.98), (3.7, 2.98), (3.7, -2.3)]
    for x, y in P: paal(x, y, 2.75, r=0.032)
    for a, b in zip(P, P[1:]):
        m = 12; q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 2.70 - 1.7 * t * (1 - t)) for t in np.linspace(0, 1, m)]; tube(q, [0.009] * m, dark, 4); [ball((x, y, z - 0.07), 0.06, [warm, red, warm, teal, warm, yel][i % 6], 6, 4) for i, (x, y, z) in enumerate(q[1:-1])]
    part("beker"); tube([(0, 1.57, 3.50), (0, 1.57, 3.60)], [0.16, 0.14], beam, 10, round_ends=False); tube([(0, 1.57, 3.60), (0, 1.57, 3.72), (0, 1.57, 3.95), (0, 1.57, 4.25)], [0.05, 0.05, 0.24, 0.17], gold, 14, round_ends=False); [loop((0, 1.57, z), r, 0.018, w, 15, "xy", seg=4) for z, r in ((3.95, 0.245), (4.10, 0.21), (4.25, 0.175))]
    # The chair that stayed empty all summer.
    part("stoel"); X, Y = 1.42, -2.02; pr = mat("paars", (0.48, 0.30, 0.66)); wl = mat("walnut", (0.50, 0.29, 0.14)); box((X, Y, 0.86), (0.52, 0.50, 0.05), wl, 0.015); box((X, Y, 0.91), (0.46, 0.44, 0.07), pr, 0.03); [tube([(X + 0.23, Y + s * 0.21, 0.86), (X + 0.33, Y + s * 0.21, 1.62)], [0.024] * 2, wl, 6) for s in (-1, 1)]; [box((X + 0.25 + 0.05 * k, Y, 1.08 + 0.21 * k), (0.03, 0.42, 0.09), wl, 0.01) for k in range(3)]; [tube([(X + a * 0.22, Y + s * 0.21, 0.52), (X + a * 0.20, Y + s * 0.21, 0.86)], [0.022] * 2, wl, 6) for s in (-1, 1) for a in (-1, 1)]; [tube([(X - 0.45, Y + s * 0.21, 0.58), (X - 0.2, Y + s * 0.21, 0.49), (X + 0.15, Y + s * 0.21, 0.49), (X + 0.46, Y + s * 0.21, 0.60)], [0.022] * 4, wl, 6) for s in (-1, 1)]
    part("tafel"); cloth = mat("kleed", (0.92, 0.90, 0.84)); box((-0.15, -2.02, 1.13), (2.35, 0.84, 0.05), new, 0.012); box((-0.15, -2.02, 1.162), (2.10, 0.86, 0.012), cloth, 0); [box((-0.15, -2.02 + s * 0.43, 1.06), (2.10, 0.012, 0.20), red, 0) for s in (-1, 1)]; [box((-0.15 + a * 1.02, -2.02 + s * 0.32, 0.78), (0.08, 0.08, 0.68), beam, 0.01) for a in (-1, 1) for s in (-1, 1)]
    for k in range(6): x = -0.90 + 0.75 * (k // 2); y = -2.02 + (0.24 if k % 2 else -0.24); tube([(x, y, 1.17), (x, y, 1.185)], [0.10, 0.135], w, 14, round_ends=False); ball((x, y, 1.20), (0.07, 0.07, 0.035), mat("eten", (0.80, 0.50, 0.20)), 8, 4)
    tube([(-0.52, -2.02, 1.17), (-0.52, -2.02, 1.34)], [0.15, 0.16], steel, 14, round_ends=False); tube([(-0.52, -2.02, 1.335), (-0.52, -2.02, 1.35)], [0.145] * 2, mat("soep", (0.86, 0.52, 0.16)), 12, round_ends=False); [bottle(x, -2.02, 1.17, gl, w) for x in (0.2, 0.32)]

    # The last weekend: steps out of the water, a bucket of flat stones, a kite to see where you live, and suitcases that never left.
    part("zwemtrap")
    for q in (-1, 1): tube([(3.62, 0.15 + q * 0.27, 0.46), (3.66, 0.15 + q * 0.27, 1.30), (3.86, 0.15 + q * 0.27, 1.38), (4.02, 0.15 + q * 0.27, 1.20), (4.06, 0.15 + q * 0.27, -0.75)], [0.03] * 5, steel, 8)
    for k in range(4): box((4.06, 0.15, 0.30 - k * 0.30), (0.16, 0.52, 0.045), new, 0.008)
    part("stenen"); grey = mat("steen", (0.45, 0.47, 0.50)); grey2 = mat("steen2", (0.30, 0.32, 0.36)); X, Y = 3.25, 1.75
    tube([(X, Y, 0.46), (X, Y, 0.86)], [0.17, 0.23], teal, 14, round_ends=False); loop((X, Y, 0.86), 0.232, 0.018, steel, 17, "xy", seg=4); tube([(X - 0.23, Y, 0.86), (X - 0.16, Y - 0.12, 1.06), (X + 0.16, Y - 0.12, 1.06), (X + 0.23, Y, 0.86)], [0.012] * 4, steel, 5)
    for k in range(7): b = k * 2.4; ball((X + 0.11 * math.cos(b), Y + 0.11 * math.sin(b), 0.87 + 0.012 * k), (0.095, 0.075, 0.03), grey if k % 2 else grey2, 9, 5)
    for k, r in enumerate((0.17, 0.14, 0.115, 0.08, 0.05)): ball((X - 0.05 + 0.02 * math.sin(k * 2), Y - 0.50, 0.49 + 0.062 * k), (r, r * 0.85, 0.036), grey2 if k % 2 else grey, 10, 5)
    part("vlieger"); A = Vector((-3.62, -1.95, 1.75)); M = Matrix.Rotation(0.55, 3, "Z") @ Matrix.Rotation(-0.30, 3, "X") * 0.62; G = lambda p: tuple(A + M @ Vector(p)); paal(-3.62, -1.95, 1.8, r=0.05); coral = mat("koraal", (0.98, 0.42, 0.28)); purple = mat("paarsv", (0.44, 0.22, 0.55)); N = 14
    def rand(k, t): a = (k / N - 0.5) * 2.5; c = 1.75 * math.cos(a * 0.86) ** 0.7 + 0.12; return (4.3 * math.sin(a), c * (0.42 - t) - 0.5 * (1 - math.cos(a)), 11.0 + 4.3 * (math.cos(a) - 1) * 0.92 + 0.20 * math.sin(math.pi * t) * math.cos(a))
    for k in range(N): v = [G(rand(k + i, t)) for t in (0, 0.5, 1) for i in (0, 1)]; f = [(0, 1, 3, 2), (2, 3, 5, 4)]; obj("doek", v, f + [q[::-1] for q in f], coral if (k // 2) % 2 == 0 else purple, smooth=80)
    tube([G(rand(k, 0.02)) for k in range(N + 1)], [0.03 + 0.06 * math.sin(math.pi * k / N) for k in range(N + 1)], purple, 5)
    for k, t in ((0, 0.5), (N, 0.5), (5, 0.0), (9, 0.0)): tube([tuple(A), G(rand(k, t))], [0.010] * 2, rope, 3, round_ends=False)
    # Still wet: a heap of five.
    part("koffers")
    for x, y, z, sx, r, m in ((3.05, 2.45, 0.63, 0.78, 0.1, red), (3.10, 2.42, 0.95, 0.70, -0.15, blue), (3.02, 2.46, 1.24, 0.62, 0.25, yel), (2.30, 2.55, 0.74, 0.30, 0.0, coral), (1.90, 2.52, 0.72, 0.28, 0.12, purple)):
        h = 0.28 if z != 0.74 and z != 0.72 else 0.56; d = 0.46 if h < 0.5 else 0.60; box((x, y, z), (sx, d, h), m, 0.04, ("Z", r)); box((x, y, z), (0.07 if h < 0.5 else sx + 0.015, d + 0.015, h + 0.015 if h < 0.5 else 0.06), beam, 0.01, ("Z", r)); box((x, y, z + h / 2 + 0.03), (0.16, 0.05, 0.04), dark, 0.01, ("Z", r))
    # Number 13: the mat, the letterbox, the surfboard uncle never dared to use, and at last the front door, in front of the steps out of the water.
    part("deurmat"); cocos = mat("kokos", (0.44, 0.27, 0.12), 0.95); green = mat("deurg", (0.05, 0.30, 0.22), 0.45); green2 = mat("deurg2", (0.035, 0.20, 0.155), 0.5); brass = mat("geel", (0.90, 0.66, 0.22), 0.3)
    box((2.86, 0.15, 0.475), (0.42, 0.74, 0.030), cocos, 0.008)
    for q in (-1, 1): box((2.86 + q * 0.17, 0.15, 0.492), (0.018, 0.66, 0.006), beam, 0)
    for k in range(5): box((2.86, -0.09 + k * 0.12, 0.492), (0.20, 0.022, 0.006), beam, 0, ("Z", 0.5 if k % 2 else -0.5))
    part("postbus"); X, Y = 3.42, -0.72
    tube([(X, Y, 0.40), (X, Y, 1.24)], [0.045, 0.04], beam, 7); box((X, Y, 1.40), (0.26, 0.42, 0.30), red, 0.03); box((X, Y, 1.565), (0.32, 0.48, 0.045), dark, 0.015, ("Y", 0.0))
    box((X - 0.135, Y, 1.47), (0.012, 0.28, 0.045), dark, 0.004); box((X - 0.17, Y + 0.03, 1.47), (0.10, 0.20, 0.012), w, 0.002, ("Y", 0.35)); box((X - 0.16, Y - 0.05, 1.485), (0.09, 0.15, 0.010), yel, 0.002, ("Y", 0.5))
    box((X, Y + 0.225, 1.50), (0.03, 0.02, 0.24), yel, 0.004); box((X, Y + 0.23, 1.59), (0.13, 0.02, 0.08), yel, 0.004)
    part("oudeplank"); wood = mat("cederhout", (0.60, 0.30, 0.14), 0.4); stripe = mat("streep", (0.93, 0.88, 0.72)); n = 17; v = []; f = []; idx = []
    R = Matrix.Translation((-3.55, 0.55, 1.62)) @ Matrix.Rotation(0.30, 4, "Z") @ Matrix.Rotation(-0.10, 4, "X")
    for i in range(n):
        u = math.sin(math.pi * (i / (n - 1) - 0.5)); wide = max(0.27 * (1 - abs(u) ** 2.3) ** 0.62, 0.012); h = 0.10 * abs(u) ** 3
        for k in range(10): a = 2 * math.pi * k / 10; v.append(tuple(R @ Vector((wide * math.copysign(abs(math.cos(a)) ** 0.6, math.cos(a)), -h + 0.03 * math.sin(a), u * 1.22))))
    for i in range(n - 1):
        for k in range(10): f.append((i * 10 + k, i * 10 + (k + 1) % 10, (i + 1) * 10 + (k + 1) % 10, (i + 1) * 10 + k)); idx.append(1 if i in (10, 11, 13) else 0)
    f += [tuple(range(9, -1, -1)), tuple(range((n - 1) * 10, n * 10))]; idx += [0, 0]; obj("plank", v, f, None, mats=[wood, stripe], idx=idx, smooth=50)
    part("voordeur"); X = 3.40; LO, HI = -0.31, 0.61
    for y in (LO - 0.05, HI + 0.05): box((X, y, 1.52), (0.13, 0.10, 2.14), w, 0.012)
    box((X, 0.15, 2.60), (0.13, 1.12, 0.11), w, 0.012); box((X, 0.15, 2.69), (0.24, 1.24, 0.05), dark, 0.012); box((X, 0.15, 0.475), (0.18, 0.92, 0.04), new, 0.006)
    # Hung at the far post and standing ajar: nobody ever closes it.
    D = Matrix.Translation((X, HI, 0.50)) @ Matrix.Rotation(0.50, 4, "Z")
    def deel(c, s, m, bev=0.006):
        x, y, z = [q / 2 for q in s]; q = [tuple(D @ Vector((c[0] + a * x, c[1] + b * y, c[2] + d * z))) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
        obj("deel", q, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, 1.0, bev)
    deel((0, -0.455, 1.02), (0.05, 0.90, 2.02), green)
    glass = mat("ruitje", (0.40, 0.70, 0.78), 0.12)
    for q in (-1, 1):
        for y in (-0.665, -0.245): deel((q * 0.028, y, 0.40), (0.012, 0.32, 0.56), green2, 0.004)
        deel((q * 0.028, -0.455, 1.62), (0.012, 0.62, 0.44), w, 0.004); deel((q * 0.034, -0.455, 1.62), (0.012, 0.54, 0.36), glass, 0); deel((q * 0.040, -0.455, 1.62), (0.012, 0.03, 0.38), w, 0)
        deel((q * 0.030, -0.455, 0.90), (0.014, 0.32, 0.09), brass, 0.004); deel((q * 0.050, -0.84, 1.02), (0.07, 0.05, 0.05), brass, 0.012)
        # 13
        deel((q * 0.030, -0.455 - q * 0.075, 1.24), (0.014, 0.022, 0.15), w, 0); deel((q * 0.030, -0.455 + q * 0.085, 1.24), (0.014, 0.022, 0.15), w, 0)
        for z in (1.175, 1.24, 1.305): deel((q * 0.030, -0.455 + q * 0.045, z), (0.014, 0.085, 0.022), w, 0)
    ball((X - 0.075, LO - 0.05, 1.55), (0.02, 0.035, 0.035), brass, 10, 5)
    # On holiday: a raft beside the raft, eight herrings, three bags of potatoes and a tent from 1974.
    part("bijvlot"); X, Y = -6.35, -0.10
    for y in (-1.25, 1.25): vat(X - 0.95, Y + y); vat(X + 0.95, Y + y)
    for y in (-1.45, 0, 1.45): box((X, Y + y, 0.34), (3.3, 0.12, 0.10), beam, 0)
    for k in range(11): box((X - 1.50 + k * 0.30, Y + 0.07 * math.sin(k * 4.3), 0.42), (0.265, 3.45 + 0.20 * math.sin(k * 2.1), 0.05), new2 if k % 4 == 1 else old2 if k % 3 else old, 0.006, ("Z", 0.012 * math.sin(k * 3.7)))
    box((-4.25, 0.35, 0.475), (1.30, 0.42, 0.05), new, 0.008, ("Y", 0.02))
    for y in (-1.2, 1.3): tube([(-4.85, y, 0.44), (-4.30, y * 1.05, 0.30), (-3.70, y * 1.1, 0.44)], [0.022] * 3, rope, 5)
    silver = mat("haring", (0.66, 0.72, 0.78), 0.3); hback = mat("haringrug", (0.15, 0.27, 0.38), 0.4)
    def haring(c, d, s=1.0):
        c, d = Vector(c), Vector(d).normalized(); p = lambda t: tuple(c + d * t * s)
        tube([p(0), p(0.05), p(0.17), p(0.30), p(0.36)], [0.012 * s, 0.036 * s, 0.046 * s, 0.020 * s, 0.010 * s], silver, 7); q = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized() * 0.055 * s
        for g in (-1, 1): tube([p(0.35), tuple(c + d * 0.44 * s + q * g)], [0.012 * s, 0.022 * s], hback, 4)
    part("haringen")
    for x in (-7.90, -4.80): paal(x, -1.72, 2.12, r=0.04)
    tube([(-7.90 + 3.1 * k / 8, -1.72, 2.05 - 0.17 * math.sin(math.pi * k / 8)) for k in range(9)], [0.012] * 9, rope, 4)
    for k in range(8): u = (k + 0.5) / 8; haring((-7.90 + 3.1 * u, -1.72, 2.03 - 0.17 * math.sin(math.pi * u)), (0.10 * math.sin(k * 2.3), 0.05, -1), 1.12)
    part("piepers"); jute = mat("jute", (0.62, 0.47, 0.28), 0.95); spud = mat("pieper", (0.72, 0.56, 0.30), 0.8)
    for x, y, r in ((-5.10, -1.18, 0.2), (-5.52, -1.30, -0.3), (-5.22, -0.72, 0.9)):
        tube([(x, y, 0.44), (x, y, 0.50), (x + 0.02, y, 0.74), (x, y + 0.01, 0.95), (x + 0.03 * math.sin(r * 9), y, 1.02), (x + 0.05 * math.sin(r * 9), y, 1.12)], [0.19, 0.23, 0.245, 0.17, 0.07, 0.11], jute, 10)
        loop((x + 0.03 * math.sin(r * 9), y, 1.015), 0.075, 0.014, rope, 9, "xy", seg=4)
    for k in range(6): ball((-5.62 + 0.10 * k, -1.62 + 0.05 * math.sin(k * 4), 0.49), (0.060, 0.048, 0.043), spud, 7, 4)
    part("tent"); oranje = mat("tentdoek", (0.84, 0.37, 0.09), 0.9); bruin = mat("tentbruin", (0.40, 0.24, 0.14), 0.9); X, W, H = -6.75, 0.92, 1.42; Y0, Y1 = -0.55, 1.45; F = 0.45
    for s in (-1, 1):
        N = 6; v = []; f = []
        for i in range(N + 1):
            y = Y0 + (Y1 - Y0) * i / N; sag = 0.07 * math.sin(math.pi * i / N)
            for j in range(4): t = j / 3; v.append((X + s * W * t * (1 - 0.10 * math.sin(math.pi * t)), y, F + (H - sag) * (1 - t)))
        for i in range(N):
            for j in range(3): a = i * 4 + j; f += [(a, a + 1, a + 5, a + 4), (a + 4, a + 5, a + 1, a)]
        obj("tentzeil", v, f, oranje, smooth=80)
        # The front: two flaps tied open.
        flap = [(X, Y0, F + H), (X + s * W, Y0, F), (X + s * 0.60, Y0 - 0.12, F), (X + s * 0.22, Y0 - 0.05, F + H * 0.55)]; obj("flap", flap, [(0, 1, 2, 3), (3, 2, 1, 0)], bruin)
        for y in (Y0, 0.45, Y1): haring((X + s * (W + 0.10), y, F + 0.16), (s * 0.35, 0, -1), 0.62); tube([(X + s * W, y, F + 0.02), (X + s * (W + 0.10), y, F + 0.10)], [0.010] * 2, rope, 3)
    obj("achter", [(X, Y1, F + H), (X + W, Y1, F), (X - W, Y1, F)], [(0, 1, 2), (2, 1, 0)], bruin)
    for y in (Y0, Y1): tube([(X, y, F), (X, y, F + H + 0.12)], [0.026, 0.022], beam, 6)
    tube([(X, Y0, F + H + 0.06), (X, -1.60, F + 0.02)], [0.010] * 2, rope, 3); box((X, 0.4, F + 0.05), (1.3, 1.8, 0.07), blue, 0.03); box((X, -0.18, F + 0.13), (0.52, 0.30, 0.12), w, 0.05)
    # Rinus has taken the best chair.
    X, Y = -7.55, -0.98
    for s in (-1, 1): tube([(X + s * 0.27, Y - 0.24, 0.45), (X + s * 0.27, Y + 0.28, 0.92)], [0.018] * 2, steel, 5); tube([(X + s * 0.27, Y + 0.26, 0.45), (X + s * 0.27, Y - 0.24, 0.90), ], [0.018] * 2, steel, 5); tube([(X + s * 0.27, Y + 0.24, 0.88), (X + s * 0.27, Y + 0.44, 1.52)], [0.018] * 2, steel, 5)
    for k in range(4): box((X, Y - 0.20 + k * 0.14, 0.885), (0.54, 0.12, 0.018), teal if k % 2 else w, 0); box((X, Y + 0.27 + 0.045 * k, 0.98 + k * 0.145), (0.54, 0.018, 0.12), teal if k % 2 else w, 0, ("X", -0.3))
    # The performance: a stage that was left behind by a band, a poster, two loudspeakers that used to be a fridge, and a curtain.
    part("podium"); X = 6.5
    for y in (-1.2, 1.2): vat(X - 1.05, y); vat(X + 1.05, y)
    for y in (-1.5, 0, 1.5): box((X, y, 0.34), (3.8, 0.12, 0.10), beam, 0)
    for k in range(12): box((X - 1.71 + k * 0.311, 0.05 * math.sin(k * 3.3), 0.42), (0.28, 3.6 + 0.16 * math.sin(k * 2.3), 0.05), old2 if k % 3 else old, 0.006, ("Z", 0.012 * math.sin(k * 3.1)))
    box((X, 0.60, 0.565), (3.5, 2.05, 0.23), dark, 0.01)
    for k in range(9): box((X - 1.56 + k * 0.39, 0.58, 0.695), (0.375, 2.16, 0.035), new if k % 3 else new2, 0.006)
    for s in (-1, 1): paal(X + s * 1.68, 1.55, 3.15, r=0.055)
    box((X, 1.55, 3.10), (3.7, 0.10, 0.12), beam, 0.01)
    box((X, 0.62, 0.955), (0.46, 0.42, 0.48), new2, 0.012); [box((X, 0.405, 0.80 + 0.155 * k), (0.47, 0.02, 0.11), new, 0.006) for k in range(3)]
    box((X - 0.2, -0.72, 0.52), (0.7, 0.34, 0.16), new, 0.01)
    box((4.05, 0.55, 0.475), (1.10, 0.42, 0.05), new, 0.008, ("Y", -0.02))
    part("affiche"); w2 = mat("papier", (0.93, 0.88, 0.74), 0.9); inkt = mat("inkt", (0.80, 0.14, 0.09), 0.8); zon = mat("zon", (0.95, 0.62, 0.10), 0.8)
    P = Matrix.Translation((X + 1.42, -1.42, 0.45)) @ Matrix.Rotation(-0.22, 4, "Z") @ Matrix.Rotation(-0.10, 4, "X")
    def bord(c, s, m, bev=0.0):
        x, y, z = [q / 2 for q in s]; q = [tuple(P @ Vector((c[0] + a * x, c[1] + b * y, c[2] + d * z))) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
        obj("affichepaneel", q, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, 1.0, bev)
    for sx in (-0.42, 0.42): bord((sx, 0.05, 0.80), (0.06, 0.05, 1.62), beam)
    bord((0, 0, 0.98), (1.04, 0.045, 1.24), new, 0.01); bord((0, -0.028, 0.98), (0.96, 0.012, 1.16), w2)
    LT = {"V": "101101101101010", "L": "100100100100111", "O": "111101101101111", "T": "111010010010010", "F": "111100110100100", "E": "111100110100111", "S": "111100111001111"}
    for r_, (word, wide) in enumerate((("VLOT", 0.056), ("FEST", 0.056))):
        for i, c in enumerate(word):
            for q, b in enumerate(LT[c]):
                if b == "1": bord((-0.345 + 0.205 * i + wide * (q % 3), -0.038, 1.47 - 0.35 * r_ - 0.056 * (q // 3)), (wide + 0.001, 0.010, 0.057), inkt)
    for k in range(9): a = k * math.pi / 8; bord((0.30 * math.cos(a), -0.037, 0.50 + 0.30 * math.sin(a)), (0.045, 0.008, 0.045), zon)
    for k in range(5): bord((0, -0.038, 0.52 + 0.035 * k), (0.40 - 0.018 * k * k, 0.008, 0.036), zon)
    for k in range(9): bord((-0.40 + 0.10 * k, -0.038, 0.46 + 0.012 * (k % 2)), (0.10, 0.009, 0.022), blue)
    part("boxen"); wit = mat("koelkast", (0.86, 0.87, 0.84), 0.35); kegel = mat("kegel", (0.07, 0.07, 0.08), 0.6)
    def kegel_(x, y, z, r): tube([(x, y, z), (x, y - 0.035, z)], [r, r], chrome if "chrome" in dir() else steel, 16, round_ends=False); tube([(x, y - 0.036, z), (x, y - 0.040, z)], [r * 0.86] * 2, kegel, 16, round_ends=False); ball((x, y - 0.04, z), (r * 0.34, 0.05, r * 0.34), steel, 10, 6)
    box((X - 1.38, 1.05, 1.36), (0.62, 0.56, 1.30), wit, 0.05); kegel_(X - 1.38, 0.775, 1.04, 0.23); kegel_(X - 1.38, 0.775, 1.55, 0.18); box((X - 1.14, 0.755, 1.82), (0.03, 0.03, 0.16), steel, 0.008)
    box((X + 1.38, 1.05, 1.06), (0.62, 0.56, 0.70), wit, 0.05, ("Z", -0.10)); kegel_(X + 1.36, 0.775, 1.06, 0.24); box((X + 1.38, 1.05, 1.56), (0.50, 0.46, 0.30), new2, 0.012, ("Z", 0.14)); kegel_(X + 1.40, 0.815, 1.56, 0.11)
    tube([(X - 1.10, 0.9, 0.73), (X - 0.7, 0.80, 0.725), (X - 0.4, 1.1, 0.73), (X + 0.5, 1.15, 0.725), (X + 1.1, 0.95, 0.73)], [0.014] * 5, dark, 5)
    # The microphone is a whisk on a paddle.
    tube([(X + 0.42, 0.12, 0.71), (X + 0.42, 0.12, 1.88)], [0.022, 0.020], new, 7); box((X + 0.42, 0.12, 0.74), (0.34, 0.26, 0.05), dark, 0.02)
    tube([(X + 0.42, 0.12, 1.86), (X + 0.30, 0.20, 1.98)], [0.016] * 2, steel, 6)
    for k in range(4):
        a = k * math.pi / 4; q = [Vector((X + 0.30, 0.20, 1.98)) + Vector((-0.75, 0.5, 0.45)).normalized() * 0.20 * math.sin(math.pi * u / 2 if u < 1 else math.pi / 2) * min(1, u * 1.2) + Vector((math.cos(a) * 0.55, math.cos(a) * 0.83, math.sin(a))) * 0.060 * math.sin(math.pi * u) for u in np.linspace(0, 1, 7)]; tube(q, [0.006] * 7, steel, 4)
    part("doek"); laken = [mat("laken1", (0.78, 0.16, 0.12), 0.95), mat("laken2", (0.90, 0.83, 0.66), 0.95)]
    N = 48; v = []; f = []; idx = []
    for i in range(N + 1):
        u = i / N; x = X - 1.62 + 3.24 * u; fold = 0.055 * math.sin(u * 44); sag = 0.09 * abs(math.sin(u * math.pi * 5))
        for z, k in ((3.02 - sag, 0.5), (1.9, 0.9), (0.76, 1.3)): v.append((x, 1.50 + fold * k, z))
    for i in range(N):
        for j in range(2): a = i * 3 + j; f += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 3, a)]; idx += [(i // 6) % 2] * 2
    obj("laken", v, f, laken[0], smooth=80, mats=laken, idx=idx)
    star = [(X + (0.40 if k % 2 == 0 else 0.17) * math.sin(k * math.pi / 5), 1.40, 2.38 + (0.40 if k % 2 == 0 else 0.17) * math.cos(k * math.pi / 5)) for k in range(10)] + [(X, 1.32, 2.38)]
    obj("ster", star, [(k, (k + 1) % 10, 10) for k in range(10)] + [((k + 1) % 10, k, 10) for k in range(10)], zon)
    bulb = mat("lampje", (1.0, 0.80, 0.42), 0.3)
    for s in (-1, 1): tube([(X + s * 1.68, 1.55, 3.12), (X + s * 1.78, -0.4, 2.72), (X + s * 1.74, -1.60, 2.70)], [0.010] * 3, dark, 4); paal(X + s * 1.74, -1.62, 2.75, r=0.035)
    P2 = [(X - 1.74 + 3.48 * u, -1.62, 2.70 - 0.42 * math.sin(math.pi * u)) for u in np.linspace(0, 1, 13)]; tube(P2, [0.010] * 13, dark, 4)
    for k, p in enumerate(P2[1:-1]): ball((p[0], p[1], p[2] - 0.055), (0.045, 0.045, 0.060), [bulb, red, bulb, teal][k % 4] if "teal" in dir() else bulb, 8, 6)
    # The birthday: a long table in front of the stage, two poles with a ball, a cake that has been at sea, and a barbecue.
    part("langetafel"); X = 7.0; Y = -3.25; cloth = mat("tafelkleed", (0.93, 0.91, 0.85), 0.9); bowl = mat("bord2", (0.90, 0.92, 0.92), 0.3)
    for x in (-1.75, 0, 1.75):
        for y in (-0.7, 0.7): vat(X + x, Y + y)
    for y in (-0.95, 0, 0.95): box((X, Y + y, 0.34), (5.7, 0.12, 0.10), beam, 0)
    for k in range(18): box((X - 2.72 + k * 0.32, Y + 0.05 * math.sin(k * 2.9), 0.42), (0.29, 2.45 + 0.12 * math.sin(k * 1.9), 0.05), old if k % 4 else old2, 0.006, ("Z", 0.012 * math.sin(k * 2.7)))
    for x in (-1.75, -0.2, 1.35):
        for s in (-1, 1): tube([(X + x, Y + s * 0.34, 0.45), (X + x, Y - s * 0.20, 1.14)], [0.032] * 2, beam, 6)
    box((X - 0.2, Y, 1.165), (3.9, 0.80, 0.05), new, 0.01); box((X - 0.2, Y, 1.196), (3.5, 0.82, 0.014), cloth, 0.004)
    for s in (-1, 1):
        box((X - 0.2, Y + s * 0.413, 1.08), (3.5, 0.012, 0.22), cloth, 0.003); box((X - 0.2, Y + s * 0.421, 1.02), (3.5, 0.008, 0.05), red, 0)
        box((X - 0.2, Y + s * 0.80, 0.87), (3.7, 0.27, 0.05), new2, 0.01); [box((X + x, Y + s * 0.80, 0.65), (0.06, 0.22, 0.42), beam, 0) for x in (-1.75, -0.2, 1.35)]
        for k in range(5):
            x = X - 1.66 + k * 0.73; tube([(x, Y + s * 0.23, 1.203), (x, Y + s * 0.23, 1.222)], [0.075, 0.115], bowl, 14, round_ends=False); tube([(x + 0.17, Y + s * 0.15, 1.203), (x + 0.17, Y + s * 0.15, 1.31)], [0.028, 0.034], [teal, yel, red, teal, yel][k], 8, round_ends=False)
    box((4.52, -2.05, 0.47), (0.5, 0.9, 0.05), new, 0.008)
    part("stokken")
    for s, m in ((-1, red), (1, blue)):
        x0 = 9.45
        tube([(x0, Y - s * 0.75, 0.46), (x0 + 0.02 * s, Y + s * 0.62, 2.62)], [0.030, 0.026], new, 8); ball((x0 + 0.02 * s, Y + s * 0.70, 2.76), (0.17, 0.17, 0.19), m, 14, 9); tube([(x0 + 0.02 * s, Y + s * 0.675, 2.715), (x0 + 0.02 * s, Y + s * 0.725, 2.80)], [0.176] * 2, w, 14, round_ends=False)
    paal(9.40, Y, 1.95, r=0.05); box((9.36, Y, 1.62), (0.04, 0.94, 0.34), new, 0.01); [box((9.335, Y - 0.32 + 0.16 * k, 1.62 + 0.03 * math.sin(k * 2.2)), (0.012, 0.10, 0.17 if k % 2 else 0.21), [red, blue][k % 2], 0.003) for k in range(5)]
    part("taart"); _taart((X - 0.2, Y, 1.205), 0.92)
    part("bbq"); x, y = 8.75, -2.55; roest = mat("roest", (0.30, 0.17, 0.11), 0.8); rek = mat("rek", (0.50, 0.50, 0.48), 0.4); kool = mat("kool", (0.95, 0.30, 0.06), 0.9)
    v = []; f = []
    for i in range(2):
        for k in range(11): a = math.pi * k / 10; v.append((x - 0.42 + 0.84 * i, y - 0.27 * math.cos(a), 1.12 - 0.27 * math.sin(a)))
    for k in range(10): f += [(k, k + 1, k + 12, k + 11), (k + 11, k + 12, k + 1, k)]
    f += [tuple(range(11)), tuple(range(10, -1, -1)), tuple(range(11, 22)), tuple(range(21, 10, -1))]; obj("halfvat", v, f, roest, smooth=50)
    box((x, y, 1.045), (0.78, 0.40, 0.05), kool, 0.01)
    for k in range(9): tube([(x - 0.42, y - 0.24 + 0.06 * k, 1.135), (x + 0.42, y - 0.24 + 0.06 * k, 1.135)], [0.007] * 2, rek, 4)
    for sx in (-0.34, 0.34):
        for sy in (-1, 1): tube([(x + sx, y + sy * 0.16, 0.95), (x + sx * 1.1, y + sy * 0.27, 0.45)], [0.018] * 2, dark, 5)
    for k in range(4): tube([(x - 0.30 + 0.16 * k, y - 0.08, 1.165), (x - 0.24 + 0.16 * k, y + 0.06, 1.165)], [0.026] * 2, mat("worstbruin", (0.42, 0.17, 0.07), 0.45), 8)
    tube([(x + 0.44, y, 1.0), (x + 0.62, y, 1.02)], [0.022, 0.018], new, 6)

    # The eleventh of November: beets with a face, a bucket of tangerines, eleven lanterns on a line, and a moon.
    part("bieten"); biet = mat("biet", (0.88, 0.76, 0.54), 0.8); licht = mat("kaarslicht", (1.0, 0.66, 0.16), 0.5); blad = mat("bietenblad", (0.26, 0.46, 0.17), 0.8); mand = mat("mandarijn", (0.98, 0.50, 0.08), 0.5)
    for k in range(3):
        x, y, z = 4.95 + 0.5 * k, -1.62, 0.445; r = [0.20, 0.17, 0.215][k]
        tube([(x, y, z), (x, y, z + r * 0.5), (x, y, z + r * 1.2), (x, y, z + r * 1.9), (x, y, z + r * 2.1)], [r * 0.55, r * 0.92, r, r * 0.72, r * 0.35], biet, 14)
        for s in (-1, 1): obj("oog", [(x + s * r * 0.38 + a * r * 0.17, y - r * 0.985, z + r * 1.42 + b * r * 0.15) for a, b in ((-1, -1), (1, -1), (0, 1.3))], [(0, 1, 2), (2, 1, 0)], licht)
        n = 7; v = []; vorm = [-1, 1, -0.4][k]
        for i in range(n):
            u = -1 + 2 * i / (n - 1); c = vorm * (0.16 * (1 - u * u) - 0.08); d = -math.sqrt(max(0.05, 1 - (u * 0.62) ** 2)) * r * 1.02
            v += [(x + u * r * 0.60, y + d, z + r * (0.86 + c)), (x + u * r * 0.60, y + d, z + r * (0.86 + c + (0.20 if i % 2 else 0.10)))]
        obj("mond", v, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n - 1)] + [(2 * i + 1, 2 * i + 3, 2 * i + 2, 2 * i) for i in range(n - 1)], licht)
        for j in range(5): a = j * 1.257 + k; tube([(x, y, z + r * 2.0), (x + 0.05 * math.cos(a), y + 0.05 * math.sin(a), z + r * 2.0 + 0.10), (x + 0.13 * math.cos(a), y + 0.13 * math.sin(a), z + r * 2.0 + 0.15)], [0.012, 0.022, 0.008], blad, 5)
    part("snoep"); x, y, z = 5.55, -3.25, 1.205
    tube([(x, y, z), (x, y, z + 0.24), (x, y, z + 0.25)], [0.115, 0.155, 0.150], [red, blue][0], 16, round_ends=False); tube([(x, y, z + 0.215), (x, y, z + 0.245)], [0.158] * 2, w, 16, round_ends=False)
    for j in range(9): a = j * 2.4; q = 0.10 * math.sqrt(j / 9); ball((x + q * math.cos(a), y + q * math.sin(a), z + 0.29 - q * 0.45 + (0.03 if j < 3 else 0)), 0.052, mand, 9, 6)
    for a, b in ((0.26, -0.10), (-0.24, 0.06), (0.30, 0.09)): ball((x + a, y + b, z + 0.048), 0.050, mand, 9, 6)
    part("lampions"); papier = [mat("lampion%d" % k, c, 0.7) for k, c in enumerate(((1.0, 0.56, 0.16), (0.92, 0.20, 0.12), (1.0, 0.80, 0.14), (0.26, 0.70, 0.42), (0.30, 0.50, 0.92)))]
    for x in (4.30, 9.65): tube([(x, -4.42, 0.40), (x, -4.72, 2.84)], [0.045, 0.034], beam, 7)
    lijn = [(4.30 + 5.35 * u, -4.72, 2.80 - 1.6 * u * (1 - u)) for u in np.linspace(0, 1, 23)]; tube(lijn, [0.009] * 23, dark, 4)
    for k in range(11):
        u = (k + 0.5) / 11; x, z = 4.30 + 5.35 * u, 2.80 - 1.6 * u * (1 - u) - 0.20; m = papier[k % 5]; r = 0.15 if k % 2 else 0.125; h = 0.13 if k % 2 else 0.155
        tube([(x, -4.72, z - h), (x, -4.72, z - h * 0.55), (x, -4.72, z), (x, -4.72, z + h * 0.55), (x, -4.72, z + h)], [r * 0.45, r * 0.88, r, r * 0.88, r * 0.45], m, 14, round_ends=False)
        for s in (-1, 1): tube([(x, -4.72, z + s * h), (x, -4.72, z + s * (h + 0.02))], [r * 0.48] * 2, dark, 12, round_ends=False)
        tube([(x, -4.72, z - h), (x, -4.72, z - h - 0.10)], [0.007] * 2, [red, yel][k % 2], 3)
    part("maan"); geel = mat("maanpapier", (1.0, 0.88, 0.52), 0.6); x, y, z = 4.82, 1.50, 3.74; R = 0.52
    A = [(R * math.cos(a), R * math.sin(a)) for a in np.linspace(0.95, 2 * math.pi - 0.95, 23)]; tip = A[0]; mid = 0.42; ri = math.hypot(tip[0] - mid, tip[1])
    a0 = math.atan2(tip[1], tip[0] - mid); B = [(mid + ri * math.cos(a), ri * math.sin(a)) for a in np.linspace(a0, 2 * math.pi - a0, 23)]
    v = [(x + p[0], y + d, z + p[1]) for d in (-0.07, 0.07) for ring in (A, B) for p in ring]; f = []
    for i in range(22): f += [(i, i + 1, 23 + i + 1, 23 + i), (46 + i, 69 + i, 69 + i + 1, 46 + i + 1), (i, 46 + i, 46 + i + 1, i + 1), (23 + i, 23 + i + 1, 69 + i + 1, 69 + i)]
    obj("maansikkel", v, f, geel, smooth=30); tube([(x - 0.30, y, 3.10), (x - 0.30, y, 3.42)], [0.03] * 2, beam, 6); ball((x - 0.30, y - 0.075, z + 0.16), (0.035, 0.015, 0.045), dark, 8, 5)
    tube([(x - 0.24, y - 0.078, z - 0.17), (x - 0.15, y - 0.078, z - 0.20), (x - 0.07, y - 0.078, z - 0.17)], [0.012] * 3, dark, 4)

    # The end of the year: icicles, skates on the string of lights, a snowman who came by floe, and a board that counts the days.
    part("pegels"); ijs = mat("ijspegel", (0.74, 0.88, 0.97), 0.15); sneeuw = mat("sneeuw", (0.95, 0.97, 1.0), 0.7); rr = random.Random(11)
    for k in range(23):
        x = -2.08 + 4.16 * k / 22 + rr.uniform(-0.04, 0.04); L = rr.uniform(0.10, 0.24) + (0.20 if k % 5 == 2 else 0); y = -0.22 + rr.uniform(-0.02, 0.02)
        tube([(x, y, 2.38), (x, y, 2.38 - L * 0.55), (x, y, 2.38 - L)], [0.032, 0.020, 0.003], ijs, 6)
    for k in range(5): x = -1.75 + 0.86 * k; ball((x, -0.10, 2.46), (0.36 + 0.10 * (k % 2), 0.16, 0.07), sneeuw, 12, 6)
    part("schaatsen"); leer = [mat("schaats%d" % k, c, 0.6) for k, c in enumerate(((0.92, 0.90, 0.86), (0.16, 0.16, 0.18), (0.55, 0.24, 0.12)))]; staal = mat("ijzer", (0.80, 0.84, 0.88), 0.25)
    for k in range(6):
        u = (k + 0.75) / 6.5; x = 4.76 + 3.48 * u; top = 2.70 - 0.42 * math.sin(math.pi * u); m = leer[k % 3]
        for s in (-1, 1):
            a, h = x + s * 0.075, top - 0.30 - (0.05 if s > 0 else 0)
            tube([(x, -1.62, top), (a, -1.63, h + 0.10)], [0.006] * 2, w, 3)
            box((a, -1.63, h), (0.075, 0.09, 0.20), m, 0.02); box((a, -1.70, h - 0.075), (0.075, 0.20, 0.075), m, 0.02); box((a, -1.69, h - 0.150), (0.014, 0.27, 0.045), staal, 0.004)
    part("schots"); X, Y = 11.3, -1.2; oranje = mat("zwemvest", (0.98, 0.42, 0.08), 0.7)
    rand = [(X + r * math.cos(a), Y + r * 0.86 * math.sin(a)) for a, r in ((2 * math.pi * k / 9, 1.0 + 0.16 * math.sin(k * 2.7)) for k in range(9))]
    v = [(p[0], p[1], -0.10) for p in rand] + [(p[0], p[1], 0.16) for p in rand] + [(X + (p[0] - X) * 0.93, Y + (p[1] - Y) * 0.93, 0.21) for p in rand]
    obj("ijsschots", v, [(i + 9 * r, (i + 1) % 9 + 9 * r, (i + 1) % 9 + 9 * (r + 1), i + 9 * (r + 1)) for r in range(2) for i in range(9)] + [tuple(range(18, 27))], ijs)
    ball((X, Y, 0.24), (0.72, 0.62, 0.07), sneeuw, 16, 6)
    ball((X, Y, 0.60), (0.44, 0.42, 0.40), sneeuw, 18, 12); ball((X, Y, 1.14), (0.32, 0.30, 0.30), sneeuw, 16, 11); ball((X, Y, 1.56), (0.225, 0.22, 0.215), sneeuw, 16, 11)
    tube([(X, Y, 0.95), (X, Y, 1.14), (X, Y, 1.34)], [0.335, 0.345, 0.27], oranje, 16, round_ends=False); box((X, Y - 0.335, 1.14), (0.03, 0.03, 0.34), dark, 0.004); [box((X, Y - 0.350, z), (0.16, 0.02, 0.035), dark, 0.004) for z in (1.05, 1.22)]
    tube([(X, Y - 0.20, 1.55), (X + 0.02, Y - 0.42, 1.53)], [0.035, 0.006], mat("wortel", (0.95, 0.45, 0.08), 0.6), 7); [ball((X + s * 0.085, Y - 0.195, 1.63), 0.026, dark, 7, 5) for s in (-1, 1)]; [ball((X - 0.09 + 0.045 * k, Y - 0.20 + 0.008 * abs(k - 2), 1.475 - 0.012 * (2 - abs(k - 2))), 0.014, dark, 6, 4) for k in range(5)]
    tube([(X, Y + 0.02, 1.72), (X, Y + 0.02, 1.80), (X, Y + 0.02, 1.90), (X, Y + 0.02, 1.96)], [0.215, 0.205, 0.13, 0.03], blue, 14); tube([(X, Y + 0.02, 1.70), (X, Y + 0.02, 1.76)], [0.226] * 2, w, 14, round_ends=False); ball((X, Y + 0.02, 1.99), 0.055, w, 9, 6)
    for s in (-1, 1): tube([(X + s * 0.28, Y, 1.22), (X + s * 0.55, Y - 0.06, 1.42), (X + s * 0.72, Y - 0.10, 1.40 + 0.22 * (s > 0))], [0.022, 0.018, 0.010], beam, 5)
    tube([(X - 0.9, Y - 0.2, 0.22), (10.5, -1.9, 0.10), (9.75, -2.6, 0.50)], [0.018] * 3, rope, 5)
    part("teller"); X = 6.9; Z = 3.62
    for s in (-1, 1): tube([(X + s * 0.85, 1.52, 3.10), (X + s * 0.85, 1.52, Z + 0.34)], [0.035] * 2, beam, 6)
    box((X, 1.47, Z), (2.10, 0.05, 0.62), new, 0.01); box((X, 1.44, Z), (2.00, 0.012, 0.53), mat("krijtbord", (0.12, 0.20, 0.17), 0.9), 0)
    LT = {"N": "101111111111101", "O": "111101101101111", "G": "111100101101111", "D": "110101101101110", "A": "111101111101101", "E": "111100110100111", "1": "010110010010111", "7": "111001010010010"}
    def woord(txt, x0, z0, q, m):
        for i, c in enumerate(txt):
            for n_, b in enumerate(LT.get(c, "0" * 15)):
                if b == "1": box((x0 + i * q * 4 + (n_ % 3) * q, 1.430, z0 - (n_ // 3) * q), (q * 1.02, 0.010, q * 1.02), m, 0)
    woord("NOG", -0.92 + X, Z + 0.10, 0.045, w); woord("171", -0.30 + X, Z + 0.17, 0.083, yel)
    ball((X + 0.84, 1.42, Z + 0.10), (0.10, 0.012, 0.10), yel, 14, 7); [tube([(X + 0.84 + 0.125 * math.cos(a), 1.425, Z + 0.10 + 0.125 * math.sin(a)), (X + 0.84 + 0.165 * math.cos(a), 1.425, Z + 0.10 + 0.165 * math.sin(a))], [0.010] * 2, yel, 4) for a in [k * math.pi / 4 for k in range(8)]]
    box((X, 1.46, Z + 0.335), (2.14, 0.14, 0.06), sneeuw, 0.025)

    # Spring: a house for the duck, a branch with eggs, a bathtub of tulips, and a bench that is still free.
    part("eendhuis"); eerst = set(bpy.data.objects); hoger = lambda: [o.data.transform(Matrix.Translation((0, 0, 0.17))) for o in set(bpy.data.objects) - eerst]; X, Y = -5.35, -3.35; stro = mat("stro", (0.78, 0.62, 0.30), 0.9); rr = random.Random(14)
    for k in range(6): box((X, Y - 0.62 + 0.25 * k, 0.16), (1.75, 0.22, 0.07), beam, 0.01)
    for s in (-0.6, 0.6): tube([(X + s, Y - 0.72, -0.09), (X + s, Y + 0.72, -0.09)], [0.21] * 2, blue, 12)
    for sx in (-1, 1): box((X + sx * 0.42, Y + 0.12, 0.50), (0.05, 0.80, 0.62), red, 0.01)
    box((X, Y + 0.50, 0.50), (0.86, 0.05, 0.62), red, 0.01)
    for sx in (-1, 1): box((X + sx * 0.31, Y - 0.27, 0.50), (0.24, 0.05, 0.62), red, 0.01)
    box((X, Y - 0.27, 0.74), (0.40, 0.05, 0.16), red, 0.01); box((X, Y - 0.20, 0.44), (0.40, 0.02, 0.46), dark, 0)
    obj("gevel", [(X - 0.44, Y + d, 0.80) for d in (-0.30, 0.53)] + [(X + 0.44, Y + d, 0.80) for d in (-0.30, 0.53)] + [(X, Y + d, 1.16) for d in (-0.30, 0.53)], [(0, 2, 4), (1, 5, 3)], red)
    for s in (-1, 1):
        v = [(X, Y - 0.44, 1.24), (X, Y + 0.64, 1.24), (X + s * 0.62, Y + 0.64, 0.74), (X + s * 0.62, Y - 0.44, 0.74)]; v += [(a, b, c - 0.10) for a, b, c in v]
        obj("rieten", v, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (3, 2, 6, 7), (0, 4, 5, 1)], stro)
    tube([(X, Y - 0.46, 1.23), (X, Y + 0.66, 1.23)], [0.07] * 2, stro, 7)
    for k in range(26): a = rr.uniform(0, 6.28); r = rr.uniform(0.10, 0.30); tube([(X + r * math.cos(a), Y - 0.45 + r * 0.7 * math.sin(a), 0.22), (X + r * 1.5 * math.cos(a + 0.5), Y - 0.45 + r * math.sin(a + 0.5), 0.24 + rr.uniform(0, 0.05))], [0.012, 0.006], stro, 3)
    for k in range(3): ball((X - 0.10 + 0.10 * k, Y - 0.45 + 0.05 * (k % 2), 0.29), (0.055, 0.045, 0.065), mat("ei", (0.86, 0.90, 0.80), 0.5), 9, 7)
    box((X + 0.55, Y - 0.98, 0.10), (0.26, 0.62, 0.03), new, 0.005, ("X", 0.30)); [box((X + 0.55, Y - 0.78 - 0.13 * k, 0.175 - 0.040 * k), (0.26, 0.025, 0.02), beam, 0) for k in range(4)]
    tube([(X + 0.86, Y + 0.5, 0.2), (X + 1.3, Y + 0.9, 0.08), (X + 1.75, Y + 1.2, 0.42)], [0.015] * 3, rope, 5); hoger()
    part("paastak"); x, y, z = 7.95, -3.25, 1.205; tak = mat("tak", (0.36, 0.24, 0.15), 0.85); knop = mat("bloesem", (0.97, 0.72, 0.80), 0.6); eitjes = [mat("paasei%d" % k, c, 0.35) for k, c in enumerate(((0.94, 0.28, 0.24), (0.98, 0.78, 0.20), (0.26, 0.60, 0.86), (0.42, 0.76, 0.36), (0.88, 0.50, 0.80), (0.96, 0.52, 0.16)))]
    tube([(x, y, z), (x, y, z + 0.10), (x, y, z + 0.24), (x, y, z + 0.32), (x, y, z + 0.34)], [0.085, 0.14, 0.12, 0.065, 0.075], blue, 14, round_ends=False); tube([(x, y, z + 0.145), (x, y, z + 0.165)], [0.144] * 2, w, 14, round_ends=False)
    n = 0
    for k in range(7):
        a = k * 0.898 + 0.3; q = 0.20 + 0.10 * (k % 3); top = z + 0.92 + 0.13 * ((k * 2) % 3); P = [(x, y, z + 0.28), (x + q * 0.45 * math.cos(a), y + q * 0.45 * math.sin(a), z + 0.60), (x + q * 1.25 * math.cos(a), y + q * 1.25 * math.sin(a), top)]
        tube(P, [0.014, 0.011, 0.005], tak, 5)
        for j in range(3): u = 0.35 + 0.28 * j; c = [P[1][i] + (P[2][i] - P[1][i]) * u for i in range(3)]; ball((c[0], c[1], c[2] + 0.015), 0.030, knop, 6, 4)
        for u in (0.62, 1.0):
            c = [P[1][i] + (P[2][i] - P[1][i]) * u for i in range(3)]; tube([c, (c[0], c[1], c[2] - 0.09)], [0.004] * 2, w, 3); ball((c[0], c[1], c[2] - 0.145), (0.046, 0.046, 0.062), eitjes[n % 6], 10, 7); n += 1
    part("tulpen"); eerst = set(bpy.data.objects); X, Y = -7.75, -3.15; email = mat("badkuip", (0.93, 0.93, 0.90), 0.2); aarde = mat("tulpaarde", (0.26, 0.17, 0.10), 0.95); steel = mat("tulpsteel", (0.30, 0.55, 0.22), 0.7); kelk = [mat("tulp%d" % k, c, 0.5) for k, c in enumerate(((0.90, 0.12, 0.12), (0.99, 0.76, 0.10), (0.94, 0.42, 0.62), (0.98, 0.95, 0.90), (0.55, 0.18, 0.56)))]
    for k in (-0.62, 0.62): tube([(X + k, Y - 0.62, -0.04), (X + k, Y + 0.62, -0.04)], [0.24] * 2, blue, 12)
    for k in range(5): box((X, Y - 0.5 + 0.25 * k, 0.24), (1.95, 0.22, 0.06), beam, 0.01)
    v = []; N = 20
    for r, h in ((0.52, 0.30), (0.80, 0.42), (0.90, 0.72), (0.96, 0.76), (0.86, 0.74), (0.80, 0.62)):
        for k in range(N): a = 2 * math.pi * k / N; c, s = math.cos(a), math.sin(a); v.append((X + r * math.copysign(abs(c) ** 0.75, c), Y + r * 0.52 * math.copysign(abs(s) ** 0.75, s), h))
    obj("bad", v, [(i + N * r, (i + 1) % N + N * r, (i + 1) % N + N * (r + 1), i + N * (r + 1)) for r in range(5) for i in range(N)], email, smooth=50); ball((X, Y, 0.60), (0.80, 0.41, 0.09), aarde, 16, 6)
    for k in range(26):
        a = k * 2.39996; q = math.sqrt((k + 0.5) / 26); px, py = X + 0.70 * q * math.cos(a), Y + 0.33 * q * math.sin(a); h = 1.06 + 0.12 * math.sin(k * 1.7) + 0.08 * (1 - q); dx, dy = 0.06 * math.cos(a), 0.05 * math.sin(a)
        tube([(px, py, 0.62), (px + dx * 0.4, py + dy * 0.4, 0.84), (px + dx, py + dy, h)], [0.012, 0.011, 0.010], steel, 3); m = kelk[(k * 3 + k // 7) % 5]
        tube([(px + dx, py + dy, h - 0.01), (px + dx, py + dy, h + 0.035), (px + dx, py + dy, h + 0.09), (px + dx, py + dy, h + 0.135)], [0.018, 0.056, 0.054, 0.030], m, 5)
        if k % 2 == 0: tube([(px, py, 0.62), (px - dx * 1.3, py - dy * 1.3, 0.80), (px - dx * 2.6, py - dy * 2.6, 0.92)], [0.020, 0.030, 0.004], steel, 4)
    tube([(X + 0.95, Y + 0.45, 0.25), (X + 1.2, Y + 0.9, 0.10), (X + 1.0, Y + 1.35, 0.42)], [0.015] * 3, rope, 5); hoger()
    part("bankje"); X, Y = 11.35, -4.05
    for sx in (-0.85, 0.85): tube([(X + sx, Y - 0.60, 0.06), (X + sx, Y + 0.60, 0.06)], [0.20] * 2, blue, 14)
    for k in range(6): box((X, Y - 0.60 + 0.24 * k, 0.30), (2.50, 0.215, 0.06), beam, 0.01)
    for sx in (-0.78, 0.78):
        for dy in (-0.16, 0.20): box((X + sx, Y + dy, 0.53), (0.07, 0.07, 0.42), new, 0.01)
        box((X + sx, Y - 0.24, 0.98), (0.07, 0.06, 0.62), new, 0.01, ("X", 0.12)); box((X + sx, Y + 0.02, 0.97), (0.08, 0.50, 0.05), new, 0.01); box((X + sx, Y + 0.23, 0.85), (0.06, 0.06, 0.24), new, 0.01)
    for k in range(3): box((X, Y - 0.11 + 0.16 * k, 0.76), (1.78, 0.14, 0.045), new, 0.01)
    for k in range(3): box((X, Y - 0.275 - 0.020 * k, 0.94 + 0.155 * k), (1.78, 0.045, 0.135), new, 0.01)
    LT.update({"V": "101101101101010", "R": "110101110101101", "I": "111010010010111", "J": "001001001101010"})
    box((X, Y - 0.355, 1.09), (1.02, 0.03, 0.34), mat("krijtbord", (0.12, 0.20, 0.17), 0.9), 0.005)
    for i, c in enumerate("VRIJ"):
        for n_, b in enumerate(LT[c]):
            if b == "1": box((X - 0.375 + i * 0.208 + (n_ % 3) * 0.052, Y - 0.374, 1.195 - (n_ // 3) * 0.052), (0.053, 0.010, 0.053), w, 0)
    tube([(X - 1.2, Y + 0.3, 0.34), (X - 1.5, Y + 0.45, 0.24), (X - 1.8, Y + 0.6, 0.44)], [0.018] * 3, rope, 5)
    # The weekend of the policeman: his pole, the calendar, a deck chair, and five letters on a line.
    part("springstok"); X, Y = 12.42, -4.50
    for k in range(9): tube([(X, Y, 0.30 + 0.44 * k), (X, Y, 0.30 + 0.44 * (k + 1))], [0.042, 0.042], red if k % 2 else w, 10, round_ends=False)
    tube([(X, Y, 0.28), (X, Y, 0.34)], [0.16, 0.16], dark, 12); ball((X, Y, 4.30), (0.075, 0.075, 0.075), gold, 12, 8)
    box((X, Y - 0.06, 1.30), (0.30, 0.02, 0.20), mat("bordblauw", (0.10, 0.26, 0.62), 0.5), 0.004)
    for dz in (-0.045, 0.0, 0.045): box((X, Y - 0.073, 1.30 + dz), (0.20, 0.006, 0.016), w, 0)
    part("kalender"); X, Y = 10.28, -4.52
    tube([(X, Y, 0.30), (X, Y, 2.95)], [0.045, 0.036], beam, 8)
    box((X, Y - 0.06, 1.62), (0.84, 0.035, 1.08), old, 0.01); box((X, Y - 0.085, 1.62), (0.78, 0.012, 1.02), w, 0.004)
    box((X, Y - 0.094, 2.06), (0.74, 0.008, 0.10), red, 0)
    for k, c in enumerate(((0.16, 0.44, 0.62), (0.34, 0.56, 0.20), (0.92, 0.62, 0.22), (0.20, 0.36, 0.50), (0.50, 0.66, 0.30), (0.80, 0.42, 0.30))):
        x_, z_ = X - 0.18 + 0.36 * (k % 2), 1.83 - 0.30 * (k // 2); m = mat("kiekje%d" % k, c, 0.8)
        box((x_, Y - 0.094, z_), (0.32, 0.008, 0.25), m, 0); box((x_, Y - 0.099, z_ - 0.075), (0.32, 0.006, 0.10), teal, 0)
        ball((x_ + 0.03 * (-1) ** k, Y - 0.103, z_ - 0.02), (0.060, 0.010, 0.036), [w, dark, beam][k % 3], 10, 6); ball((x_ + 0.075 * (-1) ** k, Y - 0.105, z_ + 0.030), (0.026, 0.010, 0.026), [w, dark, beam][k % 3], 8, 5)
    part("ligstoel"); X, Y = 14.25, -3.85; doek1 = mat("ligdoek", (0.10, 0.24, 0.56), 0.8)
    for sx in (-0.80, 0.80): tube([(X + sx, Y - 0.72, 0.06), (X + sx, Y + 0.72, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.72 + 0.24 * k, 0.30), (2.30, 0.215, 0.06), beam, 0.01)
    tube([(X - 1.10, Y - 0.2, 0.33), (X - 1.4, Y - 0.2, 0.24), (X - 1.75, Y - 0.2, 0.36)], [0.018] * 3, rope, 5)
    for sx in (-0.33, 0.33):
        tube([(X - 0.35 + sx, Y - 0.55, 1.22), (X - 0.35 + sx, Y + 0.50, 0.40)], [0.026] * 2, new, 7); tube([(X - 0.35 + sx, Y - 0.42, 0.34), (X - 0.35 + sx, Y + 0.30, 0.92)], [0.026] * 2, new, 7)
    for y_, z_ in ((-0.55, 1.22), (0.50, 0.62)): tube([(X - 0.70, Y + y_, z_), (X, Y + y_, z_)], [0.026] * 2, new, 7)
    n_ = 9; st = 7
    for q in range(st):
        v = []
        for i in range(n_ + 1):
            u = i / n_; y_ = -0.55 + 1.05 * u; z_ = 1.22 - 0.60 * u - 0.27 * math.sin(math.pi * u); v += [(X - 0.66 + 0.62 * q / st, Y + y_, z_), (X - 0.66 + 0.62 * (q + 1) / st, Y + y_, z_)]
        f = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n_)]; obj("doek%d" % q, v + [(a_, b_, c_ - 0.012) for a_, b_, c_ in v], f + [tuple(k + len(v) for k in g[::-1]) for g in f], doek1 if q % 2 else w)
    tube([(X + 0.55, Y - 0.25, 0.33), (X + 0.55, Y - 0.25, 2.45)], [0.030, 0.024], new, 8); ball((X + 0.55, Y - 0.25, 2.50), (0.05, 0.05, 0.05), gold, 10, 6)
    v = [(X + 0.55, Y - 0.25, 2.46)]; N = 16
    for r_, h_ in ((0.55, 2.32), (1.02, 2.06)): v += [(X + 0.55 + r_ * math.cos(2 * math.pi * k / N), Y - 0.25 + r_ * math.sin(2 * math.pi * k / N), h_) for k in range(N)]
    for j, m in enumerate((doek1, w)):
        f = []
        for k in range(N):
            if (k // 2) % 2 == j: k2 = (k + 1) % N; f += [(0, 1 + k, 1 + k2), (1 + k, 1 + N + k, 1 + N + k2, 1 + k2)]
        obj("parasol%d" % j, v + [(a_, b_, c_ - 0.014) for a_, b_, c_ in v], f + [tuple(k + len(v) for k in g[::-1]) for g in f], m)
    box((X + 0.55, Y + 0.35, 0.50), (0.34, 0.34, 0.34), crate, 0.02); tube([(X + 0.55, Y + 0.35, 0.67), (X + 0.55, Y + 0.35, 0.84)], [0.045, 0.055], mat("limonade", (0.98, 0.55, 0.14), 0.3), 10)
    ball((X + 0.30, Y + 0.62, 0.40), (0.14, 0.17, 0.05), mat("petblauw", (0.05, 0.09, 0.20), 0.7), 14, 7); ball((X + 0.30, Y + 0.62, 0.44), (0.12, 0.13, 0.07), mat("petblauw", (0.05, 0.09, 0.20), 0.7), 14, 7)
    part("letterlijn"); LT = {"S": "111100111001111", "L": "100100100100111", "O": "111101101101111", "T": "111010010010010"}; tint = [red, yel, teal, blue, mat("oranjevlag", (0.95, 0.46, 0.10), 0.8)]
    lijn = lambda u: (10.28 + 2.14 * u, -4.52 + 0.02 * u, 2.90 + 0.55 * u - 0.9 * u * (1 - u))
    tube([lijn(k / 12) for k in range(13)], [0.012] * 13, rope, 5)
    for i, c in enumerate("SLOOT"):
        x_, y_, z_ = lijn((i + 0.62) / 5.24); box((x_, y_, z_ - 0.26), (0.36, 0.022, 0.46), tint[i], 0.004)
        for q, b in enumerate(LT[c]):
            if b == "1": box((x_ - 0.075 + 0.075 * (q % 3), y_ - 0.016, z_ - 0.12 - 0.070 * (q // 3)), (0.077, 0.012, 0.072), w, 0)
    # The weekend without engines: a float with a weathercock from the kitchen, the post of hide and seek, a hammock out of a sail, and an engine that does something useful at last.
    part("windwijzer"); X, Y = 17.75, -3.90
    for sx in (-1.15, 0, 1.15): tube([(X + sx, Y - 0.78, 0.06), (X + sx, Y + 0.78, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.78 + 0.26 * k, 0.30), (3.30, 0.235, 0.06), beam, 0.01)
    tube([(X - 1.62, Y + 0.1, 0.33), (X - 1.8, Y + 0.1, 0.24), (X - 2.35, Y + 0.05, 0.36)], [0.018] * 3, rope, 5)
    tube([(X - 1.40, Y + 0.45, 0.30), (X - 1.40, Y + 0.45, 3.30)], [0.060, 0.034], new, 9)
    zwart = mat("koekenpan", (0.09, 0.09, 0.10), 0.45); ei = mat("eigeel", (0.99, 0.70, 0.10), 0.5); x_, y_ = X - 1.40, Y + 0.45
    for q in ((-0.30, 0, 0.30, 0), (0, -0.30, 0, 0.30)): tube([(x_ + q[0], y_ + q[1], 2.86), (x_ + q[2], y_ + q[3], 2.86)], [0.014] * 2, dark, 5)
    for q in ((-0.32, 0), (0.32, 0), (0, -0.32), (0, 0.32)): ball((x_ + q[0], y_ + q[1], 2.86), (0.04, 0.04, 0.04), gold, 8, 5)
    tube([(x_ + 0.10, y_ - 0.025, 3.52), (x_ + 0.10, y_ - 0.020, 3.52), (x_ + 0.10, y_ + 0.035, 3.52)], [0.27, 0.27, 0.22], zwart, 22, round_ends=False)
    tube([(x_ + 0.36, y_, 3.52), (x_ + 0.88, y_, 3.56)], [0.030, 0.036], zwart, 7); box((x_ - 0.29, y_, 3.52), (0.24, 0.02, 0.05), zwart, 0); obj("pijl", [(x_ - 0.40, y_ - 0.012, 3.40), (x_ - 0.40, y_ - 0.012, 3.64), (x_ - 0.62, y_ - 0.012, 3.52), (x_ - 0.40, y_ + 0.012, 3.40), (x_ - 0.40, y_ + 0.012, 3.64), (x_ - 0.62, y_ + 0.012, 3.52)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], red, bevel=0)
    ball((x_ + 0.08, y_ - 0.034, 3.53), (0.19, 0.012, 0.16), w, 14, 6); ball((x_ + 0.05, y_ - 0.044, 3.55), (0.070, 0.022, 0.070), ei, 12, 6)
    part("buutpaal"); x_, y_ = X + 1.40, Y + 0.45
    tube([(x_, y_, 0.28), (x_ + 0.02, y_, 1.0), (x_ - 0.01, y_, 1.9), (x_, y_, 2.35)], [0.115, 0.10, 0.10, 0.085], old, 10); box((x_, y_, 2.38), (0.34, 0.34, 0.06), beam, 0.01); box((x_, y_, 2.43), (0.26, 0.26, 0.05), beam, 0.01)
    LT.update({"B": "110101110101110", "U": "101101101101111"})
    box((x_, y_ - 0.115, 1.48), (0.30, 0.025, 1.30), w, 0.006)
    for i, c in enumerate("BUUT"):
        for q, b in enumerate(LT[c]):
            if b == "1": box((x_ - 0.052 + 0.052 * (q % 3), y_ - 0.131, 1.98 - 0.30 * i - 0.046 * (q // 3)), (0.054, 0.010, 0.048), red, 0)
    for k in range(5): box((x_ + 0.13, y_ - 0.02 + 0.022 * k, 0.86), (0.012, 0.012, 0.13), w, 0)
    part("zeilmat"); tan = mat("taanzeil", (0.70, 0.27, 0.13), 0.8); n_ = 12
    lig = lambda u, v_: (X - 1.05 + 2.10 * u, Y + 0.45 + (v_ - 0.5) * 0.78 * (0.35 + 0.65 * math.sin(math.pi * (0.12 + 0.76 * u))), 1.30 - 0.66 * math.sin(math.pi * u) ** 0.8 + 0.24 * (2 * v_ - 1) ** 2 * math.sin(math.pi * u))
    v = [lig(i / n_, j / 4) for i in range(n_ + 1) for j in range(5)]; f = [(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(n_) for j in range(4)]
    obj("zeilmat", v + [(a_, b_, c_ - 0.02) for a_, b_, c_ in v], f + [tuple(k + len(v) for k in g[::-1]) for g in f], tan, smooth=60)
    for u, px in ((0, X - 1.40), (1, X + 1.40)):
        for v_ in (0, 0.5, 1): tube([lig(u, v_), (px, Y + 0.45, 1.62)], [0.011] * 2, rope, 5)
    c_ = lig(0.24, 0.5); box((c_[0] + 0.02, c_[1], c_[2] + 0.13), (0.30, 0.36, 0.09), w, 0.04, ("Y", 0.55)); c_ = lig(0.62, 0.5); box((c_[0], c_[1] - 0.05, c_[2] + 0.045), (0.26, 0.34, 0.035), blue, 0.01, ("Y", 0.10))
    part("motorbak"); x_, y_ = X + 0.10, Y - 0.42; groen = mat("trekkergroen", (0.16, 0.33, 0.17), 0.6); roest = mat("roest", (0.46, 0.22, 0.11), 0.95); steel = mat("tulpsteel", (0.30, 0.55, 0.22), 0.7)
    for sx in (-0.42, 0.42): box((x_ + sx, y_, 0.37), (0.10, 0.42, 0.09), beam, 0.01)
    box((x_, y_, 0.55), (1.16, 0.34, 0.30), groen, 0.03); box((x_, y_, 0.74), (1.06, 0.27, 0.10), roest, 0.015); box((x_, y_ - 0.20, 0.55), (0.62, 0.06, 0.15), roest, 0.01)
    tube([(x_ + 0.58, y_, 0.56), (x_ + 0.60, y_, 0.56), (x_ + 0.66, y_, 0.56)], [0.25, 0.25, 0.25], dark, 18, round_ends=False); tube([(x_ + 0.66, y_, 0.56), (x_ + 0.69, y_, 0.56)], [0.09, 0.07], gold, 10); tube([(x_ - 0.58, y_, 0.56), (x_ - 0.66, y_, 0.56)], [0.12, 0.12], dark, 12)
    tube([(x_ - 0.40, y_ + 0.13, 0.62), (x_ - 0.40, y_ + 0.24, 0.72), (x_ - 0.40, y_ + 0.24, 1.22)], [0.040, 0.040, 0.036], roest, 8)
    for k in range(6):
        a_ = x_ - 0.44 + 0.176 * k; h_ = 1.08 + 0.09 * math.sin(k * 2.3); tube([(a_, y_, 0.76), (a_, y_, 0.86)], [0.066, 0.066], dark, 10, round_ends=False)
        tube([(a_, y_, 0.80), (a_ + 0.02 * math.sin(k * 5), y_ - 0.02, h_)], [0.012, 0.010], steel, 5); b_ = (a_ + 0.02 * math.sin(k * 5), y_ - 0.02, h_)
        col = mat("motorbloem%d" % (k % 3), ((0.95, 0.42, 0.08), (0.99, 0.78, 0.14), (0.88, 0.20, 0.42))[k % 3], 0.6)
        for j in range(7): d_ = 2 * math.pi * j / 7 + k; ball((b_[0] + 0.052 * math.cos(d_), b_[1] - 0.012, b_[2] + 0.052 * math.sin(d_)), (0.036, 0.014, 0.036), col, 7, 4)
        ball((b_[0], b_[1] - 0.026, b_[2]), (0.030, 0.014, 0.030), zwart, 8, 5)
        for sx in (-1, 1): ball((a_ + sx * 0.05, y_ - 0.01, 0.91 + 0.03 * sx), (0.055, 0.020, 0.024), steel, 7, 4)
    # The weekend of the dog: half a rowing boat on its end to live in, a rack with everything he brought back, a lead without a dog, and his portrait.
    part("hok"); X, Y = 21.35, -3.90
    for sx in (-1.15, 0, 1.15): tube([(X + sx, Y - 0.78, 0.06), (X + sx, Y + 0.78, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.78 + 0.26 * k, 0.30), (3.30, 0.235, 0.06), old if k % 3 == 1 else beam, 0.01)
    tube([(X - 1.62, Y + 0.1, 0.33), (X - 1.75, Y + 0.1, 0.24), (X - 1.97, Y + 0.05, 0.36)], [0.018] * 3, rope, 5)
    hx, hy, n_, m_ = X + 0.02, Y + 0.16, 16, 14; hout = mat("roeiboot", (0.13, 0.40, 0.52), 0.6); binnen = mat("roeiboot_in", (0.86, 0.80, 0.66), 0.8); rand = mat("roeiboot_rand", (0.60, 0.36, 0.17), 0.7)
    wide = lambda t: 0.62 * (1.0 - t ** 2.6) ** 0.62 * (0.90 + 0.10 * math.sin(math.pi * min(1.0, t * 1.4)))
    deep = lambda t: 0.62 * (1.0 - t ** 3.4) ** 0.5
    skin = lambda t, u, k=1.0: (hx + wide(t) * k * math.cos(math.pi * u), hy + 0.12 + deep(t) * k * abs(math.sin(math.pi * u)) ** 0.75, 0.33 + 1.72 * t)
    v = [skin(0.995 * i / n_, j / m_) for i in range(n_ + 1) for j in range(m_ + 1)]; f = [(i * (m_ + 1) + j, i * (m_ + 1) + j + 1, (i + 1) * (m_ + 1) + j + 1, (i + 1) * (m_ + 1) + j) for i in range(n_) for j in range(m_)]
    # One closed shell: outside, inside, and the edges between them.
    N_ = len(v); at_ = lambda i, j, q=0: q * N_ + i * (m_ + 1) + j
    v += [skin(0.985 * i / n_, j / m_, 0.94) for i in range(n_ + 1) for j in range(m_ + 1)]; g_ = [tuple(k + N_ for k in q[::-1]) for q in f]
    r_ = [(at_(i, j), at_(i, j, 1), at_(i + 1, j, 1), at_(i + 1, j)) if j else (at_(i + 1, j), at_(i + 1, j, 1), at_(i, j, 1), at_(i, j)) for i in range(n_) for j in (0, m_)] + [(at_(i, j + 1), at_(i, j + 1, 1), at_(i, j, 1), at_(i, j)) if i == 0 else (at_(i, j), at_(i, j, 1), at_(i, j + 1, 1), at_(i, j + 1)) for i in (0, n_) for j in range(m_)]
    obj("hok_schaal", v, f + g_ + r_, hout, smooth=50, mats=[hout, binnen], idx=[0] * len(f) + [1] * (len(g_) + len(r_)))
    for u in (0, 1): tube([skin(0.995 * i / 12, u, 0.97) for i in range(13)], [0.042] * 13, rand, 7)
    tube([skin(0.995 * i / 12, 0.5, 1.02) for i in range(13)], [0.034] * 13, rand, 6)
    for t in (0.30, 0.58): tube([skin(t, j / 8, 0.90) for j in range(9)], [0.022] * 9, rand, 5)
    box((hx, hy + 0.10, 1.62), (0.62, 0.035, 0.17), w, 0.01)
    for sx in (-1, 1):
        for sz in (-1, 1): ball((hx + sx * 0.17, hy + 0.075, 1.62 + 0.030 * sz), (0.040, 0.014, 0.036), dark, 9, 5)
    box((hx, hy + 0.076, 1.62), (0.32, 0.020, 0.040), dark, 0)
    ball((hx, hy + 0.30, 0.37), (0.44, 0.34, 0.09), mat("kussen", (0.78, 0.20, 0.16), 0.9), 16, 8)
    part("flessenrek"); gx, gy = X - 1.12, Y - 0.18; glas = mat("flesglas", (0.09, 0.34, 0.15), 0.25)
    for sx in (-0.40, 0.40):
        for sy in (-0.13, 0.15): box((gx + sx, gy + sy, 0.89), (0.05, 0.05, 1.13), new, 0.005)
    for k in range(3):
        z_ = 0.46 + 0.36 * k; box((gx, gy + 0.01, z_), (0.86, 0.32, 0.03), new, 0.005); box((gx, gy - 0.14, z_ + 0.10), (0.86, 0.02, 0.035), new, 0)
        for j in range(6 if k else 5):
            a_ = gx - 0.32 + 0.128 * j; tube([(a_, gy, z_ + 0.02), (a_, gy, z_ + 0.16), (a_, gy, z_ + 0.20), (a_, gy, z_ + 0.27)], [0.043, 0.043, 0.017, 0.017], glas, 9)
            tube([(a_, gy, z_ + 0.05), (a_, gy, z_ + 0.13)], [0.0455, 0.0455], w if (j + k) % 3 else red, 9, round_ends=False)
    box((gx, gy - 0.15, 1.57), (0.74, 0.03, 0.24), w, 0.008, ("X", -0.12)); LT.update({"0": "111101101101111", "1": "010110010010111", "5": "111100111001111", ",": "000000000010010"})
    for i, c in enumerate("0,15"):
        for q, b in enumerate(LT[c]):
            if b == "1": box((gx - 0.27 + 0.18 * i + 0.042 * (q % 3), gy - 0.172, 1.645 - 0.036 * (q // 3)), (0.043, 0.010, 0.037), red, 0)
    part("riem"); px, py = X + 1.38, Y - 0.52; leer = mat("riemrood", (0.72, 0.10, 0.09), 0.6)
    tube([(px, py, 0.30), (px, py, 1.42)], [0.052, 0.046], new, 9); ball((px, py, 1.45), (0.075, 0.075, 0.065), gold, 10, 6)
    tube([(px, py - 0.05, 1.22), (px - 0.02, py - 0.13, 1.00), (px - 0.10, py - 0.16, 0.62), (px - 0.24, py - 0.17, 0.375), (px - 0.52, py - 0.12, 0.350), (px - 0.70, py - 0.02, 0.350)], [0.016] * 6, leer, 6)
    ring_ = [(px - 0.82 + 0.12 * math.cos(2 * math.pi * k / 14), py + 0.02 + 0.12 * math.sin(2 * math.pi * k / 14), 0.360) for k in range(15)]; tube(ring_, [0.020] * 15, leer, 6); ball((px - 0.70, py - 0.02, 0.36), (0.028, 0.028, 0.028), gold, 8, 5)
    box((px, py - 0.062, 1.10), (0.40, 0.022, 0.30), w, 0.006); ball((px, py - 0.078, 1.07), (0.062, 0.012, 0.050), dark, 10, 5)
    for k in range(4): ball((px - 0.081 + 0.054 * k, py - 0.078, 1.142 + (0.024 if k in (1, 2) else 0)), (0.023, 0.012, 0.030), dark, 8, 5)
    part("portret"); qx, qy, qz = X + 1.16, Y + 0.42, 1.30; lak = mat("lijst", (0.86, 0.62, 0.16), 0.35); doek_ = mat("doekgroen", (0.10, 0.22, 0.17), 0.8); wit = mat("vachtwit", (0.95, 0.92, 0.86), 0.9); ros = mat("vachtros", (0.82, 0.38, 0.12), 0.9)
    for sx in (-1, 1): tube([(qx + sx * 0.42, qy - 0.02, 0.32), (qx + sx * 0.10, qy + 0.02, 1.98)], [0.026, 0.022], new, 7)
    tube([(qx, qy + 0.55, 0.32), (qx, qy + 0.05, 1.86)], [0.024, 0.020], new, 7); box((qx, qy - 0.05, 0.82), (0.80, 0.10, 0.045), new, 0.005)
    box((qx, qy - 0.02, qz), (0.72, 0.035, 0.90), doek_, 0)
    for sx in (-1, 1): box((qx + sx * 0.37, qy - 0.03, qz), (0.09, 0.075, 1.02), lak, 0.02); box((qx, qy - 0.03, qz + sx * 0.46), (0.82, 0.075, 0.09), lak, 0.02)
    for sx in (-1, 1):
        for sz in (-1, 1): ball((qx + sx * 0.37, qy - 0.055, qz + sz * 0.46), (0.075, 0.035, 0.075), lak, 9, 5)
    y0 = qy - 0.045
    ball((qx, y0, qz - 0.30), (0.21, 0.016, 0.15), wit, 16, 6); ball((qx, y0 - 0.004, qz + 0.02), (0.155, 0.020, 0.185), ros, 16, 6); ball((qx, y0 - 0.012, qz - 0.01), (0.055, 0.020, 0.185), wit, 12, 6); ball((qx, y0 - 0.018, qz - 0.085), (0.090, 0.020, 0.075), wit, 12, 6)
    for sx in (-1, 1): ball((qx + sx * 0.155, y0 - 0.010, qz + 0.005), (0.050, 0.018, 0.130), mat("vachtoor", (0.42, 0.17, 0.06), 0.9), 10, 6); ball((qx + sx * 0.068, y0 - 0.022, qz + 0.045), (0.019, 0.014, 0.023), dark, 8, 5)
    ball((qx, y0 - 0.034, qz - 0.055), (0.030, 0.014, 0.022), dark, 9, 5); obj("portretdoek", [(qx - 0.17, y0 - 0.022, qz - 0.165), (qx + 0.17, y0 - 0.022, qz - 0.165), (qx, y0 - 0.022, qz - 0.34)], [(0, 2, 1), (0, 1, 2)], leer)
    box((qx, qy - 0.075, qz - 0.46), (0.30, 0.014, 0.050), dark, 0)
    # The weekend on the farm: a sofa of hay, a gate that is always open, a milk churn with a tap, and a sheep that will not go home.
    part("hooibank"); X, Y = 25.05, -3.90; hooi = mat("hooi", (0.80, 0.62, 0.22), 0.95); stro = mat("stro", (0.93, 0.79, 0.40), 0.95); touw_ = mat("baaltouw", (0.74, 0.18, 0.12), 0.8)
    for sx in (-1.15, 0, 1.15): tube([(X + sx, Y - 0.78, 0.06), (X + sx, Y + 0.78, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.78 + 0.26 * k, 0.30), (3.30, 0.235, 0.06), old if k % 3 == 2 else beam, 0.01)
    tube([(X - 1.62, Y + 0.1, 0.33), (X - 1.85, Y + 0.1, 0.22), (X - 2.05, Y + 0.05, 0.36)], [0.018] * 3, rope, 5)
    def baal(c, s, turn=0.0):
        box(c, s, hooi, 0.05, ("Z", turn))
        ca, sa = math.cos(turn), math.sin(turn); at_ = lambda x, y, z: (c[0] + ca * x - sa * y, c[1] + sa * x + ca * y, c[2] + z)
        for u in (-0.26, 0.26): tube([at_(u * s[0], y, z) for y, z in ((-s[1] / 2 - .006, -s[2] / 2), (-s[1] / 2 - .006, s[2] / 2 + .006), (s[1] / 2 + .006, s[2] / 2 + .006), (s[1] / 2 + .006, -s[2] / 2))], [0.011] * 4, touw_, 5)
        for k in range(16):
            x, y = (rng_h.random() - 0.5) * s[0] * 0.9, (rng_h.random() - 0.5) * s[1] * 0.9; a = rng_h.random() * 6.28; L = 0.05 + 0.07 * rng_h.random()
            tube([at_(x, y, s[2] / 2 - 0.004), at_(x + L * math.cos(a), y + L * math.sin(a), s[2] / 2 + 0.03 * rng_h.random() + 0.006)], [0.007, 0.004], stro, 4)
    import random as rnd_; rng_h = rnd_.Random(17)
    baal((X - 1.02, Y + 0.10, 0.545), (0.98, 0.52, 0.42)); baal((X - 0.02, Y + 0.10, 0.545), (0.98, 0.52, 0.42), 0.02)
    baal((X - 0.98, Y + 0.50, 0.76), (0.98, 0.30, 0.86), -0.02); baal((X + 0.02, Y + 0.50, 0.74), (0.98, 0.30, 0.82), 0.02)
    box((X - 1.10, Y - 0.02, 0.775), (0.42, 0.44, 0.035), red, 0.012, ("Z", 0.06)); box((X - 1.10, Y + 0.33, 1.00), (0.42, 0.035, 0.42), red, 0.012)
    for k in range(3): box((X - 1.22 + 0.12 * k, Y - 0.02, 0.794), (0.035, 0.445, 0.006), w, 0, ("Z", 0.06)); box((X - 1.22 + 0.12 * k, Y + 0.311, 1.00), (0.035, 0.006, 0.42), w, 0)
    part("hek"); hx, hy = X + 1.52, Y + 0.62
    tube([(hx, hy, 0.30), (hx, hy, 1.62)], [0.062, 0.056], old, 9)
    hekx = lambda u: hx - 0.08 - u
    for z_ in (0.52, 0.74, 0.96, 1.18, 1.40): box((hekx(0.44), hy, z_), (0.88, 0.035, 0.075), w, 0.006)
    for u in (0.03, 0.85): box((hekx(u), hy - 0.03, 0.96), (0.075, 0.04, 1.00), w, 0.006)
    tube([(hekx(0.08), hy - 0.04, 1.38), (hekx(0.82), hy - 0.04, 0.55)], [0.024] * 2, w, 6)
    for z_ in (0.66, 1.28): tube([(hx - 0.06, hy, z_ - 0.05), (hx - 0.06, hy, z_ + 0.05)], [0.022] * 2, dark, 6)
    box((hekx(0.44), hy - 0.045, 1.29), (0.62, 0.018, 0.27), mat("hekgeel", (0.96, 0.74, 0.10), 0.6), 0.008); LT.update({"D": "110101101101110", "I": "111010010010111", "C": "111100100100111", "H": "101101111101101", "T": "111010010010010"})
    for i, c in enumerate("DICHT"):
        for q, b in enumerate(LT[c]):
            if b == "1": box((hekx(0.44) - 0.225 + 0.100 * i + 0.026 * (q % 3), hy - 0.057, 1.355 - 0.032 * (q // 3)), (0.027, 0.008, 0.033), dark, 0)
    part("melkbus"); mx, my = X - 1.34, Y - 0.52; steel = mat("melkbusstaal", (0.70, 0.74, 0.78), 0.30)
    box((mx, my, 0.42), (0.48, 0.44, 0.18), old, 0.01); tube([(mx, my, 0.51), (mx, my, 0.98), (mx, my, 1.08), (mx, my, 1.15), (mx, my, 1.20)], [0.185, 0.185, 0.125, 0.118, 0.145], steel, 18, round_ends=False)
    for z_ in (0.55, 0.94): tube([(mx, my, z_), (mx, my, z_ + 0.035)], [0.194] * 2, steel, 18, round_ends=False)
    ball((mx, my, 1.225), (0.150, 0.150, 0.045), steel, 16, 6)
    for sx in (-1, 1): tube([(mx + sx * 0.13, my, 1.00), (mx + sx * 0.235, my, 1.03), (mx + sx * 0.235, my, 1.13), (mx + sx * 0.12, my, 1.13)], [0.014] * 4, steel, 6)
    tube([(mx, my - 0.17, 0.62), (mx, my - 0.29, 0.62), (mx, my - 0.29, 0.56)], [0.022] * 3, gold, 8); box((mx, my - 0.25, 0.665), (0.10, 0.022, 0.022), gold, 0.004)
    ball((mx, my - 0.188, 0.80), (0.085, 0.012, 0.075), w, 14, 5)
    for dx, dz, r_ in ((-0.03, 0.02, 0.035), (0.04, -0.015, 0.030), (0.0, -0.05, 0.020)): ball((mx + dx, my - 0.198, 0.80 + dz), (r_, 0.008, r_ * 0.8), dark, 8, 4)
    part("schaap"); sx0, sy0, sz0 = X + 0.92, Y - 0.02, 0.33; vacht = mat("schapenvacht", (0.93, 0.90, 0.82), 0.98); snoet = mat("schapensnoet", (0.10, 0.09, 0.09), 0.8)
    sr = rnd_.Random(5)
    ball((sx0, sy0, sz0 + 0.62), (0.25, 0.40, 0.25), vacht, 16, 10)
    for k in range(46):
        a = 2.39996 * k; z_ = 1 - 2 * (k + 0.5) / 46; r_ = math.sqrt(1 - z_ * z_); d_ = 0.085 + 0.035 * sr.random()
        ball((sx0 + 0.235 * r_ * math.cos(a), sy0 + 0.385 * r_ * math.sin(a), sz0 + 0.62 + 0.235 * z_), (d_, d_, d_), vacht, 8, 6)
    for a in (-1, 1):
        for b in (-1, 1): tube([(sx0 + 0.125 * a, sy0 + 0.23 * b, sz0 + 0.45), (sx0 + 0.125 * a, sy0 + 0.23 * b, sz0 + 0.01)], [0.045, 0.036], snoet, 8)
    kx, ky, kz = sx0 - 0.03, sy0 - 0.50, sz0 + 0.88
    tube([(sx0, sy0 - 0.32, sz0 + 0.70), (kx, ky + 0.06, kz - 0.02)], [0.13, 0.10], vacht, 10)
    ball((kx, ky, kz), (0.092, 0.150, 0.105), snoet, 14, 9); ball((kx, ky - 0.105, kz - 0.035), (0.066, 0.080, 0.062), snoet, 12, 8)
    for dx, dy, dz in ((0, 0.03, 0.11), (-0.06, 0.05, 0.085), (0.06, 0.05, 0.085), (0, -0.03, 0.105)): ball((kx + dx, ky + dy, kz + dz), (0.062, 0.062, 0.050), vacht, 8, 6)
    for sx in (-1, 1):
        ball((kx + sx * 0.140, ky + 0.045, kz + 0.020), (0.075, 0.036, 0.026), snoet, 10, 6)
        ball((kx + sx * 0.068, ky - 0.075, kz + 0.035), (0.026, 0.026, 0.028), w, 9, 6); ball((kx + sx * 0.078, ky - 0.094, kz + 0.035), (0.013, 0.013, 0.015), dark, 7, 5)
    box((kx + 0.205, ky + 0.040, kz + 0.008), (0.060, 0.010, 0.055), mat("oormerk", (0.98, 0.78, 0.08), 0.6), 0.004)
    # The weekend grandmother went up: a spare basket to sit in, a telescope on a post, a tower block for starlings, and a windsock.
    part("mandstoel"); X, Y = 28.75, -3.90; wick = mat("mandriet", (0.62, 0.41, 0.19), 0.9); wick2 = mat("mandriet2", (0.72, 0.50, 0.25), 0.9); orj = mat("ballonoranje", (0.94, 0.40, 0.09), 0.8); crm = mat("balloncreme", (0.96, 0.90, 0.74), 0.8); tl = mat("ballonteal", (0.10, 0.44, 0.44), 0.8)
    for sx in (-1.15, 0, 1.15): tube([(X + sx, Y - 0.78, 0.06), (X + sx, Y + 0.78, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.78 + 0.26 * k, 0.30), (3.30, 0.235, 0.06), old if k % 3 == 1 else beam, 0.01)
    tube([(X - 1.62, Y + 0.1, 0.33), (X - 1.85, Y + 0.1, 0.22), (X - 2.05, Y + 0.05, 0.36)], [0.018] * 3, rope, 5)
    bx, by = X - 0.33, Y + 0.10
    # Three high walls and a low front, woven in rows.
    for k in range(9):
        z_ = 0.375 + 0.095 * k; m_ = wick if k % 2 else wick2
        box((bx, by + 0.50, z_), (1.16, 0.075, 0.088), m_, 0.022)
        for sx in (-1, 1): box((bx + sx * 0.57, by + 0.02, z_), (0.075, 1.02, 0.088), m_, 0.022) if k < 7 else box((bx + sx * 0.57, by + 0.30, z_), (0.075, 0.46, 0.088), m_, 0.022)
        if k < 3: box((bx, by - 0.48, z_), (1.16, 0.075, 0.088), m_, 0.022)
    box((bx, by + 0.50, 1.235), (1.24, 0.12, 0.065), leer, 0.02); box((bx, by - 0.48, 0.655), (1.24, 0.12, 0.055), leer, 0.02)
    for sx in (-1, 1): box((bx + sx * 0.57, by + 0.30, 1.235), (0.12, 0.50, 0.065), leer, 0.02); box((bx + sx * 0.57, by - 0.22, 1.035), (0.12, 0.56, 0.055), leer, 0.02)
    box((bx, by + 0.02, 0.50), (1.06, 0.92, 0.24), wick, 0.02)
    ball((bx, by - 0.02, 0.665), (0.48, 0.40, 0.085), orj, 18, 8); ball((bx, by + 0.36, 0.90), (0.42, 0.10, 0.24), crm, 18, 8)
    for sx in (-1, 1): tube([(bx + sx * 0.545, by + 0.485, 1.24), (bx + sx * 0.44, by + 0.33, 1.98)], [0.020] * 2, steel, 6)
    tube([(bx - 0.44, by + 0.33, 1.98), (bx, by + 0.33, 2.03), (bx + 0.44, by + 0.33, 1.98)], [0.020] * 3, steel, 6)
    for k in range(7):
        a = -0.40 + 0.133 * k; c_ = (orj, crm, tl, crm)[k % 4]; v = [(bx + a - 0.055, by + 0.325, 1.985), (bx + a + 0.055, by + 0.325, 1.985), (bx + a, by + 0.315, 1.83)]; obj("vlaggetje", v + [(p, q + 0.010, r) for p, q, r in v], [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (2, 1, 4, 5), (1, 0, 3, 4)], c_, smooth=0)
    part("kijker"); qx, qy = X + 0.86, Y - 0.42
    tube([(qx, qy, 0.32), (qx, qy, 0.37)], [0.20, 0.17], dark, 14, round_ends=False); tube([(qx, qy, 0.36), (qx, qy, 1.18)], [0.052, 0.042], tl, 10); ball((qx, qy, 1.20), (0.075, 0.075, 0.075), gold, 12, 8)
    d_ = lambda t, s=0.0: (qx + s, qy - t, 1.29 + 0.26 * t)
    for s_ in (-0.075, 0.075):
        tube([d_(-0.26, s_), d_(-0.18, s_)], [0.048, 0.040], dark, 10, round_ends=False); tube([d_(-0.18, s_), d_(0.10, s_)], [0.050, 0.060], gold, 12, round_ends=False); tube([d_(0.10, s_), d_(0.30, s_), d_(0.33, s_)], [0.066, 0.082, 0.082], tl, 12, round_ends=False)
        ball(d_(0.325, s_), (0.070, 0.016, 0.070), mat("lens", (0.55, 0.78, 0.90), 0.12), 12, 5)
    box(d_(-0.02), (0.10, 0.10, 0.05), gold, 0.01)
    box((qx, qy - 0.060, 0.84), (0.21, 0.012, 0.15), w, 0.004); box((qx, qy - 0.068, 0.875), (0.13, 0.006, 0.022), dark, 0); box((qx, qy - 0.068, 0.825), (0.16, 0.006, 0.022), dark, 0)
    part("flat"); fx, fy = X - 1.32, Y + 0.42; lila = mat("flatwit", (0.93, 0.90, 0.82), 0.8)
    tube([(fx, fy, 0.30), (fx, fy, 1.52)], [0.060, 0.050], old, 9)
    box((fx, fy, 1.52), (0.62, 0.46, 0.05), old, 0.01); box((fx, fy, 2.02), (0.50, 0.34, 0.96), lila, 0.012)
    v = [(fx - 0.33, fy - 0.25, 2.50), (fx + 0.33, fy - 0.25, 2.50), (fx + 0.33, fy + 0.25, 2.50), (fx - 0.33, fy + 0.25, 2.50), (fx - 0.33, fy, 2.74), (fx + 0.33, fy, 2.74)]; obj("flatdak", v, [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (3, 2, 1, 0)], orj, smooth=0)
    for r_ in range(4):
        box((fx, fy - 0.20, 1.60 + 0.235 * r_), (0.52, 0.10, 0.022), old, 0.004)
        for s_ in (-1, 1):
            dx_ = fx + s_ * 0.125; dz_ = 1.725 + 0.235 * r_; ball((dx_, fy - 0.171, dz_), (0.046, 0.010, 0.046), dark, 12, 5); box((dx_ + 0.075, fy - 0.175, dz_ - 0.05), (0.030, 0.008, 0.030), (red, tl, gold, orj)[(r_ * 2 + (s_ > 0)) % 4], 0)
    # One tenant looks out, one is on the roof.
    for (u, t_, z_), k in (((fx - 0.125, fy - 0.185, 1.725 + 0.47), 0.6), ((fx + 0.16, fy, 2.80), 1.0)):
        ball((u, t_, z_), (0.055 * k + 0.012, 0.085 * k, 0.055 * k + 0.012), dark, 10, 7); ball((u, t_ - 0.055, z_ + 0.045 * k), (0.036, 0.040, 0.036), dark, 9, 6); tube([(u, t_ - 0.09, z_ + 0.045 * k), (u, t_ - 0.135, z_ + 0.040 * k)], [0.011, 0.004], gold, 5)
    part("windzak"); zx, zy = X + 1.40, Y + 0.55
    tube([(zx, zy, 0.30), (zx, zy, 4.05)], [0.052, 0.030], w, 10); ball((zx, zy, 4.09), (0.055, 0.055, 0.055), gold, 10, 7)
    for k in range(3): tube([(zx, zy, 0.75 + 1.0 * k), (zx, zy, 1.05 + 1.0 * k)], [0.056 - 0.006 * k] * 2, red, 10, round_ends=False)
    hoop = [(zx + 0.30 * math.cos(a) * 0.12 + 0.10, zy + 0.27 * math.sin(a), 3.72 + 0.27 * math.cos(a)) for a in [i * math.tau / 14 for i in range(15)]]; tube(hoop, [0.014] * 15, steel, 5)
    # Five bands, sagging towards the end, a little thinner every time; the cloth is a closed tube with an inside.
    P_ = [(0.10, 3.72, 0.27), (0.50, 3.70, 0.245), (0.90, 3.64, 0.215), (1.28, 3.53, 0.185), (1.62, 3.38, 0.155), (1.90, 3.20, 0.125)]
    for k in range(5):
        (x0, z0, r0), (x1, z1, r1) = P_[k], P_[k + 1]; v = []
        for x_, z_, r_ in ((x0, z0, r0), (x1, z1, r1), (x1, z1, r1 - 0.014), (x0, z0, r0 - 0.014)): v += [(zx + x_, zy + r_ * math.sin(i * math.tau / 14), z_ + r_ * math.cos(i * math.tau / 14)) for i in range(14)]
        obj("windzakbaan", v, [(q * 14 + i, q * 14 + (i + 1) % 14, ((q + 1) % 4) * 14 + (i + 1) % 14, ((q + 1) % 4) * 14 + i) for q in range(4) for i in range(14)], (orj, crm, tl, crm, orj)[k], smooth=50)
    # The weekend Bolle came: his chair, three cool boxes, a tub of water balloons and a palm tree full of air.
    part("zwemband"); X, Y = 32.45, -3.90; geel = mat("bandgeel", (0.98, 0.76, 0.06), 0.4); orb = mat("bandoranje", (0.96, 0.38, 0.05), 0.4); teal = mat("bolteal", (0.05, 0.58, 0.55), 0.8)
    for sx in (-1.15, 0, 1.15): tube([(X + sx, Y - 0.78, 0.06), (X + sx, Y + 0.78, 0.06)], [0.20] * 2, blue, 14)
    for k in range(7): box((X, Y - 0.78 + 0.26 * k, 0.30), (3.30, 0.235, 0.06), old if k % 3 == 2 else beam, 0.01)
    tube([(X - 1.62, Y + 0.1, 0.33), (X - 1.85, Y + 0.1, 0.22), (X - 2.05, Y + 0.05, 0.36)], [0.018] * 3, rope, 5)
    bx, by = X - 0.40, Y - 0.12
    for k in range(8):
        a_ = [k * math.tau / 8 + j * math.tau / 32 for j in range(5)]
        tube([(bx + 0.50 * math.cos(a), by + 0.50 * math.sin(a), 0.53) for a in a_], [0.205] * 5, geel if k % 2 else orb, 14, round_ends=False)
    ball((bx, by, 0.52), (0.40, 0.40, 0.13), teal, 18, 8)
    ball((bx, by + 0.46, 0.84), (0.34, 0.12, 0.20), w, 16, 8)
    tube([(bx + 0.52, by - 0.26, 0.72), (bx + 0.52, by - 0.26, 0.84)], [0.050, 0.055], red, 12, round_ends=False); tube([(bx + 0.52, by - 0.26, 0.835), (bx + 0.52, by - 0.26, 0.845)], [0.046] * 2, dark, 12, round_ends=False)
    part("koelboxen"); kx, ky = X + 1.05, Y + 0.20
    for k, (dx, dy, c_) in enumerate(((0, 0, mat("koelblauw", (0.10, 0.34, 0.72), 0.5)), (0.05, -0.03, red), (-0.04, 0.02, teal))):
        z_ = 0.33 + 0.395 * k
        box((kx + dx, ky + dy, z_ + 0.150), (0.66 - 0.05 * k, 0.44 - 0.03 * k, 0.30), c_, 0.03); box((kx + dx, ky + dy, z_ + 0.335), (0.69 - 0.05 * k, 0.47 - 0.03 * k, 0.085), w, 0.025)
        box((kx + dx, ky + dy - 0.225 + 0.015 * k, z_ + 0.255), (0.10, 0.02, 0.09), w, 0.006)
        box((kx + dx, ky + dy - 0.222 + 0.015 * k, z_ + 0.105), (0.26, 0.012, 0.10), crm, 0.004)
    tube([(kx - 0.24, ky + 0.02, 1.52), (kx - 0.20, ky + 0.02, 1.60), (kx + 0.12, ky + 0.02, 1.60), (kx + 0.16, ky + 0.02, 1.52)], [0.018] * 4, w, 7)
    part("ballonton"); tx, ty = X + 0.95, Y - 0.56
    tube([(tx, ty, 0.33), (tx, ty, 0.52), (tx, ty, 0.72)], [0.27, 0.315, 0.31], old, 18, round_ends=False)
    for z_ in (0.42, 0.63): tube([(tx, ty, z_), (tx, ty, z_ + 0.035)], [0.316, 0.322], steel, 18, round_ends=False)
    for k in range(17):
        a, r_ = 2.39996 * k, 0.235 * math.sqrt((k + 0.4) / 17); z_ = 0.70 + 0.17 * (1 - (r_ / 0.25) ** 2)
        c_ = (red, geel, mat("ballonblauw", (0.10, 0.42, 0.88), 0.35), teal, mat("ballonroze", (0.95, 0.36, 0.58), 0.35))[k % 5]
        ball((tx + r_ * math.cos(a), ty + r_ * math.sin(a), z_), (0.085, 0.085, 0.092), c_, 10, 7)
    ball((tx - 0.42, ty - 0.02, 0.385), (0.080, 0.080, 0.066), geel, 10, 7)
    part("palm"); px, py = X - 1.25, Y + 0.46; blad = mat("palmgroen", (0.10, 0.60, 0.20), 0.45); blad2 = mat("palmlicht", (0.36, 0.76, 0.18), 0.45); stam = mat("palmstam", (0.97, 0.80, 0.56), 0.5); stam2 = geel
    ball((px, py, 0.40), (0.34, 0.34, 0.12), geel, 16, 7)
    for k in range(8): ball((px + 0.012 * k * k * 0.5, py, 0.52 + 0.205 * k), (0.155 - 0.006 * k, 0.155 - 0.006 * k, 0.130), stam if k % 2 else stam2, 14, 8)
    cx_, cz_ = px + 0.32, 2.12
    for k in range(7):
        a = k * math.tau / 7 + 0.2; n_ = 0.10 if k % 2 else 0.0
        q_ = [(0.04, 0.02, 0.05), (0.28, 0.20 + n_, 0.135), (0.55, 0.20 + n_, 0.150), (0.80, 0.02 + n_, 0.105), (0.96, -0.24 + n_, 0.030)]
        tube([(cx_ + r_ * math.cos(a), py + r_ * math.sin(a), cz_ + z_) for r_, z_, _ in q_], [t_ for _, _, t_ in q_], blad if k % 2 else blad2, 10, flat=(1, 0.34))
    for a in (0.4, 2.5, 4.6): ball((cx_ + 0.13 * math.cos(a), py + 0.13 * math.sin(a), cz_ - 0.06), (0.080, 0.080, 0.080), leer, 10, 7)

def _taart(at, k, base=True):
    """The cake of eighty: five layers, each a group of its own when it stands alone."""
    pink = mat("glazuur", (0.94, 0.52, 0.60), 0.45); cream = mat("room", (0.97, 0.93, 0.83), 0.6); cake = mat("cake", (0.80, 0.56, 0.28), 0.9); kers = mat("kers", (0.74, 0.05, 0.08), 0.25); wax = mat("kaars", (0.55, 0.80, 0.86), 0.6); vlam = mat("vlammetje", (1.0, 0.72, 0.22), 0.5); plate = mat("schaal", (0.86, 0.88, 0.88), 0.25)
    x, y, z = at
    def solo(i):
        if not base: GROUP[0] = "laag%d" % i; PIVOT[GROUP[0]] = Vector((0, 0, 0))
    if not base: GROUP[0] = "schaal"; PIVOT["schaal"] = Vector((0, 0, 0))
    tube([(x, y, z), (x, y, z + 0.02 * k), (x, y, z + 0.03 * k)], [0.36 * k, 0.44 * k, 0.44 * k], plate, 26, round_ends=False)
    R = [0.37, 0.31, 0.25, 0.19, 0.13]; h = z + 0.03 * k; H = 0.17 * k
    for i, r in enumerate(R):
        solo(i); r *= k
        q = (x, y, h) if base else (0, 0, 0); a0, b0, c0 = q
        tube([(a0, b0, c0), (a0, b0, c0 + H * 0.45)], [r * 0.97] * 2, cake, 26, round_ends=False); tube([(a0, b0, c0 + H * 0.40), (a0, b0, c0 + H * 0.52)], [r * 0.99] * 2, cream, 26, round_ends=False)
        tube([(a0, b0, c0 + H * 0.52), (a0, b0, c0 + H * 0.90), (a0, b0, c0 + H)], [r * 1.02, r * 1.02, r * 0.93], pink if i % 2 == 0 else cream, 26, round_ends=False)
        n = 14 - 2 * i
        for j in range(n):
            a = j * 2 * math.pi / n; ball((a0 + r * 0.93 * math.cos(a), b0 + r * 0.93 * math.sin(a), c0 + H), (0.032 * k, 0.032 * k, 0.026 * k), cream if i % 2 == 0 else pink, 8, 5)
            if j % 2 == 0: box((a0 + r * 1.025 * math.cos(a), b0 + r * 1.025 * math.sin(a), c0 + H * (0.50 - 0.10 * (j % 4))), (0.05 * k, 0.05 * k, 0.09 * k), pink if i % 2 == 0 else cream, 0.02 * k, ("Z", a))
        if i < 4:
            for j in range(6): a = (j + 0.5) * math.pi / 3; ball((a0 + r * 0.90 * math.cos(a), b0 + r * 0.90 * math.sin(a), c0 + H + 0.03 * k), (0.022 * k,) * 3, kers, 8, 6)
        else:
            for j in range(5): a = j * 2 * math.pi / 5; u, t = a0 + 0.065 * k * math.cos(a), b0 + 0.065 * k * math.sin(a); tube([(u, t, c0 + H), (u, t, c0 + H + 0.13 * k)], [0.011 * k] * 2, wax, 6); tube([(u, t, c0 + H + 0.135 * k), (u, t, c0 + H + 0.155 * k), (u, t, c0 + H + 0.19 * k)], [0.006 * k, 0.013 * k, 0.002 * k], vlam, 6)
        h += H

def taart():
    """The same cake for on the bow: the dish and five layers apart, each from its own middle."""
    _taart((0, 0, 0), 1.0, False); GROUP[0] = ""

def gitaar():
    """The guitar for at the fire. It lies along x with the neck to -x and the strings to +y."""
    top = mat("blad", (0.80, 0.52, 0.24)); side = mat("zij", (0.40, 0.20, 0.09)); dark = mat("toets", (0.13, 0.08, 0.06)); steel = mat("snaar", (0.86, 0.84, 0.76)); stick = mat("plakker", (0.90, 0.36, 0.20)); N = 30
    def rim(y, k=1.0): return [(x * k, y, z * k) for x, z in ((0.235 * math.cos(a), math.sin(a) * (0.158 + 0.034 * math.cos(a) - 0.052 * math.exp(-((0.235 * math.cos(a) + 0.035) / 0.07) ** 2))) for a in (i * 2 * math.pi / N for i in range(N)))]
    v = rim(-0.045) + rim(0.045); obj("zij", v, [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)] + [tuple(range(N - 1, -1, -1))], side, smooth=50)
    obj("blad", rim(0.046, 1.02), [tuple(range(N))], top); obj("blad2", rim(0.045, 1.02) , [tuple(range(N - 1, -1, -1))], side)
    obj("gat", [(-0.035 + 0.045 * math.cos(a), 0.048, 0.045 * math.sin(a)) for a in (i * 2 * math.pi / 16 for i in range(16))], [tuple(range(16))], dark)
    box((-0.375, 0.040, 0), (0.42, 0.030, 0.052), side, 0.008); box((-0.33, 0.058, 0), (0.46, 0.008, 0.050), dark, 0); box((-0.635, 0.034, 0), (0.12, 0.024, 0.078), side, 0.008); box((0.115, 0.054, 0), (0.022, 0.014, 0.11), dark, 0)
    for k in range(8): box((-0.53 + k * 0.050 - k * k * 0.0012, 0.0635, 0), (0.004, 0.004, 0.050), steel, 0)
    for k in range(4): z = (k - 1.5) * 0.012; tube([(-0.60, 0.066, z), (0.115, 0.066, z)], [0.0012] * 2, steel, 3, round_ends=False)
    for q in (-1, 1): [tube([(-0.60 - k * 0.032, 0.034, q * 0.038), (-0.60 - k * 0.032, 0.034, q * 0.062)], [0.007] * 2, steel, 5) for k in range(3)]
    box((0.14, 0.048, -0.085), (0.075, 0.003, 0.050), stick, 0, ("Y", 0.3))

def ton():
    """Your own little raft on blue drums, with a garden chair at the helm."""
    w1 = mat("verf", (0.66, 0.50, 0.32)); w2 = mat("wood2", (0.44, 0.31, 0.19)); drum = mat("drum", (0.10, 0.30, 0.62)); lid = mat("lid", (0.07, 0.20, 0.44)); w = mat("white", (0.92, 0.90, 0.84)); steel = mat("steel", (0.70, 0.72, 0.73)); rope = mat("rope", (0.80, 0.70, 0.50)); green = mat("stoel", (0.20, 0.42, 0.30)); tyre = mat("tyre", (0.07, 0.07, 0.075))
    for x in (-0.82, 0.82):
        for y in (-1.5, -0.5, 0.5, 1.5): tube([(x, y - 0.46, 0.0), (x, y - 0.44, 0.0), (x, y + 0.44, 0.0), (x, y + 0.46, 0.0)], [0.24, 0.29, 0.29, 0.24], drum, 13, round_ends=False); [tube([(x, y + d, 0.0), (x, y + d + 0.04, 0.0)], [0.30] * 2, lid, 13, round_ends=False) for d in (-0.18, 0.14)]
    for k in range(13): box((0, -1.98 + k * 0.33, 0.335), (2.30, 0.312, 0.05), w1 if k % 3 else w2, 0.006)
    for x in (-0.85, 0, 0.85): box((x, 0, 0.285), (0.10, 4.1, 0.07), w2, 0)
    for sx in (-1, 1): tube([(sx * 1.10, 1.95, 0.36), (sx * 1.10, 1.95, 0.86)], [0.035] * 2, w2, 7); tube([(sx * 1.10, -0.2, 0.36), (sx * 1.10, -0.2, 0.86)], [0.035] * 2, w2, 7); tube([(sx * 1.10, 1.95, 0.80), (sx * 1.10, 0.9, 0.70), (sx * 1.10, -0.2, 0.80)], [0.018] * 3, rope, 5); loop((sx * 1.20, -1.2, 0.18), 0.22, 0.075, tyre, 15, "yz"); loop((sx * 1.20, 0.8, 0.18), 0.22, 0.075, tyre, 15, "yz")
    tube([(-1.10, 1.95, 0.80), (0, 1.97, 0.70), (1.10, 1.95, 0.80)], [0.018] * 3, rope, 5)
    box((0.44, -1.25, 0.60), (0.56, 0.52, 0.06), green, 0.02); [box((0.44 + d * 0.125, -1.52, 0.92), (0.10, 0.04, 0.62), green, 0.008, ("X", 0.16)) for d in (-2, -1, 0, 1, 2)]; box((0.44, -1.565, 1.19), (0.62, 0.05, 0.10), green, 0.015, ("X", 0.16)); [box((0.44 + s * 0.31, -1.27, 0.80), (0.07, 0.50, 0.035), green, 0.01) for s in (-1, 1)]; [box((0.44 + s * 0.31, -1.06, 0.69), (0.04, 0.04, 0.22), green, 0) for s in (-1, 1)]; [tube([(0.44 + a * 0.24, -1.25 + b * 0.22, 0.36), (0.44 + a * 0.24, -1.25 + b * 0.22, 0.60)], [0.02] * 2, steel, 6) for a in (-1, 1) for b in (-1, 1)]
    box((0, -2.10, 0.46), (0.60, 0.10, 0.42), w2, 0.01); outboard(-2.17, 0.62, 0.95, (0.90, 0.42, 0.10), (0.30, 0.32, 0.34), 0.66); krat(0.0, 0.0, 0.365); coil((-0.75, -1.5, 0.37), rope, 0.17); box((-0.62, 1.2, 0.50), (0.50, 0.36, 0.28), mat("cool", (0.80, 0.20, 0.16)), 0.03); box((-0.62, 1.2, 0.655), (0.52, 0.38, 0.05), w, 0.02)

def koffer():
    """A piece of your own raft that sails: the end of the summer. The sofa at the helm, half a roof of reed and the suitcase as a table."""
    w1 = mat("verf", (0.74, 0.55, 0.33)); w2 = mat("wood2", (0.44, 0.31, 0.19)); drum = mat("drum", (0.10, 0.34, 0.68)); lid = mat("lid", (0.07, 0.22, 0.48)); w = mat("white", (0.93, 0.91, 0.85)); dark = mat("dark", (0.11, 0.11, 0.12)); red = mat("red", (0.82, 0.17, 0.13)); yel = mat("yel", (0.96, 0.74, 0.14)); gold = mat("gold", (0.92, 0.66, 0.16)); rope = mat("rope", (0.80, 0.70, 0.50)); tyre = mat("tyre", (0.07, 0.07, 0.075)); reed = mat("riet", (0.70, 0.58, 0.34)); reed2 = mat("riet2", (0.56, 0.45, 0.26)); s1 = mat("sofa", (0.28, 0.46, 0.34)); s2 = mat("sofa2", (0.36, 0.55, 0.41)); steel = mat("steel", (0.70, 0.72, 0.73))
    for x in (-0.82, 0.82):
        for y in (-1.5, -0.5, 0.5, 1.5): tube([(x, y - 0.46, 0.0), (x, y - 0.44, 0.0), (x, y + 0.44, 0.0), (x, y + 0.46, 0.0)], [0.24, 0.29, 0.29, 0.24], drum, 13, round_ends=False); [tube([(x, y + d, 0.0), (x, y + d + 0.04, 0.0)], [0.30] * 2, lid, 13, round_ends=False) for d in (-0.18, 0.14)]
    for k in range(13): box((0.02 * math.sin(k * 5.1), -1.98 + k * 0.33, 0.335), (2.34 + 0.08 * math.sin(k * 2.7), 0.312, 0.05), w1 if k % 4 else w2, 0.006, ((0, 0, 1), 0.012 * math.sin(k * 3.3)))
    for x in (-0.85, 0, 0.85): box((x, 0, 0.285), (0.10, 4.1, 0.07), w2, 0)
    for sx in (-1, 1): [loop((sx * 1.23, y, 0.18), 0.22, 0.075, tyre, 15, "yz") for y in (-1.3, 0.1, 1.5)]
    # Half a roof, over the front: from the sofa you still see where you are going.
    for sx in (-1, 1): [tube([(sx * 1.06, y, 0.34), (sx * 1.06, y, 1.66)], [0.045, 0.036], w2, 7) for y in (0.02, 1.62)]; box((sx * 1.06, 0.82, 1.66), (0.07, 1.86, 0.07), w2, 0)
    n = 8; H = 2.08; r_ = random.Random(4)
    for s in (-1, 1):
        v = []
        for j, (x, z) in enumerate(((0.0, H), (0.62, 1.86), (1.28, 1.58))): v += [(s * (x + (0.05 * r_.random() if j == 2 else 0)), -0.22 + 2.08 * i / (n - 1), z + (0.02 * r_.random() if j else 0)) for i in range(n)]
        for (x, z) in ((1.24, 1.49), (0.58, 1.76), (0.0, H - 0.12)): v += [(s * x, -0.20 + 2.04 * i / (n - 1), z) for i in range(n)]
        f = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(5) for i in range(n - 1)]
        f += [(0, n, 4 * n, 5 * n), (n, 2 * n, 3 * n, 4 * n), (n - 1, 6 * n - 1, 5 * n - 1, 2 * n - 1), (2 * n - 1, 5 * n - 1, 4 * n - 1, 3 * n - 1)]
        obj("riet", v, f if s < 0 else [q[::-1] for q in f], None, mats=[reed, reed2], idx=[1 if q % 4 == 2 or q >= 14 else 0 for q in range(len(f))], smooth=25)
    tube([(0, -0.26, H + 0.02), (0, 1.90, H + 0.02)], [0.075] * 2, reed2, 8); [loop((0, y, H + 0.02), 0.082, 0.014, rope, 11, "xz", seg=4) for y in (0.1, 0.82, 1.54)]
    # Lamps along the eaves.
    for sx in (-1, 1):
        q = [(sx * 1.30, -0.20 + 2.04 * i / 12, 1.50 - 0.07 * abs(math.sin(i * math.pi / 4))) for i in range(13)]; tube(q, [0.008] * 13, dark, 4); [ball((x, y, z - 0.045), 0.042, (yel, red, mat("lampb", (0.30, 0.62, 0.90)), mat("lampg", (0.40, 0.78, 0.40)))[i % 4], 7, 5) for i, (x, y, z) in enumerate(q) if i % 2]
    # The sofa of Truus, cut down to fit.
    box((0.30, -1.30, 0.50), (1.42, 0.60, 0.28), s1, 0.05); box((0.30, -1.62, 0.80), (1.42, 0.18, 0.56), s1, 0.07); [box((0.30 + sx * 0.72, -1.32, 0.66), (0.17, 0.66, 0.44), s1, 0.07) for sx in (-1, 1)]; [box((0.30 + k * 0.31, -1.24, 0.655), (0.58, 0.50, 0.10), s2, 0.04) for k in (-1, 1)]; box((0.0, -1.44, 0.84), (0.30, 0.11, 0.28), yel, 0.04, ((1, 0, 0), 0.35))
    # The suitcase as a table.
    box((0, 0.95, 0.52), (0.78, 0.50, 0.30), red, 0.045); [box((sx * 0.26, 0.95, 0.522), (0.06, 0.515, 0.314), dark, 0.015) for sx in (-1, 1)]; tube([(-0.09, 0.665, 0.54), (0.09, 0.665, 0.54)], [0.02] * 2, dark, 6); tube([(0.20, 1.0, 0.68), (0.20, 1.0, 0.74)], [0.045, 0.05], w, 8, round_ends=False)
    # The flag, the bell and the cup.
    tube([(-1.08, -1.92, 0.34), (-1.08, -1.92, 2.10)], [0.03, 0.024], w2, 7); v = [(-1.05 + 0.80 * i / 6, -1.92 + 0.05 * math.sin(i * 1.4), 2.04 - 0.015 * i - z) for z in (0, 0.50) for i in range(7)]; f = [(i, i + 1, i + 8, i + 7) for i in range(6)]; obj("tray", v, f + [q[::-1] for q in f], yel, smooth=60); [box((-0.66, -1.92 + s * 0.06, 1.75), (0.31, 0.012, 0.18), red, 0) for s in (-1, 1)]; [box((-0.66, -1.92 + s * 0.06, 1.86), (0.11, 0.014, 0.035), dark, 0) for s in (-1, 1)]
    tube([(0.98, 1.98, 0.34), (0.98, 1.98, 1.10)], [0.04] * 2, w2, 7); box((0.84, 1.98, 1.08), (0.34, 0.06, 0.06), w2, 0.01); tube([(0.74, 1.98, 1.05), (0.74, 1.98, 1.01), (0.74, 1.98, 0.93), (0.74, 1.98, 0.86)], [0.03, 0.075, 0.09, 0.125], gold, 12, round_ends=False); ball((0.74, 1.98, 0.85), 0.03, dark, 6, 4)
    tube([(0, 0.82, H + 0.09), (0, 0.82, H + 0.15), (0, 0.82, H + 0.27), (0, 0.82, H + 0.42)], [0.06, 0.035, 0.13, 0.095], gold, 12, round_ends=False)
    box((0, -2.10, 0.46), (0.60, 0.10, 0.42), w2, 0.01); outboard(-2.17, 0.62, 0.95, (0.96, 0.74, 0.14), (0.16, 0.40, 0.34), 0.66); krat(-0.72, -0.75, 0.365); coil((-0.80, 1.60, 0.37), rope, 0.17)

def onderdelen():
    """Everything you can bolt onto a boat, each a group of its own around the place where it is fixed."""
    dark = mat("dark", (0.10, 0.11, 0.13)); steel = mat("steel", (0.74, 0.76, 0.78)); w = mat("white", (0.93, 0.92, 0.88)); red = mat("red", (0.80, 0.16, 0.11)); yel = mat("yel", (0.96, 0.74, 0.14)); teak = mat("teak", (0.58, 0.38, 0.21)); teal = mat("teal", (0.12, 0.50, 0.48)); warm = mat("lamp", (1.0, 0.88, 0.55)); bone = mat("bone", (0.90, 0.86, 0.74)); tyre = mat("tyre", (0.07, 0.07, 0.075)); rope = mat("rope", (0.80, 0.70, 0.50)); reed = mat("riet", (0.70, 0.58, 0.34)); reed2 = mat("riet2", (0.56, 0.45, 0.26)); crate = mat("crate", (0.86, 0.60, 0.12)); gl = mat("glassg", (0.12, 0.34, 0.16)); green = mat("green", (0.20, 0.44, 0.22)); blue = mat("blauw", (0.12, 0.24, 0.55)); O = (0, 0, 0)
    def pijpen():   # tuned: chrome pipes along the engine and flames
        for sx in (-1, 1): [tube([(sx * 0.12, -0.10 - 0.09 * k, 0.42), (sx * 0.24, -0.14 - 0.09 * k, 0.50), (sx * 0.27, -0.34 - 0.09 * k, 0.66)], [0.028, 0.030, 0.038], steel, 7) for k in range(3)]; obj("vlam", [(sx * 0.165, 0.02, 0.26), (sx * 0.165, -0.42, 0.24), (sx * 0.165, -0.20, 0.33), (sx * 0.165, -0.44, 0.38), (sx * 0.165, 0.02, 0.40)], [(0, 1, 2), (0, 2, 4), (2, 3, 4)], yel)
        box((0, -0.20, 0.53), (0.20, 0.30, 0.10), red, 0.03)
    def straal():   # jet engine from a scrapyard
        tube([(0, 0.45, 0.42), (0, 0.38, 0.42), (0, 0.0, 0.42), (0, -0.55, 0.42), (0, -0.85, 0.42)], [0.20, 0.27, 0.29, 0.25, 0.17], steel, 16, round_ends=False); tube([(0, -0.80, 0.42), (0, -0.88, 0.42)], [0.13, 0.11], mat("gloed", (1.0, 0.42, 0.06)), 12); tube([(0, 0.44, 0.42), (0, 0.56, 0.42)], [0.10, 0.02], dark, 10); tube([(0, 0.455, 0.42), (0, 0.45, 0.42)], [0.23] * 2, dark, 16)
        for y in (0.15, -0.35): tube([(0, y, 0.42), (0, y - 0.05, 0.42)], [0.30] * 2, red, 16, round_ends=False)
        for sx in (-1, 1): tube([(sx * 0.20, 0.1, -0.02), (sx * 0.17, 0.1, 0.24)], [0.03] * 2, dark, 6); tube([(sx * 0.20, -0.3, -0.02), (sx * 0.16, -0.3, 0.24)], [0.03] * 2, dark, 6)
    def stil():     # electric: a white box and a sunflower on the lid
        box((0, -0.10, 0.50), (0.34, 0.40, 0.14), w, 0.05); box((0, -0.10, 0.575), (0.30, 0.34, 0.02), mat("zon", (0.10, 0.16, 0.34)), 0); tube([(0, -0.10, 0.58), (0.02, -0.12, 0.82)], [0.012] * 2, green, 5); tube([(0.02, -0.12, 0.84), (0.02, -0.09, 0.84)], [0.05] * 2, teak, 9)
        for k in range(9): a = k * 0.698; ball((0.02 + 0.09 * math.cos(a), -0.105, 0.84 + 0.09 * math.sin(a)), (0.045, 0.012, 0.045), yel, 7, 4)
    def hoorns():
        box((0, 0.0, 0.08), (0.24, 0.14, 0.16), teak, 0.03)
        for sx in (-1, 1): tube([(sx * 0.10, 0, 0.10), (sx * 0.34, 0.04, 0.12), (sx * 0.52, 0.10, 0.28), (sx * 0.50, 0.16, 0.50)], [0.075, 0.062, 0.042, 0.012], bone, 9)
    def lamp():
        tube([(0, 0, 0), (0, 0, 0.26)], [0.035] * 2, steel, 7); tube([(0, -0.16, 0.36), (0, -0.05, 0.36), (0, 0.12, 0.36)], [0.10, 0.17, 0.18], dark, 14, round_ends=False); tube([(0, 0.115, 0.36), (0, 0.13, 0.36)], [0.165] * 2, warm, 14)
    def banden():
        for x, y, r in ((-0.36, -0.22, 0.7), (0, 0.06, 0), (0.36, -0.22, -0.7)): P = [(x + 0.24 * math.cos(a) * math.cos(r), y + 0.24 * math.cos(a) * -math.sin(r), -0.02 + 0.24 * math.sin(a)) for a in np.linspace(0, 6.283, 17)]; tube(P, [0.095] * 17, tyre, 8, round_ends=False); tube([(x, y, 0.20), (x * 0.7, y - 0.2, 0.16)], [0.014] * 2, rope, 4)
    def draak():
        tube([(0, -0.30, 0.0), (0, 0.02, 0.22), (0, 0.10, 0.58), (0, 0.0, 0.88), (0, 0.10, 1.08)], [0.17, 0.15, 0.12, 0.10, 0.12], green, 11); tube([(0, 0.06, 1.12), (0, 0.30, 1.10), (0, 0.50, 1.02)], [0.15, 0.115, 0.07], green, 10, (1, 0.8)); tube([(0, 0.18, 0.98), (0, 0.42, 0.90)], [0.08, 0.05], red, 8, (1, 0.5))
        for sx in (-1, 1): ball((sx * 0.10, 0.20, 1.21), 0.042, yel, 8, 6); tube([(sx * 0.07, 0.0, 1.20), (sx * 0.13, -0.16, 1.40)], [0.035, 0.008], bone, 6)
        for k in range(5): t = k / 4; box((0, -0.16 + 0.05 * math.sin(k * 1.3), 0.30 + 0.20 * k), (0.03, 0.14, 0.12), red, 0.01, ("X", 0.7))
    def maai():     # reed cutter: a bar with teeth low over the bow
        for sx in (-1, 1): tube([(sx * 0.12, -0.25, 0.02), (sx * 0.55, 0.28, -0.12)], [0.035] * 2, red, 6)
        tube([(-0.95, 0.28, -0.14), (0.95, 0.28, -0.14)], [0.05] * 2, red, 8)
        for k in range(13): x = -0.90 + 0.15 * k; obj("tand", [(x - 0.055, 0.30, -0.13), (x + 0.055, 0.30, -0.13), (x, 0.52, -0.13), (x, 0.32, -0.09)], [(0, 1, 3), (1, 2, 3), (2, 0, 3), (0, 2, 1)], steel)
    def vlag():
        tube([(0, 0, 0), (0, -0.16, 2.5)], [0.035, 0.02], teak, 7); c = 9
        for z, m in enumerate((blue, w, red)): v = [(0.10 * math.sin(k * 0.8), -0.15 - k * 0.17, 1.45 + 0.32 * (z + j) - 0.02 * k) for j in (0, 1) for k in range(c)]; f = [(k, k + 1, c + k + 1, c + k) for k in range(c - 1)]; obj("baan", v, f, m, smooth=80); obj("baan", [(a + 0.004, b, d) for a, b, d in v], [t[::-1] for t in f], m, smooth=80)
    def toren():    # wake tower with two boards on it
        for sx in (-1, 1): tube([(sx * 0.70, 0.25, 0), (sx * 0.62, 0.05, 1.25), (sx * 0.42, -0.10, 1.62)], [0.035] * 3, steel, 8); tube([(sx * 0.70, -0.35, 0), (sx * 0.62, 0.05, 1.25)], [0.028] * 2, steel, 7)
        tube([(-0.42, -0.10, 1.62), (0.42, -0.10, 1.62)], [0.035] * 2, steel, 8); tube([(0, -0.10, 1.62), (0, -0.16, 1.74)], [0.04, 0.05], dark, 8)
        for sx, c in ((-1, yel), (1, teal)): box((sx * 0.76, 0.0, 0.98), (0.05, 1.35, 0.32), c, 0.02); box((sx * 0.79, 0.0, 0.98), (0.02, 0.45, 0.20), dark, 0.01)
    def vleugel():
        for sx in (-1, 1): box((sx * 0.52, 0, 0.28), (0.05, 0.30, 0.56), dark, 0.01); box((sx * 0.86, -0.06, 0.62), (0.04, 0.46, 0.26), red, 0.01)
        box((0, -0.04, 0.60), (1.74, 0.38, 0.05), red, 0.015, ("X", 0.16)); box((0, -0.24, 0.655), (1.74, 0.05, 0.03), w, 0.005)
    def ballast():  # a cube of water in a cage: your wake grows
        box((0, 0.05, 0.36), (0.86, 0.64, 0.62), mat("water", (0.40, 0.66, 0.72)), 0.06); tube([(0, 0.05, 0.67), (0, 0.05, 0.73)], [0.12] * 2, blue, 12)
        for x in (-0.44, -0.15, 0.15, 0.44): tube([(x, 0.38, 0.04), (x, 0.38, 0.68), (x, -0.28, 0.68), (x, -0.28, 0.04)], [0.013] * 4, steel, 4)
        for z in (0.2, 0.45): tube([(-0.445, 0.385, z), (0.445, 0.385, z), (0.445, -0.285, z), (-0.445, -0.285, z), (-0.445, 0.385, z)], [0.013] * 5, steel, 4)
    def parasol():
        tube([(0, 0, 0), (0, 0, 2.28)], [0.026] * 2, w, 7); n = 16; v = [(0, 0, 2.36)] + [(1.05 * math.cos(a), 1.05 * math.sin(a), 1.98) for a in np.linspace(0, 2 * math.pi, n, False)]; F = [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)]
        for d, g in ((0, 1), (-0.015, -1)): obj("doek", [(a, b, c + d) for a, b, c in v], [t[::g] for t in F], None, mats=[red, w], idx=[(k // 2) % 2 for k in range(n)], smooth=20)
    def rieten():
        for x in (-0.58, 0.58):
            for y in (-0.75, 0.75): tube([(x, y, 0.0), (x, y, 1.80)], [0.036] * 2, teak, 7)
        E_ = [(-0.92, -1.12, 1.70), (0.92, -1.12, 1.70), (0.92, 1.12, 1.70), (-0.92, 1.12, 1.70)]; T = [(0, -0.62, 2.30), (0, 0.62, 2.30)]
        obj("kap", E_ + T, [(0, 1, 4), (1, 2, 5, 4), (2, 3, 5), (3, 0, 4, 5)], reed); obj("rand", E_ + [(a * 0.86, b * 0.88, 1.66) for a, b, c in E_], [(1, 0, 4, 5), (2, 1, 5, 6), (3, 2, 6, 7), (0, 3, 7, 4), (4, 7, 6, 5)], reed2); tube([(0, -0.66, 2.30), (0, 0.66, 2.30)], [0.085] * 2, reed2, 8)
    def lichtjes():
        P = [(-0.60, -0.9), (-0.60, 0.9), (0.60, 0.9), (0.60, -0.9)]; [tube([(x, y, 0), (x, y, 1.95)], [0.022] * 2, teak, 6) for x, y in P]; cs = [warm, red, yel, teal, w]
        for i, (a, b) in enumerate(zip(P, P[1:] + P[:1])):
            q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 1.93 - 0.9 * t * (1 - t)) for t in np.linspace(0, 1, 8)]; tube(q, [0.008] * 8, dark, 4); [ball((x, y, z - 0.05), 0.045, cs[(i + k) % 5], 7, 5) for k, (x, y, z) in enumerate(q[1:-1])]
    def bar():
        box((0, 0, 0.44), (0.86, 0.34, 0.80), teak, 0.02); box((0, 0, 0.86), (1.02, 0.46, 0.05), mat("blad", (0.40, 0.25, 0.14)), 0.015); [bottle(-0.35 + 0.2 * k, 0.05 * (k % 2), 0.885, gl, w) for k in range(4)]; tube([(0.36, 0.0, 0.88), (0.36, 0.0, 1.12), (0.36, -0.08, 1.16)], [0.03, 0.03, 0.02], steel, 8)
        for x in (-0.28, 0.28): tube([(x, -0.52, 0.02), (x, -0.52, 0.50)], [0.03] * 2, steel, 7); tube([(x, -0.52, 0.50), (x, -0.52, 0.58)], [0.15] * 2, red, 12)
    def bbq():
        ball((0, 0, 0.60), (0.28, 0.28, 0.19), dark, 14, 8); tube([(0, 0, 0.61), (0, 0, 0.64)], [0.285] * 2, steel, 14, round_ends=False); ball((0, -0.17, 0.80), (0.28, 0.10, 0.24), dark, 12, 7); [tube([(0.10 * math.cos(a), 0.10 * math.sin(a), 0.5), (0.27 * math.cos(a), 0.27 * math.sin(a), 0.02)], [0.018] * 2, steel, 5) for a in (0.4, 2.5, 4.6)]
        for k in range(4): tube([(-0.16 + 0.10 * k, -0.02, 0.665), (-0.15 + 0.10 * k, 0.17, 0.665)], [0.026] * 2, mat("worst", (0.60, 0.26, 0.14)), 6)
    def box_():
        for x, z, k in ((-0.24, 0.36, 1.0), (0.24, 0.36, 1.0), (0, 0.98, 0.9)): box((x, 0, z), (0.44 * k, 0.40 * k, 0.68 * k), dark, 0.02); [tube([(x, 0.20 * k, z + d * k), (x, 0.215 * k, z + d * k)], [r * k] * 2, c, 13, round_ends=False) for d, r, c in ((-0.12, 0.16, steel), (-0.12, 0.08, yel), (0.19, 0.08, steel))]
    def bad():
        n = 14
        for k in range(n): a = k * 2 * math.pi / n; box((0.52 * math.cos(a), 0.52 * math.sin(a), 0.32), (0.055, 0.235, 0.62), teak, 0.008, ("Z", a))
        for z in (0.14, 0.50): loop((0, 0, z), 0.555, 0.016, steel, 21, "xy", seg=5)
        tube([(0, 0, 0.50), (0, 0, 0.53)], [0.49] * 2, mat("badwater", (0.42, 0.74, 0.76)), 18, round_ends=False); [ball((0.3 * math.cos(k * 2.1), 0.3 * math.sin(k * 2.1), 0.54), (0.10, 0.10, 0.035), w, 8, 4) for k in range(6)]; ball((0.12, 0.05, 0.60), (0.08, 0.10, 0.06), yel, 9, 6); ball((0.12, 0.12, 0.68), 0.045, yel, 8, 6); tube([(-0.44, 0.44, 0.05), (-0.44, 0.44, 1.05)], [0.055] * 2, dark, 9)
    def kabouter():
        ball((-0.10, 0, 0.34), (0.15, 0.13, 0.20), blue, 11, 8); ball((-0.10, 0.02, 0.60), 0.105, mat("huid", (0.88, 0.62, 0.48)), 10, 7); tube([(-0.10, 0, 0.66), (-0.10, -0.02, 0.80), (-0.10, -0.06, 0.98)], [0.125, 0.085, 0.012], red, 11); ball((-0.10, 0.06, 0.52), (0.09, 0.07, 0.12), w, 9, 6); [box((-0.10 + sx * 0.07, 0.03, 0.10), (0.09, 0.17, 0.14), dark, 0.03) for sx in (-1, 1)]
        tube([(0.26, -0.02, 0.02), (0.26, -0.02, 0.24)], [0.13, 0.17], mat("pot", (0.70, 0.36, 0.22)), 12, round_ends=False); random.seed(7); [ball((0.26 + random.uniform(-0.2, 0.2), -0.02 + random.uniform(-0.2, 0.2), 0.42 + random.uniform(-0.08, 0.14)), 0.105, [mat("hort", (0.42, 0.50, 0.86)), mat("hort2", (0.78, 0.46, 0.74)), green][k % 3], 8, 6) for k in range(11)]
    for n, fn in {"opgevoerd": pijpen, "straal": straal, "stil": stil, "hoorns": hoorns, "lamp": lamp, "banden": banden, "draak": draak, "maai": maai, "vlag": vlag, "toren": toren, "vleugel": vleugel, "ballast": ballast, "parasol": parasol, "rieten": rieten, "lichtjes": lichtjes, "bar": bar, "bbq": bbq, "box": box_, "bad": bad, "kabouter": kabouter}.items(): group("deel_" + n, O, fn)
    if "--rij" in sys.argv:
        for i, n in enumerate(sorted({o["group"] for o in PARTS})):
            for o in PARTS:
                if o["group"] == n:
                    for v in o.data.vertices: v.co += Vector((-3.6 + 1.8 * (i % 5), 3.0 - 2.2 * (i // 5), 0))

def _schans(): return lambda y: 1.8 * (y + 3) / 6 - 0.02          # height of what you sail up, from y -3 to 3, three metres wide
SLOPE = math.atan2(1.8, 6.0)
def schans_hooi():
    """A hay wagon that missed the bridge. Its floor is the way up, the bales hold the high end above water."""
    H = _schans(); wood = [mat("wd%d" % k, c) for k, c in enumerate(((0.62, 0.47, 0.28), (0.54, 0.40, 0.23), (0.68, 0.53, 0.33)))]; beam = mat("balk", (0.33, 0.23, 0.14)); green = mat("wagen", (0.10, 0.34, 0.20), 0.6); hay = mat("hooi", (0.80, 0.64, 0.28), 1.0); hay2 = mat("hooi2", (0.70, 0.53, 0.20), 1.0); twine = mat("touw", (0.86, 0.34, 0.14)); tyre = mat("band", (0.07, 0.07, 0.08), 0.9); rim = mat("velg", (0.86, 0.68, 0.16), 0.5); steel = mat("staal", (0.40, 0.41, 0.42), 0.5)
    L = math.hypot(6, 1.8)
    for k in range(9): x = -1.36 + k * 0.34; box((x, 0.03 * math.sin(k * 4), H(0) - 0.03), (0.315, L - 0.10 * abs(math.sin(k * 3.1)), 0.06), wood[(k * 5) % 3], 0.01, ("X", SLOPE))
    for x in (-1.1, 0, 1.1): box((x, 0, H(0) - 0.15), (0.11, L * 0.98, 0.16), beam, 0.01, ("X", SLOPE))
    for y in (-2.1, -0.4, 1.4, 2.8): box((0, y, H(y) - 0.27), (3.0, 0.12, 0.10), beam, 0.01)
    for s in (-1, 1):
        box((s * 1.58, 0.2, H(0.2) + 0.10), (0.05, L * 0.88, 0.17), green, 0.01, ("X", SLOPE)); box((s * 1.58, 0.2, H(0.2) - 0.09), (0.06, L * 0.93, 0.08), green, 0.01, ("X", SLOPE))
        for y in (-2.2, -0.4, 1.4, 2.8): box((s * 1.62, y, H(y) + 0.03), (0.06, 0.09, 0.46), beam, 0.008)
        # Wheels: one pair still on, half under water.
        for r, m, w in ((0.46, tyre, 0.22), (0.27, rim, 0.25), (0.09, steel, 0.30)): tube([(s * (1.80 - w / 2), -1.35, 0.16), (s * (1.80 + w / 2), -1.35, 0.16)], [r] * 2, m, 18, round_ends=False)
    tube([(-1.8, -1.35, 0.16), (1.8, -1.35, 0.16)], [0.05] * 2, steel, 7)
    def bale(x, y, z, r=0.0, tip=0.0):
        box((x, y, z), (1.12, 0.66, 0.52), hay if (x + y) % 0.7 < 0.4 else hay2, 0.07, ("Z", r))
        for q in (-0.27, 0.27): c = Vector((math.cos(r) * q, math.sin(r) * q, 0)) + Vector((x, y, z)); box(tuple(c), (0.035, 0.675, 0.535), twine, 0.07, ("Z", r))
        for k in range(9): a = k * 2.399; tube([(x + 0.5 * math.cos(a), y + 0.28 * math.sin(a), z + 0.24), (x + 0.66 * math.cos(a), y + 0.42 * math.sin(a), z + 0.30 - 0.1 * math.sin(k))], [0.012, 0.006], hay, 3, round_ends=False)
    for x, y, z, r in ((-0.95, 2.45, 0.08, 0.05), (0.25, 2.50, 0.08, -0.04), (1.20, 2.10, 0.06, 1.4), (-0.75, 2.52, 0.60, -0.03), (0.55, 2.50, 0.60, 0.06), (-1.0, 1.55, 0.05, 0.1), (0.15, 1.50, 0.05, 0.0), (-0.3, 2.62, 1.12, 0.02), (0.9, 2.64, 1.10, 0.05), (2.35, 1.1, 0.02, 0.8), (-2.2, 2.7, 0.0, -0.5)): bale(x, y, z if z < 1 else 1.10, r)
    tube([(0, -3.0, 0.02), (0.12, -3.9, -0.12)], [0.05, 0.04], steel, 7)
def schans_bord():
    """A billboard of Rinus, blown over: FRIET, with a bag of them. The two legs still hold up one end."""
    H = _schans(); red = mat("rood", (0.80, 0.13, 0.09), 0.5); w = mat("wit", (0.95, 0.93, 0.87), 0.5); yel = mat("geel", (0.98, 0.74, 0.16), 0.5); yel2 = mat("geel2", (0.90, 0.60, 0.10), 0.5); beam = mat("balk", (0.38, 0.28, 0.18)); dark = mat("donker", (0.22, 0.16, 0.11)); steel = mat("staal", (0.60, 0.61, 0.62), 0.4); blue = mat("ton", (0.10, 0.34, 0.68)); lamp = mat("lamp", (0.12, 0.12, 0.13), 0.4)
    teal = mat("zakblauw", (0.06, 0.42, 0.62), 0.5)
    L = math.hypot(6, 1.8); D = Matrix.Rotation(SLOPE, 3, "X")
    on = lambda x, y, z=0.0: tuple(Vector((0, 0, H(0))) + D @ Vector((x, y, z)))
    def plate(x, y, z, a, b, c, m, r=0.0, bev=0.006):
        R = D @ Matrix.Rotation(r, 3, "Z"); q = [tuple(Vector(on(x, y, z)) + R @ Vector((sx * a / 2, sy * b / 2, sz * c / 2))) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        obj("plaat", q, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, 1.0, bev)
    # Seven boards, painted once and then left out in the rain; between them you look at the dark frame.
    bruin = mat("kaal", (0.58, 0.30, 0.20), 0.95); reds = [red, mat("rood2", (0.72, 0.11, 0.08), 0.55), mat("rood3", (0.86, 0.18, 0.11), 0.5)]; diep = mat("dieprood", (0.40, 0.05, 0.05), 0.6)
    plate(0, 0, -0.11, 3.12, L + 0.10, 0.06, dark)
    for k in range(7): plate(-1.272 + k * 0.424, 0.03 * math.sin(k * 5), -0.050 + 0.006 * math.sin(k * 3.7), 0.402, L - 0.05 * abs(math.sin(k * 2.3)), 0.075, reds[(k * 2) % 3], 0, 0.012)
    # Where many a hull has been before you, the paint is gone.
    def vel(pts, z, m, h=0.014):
        n = len(pts); obj("vel", [on(x, y, z) for x, y in pts] + [on(x, y, z - h) for x, y in pts], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)], m)
    for k in range(16):
        x = -1.272 + ((k * 3) % 7) * 0.424 + 0.09 * math.sin(k * 7); y = -3.05 + 0.10 * (k % 5) + 0.12 * abs(math.sin(k * 4)); l_ = 0.35 + 0.75 * abs(math.sin(k * 1.9)); b_ = 0.030 + 0.045 * abs(math.sin(k * 2.7))
        vel([(x - b_, y), (x + b_ * 0.9, y + 0.03), (x + b_, y + 0.40 * l_), (x + 0.35 * b_, y + 0.55 * l_), (x + 0.45 * b_, y + l_), (x - 0.15 * b_, y + 0.72 * l_), (x - 0.7 * b_, y + 0.80 * l_), (x - 0.8 * b_, y + 0.35 * l_)], -0.003 + 0.0008 * (k % 3), bruin, 0.006)
    # A yellow frame, with bulbs all the way round. Not all of them still work.
    uit = mat("lampuit", (0.50, 0.48, 0.42), 0.4); bol = mat("lampaan", (1.0, 0.97, 0.80), 0.3)
    for s in (-1, 1): plate(s * 1.50, 0, -0.03, 0.14, L + 0.10, 0.13, yel, 0, 0.02)
    plate(0, L / 2 - 0.02, -0.03, 3.14, 0.14, 0.13, yel, 0, 0.02)
    for k in range(15):
        for s in (-1, 1): ball(on(s * 1.50, -2.75 + k * 0.40, 0.045), 0.048, uit if (k * 5 + s) % 7 == 0 else bol, 6, 4)
    for k in range(7): ball(on(-1.2 + k * 0.40, L / 2 - 0.02, 0.045), 0.048, uit if k == 4 else bol, 6, 4)
    # Letters across the board, to be read while you come up to it.
    GL = {"F": ["111", "100", "110", "100", "100"], "R": ["110", "101", "110", "101", "101"], "I": ["010", "010", "010", "010", "010"], "E": ["111", "100", "110", "100", "111"], "T": ["111", "010", "010", "010", "010"]}
    u = 0.145; x0 = -1.27
    for i, c in enumerate("FRIET"):
        for r, row in enumerate(GL[c]):
            k = 0
            while k < 3:
                if row[k] == "1":
                    e = k
                    while e < 3 and row[e] == "1": e += 1
                    plate(x0 + i * 0.52 + u * (k + e) / 2 + 0.030, -1.18 - r * 0.235, -0.006, u * (e - k), 0.24, 0.016, diep, 0, 0); plate(x0 + i * 0.52 + u * (k + e) / 2, -1.15 - r * 0.235, 0.002, u * (e - k), 0.24, 0.018, w, 0, 0); k = e
                else: k += 1
    # The bag above it.
    for k in range(13):
        q, r_ = (k - 6) / 6, 0.05 * math.sin(k * 2.6); hoog = 2.05 - 0.55 * q * q + 0.22 * math.sin(k * 2.4)
        plate(0.56 * q + 0.20 * q * (hoog - 1.0) * 0.5, 1.0 + (hoog - 1.0) * 0.5, 0.004 + 0.005 * (k % 3), 0.115, hoog - 0.6, 0.026, (yel, yel2, mat("geel3", (1.0, 0.84, 0.34), 0.5))[k % 3], -0.24 * q + r_, 0.006)
    # Rinus put a double helping of mayonnaise on it, with a very big brush.
    for x, y, r_ in ((-0.22, 1.50, 0.20), (0.10, 1.62, 0.24), (0.30, 1.42, 0.17)): vel([(x + r_ * math.cos(a), y + 0.8 * r_ * math.sin(a)) for a in np.linspace(0, math.tau, 12, False)], 0.024, w)
    vel([(-0.52, -0.62), (0.52, -0.62), (0.74, 1.12), (0.37, 1.24), (0, 1.12), (-0.37, 1.24), (-0.74, 1.12)], 0.030, w)
    for x in (-0.40, 0.0, 0.40): vel([(x * 0.92 - 0.075, -0.60), (x * 0.92 + 0.075, -0.60), (x * 1.32 + 0.105, 1.13), (x * 1.32 - 0.105, 1.13)], 0.036, teal)
    for s in (-1, 1):
        tube([on(s * 1.05, -2.6, -0.18), on(s * 1.05, L / 2 + 0.9, -0.18)], [0.085, 0.08], beam, 8); tube([on(s * 1.05, 1.9, -0.2), (s * 1.12, 2.5, -0.6)], [0.07, 0.07], beam, 7)
        tube([on(s * 1.05, 0.4, -0.2), (s * 1.12, 2.45, 0.1)], [0.05, 0.05], dark, 6)
        for y in (1.2, 2.3): tube([(s * 0.78 - 0.5, y, 0.05), (s * 0.78 + 0.5, y, 0.05)], [0.33] * 2, blue, 12, round_ends=False)
    for y in (-1.8, 0.2, 2.2): plate(0, y, -0.16, 2.9, 0.12, 0.08, dark)
    # Two lamps that used to shine on it.
    for s in (-1, 1): tube([on(s * 1.62, 1.6, -0.05), on(s * 2.0, 1.75, 0.10), on(s * 2.05, 1.6, 0.34)], [0.028] * 3, steel, 6); tube([on(s * 2.05, 1.6, 0.34), on(s * 1.93, 1.5, 0.30)], [0.07, 0.13], lamp, 10)
def schans_steiger():
    """A jetty of which the far piles went first. A gull keeps an eye on it."""
    H = _schans(); wood = [mat("st%d" % k, c, 0.95) for k, c in enumerate(((0.50, 0.42, 0.32), (0.43, 0.36, 0.27), (0.57, 0.49, 0.38), (0.36, 0.38, 0.27)))]; pile = mat("paal", (0.30, 0.23, 0.16)); moss = mat("mos", (0.28, 0.38, 0.14), 1.0); w = mat("wit", (0.94, 0.94, 0.92)); grey = mat("grijs", (0.55, 0.59, 0.63)); beak = mat("snavel", (0.95, 0.62, 0.10)); rope = mat("touw", (0.76, 0.64, 0.42)); tyre = mat("band", (0.07, 0.07, 0.08), 0.9); red = mat("rood", (0.80, 0.15, 0.10)); dark = mat("oog", (0.05, 0.05, 0.05))
    for x in (-1.15, 0, 1.15): box((x, 0, H(0) - 0.15), (0.13, 6.2, 0.18), pile, 0.01, ("X", SLOPE))
    n = 21
    for k in range(n):
        y = -2.9 + 5.8 * (k + 0.5) / n
        if k == 13: continue                  # one is missing
        j = math.sin(k * 5.7); box((0.07 * j, y, H(y) - 0.035), (3.06 + 0.16 * j, 0.245, 0.06), wood[3 if k < 3 else (k * 7) % 3], 0.012, ("X", SLOPE + 0.02 * math.sin(k * 2.9)))
    for s in (-1, 1):
        for i, (y, top) in enumerate(((-2.2, 1.15), (-0.2, 1.55), (1.9, 2.55))):
            z = top if s > 0 or i < 2 else 2.95; lean = 0.10 * math.sin(i * 2 + s)
            tube([(s * 1.70, y, -1.2), (s * 1.70 + lean * 0.4, y, 0.5), (s * 1.70 + lean, y + 0.05, z)], [0.135, 0.125, 0.12], pile, 9); tube([(s * 1.70, y, -0.1), (s * 1.70 + lean * 0.3, y, 0.34)], [0.142, 0.133], moss, 9, round_ends=False)
            tube([(s * 1.70 + lean, y + 0.05, z - 0.02), (s * 1.70 + lean, y + 0.05, z + 0.03)], [0.128, 0.10], w, 9)
        P = [(s * 1.70 + 0.10 * math.sin(i * 2 + s), y, z) for i, (y, z) in enumerate(((-2.2, 0.95), (-0.2, 1.35), (1.9, 2.35)))]
        for a, b in zip(P, P[1:]): tube([tuple(Vector(a).lerp(Vector(b), k / 5) + Vector((0, 0, -0.22 * math.sin(math.pi * k / 5)))) for k in range(6)], [0.022] * 6, rope, 5)
    for y in (-1.2, 0.9): loop((1.63, y, H(y) - 0.32), 0.24, 0.095, tyre, 14, "yz", seg=7)
    # The gull, on the highest post.
    X, Y, Z = -1.72, 1.95, 3.0
    for s in (-1, 1): tube([(X + s * 0.05, Y, Z), (X + s * 0.05, Y, Z + 0.17)], [0.010] * 2, beak, 4)
    tube([(X, Y - 0.30, Z + 0.22), (X, Y - 0.15, Z + 0.25), (X, Y + 0.05, Z + 0.27), (X, Y + 0.17, Z + 0.33)], [0.02, 0.085, 0.105, 0.06], w, 10); ball((X, Y + 0.20, Z + 0.43), (0.075, 0.085, 0.075), w, 10, 6); tube([(X, Y + 0.27, Z + 0.42), (X, Y + 0.37, Z + 0.39)], [0.022, 0.008], beak, 5)
    for s in (-1, 1): tube([(X + s * 0.09, Y + 0.10, Z + 0.30), (X + s * 0.105, Y - 0.12, Z + 0.28), (X + s * 0.05, Y - 0.40, Z + 0.24)], [0.035, 0.055, 0.012], grey, 7); ball((X + s * 0.055, Y + 0.245, Z + 0.45), (0.013, 0.013, 0.013), dark, 5, 3)
    loop((-0.35, -0.4, H(-0.4) + 0.04), 0.23, 0.045, rope, 14, "xy", seg=5); loop((-0.35, -0.4, H(-0.4) + 0.06), 0.14, 0.040, rope, 12, "xy", seg=5)
def schans_wake():
    """The real thing, left behind by the wakeboard club after a weekend that nobody talks about."""
    H = _schans(); w = mat("wit", (0.80, 0.79, 0.74), 0.5); o = mat("oranje", (0.86, 0.36, 0.10), 0.5); teal = mat("turkoois", (0.06, 0.40, 0.42), 0.5); dark = mat("zwart", (0.09, 0.10, 0.12), 0.5); grey = mat("grijs", (0.55, 0.58, 0.60), 0.5); yel = mat("geel", (0.86, 0.62, 0.12), 0.5)
    L = math.hypot(6, 1.8); D = Matrix.Rotation(SLOPE, 3, "X"); on = lambda x, y, z=0.0: tuple(Vector((0, 0, H(0))) + D @ Vector((x, y, z)))
    box((0, 0, H(0) - 0.05), (3.0, L, 0.10), w, 0.02, ("X", SLOPE))
    # Chevrons up, a chequered band on the edge.
    obj("dek", [on(a, b, 0.006) for a, b in ((-1.49, -L / 2), (1.49, -L / 2), (1.49, L / 2), (-1.49, L / 2))], [(0, 1, 2, 3)], mat("dek", tex=tex_wake(L), rough=0.6), uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for s in (-1, 1):
        x = s * 1.5; v = [(x, -2.9, 0.02), (x, 3.0, H(3.0) - 0.08), (x, 3.0, -0.35), (x, -2.9, -0.35)]; obj("wang", v, [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0)], teal)
        v = [(x + s * 0.006, 0.0, H(0) - 0.32), (x + s * 0.006, 3.0, H(3) - 0.32), (x + s * 0.006, 3.0, H(3) - 0.62), (x + s * 0.006, 0.0, H(0) - 0.62)]; obj("bies", v, [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0)], yel)
        tube([(s * 1.72, -2.9, 0.04), (s * 1.72, -2.6, 0.06), (s * 1.72, 2.9, 0.06), (s * 1.72, 3.15, 0.10)], [0.10, 0.24, 0.24, 0.12], o, 12)
        for y in (-1.6, 0.6, 2.4): tube([(s * 1.72, y, 0.06), (s * 1.72, y + 0.16, 0.06)], [0.255] * 2, dark, 12, round_ends=False)
        tube([(s * 1.62, 2.9, 1.5), (s * 1.62, 2.9, 3.6)], [0.028, 0.018], grey, 6)
        for q in range(4): z0 = 3.52 - 0.04 * q; a = 0.20 * q; b = a + 0.20; f = lambda t: (s * 1.62 + 0.05 * math.sin(t * 6), 2.9 - t * 1.15)
        rows = [[(s * 1.62 + 0.06 * math.sin(i * 1.4 + s), 2.88 - 0.17 * i, zz) for i in range(6)] for zz in (3.55, 3.30, 3.05)]; canvas("vlaggetje", rows, o if s < 0 else yel)
    box((0, 3.0, 0.70), (2.96, 0.06, 1.7), dark, 0.01)
    for x in (-1.0, 0, 1.0): tube([(x, 2.3, -0.1), (x, 2.96, 1.5)], [0.04] * 2, grey, 6)
def trailer():
    """The slipway: an old estate car, one of its wheels, the trailer, and the ramp with the yard in front of it."""
    paint = mat("lak", (0.72, 0.36, 0.05), 0.35); dark = mat("dark", (0.10, 0.11, 0.13)); glass = mat("glas", (0.16, 0.25, 0.30), 0.1); chrome = mat("chroom", (0.78, 0.79, 0.80), 0.25); tyre = mat("rubber", (0.07, 0.07, 0.08)); w = mat("wit", (0.94, 0.93, 0.88)); red = mat("rood", (0.80, 0.12, 0.09)); lamp = mat("lamp", (0.99, 0.93, 0.72)); amber = mat("knipper", (0.98, 0.55, 0.10)); wood = mat("hout", (0.50, 0.33, 0.19)); teal = mat("turkoois", (0.06, 0.48, 0.50)); steel = mat("steel", (0.62, 0.65, 0.67), 0.4)
    def prism(P, a, b, m, bev=0.02):   # a side view (y, z), as wide as a at the bottom and b at the top
        z0 = min(z for _, z in P); z1 = max(z for _, z in P); W = lambda z: a + (b - a) * (z - z0) / max(z1 - z0, 0.001); n = len(P)
        v = [(-W(z), y, z) for y, z in P] + [(W(z), y, z) for y, z in P]
        obj("prisma", v, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, 30, bev)
    def wagen():
        # Nose at +y. Axles at y 1.35 and -1.35.
        prism([(-2.28, 0.42), (-2.36, 0.62), (-2.34, 0.92), (0.78, 0.95), (2.22, 0.86), (2.32, 0.76), (2.32, 0.46), (2.24, 0.34), (-2.20, 0.34)], 0.84, 0.86, paint, 0.03)
        prism([(-2.28, 0.93), (-2.10, 1.40), (-1.98, 1.44), (0.10, 1.45), (0.24, 1.41), (0.86, 0.94)], 0.80, 0.64, paint, 0.03)
        # Windows a finger proud of the body, leaning with it.
        side = lambda z: 0.80 + (0.64 - 0.80) * (z - 0.93) / 0.52 + 0.008
        for s in (-1, 1):
            for a, b, c, d in ((-2.02, -1.98, -1.32, -1.32), (-1.22, -1.22, -0.44, -0.44), (-0.34, -0.34, 0.10, 0.56)):
                P = [(s * side(1.00), a, 1.00), (s * side(1.00), d, 1.00), (s * side(1.36), c, 1.36), (s * side(1.36), b, 1.36)]; obj("ruit", P, [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], glass)
            box((s * 0.865, -0.05, 0.63), (0.02, 4.45, 0.10), wood, 0.005); box((s * 0.862, 0, 0.52), (0.02, 4.5, 0.025), chrome, 0.004)
            for y in (-0.62, 0.42): box((s * 0.868, y, 0.80), (0.03, 0.16, 0.028), chrome, 0.006)
            box((s * 0.93, 0.62, 1.02), (0.16, 0.09, 0.12), dark, 0.02)
            for y in (1.35, -1.35):
                tube([(s * 0.60, y, 0.33), (s * 0.875, y, 0.33)], [0.40] * 2, dark, 18, round_ends=False)
            box((s * 0.66, 2.325, 0.68), (0.30, 0.03, 0.17), lamp, 0.02); box((s * 0.86, 2.30, 0.68), (0.06, 0.06, 0.17), amber, 0.01); box((s * 0.72, -2.365, 0.76), (0.20, 0.03, 0.26), red, 0.015); box((s * 0.72, -2.372, 0.84), (0.20, 0.03, 0.06), amber, 0.01)
        obj("voorruit", [(-0.70, 0.835, 0.985), (0.70, 0.835, 0.985), (0.585, 0.30, 1.375), (-0.585, 0.30, 1.375)], [(0, 1, 2, 3)], glass); obj("achterruit", [(-0.68, -2.27, 0.99), (0.68, -2.27, 0.99), (0.585, -2.135, 1.36), (-0.585, -2.135, 1.36)], [(3, 2, 1, 0)], glass)
        box((0, 2.33, 0.68), (0.92, 0.03, 0.17), dark, 0.01); [box((0, 2.345, 0.62 + 0.04 * k), (0.90, 0.02, 0.012), chrome, 0) for k in range(4)]; tube([(-0.40, 2.35, 0.60), (0.40, 2.35, 0.77)], [0.012] * 2, chrome, 5)
        for y in (2.38, -2.42): box((0, y, 0.44), (1.76, 0.14, 0.15), dark, 0.03); box((0, y + (0.07 if y > 0 else -0.07), 0.46), (1.70, 0.02, 0.03), chrome, 0.004)
        box((0, -2.385, 0.66), (0.52, 0.02, 0.12), mat("plaat", (0.98, 0.78, 0.12)), 0.004); box((0, 2.41, 0.55), (0.52, 0.02, 0.12), mat("plaat", (0.98, 0.78, 0.12)), 0.004)
        for k in range(6): box((-0.18 + 0.072 * k, -2.397, 0.66), (0.04, 0.01, 0.075), dark, 0); box((-0.18 + 0.072 * k, 2.422, 0.55), (0.04, 0.01, 0.075), dark, 0)
        tube([(0, -2.40, 0.34), (0, -2.62, 0.34), (0, -2.66, 0.44)], [0.035, 0.035, 0.03], steel, 7); ball((0, -2.66, 0.47), 0.045, chrome, 9, 6)
        # On the roof: what did not fit inside.
        for s in (-1, 1): tube([(s * 0.52, -1.85, 1.52), (s * 0.52, -0.05, 1.52)], [0.018] * 2, chrome, 6)
        for y in (-1.7, -0.95, -0.2): tube([(-0.54, y, 1.52), (0.54, y, 1.52)], [0.018] * 2, chrome, 6); [tube([(s * 0.52, y, 1.43), (s * 0.52, y, 1.52)], [0.018] * 2, chrome, 5) for s in (-1, 1)]
        box((-0.24, -1.30, 1.70), (0.52, 0.72, 0.32), teal, 0.04); box((-0.24, -1.30, 1.875), (0.54, 0.74, 0.05), w, 0.02); box((0.30, -1.35, 1.64), (0.36, 0.50, 0.20), wood, 0.02)
        tube([(0.28, -1.05, 1.63), (0.28, -0.12, 1.63)], [0.13] * 2, red, 10); tube([(-0.40, -0.62, 1.63), (0.05, -0.62, 1.63)], [0.12] * 2, mat("slaap", (0.30, 0.42, 0.62)), 10)
        for k in range(2): tube([(0.50 - 0.05 * k, -2.5 + 0.2 * k, 1.58), (0.46 - 0.05 * k, 0.9, 1.60)], [0.010, 0.006], dark, 4)
    def wiel():
        tube([(-0.10, 0, 0), (0.10, 0, 0)], [0.32] * 2, tyre, 20, round_ends=False); tube([(-0.105, 0, 0), (0.105, 0, 0)], [0.20] * 2, chrome, 16, round_ends=False); tube([(-0.115, 0, 0), (0.115, 0, 0)], [0.06] * 2, dark, 8)
        for k in range(5): a = k * 1.2566; [box((s * 0.107, 0.125 * math.cos(a), 0.125 * math.sin(a)), (0.012, 0.05, 0.05), dark, 0) for s in (-1, 1)]
    def kar():
        # Hitch at 0, axle at y -3.4; the boat lies over the axle.
        for s in (-1, 1):
            tube([(0, -0.05, 0.46), (s * 0.10, -0.25, 0.44), (s * 0.62, -1.75, 0.42), (s * 0.62, -4.7, 0.42)], [0.045] * 4, steel, 7)
            box((s * 0.36, -3.2, 0.56), (0.12, 2.5, 0.08), wood, 0.02); [tube([(s * 0.36, y, 0.42), (s * 0.36, y, 0.54)], [0.03] * 2, steel, 6) for y in (-2.1, -4.2)]
            tube([(s * 0.94, -3.80, 0.40), (s * 0.94, -3.72, 0.64), (s * 0.94, -3.40, 0.74), (s * 0.94, -3.08, 0.64), (s * 0.94, -3.00, 0.40)], [0.045, 0.12, 0.13, 0.12, 0.045], teal, 8)
            box((s * 0.80, -4.78, 0.44), (0.24, 0.05, 0.12), red, 0.01); tube([(s * 0.94, -4.70, 0.42), (s * 0.94, -4.70, 1.25)], [0.022] * 2, w, 6); tube([(s * 0.94, -4.70, 1.08), (s * 0.94, -4.70, 1.25)], [0.028] * 2, red, 6)
        for y in (-1.75, -3.4, -4.7): tube([(-0.80 if y > -4 else -0.94, y, 0.42), (0.80 if y > -4 else 0.94, y, 0.42)], [0.04] * 2, steel, 7)
        tube([(0, -0.9, 0.44), (0, -0.9, 1.02), (0, -1.10, 1.10)], [0.04] * 3, steel, 7); tube([(-0.10, -0.95, 0.92), (0.10, -0.95, 0.92)], [0.075] * 2, red, 10); tube([(0.08, -0.45, 0.10), (0.08, -0.45, 0.62)], [0.03] * 2, steel, 6); ball((0.08, -0.45, 0.10), (0.05, 0.11, 0.11), tyre, 9, 6)
        ball((0, 0.0, 0.48), (0.07, 0.10, 0.07), dark, 8, 6)
    def helling():
        # The water is at +y, the edge of it at 0. Slab from -3.6 to 6.
        con = mat("beton", (0.33, 0.32, 0.29), 0.95); con2 = mat("beton2", (0.26, 0.25, 0.23), 0.95); grit = mat("grind", (0.36, 0.29, 0.20), 0.95); grit2 = mat("grind2", (0.28, 0.225, 0.155), 0.95); green = mat("alg", (0.12, 0.16, 0.07), 0.9)
        H = lambda y: 0.47 - 0.17 * max(0, y + 1.2)
        ys = [-4.4, -3.6, -2.4, -1.2, 0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
        for i, (a, b) in enumerate(zip(ys, ys[1:])):
            m = green if 0 <= a < 2.5 else con if i % 2 else con2
            obj("plaat", [(-2.35, a, H(a)), (2.35, a, H(a)), (2.35, b - 0.02, H(b)), (-2.35, b - 0.02, H(b))], [(0, 1, 2, 3)], m)
            for s in (-1, 1): obj("wang", [(s * 2.35, a, H(a)), (s * 2.35, b, H(b)), (s * 2.35, b, H(b) - 0.9), (s * 2.35, a, H(a) - 0.9)], [(3, 2, 1, 0) if s > 0 else (0, 1, 2, 3)], con2)
            if a < 5: [box((0, a + 0.25 + 0.3 * k, H(a + 0.25 + 0.3 * k) + 0.004), (4.3, 0.05, 0.02), con2, 0) for k in range(3)]
        for s in (-1, 1): [box((s * 2.48, -4.0 + 0.8 * k, H(-4.0 + 0.8 * k) + 0.09), (0.24, 0.8, 0.16), red if k % 2 else w, 0.015, ("X", -0.168 if k > 3 else 0)) for k in range(13)]
        # The yard: rolled grit, with an edge that nobody ever drew.
        n = 40; R = [(7.7 * (abs(math.cos(a)) ** 0.42) * math.copysign(1, math.cos(a)) * (1 + 0.03 * math.sin(a * 7)), -18.6 + 14.4 * (abs(math.sin(a)) ** 0.42) * math.copysign(1, math.sin(a)) * (1 + 0.02 * math.sin(a * 5 + 1))) for a in np.linspace(0, 6.2832, n, False)]
        obj("erf", [(x, y, 0.445) for x, y in R], [tuple(range(n))], grit); obj("rand", [(x, y, 0.445) for x, y in R] + [(x * 1.04, -18.6 + (y + 18.6) * 1.03, 0.30) for x, y in R], [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], grit2)
        random.seed(5)
        for k in range(46): x, y = random.uniform(-6.6, 6.6), random.uniform(-31, -5); r = random.uniform(0.2, 0.9); a0 = random.random() * 3; m = 9; obj("vlek", [(x + r * math.cos(a0 + q * 0.698) * (1 + 0.3 * math.sin(q * 3 + k)), y + r * 0.6 * math.sin(a0 + q * 0.698), 0.448 + 0.0004 * k) for q in range(m)], [tuple(range(m))], grit2 if k % 3 else con)
        for x0 in (-0.75, 0.75):      # where everybody before you went
            c = [(x0 + 0.5 * math.sin(t * 2.2), -4.2 - 20 * t) for t in np.linspace(0, 1, 16)]; obj("spoor", [(x + d, y, 0.468) for x, y in c for d in (-0.10, 0.10)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)[::-1] for i in range(15)], grit2)
        # A jetty along one side, to tie up and to give advice from.
        for k in range(15): box((3.65, -0.9 + 0.42 * k, 0.62), (1.5, 0.38, 0.07), wood, 0.01)
        for y in (-0.6, 2.2, 5.0): [tube([(x, y, -1.2), (x, y, 1.25 if x > 4 else 0.62)], [0.10] * 2, mat("paal", (0.32, 0.24, 0.16)), 8) for x in (2.98, 4.36)]; tube([(4.36, y, 1.22), (4.36, y, 1.29)], [0.12, 0.09], w, 8)
        # The sign.
        for x in (-4.9, -3.5): tube([(x, -3.6, 0.2), (x, -3.6, 2.15)], [0.05] * 2, wood, 7)
        box((-4.2, -3.6, 1.72), (1.9, 0.07, 0.86), teal, 0.02); box((-4.2, -3.645, 1.72), (1.78, 0.02, 0.74), w, 0.01)
        GL = {"H": "101101111101101", "A": "010101111101101", "N": "110101101101101", "D": "110101101101110", "R": "110101110101101", "E": "111100110100111", "M": "101111111101101", "!": "010010010000010"}
        for i, c in enumerate("HANDREM!"):
            for q, b in enumerate(GL[c]):
                if b == "1": box((-4.2 - 0.76 + 0.205 * i + 0.055 * (q % 3), -3.66, 1.90 - 0.09 * (q // 3)), (0.056, 0.012, 0.092), red, 0)
        for s in (-1, 1): tube([(-4.2, -3.66, 1.44), (-4.2 + s * 0.26, -3.66, 1.44)], [0.018] * 2, dark, 5)
        # Posts along the yard, and three chairs on the grass for the regulars.
        for x, y in ((-7.1, -5.6), (7.1, -5.6), (-7.75, -11), (7.75, -14), (-7.75, -23), (7.75, -23)): tube([(x, y, 0.2), (x, y, 1.15)], [0.10, 0.09], wood, 8); tube([(x, y, 0.92), (x, y, 1.06)], [0.105] * 2, w, 8)
        for i, (x, c) in enumerate(((-6.6, red), (-7.7, teal), (-8.8, amber))):
            y = -2.9 + 0.2 * (i % 2)
            box((x, y, 0.74), (0.52, 0.48, 0.05), c, 0.01); box((x, y + 0.02 - 0.28, 1.05), (0.52, 0.05, 0.60), c, 0.01, ("X", 0.18)) if False else box((x - 0.26 * 0, y + 0.26, 1.05), (0.52, 0.05, 0.60), c, 0.01, ("X", -0.18))
            for sx in (-1, 1): tube([(x + sx * 0.27, y - 0.24, 0.36), (x + sx * 0.27, y + 0.22, 0.76), (x + sx * 0.27, y + 0.34, 1.36)], [0.018] * 3, chrome, 5); tube([(x + sx * 0.27, y + 0.26, 0.36), (x + sx * 0.27, y - 0.22, 0.76), (x + sx * 0.27, y - 0.24, 0.96), (x + sx * 0.27, y + 0.20, 0.98)], [0.018] * 4, chrome, 5)
        box((-7.15, -3.5, 0.62), (0.40, 0.34, 0.36), mat("koelbox", (0.16, 0.36, 0.68)), 0.03); box((-7.15, -3.5, 0.82), (0.42, 0.36, 0.06), w, 0.02)
    dx = {"wagen": (0, 0), "wiel": (3.4, 0), "kar": (-3.6, 2), "helling": (12, 0)}
    for n, fn in {"wagen": wagen, "wiel": wiel, "kar": kar, "helling": helling}.items(): GROUP[0] = n; PIVOT[n] = Vector((0, 0, 0)); fn()
    GROUP[0] = ""
    if "--rij" in sys.argv:
        for o in PARTS:
            for v in o.data.vertices: v.co += Vector((*dx[o["group"]], 0))
def glij(kind):
    """Things to slide over behind the boat. y forward; the heights are those of glij.gd high()."""
    sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
    L = {"pijp": 27.0, "tafels": 24.4, "caravan": 17.0, "boog": 23.0}[kind]
    def H(s):
        if kind == "pijp": return 0.72 * sm(-1.2, 4.0, s)
        if kind == "tafels": return 0.80 * min(1, s / 3.4)
        if kind == "caravan": return 1.75 * sm(-1.0, 5.2, s) - 1.35 * sm(11.5, 17.5, s)
        return 0.10 + 1.75 * math.sin(math.pi * s / L)
    w = mat("wit", (0.90, 0.89, 0.84), 0.5); red = mat("rood", (0.80, 0.12, 0.08), 0.5); teal = mat("teal", (0.05, 0.42, 0.42), 0.5); amber = mat("amber", (0.92, 0.52, 0.08), 0.5); wood = mat("hout", (0.55, 0.38, 0.21), 0.85); wood2 = mat("hout2", (0.45, 0.30, 0.17), 0.85); dark = mat("donker", (0.10, 0.10, 0.11), 0.6); blue = mat("blauw", (0.10, 0.28, 0.58), 0.5); steel = mat("staal", (0.62, 0.65, 0.68), 0.35)
    Y = lambda s: s - L / 2
    def ton(x, y, m): tube([(x, y - 0.52, -0.02), (x, y - 0.5, -0.02), (x, y + 0.5, -0.02), (x, y + 0.52, -0.02)], [0.25, 0.30, 0.30, 0.25], m, 12, round_ends=False)
    # Two buoys with a pennant show where it begins.
    for sx in (-1, 1):
        ball((sx * 1.55, Y(0) - 0.4, 0.05), 0.30, teal, 12, 8); tube([(sx * 1.55, Y(0) - 0.4, 0.2), (sx * 1.55, Y(0) - 0.4, 1.75)], [0.03, 0.025], w, 6)
        obj("vaantje", [(sx * 1.55, Y(0) - 0.4, 1.72), (sx * 1.55, Y(0) - 0.4, 1.28), (sx * 1.55 + sx * 0.62, Y(0) - 0.4, 1.50)], [(0, 1, 2), (2, 1, 0)], teal)
    if kind == "pijp":
        # A drain pipe that was never collected.
        S = np.linspace(-0.6, L, 34); tube([(0, Y(s), H(max(s, 0)) - 0.36) for s in S], [0.36] * 34, mat("pijp", (0.86, 0.36, 0.10), 0.55), 18)
        for s in np.arange(1.5, L, 2.4): tube([(0, Y(s) - 0.09, H(s) - 0.36), (0, Y(s) + 0.09, H(s) - 0.36)], [0.40] * 2, mat("ring", (0.66, 0.24, 0.06), 0.6), 18, round_ends=False)
        for s in (4.5, 10, 15.5, 21, 26):
            for sx in (-1, 1): ton(sx * 0.62, Y(s), blue)
            box((0, Y(s), 0.22), (1.5, 0.10, 0.08), wood2, 0.01)
    elif kind == "tafels":
        for k in range(8): s0 = 0.21 + k * 0.42; box((0, Y(s0), H(s0) - 0.03), (1.55, 0.38, 0.05), wood if k % 2 else wood2, 0.006, ("X", 0.23))
        for sx in (-0.6, 0.6): box((sx, Y(1.7), 0.33), (0.09, 3.5, 0.10), wood2, 0, ("X", 0.23))
        for t in range(10):
            y = Y(3.4 + 1.05 + t * 2.1)
            for k in range(5): box((-0.62 + 0.31 * k, y, 0.775), (0.285, 2.04, 0.05), wood if (k + t) % 3 else wood2, 0.006)
            for sx in (-1, 1): box((sx * 1.15, y, 0.44), (0.32, 2.0, 0.05), wood, 0.006); [box((sx * 0.72, y + q, 0.38), (0.10, 0.08, 0.92), wood2, 0, ("Y", sx * -0.55)) for q in (-0.8, 0.8)]
            for q in (-0.8, 0.8): box((0, y + q, 0.41), (2.5, 0.07, 0.09), wood2, 0)
            for sx in (-1, 1): ton(sx * 0.9, y, [blue, red, blue][t % 3])
        # Somebody was still having lunch.
        y = Y(9.8); box((1.15, y, 0.56), (0.34, 0.26, 0.20), red, 0.03); ball((1.15, y + 0.5, 0.54), 0.08, mat("appel", (0.45, 0.62, 0.10)), 8, 6)
        tube([(-1.15, Y(12), 0.46), (-1.15, Y(12), 0.70)], [0.05, 0.03], mat("fles", (0.10, 0.40, 0.20), 0.3), 8)
    elif kind == "caravan":
        S = np.linspace(0, L, 29); W = 1.12; v = []; f = []; idx = []
        for s in S:
            for x, z in ((-W, -0.5), (-W - 0.03, 0.55 * H(s)), (-W + 0.10, H(s) - 0.14), (-W + 0.34, H(s) - 0.01), (0, H(s) + 0.0), (W - 0.34, H(s) - 0.01), (W - 0.10, H(s) - 0.14), (W + 0.03, 0.55 * H(s)), (W, -0.5)): v.append((x, Y(s), z))
        for i in range(28):
            for j in range(8): a = i * 9 + j; f.append((a, a + 1, a + 10, a + 9)); idx.append(1 if j in (1, 6) else 0)
        f += [tuple(range(9))[::-1], tuple(28 * 9 + k for k in range(9))]; idx += [0, 0]
        obj("romp", v, f, w, smooth=40, mats=[w, amber], idx=idx)
        glass = mat("raam", (0.20, 0.42, 0.50), 0.12)
        for s0, l in ((6.0, 1.7), (9.2, 1.7)):
            for sx in (-1, 1): box((sx * (W + 0.02), Y(s0), 0.98), (0.05, l, 0.52), dark, 0.04); box((sx * (W + 0.035), Y(s0), 0.98), (0.05, l - 0.14, 0.40), glass, 0.02)
        box((0, Y(6.9), 1.76), (0.62, 0.72, 0.05), steel, 0.02)
        for k in range(11): s = 3.2 + k * 1.2; box((0, Y(s), H(s) + 0.004), (1.3, 0.05, 0.012), mat("naad", (0.72, 0.71, 0.66)), 0, ("X", math.atan2(H(s + 0.1) - H(s - 0.1), 0.2)))
        tube([(W + 0.03, Y(7), 0.42), (W + 0.32, Y(7), 0.42)], [0.30] * 2, dark, 16, round_ends=False); tube([(W + 0.32, Y(7), 0.42), (W + 0.335, Y(7), 0.42)], [0.16] * 2, steel, 12, round_ends=False)
        # The curtains are still in it, and so is the number plate.
        box((0, Y(L) + 0.02, 0.22), (0.52, 0.03, 0.12), amber, 0.01)
    else:
        # The rainbow of the playground.
        cols = [red, amber, mat("geel", (0.94, 0.76, 0.10), 0.5), mat("groen", (0.16, 0.55, 0.20), 0.5), blue]
        S = np.linspace(-0.3, L + 0.3, 40)
        for k, m in enumerate(cols): tube([((k - 2) * 0.27, Y(s), (H(min(max(s, 0), L)) if 0 <= s <= L else 0.10 - 0.33 * (abs(s - L / 2) - L / 2)) - 0.135) for s in S], [0.138] * 40, m, 10)
        for s in (3.6, 7.5, 11.5, 15.5, 19.4):
            box((0, Y(s), H(s) - 0.30), (1.45, 0.10, 0.10), steel, 0.01)
            for sx in (-0.62, 0.62): tube([(sx, Y(s), -0.3), (sx, Y(s), H(s) - 0.28)], [0.045] * 2, steel, 8)
            for sx in (-1, 1): ton(sx * 0.72, Y(s), blue)
        for s in (0.2, L - 0.2): ball((0, Y(s), -0.05), (1.05, 0.6, 0.30), w, 16, 8)
def rooster():
    """Half an oil drum with a grid on it, the plank beside it with everything you need, the tongs, and what there is to eat.
    Lengthwise along x. The grid lies at z 0.82; the food lies around its own middle."""
    drum = mat("ton", (0.10, 0.26, 0.40), 0.6); rust = mat("roest", (0.32, 0.17, 0.09), 0.9); soot = mat("roet", (0.05, 0.045, 0.04), 0.95); steel = mat("staal", (0.62, 0.64, 0.66), 0.3); leg = mat("poot", (0.20, 0.21, 0.22), 0.7); wood = mat("hout", (0.56, 0.38, 0.20), 0.85); wood2 = mat("hout2", (0.44, 0.29, 0.15), 0.85)
    def part(name): GROUP[0] = name; PIVOT[name] = Vector((0, 0, 0))
    part("romp"); L = 0.70; R = 0.34; n = 14; v = []; f = []
    for r in (R, R - 0.018):
        for x in (-L, L):
            for k in range(n + 1): a = math.pi + math.pi * k / n; v.append((x, r * math.cos(a), 0.79 + r * math.sin(a)))
    N = n + 1
    obj("buiten", v[:2 * N], [(k, k + 1, N + k + 1, N + k) for k in range(n)] + [tuple(range(N))[::-1], tuple(range(N, 2 * N))], drum, smooth=50)
    obj("binnen", v[2 * N:], [(k, N + k, N + k + 1, k + 1) for k in range(n)] + [tuple(range(N)), tuple(range(N, 2 * N))[::-1]], soot, smooth=50)
    for x in (-L, L): loop_ = [(x, R * math.cos(math.pi + math.pi * k / n), 0.79 + R * math.sin(math.pi + math.pi * k / n)) for k in range(n + 1)]; tube(loop_, [0.016] * len(loop_), rust, 6)
    for x in (-0.25, 0.25): lp = [(x, (R + 0.006) * math.cos(math.pi + math.pi * k / n), 0.79 + (R + 0.006) * math.sin(math.pi + math.pi * k / n)) for k in range(n + 1)]; tube(lp, [0.014] * len(lp), drum, 6)
    for sy in (-1, 1): tube([(-L, sy * R, 0.79), (L, sy * R, 0.79)], [0.014] * 2, rust, 6)
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx * 0.62, sy * 0.36, 0.0), (sx * 0.52, sy * 0.24, 0.60)], [0.022] * 2, leg, 7)
        tube([(sx * 0.60, -0.31, 0.2), (sx * 0.60, 0.31, 0.2)], [0.014] * 2, leg, 6)
    # The grid.
    for k in range(29): x = -0.66 + k * 1.32 / 28; tube([(x, -0.325, 0.805), (x, 0.325, 0.805)], [0.0065] * 2, steel, 5, round_ends=False)
    for y in (-0.325, 0.0, 0.325): tube([(-0.68, y, 0.797), (0.68, y, 0.797)], [0.009] * 2, steel, 5, round_ends=False)
    for sx in (-1, 1): tube([(sx * 0.68, -0.09, 0.80), (sx * 0.80, -0.09, 0.84), (sx * 0.80, 0.09, 0.84), (sx * 0.68, 0.09, 0.80)], [0.012] * 4, steel, 6)
    # The coals.
    random.seed(4)
    for k in range(60): ball((random.uniform(-0.62, 0.62), random.uniform(-0.24, 0.24), 0.62 + random.uniform(-0.02, 0.03)), (random.uniform(0.035, 0.06), random.uniform(0.03, 0.05), 0.035), soot, 6, 4)
    # The plank beside it: rolls, sauce, plates, a tea towel.
    part("tafel")
    for k in range(3): box((1.14, -0.21 + k * 0.21, 0.79), (0.62, 0.20, 0.035), wood if k % 2 else wood2, 0.006)
    for sx in (0.90, 1.38):
        for sy in (-0.24, 0.24): box((sx, sy, 0.385), (0.05, 0.05, 0.77), wood2, 0.004)
    white = mat("bord", (0.92, 0.92, 0.90), 0.3); bun = mat("broodje", (0.80, 0.50, 0.20), 0.7); red = mat("ketchup", (0.72, 0.07, 0.05), 0.35); yel = mat("mosterd", (0.90, 0.66, 0.08), 0.35); cloth = mat("doek", (0.86, 0.30, 0.22), 0.95)
    for k in range(4): tube([(1.02, -0.16, 0.812 + k * 0.012), (1.02, -0.16, 0.824 + k * 0.012)], [0.085, 0.125], white, 18, round_ends=False)
    for x, y, r in ((1.24, 0.14, 0.2), (1.12, 0.20, 1.1), (1.30, 0.24, -0.5), (1.20, 0.18, 0.8)): z = 0.845 if (x, y) != (1.20, 0.18) else 0.915; d = Vector((math.cos(r), math.sin(r), 0)) * 0.055; tube([Vector((x, y, z)) - d, (x, y, z), Vector((x, y, z)) + d], [0.036, 0.044, 0.036], bun, 10)
    for x, m in ((1.36, red), (1.30, yel)): tube([(x, -0.20, 0.81), (x, -0.20, 0.93), (x, -0.20, 0.955), (x, -0.20, 1.02)], [0.034, 0.034, 0.018, 0.007], m, 10)
    obj("theedoek", [(0.95, -0.325, 0.812), (1.12, -0.325, 0.812), (1.12, -0.15, 0.814), (0.95, -0.15, 0.814), (0.96, -0.345, 0.56), (1.10, -0.340, 0.58)], [(0, 1, 2, 3), (4, 5, 1, 0), (0, 1, 5, 4)], cloth)
    # The tongs, tip at the origin, handle up and towards the cook.
    part("tang")
    for s in (-1, 1): tube([(s * 0.012, 0, 0.0), (s * 0.034, -0.10, 0.06), (s * 0.030, -0.30, 0.20), (s * 0.006, -0.46, 0.31)], [0.010, 0.009, 0.010, 0.010], steel, 6, flat=(1.6, 0.7))
    tube([(0, -0.44, 0.297), (0, -0.50, 0.337)], [0.019, 0.017], red, 8)
    food = mat("eten", (0.8, 0.8, 0.8), 0.45)
    part("worst"); P, Q = soft([(-0.115, 0.012, 0), (-0.06, -0.004, 0), (0.0, -0.010, 0), (0.06, -0.004, 0), (0.115, 0.012, 0)], [0.029, 0.033, 0.034, 0.033, 0.029]); tube(P, Q, food, 12)
    for s in (-1, 1): tube([(s * 0.140, 0.019, 0), (s * 0.158, 0.024, 0)], [0.010, 0.013], food, 6)
    part("burger"); tube([(0, 0, -0.020), (0, 0, -0.012), (0, 0, 0.012), (0, 0, 0.020)], [0.080, 0.092, 0.092, 0.080], food, 20, round_ends=False, jitter=0.05)
    part("mais"); K = 13; P = [(-0.13 + 0.26 * k / (K - 1), 0, 0) for k in range(K)]
    for k in range(9): a = k * 2 * math.pi / 9; tube([(x, 0.027 * math.cos(a) * min(1, 0.55 + 6 * (0.135 - abs(x))), 0.027 * math.sin(a) * min(1, 0.55 + 6 * (0.135 - abs(x)))) for x, _, _ in P], [0.0125 if i % 2 else 0.0095 for i in range(K)], food, 6)
    tube([(0.12, 0, 0), (0.19, 0, 0)], [0.013, 0.010], food, 7)
    GROUP[0] = ""


FLEET = {"ballon": ballon, "hond": hond, "gans": gans, "taart": taart, "rooster": rooster, "glij_pijp": lambda: glij("pijp"), "glij_tafels": lambda: glij("tafels"), "glij_caravan": lambda: glij("caravan"), "glij_boog": lambda: glij("boog"), "trailer": trailer, "schans_hooi": schans_hooi, "schans_bord": schans_bord, "schans_steiger": schans_steiger, "schans_wake": schans_wake, "schip": schip, "deur": deur, "surf": surf, "tjalk": tjalk, "gitaar": gitaar, "vlieger_rood": lambda: vlieger((0.90, 0.20, 0.12)), "vlieger_blauw": lambda: vlieger((0.10, 0.45, 0.85)), "vlieger_geel": lambda: vlieger((0.98, 0.72, 0.10)), "surf_roze": lambda: windsurf((0.92, 0.22, 0.48)), "surf_groen": lambda: windsurf((0.20, 0.66, 0.42)), "moeras": lambda: moeras(), "console": console, "ton": ton, "koffer": koffer, "speed": speed, "rubber": rubber, "zwaan": zwaan, "ski": ski, "eiland": eiland, "bouwsel": bouwsel, "onderdelen": onderdelen, "werk_gras": werk_gras, "werk_hok": werk_hok, "werk_winkel": werk_winkel, "post": post, "hoepel": hoepel, "kaplaars": kaplaars, "ijsvogel": ijsvogel, "otter": otter, "ringslang": ringslang, "otternest": otternest, "roerdomp": roerdomp, "ree": ree, "zeearend": zeearend, "vuurvlinder": vuurvlinder, "ooievaar": ooievaar, "weidemolen": weidemolen, "speeltuin": speeltuin, "werk_schuur": werk_schuur, "werk_zaak": werk_zaak, "koepont": koepont, "berta": berta, "kerktoren": kerktoren, "zeilboot": zeilboot, "jol": jol, "boei_rood": lambda: boei((0.78, 0.10, 0.08)), "boei_groen": lambda: boei((0.08, 0.42, 0.18)), "sneeuwpop": sneeuwpop, "kerstboom": kerstboom, "spuiterij": spuiterij, "eend": eend, "snackbar": snackbar, "klomp": klomp, "tjasker": tjasker, "molen": molen, "toren": toren, "plank": plank, "kneeboard": kneeboard, "wakeboard": wakeboard, "band": band, "banaan": banaan, "verhuizing": verhuizing, "fluister": fluister, "sloep": sloep, "kano": kano, "kanadees": kanadees, "sup": sup, "rondvaart": rondvaart, "politie": politie, "politieski": politieski, "heli": heli, "visser": visser, "vlot": vlot}

# ---------------------------------------------------------------- pollard willow
def tree(kind):
    alder = kind == "alder"; bark = mat("bark", tex=tex_bark(), rough=1.0)
    if alder:
        tube([(0, 0, -0.3), (0.05, 0, 1.5), (-0.03, 0.05, 3.5), (0, 0, 6.4)], [0.24, 0.17, 0.12, 0.03], bark, 7)
    else: tube([(0, 0, -0.3), (0.02, 0, 0.15), (0.08, 0.03, 0.8), (0.02, 0.08, 1.5), (0.05, 0.05, 1.95), (0.03, 0.05, 2.25)], [0.50, 0.36, 0.28, 0.29, 0.42, 0.36], bark, 11, jitter=0.25)
    cards, norms, cols = [], [], []
    for i in range(18 if alder else 14):
        a = i * 2.4; tilt = 0.15 + 0.85 * (i / 14); L = 2.3 - 0.7 * tilt + random.random() * 0.4
        d = Vector((math.cos(a) * tilt, math.sin(a) * tilt, 1.15)).normalized(); p0 = Vector((0.03, 0.05, 2.15)) + Vector((math.cos(a), math.sin(a), 0)) * 0.25
        P = [p0 + d * L * t + Vector((math.cos(a), math.sin(a), -0.5)) * 0.35 * t * t for t in (0, 0.35, 0.7, 1)]
        if alder:
            z = 1.5 + 4.6 * i / 18; L = 1.9 * math.sin(math.pi * (0.22 + 0.72 * i / 18)); d = Vector((math.cos(a), math.sin(a), 0.45)).normalized()
            P = [Vector((0, 0, z)) + d * L * t for t in (0, 0.35, 0.7, 1)]
        else: tube(P, [0.06, 0.045, 0.03, 0.012], bark, 4)
        for _ in range(17 if alder else 24):
            t = 0.25 + 0.8 * random.random(); k = min(int(t * 3), 2); q = P[k].lerp(P[k + 1], t * 3 - k) + Vector([random.gauss(0, 0.21) for _ in range(3)])
            n = (q - Vector((0, 0, 3.6 if alder else 2.6))).normalized(); u = (d + Vector([random.gauss(0, 0.5) for _ in range(3)]) + Vector((0, 0, -0.5 * random.random()))).normalized(); w = u.cross(Vector([random.gauss(0, 1) for _ in range(3)])).normalized()
            l, b = (0.80 + 0.35 * random.random(), 0.36 + 0.10 * random.random()) if alder else (0.72 + 0.30 * random.random(), 0.22 + 0.07 * random.random()); cards.append([q - w * b, q + u * l - w * b, q + u * l + w * b, q + w * b]); norms.append(n); cols.append(random.randrange(2))
    mats = [mat("leaf", (0.24, 0.36, 0.15), 0.85)]                       # the game puts the painted leaves on it
    v = [p for c in cards for p in c]; f = [(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 3) for i in range(len(cards))]
    o = obj("leaves", v, f, None, mats=mats, uvs=[(k * 0.5 + x, y) for k in cols for x, y in ((0.004, 0), (0.496, 0), (0.496, 1), (0.004, 1))])
    o.data.normals_split_custom_set([tuple(norms[i // 4]) for i in range(len(v))]); globals()["LEAVES"] = o

def slingerboom():
    """The tree with the rope: it stands beside the lane you swing through, and reaches out over the water. Foot at the origin, water on the +y side."""
    bark = mat("bark", tex=tex_bark(), rough=1.0); wood = mat("plank", (0.60, 0.44, 0.27), 0.9); beam = mat("balk", (0.36, 0.25, 0.15), 0.9); rope = mat("touw", (0.80, 0.68, 0.44), 0.9); red = mat("rood", (0.82, 0.17, 0.13))
    T = [(-1.75, -0.95, -0.5), (-1.72, -0.90, 0.3), (-1.62, -0.72, 2.2), (-1.55, -0.45, 4.2), (-1.35, 0.15, 6.0), (-0.80, 1.30, 7.5), (-0.20, 2.75, 8.30), (0.02, 3.70, 8.50), (0.15, 5.10, 8.55), (0.05, 6.60, 8.25), (-0.20, 7.90, 7.70)]
    tube(T, [0.85, 0.62, 0.50, 0.46, 0.38, 0.30, 0.25, 0.22, 0.17, 0.11, 0.03], bark, 12, jitter=0.12, uv=0.7)
    for k in range(6): a = k * 1.05; c = Vector((-1.73, -0.92, 0.25)); d = Vector((math.cos(a), math.sin(a), 0)); tube([c + d * 0.35, c + d * 0.9 + Vector((0, 0, -0.28)), c + d * 1.5 + Vector((0, 0, -0.60))], [0.26, 0.15, 0.05], bark, 6)
    B = [((-1.52, -0.35, 4.6), (-2.7, -1.6, 7.0), (-3.6, -2.6, 9.0), 0.24), ((-1.45, -0.1, 5.4), (-1.9, -0.6, 8.0), (-1.7, -1.2, 10.6), 0.24), ((-1.2, 0.5, 6.5), (-2.4, 1.5, 8.4), (-3.4, 2.6, 9.6), 0.18), ((-0.8, 1.3, 7.5), (0.4, 0.9, 9.2), (1.5, 0.3, 10.4), 0.18), ((-0.2, 2.75, 8.3), (0.9, 3.3, 9.6), (1.9, 4.0, 10.3), 0.13), ((0.1, 4.6, 8.55), (-0.9, 5.4, 9.5), (-1.8, 6.0, 9.9), 0.11), ((0.12, 5.8, 8.4), (0.9, 6.6, 9.1), (1.5, 7.4, 9.3), 0.09), ((-0.6, 1.8, 7.8), (-1.0, 2.6, 9.6), (-1.0, 3.4, 11.0), 0.16)]
    for a, b, c, r in B: tube([a, b, c], [r, r * 0.6, 0.03], bark, 7)
    # A stand of old planks behind it, with a ladder up the side: from here you go.
    for x, y in ((-0.62, -1.05), (0.72, -1.05), (-0.62, -2.35), (0.72, -2.35)): tube([(x, y, -0.6), (x, y, 3.18)], [0.075, 0.065], beam, 7)
    for y in (-1.05, -2.35): box((0.05, y, 3.12), (1.62, 0.11, 0.13), beam, 0.01)
    for k in range(6): box((0.05 + 0.02 * math.sin(k * 5), -2.42 + k * 0.28, 3.235), (1.72, 0.25, 0.05), wood, 0.008, ("Z", 0.02 * math.sin(k * 3)))
    for s in (-1, 1): tube([(0.05 + s * 0.24, -3.25, -0.4), (0.05 + s * 0.24, -2.50, 3.55)], [0.045, 0.04], beam, 6)
    for k in range(9): q = k / 9; box((0.05, -3.17 + 0.67 * q, 0.10 + 3.45 * q), (0.50, 0.06, 0.05), wood, 0.006)
    for s in (-1, 1): tube([(-0.62 if s < 0 else 0.72, -2.35, 3.1), (-0.62 if s < 0 else 0.72, -2.35, 4.15)], [0.05, 0.045], beam, 6)
    tube([(-0.62, -2.35, 4.08), (0.72, -2.35, 4.08)], [0.035] * 2, beam, 6)
    box((0.05, -1.00, 2.86), (0.98, 0.04, 0.34), red, 0.01)          # the sign, painted by the game
    # The rope is tied round the limb.
    for k in range(4): loop((0.02, 3.66 + k * 0.06, 8.49), 0.25 - 0.004 * k, 0.034, rope, 13, "xz", 0.0, 6)
    cards, norms, cols = [], [], []
    clumps = [(c, 1.55) for _, _, c, _ in B] + [(tuple((Vector(b) + Vector(c)) / 2), 1.25) for _, b, c, _ in B] + [((-0.1, 7.3, 8.1), 1.0), ((-2.4, -0.6, 9.6), 1.6), ((-0.9, 0.6, 10.9), 1.6), ((-2.6, 0.9, 10.4), 1.5), ((0.2, 2.2, 10.7), 1.4)]
    for c, r in clumps:
        for _ in range(int(40 * r)):
            d = Vector([random.gauss(0, 1) for _ in range(3)]).normalized(); q = Vector(c) + d * r * random.uniform(0.55, 1.0); q.z = Vector(c).z + (q.z - c[2]) * 0.72
            n = (q - Vector((-0.8, 1.6, 7.6))).normalized() * 0.5 + d * 0.5; u = (d + Vector([random.gauss(0, 0.5) for _ in range(3)]) + Vector((0, 0, -0.4))).normalized(); w = u.cross(Vector([random.gauss(0, 1) for _ in range(3)])).normalized()
            l, b = 0.95 + 0.40 * random.random(), 0.42 + 0.12 * random.random(); cards.append([q - w * b, q + u * l - w * b, q + u * l + w * b, q + w * b]); norms.append(n.normalized()); cols.append(random.randrange(2))
    v = [p for c in cards for p in c]; f = [(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 3) for i in range(len(cards))]
    o = obj("leaves", v, f, None, mats=[mat("leaf", (0.24, 0.36, 0.15), 0.85)], uvs=[(k * 0.5 + x, y) for k in cols for x, y in ((0.004, 0), (0.496, 0), (0.496, 1), (0.004, 1))])
    o.data.normals_split_custom_set([tuple(norms[i // 4]) for i in range(len(v))]); globals()["LEAVES"] = o

def log():
    bark = mat("bark", tex=tex_bark(), rough=1.0); xs = np.linspace(-8.8, 8.6, 14)
    tube([(x, 0.10 * math.sin(x * 0.7), 0.28 + 0.05 * math.sin(x * 1.3)) for x in xs], np.linspace(0.30, 0.44, 14), bark, 12, jitter=0.12, uv=0.7)
    for k in range(9):
        a = k * 0.7; x = 8.5; c = Vector((x, 0, 0.3)); d = Vector((0.35, math.cos(a), math.sin(a)))
        tube([c, c + d * 0.7, c + d * 1.3 + Vector((0.3, 0, 0.1))], [0.24, 0.13, 0.03], bark, 6)
    for k in range(7):
        x = -8.4 + k * 0.55; d = Vector((-0.4, random.uniform(-0.7, 0.7), 1)); c = Vector((x, 0, 0.4))
        tube([c, c + d * 0.6, c + d * (1.1 + random.random() * 0.6) + Vector((0, d.y * 0.3, 0))], [0.09, 0.055, 0.015], bark, 6)

def _over(P, R, bark, moss, seed):
    """A trunk through the points P, with moss on top and ivy hanging off it."""
    tube(P, R, bark, 11, jitter=0.10, uv=0.7)
    up = [(p[0], p[1], p[2] + r * 0.50) for p, r in zip(P, R)]; 
    for a, b in ((1, 4), (4, 6), (6, len(P) - 1)):          # in patches
        q = up[a:b + 1]; tube([Vector(q[0]).lerp(Vector(q[1]), 0.25)] + q[1:-1] + [Vector(q[-1]).lerp(Vector(q[-2]), 0.3)], [R[a] * 0.45] + [r * 0.70 for r in R[a + 1:b]] + [R[b] * 0.40], moss, 8, jitter=0.25)

def _ivy(P, spots, leaf):
    """Strands with small leaves, under the trunk. spots: (place along P, length). A leaf is a kite, folded along its middle."""
    sets = ([], []), ([], [])
    for k, (u, L) in enumerate(spots):
        for twin in (0, 1):
            i = min(int(u), len(P) - 2); c = Vector(P[i]).lerp(Vector(P[i + 1]), u - i) + Vector((twin * 0.16 - 0.08, 0, 0)); long_ = L * (1.0 if twin == 0 else 0.62); n = max(4, int(long_ / 0.065)); sway = 0.30 * math.cos(k * 2.1 + twin * 1.4)
            tube([c, c + Vector((0, sway, -0.1 - long_))], [0.010, 0.004], leaf, 3)
            for m in range(n):
                g = m / n; q = c + Vector((0, sway * g, -0.08 - long_ * g)); a = m * 2.4 + k + twin; s = 0.105 * (1.0 - 0.45 * g) * (0.85 + 0.3 * math.sin(m * 5.3 + k) ** 2)
                x = Vector((math.cos(a), math.sin(a), -0.75)).normalized() * s; w = Vector((-math.sin(a), math.cos(a), 0)) * s * 0.62; up = Vector((0, 0, s * 0.22)); v, f = sets[(m + k) % 2]; b = len(v)
                v += [q, q + x * 0.75 + w + up, q + x * 2.1, q + x * 0.75 - w + up]; f += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    for (v, f), m in zip(sets, (leaf, mat("ivy2", (0.17, 0.31, 0.08), 0.8))): obj("ivy", v, f, m, smooth=0)

def _roots(c, bark, soil, r=1.15):
    """The plate of roots and mud that came up with the tree. Faces -x."""
    ball(c, (0.34, r, r), soil, 14, 9)
    for k in range(11):
        a = k * 0.571 + 0.2; d = Vector((-0.25, math.cos(a), math.sin(a))); q = Vector(c)
        tube([q + d * 0.3, q + d * r * 0.95 + Vector((-0.15, 0, 0)), q + d * r * 1.45 + Vector((-0.45, 0.1 * math.sin(k * 3), -0.12))], [0.17, 0.09, 0.02], bark, 6)

def stam():
    """Fallen over a ditch and caught on the far bank: an arch of 10 m, free height 2.4 m."""
    bark = mat("bark", tex=tex_bark(), rough=1.0); moss = mat("moss", (0.21, 0.25, 0.09), 1.0); soil = mat("soil", (0.13, 0.09, 0.06), 1.0); leaf = mat("ivy", (0.10, 0.22, 0.06), 0.8)
    P = [(-7.0, 0, 1.05), (-6.0, 0.05, 1.70), (-4.8, 0.10, 2.42), (-3.2, 0.05, 2.80), (-1.2, -0.05, 2.92), (1.0, -0.10, 2.90), (3.0, -0.02, 2.76), (4.6, 0.08, 2.46), (6.0, 0.12, 1.75), (7.4, 0.05, 0.85), (8.4, 0, 0.35)]
    R = [0.50, 0.46, 0.42, 0.39, 0.37, 0.35, 0.32, 0.28, 0.23, 0.17, 0.09]; _over(P, R, bark, moss, 1); _roots((-7.2, 0, 1.0), bark, soil)
    for x, z, d, L, r in ((4.4, 2.5, (0.5, 0.8, 0.5), 1.9, 0.13), (5.0, 2.2, (0.6, -0.9, 0.2), 2.2, 0.13), (5.8, 1.8, (0.7, 0.7, -0.1), 1.9, 0.10), (3.4, 2.8, (0.3, -0.3, 1.0), 1.5, 0.10), (6.6, 1.3, (0.8, -0.6, 0.4), 1.6, 0.09), (-2.4, 2.95, (0.4, 0.3, 1.0), 0.8, 0.09)):
        c = Vector((x, 0, z)); d = Vector(d).normalized(); tube([c, c + d * L * 0.5 + Vector((0, 0, 0.08)), c + d * L], [r, r * 0.6, 0.015], bark, 6)
        for s in (-1, 1): q = c + d * L * 0.55; tube([q, q + (d + Vector((0.2, s * 0.6, 0.3 * s))).normalized() * L * 0.45], [r * 0.45, 0.01], bark, 4)
    _ivy(P, [(1.6, 1.2), (2.2, 1.0), (2.6, 0.75), (3.1, 0.45), (3.7, 0.35), (4.6, 0.30), (5.5, 0.40), (6.3, 0.60), (6.8, 0.95), (7.3, 1.1)], leaf)

def stam_schuin():
    """Snapped off at the height of a man and more; the top lies in the water on the +x side, so there is room on the other."""
    bark = mat("bark", tex=tex_bark(), rough=1.0); moss = mat("moss", (0.21, 0.25, 0.09), 1.0); wood = mat("split", (0.62, 0.45, 0.25), 0.9); leaf = mat("ivy", (0.10, 0.22, 0.06), 0.8)
    tube([(-6.7, 0, -0.3), (-6.65, 0, 0.3), (-6.55, 0.05, 1.6), (-6.45, 0, 3.0), (-6.3, 0, 4.1)], [0.75, 0.56, 0.47, 0.45, 0.42], bark, 12, jitter=0.12, uv=0.7)
    for k in range(9): a = k * 0.7; r = 0.27; c = Vector((-6.3 + r * math.cos(a), r * math.sin(a), 3.95)); tube([c, c + Vector((0.04 * math.cos(a), 0.04 * math.sin(a), 0.45 + 0.35 * math.sin(k * 2.3)))], [0.11, 0.012], wood, 5)
    P = [(-6.2, 0, 4.25), (-4.6, 0.05, 4.25), (-2.6, 0.02, 3.90), (-0.6, -0.05, 3.30), (1.2, -0.05, 2.45), (2.8, 0, 1.35), (4.0, 0.05, 0.30), (5.2, 0.05, -0.5)]
    R = [0.40, 0.38, 0.36, 0.33, 0.29, 0.24, 0.18, 0.10]; _over(P, R, bark, moss, 2)
    for x, z, d, L, r in ((1.0, 2.6, (0.7, 0.8, 0.5), 2.4, 0.13), (1.6, 2.2, (0.6, -0.9, 0.3), 2.6, 0.13), (2.4, 1.7, (0.8, 0.5, 0.9), 2.0, 0.11), (3.0, 1.2, (0.7, -0.7, 0.6), 1.9, 0.10), (3.5, 0.8, (0.6, 0.9, 0.3), 1.8, 0.09), (-3.0, 4.1, (0.3, 0.2, 1.0), 0.9, 0.09)):
        c = Vector((x, 0, z)); d = Vector(d).normalized(); tube([c, c + d * L * 0.5 + Vector((0, 0, 0.08)), c + d * L], [r, r * 0.6, 0.015], bark, 6)
        for s in (-1, 1): q = c + d * L * 0.55; tube([q, q + (d + Vector((0.2, s * 0.6, 0.3 * s))).normalized() * L * 0.45], [r * 0.45, 0.01], bark, 4)
    _ivy(P, [(0.4, 1.7), (0.8, 1.3), (1.3, 0.9), (1.9, 0.7), (2.6, 0.5), (3.3, 0.4)], leaf)

def moeras():
    """Air boat: a flat tin hull with a car engine and an aeroplane propeller in a cage. Not from here, but it feels at home."""
    paint = mat("swamp", (0.34, 0.40, 0.20), 0.5); tin = mat("tin", (0.50, 0.52, 0.50), 0.5, 0.3); inn = mat("inntin", (0.34, 0.37, 0.33), 0.8); steel = mat("steel", (0.40, 0.42, 0.44), 0.4, 0.5); dark = mat("motor", (0.10, 0.11, 0.13), 0.35)
    red = mat("redtin", (0.72, 0.12, 0.08), 0.4); wood = mat("teak", (0.58, 0.38, 0.21)); seat = mat("seat2", (0.30, 0.16, 0.10), 0.6); bone = mat("bone", (0.88, 0.84, 0.72)); crate = mat("crate", (0.86, 0.60, 0.12)); glass = mat("bottles", (0.10, 0.36, 0.17), 0.2)
    # Hull: a tray with a flat bottom that curls up at the bow.
    n = 13; rows = []
    for i in range(n):
        u = i / (n - 1); y = -2.35 + 4.75 * u; k = -0.10 + 0.62 * max(0, (u - 0.62) / 0.38) ** 2; top = 0.42 + 0.22 * u ** 3; b = 1.02 - 0.16 * max(0, (u - 0.7) / 0.3) ** 2
        rows.append([(-b - 0.06, y, top), (-b, y, max(k + 0.16, 0.02)), (-b + 0.16, y, k), (0, y, k), (b - 0.16, y, k), (b, y, max(k + 0.16, 0.02)), (b + 0.06, y, top)])
    v = [p for r in rows for p in r]; f = [(i * 7 + k, i * 7 + k + 1, (i + 1) * 7 + k + 1, (i + 1) * 7 + k) for i in range(n - 1) for k in range(6)]
    obj("tray", v, [q[::-1] for q in f] + [tuple(range(7))], None, mats=[paint], smooth=25)
    m = len(v); obj("inside", [(x * 0.965, y + 0.02, z + 0.035) for x, y, z in v], f + [tuple(range(7))[::-1]], None, mats=[inn], smooth=25)
    for s in (-1, 1): tube([(s * (abs(r[0][0])), r[0][1], r[0][2]) for r in rows], [0.035] * n, tin, 7)
    tube([rows[-1][0], (0, 2.43, rows[-1][0][2] + 0.02), rows[-1][6]], [0.04] * 3, tin, 7); tube([rows[0][0], rows[0][6]], [0.035] * 2, tin, 7)
    for y in (-1.9, -1.1, -0.3, 0.5, 1.2): box((0, y, -0.02), (1.7, 0.07, 0.05), tin, 0.005)
    for s in (-1, 1):
        for y in np.linspace(-2.0, 1.5, 8): ball((s * 1.035, y, 0.30), 0.018, tin, 6, 4)
    # A high chair on a frame, a foot rest, and the stick on the left.
    for s in (-1, 1): tube([(s * 0.42, -0.78, 0.0), (s * 0.30, -0.62, 1.02)], [0.028] * 2, steel, 7); tube([(s * 0.42, 0.18, 0.0), (s * 0.30, -0.12, 1.02)], [0.028] * 2, steel, 7); tube([(s * 0.38, -0.70, 0.45), (s * 0.38, 0.06, 0.45)], [0.02] * 2, steel, 6)
    box((0, -0.36, 1.08), (0.66, 0.58, 0.13), seat, 0.05); box((0, -0.68, 1.42), (0.62, 0.12, 0.62), seat, 0.05, ("X", 0.10)); box((0, 0.42, 0.52), (0.75, 0.22, 0.04), tin, 0.01)
    for s in (-1, 1): tube([(s * 0.36, 0.12, 0.45), (s * 0.34, 0.42, 0.50)], [0.018] * 2, steel, 6)
    tube([(-0.44, -0.30, 0.85), (-0.44, -0.22, 1.18)], [0.02] * 2, steel, 6)
    group("throttle", (-0.44, -0.22, 1.10), lambda: (tube([(-0.44, -0.22, 1.10), (-0.44, -0.02, 1.52)], [0.016, 0.014], steel, 6), ball((-0.44, -0.01, 1.54), 0.045, red, 10, 7)))
    # Engine with a row of pipes on both sides.
    box((0, -1.22, 1.02), (0.44, 0.62, 0.42), dark, 0.04); box((0, -1.22, 1.28), (0.30, 0.52, 0.12), red, 0.03); tube([(0, -1.10, 1.32), (0, -1.10, 1.48)], [0.13, 0.15], steel, 12)
    for s in (-1, 1):
        tube([(s * 0.40, -1.52, 0.02), (s * 0.24, -1.42, 0.82)], [0.035] * 2, steel, 7); tube([(s * 0.40, -0.95, 0.02), (s * 0.24, -1.02, 0.82)], [0.035] * 2, steel, 7)
        for y in (-1.02, -1.18, -1.34): tube([(s * 0.20, y, 1.10), (s * 0.36, y, 1.10), (s * 0.44, y - 0.03, 1.28), (s * 0.46, y - 0.06, 1.62)], [0.035, 0.035, 0.036, 0.042], steel, 8)
        for y in (-1.02, -1.18, -1.34): tube([(s * 0.46, y - 0.06, 1.60), (s * 0.46, y - 0.065, 1.63)], [0.030] * 2, dark, 7)
    tube([(0, -1.50, 1.36), (0, -1.92, 1.42)], [0.05, 0.05], steel, 9)
    c = (0, -1.92, 1.42)
    def prop():
        ball(c, (0.10, 0.12, 0.10), red, 10, 7)
        for k in range(3):
            a = k * 2.0944 + 0.3; d = Vector((math.cos(a), 0, math.sin(a))); w = Vector((-math.sin(a), 0, math.cos(a)))
            P = [Vector(c) + d * r + (w * h + Vector((0, h * 0.55, 0))) for r, h in ((0.08, -0.05), (0.40, -0.10), (0.86, -0.06), (0.92, 0.0), (0.86, 0.05), (0.40, 0.08), (0.08, 0.05))]
            obj("blade", P + [p + Vector((0, 0.02, 0)) for p in P], [tuple(range(7)), tuple(range(7, 14))[::-1]] + [(i, 7 + i, 7 + (i + 1) % 7, (i + 1) % 7) for i in range(7)], None, mats=[wood], smooth=20)
    group("prop", c, prop)
    # Cage: two rings with spokes and wires.
    for y, r in ((-1.70, 1.02), (-2.16, 1.06)): loop((0, y, 1.42), r, 0.024, steel, 33, "xz")
    for k in range(12): a = k * math.pi / 6; tube([(1.02 * math.cos(a), -1.70, 1.42 + 1.02 * math.sin(a)), (1.06 * math.cos(a), -2.16, 1.42 + 1.06 * math.sin(a))], [0.012] * 2, steel, 5, round_ends=False)
    for k in range(6): a = k * math.pi / 6 + 0.26; tube([(1.02 * math.cos(a), -1.70, 1.42 + 1.02 * math.sin(a)), (-1.02 * math.cos(a), -1.70, 1.42 - 1.02 * math.sin(a))], [0.007] * 2, steel, 4, round_ends=False)
    for r in (0.36, 0.70): loop((0, -1.70, 1.42), r, 0.007, steel, 25, "xz", 0.0, 4)
    for s in (-1, 1): tube([(s * 0.80, -2.12, 0.30), (s * 0.78, -2.14, 0.72)], [0.03] * 2, steel, 7)
    # Two rudders in the wind.
    for s, nm in ((-1, "rudder1"), (1, "rudder2")):
        group(nm, (s * 0.36, -2.22, 1.42), lambda s=s: (box((s * 0.36, -2.46, 1.42), (0.028, 0.48, 1.66), paint, 0.01), box((s * 0.36, -2.46, 1.95), (0.034, 0.40, 0.16), crate, 0.004)))
        tube([(s * 0.36, -2.20, 0.42), (s * 0.36, -2.20, 2.42)], [0.018] * 2, steel, 6)
    # Things: antlers on the bow, a crate, an eel bucket, a horn, a lamp, a jerrycan.
    for s in (-1, 1):
        tube([(s * 0.05, 2.30, 0.68), (s * 0.24, 2.34, 0.92), (s * 0.46, 2.26, 1.10), (s * 0.52, 2.18, 1.32)], [0.035, 0.032, 0.024, 0.008], bone, 7)
        tube([(s * 0.24, 2.34, 0.92), (s * 0.24, 2.44, 1.18)], [0.024, 0.007], bone, 6); tube([(s * 0.42, 2.28, 1.07), (s * 0.40, 2.40, 1.26)], [0.02, 0.006], bone, 6)
    krat(0.12, 1.05, 0.03)
    tube([(-0.50, 1.75, 0.03), (-0.50, 1.75, 0.36)], [0.17, 0.21], tin, 13, round_ends=False); box((-0.52, 0.52, 0.20), (0.18, 0.34, 0.34), red, 0.03)
    tube([(0.30, 0.02, 1.02), (0.44, 0.10, 1.02), (0.46, 0.36, 1.04)], [0.02, 0.025, 0.07], mat("brass", (0.80, 0.60, 0.22), 0.3, 0.7), 10)
    for s in (-1, 1): tube([(s * 0.70, 2.05, 0.66), (s * 0.70, 2.16, 0.67)], [0.09, 0.11], steel, 11); ball((s * 0.70, 2.17, 0.67), (0.09, 0.02, 0.09), mat("lamp", (1.0, 0.92, 0.62), 0.3), 10, 6)
    coil((0, 1.75, 0.22), mat("rope", (0.80, 0.70, 0.50)), 0.2, 4)

MODELS = {"stam": stam, "stam_schuin": stam_schuin, "punter": punter, "boat": boat, "log": log, "hull": hull, "willow": lambda: tree("willow"), "alder": lambda: tree("alder"), "slingerboom": slingerboom, **FLEET}
FLAT = WHAT in FLEET; MODELS[WHAT]()
COAT = {"punter": "band", "fluister": "white", "zwaan": "verf", "visser": "gr", "console": "navy", "rubber": "verf", "sloep": "navy", "ski": "verf", "moeras": "swamp", "ton": "verf", "koffer": "verf", "speed": "verf", "kanadees": "verf", "jol": "verf"}
SHADED = ("boat", "punter", *FLEET)
def base(m): return tuple(next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value)
def drawn(m): return any(x.type == "TEX_IMAGE" for x in m.node_tree.nodes)
def shade():
    """How much sky every corner sees, only looking at the part it belongs to: gives depth without a single light more."""
    from mathutils.bvhtree import BVHTree
    dirs = []
    for i in range(28): z = math.sqrt(1 - (i + 0.5) / 28); r = math.sqrt(1 - z * z); q = i * 2.39996; dirs.append((r * math.cos(q), r * math.sin(q), z))
    for g in {o["group"] for o in PARTS}:
        some = [o for o in PARTS if o["group"] == g]; v, f = [], []
        for o in some: n = len(v); v += [x.co.copy() for x in o.data.vertices]; f += [tuple(n + i for i in p.vertices) for p in o.data.polygons]
        tree = BVHTree.FromPolygons(v, f); far = 0.55
        for o in some:
            me = o.data; seen = {}; out = np.ones(len(me.loops))
            for li, lo in enumerate(me.loops):
                n = me.corner_normals[li].vector; key = (lo.vertex_index, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if key not in seen:
                    if o.name.startswith("tray") and (n.z > 0 or n.x * me.vertices[lo.vertex_index].co.x < 0): n = -n   # an open sheet: look from the outside
                    s = n.orthogonal().normalized(); q = n.cross(s); p = me.vertices[lo.vertex_index].co + n * 0.012; hit = 0
                    for d in dirs:
                        w = tree.ray_cast(p, s * d[0] + q * d[1] + n * d[2], far)
                        if w[0] is not None: hit += 1 - (w[3] / far) ** 2
                    if o.name.startswith(("grootzeil", "fok")): hit = 0   # cloth with its own back right behind it
                    seen[key] = (1 - 0.62 * (hit / len(dirs)) ** 1.15) * (0.90 + 0.10 * min(1, 1 + n.z))
                out[li] = seen[key]
            SHADE[o.name] = out
SHADE = {}
def flatten(o):
    """Colours of the materials go into the corners; one material is left, so one draw call. What has a picture on it
    keeps that and gets only the shade. The corners of the coat have a 1 in their UV: the game paints those."""
    me = o.data; at = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = at; me.color_attributes.render_color_index = 0
    cols = [(1, 1, 1, 1) if drawn(m) else base(m) for m in me.materials]; k = SHADE.get(o.name); uv = me.uv_layers[0].data
    coat = [WHAT in COAT and max(abs(a - b) for a, b in zip(c, base(MATS[COAT[WHAT]]))) < 0.001 for c in cols]
    for p in me.polygons:
        for li in p.loop_indices:
            c = cols[p.material_index]; s = 1 if k is None else float(k[li]) ** 0.7
            # The renderer of the game takes these numbers as they are on a screen, not as light: so that is how they are stored.
            if k is not None: c = [q ** (1 / 2.2) for q in c[:3]]
            at.data[li].color = (c[0] * s, c[1] * s, c[2] * s, 1)
            if not drawn(me.materials[p.material_index]): uv[li].uv = (1.0 if coat[p.material_index] else 0.0, 0.0)
    if any(drawn(m) for m in me.materials):
        for i, m in enumerate(me.materials):
            if not drawn(m): me.materials[i] = FLATMAT
        return
    me.materials.clear(); me.materials.append(FLATMAT)
    for p in me.polygons: p.material_index = 0
if FLAT or WHAT in SHADED:
    FLATMAT = bpy.data.materials.new("flat"); FLATMAT.use_nodes = True; nt = FLATMAT.node_tree; b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = 0.6
    c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "Color"; nt.links.new(c.outputs[0], b.inputs["Base Color"])
    if WHAT in SHADED: shade()
    for o in PARTS:
        # The flag of the first boat waves with a colour for every surface.
        if FLAT or o["group"] != "flag": flatten(o)
keep = globals().get("LEAVES")
SETS = {}
for o in PARTS:
    if o is not keep: SETS.setdefault(o["group"], []).append(o)
for g, set_ in SETS.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in set_: o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.join(); o = bpy.context.active_object; o.name = g or WHAT
    if g:
        for v in o.data.vertices: v.co -= PIVOT[g]
        o.location = PIVOT[g]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, WHAT + ".glb"), export_format="GLB", export_image_format="JPEG", use_selection=True, export_yup=True, **({"export_vertex_color": "ACTIVE"} if WHAT in SHADED else {}))
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)

# ---------------------------------------------------------------- preview
sc = bpy.context.scene; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
view = {"ballon": ((-26, 30, 9), (0, 0, 11)), "hond": ((1.75, 1.6, 1.15), (0.45, 0, 0.36)), "gans": ((1.5, 1.9, 1.05), (0, 0, 0.45)), "taart": ((1.3, -1.9, 1.3), (0, 0, 0.3)), "rooster": ((0.9, -2.0, 1.9), (0.2, 0, 0.6)), "trailer": ((6.5, 11, 5.5), (4.0, 0, 0.5)), **{"schans_" + k: ((-6.2, -8.4, 4.6), (0, 0.2, 0.8)) for k in ("hooi", "bord", "steiger", "wake")}, "schip": ((-24, 34, 13), (0, -1, 1.0)), "tjalk": ((-16, 15, 6.5), (0, 0, 4.6)), **{"vlieger_" + k: ((-9, 13, 9), (0, 0, 13.5)) for k in ("rood", "blauw", "geel")}, **{"surf_" + k: ((-4.5, 4.5, 2.4), (0, -0.3, 1.9)) for k in ("roze", "groen")}, "onderdelen": ((-7, 9, 6.5), (0, 0, 0.9)), "eiland": ((-9, -14, 8), (0, 0, 0.8)), "bouwsel": ((26.6, -9.6, 2.9), (29.1, -3.9, 1.75)), "speed": ((-4.2, -5.0, 3.4), (0, 0, 0.5)), "verhuizing": ((-5, -6, 4), (0, 0, 0.8)), "klomp": ((-2.0, 2.2, 1.7), (0, 0, 0.3)), "stam": ((4, -17, 4), (0, 0, 1.6)), "stam_schuin": ((4, -17, 4), (0, 0, 2.0)), "koepont": ((-6.4, 6.6, 4.4), (0, 0.1, 0.7)), "berta": ((-4.6, 5.9, 3.3), (0, -0.2, 1.15)), "kerktoren": ((-19, 17, 7.5), (-3, -2, 5.6)), "moeras": ((-4.6, -5.6, 3.6), (0, -0.3, 0.9)), "jol": ((-7.0, -8.0, 4.6), (0, 0, 2.2)), "zeilboot": ((-7.5, -8.5, 4.0), (0, 0, 2.6)), "boei_rood": ((-2.6, 4.4, 2.6), (0, 0, 1.0)), "boei_groen": ((-3.6, -4.4, 2.6), (0, 0, 0.9)), "punter": ((-4.2, -6.2, 3.4), (0, -0.1, 0.5)), "console": ((-4.4, -5.6, 3.6), (0, 0, 0.8)), "boat": ((-3.2, -5.2, 3.0), (0, -0.2, 0.5)), "hull": ((4, -4, -2.5), (0, 0, 0.2)), "log": ((3, -14, 5), (0, 0, 0.3)), "alder": ((9, -9, 4), (0, 0, 3.2)), "willow": ((6, -6, 3), (0, 0, 2.3)), "heli": ((-9, 9, 3.5), (0, -1, 0.3)), "politieski": ((-3, 3.6, 2.2), (0, 0, 0.5)), "sneeuwpop": ((2.0, 4.2, 2.0), (0, 0, 0.95)), "kerstboom": ((3.5, 7.5, 3.0), (0, 0, 1.7)), "spuiterij": ((-8, 10, 4.5), (0, 0, 2)), "tjasker": ((-7.5, 5, 3.5), (0, -0.6, 1.8)), "molen": ((-14, 15, 5), (0, 0, 4.4)), "toren": ((9, -11, 6), (0, 0, 4)), **{k: ((1.7, 2.1, 1.5), (0, 0, z)) for k, z in (("ijsvogel", 0.9), ("otter", 0), ("ringslang", 0), ("roerdomp", 0.7), ("ree", 0.8), ("ooievaar", 0.7))}, "zeearend": ((1.7, 2.4, 1.6), (0, 0, 0)), "vuurvlinder": ((0.35, 0.5, 0.7), (0, 0, 0))}.get(WHAT, ((-5, 6, 3.6), (0, 0, 0.5)))
cam.location = view[0]; cam.rotation_euler = (Vector(view[1]) - Vector(view[0])).to_track_quat("-Z", "Y").to_euler()
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 4; sun.rotation_euler = (0.8, -0.2, 0.9 if WHAT != "hull" else 3); sc.collection.objects.link(sun)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
if bg: bg.inputs[0].default_value = (0.55, 0.65, 0.75, 1); bg.inputs[1].default_value = 0.8
sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 760, 560; sc.render.filepath = os.path.join(HERE, "preview", WHAT + ".png")
bpy.ops.render.render(write_still=True); print("KLAAR", WHAT, "driehoeken", tris)
