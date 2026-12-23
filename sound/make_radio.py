"""Composes and plays the songs of the boat radio: all original, all from code. Writes game/sounds/radio_*.ogg and radio.json.
The words are sung by sing.py (run this with the Python that has piper-tts and pyworld, and VOICES set to the folder with the voices).
Notes are numbers in the scale of the song (0 = root, 7 = an octave higher), '.' holds, '-' rests; two marks per beat."""
import json, os, subprocess, sys, tempfile, wave
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
import sing
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
MAJOR, MIXO, MINOR = (0, 2, 4, 5, 7, 9, 11), (0, 2, 4, 5, 7, 9, 10), (0, 2, 3, 5, 7, 8, 10)
T = lambda s: np.arange(int(s * SR)) / SR
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def band(x, lo, hi, n=2): return sosfilt(butter(n, [lo, min(hi, SR * .47)], "band", fs=SR, output="sos"), x)
def low(x, f, n=2): return sosfilt(butter(n, f, fs=SR, output="sos"), x)
def env(n, a, r):
    e = np.ones(n); a, r = min(int(a * SR), n // 2), min(int(r * SR), n // 2); e[:a] = np.linspace(0, 1, a); e[n - r:] *= np.linspace(1, 0, r); return e
def saw(f, t, vib=0., rate=5.5, slide=0.):
    """Sum of sines, so nothing whistles above the limit."""
    k = np.maximum(t - .15, 0); ph = 2 * np.pi * np.cumsum(f * (1 + vib * np.sin(2 * np.pi * rate * t) * np.minimum(k * 5, 1) - slide * np.exp(-t * 18))) / SR
    return sum(np.sin(h * ph) / h for h in range(1, int(min(24, SR * .42 / f)) + 1))
def pluck(m, sec, bright=1., decay=3.):
    f, t = hz(m), T(sec); return sum(np.sin(2 * np.pi * f * h * (1 + .0002 * h * h) * t) * np.sin(h * .55) / h ** (1.5 - .8 * bright) * np.exp(-t * decay * (1 + .45 * h)) for h in range(1, 14) if f * h < SR * .45) * np.minimum(t / .002, 1)
banjo = lambda m, s: band(pluck(m, min(s, .5), 1.1, 5.5), 350, 7000) * 1.5
guitar = lambda m, s: np.tanh(2.6 * pluck(m, s + .15, .8, 1.6)) * .55
def bass(m, s): t = T(s); f = hz(m); return (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) + .2 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 2.2) * env(len(t), .004, .03)
def tuba(m, s): t = T(s); return low(saw(hz(m), t), 420) * env(len(t), .02, .05) * 1.1
def donk(m, s): t = T(min(s, .22)); f = hz(m); return np.sin(2 * np.pi * f * t + 3.2 * np.exp(-t * 26) * np.sin(2 * np.pi * f * 2.0 * t)) * np.exp(-t * 11) * 1.2
def accordion(m, s): t = T(s); f = hz(m); return low(sum(saw(f * d, t) for d in (.9945, 1, 1.0055)) + .5 * saw(f * 2, t), 3600) * env(len(t), .025, .04) * .34 * (1 + .06 * np.sin(2 * np.pi * 6 * t))
def fiddle(m, s): t = T(s); return band(saw(hz(m), t, .010, 5.8, .05), 260, 5200) * env(len(t), .04, .05) * .8
def sax(m, s):
    t = T(s); f = hz(m); x = saw(f, t, .012, 5.2, .06); x = band(x, 250, 2600) + .5 * band(x, 900, 1700); return np.tanh(1.5 * x * (1 + .12 * np.sin(2 * np.pi * 31 * t) * np.exp(-t * 6))) * env(len(t), .03, .08) * .7
def rhodes(m, s): t = T(s + .3); f = hz(m); return (np.sin(2 * np.pi * f * t + 1.1 * np.exp(-t * 5) * np.sin(2 * np.pi * f * t)) + .16 * np.sin(2 * np.pi * f * 7 * t) * np.exp(-t * 16)) * np.exp(-t * 1.5) * env(len(t), .004, .2) * (1 + .12 * np.sin(2 * np.pi * 4.4 * t))
def lead(m, s): t = T(s); f = hz(m); return low(sum(saw(f * d, t) for d in (.988, .995, 1.006, 1.013)), 5200) * env(len(t), .004, .03) * .3
VOW = {"a": (730, 1100, 2450), "o": (450, 800, 2600), "oe": (320, 700, 2300), "e": (530, 1840, 2480), "ie": (280, 2250, 2900)}
def voice(m, s, vowels=("o", "a")):
    """A small, rather enthusiastic choir of robots: a buzz through the mouth shapes of two vowels."""
    t = T(s); src = sum(saw(hz(m) * d, t, .014, r) for d, r in ((.993, 5.1), (1.0, 5.7), (1.008, 6.2))); mix = np.clip(t / max(s * .5, .05), 0, 1); out = 0
    for v, g in zip(vowels, (1 - mix, mix)): out = out + g * sum(band(src, f * .90, f * 1.10, 1) * a for f, a in zip(VOW[v], (1, .75, .35)))
    return out * env(len(t), .03, .06) * .9
rs = np.random.default_rng(3); VOC = 1.7
def kick(hard=1.): t = T(.26); x = np.sin(2 * np.pi * (46 * t + 105 * (1 - np.exp(-t * 34)) / 34)) * np.exp(-t * 13); return np.tanh(x * 2.2 * hard) * .9
def snare(): t = T(.2); return band(rs.normal(0, 1, len(t)), 900, 9000) * np.exp(-t * 24) * .55 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30) * .5
def brush(): t = T(.12); return band(rs.normal(0, 1, len(t)), 2200, 9000) * np.exp(-t * 36) * .5
def hat(d=60): t = T(.12); return band(rs.normal(0, 1, len(t)), 6500, 14000) * np.exp(-t * d) * .5
def clap(): t = T(.22); return band(rs.normal(0, 1, len(t)), 800, 5000) * sum(np.exp(-np.maximum(t - d, 0) * 45) * (t >= d) for d in (0, .011, .024)) * .45

class Song:
    def __init__(s, bpm, root, scale, bars, swing=0., beats=4):
        s.b, s.root, s.scale, s.swing, s.bars, s.beats, s.n = 60 / bpm, root, scale, swing, bars, beats, int(round(bars * beats * 60 / bpm * SR)); s.x = np.zeros(s.n); s.wet = np.zeros(s.n); s.voc = np.zeros(s.n); s.words = []
    def cap(s, bar, text): s.words.append([bar, text])
    def sing(s, bar, tune, text, who="geert", g=1., o=0, wet=.35, show=True, also=(), talk=0, **k):
        """One line of text on a line of notes: one syllable a note. also: more singers as (who, steps in the scale, loudness)."""
        q = tune.replace("|", " ").split(); at = []; i = 0
        while i < len(q):
            if q[i] in ".-": i += 1; continue
            j = i + 1
            while j < len(q) and q[j] == ".": j += 1
            at.append([i, j - i, int(q[i])]); i = j
        for w, step, loud in [(who, 0, 1.), *also]:
            n = len(sing.syllables(sing.say(w, text)[1])[0]); a = [list(z) for z in at]; seed = 1
            while len(a) < n: z = max(range(len(a)), key=lambda y: a[y][1]); f, l, d = a[z]; a[z:z + 1] = [[f, l / 2, d], [f + l / 2, l / 2, d]]
            while len(a) > n: z = min(range(1, len(a)), key=lambda y: a[y][1] + a[y - 1][1]); a[z - 1][1] = a[z][0] + a[z][1] - a[z - 1][0]; del a[z]
            if abs(n - len(at)) > 2: print("  let op: %d noten, %d lettergrepen: %s" % (len(at), n, text))
            notes = [[.6 + s.at(f / 2) - s.at(0), s.at((f + l) / 2) - s.at(f / 2), s.m(d + step, o)] for f, l, d in a]
            y, t0 = sing.sing(w, text, notes, talk=talk, **k); y = resample_poly(y, 640, 441); y = band(y, 110, 12000); y = y + .9 * band(y, 2000, 6000, 1); y = np.tanh(2.2 * y / np.abs(y).max()) * .62
            i = (int((s.at(bar * s.beats) + t0 - .6) * SR) + np.arange(len(y))) % s.n; np.add.at(s.voc, i, y * g * (loud if loud == 1 else loud * .75)); np.add.at(s.wet, i, y * g * loud * wet)
        if show: s.cap(bar, text)
    def at(s, beat):
        whole, half = divmod(beat, 1); return (whole + (half + s.swing * (1 - abs(half * 2 - 1)))) * s.b
    def put(s, beat, y, g=1., wet=0.):
        i = (int(s.at(beat) * SR) + np.arange(len(y))) % s.n; np.add.at(s.x, i, y * g)                # wraps round, so the loop has no seam
        if wet: np.add.at(s.wet, i, y * g * wet)
    def m(s, d, o=0): return s.root + 12 * (o + d // 7) + s.scale[d % 7]
    def line(s, bar, text, inst, g, o=0, wet=.3, part=1., **k):
        q = text.replace("|", " ").split(); i = 0
        while i < len(q):
            if q[i] in ".-": i += 1; continue
            j = i + 1
            while j < len(q) and q[j] == ".": j += 1
            for note in q[i].split("+"): s.put(bar * s.beats + i / 2, inst(s.m(int(note), o), (j - i) / 2 * s.b * part, **k), g, wet)
            i = j
    def done(s, name, room=.22):
        w = np.zeros(s.n)
        for d, g in ((.031, .5), (.047, .42), (.071, .36), (.113, .28), (.167, .2), (.241, .13)): w += np.roll(s.wet, int(d * SR)) * g
        # The band makes room for the singer.
        e = low(np.abs(s.voc), 5); e = np.clip(e / (np.percentile(e, 95) + 1e-9), 0, 1) if s.voc.any() else 0
        x = s.x / np.percentile(np.abs(s.x), 99) * (1 - .50 * e) + s.voc * VOC + low(w, 3500) * room * 2; X = np.fft.rfft(x); X[np.fft.rfftfreq(s.n, 1 / SR) < 38] = 0; x = np.fft.irfft(X, s.n)
        x = np.tanh(x / np.percentile(np.abs(x), 99.5) * 1.05); x = x / np.abs(x).max() * .82
        with tempfile.TemporaryDirectory() as d:
            f = os.path.join(d, "a.wav")
            with wave.open(f, "wb") as v: v.setnchannels(1); v.setsampwidth(2); v.setframerate(SR); v.writeframes((x * 32767).astype("<i2").tobytes())
            o = os.path.join(OUT, f"radio_{name}.ogg"); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2.5", o], check=True)
        F = np.fft.rfftfreq(s.n, 1 / SR); P = np.abs(np.fft.rfft(x)) ** 2
        s.words.sort(key=lambda w: w[0]); s.seconds = round(s.n / SR, 3)
        if os.environ.get("LOS"):                     # the singing by itself, to check whether it can be understood
            v = s.voc / (np.abs(s.voc).max() + 1e-9)
            with wave.open(os.path.join(os.environ["LOS"], name + ".wav"), "wb") as h: h.setnchannels(1); h.setsampwidth(2); h.setframerate(SR); h.writeframes((v * 32000).astype("<i2").tobytes())
        return s, "%-8s %.1f s  rms %.2f  zwaartepunt %4.0f Hz  %d kB" % (name, s.n / SR, np.sqrt((x ** 2).mean()), (F * P).sum() / P.sum(), os.path.getsize(o) / 1024)

def amp(x, drive, top=4600):
    """Guitar amplifier: overdriven at four times the rate, so it does not whistle, and then through a loudspeaker."""
    y = resample_poly(np.tanh(drive * resample_poly(x, 4, 1)), 1, 4)[:len(x)]; y = band(y, 130, top); return y * .75 + 1.5 * band(y, 1300, 3600, 1)
def string(m, sec, cents=0., decay=.8, mute=False):
    t = T(sec); f = hz(m + cents / 100); return sum(np.sin(2 * np.pi * f * h * t) * np.sin(h * .7) / h ** (1.25 if mute else .95) * np.exp(-t * (13 + 4 * h if mute else decay * (1 + .15 * h))) for h in range(1, 16) if f * h < 3600) * np.minimum(t / .002, 1)
def chord(notes, sec, mute=False):
    """Two guitars that are never quite together."""
    out = 0
    for c, late in ((-5, 0), (6, .011)):
        x = sum(string(m, sec, c + i, mute=mute) for i, m in enumerate(notes)); x = amp(x * .8, 5 if mute else 7) * env(len(x), .001, .02 if mute else .035); k = int(late * SR); out = out + np.r_[np.zeros(k), x[:len(x) - k]]
    return out * (1.15 if mute else .85)
def solo(m, sec, bend=0.):
    t = T(sec); f = hz(m) * 2 ** (-bend / 12 * np.exp(-t * 16)) * (1 + .009 * np.sin(2 * np.pi * 6.1 * t) * np.clip((t - .16) * 6, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR
    return amp(sum(np.sin(h * ph) / h for h in range(1, 9)) * np.exp(-t * .9), 6, 5200) * env(len(t), .003, .02) * .8
def crash(): t = T(1.3); return band(rs.normal(0, 1, len(t)), 3500, 14000) * np.exp(-t * 3.6) * .55
def tom(f): t = T(.3); return np.sin(2 * np.pi * (f * t + f * .5 * (1 - np.exp(-t * 25)) / 25)) * np.exp(-t * 10) + .12 * band(rs.normal(0, 1, len(t)), 500, 4000) * np.exp(-t * 40)
def rocksnare(): t = T(.26); return np.tanh(2 * (band(rs.normal(0, 1, len(t)), 700, 10000) * np.exp(-t * 17) * .6 + np.sin(2 * np.pi * 205 * t) * np.exp(-t * 24) * .8)) * .7
def ijsvogel():
    """Fast swamp rock: a stomping riff, two loud guitars, a chorus to shout along to and a solo that lasts too long."""
    s = Song(168, 45, MIXO, 48); R = 45; P = lambda d: [R + d, R + d + 7, R + d + 12]
    riff = [[(0, 0, 1), (1, 0, 1), (2, 3, 1), (3, 0, 1), (4, 5, 1), (5, 0, 1), (6, 3, 1), (7, 5, 1)], [(0, 0, 1), (1, 0, 1), (2, 7, 1), (3, 5, 2), (5, 3, 1), (6, -2, 2)]]
    def drums(b, ride=False, fill=False):
        for k in (0, 1.5, 2, 3.5) if b % 2 else (0, 2, 2.5): s.put(b * 4 + k, kick(1.3), .62)
        for k in (1, 3): s.put(b * 4 + k, rocksnare(), .74, .15)
        for k in range(8): s.put(b * 4 + k / 2, hat(18 if ride else 55), (.62 if ride else .5) * (1 if k % 2 == 0 else .7))
        if fill: [s.put(b * 4 + 2 + k / 4, tom([210, 210, 165, 165, 130, 130, 98, 98][k]) if k % 2 == 0 else rocksnare(), .62) for k in range(8)]
    def riffs(b, g=.62, low_=True):
        for k, d, n in riff[b % 2]:
            s.put(b * 4 + k / 2, chord(P(d)[:2 if n == 1 else 3], n / 2 * s.b * (.92 if d else .8), mute=d == 0 and k % 4 != 0), g)
            if low_: s.put(b * 4 + k / 2, bass(R - 12 + d, n / 2 * s.b), .40)
    def chorus(b0, lines):
        for b, d in zip(range(b0, b0 + 8), (0, 0, -2, -2, 5, 5, 0, 0)):
            drums(b, True, b == b0 + 7); s.put(b * 4, crash(), .45 if (b - b0) % 2 == 0 else 0)
            for k, n in ((0, 1.5), (1.5, 1), (2.5, 1.5)): s.put(b * 4 + k, chord(P(d), n * s.b * .97), .42)
            for k in range(8): s.put(b * 4 + k / 2, bass(R - 12 + d + (12 if k % 4 == 3 else 0), s.b * .5), .42)
        for k, (tune, text) in enumerate(zip(("4 4 4 . 4 5 4 . | 2 2 2 4 2 0 . -", "6 6 6 5 4 3 1 . | 3 3 3 3 4 5 5 -", "5 5 5 . 5 7 5 . | 3 3 3 5 3 5 . -", "7 7 7 6 4 4 2 . | 4 4 4 2 0 . . -"), lines)):
            s.sing(b0 + 2 * k, tune, text, "geert", 1., 1, also=[("alex", 0, .45), ("truus", 2, .40)], scoop=.6); s.line(b0 + 2 * k, tune, solo, .22, 2, .3, part=.95)
    for b in range(4): riffs(b, .66, b >= 2); s.put(b * 4, kick(1.2), .6); [s.put(b * 4 + k, hat(40), .4) for k in range(4)]
    [s.put(12 + 2 + k / 4, rocksnare(), .25 + .06 * k) for k in range(8)]
    for b in range(4, 8): riffs(b); drums(b, True, b == 7); s.put(b * 4, crash(), .5 if b == 4 else 0)
    s.cap(0, "(twee gitaren, nul vergunningen)")
    for b, w in ((4, "Hé! Hé!"), (5, "Hé! Hé!"), (6, "Hé! Hé!")): s.sing(b, "- - - - - - 7 7", w, "geert", .9, 0, show=False, also=[("bas", 0, .8), ("alex", 0, .8)], scoop=1.5)
    s.sing(7, "- - - - 7 7 7 .", "Gas erop!", "geert", 1., 0, also=[("bas", 0, .8), ("alex", 0, .8)], scoop=1.5)
    for b, d in zip(range(8, 16), (0, 0, 0, 0, 5, 5, 7, 7)):
        drums(b, fill=b == 15)
        for k in range(8): s.put(b * 4 + k / 2, chord(P(d)[:2], s.b * .4, mute=k not in (0, 3, 6)), .62); s.put(b * 4 + k / 2, bass(R - 12 + d, s.b * .45), .40)
    for b, tune, text in ((8, "- 2 4 4 . 2 4 4 | . 2 0 0 . - - -", "Ik had een plan, ik had een boot"), (10, "- 2 4 4 4 5 4 2 | 0 . - - - - - -", "en een tank vol goeie moed"), (12, "- 5 7 7 7 5 7 7 | 5 7 5 3 . - - -", "Toen landde er iets blauws op de motor"), (14, "- 8 8 . 7 6 . 6 | 7 . 8 . . - - -", "en dat vroeg: vaar jij wel goed?")):
        s.sing(b, tune, text, "geert", .95, 0)
    chorus(16, ("IJsvogel! IJsvogel! Zit niet op mijn kap!", "Die is tachtig graden, straks ben je een hap!", "IJsvogel! IJsvogel! Wijs me nou de weg!", "Hij wees naar links. Daar lag een heg."))
    s.cap(24, "(de buren bellen)"); s.cap(28, "(solo, gespeeld door een neef)"); s.cap(32, "(de neef weet niet hoe hij moet stoppen)")
    for b in range(24, 28): riffs(b); drums(b, True, b == 27); s.put(b * 4, crash(), .5 if b == 24 else 0)
    run = "0 3 5 7 . 5 3 0|3 5 7 10 12 . . .|12 10 7 5 7 5 3 0|3 . 5 . 3 0 -2 0|15 . 12 . 10 12 10 7|10 . . . 7 5 3 5|12 15 12 10 12 10 7 10|7 5 3 5 7 10 12 14".replace("|", " ").split()
    for b, d in zip(range(28, 36), (0, 0, 0, 0, 5, 5, 0, 7)):
        drums(b, True, b == 35)
        for k, n in ((0, 1.5), (1.5, 1), (2.5, 1.5)): s.put(b * 4 + k, chord(P(d)[:2], n * s.b * .9), .36)
        for k in range(8): s.put(b * 4 + k / 2, bass(R - 12 + d + (7 if k in (3, 6) else 0), s.b * .5), .42); s.put(b * 4 + k / 2, banjo(R + 12 + d + [0, 4, 7, 12, 7, 4, 12, 7][k], .3), .26)
    i = 0
    while i < 64:
        j = i + 1
        while j < 64 and run[j] == ".": j += 1
        s.put(112 + i / 2, solo(R + 24 + int(run[i]), (j - i) / 2 * s.b, 2 if j - i > 1 else .3), .74, .35); i = j
    for b in range(36, 40):
        for k in range(8): s.put(b * 4 + k / 2, tom(98 if k % 4 else 74), .62 if k % 2 == 0 else .40)
        for k in (1, 3): s.put(b * 4 + k, clap(), .5, .4)
        if b >= 38: riffs(b, .45, False)
    [s.put(156 + 2 + k / 4, rocksnare(), .3 + .06 * k) for k in range(8)]
    s.sing(36, "- - - - 0 . 4 . | . - - - - - - -", "Hé! Hé!", "geert", 1., 1, show=False, also=[("bas", 0, .8)]); s.sing(38, "4 4 4 4 5 4 2 0", "Wie heeft mijn stekker nou weer?", "geert", 1., 1)
    chorus(40, ("IJsvogel! IJsvogel! Jij hebt mooi praten!", "Jij hebt geen rijbewijs, alleen maar veel gaten!", "IJsvogel! IJsvogel! Blijf nog even hier!", "Hij vloog weg. Met mijn laatste bier."))
    return s.done("rietkraag", .13)
def zeskilometer():
    """Polka from the village hall, slowly getting out of hand."""
    s = Song(132, 43, MAJOR, 32); ch = [0, 0, 4, 4, 4, 4, 0, 0, 0, 0, 3, 3, 4, 4, 0, 0] * 2
    for b, c in enumerate(ch):
        for k in range(4):
            if k % 2 == 0: s.put(b * 4 + k, tuba(s.m(c if k == 0 else c - 3, 0), s.b * .7), .85); s.put(b * 4 + k, kick(.6), .5)
            s.put(b * 4 + k + .5, brush() if b < 16 else snare(), .34 if b < 16 else .30); [s.put(b * 4 + k + .5, accordion(s.m(c + i, 1), s.b * .32), .24, .15) for i in (2, 4, 7)]
        if b % 8 == 7: [s.put(b * 4 + 2 + k / 4, snare(), .12 + .03 * k) for k in range(8)]
    v = "4 4 5 4 2 . 0 . | 2 2 3 2 0 . . - | 1 1 2 3 4 . 5 . | 6 . 5 . 4 . . - | 4 4 5 6 8 . 6 . | 5 4 3 2 1 . . - | 4 6 5 3 1 . -1 . | 0 . . . 0 . - -"
    r = "7 . 7 . 4 . 4 . | 5 5 4 2 0 . . - | 5 . 5 . 7 . 5 . | 8 7 5 4 3 . . - | 6 . 6 . 4 . 4 . | 8 8 7 6 4 . . - | 4 5 6 7 8 . 6 . | 7 . . . 7 . - -"
    V = ("4 4 5 4 2 2 0 . | 2 2 3 2 0 . . -", "1 1 1 2 3 3 4 5 | 6 6 5 5 4 . . -", "4 4 5 6 8 . 6 . | 5 4 3 2 1 . . -", "- 4 6 5 3 1 -1 -1 | 0 . . . . - - -")
    R = ("7 . 7 . 4 4 4 4 | 5 5 4 . . - - -", "5 5 5 5 7 7 5 . | 8 7 5 . 4 . . -", "6 . 6 . 4 4 4 4 | 8 8 6 . . - - -", "4 5 5 6 6 7 7 8 | 8 8 6 6 7 . . -")
    C = {0: ("Mijn opa voer hier zachtjes, zijn vader net zo zacht", "mijn oma op de fiets had ons allang al ingehaald", "Een slak kwam langs met bagage", "en vroeg of het nog ging"),
         8: ("Zes! Zes! Zes kilometer per uur!", "We zijn er bijna, zegt de stuurman, elk uur!", "Zes! Zes! Zes en niet te hard!", "We zijn sinds dinsdag onderweg en we zijn net gestart!"),
         16: ("De wouten wilden flitsen, de camera viel in slaap", "Een eend ging ons voorbij en die eend die was te voet", "Mijn koffie is al koud", "en mijn dochter is getrouwd"),
         24: ("Zes! Zes! Zes kilometer per uur!", "Wie harder wil, die moet maar lopen, zegt de buur!", "Zes! Zes! Zes en wat een geluk!", "We komen nooit te laat, want ja, de klok is ook al stuk!")}
    for q in (0, 16): s.line(q, v, accordion, .30, 2, part=.92)
    for q in (8, 24): s.line(q, r, accordion, .48, 2, part=.92); [s.sing(q + 2 * k, t, w, "alex", 1., 1, also=[("bas", -7, .7), ("truus", 2, .45)]) for k, (t, w) in enumerate(zip(R, C[q]))]
    for q in (0, 16): [s.sing(q + 2 * k, t, w, "alex", 1., 0) for k, (t, w) in enumerate(zip(V, C[q]))]
    s.line(16, "- - - - 7 8 9 8 | 7 . 4 . - - - - | - - - - 8 9 10 9 | 8 . 6 . - - - - | - - - - 8 9 10 9 | 8 . 6 . - - - - | - - - - 10 9 8 6 | 7 . . . - - - -", fiddle, .28, 2)
    return s.done("modder")
def vollebak():
    """Farm-shed techno: a kick on every beat, a donk between them and a hook you cannot get rid of."""
    s = Song(158, 45, MINOR, 40); ch = [0, 0, 5, 5, 3, 3, 4, 4]; hook = "7 - 7 7 - 9 - 7 | 6 - 4 - 6 7 - - | 7 - 7 7 - 9 - 11 | 9 - 7 - 6 4 - - | 7 - 7 7 - 9 - 7 | 10 - 9 - 7 6 - - | 4 - 6 7 - 9 - 7 | 8 - 6 - 8 - 11 -"
    for b in range(40):
        c = ch[b % 8]; calm = 16 <= b < 22
        for k in range(4):
            if not calm: s.put(b * 4 + k, kick(1.5), .95); s.put(b * 4 + k + .5, donk(s.m(c, 1) - 12, .3), .62); s.put(b * 4 + k + .75, donk(s.m(c + (4 if k == 3 else 0), 1), .2), .28)
            if b >= 4: s.put(b * 4 + k + .5, hat(38), .36)
            if b >= 8 and k % 2 and not calm: s.put(b * 4 + k, clap(), .42, .3)
        if calm or b >= 24: [s.put(b * 4 + k, lead(s.m(c + i, 2), s.b * (3.8 if calm else .4)), .11 if calm else .13, .5) for k in ([0] if calm else [.5, 1.5, 2.5, 3.5]) for i in (0, 2, 4)]
        if 22 <= b < 24: [s.put(b * 4 + k / 4, snare(), .12 + .018 * (k + 16 * (b - 22))) for k in range(16)]
    for q in (8, 24, 32): s.line(q, hook, lead, .55, 1, part=.8)
    s.line(32, hook, lead, .26, 2, part=.5); s.cap(0, "(DJ Tweetakt zoekt de stekker)")
    s.sing(2, "0 0 0 . 0 0 . -", "Gevonden! Ja hoor!", "bas", .9, 0, talk=1); s.sing(6, "- - 4 . 4 . 4 . | 7 . . . . . - -", "Drie, twee, een, los!", "bas", .9, 0, also=[("geert", 0, .8)])
    for q, ls in ((8, ("Volle bak! Door de fuik!", "Paling in mijn schoen en een golf op mijn buik!", "Volle bak! Door het riet!", "Of dit is verzekerd? Nee, dat is het niet!")), (24, ("Volle bak! Door de fuik!", "Mijn moeder belt me op, maar ik ben even te druk!", "Volle bak! Door het riet!", "Een rem, die zit erop, maar die gebruik ik niet!")), (32, ("Volle bak! Nog een keer!", "De visser is zo boos, die wil een schadeclaim heer!", "Volle bak! Hou je vast!", "Mijn motor is gejat, maar hij is netjes gewast!"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, "7 . 7 . 7 . - 4 | 4 . 6 . . . - -" if k % 2 == 0 else "4 4 6 6 7 . 7 7 | 9 . 7 6 7 . - -", w, "geert", 1., 0, also=[("bas", 0, .8), ("alex", 0, .6)], scoop=.8, vib=.004)
    s.sing(16, "7 . . . 9 . 7 . | . . 6 . 4 . . .", "Even rustig nu", "truus", 1., 1, wet=.9); s.sing(18, "9 . . . 11 . . . | 9 . 7 . 6 . . -", "Voel de modder, adem in", "truus", 1., 1, wet=.9); s.sing(20, "10 . . . 9 . 7 . | 6 . 7 . 6 . 4 .", "Wees een met de modder", "truus", 1., 1, wet=.9)
    s.sing(22, "4 4 4 4 4 4 4 4 | 4 4 4 4 7 . . -", "En nu weer keihard, want ik heb nog een halve tank!", "bas", 1., 0, talk=1)
    return s.done("fuik")
def plompenblad():
    """Slow and sultry: electric piano, a drum box and a saxophone in the evening sun."""
    s = Song(82, 50, MAJOR, 24); ch = [3, 4, 2, 5, 3, 4, 0, 0, 3, 4, 2, 5, 1, 4, 0, 4, 3, 4, 2, 5, 1, 4, 0, 0]
    for b, c in enumerate(ch):
        for k, g in ((0, .24), (1.5, .16), (2.5, .19)): [s.put(b * 4 + k, rhodes(s.m(c + i, 1), s.b * 1.2), g, .5) for i in (0, 2, 4, 6)]
        for k, d, l in ((0, 0, 1.3), (1.5, 0, .4), (2, 4, .9), (3.5, 6, .4)): s.put(b * 4 + k, bass(s.m(c + d, -1), s.b * l), .85)
        s.put(b * 4, kick(.6), .6); s.put(b * 4 + 2.5, kick(.6), .42); [s.put(b * 4 + k, clap(), .30, .7) for k in (1, 3)]; [s.put(b * 4 + k / 2, hat(70), .20 if k % 2 else .11) for k in range(8)]
    s.line(0, "- - 4 5 7 . . . | 6 . 5 4 . . - - | - - 4 5 6 . 8 . | 7 . . . . . - - | - - 7 8 9 . 7 . | 8 . 6 . 4 . . . | 4 . . . . . . . | - - - - - - - -", sax, .50, 1, .7)
    r = "9 . . 7 9 . 7 . | 8 . . 6 4 . . . | 6 . . 4 6 . 8 . | 7 . 5 . 4 . . . | 5 . . 3 5 . 7 . | 6 . . 5 6 . 8 . | 7 . . . . . . . | - - - - 4 . 6 ."
    P = ("9 9 9 7 9 9 7 . | 8 8 6 6 4 . . .", "- 6 6 6 4 6 8 8 | 7 . 5 5 4 . . -", "5 5 5 3 5 7 7 . | 6 . 5 5 6 . . -", "- 7 7 7 7 5 4 . | 2 . 4 . . . . .")
    s.cap(0, "(zachte saxofoon)"); s.sing(3, "- - 0 0 0 0 0 0 | 0 0 0 . . - - -", "Goedenavond, eenzame schippers.", "bas", .9, 0, talk=1, size=.94); s.sing(6, "- 0 0 0 0 0 0 0 | 0 0 0 0 . - - -", "Je bilgepomp staat nog aan, schat.", "bas", .9, 0, talk=1, size=.94)
    for k, w in enumerate(("Kom maar bij mij op mijn plompenblad", "Het zakt een beetje en je wordt wat nat", "Er zit een kikker aan jouw kant", "Hij is van mij, hij houdt je hand")): s.sing(8 + 2 * k, P[k], w, "truus", 1., 1, .7, vib=.022, breath=.08, glide=.09, scoop=.8)
    for k, w in enumerate(("Kom maar bij mij op mijn plompenblad", "Nu zijn we allebei volkomen nat", "De zon gaat onder en de boot ook", "maar o, wat een romantische rook")): s.sing(16 + 2 * k, P[k], w, "truus", 1., 1, .7, also=[("bas", -7, .7)], vib=.022, breath=.08, glide=.09, scoop=.8)
    s.line(16, "- - - - - - 11 9 | . . - - - - 8 . | - - - - - - 10 8 | . . - - - - 7 9 | . . - - - - 12 11 | 10 . 8 . 6 . . . | 7 . . . . . . . | . . . . - - - -", sax, .36, 1, .7)
    return s.done("plomp")

def write(name, x):
    with tempfile.TemporaryDirectory() as d:
        f = os.path.join(d, "a.wav")
        with wave.open(f, "wb") as v: v.setnchannels(1); v.setsampwidth(2); v.setframerate(SR); v.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "1.5", os.path.join(OUT, f"radio_{name}.ogg")], check=True)

# Song, name of the file, station, title, points to unlock it.
SONGS = [("rondvaart", "rondvaart", "Radio Rondvaart", "Links een brug, rechts een brug", 24000), ("codepaars", "paars", "Radio Code Paars", "Code paars", 10000), ("brugopen", "brug", "Radio Slagboom", "De brug gaat open", 48000), ("loeizat", "loeizat", "Radio Loeizat", "Berta, geef nog wat gas", 29000), ("theedoek", "theedoek", "Radio Theedoek", "Dans met mij op het vlot", 56000),
 ("ijsvogel", "rietkraag", "Radio Rietkraag", "IJsvogel op mijn motorkap", 2500), ("zeskilometer", "modder", "Omroep Modderschroef", "Zes kilometer per uur", 8000), ("kerst", "kerstbal", "Radio Kerstbal", "Kerst op de Wieden", 4500), ("truuskwijt", "knotwilg", "Radio Knotwilg", "O Truus, waar is mijn boot", 16000),
 ("surfdeur", "deur", "Radio Deurpost", "Surfen op een deur", 21000), ("geenhaast", "drijftil", "Radio Drijftil", "Geen haast", 26000), ("vollebak", "fuik", "Piratenzender De Buitenboord", "Volle bak door de fuik", 38000), ("trekkoord", "koord", "Omroep Trekkoord", "Trek nog eens aan dat koord", 45000), ("zwaailicht", "sirene", "Sirene FM", "Zwaailicht in de nacht", 52000),
 ("beschoeiing", "waterpas", "Radio Waterpas", "Beschoeiing", 68000), ("tranen", "tranen", "Tranentrekker FM", "Tranen in de fuik", 85000), ("plompenblad", "plomp", "Zwoele Plomp FM", "Plompenblad voor jou", 105000),
 ("barones", "barones", "Radio Beulake", "Er staat geen wind", 20000), ("blazen", "blazen", "Propeller FM", "Blazen", 40000), ("ooievaar", "ooievaar", "Radio Ooievaar", "Klepper voor mij", 75000),
 ("petvanwouter", "blauw", "Radio Blauw", "De pet van Wouter", 12000), ("eendjes", "kwaak", "Kwaak FM", "Tweehonderd eendjes", 32000), ("zwemvest", "zwemvest", "Zwemvest FM", "Doe je zwemvest aan", 60000)]
SONGS.sort(key=lambda q: q[4])
def one(i):
    import songs
    f, name, station, title, points = SONGS[i]; s, info = getattr(songs, f)(); return dict(name=name, station=station, title=title, points=points, seconds=s.seconds, bars=s.bars, words=s.words), info
if __name__ == "__main__":
    # Names behind the command: only those songs are played again, the rest stay as they are. "praat" does the talking between them.
    import songs
    book = os.path.join(OUT, "radio.json"); old = json.load(open(book, encoding="utf8")); old = old if isinstance(old, dict) else {"stations": [], "ads": []}; had = {r["name"]: r for r in old["stations"]}; want = sys.argv[1:]
    with ProcessPoolExecutor(5) as ex:
        for r, info in ex.map(one, [i for i, q in enumerate(SONGS) if not want or q[1] in want]): print(info, flush=True); r["talk"] = had.get(r["name"], {}).get("talk", []); had[r["name"]] = r
        if not want or "praat" in want:
            jobs = [(f"{n}_{i}", w, t) for n, (w, ts) in songs.TALK.items() for i, t in enumerate(ts)] + [(f"ad_{i}", w, t) for i, (w, t) in enumerate(songs.ADS)]
            sec = dict(ex.map(songs.talk, jobs)); line = {n: dict(file=n, seconds=sec[n], text=t) for n, _, t in jobs}
            for n in had: had[n]["talk"] = [line[k] for k in line if k.startswith(n + "_")]
            old["ads"] = [line[k] for k in line if k.startswith("ad_")]
    for q in SONGS:
        if q[1] in had: had[q[1]].update(station=q[2], title=q[3], points=q[4])
    json.dump({"stations": [had[q[1]] for q in SONGS if q[1] in had], "ads": old["ads"]}, open(book, "w", encoding="utf8"), ensure_ascii=False, indent=1)
