"""The bell of the front door that you can stand on behind the boat: ding, dong."""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds", "bel.wav")
x = np.zeros(int(1.5 * SR))
for at, f, loud in ((0.0, 659.3, 1.0), (0.42, 523.3, 0.95)):
    t = np.arange(len(x) - int(at * SR)) / SR
    x[int(at * SR):] += loud * sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, a, d in ((1, 1.0, 3.2), (2.0, .22, 5), (2.76, .30, 9), (5.4, .12, 22))) * np.minimum(t / 0.003, 1)
x = x / np.abs(x).max() * 0.6; x[-3000:] *= np.linspace(1, 0, 3000)
with wave.open(OUT, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
