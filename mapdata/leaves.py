"""Paints the leaf clusters for the trees: two tones side by side, see-through around the leaves. Writes game/map/leaf_*.bin (PNG)."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "map"); S = 512
def tile(rng, kind, base):
    solid = Image.new("RGB", (S, S), tuple(int(v * 200) for v in base)); mask = Image.new("L", (S, S), 0); dc, dm = ImageDraw.Draw(solid), ImageDraw.Draw(mask)
    n, l, w = ((46, 118, .40) if kind == "alder" else (64, 170, .11))
    dm.line([(6, S / 2), (S * .9, S / 2)], fill=255, width=7)
    for i in range(n):
        t = (i + .5) / n; x = S * (.10 + .74 * t); side = 1 if i % 2 else -1; r = abs(rng.normal(0, .26 if kind == "alder" else .20)) * S * math.sin(math.pi * (.15 + .75 * t)); y = S / 2 + side * r
        a = side * rng.uniform(.3, 1.2) if kind == "alder" else side * rng.uniform(.1, .75); L = l * rng.uniform(.7, 1.1); u = np.array([math.cos(a), math.sin(a)]); v = np.array([-u[1], u[0]]); p = np.array([x, y])
        out = [p + u * L * s + v * L * w * math.sin(math.pi * s ** .8) * q for q, ss in ((1, np.linspace(0, 1, 9)), (-1, np.linspace(1, 0, 9))) for s in ss]
        lit = rng.uniform(.62, 1.22) * (.72 + .4 * t); c = tuple(int(min(255, 255 * b * lit * g)) for b, g in zip(base, rng.uniform(.93, 1.07, 3))); pts = [tuple(q) for q in out]
        dc.polygon(pts, fill=c); dm.polygon(pts, fill=255); dc.line([tuple(p), tuple(p + u * L * .92)], fill=tuple(min(255, int(k * 1.25)) for k in c), width=3)
        dc.polygon(pts[:9] + [tuple(p + u * L), tuple(p)], fill=tuple(int(k * .84) for k in c))
    return solid, mask
for kind, tones in (("alder", ((.20, .33, .11), (.33, .44, .15))), ("willow", ((.36, .47, .22), (.52, .58, .32)))):
    rng = np.random.default_rng(5); im = Image.new("RGBA", (256, 128))
    for k, b in enumerate(tones): s, m = tile(rng, kind, b); s = s.filter(ImageFilter.GaussianBlur(1)).resize((128, 128), Image.LANCZOS); s.putalpha(m.resize((128, 128), Image.LANCZOS)); im.paste(s, (128 * k, 0))
    im.save(os.path.join(OUT, f"leaf_{kind}.png"), optimize=True); os.replace(os.path.join(OUT, f"leaf_{kind}.png"), os.path.join(OUT, f"leaf_{kind}.bin"))
