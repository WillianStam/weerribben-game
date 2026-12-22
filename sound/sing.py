"""A singer: takes a free Dutch speaking voice (Piper, all four CC0) and puts it on a melody.
Every vowel starts on its note and is stretched to fill it, consonants keep their own length, and the pitch is replaced
by that of the tune (WORLD vocoder). Needs piper-tts, onnx and pyworld, and the voices in the folder VOICES points to."""
import os, re, sys
import numpy as np
SR = 22050; HOP = 5.0
DIR = os.environ.get("VOICES", "models")
VOICES = {"geert": "nl_NL-ronnie-medium", "bas": "nl_NL-pim-medium", "alex": "nl_NL-alex-medium", "truus": "nl_BE-nathalie-medium"}
VOWELS = set("aɑeɛiɪoɔuyʏøœəʌɐæɒʊɵɜɘɚɨʉ"); MARKS = set("ːˑ̃ˈˌ")
_loaded = {}; _said = {}

def load(who):
    from piper_tts import PiperVoice
    if who not in _loaded: _loaded[who] = PiperVoice.load(os.path.join(DIR, VOICES[who] + ".onnx"), include_alignments=True)
    return _loaded[who]

def say(who, text, pace=1.0):
    """Speech plus a list of [sound, start, end] in seconds."""
    from piper_tts import SynthesisConfig
    key = (who, text, pace)
    if key in _said: return _said[key]
    xs, marks, at = [], [], 0.0
    for c in load(who).synthesize(text, SynthesisConfig(length_scale=pace, noise_scale=.45, noise_w_scale=.2), include_alignments=True):
        x = c.audio_float_array.astype(float); t = at
        for a in c.phoneme_alignments: d = a.num_samples / SR; marks.append([a.phoneme, t, t + d]); t += d
        xs.append(x); at += len(x) / SR
    _said[key] = np.concatenate(xs), marks
    return _said[key]

def syllables(marks):
    """Splits the sounds into vowels and what stands between them: [start, end] of each vowel, and per gap the place where a word ends."""
    vow, gaps, run, word, cut = [], [], None, 0, None
    seen_space = False
    for p, a, b in marks:
        core = [c for c in p if c not in MARKS]
        if core and core[0] in VOWELS:
            if run is None or seen_space:
                if run is not None: vow.append(run); gaps.append(cut)
                run = [a, b]; cut = None; closed = False
            elif closed: vow.append(run); gaps.append(cut); run = [a, b]; cut = None; closed = False
            else: run[1] = b
            seen_space = False
        elif p in (" ", ",", ".", "!", "?", ";", ":", "$", "^", "_", "-"):
            if run is not None and cut is None and p != "_": cut = a
            if p == " ": seen_space = True
        elif core: closed = True
        elif run is not None and not closed: run[1] = b      # a length mark belongs to the vowel
    if run is not None: vow.append(run); gaps.append(cut)
    return vow, gaps

def warp(sp, ratio):
    """Moves the formants: below 1 a bigger singer, above 1 a smaller one."""
    if ratio == 1: return sp
    n = sp.shape[1]; q = np.clip(np.arange(n) / ratio, 0, n - 1); i = np.minimum(q.astype(int), n - 2); f = q - i
    return np.exp(np.log(sp[:, i]) * (1 - f) + np.log(sp[:, i + 1]) * f)

def sing(who, text, notes, size=1.0, vib=.018, rate=5.6, glide=.055, scoop=.0, breath=0., seed=1, pace=1.0, talk=0):
    """notes: one [start, seconds, midi] for each syllable. talk: keep the melody of speech, only take the rhythm. Returns sound and the moment it starts (a little before the first note)."""
    import pyworld as pw
    x, marks = say(who, text, pace); vow, cuts = syllables(marks)
    if len(vow) != len(notes): raise ValueError("%d noten voor %d lettergrepen: %s | %s" % (len(notes), len(vow), text, "".join(m[0] for m in marks)))
    f0, tt = pw.harvest(x, SR, f0_floor=60, f0_ceil=420, frame_period=HOP); f0 = pw.stonemask(x, f0, tt, SR); sp = warp(pw.cheaptrick(x, f0, tt, SR), size); ap = pw.d4c(x, f0, tt, SR)
    first = next(a for p, a, b in marks if p not in "^_ "); last = max(b for p, a, b in marks if p not in "$_ .!?,")
    lead = min(vow[0][0] - first, .30); t0 = notes[0][0] - lead; end = notes[-1][0] + notes[-1][1]
    # Knots: moment in the song -> moment in the speech.
    K = [(t0, vow[0][0] - lead)]
    def vowel(i, a, b):
        s0, s1 = vow[i]; n = s1 - s0; e = min(.045, n * .3); K.append((a, s0))
        if b - a > n and b - a > 3 * e: K.extend([(a + e, s0 + e), (b - e, s1 - e)])
        K.append((b, s1))
    hush = []
    for i, (a, d, _) in enumerate(notes):
        if i + 1 < len(notes):
            b = notes[i + 1][0]; g0, g1 = vow[i][1], vow[i + 1][0]; cut = min(max(cuts[i] if cuts[i] is not None else g0, g0), g1); space = b - a
            if space - d > .16 and cuts[i] is not None:        # a rest: finish the word, be quiet, start the next one
                coda = min(cut - g0, d * .5); on = min(g1 - cut, .28); vowel(i, a, a + d - coda); K.append((a + d, cut)); hush.append((a + d, b - on)); K.append((b - on, g1 - on))
            else: vowel(i, a, b - min(g1 - g0, space * .5))
        else: coda = min(last - vow[i][1], d * .4); vowel(i, a, end - coda); K.append((end, vow[i][1] + coda))
    K = np.array(K); K[:, 0] = np.maximum.accumulate(K[:, 0] + np.arange(len(K)) * 1e-6)
    t = np.arange(t0, end + .03, HOP / 1000); src = np.interp(t, K[:, 0], K[:, 1]) / (HOP / 1000); i = np.clip(src.astype(int), 0, len(f0) - 2); w = (src - i)[:, None]
    S = np.exp(np.log(sp[i]) * (1 - w) + np.log(sp[i + 1]) * w); A = ap[i] * (1 - w) + ap[i + 1] * w; voiced = f0[np.clip(np.round(src).astype(int), 0, len(f0) - 1)] > 0
    rs = np.random.default_rng(seed); m = np.zeros(len(t)); wob = np.zeros(len(t)); inside = np.zeros(len(t), bool)
    for j, (a, d, n) in enumerate(notes):
        k = t >= (a - glide * .6 if j else -9); m[k] = n - scoop * np.exp(-np.maximum(t[k] - a, 0) * 14)
        k = (t >= a) & (t < a + d); q = t[k] - a; wob[k] = np.clip((q - .22) * 4, 0, 1) * np.sin(2 * np.pi * rate * q)
    for j, (a, d, n) in enumerate(notes): s0 = np.interp(a, K[:, 0], K[:, 1]); inside |= (t >= a + .01) & (src * HOP / 1000 < vow[j][1]) & (t < a + d)
    n = max(3, int(glide * 1000 / HOP) | 1); ker = np.hanning(n + 2)[1:-1]; m = np.convolve(np.pad(m, n // 2, "edge"), ker / ker.sum(), "valid")
    drift = np.convolve(rs.normal(0, 1, len(t) + 60), np.hanning(61) / 30, "valid")[:len(t)] * .05
    f = 440 * 2 ** ((m + drift - 69) / 12) * (1 + vib * wob); voiced |= inside; A[inside] = np.minimum(A[inside], .35 + breath)
    if talk:
        k = f0 > 0; own = np.exp(np.interp(src, np.flatnonzero(k), np.log(f0[k]))); f = own
    if breath: A = np.clip(A + breath * np.linspace(.2, 1, A.shape[1]), 0, 1)
    y = pw.synthesize(np.where(voiced, f, 0.), S.copy(order="C"), np.clip(A, 1e-3, 1).copy(order="C"), SR, HOP)
    # Even out the syllables, as a singer close to the microphone does.
    e = np.sqrt(np.convolve(y ** 2, np.ones(1102) / 1102, "same")) + 1e-4; y = y * np.minimum((e.max() * .75 / e) ** .55, 4)
    ty = t0 + np.arange(len(y)) / SR; g = np.ones(len(y))
    for a, b in hush: g *= 1 - np.clip(np.minimum((ty - a) / .02, (b - ty) / .02), 0, 1)
    g *= np.clip((ty - t0) / .01, 0, 1) * np.clip((ty[-1] - ty) / .04, 0, 1)
    return y * g / (np.abs(y * g).max() + 1e-9), t0
