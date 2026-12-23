"""Waterways for whoever chases you: a coarse grid of 4 m with in every cell its widest spot and to which of the eight
neighbours a patrol boat can get. Run after build.py and village.py. Low bridges, logs and land stop it. Writes game/map/nav.bin (a PNG: links, spot x, spot z, room)."""
import json, os
import numpy as np
from PIL import Image
from io import BytesIO
from place import OUT as G; j = json.load(open(os.path.join(G, "map.json"), encoding="utf8"))
t = np.asarray(Image.open(BytesIO(open(os.path.join(G, "tiles.bin"), "rb").read())).convert("RGBA")).astype(float); ox, oz = j["min"]; C = 4.0
D = (t[..., 0] - 128) / 8; H, W = D.shape
# Moored boats, jetties and other things in the water, on a grid of half a metre: minus the distance to the nearest one.
S = 0.5; BX = np.full((int(j["size"][1] / S) + 1, int(j["size"][0] / S) + 1), -9.0); village = os.path.join(G, "village.json")
for b in json.load(open(village, encoding="utf8"))["blocks"] if os.path.exists(village) else []:
    r = max(b[3], b[4]) / 2 + 4; i0, i1 = [int(np.clip((b[0] + s - ox) / S, 0, BX.shape[1] - 1)) for s in (-r, r)]; k0, k1 = [int(np.clip((b[1] + s - oz) / S, 0, BX.shape[0] - 1)) for s in (-r, r)]
    x, z = np.meshgrid(ox + np.arange(i0, i1 + 1) * S - b[0], oz + np.arange(k0, k1 + 1) * S - b[1]); u = (np.sin(b[2]), np.cos(b[2])); p, q = abs(x * u[0] + z * u[1]) - b[4] / 2, abs(x * u[1] - z * u[0]) - b[3] / 2
    d = np.hypot(np.maximum(p, 0), np.maximum(q, 0)) + np.minimum(np.maximum(p, q), 0); BX[k0:k1 + 1, i0:i1 + 1] = np.maximum(BX[k0:k1 + 1, i0:i1 + 1], -d - 0.35)
def dist(x, z):
    return np.maximum(bank(x, z), BX[np.clip(np.round((z - oz) / S).astype(int), 0, BX.shape[0] - 1), np.clip(np.round((x - ox) / S).astype(int), 0, BX.shape[1] - 1)])
def bank(x, z):
    u = np.clip((x - ox) / j["cell"], 0, W - 1.001); v = np.clip((z - oz) / j["cell"], 0, H - 1.001); a, b = u.astype(int), v.astype(int); f, g = u - a, v - b
    return (D[b, a] * (1 - f) + D[b, a + 1] * f) * (1 - g) + (D[b + 1, a] * (1 - f) + D[b + 1, a + 1] * f) * g
nx, nz = int(j["size"][0] / C), int(j["size"][1] / C); X, Z = np.meshgrid(np.arange(nx), np.arange(nz)); best = np.full((nz, nx), 9.0); sx = np.zeros((nz, nx)); sz = np.zeros((nz, nx))
for a in range(8):
    for b in range(8):
        dx, dz = (a + .5) / 8, (b + .5) / 8; d = dist(ox + (X + dx) * C, oz + (Z + dz) * C); d = d + .02 * np.hypot(dx - .5, dz - .5); k = d < best; best[k] = d[k]; sx[k] = dx; sz[k] = dz
def shut(x, z):
    """Spots that a patrol boat cannot pass."""
    s = np.zeros(x.shape, bool)
    for b in j["bridges"]:
        if b[5] < 2.0:
            rx, rz = x - b[0], z - b[1]; u = (np.sin(b[2]), np.cos(b[2])); s |= (abs(rx * u[0] + rz * u[1]) < b[3] / 2 + 1) & (abs(rx * u[1] - rz * u[0]) < b[4] / 2 + 1)
    for l in j["logs"]:
        rx, rz = x - l[0], z - l[1]; u = (-np.sin(l[2]), -np.cos(l[2])); s |= (abs(rx * u[0] + rz * u[1]) < 1.2) & (abs(rx * u[1] - rz * u[0]) < l[3] + 1)
    for r in j["ramps"] + j["park"] + j.get("cuts", []): s |= np.hypot(x - r[0], z - r[1]) < 2.4
    return s
ok = best < -1.15; px, pz = ox + (X + sx) * C, oz + (Z + sz) * C; mask = np.zeros((nz, nx), int); ok &= ~shut(px, pz)
EDGE = int(48 / C); inside = np.zeros_like(ok); inside[EDGE:-EDGE, EDGE:-EDGE] = True; ok &= inside      # near the edge of the map you are sent back: nobody and nothing there
for bit, (dx, dz) in enumerate(((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1))):
    X2, Z2 = np.clip(X + dx, 0, nx - 1), np.clip(Z + dz, 0, nz - 1); go = ok & ok[Z2, X2] & (X2 == X + dx) & (Z2 == Z + dz); qx, qz = px[Z2, X2], pz[Z2, X2]
    for f in np.linspace(.1, .9, 9): x, z = px + (qx - px) * f, pz + (qz - pz) * f; go &= (dist(x, z) < -.85) & ~shut(x, z)
    mask += go.astype(int) << bit
img = np.stack([mask, np.round(sx * 255), np.round(sz * 255), np.clip(-best * 16, 0, 255)], -1).astype("u1"); b = BytesIO(); Image.fromarray(img, "RGBA").save(b, "PNG", optimize=True); open(os.path.join(G, "nav.bin"), "wb").write(b.getvalue())
# How much of the lap hangs together?
seen = np.zeros((nz, nx), bool); r = [(int((p[0] - ox) / C), int((p[1] - oz) / C)) for p in j["route"]]; todo = [next(c for c in r if mask[c[1], c[0]])]; seen[todo[0][1], todo[0][0]] = True
while todo:
    x, z = todo.pop()
    for bit, (dx, dz) in enumerate(((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1))):
        if mask[z, x] >> bit & 1 and not seen[z + dz, x + dx]: seen[z + dz, x + dx] = True; todo.append((x + dx, z + dz))
print("nav.bin %d kB, %d vaarbare vakken, %d hangen samen, %.0f%% van het rondje" % (len(b.getvalue()) // 1024, ok.sum(), seen.sum(), 100 * np.mean([seen[max(0, z - 1):z + 2, max(0, x - 1):x + 2].any() for x, z in r])))
