"""Food on a hot grid: a loop of sizzling, and the hiss of beer on the coals."""
import os, wave
import numpy as np
SR = 22050
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
rng = np.random.default_rng(8)


def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4) / (1 + (q / hi) ** 4)
    return np.fft.irfft(f, len(x))


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(HERE, name + ".wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())


# Everything wraps round, so the loop has no seam.
n = int(3.0 * SR); t = np.arange(n) / SR
slow = 1 + 0.25 * np.sin(2 * np.pi * t / 3.0 * 2) + 0.15 * np.sin(2 * np.pi * t / 3.0 * 5 + 1)
x = 0.30 * band(rng.normal(size=n), 2600, 8200) * slow
for _ in range(330):
    k = int(rng.integers(n)); m = int(rng.uniform(0.002, 0.012) * SR)
    y = rng.normal(size=m) * np.exp(-np.arange(m) / m * 5) * rng.uniform(0.3, 1.6)
    np.add.at(x, (k + np.arange(m)) % n, band(np.pad(y, (0, 64)), 1500, 7000)[:m])
save("braden", x, 0.42)

n = int(1.1 * SR); t = np.arange(n) / SR
x = band(rng.normal(size=n), 1800, 7500) * np.clip(t / 0.015, 0, 1) * np.exp(-t * 4.2) * (1 + 0.5 * band(rng.normal(size=n), 6, 30) * 8)
x[-2000:] *= np.linspace(1, 0, 2000)
save("sis", x, 0.55)
