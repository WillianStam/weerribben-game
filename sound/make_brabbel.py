"""Five mumbled syllables, one for every vowel. The game plays them along with the words of a conversation, each person at a
pitch of their own (Sound.PITCH). No words in it: what is said stands on the screen."""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
rng = np.random.default_rng(11)
VOWELS = {"a": (720, 1240, 2550), "e": (470, 1850, 2600), "i": (310, 2150, 2900), "o": (470, 860, 2450), "u": (340, 1500, 2250)}
START = {"a": (280, 900, 2300), "e": (330, 1500, 2700), "i": (260, 1700, 2600), "o": (270, 700, 2200), "u": (270, 1100, 2100)}
for name, goal in VOWELS.items():
    n = int(0.17 * SR); t = np.arange(n) / SR; u = t / t[-1]
    f0 = np.interp(u, [0, .3, 1], [148, 162, 136]) * (1 + .01 * np.sin(2 * np.pi * 27 * t)); ph = 2 * np.pi * np.cumsum(f0) / SR
    open_ = 1 / (1 + np.exp(-(t - 0.034) / 0.007)); x = np.zeros(n)
    for k in range(1, 28):
        f = k * f0; a = 0
        for (s, g, w, h) in zip(START[name], goal, (75, 115, 170), (1.0, 0.55, 0.22)): c = s + (g - s) * open_; a = a + h * np.exp(-((f - c) / w) ** 2) * (0.35 + 0.65 * open_)
        x += np.sin(k * ph + k * k * .5) * (a + 0.05 / k)
    x = x / np.abs(x).max() + 0.02 * rng.normal(0, 1, n)
    x = np.tanh(1.4 * x) * np.minimum(t / 0.010, 1) * np.clip((t[-1] - t) / 0.070, 0, 1) ** 0.8
    x = x - x.mean(); x = x / np.abs(x).max() * 0.7
    with wave.open(os.path.join(OUT, "brabbel_%s.wav" % name), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    f = np.fft.rfftfreq(n, 1 / SR); p = np.abs(np.fft.rfft(x)) ** 2; print("%s  rms %.3f  zwaartepunt %.0f Hz" % (name, np.sqrt((x ** 2).mean()), (f * p).sum() / p.sum()))
