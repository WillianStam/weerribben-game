"""Gives the balloons a voice: every Dutch line people shout in the game, spoken by the four free (CC0) Piper voices and
then pushed up into a shout. The lines are read from the scripts, so text and sound cannot drift apart.
Run with the Python that has piper-tts and pyworld, VOICES pointing at the folder with the voices, and ffmpeg around."""
import os, re, subprocess, sys, tempfile, wave
import numpy as np
import pyworld as pw
from scipy.signal import butter, sosfilt
from sing import SR, HOP, say, sing, warp
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = os.path.join(HERE, "..", "game"); OUT = os.path.join(GAME, "sounds")
WHO = ["alex", "truus", "bas", "geert"]
# Who says it best: a speech recogniser listened to all four (see pick).
BEST = {'halloveerman': 'bas', 'woehoe': 'truus', 'whoehoe': 'alex', 'jaaaa': 'truus', 'h': 'alex', 'hahaha': 'alex', 'springeens': 'bas', 'doeeenseendrift': 'truus', 'volgas': 'bas', 'stopeveneenfoto': 'geert', 'doorhetriet': 'alex', 'maakeenseenrondje': 'truus', 'rustigaan': 'truus',
     'zesiszes': 'truus',
     'mijnsloffen': 'bas',
     'hgek': 'bas',
     'ikkenjeoom': 'geert',
     'kijkuitjoh': 'geert',
     'mijnkoffie': 'alex',
     'asociaal': 'truus',
     'ikbelwouter': 'truus',
     'doenormaal': 'bas',
     'nogeenkeer': 'alex',
     'bommetje': 'alex',
     'dietelt': 'alex',
     'gooimaarlos': 'truus',
     'komerbij': 'geert',
     'wieheefterijs': 'bas',
     'datwaseenzes': 'bas',
     'idioot': 'truus',
     'mijnlak': 'alex',
     'golven': 'bas',
     'benjijgek': 'geert',
     'mijnwijn': 'bas',
     'kanhetwatzachter': 'truus',
     'ikhebvoorrang': 'geert',
     'mijnvis': 'bas',
     'wegzijnze': 'geert',
     'drieuur': 'bas',
     'mijndobber': 'truus',
     'hneemmemee': 'geert',
     'hebjenogeentouw': 'alex',
     'iklighieraleenuur': 'geert',
     'harder': 'truus',
     'nogzoeen': 'alex',
     'blubnogeenkeer': 'alex',
     'mijnzwembroek': 'geert',
     'datdeedjeexpres': 'alex',
     'waterinmijnneus': 'truus',
     'dieteltniet': 'alex',
     'hmagikmee': 'bas',
     'hebjenogplek': 'geert',
     'hierheen': 'geert',
     'wijhebbenbitterballen': 'bas',
     'mijnhaar': 'geert',
     'mijnbier': 'bas',
     'handjesomhoog': 'truus',
     'gooieenlijntjeuit': 'geert',
     'klompjegeldgraag': 'geert',
     'tolindeklomp': 'geert',
     'eerstbetalendanwater': 'geert',
     'knopentellenniet': 'geert',
     'rustigaanikbendebaashier': 'geert',
     'wateenjoekel': 'truus',
     'gooimaarterug': 'bas',
     'hijkijktmeaan': 'alex',
     'diegaatopdebarbecue': 'truus',
     'ikhadhembijna': 'geert'}
# Not words but noises: [what to say, notes: start, seconds, height]. Heights are for a man, a woman goes up by seven.
NOISE = {"woehoe": ("woehoe", [(0, .20, 60), (.20, .70, 69)], 3), "whoehoe": ("woehoe", [(0, .26, 57), (.26, .85, 70)], 5), "h": ("hee", [(0, .75, 66)], 6),
    "jaaaa": ("ja", [(0, .95, 67)], 7), "hahaha": ("ha, ha, ha, ha", [(0, .13, 65), (.19, .13, 64), (.37, .13, 62), (.55, .16, 59)], 1)}

def slug(s): return re.sub("[^a-z0-9]", "", s.lower())

def lines():
    read = lambda f: open(os.path.join(GAME, "scripts", f), encoding="utf8").read()
    strings = lambda t: [q.replace('\\"', "") for q in re.findall(r'"((?:\\.|[^"\\])*)"', t)]
    got = []
    t = read("shout.gd")
    for who in ("kant", "vlot", "boot", "visser"): got += strings(re.search(r'"%s": \[(.*?)\]' % who, t).group(1))
    for f, names in (("mate.gd", ("ASK", "WHEE", "OFF")), ("guests.gd", ("ASK", "WHEE", "WISH")), ("sluis.gd", ("WORDS",)), ("vissen.gd", ("WOW",))):
        for n in names: got += strings(re.search(r'const %s := \[(.*)\]' % n, read(f)).group(1))
    return list(dict((slug(q), q) for q in got).items())

def shout(who, text, up=1.32, wide=1.4):
    x, _ = say(who, text, 1.22 if who == "alex" else 1.12)
    f0, t = pw.harvest(x, SR, f0_floor=60, f0_ceil=420, frame_period=HOP); f0 = pw.stonemask(x, f0, t, SR)
    sp = warp(pw.cheaptrick(x, f0, t, SR), 1.04); ap = pw.d4c(x, f0, t, SR); k = f0 > 0
    mid = np.exp(np.log(f0[k]).mean()); f = np.where(k, mid * up * (np.maximum(f0, 1) / mid) ** wide, 0.0)
    # Louder means more in the top than in the bottom.
    hz = np.linspace(0, SR / 2, sp.shape[1]); sp = sp * (1 + 5 * np.clip((hz - 700) / 2200, 0, 1)) ** 1.0
    return pw.synthesize(np.clip(f, 0, 620), sp.copy(order="C"), ap, SR, HOP)

def make(i, name, text, who, out=OUT):
    if name in NOISE:
        words, notes, scoop = NOISE[name]; h = 5 if who == "truus" else 0
        x, _ = sing(who, words, [(a, d, n + h - (4 if who == "geert" else 0)) for a, d, n in notes], scoop=scoop, glide=.14, vib=.012, seed=i)
    else: x = shout(who, text)
    x = sosfilt(butter(2, 170, "high", fs=SR, output="sos"), x); x = np.tanh(2.2 * x / np.abs(x).max())
    on = np.flatnonzero(np.abs(x) > .03); x = x[max(on[0] - 200, 0):on[-1] + 900]
    # The houses on the other side of the water.
    y = np.concatenate([x, np.zeros(int(.22 * SR))])
    for d, g in ((.075, .16), (.13, .09)): n = int(d * SR); y[n:n + len(x)] += sosfilt(butter(1, 1800, fs=SR, output="sos"), x) * g
    y[-1500:] *= np.linspace(1, 0, 1500); y = y / np.abs(y).max() * .85; y *= min(1, .23 / np.sqrt((y ** 2).mean()))
    with tempfile.TemporaryDirectory() as d:
        f = os.path.join(d, "a.wav")
        with wave.open(f, "wb") as v: v.setnchannels(1); v.setsampwidth(2); v.setframerate(SR); v.writeframes((y * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "1.5", os.path.join(out, "roep_%s.ogg" % name)], check=True)
    print("%-26s %-6s %.2f s  %s" % (name, who, len(y) / SR, text), flush=True)

def pick():
    """Every line that is not in BEST yet, by every voice, heard by a speech recogniser (faster-whisper). Prints who is understood best, for BEST."""
    import difflib
    import soundfile as sf
    from scipy.signal import resample_poly
    from faster_whisper import WhisperModel
    m = WhisperModel("small", device="cpu", compute_type="int8", cpu_threads=6); used = dict.fromkeys(WHO, 0); best = {}
    with tempfile.TemporaryDirectory() as d:
        for i, (name, text) in enumerate(lines()):
            if name in NOISE or name in BEST: continue
            got = []
            for who in WHO:
                make(i, name, text, who, d); x, sr = sf.read(os.path.join(d, "roep_%s.ogg" % name)); s, _ = m.transcribe(resample_poly(x, 320, 441).astype("f4"), language="nl", beam_size=5, condition_on_previous_text=False)
                heard = slug(" ".join(q.text for q in s)); got.append((difflib.SequenceMatcher(None, heard, slug(text)).ratio() - .012 * used[who], who, heard))
            r, who, heard = max(got); used[who] += 1; best[name] = who; print("%.2f %-6s %s <- %s" % (r, who, name, heard), flush=True)
    print(best)

if __name__ == "__main__":
    if sys.argv[1:] == ["kies"]: pick(); sys.exit()
    for i, (name, text) in enumerate(lines()):
        if len(sys.argv) < 2 or name in sys.argv[1:]: make(i, name, text, BEST.get(name, WHO[i % 4]))
