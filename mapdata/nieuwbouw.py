"""Buildings of Belt-Schutsloot that 3DBAG does not have (too new, or changed since), measured by hand from the official
outline and the aerial photo. A part is four corners with the ridge along the first side, then the height of eaves and
ridge (the same height twice is a flat roof). Used by village.py."""
import math
import numpy as np
K = "NL.IMBAG.Pand.1708100000"
PARTS = {
    "041756": (2019, [([(104.65, -155.0), (106.7, -143.2), (116.0, -144.8), (113.9, -156.6)], 3.2, 8.2), ([(114.5, -153.3), (115.8, -145.8), (119.3, -146.4), (118.0, -153.9)], 3.0, 3.0)]),
    "041757": (2019, [([(87.6, -147.9), (89.6, -136.1), (98.9, -137.7), (96.9, -149.5)], 3.2, 8.2), ([(97.3, -147.0), (98.7, -138.8), (102.0, -139.3), (100.6, -147.6)], 3.0, 3.0)]),
    "041758": (2019, [([(91.2, -124.8), (93.2, -113.0), (102.6, -114.6), (100.5, -126.4)], 3.2, 8.2), ([(94.2, -113.2), (94.8, -109.9), (102.2, -111.1), (101.6, -114.5)], 3.0, 3.0)]),
    "041755": (2019, [([(124.2, -154.6), (126.0, -143.8), (135.4, -145.4), (133.5, -156.1)], 3.2, 8.2), ([(128.4, -144.2), (128.9, -141.1), (135.1, -142.2), (134.5, -145.2)], 2.8, 2.8)]),
    "044558": (2020, [([(-116.4, -88.8), (-107.3, -89.9), (-106.6, -83.6), (-115.6, -82.4)], 2.8, 6.2), ([(-119.4, -86.0), (-116.2, -86.3), (-115.6, -82.4), (-118.9, -81.4)], 2.7, 2.7)]),
    "011696": (1910, [([(-174.4, 9.9), (-170.9, 23.7), (-164.2, 22.0), (-167.7, 8.2)], 2.6, 7.4), ([(-164.4, 17.5), (-161.8, 27.5), (-155.3, 25.8), (-157.9, 15.8)], 2.5, 6.6)]),
    "027201": (1985, [([(147.2, -136.4), (151.4, -120.6), (162.2, -123.4), (158.0, -139.2)], 3.6, 6.2), ([(161.6, -140.6), (164.0, -131.2), (168.7, -132.4), (166.2, -141.8)], 2.6, 4.2)]),
}
def record(year, parts, OX, OY):
    f = []; up = lambda p, h: [p[0] + OX, OY - p[1], h]
    for (a, b, c, d), e, r in parts:
        a, b, c, d = [np.array(p, float) for p in (a, b, c, d)]
        if r - e < .3: f.append(["R", [[up(p, e) for p in (a, b, c, d)]]]); f += [["W", [[up(p, 0), up(q, 0), up(q, e), up(p, e)]]] for p, q in ((a, b), (b, c), (c, d), (d, a))]; continue
        m, n = (a + d) / 2, (b + c) / 2
        f.append(["R", [[up(a, e), up(b, e), up(n, r), up(m, r)]]]); f.append(["R", [[up(d, e), up(c, e), up(n, r), up(m, r)]]])
        f += [["W", [[up(p, 0), up(q, 0), up(q, e), up(p, e)]]] for p, q in ((a, b), (c, d))] + [["W", [[up(p, 0), up(q, 0), up(q, e), up(t, r), up(p, e)]]] for p, q, t in ((b, c, n), (d, a, m))]
    return {"a": {"oorspronkelijkbouwjaar": year, "b3_dak_type": "slanted", "b3_h_maaiveld": 0.0, "b3_h_nok": max(p[2] for p in parts), "b3_bouwlagen": 2, "status": "Pand in gebruik"}, "f": f}
def add(houses, bag, OX, OY):
    """Puts them in the list of houses (one box per main part, for bumping into) and in the list of shapes."""
    for k, (year, parts) in PARTS.items():
        houses[:] = [h for h in houses if h[5] != K + k]; bag[K + k] = record(year, parts, OX, OY)
        for (a, b, c, d), e, r in parts:
            if r - e < .3: continue
            q = np.array([a, b, c, d], float); u = (q[1] - q[0] + q[2] - q[3]) / 2; w = (q[3] - q[0] + q[2] - q[1]) / 2; m = q.mean(0)
            houses.append([round(float(m[0]), 1), round(float(m[1]), 1), round(math.atan2(u[0], u[1]), 3), round(float(np.hypot(*w)), 1), round(float(np.hypot(*u)), 1), K + k])
