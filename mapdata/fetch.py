"""Downloads open map data (BRT TOP10NL and BGT, Kadaster/PDOK) for the area around Belt-Schutsloot."""
import json, os, sys, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
RD = "http://www.opengis.net/def/crs/EPSG/0/28992"
BOX = (198800, 518700, 202800, 522300)
HERE = os.path.dirname(os.path.abspath(__file__))
T, B = "https://api.pdok.nl/brt/top10nl/ogc/v1", "https://api.pdok.nl/lv/bgt/ogc/v1"
JOBS = [(T, "waterdeel_vlak"), (T, "waterdeel_lijn"), (T, "terrein_vlak"), (T, "wegdeel_hartlijn"), (T, "wegdeel_vlak"), (T, "gebouw_vlak"), (T, "plaats_punt"),
        (T, "functioneel_gebied_punt"), (T, "geografisch_gebied_vlak"), (T, "geografisch_gebied_punt"), (T, "inrichtingselement_punt"), (B, "overbruggingsdeel"), (B, "pand"), (B, "waterdeel"), (B, "overigbouwwerk"), (B, "vegetatieobject_punt"),
        (B, "scheiding_lijn"), (B, "scheiding_vlak"), (B, "overigescheiding"), (B, "kunstwerkdeel_lijn"), (B, "kunstwerkdeel_punt"), (B, "kunstwerkdeel_vlak"), (B, "wegdeel"), (B, "waterinrichtingselement_lijn"), (B, "waterinrichtingselement_punt"), (B, "bord"), (B, "mast"), (B, "paal"), (B, "straatmeubilair"), (B, "openbareruimtelabel"), (B, "begroeidterreindeel"), (B, "onbegroeidterreindeel")]
def get(job):
    base, name = job; out = []
    q = dict(f="json", limit=1000, crs=RD, bbox=",".join(map(str, BOX))); q["bbox-crs"] = RD
    url = f"{base}/collections/{name}/items?" + urllib.parse.urlencode(q)
    try:
        while url:
            with urllib.request.urlopen(url, timeout=40) as r: d = json.load(r)
            out += d["features"]; url = next((l["href"] for l in d.get("links", []) if l["rel"] == "next"), None)
    except Exception as e: return f"{name}: FOUT {e} na {len(out)}"
    json.dump(out, open(os.path.join(HERE, "raw", ("bgt_" if base == B else "") + name + ".json"), "w"))
    return f"{name}: {len(out)} {json.dumps(out[0]['properties'], ensure_ascii=False)[:420] if out else ''}"
if __name__ == "__main__":
    with ThreadPoolExecutor(5) as ex:
        for r in ex.map(get, [j for j in JOBS if len(sys.argv) < 2 or j[1] in sys.argv[1:]]): print(r)
