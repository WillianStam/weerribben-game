"""Finds the real trees: peaks in the height map (AHN, open data via PDOK) that are not a building. Writes raw/trees.json: x, z, height."""
import json, os
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy import ndimage as nd
from fetch_bridges import height
H = os.path.dirname(os.path.abspath(__file__)); from place import OX, OY, RAW
X0, Y1 = OX - 950, OY + 650; load = lambda n: json.load(open(os.path.join(RAW, n + ".json")))
def tile(t): i, j = t; a = height("dsm_05m", (X0 + i * 400, Y1 - (j + 1) * 400, X0 + (i + 1) * 400, Y1 - j * 400)); return t, a[:800, :800]
if __name__ == "__main__":
    D = np.full((3200, 4800), np.nan)
    with ThreadPoolExecutor(5) as ex:
        for (i, j), a in ex.map(tile, [(i, j) for i in range(6) for j in range(4)]): D[j * 800:j * 800 + a.shape[0], i * 800:i * 800 + a.shape[1]] = a
    D = np.nan_to_num(D, nan=-.5) + .2                                       # flat country: the ground lies at about -0.2 m NAP
    from PIL import Image, ImageDraw
    m = Image.new("L", (4800, 3200)); d = ImageDraw.Draw(m)
    for n in ("bgt_pand", "bgt_overigbouwwerk", "bgt_overbruggingsdeel"):
        for f in load(n):
            g = f["geometry"]
            if g["type"] not in ("Polygon", "MultiPolygon"): continue
            for p in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]): d.polygon([((c[0] - X0) * 2, (Y1 - c[1]) * 2) for c in p[0]], fill=1)
    D[nd.binary_dilation(np.array(m) > 0, iterations=4)] = 0
    S = nd.gaussian_filter(np.clip(D, 0, 25), 2.0); peak = (S == nd.maximum_filter(S, 13)) & (S > 2.2); top = nd.maximum_filter(D, 7); ys, xs = np.nonzero(peak)
    T = [[round(float(x / 2 - 950), 1), round(float(y / 2 - 650), 1), round(float(min(top[y, x], 24)), 1)] for y, x in zip(ys, xs) if top[y, x] > 3]
    json.dump(T, open(os.path.join(RAW, "trees.json"), "w")); h = np.array([t[2] for t in T]); print("bomen", len(T), "hoogte", np.percentile(h, [10, 50, 90]))
