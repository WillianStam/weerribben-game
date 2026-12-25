"""Narrow ditches that you can really sail through. The game keeps the water in cells of 2 m, and a ditch of 2 m wide falls
to pieces in that. Here the line through the middle of every ditch is taken from the detailed map (BGT, half a metre) and
opened to a width that a boat fits in. Used by riet.py."""
import json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from place import NAME, OX, OY, RAW
X0, Z0, W, HH, F = -950, -650, 4800, 3200, .5
HALF, LEAST = 2.3, .5        # half the width in the game; and how wide it is at least in real life (half as well)
def raster(name, skip=()):
    out = np.zeros((HH, W), bool)
    for f in json.load(open(os.path.join(RAW, name + ".json"))):
        t = " ".join(str(v) for v in f["properties"].values()); g = f["geometry"]
        if f["properties"].get("eind_registratie") or any(s in t for s in skip) or g["type"] not in ("Polygon", "MultiPolygon"): continue
        for p in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
            R = [[((c[0] - OX - X0) / F, (OY - c[1] - Z0) / F) for c in r] for r in p]; xs, ys = zip(*R[0]); x0, y0, x1, y1 = max(int(min(xs)) - 1, 0), max(int(min(ys)) - 1, 0), min(int(max(xs)) + 2, W), min(int(max(ys)) + 2, HH)
            if x1 <= x0 or y1 <= y0: continue
            t_ = Image.new("1", (x1 - x0, y1 - y0)); d = ImageDraw.Draw(t_); [d.polygon([(a - x0, b - y0) for a, b in r], fill=int(k == 0)) for k, r in enumerate(R)]; out[y0:y1, x0:x1] |= np.array(t_)
    return out
def open_up(c, houses):
    """c: distance to the bank in cells of 2 m, below zero is water. Gives the same with the ditches opened, and which cells changed."""
    water = raster("bgt_waterdeel", ("greppel",)); deck = raster("bgt_overbruggingsdeel"); road = raster("bgt_wegdeel") & ~deck
    water |= deck & nd.binary_dilation(water, iterations=10); small = nd.binary_closing(water, np.ones((3, 3)), iterations=4) & ~road; water = nd.binary_closing(water, iterations=2) | water | small      # gaps up to 4 m, but never through a road
    D = nd.distance_transform_edt(water) * F; ridge = water & (D >= LEAST) & (D < HALF) & (D >= nd.maximum_filter(D, 3) - F * .42)
    # Little puddles and bits of garden pond do not count: it has to go somewhere.
    L, n = nd.label(nd.binary_dilation(water, iterations=1)); size = nd.sum(water, L, range(n + 1)); ridge &= size[L] > 240
    new = nd.distance_transform_edt(~ridge) * F - HALF
    # Two ditches side by side keep a strip of land in between.
    land = nd.distance_transform_edt(water) == 0; core = nd.distance_transform_edt(land) * F; new = np.where(land & (core >= nd.maximum_filter(core, 5) - .01) & (core < HALF + .8), np.maximum(new, .6), new)
    im = Image.new("1", (W, HH)); d = ImageDraw.Draw(im)
    for h in houses:
        s, k = np.sin(h[2]), np.cos(h[2]); d.polygon([((h[0] + s * a * (h[3] / 2 + .8) + k * b * (h[4] / 2 + .8) - X0) / F, (h[1] + k * a * (h[3] / 2 + .8) - s * b * (h[4] / 2 + .8) - Z0) / F) for a, b in ((1, 1), (1, -1), (-1, -1), (-1, 1))], fill=1)
    shut = np.array(im) | road; new[shut] = 9
    lane = (nd.distance_transform_edt(~ridge) * F)[::4, ::4] < 1.9; new = new[::4, ::4]; return np.where(new < c, new, c), lane & (new < 5)
