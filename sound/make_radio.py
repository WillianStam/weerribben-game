"""Composes and plays the songs of the boat radio: all original, all from code. Writes game/sounds/radio_*.ogg and radio.json.
Notes are numbers in the scale of the song (0 = root, 7 = an octave higher), '.' holds, '-' rests; two marks per beat."""
import json, os, subprocess, sys, tempfile, wave
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from scipy.signal import butter, lfilter, sosfilt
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
rs = np.random.default_rng(3)
def kick(hard=1.): t = T(.26); x = np.sin(2 * np.pi * (46 * t + 105 * (1 - np.exp(-t * 34)) / 34)) * np.exp(-t * 13); return np.tanh(x * 2.2 * hard) * .9
def snare(): t = T(.2); return band(rs.normal(0, 1, len(t)), 900, 9000) * np.exp(-t * 24) * .55 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30) * .5
def brush(): t = T(.12); return band(rs.normal(0, 1, len(t)), 2200, 9000) * np.exp(-t * 36) * .5
def hat(d=60): t = T(.12); return band(rs.normal(0, 1, len(t)), 6500, 14000) * np.exp(-t * d) * .5
def clap(): t = T(.22); return band(rs.normal(0, 1, len(t)), 800, 5000) * sum(np.exp(-np.maximum(t - d, 0) * 45) * (t >= d) for d in (0, .011, .024)) * .45

class Song:
    def __init__(s, bpm, root, scale, bars, swing=0.):
        s.b, s.root, s.scale, s.swing, s.n = 60 / bpm, root, scale, swing, int(round(bars * 4 * 60 / bpm * SR)); s.x = np.zeros(s.n); s.wet = np.zeros(s.n)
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
            for note in q[i].split("+"): s.put(bar * 4 + i / 2, inst(s.m(int(note), o), (j - i) / 2 * s.b * part, **k), g, wet)
            i = j
    def done(s, name, room=.22):
        w = np.zeros(s.n)
        for d, g in ((.031, .5), (.047, .42), (.071, .36), (.113, .28), (.167, .2), (.241, .13)): w += np.roll(s.wet, int(d * SR)) * g
        x = s.x + low(w, 3500) * room * 3; X = np.fft.rfft(x); X[np.fft.rfftfreq(s.n, 1 / SR) < 38] = 0; x = np.fft.irfft(X, s.n)
        x = np.tanh(x / np.percentile(np.abs(x), 99.5) * 1.05); x = x / np.abs(x).max() * .82
        with tempfile.TemporaryDirectory() as d:
            f = os.path.join(d, "a.wav")
            with wave.open(f, "wb") as v: v.setnchannels(1); v.setsampwidth(2); v.setframerate(SR); v.writeframes((x * 32767).astype("<i2").tobytes())
            o = os.path.join(OUT, f"radio_{name}.ogg"); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2.5", o], check=True)
        F = np.fft.rfftfreq(s.n, 1 / SR); P = np.abs(np.fft.rfft(x)) ** 2
        return s.n / SR, "%-8s %.1f s  rms %.2f  zwaartepunt %4.0f Hz  %d kB" % (name, s.n / SR, np.sqrt((x ** 2).mean()), (F * P).sum() / P.sum(), os.path.getsize(o) / 1024)

def ijsvogel():
    """Swamp country: stomping bass, banjo rolls, a dirty guitar and a fiddle that thinks it is a bird."""
    s = Song(112, 45, MIXO, 32, .30); A, B = [0, 0, 3, 0, 0, 0, 4, 0], [3, 3, 0, 0, 3, 3, 4, 4]; ch = (A + B) * 2
    for b, c in enumerate(ch):
        for k in range(4): s.put(b * 4 + k, bass(s.m([c, c + 4, c, c + 2][k], 0), s.b * .8), .75); s.put(b * 4 + k, kick(.7) if k % 2 == 0 else snare(), .62 if k % 2 == 0 else .42)
        for k in range(8): s.put(b * 4 + k / 2, brush(), .22 if k % 2 else .13)
        roll = [0, 2, 4, 7, 4, 2, 7, 4] if b % 2 else [4, 2, 0, 7, 2, 4, 0, 2]
        for k, r in enumerate(roll): s.put(b * 4 + k / 2, banjo(s.m(c + r, 1), .45), .34, .2)
        if b // 8 % 2 == 0: s.line(b, "0 - 0 2 - 3 2 0" if b % 2 == 0 else "- 6 0 - 2 . - -", guitar, .42, 1 if c == 0 else 1)
        else: [s.put(b * 4 + k, guitar(s.m(c + i, 1), s.b * .9), .17, .2) for k in (1, 3) for i in (0, 2, 4)]
    hook = "4 . 5 4 2 . 0 . | 2 . 4 . 2 . . - | 3 . 5 3 2 . 0 . | -1 . 0 . 0 . . - | 7 . 7 6 5 . 4 . | 5 . 7 . 5 . . - | 4 . 5 4 2 . 3 . | 4 . . . 4 . 2 ."
    for q in (8, 24): s.line(q, hook, fiddle, .34, 2); s.line(q, hook, voice, .42, 1, vowels=("oe", "a"))
    s.line(16, "7 . . 6 4 . 2 . | 3 4 2 . 0 . . - | 5 . . 3 5 7 5 . | 4 . . . . . . - | 7 . 9 7 6 . 4 . | 6 7 4 . 2 . . - | 4 3 2 0 2 3 4 5 | 7 . . . . . . -", fiddle, .36, 2)
    return s.done("rietkraag")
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
    for q in (0, 16): s.line(q, v, accordion, .55, 2, part=.92)
    for q in (8, 24): s.line(q, r, accordion, .48, 2, part=.92); s.line(q, r, voice, .50, 1, vowels=("o", "ie"), part=.9)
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
        if b % 8 == 7 or b in (1, 3): s.put(b * 4 + 3, voice(57, s.b * .8, ("e", "ie")), .55, .5); s.put(b * 4 + 2, voice(57, s.b * .4, ("e", "ie")), .45, .5)
    for q in (8, 24, 32): s.line(q, hook, lead, .55, 1, part=.8)
    s.line(32, hook, lead, .26, 2, part=.5); s.line(16, "7 . . . 9 . . . | 7 . . . . . - - | 9 . . . 11 . . . | 9 . . . . . - - | 10 . . . 9 . 7 . | 6 . 7 . 6 . 4 .", voice, .5, 1, vowels=("oe", "o"))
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
    s.line(8, r, voice, .50, 1, .7, vowels=("oe", "a")); s.line(16, r, voice, .38, 1, .7, vowels=("oe", "a")); s.line(16, "- - - - - - 11 9 | . . - - - - 8 . | - - - - - - 10 8 | . . - - - - 7 9 | . . - - - - 12 11 | 10 . 8 . 6 . . . | 7 . . . . . . . | . . . . - - - -", sax, .36, 1, .7)
    return s.done("plomp")

# Station, title, points to unlock it, and the words: one line at each of the bars in AT.
AT = {"rietkraag": [0, 1, 2, 3, 4, 5, 6, 7, *range(8, 32, 2)], "modder": range(0, 32, 2), "fuik": [0, 4, 8, 10, 12, 14, 16, 19, 22, 24, 28, 32, 36], "plomp": range(0, 24, 2)}
BARS = {"rietkraag": 32, "modder": 32, "fuik": 40, "plomp": 24}
SONGS = [
 (ijsvogel, "rietkraag", "Radio Rietkraag", "IJsvogel op mijn motorkap", 5000, ["", "", "Ik had een plan, ik had een boot", "ik had een halfje bruin", "Mijn schroef zat vast in iemands net", "mijn anker in zijn tuin", "Toen landde er iets blauws op mijn motor", "en het keek me heel streng aan", "IJsvogel, ijsvogel, zit niet op mijn kap", "die is tachtig graden, straks ben je een hap", "IJsvogel, ijsvogel, wijs me nou de weg", "Hij wees naar links. Daar lag een heg.", "", "(vioolsolo, gespeeld door een neef)", "", "(de neef weet niet hoe hij moet stoppen)", "IJsvogel, ijsvogel, jij hebt mooi praten", "jij hebt geen APK en geen lekke platen", "IJsvogel, ijsvogel, blijf nog even hier", "Hij vloog weg. Met mijn laatste bier."]),
 (zeskilometer, "modder", "Omroep Modderschroef", "Zes kilometer per uur", 20000, ["Mijn opa voer hier zachtjes, zijn vader net zo zacht", "mijn oma op de fiets had ons allang ingehaald", "Een slak kwam langs met bagage", "en vroeg of het nog ging", "Zes! Zes! Zes kilometer per uur!", "we zijn er bijna, zegt de stuurman, elk uur!", "Zes! Zes! Zes, en niet te hard!", "we zijn sinds dinsdag onderweg, en we zijn net gestart", "De politie wou ons flitsen", "de camera viel in slaap", "Een eend ging ons voorbij", "en die liep", "Zes! Zes! Zes kilometer per uur!", "mijn koffie is al koud, en mijn dochter al getrouwd", "Zes! Zes! Zes, wat een geluk!", "we komen nooit te laat, want de klok is ook al stuk"]),
 (vollebak, "fuik", "Piratenzender De Buitenboord", "Volle bak door de fuik", 50000, ["(DJ Tweetakt zoekt de stekker)", "(gevonden)", "Volle bak! Door de fuik!", "Paling in mijn schoen en een golf op mijn buik!", "Volle bak! Door het riet!", "Of mijn verzekering dit dekt? Nee, dat doet ze niet!", "Even rustig nu...", "voel de modder... wees de modder...", "Visser boos! Nog een keer!", "Volle bak! Door de fuik!", "Moeder belt! Ik neem niet op, ik ben even te druk!", "Volle bak! Door het riet!", "Waar de rem zit weet ik wel, maar gebruiken doe ik niet!"]),
 (plompenblad, "plomp", "Zwoele Plomp FM", "Plompenblad voor jou", 100000, ["(zachte saxofoon)", "Goedenavond, eenzame schippers", "(de saxofoon kijkt je aan)", "Je bilgepomp staat nog aan, schat", "Kom maar op mijn plompenblad", "het zakt een beetje, je wordt wat nat", "Er zit een kikker aan jouw kant", "hij is van mij, hij houdt je hand", "Kom maar op mijn plompenblad", "nu zijn we allebei zeiknat", "De zon gaat onder, de boot ook", "maar o, wat hing er een romantische rook"])]
def one(i): f, name, *_ = SONGS[i]; sec, info = f(); return name, sec, info
if __name__ == "__main__":
    out = []
    with ProcessPoolExecutor(4) as ex:
        for (f, name, station, title, points, words), (_, sec, info) in zip(SONGS, ex.map(one, range(len(SONGS)))): print(info); out.append(dict(name=name, station=station, title=title, points=points, seconds=round(sec, 3), bars=BARS[name], words=list(map(list, zip(AT[name], words, strict=True)))))
    json.dump(out, open(os.path.join(OUT, "radio.json"), "w", encoding="utf8"), ensure_ascii=False, indent=1)
