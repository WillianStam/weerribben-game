"""Cuts out every bridge from the 8 cm aerial photo and measures its real height in the AHN height map (both open data via PDOK)."""
import io, json, os, sys, math, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw
H = os.path.dirname(os.path.abspath(__file__)); OX, OY = 200800, 520450
def grab(url, q):
    with urllib.request.urlopen(url + "?" + urllib.parse.urlencode(q, doseq=True), timeout=40) as r: return r.read()
def photo(b, px): return Image.open(io.BytesIO(grab("https://service.pdok.nl/hwh/luchtfotorgb/wms/v1_0", dict(service="WMS", version="1.3.0", request="GetMap", layers="Actueel_orthoHR", styles="", crs="EPSG:28992", bbox=",".join(map(str, b)), width=px, height=px, format="image/jpeg")))).convert("RGB")
def height(kind, b):
    raw = grab("https://service.pdok.nl/rws/ahn/wcs/v1_0", dict(service="WCS", version="2.0.1", request="GetCoverage", coverageId=kind, format="image/tiff", subset=[f"x({b[0]},{b[2]})", f"y({b[1]},{b[3]})"]))
    a = np.array(Image.open(io.BytesIO(raw)), float); a[abs(a) > 1000] = np.nan; return a
def deck_height(b, _c={}):
    """Height of the deck in metres NAP, kept in raw/decks.json. Trees above the deck are ignored by taking the lower half."""
    f = os.path.join(H, "raw", "decks.json")
    if not _c and os.path.exists(f): _c.update(json.load(open(f)))
    k = "%d_%d" % (b[0], b[1])
    if k not in _c:
        r = b[3] / 2 + 2; a = height("dsm_05m", (OX + b[0] - r, OY - b[1] - r, OX + b[0] + r, OY - b[1] + r)); n = a.shape[0]; u = (math.sin(b[2]), math.cos(b[2]))
        v = [a[int(np.clip((r + s * u[1]) / (2 * r) * n, 0, n - 1)), int(np.clip((r + s * u[0]) / (2 * r) * n, 0, n - 1))] for s in np.linspace(-b[3] * 0.3, b[3] * 0.3, 11)]
        v = [q for q in v if q > -0.6]; _c[k] = float(np.percentile(v, 40)) if v else 0.3; json.dump(_c, open(f, "w"))
    return _c[k]
def one(t):
    i, b = t; x, y = OX + b[0], OY - b[1]; r = max(14, b[3] / 2 + 6); box = (x - r, y - r, x + r, y + r)
    im = photo(box, 300); d = ImageDraw.Draw(im); d.rectangle([0, 0, 64, 15], fill=(0, 0, 0)); d.text((3, 2), f"{i} {b[3]:.0f}x{b[4]:.1f}", fill=(255, 255, 0))
    try:
        a = height("dsm_05m", box); n = a.shape[0]; u = (math.sin(b[2]), math.cos(b[2]))
        at = lambda s, w=0: a[int(np.clip((r + s * u[1] - w * u[0]) / (2 * r) * n, 0, n - 1)), int(np.clip((r + s * u[0] + w * u[1]) / (2 * r) * n, 0, n - 1))]
        line = [round(float(np.nanmedian([at(s, w) for w in (-.5, 0, .5)])), 2) for s in np.linspace(-b[3] / 2 - 4, b[3] / 2 + 4, 13)]
    except Exception as e: line = str(e)[:80]
    return i, im, line
if __name__ == "__main__":
    R = json.load(open(os.path.join(H, "..", "game", "map", "map.json")))["bridges"]; out = {}
    P = json.load(open(os.path.join(H, "..", "game", "map", "map.json")))["route"]
    R = [(i, b) for i, b in enumerate(R)]; sheet = Image.new("RGB", (300 * 7, 300 * math.ceil(len(R) / 7)))
    with ThreadPoolExecutor(5) as ex:
        for k, (i, im, line) in enumerate(ex.map(one, R)):
            sheet.paste(im, (k % 7 * 300, k // 7 * 300)); out[i] = line; b = R[i][1]
            print(i, "ROUTE" if min(math.hypot(b[0] - p[0], b[1] - p[1]) for p in P) < 6 else "     ", b, line)
    sheet.save(os.path.join(H, "raw", "bridges.png")); json.dump(out, open(os.path.join(H, "raw", "bridge_heights.json"), "w"))
