# Maakt game/map/gras.bin: sprietjes van bovenaf, naadloos, in grijs. Tweede naam: een voorbeeld om te bekijken.
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter
S, Q = 512, 3; rng = np.random.default_rng(4)
im = Image.new('L', (S*Q, S*Q), 46); d = ImageDraw.Draw(im)
n = 9000
for k in range(n):
    # From the dark ones at the bottom to the light ones on top; every blade is a bent sliver, most of them lean one way.
    t = k / n; x, y = rng.uniform(0, S*Q, 2); a = rng.normal(-1.9, .75); L = rng.uniform(20, 46) * Q * (.7 + .3*t); w = rng.uniform(1.5, 3.0) * Q; b = rng.normal(0, .55)
    c0 = 40 + 105*t + rng.normal(0, 16)
    pts = []; ang = a; px, py = x, y
    for s in range(6): pts.append((px, py, w * (1 - s/5.4))); px += np.cos(ang)*L/5; py += np.sin(ang)*L/5; ang += b/5
    for dx in (-S*Q, 0, S*Q):
        for dy in (-S*Q, 0, S*Q):
            if not (-L < x+dx < S*Q+L and -L < y+dy < S*Q+L): continue
            for s in range(5):
                (x0, y0, w0), (x1, y1, w1) = pts[s], pts[s+1]; q = np.arctan2(y1-y0, x1-x0) + np.pi/2; cx, cy = np.cos(q), np.sin(q)
                light = int(np.clip(c0 * (.62 + .13*s), 0, 255))
                d.polygon([(x0+dx+cx*w0, y0+dy+cy*w0), (x1+dx+cx*w1, y1+dy+cy*w1), (x1+dx, y1+dy), (x0+dx, y0+dy)], fill=light)
                d.polygon([(x0+dx, y0+dy), (x1+dx, y1+dy), (x1+dx-cx*w1, y1+dy-cy*w1), (x0+dx-cx*w0, y0+dy-cy*w0)], fill=int(light*.80))
im = im.resize((S, S), Image.LANCZOS); a = np.asarray(im).astype(float)
a = np.clip((a - np.percentile(a, 1)) / (np.percentile(a, 99.5) - np.percentile(a, 1)), 0, 1)
print('gemiddeld', a.mean().round(3)); im = Image.fromarray((a*255).astype('uint8')); im.save(sys.argv[1], 'WEBP', quality=80, method=6); print(os.path.getsize(sys.argv[1]))
im.resize((900, 900)).save(sys.argv[2])
