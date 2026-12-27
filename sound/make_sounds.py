"""Makes every sound of the game from scratch with numpy, so there are no licences to track.
Loops are built in the frequency domain or wrapped round, so they have no seam."""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
rng = np.random.default_rng(7)
t_ = lambda sec: np.arange(int(sec * SR)) / SR

def save(name, x, peak):
    x = x - x.mean(); x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    f = np.fft.rfftfreq(len(x), 1 / SR); p = np.abs(np.fft.rfft(x)) ** 2
    print("%-9s %.2f s  rms %.3f  zwaartepunt %5.0f Hz  naad %.3f" % (name, len(x) / SR, np.sqrt((x ** 2).mean()), (f * p).sum() / p.sum(), abs(x[0] - x[-1])))

def noise(sec, lo, hi, slope=1.0):
    """Seamless noise between two frequencies; slope 1 falls off like water and wind do."""
    n = int(sec * SR); f = np.fft.rfftfreq(n, 1 / SR); f[0] = 1
    a = f ** (-slope / 2) / (1 + (lo / f) ** 4) / (1 + (f / hi) ** 4)
    return norm(np.fft.irfft(a * np.exp(2j * np.pi * rng.random(len(f))), n))
norm = lambda x: x / np.abs(x).max()

def around(x, h):
    """Convolution that wraps round, so a loop stays seamless."""
    return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h, len(x)), len(x))

def motor(rate, strokes, tones, decay, rattle, uneven):
    """rate firings per second; every firing is a short knock through the exhaust."""
    step = SR / rate; n = int(round(step * strokes)); x = np.zeros(n)
    for i in range(strokes): x[int(round(i * step + rng.normal(0, uneven * step * 0.2))) % n] += 1 + rng.normal(0, uneven) + (0.25 if i % 2 else 0)
    t = t_(min(0.35, n / SR)); h = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * decay * (1 + f / 600)) for f, a in tones)
    h += rattle * rng.normal(0, 1, len(t)) * np.exp(-t * decay * 5)
    y = norm(around(x, h)); return np.tanh(1.8 * y) + 0.04 * rattle * noise(n / SR, 400, 5000)[:n]

def burst(sec, lo, hi, attack, decay, slope=1.0):
    t = t_(sec); return noise(sec, lo, hi, slope)[:len(t)] * np.minimum(t / attack, 1) * np.exp(-t * decay)

def tone(freqs, sec, decay, bright=0.3):
    t = t_(sec); return sum((np.sin(2 * np.pi * f * t) + bright * np.sin(4 * np.pi * f * t) + bright * 0.4 * np.sin(6 * np.pi * f * t)) * np.exp(-t * decay) for f in freqs) * np.minimum(t / 0.004, 1)

def seq(parts, gap):
    n = max(int(i * gap * SR) + len(p) for i, p in enumerate(parts)); x = np.zeros(n)
    for i, p in enumerate(parts): k = int(i * gap * SR); x[k:k + len(p)] += p
    return x

def fade(x, sec=0.03):
    n = int(sec * SR); x[-n:] *= np.linspace(1, 0, n); return x

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    # Old two-stroke: fast, thin and rattling. Punter: slow single-cylinder thud. Console: smooth and deep.
    save("motor_boat", motor(62, 96, [(118, 1), (236, .7), (410, .55), (820, .3), (1500, .12)], 34, 0.30, 0.10), 0.7)
    save("motor_punter", motor(23, 36, [(92, .8), (190, .9), (390, .8), (760, .45), (1300, .2)], 26, 0.22, 0.09), 0.8)
    save("motor_console", motor(88, 132, [(88, .7), (176, .8), (352, .8), (700, .5), (1250, .25)], 22, 0.12, 0.04), 0.7)
    save("water", noise(2.6, 260, 3000, 1.2) * (1 + 0.25 * noise(2.6, 1, 6, 0)), 0.6)
    save("wind", noise(2.8, 350, 1500, 0.9) * (1 + 0.4 * noise(2.8, 0.5, 4, 0)), 0.6)
    save("slide", noise(2.0, 1400, 7500, 0.5) * (1 + 0.35 * noise(2.0, 4, 18, 0)), 0.6)
    x = np.zeros(int(1.6 * SR)); x[rng.integers(0, len(x), 150)] = rng.normal(0, 1, 150)
    save("reeds", norm(around(x, burst(0.05, 900, 7000, 0.001, 110, 0.4))) + 0.22 * noise(1.6, 900, 6000, 0.7), 0.7)
    # Marsh: lapping water, wind in the reeds, a warbler and now and then a coot.
    n = int(9 * SR); t = np.arange(n) / SR; amb = 0.10 * noise(9, 180, 900, 1.4) * (1 + 0.6 * np.sin(2 * np.pi * t / 4.5)) + 0.035 * noise(9, 1500, 5000, 0.6) * (1 + np.sin(2 * np.pi * t / 9))
    def put(at, y, a): i = (int(at * SR) + np.arange(len(y))) % n; np.add.at(amb, i, y * a)
    def chirp(f0, f1, sec): u = t_(sec); return np.sin(2 * np.pi * (f0 * u + (f1 - f0) * u * u / (2 * sec))) * np.sin(np.pi * u / sec) ** 2
    for start, count in ((0.8, 9), (4.9, 12)):
        for k in range(count): f = [2600, 3400, 2100, 3000][k % 4 if k % 3 else 0]; put(start + k * 0.125, chirp(f, f * (1.18 if k % 2 else 0.86), 0.075), 0.085)
    for at in (3.4, 7.7): put(at, fade(tone([930, 1395], 0.09, 25, 0.6)), 0.05)
    save("marsh", amb, 0.45)

    save("splash", fade(burst(0.9, 150, 5000, 0.006, 5.5, 0.9) + 0.9 * burst(0.9, 60, 300, 0.004, 13, 1)), 0.9)
    save("plop", fade(burst(0.35, 400, 5000, 0.004, 15, 0.8)), 0.6)
    t = t_(0.5); save("thud", fade(np.sin(2 * np.pi * (52 * t + 60 * (1 - np.exp(-t * 28)) / 28)) * np.exp(-t * 11) + 0.45 * burst(0.5, 200, 2600, 0.001, 38, 0.8) + 0.3 * tone([212, 337, 498], 0.5, 26)), 0.95)
    t = t_(0.42); w = np.sin(np.pi * t / 0.42) ** 2; save("whoosh", noise(0.42, 500, 3500, 0.6)[:len(t)] * w, 0.6)
    save("point", fade(tone([784, 1176], 0.4, 11)), 0.55)
    save("bank", fade(seq([tone([f], 0.5, 8) for f in (523, 659, 784, 1047)], 0.07)), 0.6)
    save("gate", fade(tone([1047, 1571], 0.3, 14, 0.15)), 0.45)
    save("beep", fade(tone([440], 0.22, 9, 0.5)), 0.6)
    save("go", fade(tone([880, 1320], 0.55, 5, 0.5)), 0.65)
    save("finish", fade(seq([tone([f, f * 1.5], 0.8, 5) for f in (523, 659, 784, 1047, 1047)], 0.13)), 0.7)
    # A crate of beer that bangs against the side: wood, and glass that goes on for a moment.
    x = 0.8 * burst(0.45, 180, 1500, 0.001, 45, 0.9)
    for at, f, a in ((0.0, 2350, .5), (0.012, 3120, .4), (0.035, 2710, .35), (0.07, 3480, .22), (0.10, 2520, .18)): y = tone([f, f * 2.32], 0.45 - at, 24); x[int(at * SR):][:len(y)] += a * y[:len(x) - int(at * SR)]
    save("krat", fade(x), 0.55)
    save("click", fade(tone([620], 0.07, 60), 0.01), 0.4)
    # Two-tone siren and a startled duck.
    t = t_(2.4); f = np.where((t % 1.2) < 0.6, 410.0, 547.0); ph = 2 * np.pi * np.cumsum(f) / SR; x = np.tanh(2.2 * np.sin(ph)) * 0.7 + 0.3 * np.sin(2 * ph); env = np.minimum(np.minimum((t % 0.6) / 0.02, (0.6 - t % 0.6) / 0.02), 1); save("siren", np.convolve(x * env, np.ones(3) / 3, "same"), 0.5)
    def quack(f0, sec):
        t = t_(sec); ph = 2 * np.pi * np.cumsum(f0 * (1.1 - 0.35 * t / sec)) / SR; return sum(np.sin(k * ph) * a for k, a in ((1, .3), (2, .7), (3, 1), (4, .8), (5, .5), (6, .3))) * np.sin(np.pi * np.minimum(t / sec, 1)) ** 0.6
    save("quack", fade(seq([quack(300, 0.16), quack(280, 0.14), quack(265, 0.13), quack(250, 0.11)], 0.19)), 0.5)
    # Air boat: a rough V8 with the chop of the propeller through it.
    v = motor(118, 176, [(74, 1), (148, .9), (296, .7), (610, .45), (1150, .2)], 24, 0.26, 0.08); k = len(v); q = np.arange(k) / SR; beats = round(59 * k / SR) * SR / k
    save("motor_moeras", v * (0.72 + 0.28 * np.sin(2 * np.pi * beats * q)) + 0.30 * noise(k / SR, 180, 1400, 1.0)[:k] * (0.6 + 0.4 * np.sin(2 * np.pi * beats * q)), 0.7)
    # The bell of the drowned village: old, cracked and a little under water.
    t = t_(5.0); f0 = 174.0; bell = sum(a * np.sin(2 * np.pi * f0 * r * t + p) * np.exp(-t * d) for r, a, d, p in ((.5, .55, .55, 0), (1, .9, .75, 1), (1.004, .5, .8, 2), (1.19, .75, 1.0, 0), (1.5, .45, 1.4, 1), (2, .8, 1.7, 0), (2.52, .35, 2.6, 2), (3.01, .3, 3.4, 0), (4.1, .2, 5.0, 1), (5.4, .12, 8.0, 0)))
    save("klok", fade(bell + 0.5 * burst(5.0, 900, 5000, 0.001, 45, 1) * 0.6, 0.3), 0.8)
    # A cow: a rough low voice that opens from "m" to "oe" and sags at the end.
    t = t_(1.7); u = t / 1.7; f0 = np.interp(u, [0, .18, .55, .85, 1], [118, 132, 168, 142, 104]) * (1 + .012 * np.sin(2 * np.pi * 6 * t)); ph = 2 * np.pi * np.cumsum(f0) / SR; op = np.interp(u, [0, .2, .4, .8, 1], [0, .15, 1, .9, .3]); x = np.zeros(len(t))
    for k in range(1, 26): f = k * f0; x += np.sin(k * ph + k * k * .7) * (np.exp(-((f - 260) / 130) ** 2) * (1.1 - .6 * op) + op * (1.2 * np.exp(-((f - (330 + 170 * op)) / 150) ** 2) + .6 * np.exp(-((f - 900) / 220) ** 2) + .16 * np.exp(-((f - 2300) / 500) ** 2)))
    save("boe", fade(np.tanh(1.5 * x / np.abs(x).max()) * np.interp(u, [0, .07, .75, 1], [0, 1, .85, 0]) * (1 + .18 * np.sin(2 * np.pi * 29 * t) * op), 0.05), 0.75)
    # Rain on water and reed, and thunder: a crack, then rolling that comes and goes.
    drops = np.zeros(int(3.2 * SR)); drops[rng.integers(0, len(drops), 900)] = rng.normal(0, 1, 900)
    save("regen", 0.8 * noise(3.2, 700, 7000, 0.7) * (1 + 0.15 * noise(3.2, 0.5, 3, 0)) + 0.5 * norm(around(drops, burst(0.02, 1500, 7000, 0.0005, 240, 0.3))), 0.5)
    # A fire of wet wood: a soft roar, and a crack now and then.
    cr = np.zeros(int(4.0 * SR)); cr[rng.integers(0, len(cr) - 4000, 34)] = rng.uniform(.25, 1, 34) ** 2
    save("vuur", 0.35 * noise(4.0, 90, 900, 1.0) * (1 + 0.3 * noise(4.0, 0.5, 4, 0)) + 0.9 * norm(around(cr, burst(0.05, 900, 6500, 0.0004, 130, 0.5))), 0.5)
    t = t_(5.5); roll = sum(a * np.exp(-((t - c) / w) ** 2) for c, w, a in ((.12, .22, 1.), (.75, .35, .75), (1.6, .5, .6), (2.7, .6, .35), (3.9, .7, .2)))
    save("donder", fade(np.tanh(2.0 * (noise(5.5, 40, 200, 1.4)[:len(t)] / 2.8 + noise(5.5, 180, 900, 1.0)[:len(t)] / 3.4) * roll) + 0.5 * burst(5.5, 300, 4000, 0.002, 9, 1.0)[:len(t)], 0.5), 0.95)
    # New Year's Eve. A rocket opening far off: a dull blow, then crackling. A milk churn with carbide: a heavy thump that comes
    # back from the houses. A rocket leaving: a whistle that climbs.
    cr = np.zeros(int(1.7 * SR)); cr[(SR * (.16 + 1.2 * rng.random(130) ** 1.5)).astype(int)] = rng.uniform(.2, 1, 130); t = t_(1.7)
    save("knal", fade(np.tanh(2.2 * burst(1.7, 50, 420, 0.002, 9, 1.4)[:len(t)]) + 0.32 * norm(around(cr, burst(0.03, 1800, 7000, 0.0004, 190, 0.3)))[:len(t)] * np.exp(-t * 1.6), 0.2), 0.85)
    t = t_(1.9); x = np.sin(2 * np.pi * (40 * t + 70 * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * 7) + 0.8 * burst(1.9, 80, 1500, 0.0008, 16, 1.0)[:len(t)]; y = np.tanh(2.4 * x)
    for d, g in ((.21, .30), (.34, .20), (.52, .13)): n = int(d * SR); y[n:] += g * np.convolve(x, np.ones(9) / 9, "same")[:-n]
    save("carbid", fade(y, 0.3), 0.97)
    t = t_(1.0); save("pijl", fade((0.5 * np.sin(2 * np.pi * np.cumsum(900 + 1500 * t ** 0.7 + 60 * np.sin(2 * np.pi * 23 * t)) / SR) * np.minimum(t / .15, 1) + 0.7 * burst(1.0, 900, 6000, 0.03, 2.5, 0.6)[:len(t)]) * np.exp(-t * 1.6), 0.25), 0.55)
    # Ice that breaks: a few dry cracks close together, and lumps knocking against each other.
    cr = np.zeros(int(0.9 * SR)); cr[(SR * np.array([.002, .035, .06, .13, .21, .34, .47])).astype(int)] = [1, .7, .8, .5, .45, .3, .2]
    save("krak", fade(norm(around(cr, burst(0.12, 700, 6500, 0.0004, 60, 0.6))) + 0.45 * norm(around(np.roll(cr, 900), tone([410, 730], 0.12, 38, 0.2))), 0.1), 0.8)
    # A dog on a lead: "woef, woef-woef". A rough voice that jumps up and drops, with breath on the front.
    def bark(f0, sec):
        t = t_(sec); u = t / sec; f = f0 * np.interp(u, [0, .14, .5, 1], [.72, 1.25, 1.0, .55]); ph = 2 * np.pi * np.cumsum(f) / SR; x = np.zeros(len(t))
        for k in range(1, 20): g = k * f; x += np.sin(k * ph + k * 1.3) * (np.exp(-((g - 620) / 260) ** 2) + .55 * np.exp(-((g - 1250) / 330) ** 2) + .18 * np.exp(-((g - 2600) / 600) ** 2))
        x = norm(x) * (1 + .5 * np.sin(2 * np.pi * 74 * t)) + .35 * noise(sec, 500, 3500, .8)[:len(t)]
        return np.tanh(1.7 * x) * np.minimum(u / .05, 1) * np.maximum(1 - u, 0) ** .8
    x = np.zeros(int(1.0 * SR))
    for at, f0, sec, a in ((0, 205, .19, 1), (.36, 215, .17, .9), (.60, 208, .20, 1)): b = bark(f0, sec) * a; n = int(at * SR); x[n:n + len(b)] += b
    save("blaf", fade(x, 0.05), 0.7)
    # A sheep: "bèèèh", a trembling voice through the nose.
    t = t_(1.15); u = t / 1.15; f = 245 * np.interp(u, [0, .12, .6, 1], [.86, 1.08, 1.0, .80]) * (1 + .045 * np.sin(2 * np.pi * 8.5 * t)); ph = 2 * np.pi * np.cumsum(f) / SR; x = np.zeros(len(t))
    for k in range(1, 22): g = k * f; x += np.sin(k * ph + k * .9) * (.8 * np.exp(-((g - 640) / 190) ** 2) + np.exp(-((g - 1750) / 330) ** 2) + .4 * np.exp(-((g - 2700) / 420) ** 2))
    save("bee", fade(np.tanh(1.4 * norm(x) * (.62 + .38 * np.sin(2 * np.pi * 8.5 * t + 1))) * np.interp(u, [0, .06, .7, 1], [0, 1, .8, 0]), 0.05), 0.6)
    # A sail that flaps: a dull clap of cloth, with the rustle after it.
    x = burst(0.34, 90, 620, 0.006, 26, 1.2); y = burst(0.34, 700, 3400, 0.012, 17, 1.0); n = min(len(x), len(y)); save("zeil", fade(x[:n] + 0.22 * y[:n]), 0.5)
