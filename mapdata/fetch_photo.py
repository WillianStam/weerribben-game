"""Downloads the open aerial photo (Beeldmateriaal Nederland via PDOK, CC BY 4.0) for the game area, 1 m per pixel."""
import io, os, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); from place import OX, OY, RAW
X0, Y1 = OX - 950, OY + 650; W, HH, S = 2400, 1600, 800
def get(t):
    i, j = t; b = (X0 + i * S, Y1 - (j + 1) * S, X0 + (i + 1) * S, Y1 - j * S)
    q = dict(service="WMS", version="1.3.0", request="GetMap", layers="Actueel_orthoHR", styles="", crs="EPSG:28992", bbox=",".join(map(str, b)), width=S, height=S, format="image/jpeg")
    with urllib.request.urlopen("https://service.pdok.nl/hwh/luchtfotorgb/wms/v1_0?" + urllib.parse.urlencode(q), timeout=40) as r: return t, Image.open(io.BytesIO(r.read())).convert("RGB")
im = Image.new("RGB", (W, HH))
with ThreadPoolExecutor(3) as ex:
    for (i, j), p in ex.map(get, [(i, j) for i in range(3) for j in range(2)]): im.paste(p, (i * S, j * S))
im.save(os.path.join(RAW, "photo.png")); print("luchtfoto", im.size)
