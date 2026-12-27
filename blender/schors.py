"""Bark: long furrows along the trunk that split and join, plates between them, lichen here and there. Tiles both ways."""
import numpy as np


def _noise(n, fx, fy, rng):
    g = rng.random((fy, fx)); y = np.arange(n) * fy / n; x = np.arange(n) * fx / n
    y0 = y.astype(int); x0 = x.astype(int); v = y - y0; u = x - x0; v = (v * v * (3 - 2 * v))[:, None]; u = (u * u * (3 - 2 * u))[None]
    a = lambda dy, dx: g[np.ix_((y0 + dy) % fy, (x0 + dx) % fx)]
    return (a(0, 0) * (1 - u) + a(0, 1) * u) * (1 - v) + (a(1, 0) * (1 - u) + a(1, 1) * u) * v


def bark(n, seed=5):
    r = np.random.default_rng(seed); x = np.arange(n)[None] / n
    warp = (_noise(n, 5, 4, r) - .5) * .12 + (_noise(n, 11, 9, r) - .5) * .07
    # Furrows: the dark valleys of a wavy row of ridges, deeper in some places than in others.
    ridge = np.abs(np.sin((x + warp) * np.pi * 9)); deep = .35 + .65 * _noise(n, 8, 5, r)
    furrow = np.clip(ridge * 1.9, 0, 1) ** .8 * deep + (1 - deep)
    # Cracks across the plates, no longer than one plate.
    cross = np.abs(((np.arange(n)[:, None] / n + (_noise(n, 9, 3, r) - .5) * .10) * 7) % 1 - .5) * 2; crack = 1 - .45 * np.clip(1 - cross * 9, 0, 1) * (_noise(n, 9, 7, r) > .5)
    grain = .80 + .40 * (_noise(n, 90, 10, r) * .6 + _noise(n, 40, 24, r) * .4)
    tone = (.30 + .70 * furrow) * crack * grain * (.86 + .28 * _noise(n, 3, 3, r))
    c = np.array([.33, .275, .215])[None, None] * tone[..., None]
    moss = np.clip(_noise(n, 6, 6, r) * _noise(n, 23, 23, r) * 3.2 - 1.25, 0, 1)[..., None] * .55
    return c * (1 - moss) + np.array([.29, .32, .19]) * moss * (.7 + .5 * tone[..., None])
