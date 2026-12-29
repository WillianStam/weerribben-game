# De was aan de lijn (naar game/figures/garden.bin): palen en lijnen van het oude model, met echte kleren eraan.
# Draai met de python van Blender (numpy en zstandard), vanuit de projectmap. Mag vaker: het model wordt vervangen.
import json, numpy as np, zstandard as z
def load(b, size): return z.ZstdDecompressor().decompress(open(b, 'rb').read(), max_output_size=size)
B, J = 'game/figures/garden.bin', 'game/figures/garden.json'
P, N, U, C, I = [], [], [], [], []
v = json.load(open('game/map/village.json')); raw = load('game/map/village.bin', v['size']); at = 0
for n, _, _, nv, ni in v['meshes']:
    if n == 'laundry':
        f = np.frombuffer(raw, '<f4', nv*12, at); i = np.frombuffer(raw, '<u4', ni, at + nv*48).reshape(-1, 3)
        p, nn, u, c = f[:nv*3].reshape(-1, 3), f[nv*3:nv*6].reshape(-1, 3), f[nv*6:nv*8].reshape(-1, 2), f[nv*8:].reshape(-1, 4)
        frame = (np.abs(c[:, 0] - .459) < .01) | (np.abs(c[:, :3] - .8).max(1) < .01)
        t = i[frame[i].all(1)]; used = np.unique(t); new = np.zeros(nv, int); new[used] = np.arange(len(used))
        for a, b in ((P, p), (N, nn), (U, u), (C, c)): a.extend(list(b[used]))
        I.extend(new[t].ravel())
    at += nv*48 + ni*4
CLOTH = 22 / 25.5
TOP = 1.865
def panel(z, corners, tint, pattern=0, parts=3):
    """corners: top left, top right, bottom right, bottom left; x from the middle of the line, y down from it."""
    a, b, c, d = [np.array(q, float) for q in corners]
    for face in (1,):
        s = len(P)
        for k in range(parts + 1):
            w = k / parts
            for q in (a + (d - a) * w, b + (c - b) * w):
                P.append([q[0], TOP - q[1], z]); N.append([0, .15, face]); U.append([pattern * 10 + 5 + q[0], q[1]]); C.append([*tint, CLOTH])
        for k in range(parts):
            q = s + k * 2
            tri = [q, q+1, q+2, q+1, q+3, q+2]
            I.extend(tri if face == 1 else tri[::-1])
def peg(z, x):
    s = len(P)
    for dz in (-.02, .02):
        for x0, y0 in ((-.012, -.03), (.012, -.03), (.012, .07), (-.012, .07)):
            P.append([x + x0, TOP - y0, z + dz]); N.append([0, 0, np.sign(dz)]); U.append([0, 0]); C.append([.80, .62, .38, 1.0])
    for a in ((0, 1, 2, 0, 2, 3), (4, 6, 5, 4, 7, 6)): I.extend([s + q for q in a])
def trousers(z, x, wide, long, tint, pattern=0, waist=.24):
    h = wide / 2
    panel(z, ((x-h, 0), (x+h, 0), (x+h*1.08, waist), (x-h*1.08, waist)), tint, pattern, 1)
    for s in (-1, 1):
        q = ((x+s*h*1.08, waist), (x+s*.012, waist), (x+s*h*.42, long), (x+s*h*1.16, long))
        panel(z, q if s < 0 else (q[1], q[0], q[3], q[2]), tint, pattern)
    peg(z, x-h*.8); peg(z, x+h*.8)
def shirt(z, x, wide, long, arm, tint, pattern=0):
    # Hung by the hem, as it should be: the sleeves dangle.
    h = wide / 2
    panel(z, ((x-h, 0), (x+h, 0), (x+h*.96, long), (x-h*.96, long)), tint, pattern)
    for s in (-1, 1):
        q = ((x+s*h*.97, long-.20), (x+s*h*.97, long), (x+s*h*1.22, long+arm), (x+s*h*1.55, long+arm-.05))
        panel(z, q if s > 0 else (q[1], q[0], q[3], q[2]), tint, pattern)
    peg(z, x-h*.85); peg(z, x+h*.85)
def sock(z, x, long, tint, pattern=0):
    panel(z, ((x-.045, 0), (x+.045, 0), (x+.045, long), (x-.045, long)), tint, pattern, 2)
    panel(z, ((x-.045, long), (x+.045, long), (x+.15, long+.09), (x-.02, long+.09)), tint, pattern, 1)
    peg(z, x)
A, D = -.28, .36
shirt(A, -1.42, .52, .62, .42, [.74, .16, .13], 1)                               # the checked shirt
# Grandma's underpants. Everybody knows them.
panel(A, ((-.92, 0), (-.18, 0), (-.13, .34), (-.97, .34)), [.93, .90, .86], 3, 2)
panel(A, ((-.97, .34), (-.58, .34), (-.66, .52), (-.95, .52)), [.93, .90, .86], 3, 1)
panel(A, ((-.52, .34), (-.13, .34), (-.15, .52), (-.44, .52)), [.93, .90, .86], 3, 1)
peg(A, -.86); peg(A, -.55); peg(A, -.24)
for k, (t, q) in enumerate((([.90, .74, .25], 2), ([.90, .74, .25], 2), ([.34, .47, .32], 0), ([.62, .60, .58], 2))): sock(A, .06 + .17 * k, .30, t, q)
trousers(A, 1.27, .44, .98, [.21, .33, .52], 4)                                  # jeans
# On the other line: red long johns with sleeves, a towel, a sheet.
trousers(D, -1.45, .40, 1.05, [.70, .17, .14], 0, .30)
panel(D, ((-1.05, 0), (-.62, 0), (-.62, .74), (-1.05, .74)), [.93, .80, .42], 2); peg(D, -1.02); peg(D, -.65)
panel(D, ((-.45, 0), (.55, 0), (.55, .86), (-.45, .86)), [.90, .90, .92], 0); peg(D, -.42); peg(D, .05); peg(D, .52)
shirt(D, 1.12, .42, .50, .16, [.25, .45, .40], 0)
trousers(D, 1.66, .30, .36, [.24, .38, .62], 2, .16)

j = json.load(open(J)); raw = load(B, j['size']); out, heads, at = b'', [], 0
for h in j['meshes']:
    size = h[3]*48 + h[4]*4
    if h[0] != 'laundry': out += raw[at:at+size]; heads.append(h)
    at += size
out += np.concatenate([np.asarray(a, '<f4').ravel() for a in (P, N, U, C)]).tobytes() + np.asarray(I, '<u4').tobytes()
heads.append(['laundry', 0, 0, len(P), len(I)])
j['size'], j['meshes'] = len(out), heads
data = z.ZstdCompressor(level=19).compress(out); open(B, 'wb').write(data); json.dump(j, open(J, 'w'))
print('hoekpunten', len(P), 'driehoeken', len(I)//3, 'ingepakt', len(data))
