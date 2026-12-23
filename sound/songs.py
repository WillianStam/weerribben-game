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

def sleigh(): t = T(.16); return sum(np.sin(2 * np.pi * f * t) for f in (4180, 5230, 6890, 8120)) * np.exp(-t * 26) * .14 + band(rs.normal(0, 1, len(t)), 5000, 13000) * np.exp(-t * 40) * .25
def twang(m, sec):
    """Surf guitar: bright, with the shaking of the amplifier."""
    t = T(sec + .25); x = pluck(m, sec + .25, 1.25, 2.2); x = np.tanh(2.2 * x) * (1 - .38 * (.5 + .5 * np.sin(2 * np.pi * 8.5 * t))); return band(x, 180, 6500) * env(len(t), .001, .08) * .9

def kerst():
    """Christmas on a boat: walking bass, sleigh bells and a choir that has been at the mulled wine."""
    s = Song(126, 45, MAJOR, 36, .24); ch = [0, 5, 1, 4]
    for b in range(36):
        c = 0 if b in (34, 35) else ch[b % 4]; nxt = ch[(b + 1) % 4]
        for k, d in enumerate((c, c + 2, c + 4, nxt + 1)): s.put(b * 4 + k, bass(s.m(d - (7 if d > 5 else 0), 0), s.b * .85), .85)
        for k in (1, 2.5): [s.put(b * 4 + k, rhodes(s.m(c + i, 1), s.b * .5), .15, .4) for i in (0, 2, 4, 6)]
        for k in range(8): s.put(b * 4 + k / 2, sleigh(), .60 if k % 2 == 0 else .28)
        for k in (1, 3): s.put(b * 4 + k, brush(), .55)
        s.put(b * 4, kick(.6), .45)
    s.line(0, "7 . 9 . 11 . 9 7 | 9 . 7 . 5 . . . | 8 . 10 . 12 . 10 8 | 11 . . . . . - -", bell, .5, 1, .6); s.cap(0, "(belletjes, van een schaap geleend)")
    v = ("- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 5 5 5 4 3 1 . | 2 . . . - - - -", "- 4 4 4 4 5 7 7 | 9 . 7 . - - - -", "- 8 8 8 7 6 5 . | 4 . . . - - - -")
    r = ("7 . 7 . 9 . 7 . | 5 . 4 . . - - -", "5 5 5 . 7 . 5 . | 4 . 2 . . - - -", "7 . 7 . 9 . 11 . | 9 . 7 . . - - -", "8 8 8 8 7 . 6 . | 7 . . . . - - -")
    for q, m, ls in ((4, v, ("Er ligt wat ijs op het gangboord", "de glühwein is bevroren", "Ome Geert die is de kerstman nu", "met een baard van rietpluimen")), (12, r, ("Kerst op de Wieden, ja!", "de kalkoen zwom ons voorbij", "Kerst op de Wieden, ho!", "en de piek die is van mij")), (20, v, ("De arreslee heeft nu een schroef", "het rendier kan niet zwemmen", "Truus heeft lichtjes in het riet gedaan", "nu is het dorp zonder stroom")), (28, r, ("Kerst op de Wieden, ja!", "de boom is een wilg met lamp", "Kerst op de Wieden, ho!", "en de brandweer komt eraan"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "truus" if m is v else "geert", 1., 1, .5, also=[("truus", 2, .5), ("bas", -7, .6), ("alex", 0, .5)] if m is r else (), vib=.02, scoop=.8, glide=.08)
        if m is r: s.line(q, " | ".join(r), bell, .28, 2, .6)
    return s.done("kerstbal", .24)

def trekkoord():
    """A shanty for a crew with an outboard motor that will not start."""
    s = Song(108, 45, MINOR, 40); ch = [0, 0, 6, 0, 0, 0, 5, 6]
    for b in range(40):
        c = ch[b % 8]; big = b % 16 >= 8 and b >= 8 or b >= 36
        for k in (0, 2): s.put(b * 4 + k, tom(74), .95, .3); s.put(b * 4 + k, tuba(s.m(c - (7 if c > 3 else 0), 0), s.b * .9), .55)
        for k in (1, 3): s.put(b * 4 + k, clap(), .55, .5)
        for k in (1, 1.5, 3, 3.5): [s.put(b * 4 + k, accordion(s.m(c + i - (7 if c > 3 else 0), 1), s.b * .35), .20, .2) for i in (0, 2, 4)]
        if big: [s.put(b * 4 + k / 2, brush(), .34) for k in range(8)]
    call = ("4 4 4 4 4 5 4 2 | 0 . . . - - - -", "4 4 4 4 4 5 4 2 | 3 . . . - - - -"); ans = ("7 . 4 4 5 . 7 . | 4 . . . - - - -", "5 . 3 3 4 . 2 . | 0 . . . - - - -")
    r = ("7 . 7 . 9 . 7 5 | 7 . . . - - - -", "5 . 5 . 7 . 5 4 | 2 . . . - - - -", "7 . 7 . 9 . 7 5 | 7 . . . - - - -", "4 . 4 4 5 . 3 . | 0 . . . - - - -")
    crew = [("bas", 0, .8), ("alex", 0, .7), ("truus", 2, .4)]
    s.line(0, "7 . 7 5 4 . 2 . | 4 . 5 . 4 . . . | 7 . 7 9 10 . 9 7 | 6 . 4 . 7 . . .", fiddle, .5, 2, .4); s.cap(0, "(een viool en veel gehijg)")
    for q, two in ((4, ("De motor kwam van Rinus zijn neef", "Hij rook naar vis en hij liep op thee")), (20, ("De bougie komt uit een broodrooster", "De tank is lek, maar het bier is koud"))):
        for k, w in enumerate(two): s.sing(q + 4 * k, call[k], w, "geert", 1., 1, .4, scoop=.8, vib=.02); s.sing(q + 2 + 4 * k, ans[k], "Trek nog eens aan dat koord!", "geert", 1., 1, .6, also=crew, scoop=.8)
    for q, ls in ((12, ("Trek, jongens, trek en vloek!", "hij kucht, hij rookt, hij zucht", "Trek tot je arm eraf!", "dan roeien we terug")), (28, ("Trek, jongens, trek en vloek!", "hij hoest, hij plopt, hij zwijgt", "Trek tot je broek afzakt!", "dan roeien we terug"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, r[k], w, "geert", 1., 1, .6, also=crew, scoop=1., vib=.02)
        s.line(q, " | ".join(r), fiddle, .24, 2, .4)
    s.sing(36, "0 0 0 0 . - - - | - - - - - - - -", "Stil! Hij loopt!", "bas", 1., 0, .5, talk=1); s.sing(38, "- - 0 0 0 . 0 0 | - - - - - - - -", "O. Hij is weer uit.", "bas", 1., 0, .5, talk=1)
    for k in range(9): s.put(37 * 4 + k * .4, kick(.8), .5)
    return s.done("koord", .3)

def surfdeur():
    """Surf rock from a place without waves."""
    s = Song(164, 45, MINOR, 48); ch = [0, 0, 0, 0, 3, 3, 0, 0, 5, 5, 4, 4, 0, 0, 4, 4]
    lick = "0 0 2 2 3 3 2 2 | 0 0 -1 -1 0 0 -3 -3 | 0 0 2 2 3 3 4 4 | 7 7 5 5 4 4 2 2"
    for b in range(48):
        c = ch[b % 16] if b >= 8 else 0; ride = 16 <= b < 24 or 40 <= b < 48
        for k in (0, 2, 2.5) if b % 2 == 0 else (0, 1.5, 2.5): s.put(b * 4 + k, kick(1.1), .75)
        for k in (1, 3): s.put(b * 4 + k, rocksnare(), .62, .35)
        if b % 2: s.put(b * 4 + 3.5, rocksnare(), .4, .3)
        for k in range(8): s.put(b * 4 + k / 2, hat(22 if ride else 55), .5 if k % 2 == 0 else .3)
        if b % 8 == 7: [s.put(b * 4 + 2 + k / 4, tom([210, 210, 165, 165, 130, 130, 98, 98][k]), .7, .4) for k in range(8)]
        for k in range(8): s.put(b * 4 + k / 2, bass(s.m(c - (7 if c > 2 else 0) + [0, 0, 4, 0, 2, 2, 4, 2][k], 0), s.b * .45), .75)
        for k in (.5, 1.5, 2.5, 3.5): [s.put(b * 4 + k, twang(s.m(c + i - (7 if c > 2 else 0), 1), s.b * .15), .16, .4) for i in (0, 2, 4)]
        if b % 8 == 0: s.put(b * 4, crash(), .45)
    def run(q, o, g):
        for i, n in enumerate(lick.replace("|", " ").split()): s.put(q * 4 + i / 2, twang(s.m(int(n), o), s.b * .22), g, .6); s.put(q * 4 + i / 2 + .25, twang(s.m(int(n), o), s.b * .16), g * .7, .6)
    for q in (0, 4, 24, 28): run(q, 1, .62)
    s.cap(0, "(gitaar, nat tot op de draad)"); s.cap(24, "(solo zonder golven)")
    v = ("- 4 4 4 4 4 5 4 | 2 . 0 . . - - -", "- 4 4 4 4 4 5 4 | 2 . 4 . . - - -", "- 5 5 5 5 5 7 5 | 4 . 2 . . - - -", "- 4 4 4 5 4 2 1 | 0 . . . . - - -")
    r = ("7 . 7 . 7 . 5 . | 7 . . . . - - -", "- 7 7 7 9 9 7 5 | 4 . . . . - - -", "7 . 7 . 7 . 5 . | 7 . . . . - - -", "- 4 4 4 5 5 4 2 | 0 . . . . - - -")
    for q, m, ls in ((8, v, ("Ik had geen geld voor een surfplank, nee", "toen nam ik de deur van de wc", "Hij drijft niet goed, maar hij gaat wel hard", "en niemand kan nu nog apart")), (16, r, ("Surfen op een deur!", "en de klink die zit er nog aan", "Surfen op een deur!", "klop wel even voordat je gaat")), (32, v, ("Mijn broer die kwam met de voordeur aan", "er zat zelfs nog een brievenbus in", "De postbode zwemt er nu achter", "en brengt de rekening erin")), (40, r, ("Surfen op een deur!", "en de klink die zit er nog aan", "Surfen op een deur!", "maar hij piept als je hard gaat"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "alex", 1., 1, .5, also=[("geert", 0, .6), ("truus", 2, .45)] if m is r else (), vib=.01, glide=.06, scoop=.5)
        if m is r: s.line(q, " | ".join(r), twang, .30, 2, .6)
    return s.done("deur", .3)

def petvanwouter():
    """Ska: the police brass band, on a boat that is too small for it."""
    s = Song(156, 45, MAJOR, 44); ch = [0, 0, 3, 4]
    trumpet = lambda m, sec: band(saw(hz(m), T(sec), .006, 5.5, .04), 350, 6000) * env(int(sec * SR), .012, .04) * .8
    for b in range(44):
        c = 0 if b == 43 else ch[b % 4]; d = c - (7 if c > 2 else 0); quiet = 20 <= b < 22
        for k, i in enumerate((0, 2, 4, 5 if b % 2 else 2)): s.put(b * 4 + k, bass(s.m(d + i, 0), s.b * .8), .9)
        if quiet: continue
        for k in range(4): [s.put(b * 4 + k + .5, guitar(s.m(c + i - (7 if c > 2 else 0), 2), .07), .26, .15) for i in (0, 2, 4)]
        for k in (0, 2): s.put(b * 4 + k, kick(.9), .6)
        for k in (1, 3): s.put(b * 4 + k, snare(), .7, .2)
        for k in range(8): s.put(b * 4 + k / 2, hat(50), .42 if k % 2 else .18)
        if b % 8 == 7: [s.put(b * 4 + 2 + k / 4, snare(), .3 + .05 * k, .2) for k in range(8)]
    def brass(q, tune, g):
        for i, o in ((0, 1), (2, 1), (0, 0)): s.line(q, " | ".join(" ".join(str(int(n) + i) if n not in ".-" else n for n in part.split()) for part in tune.split("|")), trumpet if o else sax, g, o + (0 if o else 1), .35, .8)
    riff = "7 - 7 7 - 9 - 7 | 4 . . - - - - - | 7 - 7 7 - 9 - 10 | 8 . . - 6 . 4 ."
    brass(0, riff, .34); brass(32, riff, .34); s.cap(0, "(politiekapel, drie man, een toeter)"); s.cap(32, "(de toeter krijgt een solo)"); s.line(32, "- - 11 . 9 7 9 . | 7 . 4 . 2 . 4 . | - - 10 . 9 7 5 . | 6 7 8 . 11 . . .", sax, .5, 1, .4)
    v = ("- 4 4 4 4 4 5 4 | 2 . . . . - - -", "- 5 5 5 5 5 7 5 | 4 . . . . - - -", "- 4 4 4 4 4 5 4 | 2 . . . . - - -", "- 5 5 5 5 7 6 5 | 4 . . . . - - -")
    r = ("- 7 7 7 9 . 7 . | - 5 5 5 4 . . -", "- 7 7 7 10 . 9 . | - 8 8 8 8 . . -", "- 7 7 7 9 . 7 . | - 5 5 5 4 . . -", "- 7 7 7 10 . 8 . | - 6 6 8 7 . . -")
    for q, m, ls in ((4, v, ("Ik stond daar met mijn laserpen", "je weet toch wel wie dat ik ben", "Je zwaaide nog, je lachte luid", "toen ging jouw mooie motor uit")), (12, r, ("De pet van Wouter, die staat mij goed", "Ik draag hem altijd, ook in de vloed", "De pet van Wouter, hij zit wat scheef", "ik ben de wet hier, zolang ik leef")),
                     (24, v, ("Ik heb een fluitje en een bon", "ik schrijf zo snel als ik maar kon", "U krijgt een boete van een tien", "wegens te mooi om aan te zien")), (36, r, ("De pet van Wouter, die staat mij goed", "Ik draag hem altijd, ook in de vloed", "De pet van Wouter, hij zit wat scheef", "ik ben de wet hier, zolang ik leef"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "geert", 1., 1, .4, also=[("alex", 0, .6), ("truus", 2, .4)] if m is r else (), vib=.014, scoop=.7, glide=.05)
        if m is r: [brass(q + 2 * k, "- - - - - - - - | - - - - - 7 - 7", .30) for k in range(4)]
    s.sing(20, "0 0 0 0 0 0 0 0 | 0 0 0 . - - - -", "Papieren graag. Nee, niet die. Die zijn nat.", "bas", 1., 0, .4, talk=1)
    return s.done("blauw", .22)

def eendjes():
    """Happy hardcore for two hundred rubber ducks."""
    s = Song(168, 45, MAJOR, 48); ch = [5, 3, 0, 4]
    def quack(f=620): t = T(.13); x = saw(f, t, slide=-.35); return (band(x, 700, 1500) + .7 * band(x, 2300, 3300)) * env(len(t), .006, .04) * 1.2
    for b in range(48):
        c = ch[b % 4]; soft = 4 <= b < 12 or 24 <= b < 32; d = c - (7 if c > 2 else 0)
        for k in range(4):
            if not soft or k % 2 == 0: s.put(b * 4 + k, kick(1.5), .9 if not soft else .5)
            s.put(b * 4 + k + .5, donk(s.m(d, 1), s.b * .45), .55); s.put(b * 4 + k + .5, hat(40), .35)
        if not soft:
            for k in (1, 3): s.put(b * 4 + k, clap(), .5, .3)
        for k in (0, .75, 1.5, 2.5, 3.25): [s.put(b * 4 + k, pluck(s.m(d + i, 2), .22, 1.2, 5), .20, .35) for i in (0, 2, 4)]
        if soft: [s.put(b * 4, pad(s.m(d + i, 1), s.b * 4), .35, .4) for i in (0, 2, 4)]
        if b % 4 == 3: s.put(b * 4 + 3, quack(), .5, .3); s.put(b * 4 + 3.5, quack(700), .5, .3)
        if b in (11, 31): [s.put(b * 4 + k / 4, snare(), .15 + .03 * k, .2) for k in range(16)]
    hook = "9 . 9 7 - 7 9 . | 10 . 9 7 5 . . . | 7 . 7 9 - 9 11 . | 9 . 8 . 6 . 8 ."
    for q in (0, 20, 40, 44): s.line(q, hook, lead, .5, 1, .5)
    s.cap(0, "(tweehonderd eendjes, geen badkuip)"); s.cap(20, "(handjes in de lucht, zwemvliezen ook)"); s.cap(40, "(alle eendjes tegelijk)")
    v = ("4 4 4 2 4 4 5 . | 4 . . . - - - -", "4 4 4 2 4 4 6 . | . . . . - - - -", "4 4 4 2 4 4 5 . | 4 . . . - - - -", "4 4 4 2 5 6 8 . | . . . . - - - -")
    r = ("7 . 7 . 7 . - 7 | 9 7 5 . 4 . - -", "7 . 7 . 7 . - 5 | 5 . 6 . 4 . . -", "7 . 7 . 7 . - 7 | 9 7 5 . 4 . - -", "- 4 4 4 5 5 6 7 | 8 . . . . - - -")
    for q, m, ls in ((4, v, ("Nummer een die had een bril op", "nummer twee die dronk te veel", "nummer drie was heel verlegen", "nummer vier was extra geel")), (12, r, ("Kwaak kwaak kwaak, tweehonderd eendjes", "Kwaak kwaak kwaak, waar zijn ze heen?", "Kwaak kwaak kwaak, ze gingen zwemmen", "en kwamen nooit meer een voor een")),
                     (24, v, ("Nummer vijf ging met vakantie", "nummer zes had last van wind", "nummer zeven zocht een baantje", "nummer acht heeft al een kind")), (32, r, ("Kwaak kwaak kwaak, tweehonderd eendjes", "Kwaak kwaak kwaak, waar zijn ze heen?", "Kwaak kwaak kwaak, ze gingen zwemmen", "en kwamen nooit meer een voor een"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "truus", 1., 1, .5, also=[("alex", 0, .6), ("geert", -7, .5)] if m is r else (), size=1.12, vib=.008, scoop=.3, glide=.04)
        if m is r: s.line(q, hook + " | " + hook, lead, .18, 2, .5)
    return s.done("kwaak", .22)

def zwemvest():
    """Disco. The mirror ball is a fishing float."""
    s = Song(118, 45, MINOR, 36); ch = [0, 3, 6, 2]
    strings = lambda m, sec: band(sum(saw(hz(m) * d, T(sec), .006, 5.6) for d in (.994, 1., 1.007)), 400, 6500) * env(int(sec * SR), .05, .08) * .4
    for b in range(36):
        c = ch[b % 4]; d = c - (7 if c > 3 else 0); down = 16 <= b < 18
        for k in range(8): s.put(b * 4 + k / 2, bass(s.m(d, 0) + (12 if k % 2 else 0), s.b * .42), .95)
        if down: continue
        for k in range(4): s.put(b * 4 + k, kick(1.0), .75); s.put(b * 4 + k + .5, hat(18), .50); s.put(b * 4 + k, hat(70), .2)
        for k in (1, 3): s.put(b * 4 + k, clap(), .6, .3); s.put(b * 4 + k, snare(), .25, .2)
        for k in (.5, .75, 1.5, 2.25, 2.75, 3.5): [s.put(b * 4 + k, band(guitar(s.m(d + i, 2), .06), 700, 7000), .22, .2) for i in (0, 2, 4)]
        for k in (0, 1.5): [s.put(b * 4 + k, rhodes(s.m(d + i, 1), s.b * 1.2), .13, .4) for i in (0, 2, 4, 6)]
        if b % 8 == 7: [s.put(b * 4 + 3 + k / 4, tom(220 - 30 * k), .5, .4) for k in range(4)]
    fall = "- - 11 10 9 8 7 . | - - 10 9 8 7 5 . | - - 13 12 11 10 8 . | 9 . 8 . 6 . 4 ."
    for q in (0, 18, 32): s.line(q, fall, strings, .55, 1, .6)
    s.cap(0, "(de discobal is een dobber)"); s.cap(18, "(violen, waterdicht)")
    v = ("- 4 4 4 4 4 5 . | 3 . . . - - - -", "- - 6 6 8 6 6 . | 4 . . . - - - -", "- 4 4 4 4 4 5 . | 3 . . . - - - -", "- 6 6 8 6 6 5 . | 4 . . . - - - -")
    r = ("7 . 7 . 9 7 . 5 | . . 7 . . - - -", "- - 6 6 8 . 6 . | 4 . . . - - - -", "7 . 7 . 9 7 . 5 | . . 7 . . - - -", "- - 6 6 8 . 9 . | 9 . . . - - - -")
    for q, m, ls in ((4, v, ("Je stond daar op de steiger", "in het licht van de maan", "Je broek die was van glitter", "en je sokken half vergaan")), (12, r, ("Doe je zwemvest aan, schat", "want ik val voor jou")), (22, v, ("Je vroeg mij om te dansen", "op het dek van een boot")), (26, v[3:], ("toen lagen we in de sloot",)), (28, r, ("Doe je zwemvest aan, schat", "want ik val voor jou"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "truus", 1., 1, .5, also=[("alex", 2, .5), ("geert", -7, .5)] if m is r else (), vib=.018, scoop=.7, glide=.07)
        if m is r: s.line(q, " | ".join(r[:2]), strings, .25, 2, .6)
    s.sing(16, "0 0 0 0 0 0 0 0 | 0 0 - - - - - -", "Maat L? Nee. Ik ben meer een M met een verleden.", "alex", 1., 0, .5, talk=1)
    return s.done("zwemvest", .26)

# --- Between the songs ------------------------------------------------------------------------------------------------
def barones():
    """A shanty: stamping feet, an accordion, and a crew that answers every line."""
    s = Song(118, 45, MINOR, 40, .10); ch = [0, 0, 6, 0, 0, 0, 4, 0, 2, 2, 6, 6, 0, 0, 4, 0]
    def stomp(): t = T(.2); return np.sin(2 * np.pi * (70 * t + 60 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 16) + .25 * band(rs.normal(0, 1, len(t)), 200, 1800) * np.exp(-t * 30)
    for b in range(40):
        c = ch[(b - 4) % 16] if b >= 4 else 0; c = 0 if b == 39 else c; d = c - (7 if c > 2 else 0)
        for k in (0, 2): s.put(b * 4 + k, stomp(), 1.0, .25); s.put(b * 4 + k, tuba(s.m(d + (4 if k else 0), 0), s.b * .8), .55)
        for k in (1, 3): s.put(b * 4 + k, clap(), .55, .3); [s.put(b * 4 + k, accordion(s.m(d + i, 1), s.b * .35), .20, .15) for i in (0, 2, 4)]
        if b >= 12: [s.put(b * 4 + k / 2, brush(), .24 if k % 2 else .12) for k in range(8)]
        for i in (0, 2, 4): s.put(b * 4, accordion(s.m(d + i, 1), s.b * 3.6), .07, .2)
    tune = "7 . 9 7 4 . 4 . | 7 . 9 11 9 . 7 . | 8 . 8 6 4 . 6 . | 7 . . . . . - -"
    s.line(0, tune, accordion, .42, 1, .3); s.line(0, tune, fiddle, .22, 1, .4); s.cap(0, "(twintig laarzen op een houten dek)")
    v = ("- 0 4 4 4 4 5 4 | 2 . . . - - - -", "- 6 . 6 6 7 8 6 | 7 . . . - - - -", "- 0 4 4 4 4 5 4 | 2 . . . - - - -", "- 6 . 6 6 4 6 6 | 7 . . . - - - -")
    r = ("9 9 9 9 . 9 8 7 | 9 . . . - - - -", "- 8 8 8 8 8 7 6 | 8 . . . - - - -", "9 9 9 9 . 9 10 9 | 7 . . . - - - -", "- 6 6 6 6 8 7 6 | 7 . . . - - - -")
    crew = [("geert", 0, .8), ("alex", 0, .7), ("truus", 2, .45)]
    for q, m, ls in ((4, v, ("De barones die zeilt zo hard", "Hé ho, er staat geen wind!", "Ze wint het al sinds honderd jaar", "Hé ho, er staat geen wind!")), (12, r, ("Trek aan het touw, trek aan het touw", "Haar bootje bromt, maar zeg het niet gauw", "Trek aan het touw, trek aan het touw", "De mast die rookt, de lucht is blauw")),
                     (20, v, ("Ze drinkt champagne aan het roer", "Hé ho, er staat geen wind!", "Een tractor ronkt daar op de vloer", "Hé ho, er staat geen wind!")), (28, r, ("Trek aan het touw, trek aan het touw", "Haar bootje bromt, maar zeg het niet gauw", "Trek aan het touw, trek aan het touw", "De mast die rookt, de lucht is blauw"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "bas", 1., 1, .45, also=crew if m is r or k % 2 else (), vib=.012, scoop=.8, glide=.05)
        if m is r: s.line(q, " | ".join(["- - - - - - - - | - - - 7 9 7 8 9"] * 4), fiddle, .26, 1, .4)
    s.line(36, tune, accordion, .42, 1, .3); s.line(36, tune, fiddle, .26, 1, .4); s.cap(36, "(iemand valt overboord, in de maat)")
    return s.done("barones", .3)

def blazen():
    """Bluegrass at full throttle, with a propeller in the band."""
    s = Song(176, 43, MAJOR, 48); ch = [0, 0, 3, 0, 0, 0, 4, 4, 0, 0, 3, 0, 0, 4, 0, 0]
    roll = [0, 2, 4, 7, 4, 2, 7, 4]
    for b in range(48):
        c = ch[b % 16]; d = c - (7 if c > 2 else 0)
        for k in (0, 2): s.put(b * 4 + k, bass(s.m(d + (4 if k else 0), 0) - (0 if d < 0 else 0), s.b * .8), .95); s.put(b * 4 + k, kick(.7), .45)
        for k in (1, 3): [s.put(b * 4 + k + i * .012, guitar(s.m(d + n, 1), .11), .30, .1) for i, n in enumerate((0, 2, 4, 7))]; s.put(b * 4 + k, brush(), .55)
        for k in range(8): s.put(b * 4 + k / 2, banjo(s.m(c + roll[(k + b % 2 * 3) % 8] - (7 if c > 2 else 0), 2), .28), .36, .08); s.put(b * 4 + k / 2, brush(), .10)
    fly = "11 9 7 9 11 9 7 4 | 5 7 9 7 5 4 2 0 | 3 5 7 8 10 8 7 5 | 7 . 9 . 11 . . -"
    s.line(0, fly, fiddle, .46, 1, .3); s.line(24, fly, fiddle, .46, 1, .3); s.line(28, "7 7 9 7 11 7 9 7 | 7 7 9 7 11 9 7 5 | 4 6 8 6 11 8 6 4 | 7 . 4 . 0 . . -", banjo, .62, 2, .2)
    s.cap(0, "(iemand geeft gas, de banjo schrikt)"); s.cap(24, "(solo voor viool en propeller)")
    # The propeller joins in on the solo.
    t = T(s.b * 32); s.put(96, band(rs.normal(0, 1, len(t)), 160, 1300) * (.55 + .45 * np.sin(2 * np.pi * 8 / s.b / 2 * t)) * env(len(t), .6, .8), .26)
    v = ("- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 5 5 5 5 7 5 3 | 4 . . . - - - -", "- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 6 6 6 6 5 6 6 | 4 . . . - - - -")
    r = ("7 . 7 . 9 . 7 . | - 5 5 4 7 . . -", "- 8 8 8 8 7 5 5 | 7 . . . - - - -", "7 . 7 . 9 . 7 . | - 9 9 9 11 . . -", "- 8 8 8 9 8 6 6 | 7 . . . - - - -")
    for q, m, ls in ((4, v, ("Mijn buurman had een vliegtuig staan", "dat wou toch nooit de lucht in gaan", "Ik schroefde hem op mijn oude schuit", "en nu waait het hele dorp vooruit")), (12, r, ("Blazen! Blazen! Dwars door het riet", "Een bocht naar links, dat lukt hem niet", "Blazen! Blazen! Over het gras", "Er zit een koe in mijn regenjas")),
                     (32, v, ("Mijn pet die woont nu in Zwartsluis", "de was hangt bij de buren thuis", "Ik roep al uren: pas op, ik kom", "maar niemand hoort me, dus ik vaar om")), (40, r, ("Blazen! Blazen! Dwars door het riet", "Een bocht naar links, dat lukt hem niet", "Blazen! Blazen! Over het gras", "Er zit een koe in mijn regenjas"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "geert", 1., 1, .35, also=[("truus", 2, .5), ("bas", -7, .4)] if m is r else (), vib=.010, scoop=1., glide=.05)
    return s.done("blazen", .2)

def ooievaar():
    """Eighties synth pop about waiting on a pole, with a beak for a drum computer."""
    s = Song(108, 45, MINOR, 40); ch = [0, 5, 2, 6]
    clack = lambda: band(rs.normal(0, 1, int(.035 * SR)), 900, 4200) * np.exp(-T(.035)[:int(.035 * SR)] * 120) * 1.3
    for b in range(40):
        c = ch[b % 4]; d = c - (7 if c > 2 else 0); full = b >= 4
        for k in range(8): s.put(b * 4 + k / 2, synbass(s.m(d + (7 if k % 2 else 0), 0), s.b * .42), .62)
        for i in (0, 2, 4): s.put(b * 4, pad(s.m(d + i, 1), s.b * 4), .62, .3)
        if full:
            for k in (0, 2): s.put(b * 4 + k, kick(1.2), .75)
            for k in (1, 3): s.put(b * 4 + k, bigsnare(), .62, .5)
            for k in range(8): s.put(b * 4 + k / 2, hat(70), .22 if k % 2 else .12)
        if b % 2 or 12 <= b < 20 or 28 <= b < 36: [s.put(b * 4 + 2 + k / 6, clack(), .30 + .03 * k, .35) for k in range(10)]
        for k, n in enumerate((0, 4, 7, 9, 7, 4, 7, 4)): s.put(b * 4 + k / 2, bell(s.m(d + n, 1), .5), .12, .4)
    hook = "7 . 9 . 11 . 9 7 | 9 . . . 7 . . . | 9 . 11 . 12 . 11 9 | 8 . . . . . - -"
    s.line(0, hook, lead, .34, 1, .5); s.line(20, hook, lead, .34, 1, .5); s.cap(0, "(snavel op een houten paal)"); s.cap(20, "(een solo op een been)")
    v = ("- 4 4 4 4 4 5 4 | 2 . . . - - - -", "- 5 5 5 5 4 5 7 | 5 . . . - - - -", "- 4 4 4 4 4 5 4 | 2 . . . - - - -", "- 6 6 6 6 5 6 8 | 6 . . . - - - -")
    r = ("9 9 9 9 11 . 9 . | 7 . . 9 . . . -", "- 9 9 9 9 8 7 5 | 7 . . . - - - -", "9 9 9 9 - 9 11 9 | 7 . . . - - - -", "- 8 8 8 8 8 9 8 | 7 . . . - - - -")
    for q, m, ls in ((4, v, ("Ik sta hier in de avondzon", "en hoop dat jij naar huis toe kon", "Jij vloog naar Spanje, ik bleef staan", "ik had mijn warme sokken aan")), (12, r, ("Klepper, klepper, klepper voor mij", "Een halve kikker hoort erbij", "Klepper, klepper, de hele nacht", "Ik heb op een been op jou gewacht")),
                     (24, v, ("Men vraagt mij steeds om een pakket", "ik breng geen baby's aan je bed", "Ik ben een vogel, geen koerier", "ik eet een muis en ik woon hier")), (32, r, ("Klepper, klepper, klepper voor mij", "Een halve kikker hoort erbij", "Klepper, klepper, de hele nacht", "Ik heb op een been op jou gewacht"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "alex", 1., 1, .55, also=[("truus", 2, .5)] if m is r else (), vib=.014, scoop=.6, glide=.07)
    return s.done("ooievaar", .34)

def brass(m, sec):
    """Two trumpets and a trombone that share one beer."""
    t = T(sec); f = hz(m) * 2 ** (-.5 / 12 * np.exp(-t * 28)); ph = np.cumsum(f) / SR; x = sum(2 * ((ph * d) % 1) - 1 for d in (.996, 1., 1.005)); cut = low(x, 1100) * .6 + band(x, 700, 4200) * (.5 + .5 * np.exp(-t * 6)); return cut * env(len(t), .012, .04) * .32
def moo(pitch=1., g=1.):
    """The real voice of Berta, from the sounds of the game."""
    import wave, os
    with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds", "boe.wav")) as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.; r = w.getframerate()
    n = int(len(x) / r * SR / pitch); return np.interp(np.arange(n) * r * pitch / SR, np.arange(len(x)), x) * g

def loeizat():
    """Ska about a cow with an outboard motor. She sings along herself."""
    s = Song(148, 43, MAJOR, 44); ch = [0, 0, 3, 4, 0, 5, 3, 4]; walk = (0, 2, 4, 5, 4, 2, 1, -1)
    for b in range(44):
        c = ch[b % 8] if b < 42 else 0; d = c - (7 if c > 2 else 0)
        for k in range(4): s.put(b * 4 + k, bass(s.m(d + (0, 2, 4, 2)[k] + (0 if b % 2 else 0), 0), s.b * .85), .95)
        for k in range(4): [s.put(b * 4 + k + .5, band(guitar(s.m(d + i, 1), .09), 500, 7000), .34, .15) for i in (0, 2, 4, 7)]; [s.put(b * 4 + k + .5, organ(s.m(d + i, 1), .09), .16, .1) for i in (0, 2, 4)]
        for k in (0, 2): s.put(b * 4 + k, kick(.9), .6)
        for k in (1, 3): s.put(b * 4 + k, snare(), .62, .25)
        for k in range(8): s.put(b * 4 + k / 2, hat(80), .28 if k % 2 else .14)
        if b % 4 == 3: [s.put(b * 4 + 3 + k / 4, tom(230 - 30 * k), .42, .3) for k in range(4)]
    hook = "7 7 - 9 - 7 4 . | 5 5 - 7 - 5 4 . | 3 . 5 . 7 . 8 . | 9 - 9 8 6 . 4 ."
    for q in (0, 20): s.line(q, hook, brass, .62, 1, .3); s.line(q, hook, brass, .34, 0, .3)
    s.cap(0, "(blazers, een toeter en een koe)"); s.cap(20, "(koe-solo)")
    for beat, p, g in ((14, 1.0, .9), (80, 1.12, 1.), (88, .94, 1.), (92, 1.26, .9), (94, 1.0, .9), (172, .9, 1.)): s.put(beat, moo(p), g, .3)
    v = ("- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 5 5 5 5 7 5 4 | 4 . . . - - - -", "- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 5 5 5 5 7 8 6 | 7 . . . - - - -")
    r = ("9 9 . 9 9 . 9 7 | 9 9 . . - - - -", "8 . 8 . - 7 8 5 | 4 . . . - - - -", "9 9 . 9 9 . 9 7 | 11 9 . . - - - -", "- 8 8 8 8 7 5 6 | 7 . . . - - - -")
    c = ("Berta, Berta, geef nog wat gas", "Boe! Boe! Dwars door het gras", "Berta, Berta, jij bent de baas", "de koningin van melk en kaas")
    for q, m, ls in ((4, v, ("Er vaart een koe voorbij mijn raam", "Ze heeft een bel, ze heeft een naam", "Ze gaf wat gas, ze zei alleen", "een lange boe, en ze verdween")), (12, r, c), (24, v, ("De politie riep: blijf eens staan", "Ze liet een vlaai en is gegaan", "Nu ligt Wouter daar in het riet", "en Berta? Nee, die ziet hij niet")), (32, r, c)):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, "geert", 1., 1, .4, also=[("truus", 2, .5), ("bas", -7, .5)] if m is r else (), vib=.010, scoop=.8, glide=.05)
        if m is r: s.line(q, "- - - - - - - - | - - 7 9 11 . - - | - - - - - - - - | - - 7 5 4 . - -", brass, .5, 1, .3); s.line(q + 4, "- - - - - - - - | - - 7 9 11 . - - | - - - - - - - - | - - 7 9 11 . 14 .", brass, .5, 1, .3)
    s.line(40, "7 7 - 9 - 7 4 . | 3 . 5 . 7 . 8 . | 7 . . . - - - -", brass, .62, 1, .3)
    return s.done("loeizat", .24)

def theedoek():
    """A tango for two, on a raft for one."""
    s = Song(122, 45, MINOR, 40); ch = [0, 0, 3, 3, 4, 4, 0, 0]; H = [0, 2, 3, 5, 7, 8, 11]; stab = lambda m, sec: fiddle(m, min(sec, .16)) * 1.1
    def ch_(b, c, o=1): return [s.m(c + i, o) + (1 if c in (4, -3) and i == 2 else 0) for i in (0, 2, 4)]                        # the fifth chord is major, that is where the drama comes from
    for b in range(40):
        c = ch[b % 8] if b < 38 else (4 if b == 38 else 0); d = c - (7 if c > 2 else 0)
        for k, g in ((0, 1.), (1, .75), (2, .9), (3, .75)): s.put(b * 4 + k, pluck(s.m(d + (4 if k == 2 else 0), 0) - 0, .5, .7), .75 * g, .15); s.put(b * 4 + k, low(accordion(ch_(b, d)[0] - 12, .16), 700), .4 * g)
        for k in (0, 1, 2, 3, 3.5): [s.put(b * 4 + k, accordion(n, .15), .26 if k != 3.5 else .34, .2) for n in ch_(b, d)]
        s.put(b * 4 + 3.5, brush(), .5, .3); s.put(b * 4, kick(.5), .35)
        if b % 2: [s.put(b * 4 + 2 + k / 4, stab(s.m(c + (0, 1, 2, 4, 5, 7, 6, 7)[k] - (7 if c > 2 else 0), 2), .1), .16, .3) for k in range(8)]
    tune = "4 . . 5 4 . 2 . | 4 . . 5 4 . 2 . | 3 . . 4 5 . 7 . | 5 . . . 3 . . - | 8 . . 7 6 . 5 . | 6 . . 5 4 . 1 . | 2 . 1 . 0 . . . | - - 7 . 4 . 0 ."
    for q in (0, 20): s.line(q if q else 0, tune[:len(tune) // 2 - 1] if not q else tune[:len(tune) // 2 - 1], accordion, .5, 1, .35); s.line(q, tune[:len(tune) // 2 - 1], fiddle, .34, 2, .4)
    s.cap(0, "(een roos, nat, tussen de tanden)"); s.cap(20, "(iemand stampt een gat in het vlot)")
    v = ("- 4 4 4 5 . 4 2 | 4 . . . - - - -", "- 5 5 5 7 . 5 4 | 3 . . . - - - -", "- 4 4 4 5 . 4 3 | 1 . . . - - - -", "- 1 1 1 2 . 1 1 | 0 . . . - - - -")
    r = ("7 . 7 7 9 . 8 7 | 7 . 4 . . - - -", "- 8 8 8 10 . 8 7 | 5 . . . - - - -", "8 . 8 8 9 . 8 7 | 6 . 4 . . - - -", "- 6 6 6 8 . 7 6 | 7 . . . - - - -")
    c = ("Dans met mij op het drijvend vlot", "een pas naar links, het vlot kapot", "Dans met mij, tot de zon opgaat", "of tot het water boven staat")
    for q, m, ls in ((4, v, ("Je droeg een rood gestreepte jurk", "jij rook naar paling en naar kurk", "Je stapte op mijn linkervoet", "dat was geen dans, dat was mijn groet")), (12, r, c), (24, v, ("Mijn schoenen staan al uren blank", "een snoek kijkt toe vanaf de bank", "Toch laat ik jou nog lang niet gaan", "voordat wij op de bodem staan")), (32, r[:3], c[:3])):
        for k, w in enumerate(ls): s.sing(q + 2 * k, m[k], w, ("bas", "truus")[k % 2] if m is v else "bas", 1., 1, .5, also=[("truus", 2, .55)] if m is not v else (), vib=.018, scoop=1.1, glide=.08)
    s.sing(38, r[3], c[3], "bas", 1., 1, .5, also=[("truus", 2, .55)], vib=.018, scoop=1.1, glide=.08)
    return s.done("theedoek", .3)

def codepaars():
    """Heavy metal about the weather. The weatherman stays perfectly calm."""
    s = Song(152, 40, MINOR, 44); P = lambda d: (lambda m: [m, m + 7, m + 12])(s.m(d, 0) + (0 if d > -3 else 12)); prog = [0, 0, 5, 6, 0, 0, 2, 6]
    def boom(): t = T(3.2); return (band(rs.normal(0, 1, len(t)), 45, 260) * 1.6 + band(rs.normal(0, 1, len(t)), 200, 1400) * .5 * np.exp(-t * 3)) * np.exp(-t * 1.5) * np.minimum(t / .02, 1)
    def double(b, fill=False):
        for k in range(16): s.put(b * 4 + k / 4, kick(1.2), .40 if k % 4 else .56)
        for k in (1, 3): s.put(b * 4 + k, rocksnare(), .74, .2)
        for k in range(8): s.put(b * 4 + k / 2, hat(22), .42 if k % 2 == 0 else .26)
        if fill: [s.put(b * 4 + 2 + k / 4, tom((220, 200, 170, 150, 125, 105, 90, 75)[k]), .7, .2) for k in range(8)]
    for b in range(0, 4): [s.put(b * 4, bell(s.m(d, 1), 2.6), g, .8) for d, g in ((0, .6), (4, .3))]; [s.put(b * 4, organ(s.m((0, 5, 3, 4)[b] + i - (7 if b else 0), 1), s.b * 3.9), .13, .7) for i in (0, 2, 4)]
    for beat in (0, 14, 78, 160): s.put(beat, boom(), .8, .4)
    s.cap(0, "(donder, een kerkorgel en een barometer)")
    for q in (4, 24):
        for b in range(q, q + 8):
            d = (0, 0, 0, 0, 5 - 7, 5 - 7, 6 - 7, 6 - 7)[b - q]
            for k in range(4):                                   # the gallop
                for off, n in ((0, .5), (.5, .25), (.75, .25)): s.put(b * 4 + k + off, chord(P(d)[:2], n * s.b * .85, mute=not (k == 3 and off == 0)), .44); s.put(b * 4 + k + off, bass(s.m(d, 0) - 12 + (12 if d < -2 else 0), n * s.b * .9), .36)
            for k in (0, 1.5, 2, 3.5): s.put(b * 4 + k, kick(1.3), .6)
            for k in (1, 3): s.put(b * 4 + k, rocksnare(), .62, .2)
            for k in range(8): s.put(b * 4 + k / 2, hat(55), .34)
            if b == q + 7: [s.put(b * 4 + 2 + k / 4, tom((220, 200, 170, 150, 125, 105, 90, 75)[k]), .7, .2) for k in range(8)]
    for q in (12, 32):
        for b in range(q, q + 8):
            d = prog[b - q]; d = d - 7 if d > 2 else d; double(b, b == q + 7); s.put(b * 4, crash(), .5 if b % 2 == 0 else .25, .2)
            s.put(b * 4, chord(P(d), s.b * 3.9), .46); [s.put(b * 4 + k / 2, bass(s.m(d, 0) - 12 + (12 if d < -2 else 0), s.b * .45), .38) for k in range(8)]
            [s.put(b * 4, organ(s.m(d + i, 1), s.b * 3.9), .12, .5) for i in (0, 2, 4)]
    for b in range(20, 24):
        d = (0, -2, -1, 0)[b - 20]; double(b, b == 23); s.put(b * 4, chord(P(d), s.b * 3.9), .40); [s.put(b * 4 + k / 2, bass(s.m(d, 0) - 12, s.b * .45), .38) for k in range(8)]
    s.line(20, "7 9 11 9 14 11 9 7 | 5 7 9 7 12 9 7 5 | 6 8 10 8 13 10 8 6 | 7 . 11 . 14 . . .", solo, .42, 1, .5); s.cap(20, "(solo van een man met een bliksemafleider)")
    say_ = "0 0 0 0 0 0 0 0 | 0 0 0 0 0 . - -"
    r = ("7 7 9 . . . - - | 7 7 11 . . . - -", "- 9 9 9 9 8 7 . | 6 . . . - - - -", "7 7 9 . . . - - | 7 7 11 . . . - -", "- 9 9 9 8 7 6 . | 7 . . . . . - -")
    for q, ls in ((4, ("Goedenavond, hier het weer, er komt een buitje aan", "De schuur van Harm die vloog voorbij, de koe is blijven staan", "Morgen af en toe wat zon en af en toe een dak", "Harrie hangt al in een wilg, nog altijd op zijn gemak")), (24, ("Kans op hagel, kans op storm, een kleine kans op vis", "De wind die komt uit alle kanten, behalve waar hij is", "Rinus zoekt zijn hotel nog, het was nog niet betaald", "Dit was Wim, ik ga naar huis, dat net is weggewaaid"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, say_, w, "alex", 1.05, 0, .2, talk=1)
    for q, ls in ((12, ("Code paars! Code paars!", "De lucht valt naar beneden", "Code paars! Code paars!", "En Truus is uitgegleden")), (32, ("Code paars! Code paars!", "De straat is weggedreven", "Code paars! Code paars!", "Wie heeft dit goedgekeurd"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, r[k], w, "geert", 1., 1, .6, also=[("bas", -7, .8), ("alex", 0, .6), ("truus", 2, .5)], vib=.020, scoop=.9, glide=.06)
    s.put(160, chord(P(0), s.b * 7), .5); s.put(160, crash(), .6, .3); s.put(160, kick(1.3), .7); [s.put(164 + k, bell(s.m(0, 1), 2.6), .5, .8) for k in (0, 4, 8)]
    s.sing(42, "0 0 0 0 0 . - - | - - - - - - - -", "En dan nu de sport", "alex", 1., 0, .3, talk=1)
    return s.done("paars", .3)

def brugopen():
    """Gospel for people who have been waiting at a bridge since this morning."""
    s = Song(98, 41, MAJOR, 38, .30); verse = [0, 0, 3, 4, 0, 5, 4, 0]; ref = [3, 0, 3, 0, 3, 5, 4, 0]
    for b in range(38):
        big = 10 <= b < 18 or 26 <= b < 34; c = ref[(b - 10) % 8] if big else 0 if b >= 36 else verse[(b - 2) % 8] if b >= 2 else (3, 4)[b]; d = c - (7 if c > 3 else 0); nxt = 0
        for k, n in enumerate((d, d + 2, d + 4, d + 5)): s.put(b * 4 + k, bass(s.m(n, 0), s.b * .8), .85)
        for k in ((0, 1.5, 2.5) if big else (0, 2.5)): [s.put(b * 4 + k, organ(s.m(d + i, 1), s.b * (1.3 if k == 0 else .8)), .17 if big else .12, .4) for i in (0, 2, 4, 7)]
        for k in (1, 3): s.put(b * 4 + k, clap(), .80 if big else .55, .45); s.put(b * 4 + k, snare(), .30)
        for k in ((0, 1.5, 2) if big else (0, 2)): s.put(b * 4 + k, kick(1.), .6)
        for k in range(8): s.put(b * 4 + k / 2, sleigh(), .42 if big and k % 2 else .18)
        for k in (.5, 1.5, 2.5, 3.5): [s.put(b * 4 + k, rhodes(s.m(d + i, 1), s.b * .35), .15, .3) for i in (2, 4, 7)]
        if b in (9, 25): [s.put(b * 4 + 2 + k / 4, tom(230 - 18 * k), .5, .3) for k in range(8)]
    s.line(0, "9 8 7 5 4 5 7 8 | 9 . 8 . 6 . 4 .", organ, .34, 1, .5); s.cap(0, "(orgel, koor en een draaiende motor)")
    v = ("- 4 4 4 4 5 4 2 | 4 . . . - - - -", "- 5 5 5 5 4 2 . | 1 . . . - - - -", "- 4 4 4 4 5 7 5 | 7 . . . - - - -", "- 8 8 7 5 4 2 . | 0 . . . - - - -")
    r = ("7 7 9 . 7 5 5 7 | 9 . 7 . - - - -", "7 7 9 . 7 5 5 5 | 4 . . . - - - -", "7 7 9 . 11 . 9 7 | 9 . 7 . - - - -", "- 8 8 8 8 7 5 6 | 7 . . . - - - -")
    crew = [("bas", -7, .7), ("alex", 0, .6), ("truus", 2, .6)]
    for q, ls in ((2, ("Ik sta al sinds vanmorgen vroeg", "voor een lampje rood en klein", "Mijn koffie is al uren koud", "en mijn boot wil ergens zijn")), (18, ("Er staat een rij tot Zwartsluis toe", "daar is een kind geboren", "Er is een stel getrouwd vandaag", "en de brug heeft niets te horen"))):
        for k, w in enumerate(ls):
            s.sing(q + 2 * k, v[k], w, "truus", 1., 1, .5, vib=.018, scoop=1.0, glide=.08)
            s.sing(q + 2 * k + 1, "- - - - 5 . 4 .", ("Amen", "O ja")[k % 2], "geert", .75, 1, .6, show=False, also=[("bas", -7, .7), ("alex", 2, .5)], scoop=1.2)
    c = ("Halleluja, de brug gaat open", "Halleluja, het licht springt op groen", "Halleluja, nooit meer hopen", "Nee toch, hij heeft nog iets te doen")
    for q in (10, 26):
        for k, w in enumerate(c): s.sing(q + 2 * k, r[k], w, "geert", 1., 1, .6, also=crew, vib=.022, scoop=1.0, glide=.07)
    s.sing(34, r[0], "Halleluja, hij komt eraan nu", "truus", 1., 1, .6, also=[("geert", -2, .6), ("bas", -7, .6)], vib=.022, scoop=1.0); s.sing(36, "- 8 8 8 8 7 5 6 | 7 . . . - - - -", "maar nu wil ik niet meer varen", "truus", 1., 1, .6, also=[("geert", -2, .6), ("bas", -7, .6)], vib=.022, scoop=1.0)
    return s.done("brug", .32)

def pan(m, sec):
    """A steel drum: an oil barrel with ambitions."""
    t = T(min(sec, .55) + .25); f = hz(m); return (np.sin(2 * np.pi * f * t + 1.5 * np.exp(-t * 18) * np.sin(2 * np.pi * f * 2 * t)) + .55 * np.sin(2 * np.pi * f * 2.003 * t) * np.exp(-t * 3) + .22 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 8)) * np.exp(-t * 5.5) * env(len(t), .003, .05) * .8
def wood(f=900): t = T(.14); return np.sin(2 * np.pi * f * t) * np.exp(-t * 48) + .4 * np.sin(2 * np.pi * f * 2.7 * t) * np.exp(-t * 70)

def rondvaart():
    """Calypso on a tour boat. The guide points out everything, and everything is a bridge."""
    s = Song(122, 48, MAJOR, 44); ref = [0, 4, 4, 0, 0, 3, 4, 0]; ver = [0, 0, 3, 4, 0, 3, 4, 0]
    for b in range(44):
        big = 12 <= b < 20 or 32 <= b < 40; talk_ = 4 <= b < 12 or 24 <= b < 32
        c = ref[(b - 12) % 20 % 8] if big else ver[(b - 4) % 20 % 8] if talk_ else (0, 3, 4, 0)[b % 4]; d = c - (7 if c > 3 else 0)
        for k, n, l in ((0, d, 1.3), (1.5, d + 2, .9), (2.5, d + 4, .5), (3, d + 4, .8)): s.put(b * 4 + k, bass(s.m(n, -1), s.b * l), .95)
        for k in (.5, 1, 2, 2.5, 3.5): [s.put(b * 4 + k, pluck(s.m(d + i, 1), .22, 1.2, 9), .20 if big else .15, .2) for i in (2, 4, 7)]
        for k in (0, 2): s.put(b * 4 + k, kick(.9), .55)
        for k in (1.5, 3): s.put(b * 4 + k, snare(), .34 if big else .22, .2)
        for k in range(8): s.put(b * 4 + k / 2, hat(70), .30 if k % 2 else .16)
        for k, f in ((0, 900), (.75, 900), (1.5, 1250), (2.5, 900), (3, 1250)): s.put(b * 4 + k, wood(f), .20, .2)
        if big: [s.put(b * 4 + k, sax(s.m(d + i, 1), s.b * .3), .10, .4) for k in (3, 3.5) for i in (2, 4)]
        if b in (3, 11, 23, 31): [s.put(b * 4 + 2 + k / 4, tom((230, 210, 190, 230, 200, 170, 150, 130)[k]), .5, .3) for k in range(8)]
        if talk_ and b % 2: [s.put(b * 4 + 3 + k / 4, pan(s.m(d + (4, 5, 7, 9)[k], 1), .2), .24, .4) for k in range(4)]
    tune = "7 . 9 11 . 9 11 . | 10 . 12 10 . 7 8 9 | 8 . 6 8 . 11 8 6 | 7 . 9 7 . 4 7 ."
    s.line(0, tune, pan, .52, 1, .4); s.cap(0, "(olievaten, een gids en een heel lage zon)")
    s.line(20, tune.replace("11 .", "11 14"), pan, .52, 1, .4); s.cap(20, "(solo op een regenton)"); s.line(40, tune, pan, .50, 1, .4)
    said = "0 0 0 0 0 0 0 0 | 0 0 0 0 0 0 - -"
    for q, ls in ((4, ("Welkom aan boord, mijn naam is Gijs, ik ben vandaag uw gids", "Dit water is een meter diep, dat weet ik van mijn fiets", "De boerderijen zijn heel oud, de bitterballen ook", "Wie nu zijn hand in water steekt, die krijgt hem nat weerom")), (24, ("De boot die fluistert, zegt men hier, maar niemand die hem hoort", "Dit huis is van een dokter uit een plaats die ik vergat", "Dat is een eend, en dat een eend, maar die daar is van hout", "Het toilet is weer aan de wal, dat was een uur gelee"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, said, w, "alex", 1.05, 0, .2, talk=1)
    r = ("4 4 7 . 4 4 7 . | 8 8 8 9 8 . 6 .", "4 4 8 . 4 4 8 . | 9 9 8 7 9 . 7 .", "4 4 7 . 7 7 9 . | 10 10 9 10 9 . 7 .", "9 9 7 . 8 8 6 . | 7 4 4 5 6 . 7 .")
    for q, ls in ((12, ("Links een brug, rechts een brug, en daar is er nog een", "Voor een brug, na een brug, en daaronder zit Kees", "Links een brug, rechts een brug, kijk, daar is er weer een", "Buk uw hoofd, buk uw hoofd, au, dat was er ook een")), (32, ("Links een brug, rechts een brug, en daar is er nog een", "Smalle brug, hoge brug, op die brug staat mijn tante", "Links een brug, rechts een brug, kijk, daar is er weer een", "Buk uw hoofd, buk uw hoofd, au, daar gaat weer een Zweed"))):
        for k, w in enumerate(ls): s.sing(q + 2 * k, r[k], w, "geert", 1., 0, .4, also=[("truus", 2, .55), ("bas", -7, .55), ("alex", 0, .6)], vib=.014, scoop=.6, glide=.06)
        s.put((q + 6) * 4 + 3.6, wood(520), 1.0, .4); s.put((q + 7) * 4, tom(120), .7, .3)
    s.sing(42, "- - 0 0 0 0 0 0 | - - - - - - - -", "En nu alles terug", "alex", 1., 0, .3, talk=1)
    return s.done("rondvaart", .3)

TALK = {
 "rondvaart": ("alex", ["Radio Rondvaart. Links hoort u muziek. Rechts ook.", "Dit was de rondvaart. Vergeet uw schoenen niet. Of uw oma."]),
 "paars": ("alex", ["Radio Code Paars. Blijf binnen. Of ga naar buiten, dat maakt niet meer uit.", "Hier is Wim. De barometer staat op stuk."]),
 "brug": ("truus", ["Radio Slagboom. Wij wachten samen met u.", "De brugwachter is even weg. Hij is al even weg sinds maart."]),
 "loeizat": ("geert", ["Radio Loeizat! Vers van de uier!", "Het verkeer. Op de Wijde vaart een koe tegen de richting in. Of met de richting mee. Zij weet het ook niet."]),
 "theedoek": ("truus", ["Radio Theedoek. Voor de betere droger.", "Heren, mag ik uw aandacht. Er staat nog afwas."]),
 "rietkraag": ("geert", ["Radio Rietkraag! Hard, nat, en zonder vergunning.", "Dit was de IJsvogel. Hij heeft een advocaat genomen."]),
 "modder": ("alex", ["Omroep Modderschroef. Wij zijn onderweg naar u toe. Dat kan nog wel even duren.", "U luistert naar Omroep Modderschroef, de zender die ook door eenden wordt ingehaald."]),
 "knotwilg": ("bas", ["Radio Knotwilg. Voor mannen die iets kwijt zijn.", "Truus, als je luistert: de sleutel van de schuur ligt in jouw jas."]),
 "drijftil": ("alex", ["Radio Drijftil. Wij zenden uit vanaf... nou ja, dat wisselt.", "Het weer. Ja. Dat is er."]),
 "fuik": ("bas", ["Piratenzender De Buitenboord! Als de politie luistert: wij zijn een andere zender!", "DJ Tweetakt hier. Mijn moeder vraagt of het zachter kan. Nee mam."]),
 "sirene": ("truus", ["Sirene FM. Kijk niet achterom.", "Verkeersinformatie. Op de Schutsloterwijde staat een file van twee eenden en een sup."]),
 "waterpas": ("geert", ["Radio Waterpas. Recht door zee, haaks op de kant.", "Dit programma is mede mogelijk gemaakt door hout."]),
 "tranen": ("geert", ["Tranentrekker FM. Pak uw zakdoek. Of uw dweil.", "Deze plaat is voor Harrie, die nog steeds omligt."]),
 "kerstbal": ("truus", ["Radio Kerstbal. Het hele jaar door kerst, want niemand weet hoe de installatie uit moet.", "Denk aan elkaar deze dagen. En aan het kattenluik."]),
 "koord": ("bas", ["Omroep Trekkoord. Als u ons niet hoort, geef dan nog een ruk.", "Met dank aan alle schouders uit de regio."]),
 "deur": ("alex", ["Radio Deurpost. Golfhoogte vandaag: nee.", "Dit was een plaat. En dat was een deur."]),
 "barones": ("truus", ["Radio Beulake. Voor mensen met een boot en een achternaam.", "Windverwachting voor de Wijde: geen. De barones ligt aan kop."]),
 "blazen": ("geert", ["Propeller FM! Wat zegt u? PROPELLER FM!", "Verloren voorwerpen: een pet, een parasol en een koe. Af te halen in Zwartsluis."]),
 "ooievaar": ("alex", ["Radio Ooievaar. Wij staan voor u klaar. Op een been.", "Straks de files. Er staat een kikker stil bij Muggenbeet."]),
 "blauw": ("bas", ["Radio Blauw. De enige zender met zwaailicht.", "Een vermist persoon: mijn collega. Hij staat waarschijnlijk in het riet."]),
 "kwaak": ("alex", ["Kwaak FM! Harder, sneller, geler!", "Verzoekje van Kees, nummer veertien. Kees zegt: kwaak."]),
 "zwemvest": ("truus", ["Zwemvest FM. Veilig dansen doe je samen.", "Trek iets aan wat glimt. Dan vinden ze je terug."]),
 "plomp": ("truus", ["Zwoele Plomp FM. Doe je zwemvest maar uit. Nee, toch maar aan.", "Dit was voor alle kikkers die vanavond alleen zijn."]),
}
ADS = [("bas", "Lekt uw boot? Koop dan de emmer van Emmer Emmo! Emmer Emmo. Een emmer. Meer is het niet."),
 ("truus", "Camping De Natte Slaapzak heeft nog plek. Ook in de sloot. Vooral in de sloot."),
 ("alex", "Rinus Reuring Bootverhuur. U huurt hem heel, u betaalt hem kapot."),
 ("geert", "Paling Piet! Vers uit de rook! Vraag niet welke rook!"),
 ("truus", "Dit is een bericht van de waterpolitie. Zes is zes. Ook als u zwaait."),
 ("geert", "Siems Spuiterij! Uw boot in een uur een andere kleur! Wij vragen niks. U ook niet."),
 ("truus", "Zwemles voor volwassenen, elke dinsdag. Neem een vriend mee. En een touw."),
 ("alex", "Gladde Gerrit's groene zeep! Ook lekker op brood!"),
 ("bas", "De gemeente zoekt een vrijwilliger voor het tellen van eendjes. Eigen eendje is een pre."),
 ("bas", "Zoekt u rust, ruimte en stilte? Dan bent u net langs ons gevaren. Bedankt.")]
def talk(job):
    name, who, text = job; x, _ = sing.say(who, text, 1.0); x = resample_poly(x, 640, 441); x = band(x, 180, 7500); e = np.sqrt(np.convolve(x ** 2, np.ones(3200) / 3200, "same")) + .01; x = np.tanh(x / e ** .6 * .9); x /= np.abs(x).max()
    n = len(x) + int(1.3 * SR); y = np.zeros(n); y[int(.7 * SR):int(.7 * SR) + len(x)] = x * .8; r = np.random.default_rng(len(text)); k = int(.5 * SR); t = np.arange(k) / SR
    y[:k] += band(r.normal(0, 1, k), 600, 6000) * np.exp(-t * 5) * .22 * np.clip(t * 40, 0, 1) + np.sin(2 * np.pi * np.cumsum(700 + 1400 * np.sin(t * 19)) / SR) * np.exp(-t * 9) * .10
    for i, m in enumerate((69, 73, 76, 81) if len(text) % 2 else (76, 72, 67, 72)): b = bell(m, .5) * .35; q = int((.18 + i * .10) * SR); y[q:q + len(b)] += b[:max(0, n - q)]
    write(name, y / np.abs(y).max() * .82); return name, round(n / SR, 2)
