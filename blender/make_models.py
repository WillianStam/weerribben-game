"""Builds the game models. Run: blender -b --factory-startup -P make_models.py -- <boat|hull|house|willow>"""
import bpy, sys, math, os, random
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "models")
WHAT = sys.argv[sys.argv.index("--") + 1]
random.seed(4); rng = np.random.default_rng(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
PARTS = []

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
    PARTS.append(o); return o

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

def outboard():
    dark = mat("motor", (0.10, 0.11, 0.13), 0.3); steel = mat("steel", (0.60, 0.62, 0.63), 0.35, 0.8)
    ball((0, -2.22, 0.92), (0.19, 0.27, 0.22), dark, cut=-0.75); box((0, -2.22, 0.93), (0.395, 0.46, 0.05), mat("stripe", (0.90, 0.42, 0.10), 0.4))
    tube([(0, -2.22, 0.76), (0, -2.24, 0.3), (0, -2.26, -0.28)], [0.10, 0.07, 0.05], dark, 10, (0.7, 1.3))
    tube([(0, -2.05, -0.28), (0, -2.42, -0.28)], [0.05, 0.05], dark, 8)
    for a in (0, 2.09, 4.19): box((math.sin(a) * 0.1, -2.46, -0.28 + math.cos(a) * 0.1), (0.07, 0.02, 0.17), steel, 0.005, ("Y", a))
    box((0, -2.02, 0.55), (0.24, 0.16, 0.2), steel); tube([(0, -2.05, 0.82), (-0.02, -1.62, 0.86)], [0.025, 0.03], dark, 8)

def driver():
    X = 0.30
    skin = mat("skin", (0.85, 0.60, 0.46), 0.6); denim = mat("denim", tex=tex_denim(), rough=0.9); plaid = mat("plaid", tex=tex_plaid(), rough=0.9)
    boot = mat("boots", (0.14, 0.25, 0.14), 0.5); hair = mat("hair", (0.36, 0.20, 0.10), 0.9); cap = mat("cap", (0.93, 0.42, 0.07), 0.8); white = mat("mesh", (0.90, 0.87, 0.80), 0.9)
    tube([(X, -1.2, 0.58), (X, -1.2, 0.80), (X, -1.19, 1.02), (X, -1.17, 1.20)], [0.20, 0.235, 0.215, 0.15], plaid, 16, (1.0, 0.78), uv=3)
    tube([(X, -1.2, 0.55), (X, -1.2, 0.74)], [0.215, 0.245], denim, 16, (1.0, 0.8), uv=2)
    box((X, -0.995, 0.92), (0.26, 0.04, 0.26), denim, 0.015, uv=2)
    for s in (-1, 1):
        tube([(X + s * 0.11, -0.99, 1.03), (X + s * 0.12, -1.08, 1.235), (X + s * 0.11, -1.30, 1.17), (X + s * 0.05, -1.385, 0.80)], [0.022] * 4, denim, 6, uv=2)
        tube([(X + s * 0.11, -1.15, 0.58), (X + s * 0.17, -0.74, 0.60), (X + s * 0.17, -0.69, 0.42)], [0.105, 0.09, 0.075], denim, 12, uv=2)
        tube([(X + s * 0.17, -0.69, 0.42), (X + s * 0.17, -0.67, 0.14)], [0.085, 0.075], boot, 12); tube([(X + s * 0.17, -0.68, 0.12), (X + s * 0.18, -0.50, 0.11)], [0.075, 0.065], boot, 10)
    # Left hand on the tiller, right hand holds the bottle.
    tube([(X - 0.18, -1.18, 1.14), (X - 0.31, -1.28, 0.96)], [0.085, 0.07], plaid, 12, uv=3); tube([(X - 0.31, -1.28, 0.96), (0.0, -1.62, 0.88)], [0.055, 0.042], skin, 10); ball((-0.01, -1.63, 0.88), 0.06, skin)
    tube([(X + 0.18, -1.17, 1.14), (X + 0.36, -1.08, 0.94)], [0.085, 0.07], plaid, 12, uv=3); tube([(X + 0.36, -1.08, 0.94), (X + 0.34, -0.84, 1.12)], [0.055, 0.042], skin, 10); ball((X + 0.34, -0.81, 1.14), 0.06, skin)
    glass = mat("bottle", (0.10, 0.42, 0.20), 0.12)
    tube([(X + 0.34, -0.80, 1.06), (X + 0.34, -0.80, 1.22), (X + 0.34, -0.80, 1.28), (X + 0.34, -0.80, 1.36)], [0.042, 0.042, 0.018, 0.016], glass, 12, round_ends=False)
    tube([(X + 0.34, -0.80, 1.10), (X + 0.34, -0.80, 1.18)], [0.044, 0.044], white, 12, round_ends=False)
    tube([(X, -1.17, 1.18), (X, -1.15, 1.32)], [0.075, 0.07], skin, 10); ball((X, -1.13, 1.43), (0.125, 0.145, 0.165), skin, 18, 12)
    ball((X, -1.0, 1.42), (0.026, 0.04, 0.032), skin, 8, 6); ball((X, -1.06, 1.345), (0.108, 0.095, 0.10), hair, 14, 9)
    for s in (-1, 1): ball((X + s * 0.125, -1.14, 1.42), (0.02, 0.035, 0.045), skin, 8, 6); ball((X + s * 0.052, -0.995, 1.462), (0.044, 0.018, 0.032), mat("shades", (0.03, 0.03, 0.04), 0.1), 10, 6)
    for k in range(9):
        a = math.radians(200 + k * 17.5); dx, dy = math.cos(a), math.sin(a)
        tube([(X + dx * 0.10, -1.14 + dy * 0.12, 1.47), (X + dx * 0.125, -1.15 + dy * 0.15, 1.34), (X + dx * 0.12, -1.17 + dy * 0.19, 1.17 + random.random() * 0.05)], [0.035, 0.036, 0.012], hair, 6)
    ball((X, -1.13, 1.49), (0.138, 0.158, 0.13), white, 18, 12, cut=0.0); ball((X, -1.105, 1.492), (0.139, 0.138, 0.132), cap, 18, 12, cut=0.0)
    tube([(X, -1.02, 1.50), (X, -0.86, 1.475)], [0.11, 0.095], cap, 14, (1.0, 0.13))

def moved(fn, off, k=1.0):
    n = len(PARTS); fn()
    for o in PARTS[n:]:
        for v in o.data.vertices: v.co = v.co * k + Vector(off)

def person(at, hands, crouch=0.0, lean=0.0, outfit="work"):
    """Standing figure facing +Y. hands: (left, right) in world coordinates."""
    X, Y, Z = at; skin = mat("skin", (0.85, 0.60, 0.46), 0.6); hair = mat("hair", (0.36, 0.20, 0.10), 0.9); white = mat("mesh", (0.90, 0.87, 0.80), 0.9); cap = mat("cap", (0.93, 0.42, 0.07), 0.8)
    beach = outfit == "beach"; legs = mat("shorts", (0.10, 0.42, 0.50), 0.85) if beach else mat("denim", tex=tex_denim(), rough=0.9); top = mat("vest", (0.92, 0.30, 0.08), 0.75) if beach else mat("plaid", tex=tex_plaid(), rough=0.9)
    hz = 0.92 - crouch; hip = Vector((X, Y - 0.10 * (crouch > 0) - lean * 0.4, Z + hz)); up = Vector((0, -lean, 1)).normalized(); chest = hip + up * 0.42; neck = hip + up * 0.60; head = hip + up * 0.80
    for s in (-1, 1):
        foot = Vector((X + s * 0.17, Y + (0.16 * s if beach else 0), Z + 0.07)); knee = Vector((X + s * 0.20, (foot.y + hip.y) / 2 + 0.10 + crouch * 0.55, Z + 0.07 + (hz - 0.07) * 0.52)); h = hip + Vector((s * 0.10, 0, 0))
        tube([h, h.lerp(knee, 0.55) if beach else h.lerp(knee, 0.6), knee], [0.115, 0.105 if beach else 0.095, 0.085], legs, 12, uv=2); tube([knee, foot + Vector((0, -0.03, 0.05))], [0.072, 0.052] if beach else [0.085, 0.07], skin if beach else legs, 10, uv=2)
        tube([foot + Vector((0, -0.07, 0)), foot + Vector((0, 0.13, -0.01))], [0.055, 0.05], skin if beach else mat("boots", (0.14, 0.25, 0.14), 0.5), 10)
        hand = Vector(hands[0 if s < 0 else 1]); sh = chest + up * 0.10 + Vector((s * 0.20, 0, 0)); el = sh.lerp(hand, 0.5) + Vector((s * 0.07, -0.02, -0.09))
        tube([sh, sh.lerp(el, 0.6), el], [0.08, 0.068, 0.055], skin if beach else top, 10, uv=3); tube([el, hand], [0.052, 0.04], skin, 10); ball(tuple(hand), 0.055, skin)
    tube([hip - up * 0.03, hip + up * 0.10], [0.17, 0.185], legs, 14, (1, 0.78), uv=2); tube([hip + up * 0.10, hip + up * 0.26, chest, hip + up * 0.55], [0.19, 0.215, 0.205, 0.13], top, 16, (1.0, 0.78), uv=3)
    if beach:
        for k in (0.2, 0.36): tube([hip + up * k, hip + up * (k + 0.035)], [0.222, 0.222], mat("strap", (0.10, 0.10, 0.11), 0.7), 16, (1.0, 0.8), round_ends=False)
    tube([neck - up * 0.08, head - up * 0.08], [0.075, 0.07], skin, 10); h = head; ball(tuple(h), (0.125, 0.145, 0.165), skin, 18, 12); ball((h.x, h.y + 0.07, h.z - 0.085), (0.108, 0.095, 0.10), hair, 14, 9)
    for s in (-1, 1): ball((h.x + s * 0.052, h.y + 0.135, h.z + 0.032), (0.044, 0.018, 0.032), mat("shades", (0.03, 0.03, 0.04), 0.1), 10, 6)
    for k in range(9):
        a = math.radians(200 + k * 17.5); dx, dy = math.cos(a), math.sin(a); tube([(h.x + dx * 0.10, h.y + dy * 0.12, h.z + 0.04), (h.x + dx * 0.125, h.y - 0.02 + dy * 0.15, h.z - 0.09), (h.x + dx * 0.12, h.y - 0.05 + dy * 0.2, h.z - 0.27)], [0.035, 0.036, 0.012], hair, 6)
    ball((h.x, h.y, h.z + 0.06), (0.138, 0.158, 0.13), white, 18, 12, cut=0.0); ball((h.x, h.y + 0.025, h.z + 0.062), (0.139, 0.138, 0.132), cap, 18, 12, cut=0.0); tube([(h.x, h.y + 0.11, h.z + 0.07), (h.x, h.y + 0.27, h.z + 0.045)], [0.11, 0.095], cap, 14, (1.0, 0.13))

def punter():
    def shape(u, s, inner):
        beam = 0.72 * (1 - max(0, (u - 0.42) / 0.58) ** 2.2) * (1 - 0.38 * max(0, (0.3 - u) / 0.3) ** 2) + 0.02
        sheer = 0.46 + 0.62 * max(0, (u - 0.55) / 0.45) ** 2 + 0.16 * max(0, (0.3 - u) / 0.3) ** 2; keel = -0.08 + 0.66 * max(0, (u - 0.72) / 0.28) ** 1.8 + 0.12 * max(0, (0.2 - u) / 0.2) ** 2
        if inner: beam = max(0.004, beam - 0.05); keel += 0.07
        k = max(0, (s - 0.5) / 0.5); return beam * (min(1, s / 0.5) * 0.74 + 0.26 * k), -2.9 + 6.2 * u + 0.18 * u * k + (0.05 * (1 - u) if inner else 0), keel + (max(sheer, keel + 0.05) - keel) * k
    tarw = mat("tarwood", tex=tex_wood("tarwood", (0.23, 0.17, 0.12)), rough=0.75); warm = mat("warmwood", tex=tex_wood("warmwood", (0.55, 0.37, 0.21)), rough=0.7)
    hull(shape, [tarw, tarw, mat("band", (0.16, 0.38, 0.24), 0.6), warm], 0.03); wood = MATS["wood"]
    moved(outboard, (0, -0.55, 0.02), 1.0); moved(driver, (-0.18, -0.95, -0.03))
    box((0, -2.15, 0.33), (1.05, 0.4, 0.05), wood, 0.012); box((0, 0.2, 0.33), (1.32, 0.28, 0.05), wood, 0.012); box((0, 2.35, 0.62), (0.75, 0.9, 0.04), warm, 0.01)
    tube([(0.45, -1.3, 0.42), (0.5, 2.6, 0.80)], [0.028, 0.024], wood, 8)      # the punting pole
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
    moved(outboard, (0, 0.05, 0.12), 1.18)
    box((0, 0.35, 0.62), (0.78, 0.62, 0.95), white, 0.06); box((0, 0.22, 1.12), (0.72, 0.42, 0.10), dark, 0.03, ("X", 0.45)); box((0, 0.62, 1.32), (0.76, 0.03, 0.46), mat("screen", (0.25, 0.36, 0.42), 0.05), 0.01, ("X", 0.35))
    tube([(0.17 * math.cos(a), -0.06 + 0.05 * math.sin(a), 1.07 + 0.16 * math.sin(a)) for a in np.linspace(0, 6.3, 15)], [0.018] * 15, dark, 6, round_ends=False)
    box((0, -0.95, 0.50), (0.95, 0.5, 0.62), seat, 0.06); box((0, -1.17, 0.95), (0.95, 0.10, 0.35), seat, 0.04); box((0, 1.65, 0.45), (1.0, 0.75, 0.35), seat, 0.06)
    for sx in (-1, 1): tube([(sx * 0.42, -1.75, 0.3), (sx * 0.40, -1.65, 1.95), (sx * 0.30, -1.62, 2.12)], [0.03] * 3, steel, 8); tube([(sx * 0.80, 0.9, 1.0), (sx * 0.70, 1.7, 1.24), (sx * 0.35, 2.55, 1.32), (0, 2.78, 1.34)], [0.02] * 4, steel, 6)
    tube([(-0.30, -1.62, 2.12), (0.30, -1.62, 2.12)], [0.03, 0.03], steel, 8); tube([(0, -1.62, 2.12), (0, -1.62, 2.24)], [0.045, 0.045], dark, 8)
    person((0, -0.42, 0.20), ((-0.16, -0.08, 1.12), (0.17, -0.08, 1.12)), 0.05, 0.05)

def rider():
    wood = mat("wood", tex=tex_wood("wood", (0.60, 0.40, 0.23))); n = 15; v, f = [], []
    for z in (0, 1):
        for i in range(n):
            u = i / (n - 1) * 2 - 1; w = 0.24 * (1 - abs(u) ** 5) + 0.05; y = u * 0.82; h = 0.015 + 0.16 * max(0, abs(u) - 0.55) ** 2 * 4
            v += [(-w, y, h + z * 0.035), (w, y, h + z * 0.035)]
    m = 2 * n
    for i in range(n - 1): a = 2 * i; f += [(a, a + 2, a + 3, a + 1), (m + a, m + a + 1, m + a + 3, m + a + 2), (a, m + a, m + a + 2, a + 2), (a + 1, a + 3, m + a + 3, m + a + 1)]
    f += [(0, 1, m + 1, m), (2 * n - 2, m + 2 * n - 2, m + 2 * n - 1, 2 * n - 1)]; obj("plank", v, f, wood, 1.0)
    for y in (-0.17, 0.17): tube([(-0.02 + y, y - 0.02, 0.05), (y - 0.0, y, 0.16), (0.02 + y, y - 0.02, 0.05)], [0.03] * 3, mat("strap", (0.10, 0.10, 0.11), 0.7), 6)
    person((0, 0, 0.05), ((-0.11, 0.42, 0.98), (0.11, 0.42, 0.98)), 0.20, 0.42, "beach"); tube([(-0.24, 0.43, 0.98), (0.24, 0.43, 0.98)], [0.02, 0.02], MATS["strap"], 8)

def boat():
    hull(); outboard(); driver(); wood = MATS["wood"]
    box((0, -1.2, 0.36), (1.50, 0.42, 0.05), wood, 0.012); box((0, 0.35, 0.36), (1.56, 0.34, 0.05), wood, 0.012)
    box((0, -0.4, 0.05), (1.0, 2.9, 0.03), wood, 0.008); box((0, 1.65, 0.56), (0.85, 0.5, 0.04), wood, 0.01)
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
    tube([(-0.62, -1.9, 0.55), (-0.66, -2.05, 1.75)], [0.018, 0.013], wood, 6)
    v, uvs = [], []; c = 9
    for z in range(4):
        for k in range(c): v.append((-0.66 + 0.05 * math.sin(k * 0.9), -2.05 - k * 0.085, 1.30 + z * 0.14 - 0.012 * k)); uvs.append((k / 8, z / 3))
    f = [(z * c + k, z * c + k + 1, (z + 1) * c + k + 1, (z + 1) * c + k) for z in range(3) for k in range(c - 1)]
    fl = [mat("fl_b", (0.13, 0.25, 0.52), 0.9), mat("fl_w", (0.93, 0.92, 0.88), 0.9), mat("fl_r", (0.72, 0.12, 0.13), 0.9)]
    for m in fl: m.use_backface_culling = False
    obj("flag", v, f, None, mats=fl, idx=[z for z in range(3) for _ in range(c - 1)], uvs=uvs, smooth=80)

# ---------------------------------------------------------------- houses
def tex_tiles():
    n = 256; y, x = np.mgrid[0:n, 0:n]; r = y // 32; xs = (x + (r % 2) * 16) % n
    v = (0.72 + 0.4 * rng.random((8, 8))[r, xs // 32]) * (0.75 + 0.3 * np.sin((xs % 32) / 32 * math.pi)) * np.where((y % 32) < 4, 0.55, 1.0)
    return image("tiles", tint((0.66, 0.29, 0.16), v * (0.85 + 0.3 * noise(n, 8))))

def window(c, w, h, ax, shutters=True):
    white, glass, green = MATS["white"], MATS["glass"], MATS["green"]
    def at(u, z, d): return (c[0] + d * ax[0] + u * -ax[1], c[1] + d * ax[1] + u * ax[0], c[2] + z)
    def sz(u, z, d): return (d, u, z) if ax[0] else (u, d, z)
    box(at(0, 0, 0), sz(w + 0.2, h + 0.2, 0.10), white, 0)
    for s in (-1, 1): box(at(s * w / 4, 0, 0.02), sz(w / 2 - 0.06, h, 0.12), glass, 0)
    if shutters:
        for s in (-1, 1): box(at(s * (w * 0.75 + 0.1), 0, 0.06), sz(w * 0.48, h + 0.1, 0.06), green, 0, uv=1.5)

def house(kind):
    mat("white", (0.90, 0.88, 0.82), 0.6); mat("glass", (0.42, 0.50, 0.55), 0.08); tar = mat("tar", (0.13, 0.12, 0.12), 0.9)
    green = mat("green", tex=tex_wood("greenwood", (0.10, 0.30, 0.20)), rough=0.6)
    if kind == "shed":
        W, L, E, T = 2.0, 3.0, 2.2, 3.9; wall = mat("boards", tex=tex_wood("boards", (0.17, 0.15, 0.14)), rough=0.95)
    else:
        W, L, E, T = 3.95, 5.45, 2.6, 6.1; wall = mat("brick", tex=tex_brick(), rough=0.95)
    thatch = kind == "house"; roof = mat("thatch", tex=tex_thatch(), rough=1.0) if thatch else mat("tiles", tex=tex_tiles(), rough=0.8)
    th = 0.40 if thatch else 0.14; hip = 1.7 if thatch else 0.0; over = 0.7 if thatch else 0.35
    k = (T - E) / W; cut = 0.48 if hip else 1.0; zc = E + (T - E) * cut; xc = W * (1 - cut)
    g = [(-W, 0), (W, 0), (W, E), (xc, zc), (-xc, zc), (-W, E)] if hip else [(-W, 0), (W, 0), (W, E), (0, T), (-W, E)]
    m = len(g); v = [(x, y, z) for y in (-L, L) for x, z in g]
    obj("walls", v, [tuple(range(m)), tuple(range(2 * m - 1, m - 1, -1))] + [(i, i + m, (i + 1) % m + m, (i + 1) % m) for i in range(m)], wall, 0.55 if kind != "shed" else 0.4)
    xe, ze = W + over, E - over * k; run = math.hypot(xe, T - ze); up = th * math.hypot(1, k)
    for sx in (-1, 1):
        v, uv = [], []
        nv = 4
        for t in (1, 0):
            for j in range(nv):
                a = j / (nv - 1)
                for y in (-1, -0.5, 0, 0.5, 1):
                    end = L + over - (max(0, a - 0.45) / 0.55 * hip); x, z = xe * (1 - a), ze + (T - ze) * a + t * up
                    v.append((sx * x, y * end, z + (0.06 * math.sin(y * 5 + j) if thatch and 0 < j < 3 else 0))); uv.append((y * end * 0.45, a * run * 0.45))
        n = nv * 5; f = [(j * 5 + i, j * 5 + i + 1, j * 5 + i + 6, j * 5 + i + 5) for j in range(nv - 1) for i in range(4)]
        f = [q if sx > 0 else q[::-1] for q in f]; f += [tuple(n + c for c in q[::-1]) for q in f]
        ring = list(range(5)) + [j * 5 + 4 for j in range(1, nv)] + [(nv - 1) * 5 + i for i in (3, 2, 1, 0)] + [j * 5 for j in range(nv - 2, 0, -1)]
        for a, b in zip(ring, ring[1:] + ring[:1]): q = (a, n + a, n + b, b); f.append(q if sx > 0 else q[::-1])
        obj("roof", v, f, roof, uvs=uv, smooth=50)
    if hip:
        a0 = 0.45; xh, zh, yh = xe * (1 - a0) + 0.02, ze + (T - ze) * a0 + up, L + over
        for s in (-1, 1):
            a = [(-xh, s * yh, zh), (xh, s * yh, zh), (0.05, s * (yh - hip), T + up), (-0.05, s * (yh - hip), T + up)]; b = [(x, y - s * 0.3, z - 0.35) for x, y, z in a]
            f = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, i + 4, (i + 1) % 4 + 4, (i + 1) % 4) for i in range(4)]; f = [q[::s] for q in f]
            obj("hip", a + b, f, roof, uvs=[(x * 0.45, z * 0.6) for x, y, z in a + b])
    ridge = mat("ridge", (0.50, 0.21, 0.13), 0.8); yr = L + over - hip
    tube([(0, -yr, T + up), (0, yr, T + up)], [0.17, 0.17], ridge, 6, round_ends=False)
    if kind == "shed":
        box((0, L, 1.05), (2.2, 0.1, 2.1), green, 0, uv=1.5); box((0, -L, 1.0), (1.0, 0.1, 2.0), green, 0, uv=1.5); return
    box((0, 0, 0.15), (2 * W + 0.06, 2 * L + 0.06, 0.5), tar, 0); box((0, 2.2, T + 0.5), (0.7, 0.7, 1.5), wall, 0, uv=0.55); box((0, 2.2, T + 1.28), (0.85, 0.85, 0.1), tar, 0)
    for sx in (-1, 1):
        for y in (-3.6, 2.4): window((sx * W, y, 1.42), 1.3, 1.25, (sx, 0), thatch)
        box((sx * W, -0.6, 1.15), (0.08, 1.35, 2.3), MATS["white"], 0); box((sx * W, -0.6, 1.1), (0.16, 1.1, 2.1), green, 0, uv=1.5)
    for sy in (-1, 1):
        for x in (-1.8, 1.8): window((x, sy * L, 1.42), 1.2, 1.3, (0, sy), thatch)
        window((0, sy * L, 3.35), 0.9, 0.9, (0, sy), False)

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
            l, b = (0.55 + 0.3 * random.random(), 0.2 + 0.1 * random.random()) if alder else (0.46 + 0.2 * random.random(), 0.10 + 0.05 * random.random()); cards.append([q, q + u * l * 0.5 + w * b, q + u * l, q + u * l * 0.5 - w * b]); norms.append(n); cols.append(random.randrange(3))
    mats = [mat("leaf%d" % i, c, 0.85) for i, c in enumerate([(0.17, 0.29, 0.12), (0.24, 0.36, 0.15), (0.32, 0.42, 0.18)] if alder else [(0.30, 0.41, 0.19), (0.39, 0.48, 0.23), (0.48, 0.54, 0.29)])]
    for m in mats: m.use_backface_culling = False
    v = [p for c in cards for p in c]; f = [(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 3) for i in range(len(cards))]
    o = obj("leaves", v, f, None, mats=mats, idx=cols, uvs=[(0, 0)] * len(v))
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

{"punter": punter, "console": console, "rider": rider, "boat": boat, "log": log, "hull": hull, "house": lambda: house("house"), "house2": lambda: house("house2"), "shed": lambda: house("shed"), "willow": lambda: tree("willow"), "alder": lambda: tree("alder")}[WHAT]()
keep = globals().get("LEAVES")
bpy.ops.object.select_all(action="DESELECT")
for o in PARTS:
    if o is not keep: o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.join(); bpy.context.active_object.name = WHAT
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, WHAT + ".glb"), export_format="GLB", export_image_format="JPEG", use_selection=True, export_yup=True)
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)

# ---------------------------------------------------------------- preview
sc = bpy.context.scene; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
view = {"punter": ((-4.2, -6.2, 3.4), (0, -0.1, 0.5)), "console": ((-4.4, -5.6, 3.6), (0, 0, 0.8)), "rider": ((-2.0, -2.6, 1.7), (0, 0, 0.8)), "boat": ((-3.2, -5.2, 3.0), (0, -0.2, 0.5)), "hull": ((4, -4, -2.5), (0, 0, 0.2)), "log": ((3, -14, 5), (0, 0, 0.3)), "house": ((15, -15, 5), (0, 0, 2.8)), "house2": ((15, -15, 5), (0, 0, 2.8)), "shed": ((8, -8, 4), (0, 0, 1.8)), "alder": ((9, -9, 4), (0, 0, 3.2)), "willow": ((6, -6, 3), (0, 0, 2.3))}[WHAT]
cam.location = view[0]; cam.rotation_euler = (Vector(view[1]) - Vector(view[0])).to_track_quat("-Z", "Y").to_euler()
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 4; sun.rotation_euler = (0.8, -0.2, 0.9 if WHAT != "hull" else 3); sc.collection.objects.link(sun)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
if bg: bg.inputs[0].default_value = (0.55, 0.65, 0.75, 1); bg.inputs[1].default_value = 0.8
sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 760, 560; sc.render.filepath = os.path.join(HERE, "preview", WHAT + ".png")
bpy.ops.render.render(write_still=True); print("KLAAR", WHAT, "driehoeken", tris)
