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
    n = 256; s = np.repeat(rng.random((16, 64)), 4, 1); s = np.repeat(s, 16, 0)
    return image("bark", tint((0.40, 0.33, 0.25), 0.5 + 0.45 * s + 0.4 * noise(n, 8)))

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
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = 2; mod.limit_method = "ANGLE"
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

def punter():
    def shape(u, s, inner):
        beam = 0.72 * (1 - max(0, (u - 0.42) / 0.58) ** 2.2) * (1 - 0.38 * max(0, (0.3 - u) / 0.3) ** 2) + 0.02
        sheer = 0.46 + 0.62 * max(0, (u - 0.55) / 0.45) ** 2 + 0.16 * max(0, (0.3 - u) / 0.3) ** 2; keel = -0.08 + 0.66 * max(0, (u - 0.72) / 0.28) ** 1.8 + 0.12 * max(0, (0.2 - u) / 0.2) ** 2
        if inner: beam = max(0.004, beam - 0.05); keel += 0.07
        k = max(0, (s - 0.5) / 0.5); return beam * (min(1, s / 0.5) * 0.74 + 0.26 * k), -2.9 + 6.2 * u + 0.18 * u * k + (0.05 * (1 - u) if inner else 0), keel + (max(sheer, keel + 0.05) - keel) * k
    tarw = mat("tarwood", tex=tex_wood("tarwood", (0.23, 0.17, 0.12)), rough=0.75); warm = mat("warmwood", tex=tex_wood("warmwood", (0.55, 0.37, 0.21)), rough=0.7)
    hull(shape, [tarw, tarw, mat("band", (0.16, 0.38, 0.24), 0.6), warm], 0.03); wood = MATS["wood"]
    outboard(-2.93, 0.56, 0.92, (0.75, 0.74, 0.70), (0.16, 0.24, 0.20), 0.50)
    box((0, -2.15, 0.33), (1.05, 0.4, 0.05), wood, 0.012); box((0, 0.2, 0.33), (1.32, 0.28, 0.05), wood, 0.012); box((0, 2.35, 0.62), (0.75, 0.9, 0.04), warm, 0.01)
    box((0, -2.55, 0.52), (0.80, 0.55, 0.04), warm, 0.01)     # stern deck, the skipper stands in front of it
    for y in (-2.0, -1.0, 1.9): box((0, y, 0.035), (0.95, 0.05, 0.05), wood, 0.008)
    for sx in (-1, 1): tube([(sx * 0.66, 0.95, 0.52), (sx * 0.66, 0.95, 0.66)], [0.02, 0.02], MATS["steel"], 6)
    reed = mat("reed", (0.72, 0.60, 0.34), 0.95)
    for i in range(3):
        for j in range(2): x = -0.32 + i * 0.32 - 0.02 * j; z = 0.17 + j * 0.22; tube([(x, -0.75, z), (x, -0.2, z + 0.02), (x, 1.5, z + 0.03)], [0.10, 0.12, 0.15], reed, 9)
    for y in (-0.4, 0.9): tube([(-0.5, y, 0.30), (-0.2, y, 0.55), (0.2, y, 0.55), (0.5, y, 0.30)], [0.012] * 4, mat("rope", (0.72, 0.60, 0.40), 0.95), 5)

def console():
    def shape(u, s, inner):
        beam = 1.08 * (1 - max(0, (u - 0.4) / 0.6) ** 2.5) + 0.03; sheer = 0.78 + 0.30 * u ** 2.2; keel = -0.22 + 0.80 * max(0, (u - 0.66) / 0.34) ** 2.2
        if inner: beam = max(0.004, beam - 0.14); keel = max(keel + 0.15, 0.16)
        a = s * math.pi / 2; z = keel + (sheer - keel) * (1 - math.cos(a)) ** 0.85; return beam * math.sin(a) ** 0.62, -2.5 + 5.6 * u + 0.25 * z * u + (0.12 * (1 - u) if inner else 0), max(z, 0.18) if inner and u < 0.9 else z
    white = mat("gel", (0.92, 0.92, 0.90), 0.18); hull(shape, [mat("antifoul", (0.12, 0.13, 0.15), 0.5), mat("navy", (0.07, 0.17, 0.33), 0.15), white, mat("deck", (0.78, 0.77, 0.73), 0.6)], 0.05)
    steel = mat("steel", (0.60, 0.62, 0.63), 0.35, 0.8); dark = mat("motor", (0.10, 0.11, 0.13), 0.3); seat = mat("seat", (0.86, 0.82, 0.74), 0.6)
    outboard(-2.50, 0.86, 1.22, (0.90, 0.42, 0.10), (0.90, 0.90, 0.88), 0)
    box((0, 0.35, 0.62), (0.78, 0.62, 0.95), white, 0.06); box((0, 0.22, 1.12), (0.72, 0.42, 0.10), dark, 0.03, ("X", 0.45)); box((0, 0.62, 1.32), (0.76, 0.03, 0.46), mat("screen", (0.25, 0.36, 0.42), 0.05), 0.01, ("X", 0.35))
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
    tube([(-0.30, -1.62, 2.12), (0.30, -1.62, 2.12)], [0.03, 0.03], steel, 8); tube([(0, -1.62, 2.12), (0, -1.62, 2.24)], [0.045, 0.045], dark, 8)

# ---------------------------------------------------------------- boards behind the boat (length along y, top at z = 0)
def deck(L, W, thick, rocker, col, edge, tip=0.5, pw=2.6, n=17):
    """Rounded board. tip: how pointed the ends are."""
    v, f = [], []; ring = 10
    for i in range(n):
        u = i / (n - 1) * 2 - 1; w = max(W * (1 - abs(u) ** pw) ** tip, 0.02); y = u * L; h = rocker * abs(u) ** 2.4
        for k in range(ring): a = 2 * math.pi * k / ring; v.append((w * math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), y, h - thick / 2 + thick / 2 * math.copysign(abs(math.sin(a)) ** 0.7, math.sin(a))))
    idx = []
    for i in range(n - 1):
        for k in range(ring): f.append((i * ring + k, i * ring + (k + 1) % ring, (i + 1) * ring + (k + 1) % ring, (i + 1) * ring + k)); idx.append(0 if k in (1, 2, 3) else 1)
    f += [tuple(range(ring)), tuple(range((n - 1) * ring, n * ring))]; idx += [1, 1]; obj("deck", v, f, None, mats=[col, edge], idx=idx, smooth=50)

def plank():
    a = mat("wood1", (0.62, 0.43, 0.25)); b = mat("wood2", (0.52, 0.34, 0.19)); r = mat("rope", (0.72, 0.60, 0.40))
    deck(0.80, 0.27, 0.035, 0.17, a, b, 0.45, 5)
    for x in (-0.09, 0.09): box((x, 0, 0.001), (0.008, 1.15, 0.004), b, 0)
    for y in (-0.42, 0.44): box((0, y, 0.012), (0.46, 0.07, 0.022), b, 0.006)
    for y in (-0.20, 0.17): x = -0.10 if y < 0 else 0.10; tube([(x - 0.10, y, 0.0), (x - 0.06, y, 0.10), (x + 0.06, y, 0.10), (x + 0.10, y, 0.0)], [0.018] * 4, r, 6)

def kneeboard():
    deck(0.74, 0.30, 0.085, 0.10, mat("lime", (0.62, 0.78, 0.12)), mat("black", (0.09, 0.09, 0.10)), 0.42, 3.2)
    pad = mat("pad", (0.16, 0.17, 0.20))
    for s in (-1, 1): ball((s * 0.12, 0.02, 0.0), (0.11, 0.16, 0.035), pad, 12, 6); ball((s * 0.12, -0.34, 0.01), (0.09, 0.15, 0.03), pad, 10, 6)
    tube([(-0.31, 0.10, -0.03), (-0.24, 0.10, 0.17), (0, 0.10, 0.215), (0.24, 0.10, 0.17), (0.31, 0.10, -0.03)], [0.03] * 5, mat("orange", (0.93, 0.42, 0.07)), 8, (0.45, 1.3))

def wakeboard():
    deck(0.71, 0.215, 0.028, 0.085, mat("blue", (0.10, 0.36, 0.62)), mat("orange", (0.93, 0.42, 0.07)), 0.40, 3.4)
    boot = mat("black", (0.09, 0.09, 0.10)); w = mat("white", (0.92, 0.92, 0.90))
    for y in (-0.26, 0.26):
        box((0, y, 0.014), (0.30, 0.17, 0.025), boot, 0.01)
        tube([(-0.02, y, 0.03), (-0.02, y, 0.14), (-0.03, y, 0.25)], [0.075, 0.078, 0.082], boot, 12); tube([(-0.03, y, 0.06), (0.15, y, 0.045)], [0.062, 0.045], boot, 10)
        for z in (0.12, 0.20): tube([(-0.10, y, z), (0.055, y, z)], [0.088, 0.088], w, 10, (1.02, 0.16), round_ends=False)
    for y in (-0.62, 0.62): box((0, y, 0.0), (0.012, 0.10, 0.12), boot, 0.003)

def band():
    rub = mat("rubber", (0.075, 0.075, 0.08), 0.8); rope = mat("rope", (0.86, 0.72, 0.30)); red = mat("cover", (0.80, 0.14, 0.10)); w = mat("white", (0.92, 0.92, 0.90)); n = 28
    tube([(0.50 * math.cos(a), 0.50 * math.sin(a), 0.16) for a in np.linspace(0, 2 * math.pi, n + 1)], [0.235] * (n + 1), rub, 12, (1, 0.86), round_ends=False)
    ball((0, 0, 0.12), (0.42, 0.42, 0.06), red, 16, 6); PARTS[-1].data.materials[0] = red
    for k in range(8): a = k * math.pi / 4 + 0.2; c = Vector((math.cos(a), math.sin(a), 0)); tube([c * 0.27 + Vector((0, 0, 0.10)), c * 0.36 + Vector((0, 0, 0.33)), c * 0.52 + Vector((0, 0, 0.375)), c * 0.68 + Vector((0, 0, 0.31)), c * 0.745 + Vector((0, 0, 0.14))], [0.016] * 5, rope, 5)
    for sx in (-1, 1): tube([(sx * 0.13, 0.48, 0.36), (sx * 0.14, 0.50, 0.44), (sx * 0.30, 0.42, 0.44), (sx * 0.31, 0.40, 0.35)], [0.02] * 4, w, 6)
    box((0, -0.74, 0.22), (0.05, 0.03, 0.09), w, 0.01)

# ---------------------------------------------------------------- other boats. Seats are listed in game/scripts/traffic.gd
def shell(L, B, sheer, bow, mats, back=0.25, flat=0.6, keel=-0.16, rim=0.03, floor=0.06, point=2.2, rise=0.72, rimmat=None):
    def shape(u, s, inner):
        beam = B * (1 - max(0, (u - 0.45) / 0.55) ** point) * (1 - back * max(0, (0.25 - u) / 0.25) ** 2) + 0.02; top = sheer + bow * u ** 3; k = keel + (top - 0.18 - keel) * max(0, (u - rise) / (1 - rise)) ** 2
        if inner: beam = max(0.004, beam - 0.05); k = max(k + 0.05, floor)
        t = max(0, (s - flat) / (1 - flat)); return beam * (min(1, s / flat) * 0.82 + 0.18 * t ** 0.6), -L / 2 + L * u + 0.10 * t * u + (0.05 * (1 - u) if inner else 0), k + (max(top, k + 0.05) - k) * t
    if rimmat: MATS["wood"] = rimmat
    else: mat("wood", (0.45, 0.30, 0.18))
    hull(shape, mats, rim); return shape

def fluister():
    """Rented electric boat: light polyester, benches along the sides, a slow engine."""
    white = mat("white", (0.86, 0.87, 0.84)); green = mat("green", (0.20, 0.42, 0.30)); inn = mat("inn", (0.72, 0.74, 0.71)); grey = mat("grey", (0.42, 0.44, 0.45))
    shell(4.9, 0.92, 0.55, 0.18, [green, white, white, inn], rimmat=grey); seat = mat("seat", (0.30, 0.44, 0.52))
    for sx in (-1, 1): box((sx * 0.63, -0.35, 0.33), (0.34, 2.5, 0.10), seat, 0.03); box((sx * 0.63, -0.35, 0.17), (0.28, 2.4, 0.22), inn, 0.01)
    box((0, 1.38, 0.42), (0.62, 0.42, 0.06), inn, 0.02); box((0, -1.85, 0.38), (1.15, 0.36, 0.10), seat, 0.03)
    outboard(-2.44, 0.52, 0.75, (0.25, 0.60, 0.80), (0.86, 0.87, 0.84), 0.62); box((0.12, 1.38, 0.52), (0.18, 0.14, 0.14), mat("bag", (0.85, 0.30, 0.20)), 0.02)

def sloep():
    navy = mat("navy", (0.10, 0.20, 0.33)); cream = mat("cream", (0.88, 0.84, 0.72)); teak = mat("teak", (0.58, 0.38, 0.21)); rope = mat("rope", (0.80, 0.70, 0.50))
    sh = shell(6.0, 1.12, 0.72, 0.34, [mat("red", (0.42, 0.13, 0.10)), navy, cream, teak], 0.22, 0.5, -0.20, 0.055, 0.10, 2.0, rimmat=rope); cu = mat("cushion", (0.78, 0.76, 0.68))
    box((0, 1.90, 0.80), (0.72, 0.8, 0.04), teak, 0.01); box((0, -2.55, 0.66), (1.55, 0.55, 0.05), teak, 0.01)
    for sx in (-1, 1): box((sx * 0.70, -0.9, 0.42), (0.40, 2.3, 0.26), teak, 0.01); box((sx * 0.70, -0.9, 0.59), (0.42, 2.3, 0.08), cu, 0.03)
    box((0, -1.05, 0.42), (0.50, 0.75, 0.62), teak, 0.03); box((0, 0.95, 0.42), (1.1, 0.42, 0.30), teak, 0.01); box((0, 0.95, 0.60), (1.15, 0.42, 0.08), cu, 0.03)
    tube([(0.32, -1.45, 0.45), (0.32, -1.45, 1.02)], [0.03] * 2, teak, 7); tube([(0.32 + 0.2 * math.cos(a), -1.52, 1.05 + 0.2 * math.sin(a)) for a in np.linspace(0, 6.283, 17)], [0.018] * 17, teak, 6, round_ends=False)
    tube([(0, -2.8, 0.70), (0, -3.05, 1.75)], [0.018] * 2, teak, 6)
    for k, c in enumerate([(0.13, 0.25, 0.52), (0.93, 0.92, 0.88), (0.72, 0.12, 0.13)]): box((0, -3.32, 1.30 + k * 0.13), (0.012, 0.58, 0.13), mat("f%d" % k, c), 0)

def kano():
    red = mat("red", (0.72, 0.16, 0.10)); shell(4.6, 0.42, 0.32, 0.16, [red, red, red, mat("inn", (0.70, 0.62, 0.45))], 1.0, 0.55, -0.10, 0.018, 0.0, 1.8, 0.80, mat("teak", (0.58, 0.38, 0.21)))
    for y in (-1.1, 0.85): box((0, y, 0.20), (0.58 if y > 0 else 0.50, 0.24, 0.03), MATS["teak"], 0.01)
    box((0, -0.15, 0.13), (0.34, 0.5, 0.24), mat("bag", (0.18, 0.36, 0.52)), 0.06)

def sup():
    deck(1.62, 0.39, 0.12, 0.16, mat("sea", (0.20, 0.62, 0.62)), mat("white", (0.92, 0.92, 0.90)), 0.42, 3.0, 21); box((0, -0.25, 0.004), (0.55, 1.2, 0.012), mat("pad", (0.30, 0.34, 0.36)), 0.004)
    box((0, 1.0, 0.05), (0.26, 0.30, 0.10), mat("bag", (0.90, 0.60, 0.15)), 0.03)

def rondvaart():
    """Open tour boat with a canvas roof, the kind that leaves from the village."""
    blue = mat("blue", (0.13, 0.30, 0.46)); white = mat("white", (0.90, 0.90, 0.86)); teak = mat("teak", (0.55, 0.37, 0.21)); steel = mat("steel", (0.70, 0.72, 0.73))
    shell(10.5, 1.30, 0.80, 0.22, [mat("red", (0.42, 0.13, 0.10)), blue, white, mat("inn", (0.60, 0.60, 0.56))], 0.12, 0.72, -0.25, 0.06, 0.12, 3.2, 0.82, white)
    for y in np.linspace(-2.9, 2.7, 7): w = 1.95 if y < 2.5 else 1.5; box((0, y, 0.46), (w, 0.34, 0.06), teak, 0.01); box((0, y - 0.20, 0.72), (w, 0.04, 0.34), teak, 0.01)
    for sx in (-1, 1):
        for y in (-4.1, -1.6, 0.9, 3.3): tube([(sx * 1.16, y, 0.75), (sx * 1.10, y, 2.05)], [0.022] * 2, steel, 6)
    v = [(1.28 * math.cos(a), y, 2.00 + 0.26 * math.sin(a)) for y in (-4.4, 3.6) for a in np.linspace(0, math.pi, 9)]; f = [(k, k + 1, k + 10, k + 9) for k in range(8)]; w = [(x, y, z + 0.05) for x, y, z in v]
    obj("roof", v + w, [q[::-1] for q in f] + [tuple(18 + i for i in q) for q in f] + [(k, k + 1, k + 19, k + 18) for k in range(8)] + [(9 + k, 27 + k, 28 + k, 10 + k) for k in range(8)], None, mats=[mat("canvas", (0.86, 0.82, 0.70)), blue], idx=[0] * 32, smooth=60)
    for sx in (-1, 1): box((sx * 1.27, -0.4, 1.97), (0.02, 7.9, 0.16), blue, 0)
    box((0, -3.75, 0.55), (0.7, 0.4, 0.85), white, 0.04); tube([(0.2 * math.cos(a), -3.98, 1.02 + 0.2 * math.sin(a)) for a in np.linspace(0, 6.283, 17)], [0.018] * 17, teak, 6, round_ends=False)

def politie():
    """Patrol boat: white and grey RIB with the red and blue slanted stripes, blue light on the arch. Lettering is added in the game."""
    grey = mat("tube", (0.88, 0.89, 0.90)); dark = mat("dark", (0.10, 0.11, 0.13)); white = mat("white", (0.92, 0.92, 0.90)); steel = mat("steel", (0.70, 0.72, 0.73)); red = mat("sred", (0.80, 0.14, 0.12)); blue = mat("sblue", (0.06, 0.18, 0.52))
    shell(5.9, 0.92, 0.50, 0.22, [dark, white, white, mat("inn", (0.36, 0.38, 0.40))], 0.05, 0.45, -0.30, 0.02, 0.14, 2.6, rimmat=dark)
    side = [(-3.05, 1.02, 0.52), (-2.6, 1.05, 0.52), (0.6, 1.05, 0.54), (1.7, 0.90, 0.60), (2.5, 0.52, 0.70), (2.85, 0.0, 0.76)]
    line = [(x, y, z) for y, x, z in side] + [(-x, y, z) for y, x, z in side[-2::-1]]; tube(line, [0.23] * len(line), grey, 12)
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

def politieski():
    """Jet ski of the water police."""
    white = mat("white", (0.92, 0.92, 0.90)); dark = mat("dark", (0.10, 0.11, 0.13)); grey = mat("tube", (0.80, 0.82, 0.84)); red = mat("sred", (0.80, 0.14, 0.12)); blue = mat("sblue", (0.06, 0.18, 0.52)); black = mat("rubber", (0.06, 0.06, 0.07))
    shell(3.0, 0.52, 0.42, 0.10, [dark, white, white, dark], 0.05, 0.5, -0.14, 0.02, 0.10, 2.4, rimmat=black)
    tube([(0, -1.25, 0.46), (0, -0.5, 0.62), (0, 0.25, 0.66), (0, 0.9, 0.62), (0, 1.32, 0.48)], [0.24, 0.27, 0.31, 0.30, 0.12], white, 14, (1, 0.72))
    tube([(0, -1.15, 0.72), (0, -0.55, 0.80), (0, 0.10, 0.80)], [0.13, 0.17, 0.15], dark, 12, (1, 0.62)); box((0, 0.62, 0.92), (0.40, 0.46, 0.18), dark, 0.07, ("X", -0.35))
    obj("screen", [(-0.24, 0.62, 1.00), (0.24, 0.62, 1.00), (0.17, 0.44, 1.24), (-0.17, 0.44, 1.24)], [(0, 1, 2, 3)], mat("screen", (0.25, 0.36, 0.42)))
    group("wheel", (0, 0.42, 0.98), lambda: (tube([(-0.38, 0.34, 1.04), (-0.12, 0.42, 1.02), (0.12, 0.42, 1.02), (0.38, 0.34, 1.04)], [0.026] * 4, black, 8), box((0, 0.42, 1.02), (0.16, 0.10, 0.08), dark, 0.02)))
    for sx in (-1, 1):
        box((sx * 0.37, -0.35, 0.26), (0.20, 1.5, 0.04), black, 0.01)
        for k in range(6):
            y = -0.95 + k * 0.32; obj("stripe", [(sx * 0.545, y, 0.18), (sx * 0.545, y + 0.16, 0.18), (sx * 0.545, y + 0.30, 0.40), (sx * 0.545, y + 0.14, 0.40)], [(0, 1, 2, 3)], red if k % 2 else blue)
    tube([(0, -1.22, 0.6), (0, -1.25, 1.35)], [0.022] * 2, grey, 7); box((0, -1.25, 1.36), (0.30, 0.14, 0.05), dark, 0.01); tube([(0, -1.48, 0.12), (0, -1.62, 0.12)], [0.09, 0.075], dark, 10)

def heli():
    """Police helicopter: glass nose, tail boom, skids, a searchlight; the two rotors turn in the game."""
    white = mat("white", (0.92, 0.92, 0.90)); blue = mat("sblue", (0.06, 0.18, 0.52)); red = mat("sred", (0.80, 0.14, 0.12)); dark = mat("dark", (0.10, 0.11, 0.13)); glass = mat("glass", (0.12, 0.20, 0.25)); steel = mat("steel", (0.55, 0.57, 0.58)); lamp = mat("lamp", (1.0, 0.96, 0.80))
    tube([(0, 2.35, -0.25), (0, 1.9, -0.05), (0, 0.9, 0.12), (0, -0.4, 0.18), (0, -1.5, 0.38), (0, -2.1, 0.52)], [0.42, 0.82, 1.05, 1.02, 0.62, 0.34], white, 18, (0.92, 1.0))
    ball((0, 1.62, 0.12), (0.90, 1.02, 0.84), glass, 18, 10); box((0, 1.62, 0.10), (0.035, 1.76, 1.66), white, 0.01); box((0, 1.1, -0.55), (1.72, 1.7, 0.5), white, 0.18)
    tube([(0, -1.9, 0.50), (0, -3.6, 0.72), (0, -5.3, 0.92)], [0.34, 0.22, 0.13], white, 12); obj("fin", [(0.03, -4.9, 0.9), (0.03, -5.6, 0.95), (0.03, -5.95, 2.05), (0.03, -5.55, 2.05), (-0.03, -4.9, 0.9), (-0.03, -5.6, 0.95), (-0.03, -5.95, 2.05), (-0.03, -5.55, 2.05)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (3, 2, 6, 7)], blue); box((0, -4.6, 0.86), (1.7, 0.42, 0.05), blue, 0.01)
    for sx in (-1, 1):
        for k in range(8):
            y = -1.2 + k * 0.30; obj("stripe", [(sx * 0.99, y, -0.25), (sx * 0.99, y + 0.16, -0.25), (sx * 0.985, y + 0.36, 0.12), (sx * 0.985, y + 0.20, 0.12)], [(0, 1, 2, 3)], red if k % 2 else blue)
        tube([(sx * 1.05, 2.0, -1.38), (sx * 1.05, 1.6, -1.52), (sx * 1.05, -1.3, -1.52)], [0.05] * 3, dark, 8)
        for y in (1.0, -0.7): tube([(sx * 0.55, y, -0.72), (sx * 1.05, y, -1.50)], [0.04] * 2, dark, 7)
        box((sx * 0.93, 0.25, 0.35), (0.10, 0.85, 0.55), glass, 0.04)
    box((0, -0.35, 1.18), (0.80, 1.7, 0.42), white, 0.16); tube([(0, -0.1, 1.2), (0, -0.1, 1.72)], [0.09, 0.07], steel, 10)
    ball((0, 1.55, -0.90), 0.20, dark, 12, 8); ball((0, 1.68, -0.96), 0.15, lamp, 12, 8)
    def rotor():
        ball((0, -0.1, 1.76), (0.20, 0.20, 0.10), dark, 10, 6)
        for a in (0, math.pi / 2, math.pi, -math.pi / 2): c, d = math.cos(a), math.sin(a); obj("blade", [(c * r + d * w, -0.1 + d * r - c * w, 1.77 - 0.004 * r * r) for r, w in ((0.15, -0.09), (4.7, -0.11), (4.7, 0.11), (0.15, 0.09))], [(0, 1, 2, 3)], dark)
    group("rotor", (0, -0.1, 1.76), rotor)
    group("tail", (0.16, -5.62, 1.45), lambda: [obj("blade", [(0.16, -5.62 + math.cos(a) * r - math.sin(a) * w, 1.45 + math.sin(a) * r + math.cos(a) * w) for r, w in ((0.05, -0.05), (0.75, -0.07), (0.75, 0.07), (0.05, 0.05))], [(0, 1, 2, 3)], dark) for a in (0, 2.094, 4.189)])

def visser():
    """Working boat of an eel fisherman: tarred steel, fyke nets and fish boxes."""
    tar = mat("tar", (0.13, 0.15, 0.14)); gr = mat("gr", (0.20, 0.33, 0.25)); shell(5.4, 0.86, 0.56, 0.22, [tar, gr, tar, mat("inn", (0.33, 0.35, 0.32))], 0.1, 0.65, -0.14, 0.03, rimmat=mat("rust", (0.45, 0.28, 0.17)))
    box((0, -1.55, 0.36), (1.45, 0.36, 0.05), mat("teak", (0.50, 0.36, 0.22)), 0.01); outboard(-2.68, 0.60, 0.95, (0.60, 0.16, 0.12), (0.30, 0.32, 0.34), 0.66)
    for x, y, c in ((-0.29, 0.75, (0.15, 0.38, 0.62)), (0.29, 0.75, (0.80, 0.52, 0.12)), (-0.32, 0.20, (0.80, 0.52, 0.12))): m = mat("box%.2f" % c[0], c); box((x, y, 0.22), (0.50, 0.44, 0.26), m, 0.01); box((x, y, 0.355), (0.46, 0.36, 0.01), tar, 0)
    net = mat("net", (0.30, 0.26, 0.18))
    for k in range(4): a = 1.35 + k * 0.17; r = 0.36 - k * 0.045; tube([(0.05 + r * math.cos(t), a, 0.38 + r * math.sin(t)) for t in np.linspace(0, 6.283, 15)], [0.026] * 15, net, 5, round_ends=False)
    ball((0.05, 1.6, 0.30), (0.33, 0.45, 0.18), net, 10, 6)
    for x in (-0.55, 0.55): tube([(x, -0.6, 0.45), (x * 1.05, 2.2, 0.75)], [0.03, 0.026], mat("pole", (0.42, 0.33, 0.23)), 6)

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
    tyre = mat("tyre", (0.07, 0.07, 0.075))
    for x, y in ((-1.4, 2.08), (0.2, 2.08), (1.8, 2.08), (-1.0, -2.08), (1.0, -2.08)): tube([(x + 0.22 * math.cos(a), y, 0.18 + 0.22 * math.sin(a)) for a in np.linspace(0, 6.283, 17)], [0.075] * 17, tyre, 7, round_ends=False)

FLEET = {"plank": plank, "kneeboard": kneeboard, "wakeboard": wakeboard, "band": band, "fluister": fluister, "sloep": sloep, "kano": kano, "sup": sup, "rondvaart": rondvaart, "politie": politie, "politieski": politieski, "heli": heli, "visser": visser, "vlot": vlot}

def boat():
    hull(); outboard(-2.03, 0.62, 1.0, tiller=0.66); wood = MATS["wood"]
    box((0, -1.2, 0.36), (1.50, 0.42, 0.05), wood, 0.012); box((0, 0.35, 0.36), (1.56, 0.34, 0.05), wood, 0.012)
    box((0, -0.4, 0.05), (1.0, 2.9, 0.03), wood, 0.008); box((0, 1.65, 0.56), (0.85, 0.5, 0.04), wood, 0.01)
    mat("bottle", (0.10, 0.42, 0.20), 0.12); mat("mesh", (0.90, 0.87, 0.80), 0.9)
    # Crate with bottles, jerrycan, cool box, rope, car tyres as fenders and a flag.
    for s in (-1, 1): box((0.18 + s * 0.24, -0.2, 0.20), (0.03, 0.36, 0.26), mat("crate", (0.80, 0.55, 0.12), 0.6)); box((0.18, -0.2 + s * 0.17, 0.20), (0.48, 0.03, 0.26), MATS["crate"])
    for i in range(4):
        for j in range(3): x, y = 0.02 + i * 0.105, -0.31 + j * 0.105; tube([(x, y, 0.08), (x, y, 0.27), (x, y, 0.33), (x, y, 0.40)], [0.04, 0.04, 0.017, 0.015], MATS["bottle"], 8, round_ends=False)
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

def log():
    bark = mat("bark", tex=tex_bark(), rough=1.0); xs = np.linspace(-8.8, 8.6, 14)
    tube([(x, 0.10 * math.sin(x * 0.7), 0.28 + 0.05 * math.sin(x * 1.3)) for x in xs], np.linspace(0.30, 0.44, 14), bark, 12, jitter=0.12, uv=0.7)
    for k in range(9):
        a = k * 0.7; x = 8.5; c = Vector((x, 0, 0.3)); d = Vector((0.35, math.cos(a), math.sin(a)))
        tube([c, c + d * 0.7, c + d * 1.3 + Vector((0.3, 0, 0.1))], [0.24, 0.13, 0.03], bark, 6)
    for k in range(7):
        x = -8.4 + k * 0.55; d = Vector((-0.4, random.uniform(-0.7, 0.7), 1)); c = Vector((x, 0, 0.4))
        tube([c, c + d * 0.6, c + d * (1.1 + random.random() * 0.6) + Vector((0, d.y * 0.3, 0))], [0.09, 0.055, 0.015], bark, 6)

MODELS = {"punter": punter, "console": console, "boat": boat, "log": log, "hull": hull, "willow": lambda: tree("willow"), "alder": lambda: tree("alder"), **FLEET}
FLAT = WHAT in FLEET; MODELS[WHAT]()
def flatten(o):
    """Colours of the materials go into the corners; one material is left, so one draw call."""
    me = o.data; at = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    cols = [tuple(next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value) for m in me.materials]
    for p in me.polygons:
        for li in p.loop_indices: at.data[li].color = cols[p.material_index]
    me.materials.clear(); me.materials.append(FLATMAT)
    for p in me.polygons: p.material_index = 0
if FLAT:
    FLATMAT = bpy.data.materials.new("flat"); FLATMAT.use_nodes = True; nt = FLATMAT.node_tree; b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = 0.6
    c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "Color"; nt.links.new(c.outputs[0], b.inputs["Base Color"])
    for o in PARTS: flatten(o)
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
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, WHAT + ".glb"), export_format="GLB", export_image_format="JPEG", use_selection=True, export_yup=True)
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)

# ---------------------------------------------------------------- preview
sc = bpy.context.scene; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
view = {"punter": ((-4.2, -6.2, 3.4), (0, -0.1, 0.5)), "console": ((-4.4, -5.6, 3.6), (0, 0, 0.8)), "boat": ((-3.2, -5.2, 3.0), (0, -0.2, 0.5)), "hull": ((4, -4, -2.5), (0, 0, 0.2)), "log": ((3, -14, 5), (0, 0, 0.3)), "alder": ((9, -9, 4), (0, 0, 3.2)), "willow": ((6, -6, 3), (0, 0, 2.3)), "heli": ((-9, 9, 3.5), (0, -1, 0.3)), "politieski": ((-3, 3.6, 2.2), (0, 0, 0.5))}.get(WHAT, ((-5, 6, 3.6), (0, 0, 0.5)))
cam.location = view[0]; cam.rotation_euler = (Vector(view[1]) - Vector(view[0])).to_track_quat("-Z", "Y").to_euler()
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 4; sun.rotation_euler = (0.8, -0.2, 0.9 if WHAT != "hull" else 3); sc.collection.objects.link(sun)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
if bg: bg.inputs[0].default_value = (0.55, 0.65, 0.75, 1); bg.inputs[1].default_value = 0.8
sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 760, 560; sc.render.filepath = os.path.join(HERE, "preview", WHAT + ".png")
bpy.ops.render.render(write_still=True); print("KLAAR", WHAT, "driehoeken", tris)
