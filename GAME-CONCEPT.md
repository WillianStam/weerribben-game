# Game-concept: hillbilly-watersport in Weerribben-Wieden

Werktitel: nog te kiezen. Versie van 22 december 2026, op basis van de brainstorm.

## In het kort

Een telefoongame met het gevoel van een downhill-snowboardgame, maar dan op het water van Weerribben-Wieden. Je vaart vrij rond met boten en hangt erachter op boards. Je springt over boomstammen, wegen en sluizen, en scoort met tricks. De stijl is gestileerd en warm, met overdreven natuurkunde en een flinke knipoog. Fotorealistisch hoeft niet.

We maken hem voor de lol. Geld verdienen is geen doel; skins kunnen later altijd nog.

## Eerste versie: Belt-Schutsloot

Doel: ontdekken of varen, springen en tricks doen op een telefoon lekker aanvoelt. Zolang dat niet zo is, bouwen we er niets bij.

**Wel**

- Een klein stuk Belt-Schutsloot: een paar vaarten, riet, een weg en een stuk open water
- Eén bootje, met een camera achter de speler
- Automatisch varen, sturen, afremmen, scherpe bocht en springen
- Een paar tricks met score en combo
- Een omgekeerd bootje als schans, een boomstam en een sprong over de weg
- Eén tijdrace die start bij de fuikpalen, met je eigen beste tijd
- Speelbaar op je telefoon

**Nog niet**

- Boards achter de boot (de eerste uitbreiding hierna)
- Andere gebieden, verhaal en vrijspelen
- Achtervolgers, vrienden-events, minimap en first person
- Skins en online scores

Eerst bouwen we met simpele blokvormen. Modellen uit Blender komen erin zodra het varen goed voelt.

## Spelwereld

De vrije modus is de standaard. Uitdagingen kom je al varend tegen.

| Plek of punt | Wat gebeurt er |
|---|---|
| Fuikpalen | Starten een race tegen je eigen tijd |
| Vlot met vrienden, of een kampvuur op de oever | Start een trick-event |
| Grote plas | Waterpark met drijvende rails, steigers en schansen |
| Sluis | Netjes wachten, of eroverheen springen via een zijroute |
| Weg of dijk | Eroverheen springen met boot of board |
| Laagveenmoeras | Omgevallen bomen en smalle doorgangen, geschikt voor de hovercraft |

Een kleine kaart laat zien waar je heen moet. Gebieden speel je vrij, met Giethoorn en Belt-Schutsloot als basis.

**Achtervolgers.** Raak je een fuikpaal, dan komt er iemand kort achter je aan. Word je gepakt, dan word je alleen vertraagd.

**Puntgolf.** Bij een event komen twee vrienden met hun boten langs. Waar hun golven elkaar kruisen, kun je zonder schans extra hoog springen.

## Boten

Elke boot vaart anders. Een andere boot is dus niet automatisch een betere. De rollen hieronder zijn een voorstel.

| Boot | Voorgestelde rol |
|---|---|
| Fluisterbootje | Traag en vergevingsgezind |
| Punter of platbodem | Ondiep water en smalle sloten |
| Sloep | Rustig rondvaren |
| Consoleboot | Allrounder, goed om iemand te trekken |
| Jetski | Wendbaar, voor tricks |
| Hovercraft | Over land en moeras |
| Groot jacht | Log, maar maakt enorme golven |

Extra ideeën: een airboat, een speedboot en een zelfgebouwd vlot van pallets.

## Boards

De volgorde waarin je ze vrijspeelt:

1. Houten plankje of kinderplankje
2. Kneeboard of surfplank
3. Waterski's en wakeboard
4. Foilboard (snel en vloeiend) en flyboard (hoog en spectaculair)

## Tricks en score

- **In de lucht:** spins, flips en grabs
- **Grinds:** glijden over boomstammen, steigers en omgekeerde bootjes
- **Specials:** bijvoorbeeld zelf over de boomstam springen terwijl je board eronderdoor gaat

Tricks achter elkaar vormen een combo die je score vermenigvuldigt. Val je, dan ben je de punten van die combo kwijt.

Je kunt een drankje in je hand houden, van een verzonnen merk en niet herkenbaar als alcohol. Een mogelijke bonus: een combo halen zonder te morsen.

## Besturing

Het moet super simpel zijn en soepel aanvoelen. Dit is het voorstel om te testen:

| Actie | Bediening |
|---|---|
| Varen | Automatisch, tot kruissnelheid |
| Sturen | Duim links of rechts: halverwege het scherm flauw, onderin scherp |
| Springen | Beide duimen tegelijk |
| Trick | In de lucht swipen, elke richting een andere trick |
| Afremmen | Tweede duim erbij houden, kost snelheid |
| Boost | Verdienen met tricks |

De camera staat achter de speler. First person komt later als tweede stand.

## Techniek

- **Engine:** Godot 4.8. Gratis, geschikt voor telefoons, en scènes en code zijn tekstbestanden, zodat we alles samen in Claude Code kunnen maken
- **Modellen:** Blender
- **Water:** een simpel golfmodel dat goed speelt, geen echte watersimulatie

## Testen op de telefoon

| Route | Werkt op | Wat is nodig | Kanttekening |
|---|---|---|---|
| Via de browser | Android en iPhone | Godot met exportsjablonen; telefoon op dezelfde wifi | Minder snel dan een echte app. Mogelijk is een beveiligde verbinding (HTTPS) nodig |
| Android-app | Android | Ook Java 17 en de Android SDK | Beste indruk van snelheid en besturing |
| iPhone-app | iPhone | Een Mac met Xcode | Kan niet rechtstreeks vanaf deze Windows-laptop |

Keuze: we testen op een iPhone, als webapp via GitHub Pages. Dat geeft een vaste link met HTTPS, die je op je beginscherm kunt zetten.

- `game/` is het Godot-project
- `mapdata/` haalt de echte kaart op en zet hem om voor de game. Bron: BRT TOP10NL en BGT, Kadaster via PDOK (TOP10NL onder CC BY 4.0). De kleuren van het land komen uit de luchtfoto van Beeldmateriaal Nederland (CC BY 4.0)
- Huizen: 3DBAG (tudelft3d en 3DGI, CC BY 4.0). Hoogtes van bruggen en bomen: AHN via PDOK. Volgorde: `fetch.py`, `fetch_photo.py`, `fetch_houses.py photo`, `fetch_houses.py houses`, `fetch_trees.py`, `build.py`, `village.py`
- `docs/` is de webversie die GitHub Pages toont
- `sound/make_sounds.py` maakt alle geluiden zelf, zonder opnames of licenties van anderen
- `sound/make_radio.py` en `sound/songs.py` componeren en spelen de nummers van de radio, `sound/sing.py` laat de stemmen zingen (nodig: ffmpeg, piper-tts, pyworld en de stemmen van Piper, CC0)
- Letters: Lilita One en Nunito (OFL)
- `mapdata/build_nav.py` rekent uit waar achtervolgers kunnen varen
- `figures/` maakt de mensen en vogels, `mapdata/garden.py` de spullen in de tuinen
- `blender/make_models.py` maakt de modellen (boot met schipper, boerderij, knotwilg, boomstam)
- `game/tests/sim.gd` is een automatische proefvaart die de natuurkunde controleert

## Nog te beslissen

1. **Naam van de game.** Nu staat er "Weerribben, volle bak door het riet".
2. **Schaatsen.** In de winter schaatsen over bevroren vaarten is geopperd, maar nog niet besproken. De winter zelf zit er wel in.
