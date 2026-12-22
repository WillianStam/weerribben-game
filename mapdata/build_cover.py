"""What grows on the land, from the detailed map (BGT): standing reed, gardens, meadows and mown reed land. Writes game/map/cover.bin (PNG)."""
import json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
OX, OY, X0, Z0 = 200800, 520450, -950, -650
def cover(sd, c, road, MAP, H):
    h, w = c.shape; fs = [f for f in json.load(open(os.path.join(H, "raw", "bgt_begroeidterreindeel.json"))) if not f["properties"].get("eind_registratie")]
    def raster(*kinds):
        im = Image.new("L", (w, h)); d = ImageDraw.Draw(im); q = lambda r: [((p[0] - OX - X0) / 2, (OY - p[1] - Z0) / 2) for p in r]
        for f in fs:
            if not f["geometry"] or f["properties"]["fysiek_voorkomen"] not in kinds: continue
            g = f["geometry"]
            for p in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
                t = Image.new("1", (w, h)); e = ImageDraw.Draw(t); e.polygon(q(p[0]), fill=1); [e.polygon(q(r), fill=0) for r in p[1:]]; im.paste(1, (0, 0), t)
        return np.array(im) > 0
    reed, hay, wood = raster("rietland"), raster("grasland agrarisch", "grasland overig"), raster("loofbos", "houtwal", "struiken"); home = np.ones((h, w), bool)
    for b in MAP["houses"]:
        if b[3] * b[4] > 48 and 0 <= int((b[1] - Z0) / 2) < h and 0 <= int((b[0] - X0) / 2) < w: home[int((b[1] - Z0) / 2), int((b[0] - X0) / 2)] = 0
    near = nd.distance_transform_edt(home) * 2; garden = (near < 24) & ~reed & ~wood; hay &= ~garden; reed &= near > 26
    rng = np.random.default_rng(4); n = nd.gaussian_filter(rng.standard_normal((h, w)), 9); n /= n.std(); land, r = c > .3, road[::4, ::4] > 1.5
    # Part of the reed land is mown each year; it lies in strips between the ditches.
    cut = reed & (n > .25); stand = reed & ~cut & r; print("riet %.1f ha, gemaaid %.1f ha, weide %.1f ha, tuin %.1f ha" % tuple((m & land).sum() * 4 / 1e4 for m in (stand, cut, hay, garden)))
    L = [nd.gaussian_filter((m & land).astype(np.float32), .7) for m in (stand, garden, hay, cut)]; a = np.dstack([np.clip(m * 255, 0, 255).astype(np.uint8) for m in L]); f = os.path.join(H, "..", "game", "map", "cover")
    Image.fromarray(a, "RGBA").save(f + ".png", optimize=True); os.replace(f + ".png", f + ".bin"); return np.dstack(L)
