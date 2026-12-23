"""Real buildings: 3D shapes from 3DBAG (LoD 2.2, tudelft3d/3DGI, CC BY 4.0) and a 25 cm aerial photo for roof colours (Beeldmateriaal Nederland via PDOK)."""
import io, json, os, sys, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); from place import OX, OY, RAW
X0, Y1 = OX - 950, OY + 650
UA = {"User-Agent": "python-map-tools/1.0"}
def get(u):
    for k in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=40) as r: return r.read()
        except Exception as e: err = e
    raise err
def tile(t):
    i, j = t; b = (X0 + i * 400, Y1 - (j + 1) * 400, X0 + (i + 1) * 400, Y1 - j * 400)
    q = dict(service="WMS", version="1.3.0", request="GetMap", layers="Actueel_orthoHR", styles="", crs="EPSG:28992", bbox=",".join(map(str, b)), width=1600, height=1600, format="image/jpeg")
    return t, Image.open(io.BytesIO(get("https://service.pdok.nl/hwh/luchtfotorgb/wms/v1_0?" + urllib.parse.urlencode(q)))).convert("RGB")
def area(b):
    u = "https://api.3dbag.nl/collections/pand/items?limit=50&bbox=" + ",".join(map(str, b)); out = {}
    while u:
        d = json.loads(get(u))
        if not d.get("features"): break
        tr = d["metadata"]["transform"]
        for f in d["features"]:
            V = [[a * s + t for a, s, t in zip(v, tr["scale"], tr["translate"])] for v in f["vertices"]]
            for k, o in f["CityObjects"].items():
                if o["type"] == "Building": out.setdefault(k, {})["a"] = {n: o["attributes"].get(n) for n in ("oorspronkelijkbouwjaar", "b3_dak_type", "b3_h_maaiveld", "b3_h_nok", "b3_bouwlagen", "status")}
                for g in o.get("geometry", []):
                    if g["lod"] == "2.2":
                        kinds = [s["type"] for s in g["semantics"]["surfaces"]]
                        for shell, val in zip(g["boundaries"], g["semantics"]["values"]):
                            for face, v in zip(shell, val): out.setdefault(k.rsplit("-", 1)[0], {}).setdefault("f", []).append([kinds[v][0], [[[round(c, 3) for c in V[i]] for i in ring] for ring in face]])
        u = next((l["href"] for l in d.get("links", []) if l["rel"] == "next"), None)
    return out
def planes():
    """The other way in, for when the first one does not answer: every roof plane with its slope, direction and height. The walls follow from those."""
    import math
    q = dict(service="WFS", version="2.0.0", request="GetFeature", typeNames="BAG3D:lod22", outputFormat="application/json", srsName="EPSG:28992", bbox=f"{X0},{Y1 - 1600},{X0 + 2400},{Y1},EPSG:28992")
    fs, k = [], 0
    while True:
        d = json.loads(get("https://data.3dbag.nl/api/BAG3D/wfs?" + urllib.parse.urlencode({**q, "count": 1000, "startIndex": k, "sortBy": "fid"})))["features"]; fs += d; k += 1000
        if len(d) < 1000: break
    B, R = {}, {}
    for f in fs:
        p = f["properties"]
        if p["b3_h_min"] is None or p["b3_h_max"] is None: continue
        a = math.radians(p["b3_azimut"] or 0); t = math.tan(math.radians(min(p["b3_hellingshoek"] or 0, 70))); g = f["geometry"]; dn = (math.sin(a), math.cos(a))
        for poly in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
            s = [x * dn[0] + y * dn[1] for x, y, *_ in poly[0]]; mid = (min(s) + max(s)) / 2; h = (p["b3_h_min"] + p["b3_h_max"]) / 2; up = lambda c: h - t * (c[0] * dn[0] + c[1] * dn[1] - mid)
            R.setdefault(p["identificatie"], []).append([[(c[0], c[1], up(c)) for c in r[:-1]] for r in poly])
        B[p["identificatie"]] = {"a": {n: p.get(n) for n in ("oorspronkelijkbouwjaar", "b3_dak_type", "b3_h_maaiveld", "b3_h_nok", "b3_bouwlagen", "status")}, "f": []}
    for k, rs in R.items():
        ends = {}
        near = lambda c: (round(c[0] * 4), round(c[1] * 4))
        for r in rs:
            for ring in r:
                for i, c in enumerate(ring): n = ring[(i + 1) % len(ring)]; ends.setdefault(frozenset((near(c), near(n))), []).append((c[2] + n[2]) / 2)
        g = (B[k]["a"]["b3_h_maaiveld"] or 0)
        for r in rs:
            B[k]["f"].append(["R", [[[round(v, 3) for v in c] for c in ring] for ring in r]])
            for ring in r:
                for i, c in enumerate(ring):
                    n = ring[(i + 1) % len(ring)]; both = ends[frozenset((near(c), near(n)))]; low = g
                    if len(both) > 1:                                    # shared with the next plane: only the step between the two
                        if (c[2] + n[2]) / 2 - min(both) < 0.35: continue
                        low = min(both)
                    B[k]["f"].append(["W", [[[c[0], c[1], low], [n[0], n[1], low], [n[0], n[1], round(max(n[2], low), 3)], [c[0], c[1], round(max(c[2], low), 3)]]]])
    return B
if __name__ == "__main__":
    G = [(i, j) for i in range(6) for j in range(4)]
    if "photo" in sys.argv:
        im = Image.new("RGB", (9600, 6400))
        with ThreadPoolExecutor(4) as ex:
            for (i, j), p in ex.map(tile, G): im.paste(p, (i * 1600, j * 1600))
        im.save(os.path.join(RAW, "photo25.jpg"), quality=92); print("luchtfoto", im.size)
    else:
        B = planes() if "vlakken" in sys.argv else {}
        with ThreadPoolExecutor(3) as ex:
            for d in ex.map(area, [(X0 + i * 400, Y1 - (j + 1) * 400, X0 + (i + 1) * 400, Y1 - j * 400) for i, j in G] if not B else []): B.update(d)
        json.dump(B, open(os.path.join(RAW, "bag3d.json"), "w"))
        print("panden", len(B), "met vorm", sum("f" in b for b in B.values()), "vlakken", sum(len(b.get("f", [])) for b in B.values()))
