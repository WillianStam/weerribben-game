# Ontwerpplan

Dit plan stuurt het bouwen. Wat de game is, staat in [GAME-CONCEPT.md](GAME-CONCEPT.md). Hier staat in welke volgorde we bouwen en wanneer iets goed genoeg is.

## Uitgangspunten

1. **Varen is de basis.** Hard en strak varen moet op zichzelf al leuk zijn, ook zonder sprong.
2. **Een sprong heeft een aanleiding.** Een schans, weg, boomstam of golf. Springen op vlak water levert niets op.
3. **De map is echt.** Water, wegen, bruggen en huizen komen uit open kaartdata van Weerribben-Wieden. Wat we voor het spel toevoegen, zoals schansen, leggen we daar bovenop.
4. **De iPhone bepaalt de grens.** Wat daar niet soepel draait, gaat eruit of wordt lichter.

## Hoe je snelheid verdient

| Wat je doet | Gevolg |
|---|---|
| Strak en vloeiend varen | Je bouwt langzaam extra snelheid op ("flow") |
| Bocht dicht langs de oever of het riet nemen | Flow stijgt sneller |
| Van een schans, weg of golf springen en netjes landen | Boost |
| Trick na een echte sprong | Punten en meer boost |
| Los springen op vlak water | Klein hopje om iets te ontwijken, geen punten of boost |
| Slingeren, hard sturen of remmen | Flow daalt |
| Door het riet varen | Je wordt iets langzamer, geen punten |
| Botsen | Flow en combo weg |

## Rondes

Elke ronde levert een speelbare versie op die online komt.

### Ronde 1: echte map en beter varen (nu)

- Belt-Schutsloot en omgeving uit kaartdata van het Kadaster
- Hogere basissnelheid, flow en eerlijke beloningen
- UI: snelheid, flow, minimap, score, race en pauze

**Klaar als:** de automatische schipper het parcours zonder botsing uitvaart, vloeiend varen meetbaar sneller is dan slingeren of steeds springen, en los springen geen punten geeft.

### Ronde 2: gevoel

- Geluid: motor, water, riet, landing
- Trillen van de camera bij klappen, betere spetters
- Geest van je eigen beste race
- Bijstellen op basis van jouw test op de iPhone

**Klaar als:** jij drie races achter elkaar wilt varen zonder dat ik het vraag.

### Ronde 3: achter de boot

- Kinderplankje, daarna kneeboard en wakeboard
- Touw, slingeren over de hekgolf, eigen tricks per board
- Een tweede boot met een eigen karakter: de punter

**Klaar als:** varen en boarden allebei leuk zijn met dezelfde besturing.

### Ronde 4: leven op het water

- Visser die je kort achtervolgt als je een fuikpaal raakt
- Vrienden op het vlot, puntgolf en trick-events
- Toeristen in fluisterbootjes en eenden

**Klaar als:** er elke halve minuut varen iets te zien of te doen is.

### Ronde 5: grotere wereld en verhaal

- Beulakerwijde, Belterwijde en Giethoorn, in stukken geladen
- Sluis met sluiproute
- Van toerist naar local, boten vrijspelen, skins

**Klaar als:** een nieuwe speler zonder uitleg weet wat het volgende doel is.

## Werkwijze per ronde

1. Bouwen in kleine stappen.
2. De automatische proefvaart draaien (`game/tests/sim.gd`).
3. Foto's op vaste plekken maken en de zwaarte van het beeld meten (`game/tests/look.gd`).
4. Bijstellen tot de eisen van die ronde gehaald zijn.
5. Online zetten en jouw reactie verwerken in dit plan.

## Wat ik aan jou voorleg

- Smaak: hoe het voelt op de telefoon
- Keuzes die het verhaal of de sfeer veranderen
- Alles wat geld kost of een account nodig heeft
