"""Short cuts: places where a jump over a narrow strip of land puts you in another ditch. Adds "cuts" to map.json: x, z of the ramp,
direction, how many metres of water somebody who cannot jump needs for it. Run after build_nav.py; then build_nav.py once more, and trunks.py. The strips are real, the ramps are not."""
import json, math, os
import numpy as np
from io import BytesIO
from PIL import Image
from place import OUT as G, NAME
F = os.path.join(G, "map.json"); j = json.load(open(F, encoding="utf8")); v = json.load(open(os.path.join(G, "village.json"), encoding="utf8"))
t = np.asarray(Image.open(BytesIO(open(os.path.join(G, "tiles.bin"), "rb").read())).convert("RGBA")).astype(float); ox, oz = j["min"]; H, W = t.shape[:2]
def tile(p, ch):
    u = np.clip(np.round((p[..., 0] - ox) / j["cell"]).astype(int), 0, W - 1); w = np.clip(np.round((p[..., 1] - oz) / j["cell"]).astype(int), 0, H - 1); return t[w, u, ch]
dist = lambda p: (tile(p, 0) - 128) / 8
P = np.array(j["route"]); n = len(P); found = []
STUFF = np.array([(h[0], h[1], max(h[3], h[4]) / 2 + 3) for h in j["houses"]] + [(b[0], b[1], max(b[3], b[4]) / 2 + 2) for b in v["blocks"]] + [(b[0], b[1], b[3] / 2 + 5) for b in j["bridges"]] + [(q[0], q[1], 1.3) for q in v["trees"]] + [(l[0], l[1], 9) for l in j["logs"]] + [(r[0], r[1], 9) for r in j["ramps"]])
nav = np.asarray(Image.open(BytesIO(open(os.path.join(G, "nav.bin"), "rb").read())).convert("RGBA"))[..., 0]; nz, nx = nav.shape
WAYS = ((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)); CELL = lambda p: (int((p[0] - ox) / 4), int((p[1] - oz) / 4))
def around(a, b, most=110):
    """Metres over the water from a to b, for whoever cannot jump."""
    a, b = CELL(a), CELL(b); goal = {(b[0] + x, b[1] + z) for x in (-1, 0, 1) for z in (-1, 0, 1)}; seen = {(a[0] + x, a[1] + z) for x in (-1, 0, 1) for z in (-1, 0, 1) if nav[a[1] + z, a[0] + x]}; edge = list(seen)
    for step in range(most):
        if any(c in goal for c in edge): return step * 4
        new = []
        for x, z in edge:
            m = nav[z, x]
            for bit, (dx, dz) in enumerate(WAYS):
                c = (x + dx, z + dz)
                if m >> bit & 1 and c not in seen: seen.add(c); new.append(c)
        edge = new
        if not edge: return 999
    return most * 4
for i in range(8, n - 8):
    f = P[(i + 2) % n] - P[i - 2]; f = f / np.hypot(*f)
    for deg in (18, 26, 34, 42, 50):
        for turn in (1, -1):
            for off in (0, 2, 4):
                g = math.radians(deg) * turn; d = np.array([f[0] * math.cos(g) - f[1] * math.sin(g), f[0] * math.sin(g) + f[1] * math.cos(g)]); a = P[i] + f * off; s = np.arange(-12, 46, 1.0); line = a + d * s[:, None]; D = dist(line)
                e = next((k for k in range(12, 40) if D[k] > -0.5), None)
                if e is None or e < 14: continue
                u = next((k for k in range(e, len(D)) if D[k] < -0.5), None)
                if u is None or u - e > 13 or u - e < 2: continue
                u -= 1; r = line[e] - d * 4.4; run = D[max(0, e - 12):e - 2]; after = D[u + 3:u + 10]
                if len(after) < 7 or (run > -1.0).any() or (after > -0.8).any() or dist(np.array(r)) > -1.5: continue
                if min(r[0] - ox, r[1] - oz, ox + j["size"][0] - r[0], oz + j["size"][1] - r[1]) < 130: continue      # near the edge you are sent back
                strip = line[e - 6:u + 10]
                if (np.hypot(strip[:, None, 0] - STUFF[None, :, 0], strip[:, None, 1] - STUFF[None, :, 1]) < STUFF[None, :, 2]).any() or (tile(strip, 2) > 150).any() or (tile(strip, 1) < 128 + 8).any(): continue
                w = around(r, line[u + 5])
                if w >= 90: found.append((min(w, 440) - 12 * (u - e), i, [round(float(r[0]), 1), round(float(r[1]), 1), round(float(d[0]), 3), round(float(d[1]), 3), int(min(w, 440))]))
found.sort(key=lambda q: -q[0]); out = []
for g, i, c in found:
    if len(out) < 9 and all(math.hypot(c[0] - o[0], c[1] - o[1]) > 90 for o in out): out.append(c)
j["cuts"] = out; json.dump(j, open(F, "w"), separators=(",", ":")); print(NAME, "sluipschansen:", out, "van", len(found))
