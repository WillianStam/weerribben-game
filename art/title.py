"""Icon and loading page: cuts the drawings in blender/figuren/start (icoon, boot, lucht) to size and draws the reed and the name.
Writes docs/start/*.  python art/title.py"""
import os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); ART = os.path.join(ROOT, "blender", "figuren", "start"); OUT = os.path.join(ROOT, "docs", "start")
os.makedirs(OUT, exist_ok=True); random.seed(7); INK = (24, 20, 18); CREAM = (255, 244, 220)


def cut(name, width):
    """Takes the flat pink away behind a drawing."""
    a = np.asarray(Image.open(os.path.join(ART, name)).convert("RGB")).astype(np.float32); r, g, b = a[..., 0].copy(), a[..., 1].copy(), a[..., 2].copy()
    extra = np.minimum(r, b) - g; full = np.percentile(extra, 95) * .9; alpha = 1 - np.clip((extra - 25) / (full - 25), 0, 1); low = np.maximum(extra, 0)
    a = np.clip(np.dstack([r - low, g, b - low]) / np.maximum(alpha, .15)[..., None], 0, 255); alpha[alpha < .06] = 0
    im = Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), "RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox())
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def reeds(W=1600, H=300, n=7, Q=3):
    """A strip with tufts of reed that joins on to itself, so it can keep sliding past."""
    im = Image.new("RGBA", (W * Q, H * Q)); d = ImageDraw.Draw(im); W *= Q; H *= Q
    def band(p, w0, w1, c):                                                        # a curved blade that gets thinner
        left, right = [], []
        for i, (x, y) in enumerate(p):
            a, b = p[max(i - 1, 0)], p[min(i + 1, len(p) - 1)]; dx, dy = b[0] - a[0], b[1] - a[1]; m = max((dx * dx + dy * dy) ** .5, 1); w = (w0 + (w1 - w0) * i / (len(p) - 1)) / 2
            left.append((x - dy / m * w, y + dx / m * w)); right.append((x + dy / m * w, y - dx / m * w))
        for o in (-W, 0, W): d.polygon([(x + o, y) for x, y in left + right[::-1]], fill=c)
    curve = lambda x, y, vx, vy, g, k=14: [(x + vx * t / k, y + vy * t / k + g * (t / k) ** 2) for t in range(k + 1)]
    for k in range(n):
        mid = (k + random.uniform(.3, .7)) * W / n; tuft = []
        for _ in range(random.randint(5, 8)):
            x, h, lean = mid + random.gauss(0, 34 * Q), H * random.uniform(.5, .82), random.uniform(-90, -10) * Q; stem = curve(x, H, lean, -h, 0); c = random.choice(((74, 116, 44), (104, 142, 50), (52, 92, 46)))
            tuft += [(stem, 8 * Q, 4 * Q, c)]
            for t in (3, 5, 7): a = stem[t]; v = random.choice((-1, 1)) * random.uniform(40, 80) * Q; tuft.append((curve(a[0], a[1], v, -random.uniform(40, 75) * Q, random.uniform(30, 60) * Q), 9 * Q, 1, c))
            e = stem[-1]                                                          # the plume hangs back in the wind
            for q in range(15): t = q / 14; tuft.append((curve(e[0] - t * 34 * Q, e[1] - 26 * Q * (t - t * t * .75), -(26 - 8 * t) * Q, (4 + 6 * t) * Q, 12 * Q, 6), 8 * Q, 2 * Q, ((226, 160, 62), (250, 200, 104), (238, 180, 82))[q % 3]))
        for b in tuft: band(b[0], b[1] + 7 * Q, b[2] + 6 * Q, INK)
        for b in tuft: band(*b)
    return im.resize((W // Q, H // Q), Image.LANCZOS)


def logo():
    font = lambda s: ImageFont.truetype(os.path.join(ROOT, "game", "fonts", "LilitaOne.ttf"), s); im = Image.new("RGBA", (1100, 400)); d = ImageDraw.Draw(im)
    d.text((40, 40), "WEERRIBBEN", font=font(178), fill=CREAM, stroke_width=20, stroke_fill=INK)
    t = Image.new("RGBA", (740, 110)); q = ImageDraw.Draw(t); q.rounded_rectangle((4, 4, 735, 100), 22, fill=(255, 141, 34), outline=INK, width=8); q.text((370, 53), "VOLLE BAK DOOR HET RIET", font=font(56), fill=INK, anchor="mm")
    im.alpha_composite(t, (96, 236)); im = im.rotate(2.2, resample=Image.BICUBIC, expand=True); return im.crop(im.getbbox())

icon = Image.open(os.path.join(ART, "icoon.png")).convert("RGB")
for s in (180, 512): icon.resize((s, s), Image.LANCZOS).save(os.path.join(OUT, f"icoon-{s}.png"), optimize=True)
Image.open(os.path.join(ART, "lucht.png")).convert("RGB").save(os.path.join(OUT, "lucht.jpg"), quality=78, optimize=True, progressive=True)
cut("boot.png", 900).save(os.path.join(OUT, "boot.webp"), quality=84, method=6)
reeds().save(os.path.join(OUT, "riet.webp"), quality=80, method=6)
logo().resize((880, round(logo().height * 880 / logo().width)), Image.LANCZOS).save(os.path.join(OUT, "naam.webp"), quality=88)
print({f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in os.listdir(OUT)})
