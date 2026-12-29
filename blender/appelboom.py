# De appelboom in game/figures/garden.bin: stam en appels van het oude model, takken erbij en een kroon van echte twijgen.
# Draai met de python van Blender (numpy en zstandard), vanuit de projectmap. Kan maar een keer: daarna is de oude kroon weg.
import json, numpy as np, zstandard as z
B, J = 'game/figures/garden.bin', 'game/figures/garden.json'
j = json.load(open(J)); raw = z.ZstdDecompressor().decompress(open(B, 'rb').read(), max_output_size=j['size'])
rng = np.random.default_rng(7)
norm = lambda v: v / max(np.linalg.norm(v), 1e-6)

def pack(P, N, U, C, I):
    f = np.concatenate([np.asarray(a, '<f4').ravel() for a in (P, N, U, C)])
    return f.tobytes() + np.asarray(I, '<u4').tobytes(), len(P), np.asarray(I).size

def apple(f, I, nv):
    assert len(I) > 1500, 'al gedaan'
    P, N, U, C = f[:nv*3].reshape(-1, 3), f[nv*3:nv*6].reshape(-1, 3), f[nv*6:nv*8].reshape(-1, 2), f[nv*8:].reshape(-1, 4)
    green = C[:, 1] > C[:, 0] * 1.08
    skin = P[green & (U[:, 0] > -2)]
    keep = ~green
    t = I[keep[I].all(1)]
    used = np.unique(t); new = np.zeros(nv, int); new[used] = np.arange(len(used))
    P2, N2, U2, C2, I2 = [list(a[used]) for a in (P, N, U, C)] + [list(new[t].ravel())]
    stem = P[keep & (P[:, 1] < 1.35) & (np.abs(P[:, 0]) < 0.15) & (np.abs(P[:, 2]) < 0.15)]
    brown = C[(P[:, 1] < 0.5) & keep][0]
    # Points spread evenly over the old round crown: every one becomes the tip of a branch.
    tips = [skin[0]]
    far = np.linalg.norm(skin - tips[0], axis=1)
    while len(tips) < 120:
        k = far.argmax(); tips.append(skin[k]); far = np.minimum(far, np.linalg.norm(skin - skin[k], axis=1))
    tips = np.array(tips)
    # Seven bare limbs from the fork into the crown.
    for k in range(7):
        a = k / 7 * 2 * np.pi + rng.uniform(-.25, .25)
        p0, p1 = np.array([0, 1.15, 0]), np.array([np.cos(a) * .85, 2.15 + .35 * (k % 2), np.sin(a) * .85])
        d = norm(p1 - p0); s = norm(np.cross(d, [0, 1, 0])); u = np.cross(s, d); b = len(P2)
        for p, w in ((p0, .055), (p1, .018)):
            for q in range(4):
                o = np.cos(q * np.pi / 2) * s + np.sin(q * np.pi / 2) * u
                P2.append(p + o * w); N2.append(o); U2.append([q * .1, p[1]]); C2.append(brown)
        for q in range(4):
            r = (q + 1) % 4; I2 += [b+q, b+r, b+4+q, b+r, b+4+r, b+4+q]
    wood = pack(P2, N2, U2, C2, I2)
    LP, LN, LU, LI = [], [], [], []
    mid = np.array([0, 1.75, 0])
    for n, tip in enumerate(tips):
        out = norm(tip - mid); d = norm(out + rng.normal(0, .28, 3) + np.array([0, .12, 0]))
        long, wide = rng.uniform(.80, 1.05), rng.uniform(.33, .42)
        s = norm(np.cross(d, rng.normal(0, 1, 3))); nn = np.cross(s, d)
        if nn @ out < 0: nn = -nn
        root = tip - d * long * .78; col = .5 * (n % 2); b = len(LP)
        for y, x in ((0, 0), (0, 1), (1, 1), (1, 0)):
            LP.append(root + d * long * y + s * wide * (2 * x - 1)); LN.append(nn); LU.append([col + x * .5, y])
        LI += [b, b+1, b+2, b, b+2, b+3]
    print('stam en appels', len(P2), 'kroon', len(LP))
    return wood, pack(LP, LN, LU, np.ones((len(LP), 4)), LI)

out, heads, at = b'', [], 0
for h in j['meshes']:
    nv, ni = h[3], h[4]; size = nv*48 + ni*4; part = raw[at:at+size]; at += size
    if h[0] == 'apple':
        f = np.frombuffer(part, '<f4', nv*12); I = np.frombuffer(part, '<u4', ni, nv*48).reshape(-1, 3)
        for name, (data, a, b) in zip(('apple', 'crown'), apple(f, I, nv)):
            out += data; heads.append([name, 0, 0, a, b])
    else: out += part; heads.append(h)
j['size'], j['meshes'] = len(out), heads
data = z.ZstdCompressor(level=19).compress(out); open(B, 'wb').write(data); json.dump(j, open(J, 'w'))
print(len(raw), '->', len(out), 'ingepakt', len(data))
