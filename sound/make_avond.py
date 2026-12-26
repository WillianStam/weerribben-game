"""The marsh after sunset: frogs near and far, and crickets in the reeds. One seamless loop, made from scratch."""
import os, wave
import numpy as np
SR = 22050; SEC = 9.0; N = int(SR * SEC)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds", "kikkers.wav")
rng = np.random.default_rng(23); x = np.zeros(N)
def put(at, y):
    i = (int(at * SR) + np.arange(len(y))) % N; np.add.at(x, i, y)
def croak(sec, rate, f1, f2):
    """Short knocks that follow each other so fast that it creaks, through a throat with two tones."""
    t = np.arange(int(sec * SR)) / SR; k = (t * rate * (1 + 0.10 * t / sec)) % 1.0
    y = np.exp(-k * 5.0) * (np.sin(2 * np.pi * f1 * t) + 0.7 * np.sin(2 * np.pi * f2 * t + 1) + 0.25 * np.sin(2 * np.pi * (f1 + f2) * t))
    return y * np.minimum(t / 0.03, 1) * np.clip((sec - t) / 0.06, 0, 1)
# Three frogs close by, each with its own pitch and patience, and a whole ditch full further away.
for f1, f2, rate, loud, start, gap in ((620, 1480, 38, .50, .2, 1.9), (540, 1290, 33, .38, 1.1, 2.7), (760, 1750, 44, .30, .7, 1.45)):
    at = start
    while at < SEC - 0.2:
        for j in range(rng.integers(2, 5)): put(at + j * 0.27, loud * rng.uniform(.8, 1) * croak(0.19 + 0.05 * rng.random(), rate, f1 * rng.uniform(.98, 1.02), f2))
        at += gap + 1.3 * rng.random()
for q in range(90): put(SEC * rng.random(), 0.055 * rng.uniform(.4, 1) * croak(0.16 + 0.12 * rng.random(), rng.uniform(30, 48), rng.uniform(500, 900), rng.uniform(1200, 1900)))
# Crickets: a high thin tone in short groups.
for f, loud, step in ((4150, .045, .62), (4480, .032, .75), (3890, .026, .9)):
    n = int(round(SEC / step))
    for q in range(n):
        for j in range(3): t = np.arange(int(0.042 * SR)) / SR; put(q * SEC / n + j * 0.062, loud * np.sin(2 * np.pi * f * t) * np.sin(np.pi * t / t[-1]) ** 2)
# A breath of wind through the reeds, or the silence in between is too clean.
f = np.fft.rfftfreq(N, 1 / SR); f[0] = 1; a = f ** -0.6 / (1 + (400 / f) ** 4) / (1 + (f / 2600) ** 4); w = np.fft.irfft(a * np.exp(2j * np.pi * rng.random(len(f))), N); x += 0.03 * w / np.abs(w).max()
x = np.tanh(1.2 * x); x = x / np.abs(x).max() * 0.5
with wave.open(OUT, "wb") as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x * 32767).astype("<i2").tobytes())
print("rms %.3f  naad %.3f" % (np.sqrt((x ** 2).mean()), abs(x[0] - x[-1])))
