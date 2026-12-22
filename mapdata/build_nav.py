"""Waterways for whoever chases you: a coarse grid of 4 m with in every cell its widest spot and to which of the eight
neighbours a patrol boat can get. Low bridges, logs and land stop it. Writes game/map/nav.bin (a PNG: links, spot x, spot z, room)."""
import json, os
import numpy as np
from PIL import Image
from io import BytesIO
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "map"); j = json.load(open(os.path.join(G, "map.json"), encoding="utf8"))
t = np.asarray(Image.open(BytesIO(open(os.path.join(G, "tiles.bin"), "rb").read())).convert("RGBA")).astype(float); ox, oz = j["min"]; C = 4.0
D = (t[..., 0] - 128) / 8; H, W = D.shape
def dist(x, z):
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
    for r in j["ramps"] + j["park"]: s |= np.hypot(x - r[0], z - r[1]) < 2.4
    return s
ok = best < -1.15; px, pz = ox + (X + sx) * C, oz + (Z + sz) * C; mask = np.zeros((nz, nx), int); ok &= ~shut(px, pz)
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
