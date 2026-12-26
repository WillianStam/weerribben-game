"""The horn of the cargo ship: two low notes together, one long blast, and the echo off the sheds."""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds", "hoorn.wav")
n = int(2.6 * SR); t = np.arange(n) / SR; x = np.zeros(n)
swell = np.clip(t / 0.10, 0, 1) * np.clip((1.45 - t) / 0.22, 0, 1)
for f, loud in ((116.5, 1.0), (146.8, 0.8), (174.6, 0.5)):
    p = 2 * np.pi * np.cumsum(f * (1 - 0.05 * np.exp(-t * 14)) * (1 + 0.002 * np.sin(2 * np.pi * 5 * t))) / SR
    x += loud * sum(np.sin(p * k) / k ** 1.05 for k in range(1, 13))
x = np.tanh(x * 0.5) * swell + 0.05 * np.random.default_rng(3).normal(size=n) * swell
for at, a in ((0.31, 0.30), (0.62, 0.15), (0.95, 0.08)): k = int(at * SR); x[k:] += a * np.convolve(x[:-k], np.ones(9) / 9, "same")
x = x / np.abs(x).max() * 0.6; x[-3000:] *= np.linspace(1, 0, 3000)
with wave.open(OUT, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
