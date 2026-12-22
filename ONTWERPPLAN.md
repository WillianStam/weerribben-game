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

### Ronde 1: echte map en beter varen (klaar)

- Belt-Schutsloot en omgeving uit kaartdata van het Kadaster
- Hogere basissnelheid, flow en eerlijke beloningen
- UI: snelheid, flow, minimap, score, race en pauze

**Klaar als:** de automatische schipper het parcours zonder botsing uitvaart, vloeiend varen meetbaar sneller is dan slingeren of steeds springen, en los springen geen punten geeft.

### Ronde 2: gevoel (staat online, wacht op jouw test)

- Klaar: geluid van motor (elke boot anders), water, drift, riet, sprongen en klappen, met een knop om het uit te zetten
- Klaar: camera leunt mee in de bocht en trilt bij klappen, de boot veert door bij een landing, spetters en een golfring
- Klaar: geest van je eigen snelste race, met het tijdverschil per poort
- Klaar na jouw test: sturen met duimzones, springen met beide duimen, plankje snijdt en blijft hangen, sterker gevoel van snelheid
- Nog te doen: verder bijstellen op basis van jouw test op de iPhone

**Klaar als:** jij drie races achter elkaar wilt varen zonder dat ik het vraag.

### Ronde 3: achter de boot (eerste test staat online)

Naar voren gehaald, omdat we beide spelvormen naast elkaar willen testen:

- Klaar: kiezen in het menu tussen zelf varen en achter de boot
- Klaar: plankje aan een touw, zwaaien over de hekgolf, trickrun van 90 seconden op de Schutsloterwijde
- Klaar: drie boten met eigen snelheid, stuurgedrag, drift en hekgolf

Nog te doen:

- Kneeboard en wakeboard met eigen tricks
- Achter de boot door het dorp en de sloten

**Klaar als:** varen en boarden allebei leuk zijn met dezelfde besturing.

### Ronde 3b: het echte dorp (staat online)

- Huizen met hun echte vorm en hoogte (3DBAG). Dakmateriaal afgeleid uit de luchtfoto: riet, rode pannen, donkere pannen of plaat. Muren, ramen en deuren zijn geschat naar bouwjaar en de welstandsnota: baksteen, witte kozijnen, geteerd hout aan de schuurkant.
- Bruggen per stuk bekeken op de luchtfoto (8 cm): twee ophaalbruggen, houten loopbruggen, witte padbruggetjes over de zijsloten, asfaltbruggen. Hoogte uit de hoogtekaart. Over de vaart liggen de meeste hoger dan echt, anders past de boot er niet onder.
- De brug bij Belterweg/Schutsloterpad die alleen nog op de kaart stond is weg: op de luchtfoto staan daar alleen palen.
- Beschoeiing langs de dorpsvaarten, 94 echte steigers, bolders, bankjes, lantaarns en aangemeerde boten (plek van de boten is verzonnen).
- Echte bomen met hun echte hoogte, uit de hoogtekaart.
- Wandelaars en fietsers over de echte paden, wegen en bruggen; wie dichtbij is zwaait.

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

## Hoe de boten verschillen

| Boot | Sturen | Drift | Achter de boot |
|---|---|---|---|
| Roeiboot | Reageert meteen, draait het scherpst | Veel: hij scheert dwars over het water | Gemiddelde hekgolf |
| Punter | Rustig en precies | Bijna niet | Lage hekgolf |
| Consoleboot | Reageert later, hoogste snelheid | Schuift lang door | Hoogste hekgolf |

Dwars gaan kost snelheid. Een drift moet dus een krappe bocht opleveren.

## Werkwijze per ronde

1. Bouwen in kleine stappen.
2. De automatische proefvaart en de menutest draaien (`game/tests/sim.gd`, `race.gd`, `touch.gd` en `menu.gd`).
3. Foto's op vaste plekken maken en de zwaarte van het beeld meten (`game/tests/look.gd`).
4. Bijstellen tot de eisen van die ronde gehaald zijn.
5. Online zetten en jouw reactie verwerken in dit plan.

## Wat ik aan jou voorleg

- Smaak: hoe het voelt op de telefoon
- Keuzes die het verhaal of de sfeer veranderen
- Alles wat geld kost of een account nodig heeft
