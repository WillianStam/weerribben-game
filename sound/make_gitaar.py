"""The guitar at the fire: one plucked string, one dull one, a hand on the wood, a clap, and five vowels to sing with.
The game plays them higher and lower (gitaar.gd), so every note comes from the same string: C4, and G3 for the voices."""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
rng = np.random.default_rng(5)

def save(name, x, peak):
    x = x - x.mean(); x = x / np.abs(x).max() * peak; x[-400:] *= np.linspace(1, 0, 400)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, "%.2f s" % (len(x) / SR))

def pluck(f, sec, damp, bright):
    """Karplus-Strong: a burst of noise that goes round and round in a string."""
    n = int(sec * SR); size = SR / f; whole = int(size - 0.5); part = size - 0.5 - whole
    s = rng.uniform(-1, 1, whole + 2)
    for _ in range(bright): s = 0.5 * (s + np.roll(s, 1))
    s -= np.roll(s, int(whole * 0.18)) * 0.8                                 # where on the string you pluck it
    x = np.zeros(n); x[:whole + 2] = s
    for i in range(whole + 2, n): x[i] = damp * 0.5 * ((1 - part) * (x[i - whole] + x[i - whole - 1]) + part * (x[i - whole - 1] + x[i - whole - 2]))
    return x

def body(x):
    """The box: a few notes of its own, softly."""
    t = np.arange(int(0.12 * SR)) / SR; h = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((104, .5, 30), (205, .7, 34), (390, .4, 46), (610, .25, 60)))
    y = np.convolve(x, h)[:len(x)]; return x / np.abs(x).max() + 0.55 * y / np.abs(y).max()

t = np.arange(int(1.5 * SR)) / SR
x = body(pluck(261.63, 1.5, 0.9965, 2)); save("snaar", x * np.exp(-t * 1.1), 0.75)
t = np.arange(int(0.22 * SR)) / SR; save("snaar_dof", body(pluck(196.0, 0.22, 0.93, 3)) * np.exp(-t * 16), 0.6)
t = np.arange(int(0.26 * SR)) / SR; save("hout", np.sin(2 * np.pi * (92 * t + 2.2 * (1 - np.exp(-t * 40)))) * np.exp(-t * 20) + 0.16 * rng.normal(0, 1, len(t)) * np.exp(-t * 120), 0.7)
n = int(0.20 * SR); t = np.arange(n) / SR; x = np.zeros(n)
for at in (0.0, 0.009, 0.021): k = int(at * SR); x[k:] += rng.normal(0, 1, n - k) * np.exp(-t[:n - k] * (150 if at < 0.02 else 34))
f = np.fft.rfftfreq(n, 1 / SR); save("klap", np.fft.irfft(np.fft.rfft(x) / (1 + (700 / np.maximum(f, 1)) ** 4) / (1 + (f / 3800) ** 4), n), 0.6)
for name, form in {"a": (740, 1220, 2600), "e": (450, 1880, 2600), "i": (300, 2200, 2950), "o": (460, 830, 2500), "u": (330, 1450, 2250)}.items():
    n = int(0.62 * SR); t = np.arange(n) / SR; f0 = 196 * (1 - 0.05 * np.exp(-t * 40)) * (1 + 0.012 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(t / 0.2, 1)); ph = 2 * np.pi * np.cumsum(f0) / SR; x = np.zeros(n)
    for k in range(1, 26): f = k * f0; x += np.sin(k * ph + k * k * .4) * (sum(h * np.exp(-((f - c) / w) ** 2) for c, w, h in zip(form, (80, 120, 180), (1.0, 0.5, 0.2))) + 0.04 / k)
    x = np.tanh(1.3 * x / np.abs(x).max()) + 0.012 * rng.normal(0, 1, n); save("zing_" + name, x * np.minimum(t / 0.03, 1) * np.clip((t[-1] - t) / 0.30, 0, 1), 0.6)
