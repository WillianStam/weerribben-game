"""Cuts the drawn character sheets (three poses on a flat colour) into separate see-through figures.

python figures/cut.py   reads blender/figuren/<who>.png, writes
game/ui/figuren/<who>_<0..2>.webp and game/ui/<who>.jpg
python figures/cut.py faces   only the small faces
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
HIGH = 560          # height of a figure in the game
# Middle and size of the head in the first figure, and the colour behind it on the small pictures.
FACE = {"geert": (306, 158, 310, "#5f9c90"), "truus": (252, 148, 300, "#f0c069"), "rinus": (220, 150, 300, "#7cc0dc"), "wouter": (160, 140, 280, "#a3b6d8"),
        "siem": (236, 150, 310, "#93a56c"), "loes": (204, 142, 280, "#cfdcec"), "barones": (222, 154, 300, "#dcbf7c"), "schipper": (238, 150, 300, "#1d3d46"),
        "harm": (262, 150, 260, "#a5bf72"), "berta": (248, 166, 340, "#93c9e6"), "wim": (324, 168, 320, "#7c74a4"), "gijs": (300, 156, 310, "#f0a877"),
        "oma": (212, 160, 300, "#f4cd86"), "riet": (250, 150, 300, "#e8c98a"), "jij": (202, 150, 290, "#9ad0ca"), "jij2": (200, 144, 290, "#9ad0ca"),
        "sproet": (122, 88, 220, "#8fc7b8"), "lange": (128, 98, 220, "#e9b98c"), "krullie": (118, 118, 250, "#a8cbe0"), "slof": (128, 118, 250, "#f0c98a"), "bolle": (190, 112, 250, "#93cfd0")}


def face(who):
    x, y, d, c = FACE[who]
    im = Image.open(ROOT / f"game/ui/figuren/{who}_0.webp")
    back = Image.new("RGB", (d, d), c)
    back.paste(im, (d // 2 - x, d // 2 - y), im)
    back.resize((192, 192), Image.LANCZOS).save(ROOT / f"game/ui/{who}.jpg", quality=88)


if sys.argv[1:] == ["faces"]:
    for who in FACE: face(who)
    sys.exit()
for f in sorted((ROOT / "blender/figuren").glob("*.png")):
    who = f.stem
    if len(sys.argv) > 1 and who not in sys.argv[1:]: continue
    a = np.asarray(Image.open(f).convert("RGB")).astype(np.float32)
    h, w, _ = a.shape
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = np.median(a[:40, :40, 0]) > 128
    # How much of the background colour is in each dot.
    extra = np.minimum(r, b) - g if pink else g - np.maximum(r, b)
    full = np.percentile(extra, 99) * 0.9
    alpha = 1.0 - np.clip((extra - 25) / (full - 25), 0, 1)
    # Take the background's share out of the edges.
    if pink:
        low = np.maximum(extra, 0)
        a[..., 0] -= low; a[..., 2] -= low
    else: a[..., 1] = np.minimum(g, np.maximum(r, b))
    a = np.clip(a / np.maximum(alpha, 0.15)[..., None], 0, 255)
    solid = alpha > 0.5
    lab, n = nd.label(solid)
    size = nd.sum(solid, lab, range(1, n + 1))
    big = np.argsort(size)[::-1][:3] + 1
    mid = [nd.center_of_mass(lab == k)[1] for k in big]
    ok = size[big[2] - 1] > size[big[0] - 1] * 0.4
    if ok:
        order = np.argsort(mid)
        near = np.stack([nd.distance_transform_edt(lab != big[k]) for k in order])
        own = np.argmin(near, 0)
    else:
        # Two of them touch: cut at the emptiest column near a third.
        fill = solid.sum(0)
        cuts = [int(w * t - 80 + np.argmin(fill[int(w * t) - 80:int(w * t) + 80])) for t in (1 / 3, 2 / 3)]
        own = np.digitize(np.broadcast_to(np.arange(w), (h, w)), cuts)
    print(who, "roze" if pink else "groen", "los" if ok else "raakt", a.shape)
    for i in range(3):
        m = np.where(own == i, alpha, 0)
        m[m < 0.06] = 0
        xs = np.where(m.max(0) > 0.3)[0]; ys = np.where(m.max(1) > 0.3)[0]
        x0, x1, y0 = max(xs[0] - 2, 0), xs[-1] + 3, max(ys[0] - 2, 0)
        im = Image.fromarray(np.dstack([a, m * 255]).astype(np.uint8)[y0:, x0:x1], "RGBA")
        k = HIGH / h
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        im.save(ROOT / f"game/ui/figuren/{who}_{i}.webp", quality=88, method=6)
    face(who)
