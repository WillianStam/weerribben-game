"""Icon and loading page: puts the figures of game/tests/title_art.gd in a sunset. Writes docs/start/*.
Run after title_art.gd:  python art/title.py"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); FIG = os.path.join(ROOT, "blender", "preview"); OUT = os.path.join(ROOT, "docs", "start")
os.makedirs(OUT, exist_ok=True); random.seed(4); INK = (24, 38, 44); CREAM = (255, 244, 220)


def mix(stops, t):
    for (a, c), (b, d) in zip(stops, stops[1:]):
        if t <= b: k = (t - a) / (b - a); return tuple(c[i] + (d[i] - c[i]) * k for i in range(3))
    return stops[-1][1]


def grad(w, h, stops): return Image.fromarray(np.array([mix(stops, y / (h - 1)) for y in range(h)], np.uint8)[:, None, :].repeat(w, 1), "RGB")


def figure(name, width, sat=1.12, bright=1.12):
    im = Image.open(os.path.join(FIG, f"art_{name}.png")).convert("RGBA"); im = im.crop(im.getbbox())
    a = im.getchannel("A"); rgb = ImageEnhance.Color(ImageEnhance.Brightness(im.convert("RGB")).enhance(bright)).enhance(sat); rgb.putalpha(a)
    return rgb.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def sticker(im, ink, glow=0, glow_c=CREAM):
    """A dark edge around the figure, and a light one around that."""
    p = ink + glow + 4; big = Image.new("RGBA", (im.width + 2 * p, im.height + 2 * p)); big.paste(im, (p, p)); a = big.getchannel("A"); out = Image.new("RGBA", big.size)
    def edge(r, c):
        m = a.filter(ImageFilter.GaussianBlur(r * .5)).point(lambda v: min(255, max(0, (v - 6) * 9))); l = Image.new("RGBA", big.size, c + (255,)); l.putalpha(m); return l
    if glow: out.alpha_composite(edge(ink + glow, glow_c))
    out.alpha_composite(edge(ink, INK)); out.alpha_composite(big); return out


def rays(im, cx, cy, n, c, alpha, turn=0.0):
    l = Image.new("RGBA", im.size); d = ImageDraw.Draw(l); R = max(im.size) * 1.6
    for k in range(n):
        a = turn + k * math.tau / n; b = a + math.pi / n; d.polygon([(cx, cy), (cx + R * math.cos(a), cy + R * math.sin(a)), (cx + R * math.cos(b), cy + R * math.sin(b))], fill=c + (alpha,))
    im.alpha_composite(l)


def reed(d, x, y, h, lean, c, k=1.0, plume=(96, 52, 34)):
    p = [(x + lean * h * (t / 9) ** 2, y - h * t / 9) for t in range(10)]
    d.line(p, fill=c, width=max(1, round(3.2 * k)), joint="curve")
    for s, t in ((-1, 4), (1, 6), (-1, 7)):
        a = p[t]; L = h * .30; d.polygon([a, (a[0] + s * L * .75, a[1] - L * .55), (a[0] + 2 * k, a[1] + 7 * k)], fill=c)
    e = p[-1]; d.polygon([(e[0] - 6 * k, e[1] + 6 * k), (e[0] + lean * 26 * k, e[1] - 40 * k), (e[0] + 7 * k, e[1] + 4 * k)], fill=plume)


SKY = [(0, (52, 30, 82)), (.28, (150, 48, 104)), (.52, (238, 92, 74)), (.76, (255, 158, 66)), (1, (255, 214, 120))]


def icon(S=1024):
    im = grad(S, S, SKY).convert("RGBA"); cx, cy = S * .52, S * .47
    rays(im, cx, cy, 12, (255, 226, 140), 52, .13)
    l = Image.new("RGBA", im.size); ImageDraw.Draw(l).ellipse((cx - S * .37, cy - S * .37, cx + S * .37, cy + S * .37), fill=(255, 226, 130, 255)); im.alpha_composite(l)
    d = ImageDraw.Draw(im)
    for k in range(16): x = S * (.0 + .068 * k) + random.uniform(-10, 10); reed(d, x, S * .86, S * random.uniform(.20, .36) * (1.25 if k < 4 or k > 11 else .7), random.uniform(-.14, .14), (58, 44, 60), 3.0, (92, 40, 52))
    f = Image.open(os.path.join(FIG, "art_kop.png")).convert("RGBA"); s = 1400
    f = f.crop((150, 130, 1400, 1380)); a = f.getchannel("A"); f = ImageEnhance.Color(ImageEnhance.Brightness(f.convert("RGB")).enhance(1.22)).enhance(1.14); f.putalpha(a)
    f = f.resize((round(S * 1.22),) * 2, Image.LANCZOS); f = sticker(f, 16, 0); im.paste(f, (round(S * .075), round(S * -.02)), f)
    # A bow wave closes the picture at the bottom.
    for c, y0, amp, ph in (((20, 92, 108), .845, .022, .3), ((36, 140, 146), .885, .020, 1.7), ((236, 250, 244), .935, .014, 2.6), ((28, 118, 130), .955, .014, 2.6)):
        d.polygon([(0, S)] + [(x, S * (y0 + amp * math.sin(x / S * 13 + ph))) for x in range(0, S + 8, 8)] + [(S, S)], fill=c)
    for k in range(26): x, y = random.uniform(0, S), S * random.uniform(.76, .90); r = random.uniform(4, 15); d.ellipse((x - r, y - r, x + r, y + r), fill=(240, 252, 248))
    return im.convert("RGB")


def background(W=1920, H=1080):
    hz = round(H * .60); im = Image.new("RGB", (W, H)); im.paste(grad(W, hz, SKY), (0, 0)); im = im.convert("RGBA"); cx, cy = W * .5, hz - 90
    rays(im, cx, cy, 16, (255, 220, 140), 26, .1)
    g = Image.new("RGBA", im.size); ImageDraw.Draw(g).ellipse((cx - 330, cy - 330, cx + 330, cy + 330), fill=(255, 210, 120, 120)); im.alpha_composite(g.filter(ImageFilter.GaussianBlur(70)))
    d = ImageDraw.Draw(im); d.ellipse((cx - 215, cy - 215, cx + 215, cy + 215), fill=(255, 236, 160))
    for k in range(26):                                                            # long clouds
        x, y, w = random.uniform(-100, W), random.uniform(40, hz - 210), random.uniform(120, 420); l = mix([(0, (190, 84, 120)), (1, (255, 190, 120))], y / hz)
        for q in range(3): d.rounded_rectangle((x + q * w * .16, y + q * 9, x + w * (1 - q * .10), y + q * 9 + 10), 5, fill=tuple(int(v) for v in l))
    far = (122, 56, 84); near = (74, 40, 66)
    def roof(x, w, h, c): d.polygon([(x - w * .1, hz), (x - w * .1, hz - h * .45), (x + w * .18, hz - h), (x + w * .82, hz - h), (x + w * 1.1, hz - h * .45), (x + w * 1.1, hz)], fill=c); d.rectangle((x + w * .3, hz - h * 1.22, x + w * .38, hz - h), fill=c)
    for k in range(60): x = random.uniform(0, W); r = random.uniform(16, 46); d.ellipse((x - r, hz - r * 1.7, x + r, hz + 8), fill=far)
    for x, w, h in ((120, 150, 90), (330, 120, 74), (520, 170, 100), (1240, 160, 92), (1450, 130, 78), (1640, 190, 108)): roof(x, w, h, near)
    d.polygon([(760, hz), (768, hz - 150), (764, hz - 160), (784, hz - 235), (804, hz - 160), (800, hz - 150), (808, hz)], fill=near)            # the tower of Beulake
    mx, my = 1130, hz - 150; d.polygon([(mx - 34, hz), (mx - 20, my), (mx + 20, my), (mx + 34, hz)], fill=near)
    for a in (.5, .5 + math.pi / 2, .5 + math.pi, .5 + 1.5 * math.pi): u = (math.cos(a), math.sin(a)); v = (-u[1], u[0]); d.polygon([(mx, my), (mx + u[0] * 112, my + u[1] * 112), (mx + u[0] * 112 + v[0] * 22, my + u[1] * 112 + v[1] * 22), (mx + u[0] * 26 + v[0] * 22, my + u[1] * 26 + v[1] * 22)], fill=near)
    im.paste(grad(W, H - hz, [(0, (250, 158, 92)), (.16, (196, 98, 100)), (.5, (66, 74, 108)), (1, (16, 48, 66))]), (0, hz)); d = ImageDraw.Draw(im)
    for k in range(420):
        t = random.random() ** 1.5; y = hz + 4 + t * (H - hz); spread = 90 + t * 700; x = random.gauss(cx, spread * .55); w = 12 + t * 120 * random.random(); bright = abs(x - cx) < spread * .5
        d.rounded_rectangle((x - w, y, x + w, y + 2 + t * 5), 3, fill=(255, 222, 140) if bright else tuple(int(v) for v in mix([(0, (230, 130, 104)), (1, (34, 86, 104))], t)))
    return im.convert("RGB")


def reeds(W=1920, H=420):
    im = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(im)
    for layer, c, pl in ((0, (46, 50, 62), (98, 48, 52)), (1, (22, 34, 42), (66, 34, 38))):
        for k in range(150):
            u = random.random(); x = u * W; side = abs(u - .5) * 2; h = H * (.16 + .66 * side ** 1.7) * random.uniform(.7, 1.05) * (1 if layer else 1.12); reed(d, x, H + 6, h, random.uniform(-.12, .16), c, 1.5, pl)
    d.rectangle((0, H - 14, W, H), fill=(22, 34, 42)); return im


def spray(im, x, y, n, w):
    d = ImageDraw.Draw(im)
    for k in range(n):
        a = random.uniform(-.1, 1); r = random.uniform(2, 11) * (1 - .4 * a); px, py = x + random.gauss(0, w), y - a * w * random.uniform(.1, .9); d.ellipse((px - r, py - r, px + r, py + r), fill=(255, 246, 226, random.randint(150, 255)))


def logo():
    font = lambda s: ImageFont.truetype(os.path.join(ROOT, "game", "fonts", "LilitaOne.ttf"), s); im = Image.new("RGBA", (1100, 400)); d = ImageDraw.Draw(im)
    d.text((40, 40), "WEERRIBBEN", font=font(178), fill=CREAM, stroke_width=20, stroke_fill=INK)
    t = Image.new("RGBA", (740, 110)); q = ImageDraw.Draw(t); q.rounded_rectangle((4, 4, 735, 100), 22, fill=(255, 141, 34), outline=INK, width=8); q.text((370, 53), "VOLLE BAK DOOR HET RIET", font=font(56), fill=INK, anchor="mm")
    im.alpha_composite(t, (96, 236)); im = im.rotate(2.2, resample=Image.BICUBIC, expand=True); return im.crop(im.getbbox())


ic = icon(); ic.resize((180, 180), Image.LANCZOS).save(os.path.join(OUT, "icoon-180.png")); ic.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "icoon-512.png"))
background().save(os.path.join(OUT, "lucht.jpg"), quality=80, optimize=True, progressive=True)
reeds().save(os.path.join(OUT, "riet.webp"), quality=70)
b = sticker(figure("sprong", 900), 9); c = Image.new("RGBA", (b.width + 60, b.height + 130)); c.paste(b, (30, 0), b); spray(c, 640, b.height + 60, 130, 150); c.save(os.path.join(OUT, "boot.webp"), quality=82)
sticker(figure("politie", 420, bright=.86), 7).save(os.path.join(OUT, "politie.webp"), quality=78); sticker(figure("berta", 330), 6).save(os.path.join(OUT, "berta.webp"), quality=78)
logo().resize((880, round(logo().height * 880 / logo().width)), Image.LANCZOS).save(os.path.join(OUT, "naam.webp"), quality=88)
print({f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in os.listdir(OUT)})
