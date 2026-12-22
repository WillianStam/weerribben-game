"""The newer songs of the boat radio, in the same way as those in make_radio.py."""
import numpy as np
from make_radio import *
import make_radio as mr

def strum(s, b, d, kinds, inst=guitar, g=.2, o=1, sec=.4, wet=.1, seven=False):
    for k in kinds: [s.put(b * s.beats + k + i * .012, inst(s.m(d + i2, o), s.b * sec), g, wet) for i, i2 in enumerate((0, 2, 4, 6) if seven else (0, 2, 4))]
def steel(m, sec):
    """A crying slide guitar."""
    t = T(sec); f = hz(m) * 2 ** (-1.6 / 12 * np.exp(-t * 7)) * (1 + .007 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - .2) * 4, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(np.sin(h * ph) / h ** 1.6 for h in range(1, 9)) * np.exp(-t * .8) * env(len(t), .03, .08) * .6
def organ(m, sec): t = T(sec); f = hz(m); return sum(np.sin(2 * np.pi * f * h * t) * a for h, a in ((1, 1), (2, .7), (3, .5), (4, .3), (6, .15))) * env(len(t), .006, .03) * .35
def synbass(m, sec):
    t = T(sec); x = saw(hz(m), t) + .5 * saw(hz(m) * 1.006, t); return np.tanh(1.4 * low(x, 900, 2)) * np.exp(-t * 3) * env(len(t), .003, .02) * .8
def pad(m, sec): t = T(sec); return low(sum(saw(hz(m) * d, t) for d in (.992, 1., 1.009)), 1700) * env(len(t), .25, .3) * .25
def bigsnare(): t = T(.4); return (band(rs.normal(0, 1, len(t)), 500, 8000) * np.exp(-t * 7) * (t < .24) + np.sin(2 * np.pi * 180 * t) * np.exp(-t * 22)) * .6
def bell(m, sec=1.2): t = T(sec); f = hz(m); return (np.sin(2 * np.pi * f * t + 2 * np.exp(-t * 6) * np.sin(2 * np.pi * f * 3.5 * t))) * np.exp(-t * 4) * .5

def truuskwijt():
    """Country: a man, a boat, and a woman who left with the better one of the two."""
    s = Song(112, 43, MAJOR, 40, .12); ch = [0, 0, 3, 3, 0, 0, 4, 4] * 5
    for b in range(40):
        c = 0 if b == 39 else 4 if b == 38 else ch[b]; full = b >= 4
        for k in (0, 2): s.put(b * 4 + k, bass(s.m(c + (4 if k else 0), 0) - (12 if c > 2 else 0), s.b * .8), .8)
        strum(s, b, c, (1, 3), guitar, .20, 1, .3); [s.put(b * 4 + k / 2, banjo(s.m(c + [0, 2, 4, 7, 4, 2, 4, 2][k], 2), .3), .30) for k in range(8)]
        if full:
            for k in (0, 2): s.put(b * 4 + k, kick(.7), .55)
            for k in range(8): s.put(b * 4 + k / 2, brush(), .34 if k in (2, 6) else .16)
    s.line(0, "- - 4 . 7 . . . | . . 9 . 7 . . . | - - 5 . 7 . . . | 4 . . . . . . -", steel, .55, 2, .6); s.cap(0, "(een gitaar die huilt)")
    v = ("- 4 4 4 4 . 5 4 | 2 . 2 . 0 . . -", "- 3 3 3 3 . 4 5 | 5 . 4 . 3 . . -", "- 4 4 4 4 . 5 4 | 2 . 2 . 4 . . -", "- 4 4 3 2 . 1 . | 1 . . . . . - -")
    r = ("7 7 . 7 7 . 5 . | 4 . 5 . 7 . . -", "8 8 . 8 7 . 5 . | 3 . . . . . - -", "7 7 . 7 7 . 5 . | 4 . 4 . 2 . . -", "- 1 1 1 2 . 3 . | 4 . 4 . 7 . . .")
    for q, m, ls in ((4, v, ("Mijn vrouw die is vertrokken", "ze nam de punter mee", "Het huis is nu zo rustig", "en ik mis die boot voor twee")), (12, r, ("O Truus, waar is mijn boot nou?", "Ik mis hem elke dag", "Jij mag best blijven zwemmen", "maar hij had nieuwe lak")), (24, v, ("Ze schreef me nog een kaartje", "vanaf het Beulakermeer", "De motor loopt als zonneschijn", "en jou mis ik niet meer")), (32, r, ("O Truus, waar is mijn boot nou?", "Ik slaap hier op de kant", "Die boot die kon niet praten", "dat vond ik zo charmant"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "bas", 1., 1, .4, also=[("truus", 2, .35)] if m is r else (), scoop=1.2, glide=.08, vib=.02)
    s.line(20, "- - 7 . 9 . 7 . | 5 . . . 4 . . . | - - 7 . 8 . 7 . | 4 . . . . . . -", steel, .6, 2, .6); s.cap(20, "(de hond kijkt ook sip)")
    for q in (12, 32): s.line(q, "- - - - - - 9 . | 11 . . . . . . -", steel, .25, 2, .6)
    return s.done("knotwilg", .18)

def geenhaast():
    """Reggae from a floating island that has come loose."""
    s = Song(74, 45, MAJOR, 28); ch = [0, 0, 3, 4] * 7; bl = ("0 - 0 2 4 . - -", "- - 0 . 2 4 5 .", "0 - 0 2 4 . - -", "4 - 4 . 2 - 1 -")
    for b in range(28):
        c = ch[b]
        for i, n in enumerate(bl[b % 4].split()):
            if n not in ".-": s.put(b * 4 + i / 2, bass(s.m(c + int(n) - (c > 0) * 7 if b % 4 != 3 else int(n), 0) - 0, s.b * .75), 1.0)
        for k in (.5, 1.5, 2.5, 3.5): [s.put(b * 4 + k, band(guitar(s.m(c + i, 1), .08), 500, 6000), .30, .25) for i in (0, 2, 4)]; [s.put(b * 4 + k + e, organ(s.m(c + i, 1), .10), .16, .2) for e in (0, .25) for i in (0, 2, 4)]
        s.put(b * 4 + 2, kick(.9), .8); s.put(b * 4 + 2, brush(), .7, .5)
        for k in range(8): s.put(b * 4 + k / 2, hat(70), .30 if k % 2 else .16)
        if b % 4 == 3: [s.put(b * 4 + 3 + k / 4, tom(180 - 20 * k), .4, .6) for k in range(4)]
    v = ("- 4 4 4 5 4 2 . | 2 . 0 . . - - -", "- 5 5 5 7 5 4 . | 6 . 4 . . - - -")
    r = ("7 . 7 . 5 . 4 . | - 4 5 4 2 . . -", "8 . 7 . 5 . 5 . | - 6 6 5 4 . . -")
    s.cap(0, "(dit eiland drijft weg, geeft niks)")
    for q, m, ls in ((4, v, ("De brug die staat al open", "en niemand vaart erdoor", "Ik heb nog dertien mails te gaan", "die lees ik na mijn dood")), (12, r, ("Geen haast! Geen haast! De bodem is dichtbij", "Geen haast! Geen haast! De sluis gaat ook voorbij")), (20, v, ("Mijn baas die stond te bellen", "de telefoon die dreef")), (24, r, ("Geen haast! Geen haast! De bodem is dichtbij", "Geen haast! Geen haast! De maandag kan niet bij"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k % 2], w, "alex", 1., 1 if m is v else 1, .5, also=[("truus", 2, .4), ("bas", -7, .5)] if m is r else (), vib=.012, scoop=.7, glide=.08)
    s.line(16, "- - 7 5 4 . . . | - - 5 7 9 . . . | - - 10 9 7 . 5 . | 6 . 4 . . . - -", organ, .5, 2, .6); s.cap(16, "(orgel, gespeeld door een meerkoet)")
    return s.done("drijftil", .24)

def tranen():
    """A tear-jerker in three-four time, with an accordion and a whole pub that sings along."""
    s = Song(148, 45, MAJOR, 64, beats=3); ch = [0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3, 3, 3, 0, 0, 4, 4, 0, 0] * 2
    for b, c in enumerate(ch):
        s.put(b * 3, tuba(s.m(c - (7 if c > 3 else 0) + (4 if b % 2 and c < 3 else 0), 0) , s.b * .8), .8); s.put(b * 3, kick(.6), .45)
        for k in (1, 2): [s.put(b * 3 + k, accordion(s.m(c + i, 1), s.b * .4), .20, .2) for i in (0, 2, 4)]; s.put(b * 3 + k, brush(), .30)
    # Three beats a bar: six marks.
    v = ("4 . 4 . 4 . | 5 . . . 4 . | 2 . . . . . | . . - - - -", "4 . 4 . 4 . | 3 . . . 2 . | 1 . . . . . | . . - - - -", "1 . 1 . 1 . | 6 . . . 5 . | 4 . . . 3 . | . . - - - -", "4 . 4 . 3 . | 2 . . . 1 . | 0 . . . . . | . . - - - -")
    r = ("7 . . . 7 . | 6 . . . 5 . | 4 . . . 2 . | 4 . . . . -", "5 . . . 5 . | 7 . . . 5 . | 3 . . . . . | . . - - - -", "5 . . . 6 . | 7 . . . 5 . | 4 . . . 2 . | 0 . . . . -", "1 . 1 . 2 . | 4 . 3 . 1 . | 0 . . . . . | . . . . - -")
    for q, m, ls in ((0, v, ("Ik zat daar in mijn roeiboot", "de regen viel zo zacht", "Mijn frikandel dreef weg van mij", "ik heb nog lang gewacht")), (16, r, ("Tranen in de fuik", "en paling in mijn buik", "De liefde ging te water", "en het water ging in mij")), (32, v, ("De kroegbaas heette Harrie", "die schonk een glaasje in", "Hij zei: het is al sluitingstijd", "ik zei: ik zit er net in")), (48, r, ("Tranen in de fuik", "en paling in mijn buik", "Nu zwaaien we nog een keer", "en dan vallen we om"))):
        for k, w in enumerate(ls): s.sing(q + 4 * k, m[k], w, "geert", 1., 1, .6, also=[("bas", -7, .6), ("truus", 0, .5), ("alex", 2, .4)] if m is r else (), vib=.032, rate=5.9, glide=.11, scoop=1.4)
        if m is r: s.line(q, " | ".join(r), accordion, .30, 2, .3)
    return s.done("tranen", .3)

def zwaailicht():
    """Synthesizers for driving too fast at night with blue light behind you."""
    s = Song(136, 45, MINOR, 48); ch = [0, 0, 5, 5, 2, 2, 6, 6]
    for b in range(48):
        c = ch[b % 8]; calm = 24 <= b < 28; go = b >= 4
        for k in range(16):
            if k % 4 or calm: s.put(b * 4 + k / 4, synbass(s.m(c, 0) - (12 if c > 3 else 0) + (12 if k % 8 == 6 else 0), s.b * .24), .55)
        if go and not calm:
            for k in range(4): s.put(b * 4 + k, kick(1.2), .75); s.put(b * 4 + k + .5, hat(35), .40)
            for k in (1, 3): s.put(b * 4 + k, bigsnare(), .55, .4)
            if b % 8 == 7: [s.put(b * 4 + 2 + k / 3, tom(230 - 25 * k), .6, .5) for k in range(6)]
        [s.put(b * 4, pad(s.m(c + i, 1), s.b * 4), .40, .4) for i in (0, 2, 4)]
        if b % 4 in (0, 1) or 28 <= b < 36: [s.put(b * 4 + k / 2, bell(s.m(c + [0, 4, 7, 4, 9, 7, 4, 2][k], 2), .5), .20, .6) for k in range(8)]
    v = ("- 4 4 4 4 4 5 4 | 2 . 2 . . - - -", "- 5 5 5 5 7 5 . | 4 . . . . - - -", "- 4 4 4 4 4 5 6 | 7 . 6 . . - - -", "- 6 6 6 6 7 8 . | 8 . . . . - - -")
    r = ("7 . . 7 7 . . . | 9 . 7 . . - - -", "- 7 7 7 7 7 9 9 | 10 . 9 . 7 . . -", "9 . . 9 9 . . . | 11 . 9 . . - - -", "- 8 8 8 8 8 9 9 | 8 . 7 . 6 . . -")
    s.cap(0, "(het is nacht, je hebt geen licht op)")
    for q, m, ls in ((8, v, ("Het water is zo donker", "Mijn tank is bijna leeg", "Ik zie iets in mijn spiegel", "dat blauw is en beweegt")), (16, r, ("Zwaailicht in de nacht!", "Je hebt vast op een ander gewacht!", "Zwaailicht op mijn kont!", "Ik vaar rechtdoor, de sloot is te rond!")), (28, v, ("Meneer, u vaart te hard hier", "Dat was de wind meneer", "Meneer, u heeft geen kenteken", "Dat had ik gister weer")), (36, r, ("Zwaailicht in de nacht!", "Dit had ik ook niet van mezelf verwacht!", "Zwaailicht achter mij!", "Ik doe mijn ogen dicht, dan is hij voorbij!"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "alex", 1., 1, .6, also=[("truus", 0, .5), ("alex", 2, .4)] if m is r else (), vib=.01, breath=.04, glide=.06)
        if m is r: s.line(q, " | ".join(r), lead, .22, 2, .5)
    s.sing(24, "0 0 0 0 0 0 0 0 | 0 0 0 0 . - - -", "Hier spreekt de waterpolitie. Zet uw motor uit.", "bas", 1., 0, .8, talk=1); s.sing(26, "- 0 0 0 0 . - - | - - - - - - - -", "Nee, dank u wel.", "alex", 1., 0, .6, talk=1)
    s.line(44, "7 . . . 9 . . . | 10 . . . 9 . 7 . | 6 . . . 8 . . . | 6 . . . . . . .", lead, .5, 1, .6)
    return s.done("sirene", .24)

def beschoeiing():
    """Hiphop about the edge of a ditch."""
    s = Song(90, 45, MINOR, 28); lick = "0 - - 3 - 2 0 - | -1 - - 0 - - -3 -"
    for b in range(28):
        for k in (0, .75, 2.5) if b % 2 == 0 else (0, 1.75, 2.25): s.put(b * 4 + k, kick(1.4), 1.)
        for k in (1, 3): s.put(b * 4 + k, clap(), .75, .2); s.put(b * 4 + k, snare(), .4)
        for k in range(16 if b % 4 == 3 else 8): s.put(b * 4 + k * (.25 if b % 4 == 3 else .5), hat(60), .26 if k % 2 else .38)
        [s.put(b * 4 + k, rhodes(s.m(d + i, 1), s.b * 1.3), .16, .5) for k, d in ((0, 0 if b % 2 == 0 else 5), (2.5, 0 if b % 2 == 0 else 4)) for i in (0, 2, 4)]
        if b % 2 == 0: s.line(b, lick, bass, 1.0, 0, 0)
    q8 = "0 0 0 0 0 0 0 0 | 0 0 0 0 0 . - -"
    verse = [("Ik sta hier aan de waterkant, mijn planken in het gelid", "elke paal die staat hier recht omdat er visie achter zit"), ("Jij hebt een grote jacht gekocht, ik heb een hamer en een plan", "jouw kant die zakt de sloot in en die van mij die houdt nog stand"), ("De wethouder kwam kijken en die kreeg een natte sok", "dat komt ervan als jij bezuinigt op een degelijk blok"), ("Mijn oma heeft een steiger waar je vloeibaar van geniet", "en als je haar niet groet, dan vind je jezelf terug in het riet")]
    s.cap(0, "(yo. yo. waterpas. yo.)")
    hook = ("7 . 7 . 7 . 4 . | - 4 4 4 5 . 4 .", "7 . 7 . 7 . 4 . | - 4 4 4 2 . 0 .")
    def h(q):
        for k, w in enumerate(("Beschoeiing! Hout tegen de kant!", "Beschoeiing! De ruggengraat van het land!")): s.sing(q + 2 * k, hook[k], w, "geert", 1., 0, .4, also=[("bas", 0, .8), ("alex", 0, .7)], vib=.004, scoop=.6)
    for i, (a, b) in enumerate(verse[:2]): s.sing(4 + 4 * i, q8, a, "alex", 1., 0, .15, talk=1); s.sing(6 + 4 * i, q8, b, "alex", 1., 0, .15, talk=1)
    h(12)
    for i, (a, b) in enumerate(verse[2:]): s.sing(16 + 4 * i, q8, a, "alex", 1., 0, .15, talk=1); s.sing(18 + 4 * i, q8, b, "alex", 1., 0, .15, talk=1)
    h(24); s.line(0, "7 - 7 6 4 . . - | 5 - 4 2 0 . . -", bell, .4, 1, .6); s.line(12, "7 - 7 6 4 . . - | 5 - 4 2 0 . . -", bell, .25, 2, .6)
    return s.done("waterpas", .2)

# --- Between the songs ------------------------------------------------------------------------------------------------
TALK = {
 "rietkraag": ("geert", ["Radio Rietkraag! Hard, nat, en zonder vergunning.", "Dit was de IJsvogel. Hij heeft een advocaat genomen."]),
 "modder": ("alex", ["Omroep Modderschroef. Wij zijn onderweg naar u toe. Dat kan nog wel even duren.", "U luistert naar Omroep Modderschroef, de zender die ook door eenden wordt ingehaald."]),
 "knotwilg": ("bas", ["Radio Knotwilg. Voor mannen die iets kwijt zijn.", "Truus, als je luistert: de sleutel van de schuur ligt in jouw jas."]),
 "drijftil": ("alex", ["Radio Drijftil. Wij zenden uit vanaf... nou ja, dat wisselt.", "Het weer. Ja. Dat is er."]),
 "fuik": ("bas", ["Piratenzender De Buitenboord! Als de politie luistert: wij zijn een andere zender!", "DJ Tweetakt hier. Mijn moeder vraagt of het zachter kan. Nee mam."]),
 "sirene": ("truus", ["Sirene FM. Kijk niet achterom.", "Verkeersinformatie. Op de Schutsloterwijde staat een file van twee eenden en een sup."]),
 "waterpas": ("geert", ["Radio Waterpas. Recht door zee, haaks op de kant.", "Dit programma is mede mogelijk gemaakt door hout."]),
 "tranen": ("geert", ["Tranentrekker FM. Pak uw zakdoek. Of uw dweil.", "Deze plaat is voor Harrie, die nog steeds omligt."]),
 "plomp": ("truus", ["Zwoele Plomp FM. Doe je zwemvest maar uit. Nee, toch maar aan.", "Dit was voor alle kikkers die vanavond alleen zijn."]),
}
ADS = [("bas", "Lekt uw boot? Koop dan de emmer van Emmer Emmo! Emmer Emmo. Een emmer. Meer is het niet."),
 ("truus", "Camping De Natte Slaapzak heeft nog plek. Ook in de sloot. Vooral in de sloot."),
 ("alex", "Rinus Reuring Bootverhuur. U huurt hem heel, u betaalt hem kapot."),
 ("geert", "Paling Piet! Vers uit de rook! Vraag niet welke rook!"),
 ("truus", "Dit is een bericht van de waterpolitie. Zes is zes. Ook als u zwaait."),
 ("bas", "Zoekt u rust, ruimte en stilte? Dan bent u net langs ons gevaren. Bedankt.")]
def talk(job):
    name, who, text = job; x, _ = sing.say(who, text, 1.0); x = resample_poly(x, 640, 441); x = band(x, 180, 7500); e = np.sqrt(np.convolve(x ** 2, np.ones(3200) / 3200, "same")) + .01; x = np.tanh(x / e ** .6 * .9); x /= np.abs(x).max()
    n = len(x) + int(1.3 * SR); y = np.zeros(n); y[int(.7 * SR):int(.7 * SR) + len(x)] = x * .8; r = np.random.default_rng(len(text)); k = int(.5 * SR); t = np.arange(k) / SR
    y[:k] += band(r.normal(0, 1, k), 600, 6000) * np.exp(-t * 5) * .22 * np.clip(t * 40, 0, 1) + np.sin(2 * np.pi * np.cumsum(700 + 1400 * np.sin(t * 19)) / SR) * np.exp(-t * 9) * .10
    for i, m in enumerate((69, 73, 76, 81) if len(text) % 2 else (76, 72, 67, 72)): b = bell(m, .5) * .35; q = int((.18 + i * .10) * SR); y[q:q + len(b)] += b[:max(0, n - q)]
    write(name, y / np.abs(y).max() * .82); return name, round(n / SR, 2)
