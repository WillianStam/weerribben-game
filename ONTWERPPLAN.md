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
- Klaar: plankje, kneeboard, wakeboard en trekkerband, elk met eigen snijgedrag, sprong en tricks

Nog te doen:

- Achter de boot door het dorp en de sloten

**Klaar als:** varen en boarden allebei leuk zijn met dezelfde besturing.

### Ronde 3b: het echte dorp (staat online)

- Huizen met hun echte vorm en hoogte (3DBAG). Dakmateriaal afgeleid uit de luchtfoto: riet, rode pannen, donkere pannen of plaat. Muren, ramen en deuren zijn geschat naar bouwjaar en de welstandsnota: baksteen, witte kozijnen, geteerd hout aan de schuurkant.
- Bruggen per stuk bekeken op de luchtfoto (8 cm): twee ophaalbruggen, houten loopbruggen, witte padbruggetjes over de zijsloten, asfaltbruggen. Hoogte uit de hoogtekaart. Over de vaart liggen de meeste hoger dan echt, anders past de boot er niet onder.
- De brug bij Belterweg/Schutsloterpad die alleen nog op de kaart stond is weg: op de luchtfoto staan daar alleen palen.
- Beschoeiing langs de dorpsvaarten, 94 echte steigers, bolders, bankjes, lantaarns en aangemeerde boten (plek van de boten is verzonnen).
- Echte bomen met hun echte hoogte, uit de hoogtekaart.
- Wandelaars en fietsers over de echte paden, wegen en bruggen; wie dichtbij is zwaait.

### Ronde 4: leven op het water (staat online, wacht op jouw test)

- Schippers en rijders opnieuw gemaakt: gewrichten, handen aan helmstok, stuur of touw, en ze reageren op bochten, sprongen en klappen.
- Verkeer: fluisterboten, sloepen, kano's, suppers en een rondvaartboot. Rakelings langs of eroverheen geeft punten. In een race vaart iedereen elke keer hetzelfde.
- Waterpolitie: vijf controleplekken met een bord "6". Harder dan 45 km/u is flitsen en een achtervolging. Afschudden kan door over land of een boomstam te springen, in het riet te duiken of weg te varen. Gepakt kost 250 punten. Alleen bij vrij varen. De 6 km/u is een aanname voor het spel.
- Visser die achter je aan komt als je bij vrij varen zijn fuikpalen raakt.
- Vlot met vrienden op de Schutsloterwijde en de puntgolf: 45 seconden, 1500 punten halen.
- Eenden, meerkoeten, zwanen en reigers.

**Klaar als:** er elke halve minuut varen iets te zien of te doen is.

### Ronde 4b: de oevers (staat online)

- Waar rietland, weide, bos en tuin ligt komt uit de open kaart (BGT). Wat er precies staat is verzonnen.
- Riet in lagen (dichtbij losse stengels, verder weg eenvoudiger), gemaaid rietland met rietschoven, gele lis, kattenstaart, lisdodde, plompenbladen, koeien.
- Tuinen: gazon, heggen, witte hekjes, hortensia's, terrasjes, waslijnen, trampolines.
- Bomen met geschilderde bladeren.
- Als een telefoon het niet bijhoudt, wordt het beeld vanzelf iets minder scherp.

### Ronde 4c: de radio (staat online)

- Drieëntwintig zenders, vrij te spelen met al je punten samen: van 2.500 tot 105.000.
- Eigen muziek uit `sound/make_radio.py` en `sound/songs.py`: moerasrock, polka, country, reggae, smartlap, hiphop, surf, shanty, ska, disco en nog meer. Alles gezongen door computerstemmen; de tekst loopt mee in beeld.
- Presentatoren en verzonnen reclames tussen de nummers.
- Niemand heeft de liedjes nog echt beluisterd. Een spraakherkenner verstaat het grootste deel van de tekst.

### Ronde 5: verhaal en achtervolging (staat online, wacht op jouw test)

- **Moerasboot:** vierde boot, met propeller achterop. Glijdt over riet en gras. Vrij te spelen met tien sterren; kan niemand achter zich trekken.
- **Achtervolging, extra:** touw over het water (springen, vanaf twee sterren), vuurpijl (helikopter weg of agenten afgeleid), krat kippen (twee boten stil), niveau "Smokkel" dat telt in bezorgde pakketten. Code in `pursuit.gd`, foto's met `tests/chase_look.gd`.
- **Beulake:** scheve kerktoren en een dak in de Wijde (872, 238). De klok luidt als je er binnen 11 meter langs vaart. Het echte dorp Beulake verdronk in 1775 en 1776, in de Beulakerwijde; deze toren is verzonnen. Verhaaldeel zeven, opdracht 26 tot en met 29. Code in `beulake.gd`, foto's met `tests/beulake_look.gd`.
- **Enteren:** vaart een politieboot te lang naast je (vanaf twee sterren), dan springt Wouter aan boord. Slingeren, driften of springen gooit hem overboord, en dan stopt iedereen om hem eruit te vissen. Lukt het niet binnen negen seconden, dan zet hij de motor uit. Code in `boarder.gd`, foto's met `tests/board_look.gd`.
- **Huizen:** elke voordeur heeft een eigen kleur, boven ramen en deuren ligt een rand van staande bakstenen, en in de winter zijn de bloemen uitgebloeid.
- **Onweer:** nieuw weer bij vrij varen en een eigen niveau bij de achtervolging. Regen, kringen op het water, hogere golven, plassen, buigend riet, bliksem en donder die later komt. Een inslag kan een politieboot stilleggen en de helikopter vliegt niet. Code in `storm.gd`.
- **Menu's:** gezichten in de lijst met opdrachten, sterren per deel, en een donkere laag achter de lijsten (die had door een fout nooit gewerkt).
- **Code paars:** verhaaldeel negen, opdracht 34 tot en met 38, helemaal in de storm. Nieuw: weerman Wim, parasols en kampeerders in het water. Foto's met `tests/storm_look.gd`.
- **De koe van Harm:** verhaaldeel acht, opdracht 30 tot en met 33. Berta jat een sloep en laat vlaaien achter. Ze zit ook in het niveau "Politie". Twee koeienponten varen op de brede stukken water. Foto's met `tests/cow_look.gd`.
- **Tijdrace:** vier banen (Rondje, Dorp, De Wijde, Het riet), elk met eigen record, geest en sterren. Getest met `tests/tracks.gd`.
- **Erven:** moestuinen, kabouters, badkuipen met bloemen, kippenhokken, omgekeerde kano's, tractors en ooievaarsnesten. Verzonnen aankleding, geplaatst door `mapdata/village.py` op plekken waar ruimte is.
- **De Wijde:** een zeilclub van acht boten vaart rondjes om twee boeien; langs vijf zeilers scheren geeft een bonus. Boeien geven de vaargeul aan. Alles staat in `game/scripts/regatta.gd`. De club en de barones zijn verzonnen.
- **Verhaal:** 43 klussen in tien delen, van De toerist tot en met De geitenhoorn. De klussen staan in `game/scripts/story.gd`. Deel vier mag rond kerst ook zonder de eerste drie.
- **Achtervolging:** acht niveaus, waaronder Dorp, Nacht, Mist, Wraak, Sneeuw, Onweer en Smokkel, met politieboten, waterscooters, blokkades en een helikopter. Twee sterren openen het volgende niveau.
- **Politie:** het zesde niveau draait het om. Jij vaart de politieboot en houdt vluchters aan. Elke aanhouding geeft extra tijd.
- **Siems spuiterij:** vaar er ongezien doorheen en je hebt een andere kleur en twee sterren minder.
- **Prijzenkast:** badeendjes zoeken, medailles en een klus van de dag.
- **Sfeer:** dag, avond, nacht, mist, onweer, winter en kerstnacht. In december opent het spel in de sneeuw.
- **Foto:** vanuit het pauzemenu loop je met de camera om je boot en deel of bewaar je een foto.
- **Trage telefoon:** het spel tekent zelf stap voor stap minder riet en schaduw. Met "Beeld" bij de opties kies je het zelf.

Verzonnen en niet uit de kaart: de plek van molens, tjaskers, uitkijktoren, vissers, spuiterij, sneeuwpoppen, lichtslingers, kerstbomen, brievenbussen en bankjes.

### Ronde 6: grotere wereld

- **Giethoorn (staat online):** tweede vaargebied uit dezelfde open data, met 485 gebouwen, 69 bruggen en een rondje van 4,5 km door dorp, meer en rietland. Te kiezen bij vrij varen, twee tijdraces en een eigen achtervolging. De kaart (5 MB) komt pas binnen als je erheen vaart. Let op: GitHub Pages stuurt bestanden ingepakt; daarom staat `accept_gzip` op het web uit in `trip.gd`. Test zulke dingen altijd op de echte site. Maken: `PLACE=giethoorn` voor de scripts in `mapdata`; wisselen gaat via `game/scripts/trip.gd`; test in `tests/travel.gd`.
- **Giethoorn, vervolg (staat online):** verhaaldeel tien "De geitenhoorn" met gids Gijs, bolle bruggen, twintig drijvende klompen en de calypsozender Radio Rondvaart. In beide dorpen ligt snackbar De Natte Hap op het water: vaar erlangs voor een volle boost (`game/scripts/snack.gd`).
- Beulakerwijde en Belterwijde
- Sluis met sluiproute
- Boten vrijspelen

**Klaar als:** een nieuwe speler zonder uitleg weet wat het volgende doel is.

### Ronde 7: afschudden (staat online, wacht op jouw test)

- **Doel:** schud de politie drie keer af. Elke keer is een ster. Smalle slootjes, boomstammen, schijnbewegingen en stunts helpen; op open water halen ze je sneller in. Na het afschudden is het even rustig water.
- **Politie:** zoekt je, heeft bedenktijd, botst tegen steigers, huizen en dichte bruggen, en vaart in het dorp rustiger. De camera tilt op als ze vlak achter je zitten.
- **Boomstammen** hangen over het water (`mapdata/trunks.py`): bukken gaat vanzelf, springen kost je hoofd.
- **Bruggen:** twee ophaalbruggen in Belt-Schutsloot gaan soms open, of als je tegen de bel vaart (`game/scripts/bridges.gd`).
- **Afsnijden** geeft boost. In Giethoorn liggen schansen over smalle stroken land (`mapdata/cuts.py`).
- **Kaartrand en land:** de camera zoomt uit en zet je terug op goed water. Drie harde klappen kort na elkaar en je zinkt.
- **Leven:** boze wandelaars, vissers op wisselende plekken, lichte bootjes die je opzij duwt voor 100 minpunten.
- **Snelheidsgevoel** komt uit de camera en de randen van het beeld, niet uit een hogere snelheid.
- Tests: `ronde.gd`, `escape.gd`, `dodger.gd`; beelden met `ronde_look.gd` en `stam_look.gd`.

### Ronde 8: de schuur (staat online, wacht op jouw test)

- **Drie plekken** (`game/scripts/workshop.gd`): planken in het bos, roeiboot en punter op hun kop in de botenschuur, consoleboot en moerasboot in de botenzaak.
- **Kleur** zie je meteen op de boot, met een wolk verf. De motor hangt ernaast op een rek.
- **Elke plek groeit mee** bij 4, 12, 25 en 45 sterren uit het verhaal, bijvoorbeeld met een vuurtje, een kachel of een rode loper.
- Test: `schuur.gd`; beelden met `deel3_look.gd -- schuur`.

### Ronde 9: echter dorp en het biertje (staat online, wacht op jouw test)

- **Uit de open kaart** (`mapdata/real.py`, `game/scripts/real.gd`): straatnaamborden langs het water, 31 kleine windmolentjes in de weilanden, meerpalen en de speeltuin bij de school. Namen van particuliere huizen staan er bewust niet in. Hoe het bord of molentje er precies uitziet is getekend, de plek is echt.
- **Biertje** (`game/scripts/toss.gd`): een tik in de lucht gooit het flesje weg. Over een brug, met een truc of tegen een politieboot levert het extra op. Val je, dan is alles kwijt.
- Tests: `flesje.gd`; beelden met `dorp_look.gd`.

### Ronde 10: natuurkaart (staat online, wacht op jouw test)

- **Twaalf dieren om te spotten** (`game/scripts/nature.gd`): eend, meerkoet, zwaan, reiger, ooievaar, ijsvogel, otter, ringslang, roerdomp, ree, zeearend en grote vuurvlinder, elk op een plek die bij het dier past en elke keer ergens anders.
- **Rustig varen loont:** boven ongeveer 47 km/u vluchten de schuwe dieren (ijsvogel, otter, roerdomp, ree). Ringslang en vuurvlinder zijn er niet in de winter.
- **De kaart** staat bij Prijzen: plaatje en een waar weetje per dier, een schaduw met een tip zolang je hem niet hebt. Twee medailles en een dagklus erbij.
- Tests: `natuur.gd` in beide dorpen; beelden met `natuur_look.gd`; plaatjes maken met `portret.gd`.

### Ronde 11: de Beulakerwijde (staat online, wacht op jouw test)

- **Derde vaargebied uit open kaartdata** (`PLACE=beulaker`): het echte meer, de vaargeul langs de weg, de dam met het gat, de strekdam, het vakantiepark en de huizen van Blauwe Hand. Rondje van 4,5 km.
- **Op het meer:** de verdronken kerktoren met klok, zeilboten, het vlot met de puntgolf, De Natte Hap en aan de horizon de overkant (`shore.gd`) waar de oever echt ligt.
- **Twintig keer flessenpost** om te zoeken, met twee medailles. Tijdrace "Beulaker" erbij.
- De server met 3D-huizen gaf geen antwoord; `fetch_houses.py vlakken` bouwt de huizen op uit dakvlakken van dezelfde bron.
- **Achtervolging "Het meer"**, op open water en in de vaargeul.
- Tests: `wijde.gd`, `meer.gd` en `vast.gd`; beelden met `place_look.gd -- beulaker` en `oever_look.gd`.

### Ronde 12: tricks, combo's en een eerlijker achtervolging (staat online, wacht op jouw test)

- **Doorvaren:** van Belt-Schutsloot over de Beulakerwijde naar Giethoorn en terug, zonder menu. Code: `passage.gd`, test: `doorvaar.gd`.
- **Tricks (`stunt.gd`, voor boot en plank):** acht richtingen (schuin is vatenrol en kurkentrekker), nog eens dezelfde kant is dubbel of driedubbel, een andere kant erachteraan is een combo. Steeds dezelfde trick levert steeds minder op.
- **Achter de boot:** de hekgolf zelf geeft een vlakke sprong; zelf springen op de top geeft de hoogte.
- **Schansen:** alleen waar je er ruim langs kunt. Van de verkeerde kant glijd je erlangs in plaats van te botsen. Kromme wilgen (`bomen.py`) langs smalle sloten werken van twee kanten. 113 aangemeerde bootjes die een sloot afsloten zijn weg (`unplug.py`).
- **Achtervolging:** zichtkegels op het kaartje (rood ziet je, blauw zoekt), "ze zien je" en "uit beeld" in beeld. Op open water zijn ze sneller dan alles behalve de consoleboot; in smalle sloten en korte bochten win jij. Ze schuiven door en missen bochten. In het dorp gaat iedereen iets rustiger.
- **Stilliggen:** beide duimen vasthouden. Stil tegen de kant vaart de politie je vaker voorbij.
- **Opbouw:** de roeiboot begint trager en krijgt in het verhaal een betere motor. Punter vanaf 4 sterren, consoleboot 14, moerasboot 30; wie al speelde houdt alles. De eerste twaalf klussen leren elk een ding.

### Ronde 13: themanummer, campings en de dagrace (staat online, wacht op jouw test)

- **Radio:** Hillbilly FM met het themanummer is er meteen, zonder punten. Neonriet FM komt bij 6000 punten. Vijf nieuwe reclames, gemaakt met Suno.
- **Campings:** ongeveer 500 chalets rond Belt-Schutsloot en 300 bij Blauwe Hand, op de plek en met de dakkleur van de luchtfoto (`mapdata/chalets.py`). Naamborden aan de waterkant.
- **Sleutelplekken:** het plankje ligt op een grasveldje, de trekkerband in een schuurtje, wakeboard en kneeboard in een watersportwinkel.
- **Dagrace:** elke dag een andere baan over echt water, 1080 tot 1680 meter, voor iedereen dezelfde, met streeftijden en een telling van dagen op rij (`daily.gd`). De lijn staat op het kaartje. Records gelden een dag.

### Ronde 14: icoon, laadscherm en overtredingen in vrij varen (staat online, wacht op jouw test)

- **Icoon en laadscherm** uit het spel zelf: `game/tests/title_art.gd` maakt de figuren, `art/title.py` zet ze in een zonsondergang (`docs/start/`), `game/shell.html` is de laadpagina. Die verdwijnt pas als het spel echt beeld heeft.
- **Eerste start:** de laadpagina houdt de reserveversies van de tekenprogramma's klein (zie `shell.html`). In een lege browser op de pc ging het opbouwen van 54 naar 14 seconden.
- **Sneller laden:** het spelbestand ging van 20,7 naar ongeveer 11 MB (geluid en plaatjes ingepakt, modellen zonder dubbele gegevens, `mapdata/slim.py` voor de dorpen). Grote bestanden blijven op de telefoon staan onder een vingerafdruk (`art/stamp.py`, na elke export): alleen wat veranderd is wordt opnieuw opgehaald.
- **Overtredingen in vrij varen:** Wouter kijkt met een zichtkegel om zich heen en vaart op breed water heen en weer. Stunts, over boten of bruggen springen, rakelings langs iemand, aanvaringen en fuiken tellen als hij het ziet. Eerst een waarschuwing, dan een achtervolging met sterren. Te hard langs zijn post is meteen raak. Afschudden levert punten op, gepakt kost 250 per ster; daarna vaar je gewoon verder. Test: `vrij.gd`, `life.gd`.

### Verhaal: wat klopt en wat mist

- Klopt: toerist wordt local (deel 1 tot en met 3) is een rond verhaal met Rinus als tegenstander. De delen erna zijn losse afleveringen met een terugkerende grap (het bordje, formulier 12b, zonnebrand, Berta).
- Rechtgezet: Wouter herkent je na de pet, en je hoort hoe de hoorn in Giethoorn kwam.
- Mist: waarom de neef kwam, een echt slot (wie luidt de klok van Beulake?), en opdrachten op de echte Beulakerwijde. Ankeren, het flesje, de spuiterij en de overtredingen worden nergens uitgelegd.
- Voorstel ronde 15: korte scènes in het spel zelf (6 tot 12 seconden, over te slaan) bij de opening, het begin van elk deel en het slot; speelbare lesjes van 10 seconden in plaats van video's; deel 11 op de Beulakerwijde als slot.

### Hierna, in deze volgorde

1. **Beulakerwijde uitbreiden:** varen achter de boot op het grote meer (het parcours ligt al in de kaart).
2. **Klassement voor de dagrace:** later, heeft een plek nodig om tijden te bewaren.

## Hoe de boten verschillen

| Boot | Sturen | Drift | Achter de boot |
|---|---|---|---|
| Roeiboot | Reageert meteen, draait het scherpst | Veel: hij scheert dwars over het water | Gemiddelde hekgolf |
| Punter | Rustig en precies | Bijna niet | Lage hekgolf |
| Consoleboot | Reageert later, hoogste snelheid | Schuift lang door | Hoogste hekgolf |

Dwars gaan kost snelheid. Een drift moet dus een krappe bocht opleveren.

## Werkwijze per ronde

1. Bouwen in kleine stappen.
2. De automatische proefvaart en de menutest draaien (alles in `game/tests`, zoals `sim.gd`, `race.gd`, `story.gd`, `levels.gd` en `menu.gd`).
3. Foto's op vaste plekken maken en de zwaarte van het beeld meten (`game/tests/look.gd`).
4. Bijstellen tot de eisen van die ronde gehaald zijn.
5. Online zetten en jouw reactie verwerken in dit plan.

## Wat ik aan jou voorleg

- Smaak: hoe het voelt op de telefoon
- Keuzes die het verhaal of de sfeer veranderen
- Alles wat geld kost of een account nodig heeft

## Ronde 15: scènes, lesjes en het slot
- **Scènes** (`scene.gd`): elk deel van het verhaal opent met een kort filmpje in het spel zelf (7 tot 20 seconden, tik voor het volgende beeld, of Overslaan). De opening legt uit waarom de neef komt: een kaart met "Kom varen. Neem een koffer mee. O." Na de laatste opdracht volgt het slot.
- **Lesjes** (`lesson.gd`): sturen en springen, stilliggen, een truc, flesje gooien, de ogen van Wouter, Siems spuiterij. Ze komen vanzelf voor de opdracht die ze nodig heeft, en de eerste keer bij vrij varen. Fout gaan kan niet: je krijgt nog een beurt. Terug te vinden achter de knop Les op de verhaalpagina.
- **Deel 11, Het eten staat klaar** (vijf opdrachten op de Beulakerwijde): oma luidt sinds 1974 de klok van de toren omdat het eten klaar is. Opgelost: wie luidt de klok, wie blies terug op de hoorn, waarom Berta "dank je" zei, waarom opa's klok stilstaat en waarom de neef een koffer moest meenemen.
- Tests: `scene.gd` (per plaats), `lesson.gd`; beelden: `scene_look.gd`, `lesson.gd -- look`, `oma_look.gd`.

## Ronde 16: getekende personages
- **Figuren** (`game/ui/figuren/<wie>_<0..2>.webp`): alle veertien personages in één 2D-stijl, met drie gezichten: rustig, lachend, boos of geschrokken. De neef heeft er twee: net aangespoeld (`jij`) en vanaf deel 4 met pet, baard en tuinbroek (`jij2`). De bladen zijn gemaakt met ChatGPT op een effen achtergrond; `figures/cut.py` knipt ze uit en maakt ook de kleine koppen.
- **Gesprekken** (`menus.gd`, `talk`): twee grote figuren tegenover elkaar. Wie praat staat vooraan en licht op, de ander luistert; een nieuw gezicht geeft een veertje. Een zin in `story.gd` is `[wie, tekst, gezicht, plaatje van de luisteraar]`, de laatste twee zijn niet verplicht.
- In de filmpjes staat de kop van de spreker bij de tekst, in de lijst met opdrachten de nieuwe koppen.
- Tests: `menu.gd` (elke zin heeft een tekening en past); beelden: `talk_look.gd`.
- Bekend: `pursuit.gd`, "er komen sterren bij", hangt van geluk af en mist ongeveer een op de vier keer.

## Waar het spel vandaan komt

Zomers op het water bij Belt-Schutsloot. Met vrienden in een simpel bootje, iemand op een kneeboard erachter, vol gas door een smalle sloot tussen de bomen, bruin veenwater dat achter de boot opspat. Een platte schuit met krukken en kratjes vol mensen op het meer, bootjes aan elkaar geknoopt, zwarte huizen met hortensia's langs de gracht. Bij elke keuze telt of het dat gevoel sterker maakt.

## Ronde 17: jouw wensen van de belronde (vier delen, elk apart online)

### Deel 1: besturing, landen en vallen
- **Een veeg is een draai** (`controls.gd`). Voor de volgende draai laat je los of houd je je duim even stil.
- **Landen** (`landing.gd`): een ring om de boot met een groene zone. Het bolletje laat zien hoe rond je bent als je het water raakt. Daarna staat er hoe het ging: strak, goed, net aan, of hoeveel procent je rond was.
- **Vallen** (`doll.gd`): een slappe pop die over het water stuitert en weer aan boord klimt. Hoofd stoten: hij slaat achterover de boot uit, de boot vaart door en de camera blijft bij hem.
- **Kratje bier** (`crate.gd`) schuift in bochten door de boot, met geluid.
- **Tempo:** knop Rustig of Vol gas naast de snelheid. Tussen de huizen gaat hij in vrij varen vanzelf op rustig.
- **Haperen:** het beeld rekent nu tussen twee rekenstappen in, zodat de boot vloeiend beweegt bij hoge snelheid.
- **iPhone:** het beeld begint bovenaan het scherm en vult de onderkant; knoppen blijven uit de buurt van de notch.
- Tests: `touch.gd`; beelden: `tuimel.gd` (ook `-- staand`).
- Afspraak: elke ronde eindigt met een meting van de prestaties.

### Deel 2: kijken, kaart, storm en hekgolf
- **Camera:** knop met het oog wisselt tussen gewoon, van ver, van boven en aan het roer. Ook bij Opties.
- **Kaart:** tik op het kleine kaartje en alles staat stil. In vrij varen zet je met een tik een pin; `course.gd` zoekt de weg over het water (ook onder of over lage bruggen en stammen) en de pijl volgt die.
- **Storm:** op water breder dan ongeveer 30 meter lopen rollers tot een meter hoog. Ze duwen je boot opzij, je kunt er van de top af springen (`Map.big`, dezelfde som in de shader).
- **Hekgolf** (`wash.gd`): hoger naarmate je harder gaat en schuiner ligt. Een kano slaat om, een supper valt van zijn plank (`capsize.gd`). Wie Wouter op de hielen wil, doet het in zijn zicht.
- Beelden: `deel2_look.gd`.

### Deel 3: de schuur als bouwplaats, jij als poppetje en veel meer boten
- **Schuur** (`menus.gd`, `swipe.gd`, `colours.gd`): vier tabbladen, Boot, Bouwen, Ik en Plank, en steeds één ding tegelijk in beeld. Je veegt naar het volgende. Draaien doe je met je vinger, de ringen op de boot zijn de plekken waar iets op past.
- **Bouwen** (`craft.gd`): motor, voorop, achterop, dak, aan boord en kleur. De onderdelen doen ook echt iets met snelheid, sturen, drift, riet of hoogte. Wat nog op slot zit mag je passen, niet meenemen.
- **Twaalf boten**: roeiboot, fluisterboot, punter, zwaan, vissersschuit, consoleboot, sloep, rubberboot, tonnenvlot, waterscooter, moerasboot en speedboot. Je verdient ze met sterren.
- **Hoogte:** elke boot heeft er een. Een roeiboot past onder lage bruggetjes, liggend op je rug, een consoleboot niet. De laagste brug op elke ronde blijft hoger dan alles wat je kunt bouwen.
- **Ik** (`dress.gd`): haar, gezicht, hoed, zwemvest en kleren, elk met eigen kleuren.
- **Vrij varen** begint altijd in Belt-Schutsloot. Avond, mist, nacht, storm, winter en kerstnacht speel je vrij.
- **Het grote vlot** (`feest.gd`) ligt rechtsboven op de Wijde: bar, glijbaan, dansers, zwemmers en zeven aangelegde boten. Rustig aanleggen levert punten op.
- **Giethoorn** (`people.gd`, `mapdata/tourists.py`): ruim twee keer zoveel mensen, met groepen achter een gids met paraplu, en geroep in allerlei talen.
- Tests: `schuur.gd`, `laag.gd`, `menu.gd`; beelden: `deel3_look.gd`.

### Deel 4: de kaart van Belt-Schutsloot klopt, en je poppetje doet alle trucs voor

- **Slootjes** (`mapdata/slootjes.py`): het spel bewaart water in vakken van 2 m, en een smalle sloot viel daarin uit elkaar. Nu komt de hartlijn uit de BGT (halve meter) en is elke sloot die in het echt minstens een meter breed is, in het spel breed genoeg voor je boot. Belt-Schutsloot ging van 573 losse stukken water naar 66, Giethoorn van 1483 naar 186, de Beulakerwijde van 152 naar 24.
- **Riet en afslagen** (`mapdata/riet.py`): geen los riet meer midden in de gracht, alleen nog een kraag langs de kant. Bij een afslag wijkt het riet, met een pol aan beide kanten. Alleen op de Beulakerwijde liggen nog rieteilanden.
- **Huizen** (`mapdata/nieuwbouw.py`): alle 468 panden nagelopen tegen BAG, 3DBAG en de luchtfoto. 443 hadden hun echte vorm al, 7 panden zijn met de hand nagemaakt (daarvan ontbrak er een), en 18 kleine schuurtjes staan niet in 3DBAG en houden een eenvoudige vorm. Controleren: `kaart_look.gd -- boven x,z,half` naast de luchtfoto.
- **Volgorde als de kaart opnieuw moet:** `build.py`, `village.py`, `slim.py`, `riet.py`, `unplug.py`, `build_nav.py`.
- **Trucs** (`showoff.gd`): je eigen poppetje doet alles voor, met de boot en op de vier planken: enkel, dubbel, driedubbel, acht combo's en de basis. Een klein telefoontje laat zien wat je duim doet. Test: `trucs_look.gd`.

### Deel 5: nieuw icoon en laadscherm

- Icoon, boot en lucht zijn getekend met ChatGPT, in de stijl van de personages. `art/title.py` snijdt ze op maat en tekent het riet en de naam; de bronnen staan in `blender/figuren/start` (niet in git).
- **Laadscherm** (`game/shell.html`): de boot springt over de golven, landt met een plons, en het riet schiet voorbij. Er bewegen alleen verschuivingen, want die lopen door terwijl de telefoon het spel opbouwt.
- Een iPhone houdt het oude icoon vast. Voor het nieuwe moet je het spel een keer opnieuw op je beginscherm zetten.

## Ronde 18: kritische blik

Gespeeld als nieuwe speler, in de webversie. Wat er mis was en wat er is gedaan:

1. **Grauw naast de tekeningen.** Het water is nu flessengroen in de sloten en blauwgroen op de Wijde; bij avondzon oranje in de verte en blauwgroen dichtbij (`WATER` in `world.gd`, `dusk`). Het menu ligt in de avondzon, net als het laadscherm. De plaatjes op de menukaarten zijn opnieuw gemaakt.
2. **Donkergrijze lijstpagina's.** Verhaal, prijzen, radio, lessen en natuurkaart hebben de getekende zonsondergang als achtergrond. De 3D-wereld staat daar uit (`_open` in `menus.gd`), dat scheelt stroom.
3. **Je wist niet wat je kon doen.** Er zijn altijd drie klusjes tegelijk (`CHORES` in `prizes.gd`, `chores.gd`): op het beginscherm, bij het wegvaren, bij pauze en even als er een verder komt. Klaar is 1000 punten en een nieuwe. Medaille: Klusjesman.
4. **Te veel tekst in beeld.** De naam van een radionummer staat er zes tellen; alleen gesproken tekst blijft staan. De pijl hangt lager, zodat hij niet door meldingen loopt.
- Beelden: `ronde18_look.gd`. Rekenwerk per script: `cpu.gd`. Tekenopdrachten per model: `pieces.gd`.

### Optimalisatie na ronde 18

- **Rekenwerk per beeld** van gemiddeld 2,8 naar 1,9 ms op de pc: wat ver weg is (wandelaars, vogels, boten, hengelaars, politie) beweegt om de paar beelden in plaats van elk beeld, en planten, prijzen en teksten worden alleen nagelopen als er iets kan veranderen.
- **Tekenopdrachten** bij het dorp van 537 naar 412, op de Wijde van 349 naar 200. `World.melt` maakt van losse blokjes (schansen, scheve wilgen, palen, borden) een geheel met de kleur in de hoeken; `Craft.slim` doet dat met de effen kleuren van een boot. De verflaag en de vlag blijven los.
- Meten: `cpu.gd -- belt kort`, `cost.gd -- 130 400`. Kijken of het gelijk blijft: `slim_look.gd`, `melt_look.gd`.

## Ronde 19: een vriend achter je boot

De kern van het idee, en hij zat er nog niet in: je hing altijd zelf aan het touw, nooit een vriend.

- **`mate.gd`:** bij vrij varen ligt er onderweg iemand met een plank in het water te zwaaien (oranje stip op het kaartje). Vaar je er rustig langs, dan pakt die het touw. Vijf vrienden met verzonnen bijnamen, elk met een eigen plank of band.
- **Zwiepen:** het touw is een echte lijn. In een bocht slingert je vriend naar buiten; schiet hij hard genoeg over je hekgolf, dan springt hij en doet een truc. Ook van schansen en over boomstammen.
- **Vallen is jouw schuld:** stuur recht zolang hij in de lucht hangt. Trek je aan het touw, dan mislukt de draai. Ook de kant, een steiger of een andere boot is raak. Even over het gras mag.
- **Ophalen:** wie eraf ligt, haal je weer op. Elke 250 meter zonder val levert steeds meer op. Komt de politie, dan laat hij los.
- Camera verder naar achteren en mee onder bruggen door. Twee klusjes en twee medailles erbij (Sleepdienst, Zwieper).
- Test: `maat.gd` (ook `-- beeld`); beelden: `maat_look.gd` (ook `-- staand`).

## Ronde 20: de boot vol

- **`guests.gd`:** bij vrij varen staan er vrienden op de kant te zwaaien. Leg er stil naast en ze springen aan boord, op de bankjes van je eigen boot (alle twaalf hebben eigen zitplekken, een tot vier).
- Ze willen naar het grote vlot, De Natte Hap of een feestje verderop. De pin en de pijl gaan vanzelf die kant op.
- **Sfeer:** ze hangen mee in de bocht, gooien bij een sprong hun armen omhoog en roepen. Hoe meer er te lachen viel, hoe meer het afzetten oplevert; een klap kost sfeer. Een achtervolging vinden ze prachtig.
- Samen met ronde 19: een boot vol en iemand op de plank erachter kan tegelijk.
- Klusje en medaille Veerdienst. Test: `gasten.gd` (ook `-- beeld`); beelden: `drukte_look.gd` (ook `-- staand`).

## Ronde 21: je hoort ze, en ze willen wat

- **Stemmen:** elk Nederlands ballonnetje heeft een stem (`sound/make_voices.py`, vrije CC0-stemmen, omhoog geduwd tot een roep, met wat echo van de overkant). De zinnen komen uit de scripts zelf; `make_voices.py kies` laat elke nieuwe zin door vier stemmen inspreken en kiest wie een spraakherkenner het best verstaat. Verder weg klinkt zachter, nooit meer dan twee tegelijk.
- **Wensen:** passagiers vragen onderweg iets: springen, driften, vol gas, stoppen voor een foto, door het riet, een rondje. Doen geeft sfeer en 250 punten; niet doen kost niets.
- **Minder druk:** wie begint krijgt 40 seconden om rond te kijken voor de politie zich ermee bemoeit, na een achtervolging een minuut rust. Vaar je vrienden voorbij, dan vragen ze steeds minder vaak.
- Prestaties: passagiers bewegen om en om, een volle boot kost een vijfde minder. Meten: `cpu.gd -- belt kort vol`, `cost.gd -- 400 vol`.
- Tests: `stemmen.gd`, `gasten.gd`; beelden: `eerste_look.gd` (de eerste drie minuten, elke tien seconden een plaatje).

## Ronde 22: het fotoalbum

- **`album.gd`:** vragen vrienden "Stop even, een foto!", dan draait iedereen zich om, gaan de armen omhoog en maakt een tweede camera een echte foto vanaf de boeg. Vliegt je vriend achter de boot door de lucht, dan komt er een foto vanaf de achterbank. Hij schuift als afdruk in beeld.
- **Album in het hoofdmenu:** de laatste 24, met een onderschrift, datum en plaats. Delen gaat via het gewone deelvenster van de telefoon, weggooien vraagt eerst of je het zeker weet. Foto's uit de fotostand komen er ook in. Alles blijft op de telefoon.
- Prestaties: de camera staat klaar vanaf de start en de afdruk is het beeld van die camera zelf (5 ms). Teruglezen en bewaren (13 ms) gebeurt pas als je langzaam vaart, pauzeert of het spel weglegt.
- Test: `album.gd` (met venster, ook `-- staand`).

## Ronde 23: het verhaal met een frisse blik

- **Rust in de opdracht:** in de eerste opdracht (18 seconden) kreeg je tien berichten over dieren, medailles en zenders, en "vaar rustiger" terwijl de klok liep. In het verhaal wachten die nu tot de uitslag ("Onderweg: ..."). Dieren tellen daar ook niet meer mee voor een puntendoel.
- **De pin** blijft onder de tekst als er iets te lezen valt.
- **Deel 12, Kom varen:** het verhaal eindigde zonder vrienden, terwijl het spel daarover gaat. Je hebt nu zelf drie kaarten verstuurd. Vier opdrachten: ophalen bij de kant (sfeer telt), iemand 700 meter achter de boot, vijf wensen, en op de laatste avond iedereen in een keer naar het grote vlot. Met een openingsfilm en een nieuw slot op het vlot.
- `story.gd`: soorten `friends`, `tow` en `wish`, die `guests.gd` en `mate.gd` gebruiken. De route op het kaartje werkt nu ook in het verhaal.
- Tests: `verhaal.gd`, `story.gd` (52 opdrachten), `scene.gd`; beelden: `verhaal_look.gd -- 48,49 [staand]`.

## Ronde 24: bommetjes van het vlot

- **`bommetje.gd`:** lig je stil bij het grote vlot, dan komt er een knop "Bommetje doen!". Tik om te rennen, tik aan het eind van de duikplank om te springen, houd vast om op te rollen. Opgerold draai je snel, gestrekt langzaam. Raak je opgerold en rechtop het water, dan is het een bom; anders een platte, een potlood of een snoekduik.
- De hoogte van de plons telt: afzet, landing en een hele salto. Drie sprongen, een jury van Geert, Truus en oma (oma is niet objectief), en een record. Halverwege komt er een foto in het album.
- Medaille "Zwembad leeg" voor zes meter.
- Test: `bommetje.gd` (ook `-- beeld`, `-- beeld staand`).
- Vijf te korte opdrachten zijn langer (Kerstpakketten, Lichtjes op het water, Zand erover, Het terras waait weg, Glamping), met nieuwe tijden voor de sterren.
- Bij het vlot telt aanleggen al onder de 8 m/s: insturen terwijl je afremt is genoeg.

## Ronde 25: een dag op het water

- **`dag.gd`:** bij Vrij varen kun je nu kiezen voor "Een hele dag": vrienden ophalen, iemand 500 meter trekken, patat bij De Natte Hap, een bommetje van het vlot en met de avondzon naar huis. Geen klok, geen politie, niets te verliezen.
- Het licht schuift mee van ochtendnevel naar avondzon (`world.between`, in kleine stappen zodat de telefoon er niets van merkt).
- Aan het eind liggen de foto's van die dag op tafel, met een cijfer en een zin van oma. Delen kan met een tik.
- De routezoeker weet nu dat het vlot en de snackboot in het water liggen (`nav.gd`, SOLID).
- Bij het vlot en de snackboot hoef je niet meer helemaal stil te liggen.
- Test: `dag.gd` (ook `-- beeld`, `-- beeld staand`, `-- log`).
- **Prestatie:** de hemel gebruikte de klok van de engine voor fonkelende sterren. Daardoor werden de spiegelingen van de lucht elk beeld opnieuw berekend, ook overdag. Nu een eigen klok die alleen 's nachts loopt: ongeveer 30% minder werk voor de grafische chip (0,71 naar 0,50 ms op de testcomputer). Nieuwe meting: `tests/gpu.gd`.

## Ronde 26: samen achter de boot

- **`naast.gd`:** in de trickrun hangt er een vriend naast je aan een tweede touw, op hetzelfde soort plank. Hij doet een truc voor; op een kaartje zie je hoe die heet en welke kant je op moet vegen. Doe je hem na, dan juicht hij en krijg je punten, en meer als het er een paar op rij zijn. Eerst de vier gewone trucs, daarna alles.
- Medaille "Aap" voor 25 nagedane trucs. Op het uitslagscherm staat hoeveel je er nadeed.
- Op het kneeboard zie je nu ook van achteren dat er geknield wordt.
- Test: `naast.gd` (ook `-- beeld`, `-- beeld staand`).
- **Haperingen (gemeten met `tests/hapering.gd`, die elke trage stap bij naam noemt):**
  - Je voortgang werd elke 5 seconden onder het varen weggeschreven, en bij het afschudden nog twee keer. Nu staat alles in het geheugen (`boek.gd`) en gaat het naar schijf als je stilligt of stopt, en anders hooguit eens per halve minuut. Test: `boek.gd`.
  - Politieboten, plankjes en kleren van vrienden werden pas gemaakt als ze nodig waren, op volle snelheid. `klaar.gd` zet ze nu vooraf klaar, een voor een, in het menu of als je stilligt.
- **"Wisselen!" in de hele dag (`dag.gd`):** heb je je vriend 500 meter getrokken, dan ruil je van plek. Jij hangt 45 seconden op het kneeboard achter je eigen boot, je vrienden zitten erin te juichen, en wie je net trok hangt naast je. Er wordt een foto van je gemaakt terwijl je los bent van het water. Daarna sta je weer aan het roer, waar de boot dan is.
- Bij het grote vlot, de afgemeerde bootjes en De Natte Hap draait je boeg nu ook vanzelf weg, net als bij een steiger: je raakt er niet meer klem. Riet en gras worden in halve blokken bijgebouwd.

## Ronde 27: geen dag hetzelfde

- "Een hele dag" heeft nu drie soorten dagen, om de beurt. Het weerbericht op de pagina verklapt welke het wordt.
  - **Zon:** bommetjes van het grote vlot, en een kneeboard.
  - **Een bui:** na de patat trekt de lucht dicht. Schuil met zijn allen onder de brug bij Belt-Schutsloot tot het opklaart. Je hangt achter de boot in de band.
  - **Mist:** een mistige ochtend, en 's middags samen rustig langs een ooievaar of een ree. Je krijgt een wakeboard.
- De visser komt op zo'n dag niet meer achter je aan.
- Prestaties: de stemmen die je naroepen worden in het menu alvast ingelezen (scheelt pieken tot 30 ms), en de regen wordt aan het begin van de dag een keer proefgetekend.
- Tests: `dag.gd`, `dag_bui.gd`, `dag_dier.gd`.

## Ronde 28: dezelfde vrienden, en een vuurtje toe

- Op een hele dag houd je van begin tot eind dezelfde vrienden: drie in de boot en een in het water, elke dag een andere groep uit de vaste vijf. Ze hebben hun eigen kleren, en je ziet wie wat vraagt.
- De dag eindigt niet meer met een cijfer, maar met een kampvuur aan de waterkant. Je zit er met zijn vijven omheen, de boot ligt ernaast. Wat ze zeggen gaat over jouw dag: het bommetje, de bui, de botsingen. Een tik gaat naar de volgende zin. Daarna komen de foto's op tafel, met die van het vuur erbij.
- Het spel zoekt zelf een droge, open plek in de buurt (`vuur.gd`, test `vuur.gd`).
- Nieuw geluid: knetterend hout, uit `sound/make_sounds.py`.

## Ronde 29: scherper kijken

- De fotograaf staat nergens meer achter een muur, in de snackbar of in het riet. De patatfoto werd soms van achter de toonbank genomen.
- Voor de foto van een dier gaat het riet vlak voor de lens opzij.
- Ligt je doel achter je, dan staat de wijzer naast je boot in plaats van eroverheen, en nooit over een verse foto.
- De doelregel bovenin wijkt zolang de grote kaart hetzelfde zegt.
- De duimen-uitleg komt alleen de eerste vier keer.
- Test: `kiekje.gd`.

## Ronde 30: twee boten

- Een vierde soort dag: een van de vijf vrienden heeft zelf een boot. Hij ligt bij De Natte Hap te wachten, en dan is het wie het eerst bij het grote vlot is. Hij vaart over dezelfde lijn als de wegwijzer, blijft lang in beeld en is op het eind te pakken. Wie treuzelt, verliest, en de dag gaat gewoon door.
- Hij zit 's avonds ook bij het vuur, met een smoes.
- Medaille "De hele zomer": alle vier de soorten dagen beleefd.
- `twee.gd`; `rival.gd` kan nu ook een eigen weg varen. Tests: `dag_twee.gd`, `dag_traag.gd`.
- Wegwijzer: liep langs de wal en wees in bochten over het land. Nu gaat de weg liefst door het midden van het water (`course.gd`, stapels op kosten), wijst de pijl alleen naar een plek waar je recht heen kunt varen, en kun je weg zodra de weg vanaf je boot bekend is. Blind de pijl volgen, 120 ritten naar willekeurige plekken: 118 aangekomen, dat waren er 49. Test: `wegwijzer.gd`.

## Ronde 31: altijd een weg

- Pin op water dat nergens op aansluit: de pin schuift naar de dichtstbijzijnde plek waar je wel komt ("Tot hier: ... m varen"), in plaats van een pijl dwars over het land. In Giethoorn geldt dat voor de helft van de slootjes.
- De wegwijzer springt niet meer over steigers; en de pijl op het rondje snijdt geen bochten over het land meer af.
- Blind de pijl volgen op alle drie de kaarten, 240 ritten: 237 aangekomen.
- "Dag 4: twee boten" boven de foto's, en op de startpagina je beste cijfer per soort dag.

## Ronde 32: een groentje aan het roer

- Een testvaarder die alleen naar de pijl kijkt, vaart de opdrachten van het verhaal (`groentje.gd`). Wat hij vond en wat nu anders is:
  - "De fuik van Siem" en "Foldertje erbij" hadden geen pijl. Nu wijst hij naar de volgende fuikpaal, en naar de plek vlak naast de volgende boot.
  - Ligt het doel achter je of om de hoek, dan wijst de pijl langs het water in plaats van over het land.
  - Tegen een wachtende politieboot bleef je plakken tot je "vastgelopen" was. Nu glijdt je boeg erlangs.

## Ronde 33: optimalisatie

- Riet en gras voor je uit werden in twee vaste happen per blok geplant. Nu met een tijdsbudget per beeld (`plants.gd`: SHORT, LONG), en meer haast naarmate het dichterbij is. Ergste piek van 6,1 naar 2,3 ms. Nagebootst op een vier keer zo trage telefoon staat alles nog op tijd.
- Bekeken en zo gelaten: nummer van de radio klaarzetten (4 tot 10 ms, eens per drie minuten), boten met mensen maken (0,6 ms per boot).
- Meetscript: `deeltjes.gd`, per onderdeel gemiddeld en ergste, en of het riet op tijd staat.
- Sneeuwpoppen: de pijl wijst naar het water voor de pop in plaats van naar de wal.

## Ronde 34: drie standen

- De gasknop heeft drie standen: Vol gas, Rustig en Stapvoets (14 km/u, voor elke boot gelijk). "Rustig" was nog 33 tot 55 km/u, terwijl vrienden pas onder de 18 instappen; je moest dus altijd remmen. Op stapvoets stappen ze in en uit terwijl je langskruipt, en draai je minder scherp.
- In een dorp ga je nog steeds vanzelf naar Rustig, maar wie zelf stapvoets kiest, houdt dat. Test: `standen.gd`.

## Ronde 35: gemak

Met de blik van iemand die het spel voor het eerst op een telefoon opent.

- **Werkt zonder internet.** Na een keer spelen start het spel ook zonder verbinding: op het water is er vaak geen bereik. De andere dorpen worden op de achtergrond alvast opgehaald, radiozenders blijven bewaard zodra je ze hebt gehoord. Zie `game/sw.js`. Met internet krijg je bij het starten altijd de nieuwste versie.
- **Verder waar je was.** Een telefoon gooit het spel weg als je even iets anders doet. Op het beginscherm staat nu een knop die je terugzet op dezelfde plek, met je vrienden en je punten, ook midden in een dag op het water. Zie `verder.gd`.
- **Staand scherm opgeruimd.** Klusjes, radiotekst en uitleg schuiven niet meer over elkaar; titels zijn leesbaar tegen een lichte lucht.

## Ronde 36: Zwartsluis, met een sluis die werkt

- **Vierde vaargebied.** Zwartsluis, ook uit de open kaarten gebouwd: het Zwarte Water, het Meppelerdiep, de Kolksluis en de oude haven. Een rondje van 4,2 km, een racebaan ("Zwarte Water"), De Natte Hap en twintig reddingsboeien om te zoeken. Vanuit Belt-Schutsloot vaar je er aan de zuidkant zo naartoe.
- **De Arembergersluis.** Het water ervoor ligt 65 centimeter lager. Je vaart erin, de deuren gaan achter je dicht, de sluiswachter int tol met een klomp aan een hengel, het water tilt je op en de andere deuren gaan open. Je boot remt vanzelf; een vriend achter de boot mag mee. Zie `sluis.gd` en `level` in `map.gd`.
- Zit de politie achter je aan, dan ben je ze kwijt zodra de deuren dicht zijn. Over een dichte sluisdeur springen levert 500 punten op.
- Op de kaart staat bij elke uitgang waar het water heen gaat. Tik erop en de pijl brengt je.
- Tests: `sluis.gd`, `zwartsluis.gd`; `doorvaar.gd` vaart nu heen en terug naar alle vier de plaatsen.

## Ronde 37: een lijntje uit

- Lig je stil of vaar je stapvoets, dan staat er een hengel in beeld. Een tik gooit hem uit, de dobber wiebelt, en zodra hij ondergaat heb je anderhalve seconde om te tikken. Acht soorten vis, van voorn tot meerval, en soms een laars of een politiepet. 's Avonds en 's nachts bijt de paling, in de storm de snoek. Je grootste per soort wordt onthouden. Wegvaren ruimt de hengel op. Zie `vissen.gd`.
- Nieuwe medailles "Geduld" en "Visboer", en een klusje.

## Ronde 38: de klomp van Sjaak
- **Deel 13 van het verhaal**, in Zwartsluis: vier opdrachten (`story.gd`) en een film (`scene.gd`, `12`). Sluiswachter Sjaak is de tweelingbroer van Siem: Siem hoort alles, Sjaak hoort niets. Zijn figuren zijn die van Siem met een blauwe overall. Nieuwe rang bij 158 sterren.
- **Stemmen** voor de sluiswachter (altijd dezelfde stem) en voor vrienden die zien wat je vangt (`vissen.gd`, `WOW`). Nieuwe wens in vrij varen: "Gooi een lijntje uit!".
- Een buurplaats wordt alleen nog aangekondigd als je ernaartoe vaart. De rand om letters is donkerder, voor sneeuw en felle lucht. `tests/story.gd` controleert dat klanten droog staan.

## Ronde 39: nieuws, kiezen waar je begint, en een echte punter
- **Wat is er nieuw?** (`nieuws.gd`, `menus.gd` `news`): een kaartje op het beginscherm voor wie al speelde, tot je het hebt bekeken; daarna via Opties. Bij een volgende lijst gaat `NO` een omhoog.
- **Vrij varen** begint waar je wilt: Belt-Schutsloot, Giethoorn, de Beulakerwijde of Zwartsluis (`begin_at`). Deel 13 van het verhaal is open na deel 1 (`past`).
- **Punter** (`make_models.py`): spanten, planken die de romp volgen, een vlonder, vijf gebonden rietschoven met pluimen en een punterboom met ijzeren vork.

## Ronde 40: oudejaarsnacht, en blokkades met een echt gat
- **Oudejaarsnacht** (`jaar.gd`): een achtste weertype voor vrij varen, open van 26 december tot en met 6 januari of met 40 sterren. Vuurwerk boven het water met een spiegeling (twee tekenopdrachten, alles in de shader), vijf melkbussen langs de route die knallen als je langskomt, met een voetbal als deksel die je kunt koppen. Na 45 seconden is het middernacht. In plaats van je hengel heb je een krat vuurpijlen. Drie medailles.
- **Blokkades** (`pursuit.gd` `way_through`): het gat werd gekozen zonder te kijken naar steigers en aangemeerde bootjes, waardoor je soms nergens langs kon. Nu wordt het gat eerst nagelopen, anders komt de blokkade ergens anders. Test: `blokkade.gd`.
- **Vastzitten** (`boat.gd`): wie binnen zes seconden twee keer frontaal op hetzelfde vaart, draait vanzelf naar open water.

## Ronde 41: viskaart en de sluis als vluchtweg
- **Natuurkaart** (`menus.gd` `nature`, `vissen.gd` `CARD`, `draw`): onder de dieren staan nu ook de vissen, met je langste vangst, een weetje dat klopt en een tip zolang je hem nog niet hebt.
- **De sluis** (`pursuit.gd` LEVELS): een achtervolging in Zwartsluis. De pijl wijst naar de sluis; gaat de deur achter je dicht, dan ben je ze kwijt. Twee keer achter elkaar geeft rust maar geen ster. Test: `sluisjacht.gd`.

## Ronde 42: slalommen achter de boot
- **Boeien** (`slalom.gd`): vijf keer vier oranje boeien tussen de schansen, om en om links en rechts, met een vaantje naar de kant waar je langs moet. Vier op rij is een slalom; elke volgende is meer waard. Aantikken mag. Medaille "Boeienbaas". Test: `slalom.gd`.
- **Kaartje "Nu jij!"** staat boven de meldingen in plaats van eroverheen.
- **Lang spelen** (`tests/duur.gd`): 12,5 minuut varen door alle weertypes en telkens terug naar het menu. Er blijft niets hangen: 1 onderdeel en een halve MB erbij.
- **Lichter om te tekenen**: wandelaars buiten beeld worden niet meer getekend (`people.gd` `_draw`) en boomkruinen verder dan 300 meter hebben 24 in plaats van 72 driehoeken. Dorp: van 553.000 naar 482.000 driehoeken per beeld, meer: van 274.000 naar 197.000. Test: `wandelaars.gd`, met een venster kijkt hij ook wat er op de grafische kaart staat.

## Ronde 43: ijs
- **IJsschotsen** (`ijs.gd`): in de winter liggen er velden ijs van kant tot kant in de sloten. Je boeg breekt ze, ze schuiven opzij, kantelen en drijven weg; ver achter je vriest het weer dicht. Medaille "IJsbreker". Een tekenopdracht, alleen in de winter. Test: `ijs.gd`.

## Ronde 44: een ijskoude dag
- "Een hele dag" heeft een vijfde soort (`dag.gd`, `kou`): sneeuw, ijs breken op weg naar je vrienden, snert bij De Natte Hap, de nieuwjaarsduik van het grote vlot en een kampvuur in de sneeuw. In de winterweken is hij als eerste aan de beurt zodra je een gewone dag hebt gehad. Medaille "Nieuwjaarsduik". Test: `dag_kou.gd`.
- Het weertype Winter staat van 6 december tot en met 6 januari voor iedereen open.

## Ronde 45: rustig beginnen, en niets kwijtraken
- **Kopie van je spel** (Opties, knop Kopie): sterren, medailles en boten als bestandje bewaren of terugzetten (`boek.gd`: `copy`, `look_in`, `put_back`). Safari mag opruimen wat een webpagina bewaart als je er een week niet komt. Het spel vraagt de browser nu ook om dat niet te doen. Foto's zitten niet in de kopie. Test: `kopie.gd`.
- **De eerste halve minuut** van vrij varen kwamen er zeven meldingen in acht seconden. Nu eerst acht tellen alleen de boot, dan dieren (hooguit een per vier seconden), dan vrienden op de kant, dan pas een zwemmer.
- De wijzer naar je doel gaat onder het kaartje met klusjes door in plaats van eroverheen.
- IJs dat nog heel is kost een derde van het rekenwerk.

## Ronde 46: om de beurt
- **Om de beurt** (`beurt.gd`, op de pagina Achter de boot): met zijn tweeën, drieën of vieren op één telefoon. Ieder is een van de vrienden, met zijn eigen kleren, en krijgt een minuut. Dan gaat de telefoon door. Wie de minste punten heeft, haalt de patat. Telt niet voor je eigen record. Medaille "De telefoon rond". Test: `beurt.gd` (ook `-- beeld`).

## Ronde 47: trucs plat op het water
- Achter de boot kun je nu ook vegen terwijl je op het water ligt (`rider.gd`, SKIMS): platte draai links en rechts, een hand los, en een stukje achterstevoren. Ze houden je combo vast tussen twee sprongen, hooguit twee achter elkaar; de combo groeit er niet van. Steeds hetzelfde levert steeds minder op.
- Een veeg op het water moet lang, snel en recht zijn, zodat gewoon sturen er nooit een wordt (`controls.gd`, FLAT).
- Op de pagina Trucs staan ze onder "Op het water". Medaille "Tolletje". Test: `plat.gd`.

## Ronde 48: je mooiste sprong
- Aan het eind van een trickrun komt je beste sprong nog een keer langs, van opzij en in slow motion, en dan pas de punten. Een tik slaat hem over (`herhaal.gd`). Het bijhouden kost 6 microseconden per beeld. Bij Om de beurt blijft hij weg: dan wil de volgende. Test: `herhaal.gd` (ook `-- beeld`).

## Ronde 49: Kalenberg
- **Vijfde vaargebied**, midden in de echte Weerribben, uit dezelfde open kaarten: een dorp van anderhalve kilometer langs één gracht, met een ophaalbrug, en daarachter petgaten en rietsloten. Een rondje van 3,5 km, tijdrace "Kalenberg", achtervolging "De petgaten" (mist, slootjes die doodlopen), De Natte Hap, een molen, twee tjaskers en een uitkijktoren.
- Twintig **kaplaarzen** van de rietsnijder om te vinden, allemaal links (`BOOTS` in `prizes.gd`, model `kaplaars`). Medailles "Natte sokken" en "Goed gelaarsd".
- Je vaart er zelf heen: vanaf de Beulakerwijde naar het noordwesten. In de smalle sloten liggen geen schansen.
- Bouwen: `PLACE=kalenberg`, dan achter elkaar `fetch.py`, `fetch_photo.py`, `fetch_houses.py`, `fetch_houses.py photo`, `fetch_trees.py`, `build.py`, `build_cover.py`, `village.py`, `build_nav.py`, `unplug.py kalenberg`, `build_nav.py`, `trunks.py`, `real.py`, `riet.py`, `build_nav.py`, `bomen.py kalenberg 8`, `build_nav.py`, en met de Python van Blender `slim.py`. Test: `kalenberg.gd`; `doorvaar.gd` vaart er ook heen.

## Ronde 50: Riet van het riet
- **Deel 14 van het verhaal**, "Eén laars", in Kalenberg: vier opdrachten en een film (`scene.gd`, `13`). Rietsnijder Riet zegt één woord per keer, en aan het eind veertien. Wie steelt er elk jaar haar linker laarzen? Open na deel 1 (`past`). Nieuwe rang bij 170 sterren.
- Haar figuren zijn getekend met ChatGPT in de stijl van de anderen en uitgeknipt met `figures/cut.py`. Test: `story.gd` (56 t/m 59), `scene.gd -- kalenberg`.
- **Dagrace ook in Kalenberg** (`daily.gd`): vier plekken om de beurt. Vinden de smalle sloten geen baan die lang genoeg is, dan wordt het een stuk van de grote ronde, vanaf een willekeurig punt en in een willekeurige richting.

## Ronde 51: stil gebied
- **`stil.gd`**: in een sloot bij Kalenberg, waar opdracht 59 eindigt, ligt het nest van de otter: zes linker laarzen op een vlotje, met in elke laars een pup. Tussen twee borden "Stil gebied, maximaal zes". Laat je de motor vier seconden zakken, dan zwijgen motor en radio, ruist het riet, kruipt de camera erheen en komen de pups kijken. Racen: "Ssst!". Geen bord, geen confetti: het blijft stil.
- Model `otternest` in `make_models.py`. Prijs "Stil genoten". Test: `tests/stil.gd`.

## Ronde 52: lichter scherm
- **`pen.gd`** verzamelt de vormen van een icoon en tekent ze als één. Knoppen, iconen, sterren, klusjes en de stippen op de minikaart: van 76 naar 41 tekenopdrachten, met hetzelfde beeld. Nieuwe iconen gewoon met dezelfde `draw_`-woorden toevoegen in `Look._icon`.

## Ronde 53: achter de boot door het dorp
- Het oudste open punt van het plan (ronde 3). Bij Achter de boot kies je nu **Open water** of **Door Kalenberg**: anderhalve minuut over de gracht, tussen de huizen door (`rider.gd`, `canal`). Je glijdt over de oever en het gras ("Door de tuin, 23 m"), springt over bootjes en steigers, en valt over bomen, huizen en lage bruggen. Ophaalbruggen gaan vanzelf open, het gewone verkeer blijft weg (`life.alone`).
- **`tuinen.gd`** legt onderweg waslijnen, trampolines, badjes en terrasjes neer, binnen bereik van het touw. Door de was neem je een laken mee; de trampoline gooit je hoog genoeg voor een dubbele truc. Wandelaars springen opzij (`people.gd`, `slider`).
- Eigen record per plank. Prijs "Tuinman". Test: `dorptocht.gd` (ook `-- beeld`).

## Ronde 54: doelen achter de boot, en glijden over steigers
- **`doelen.gd`**: negen doelen voor het open water en negen voor Kalenberg, van makkelijk naar moeilijk, steeds drie open. Ze staan bij de start in beeld (`chores.gd`, `other`), blijven staan als je ze haalt, en komen terug op de uitslag en het startblad. Prijzen "Op stoom" (6) en "Uitgeleerd" (18). Niet bij Om de beurt.
- **Glijden**: wie hoog genoeg komt, glijdt over een steiger of een aangemeerd bootje in plaats van ertegenaan (`rider.gd`, `_find_deck`). Een paar op een rij telt als een. Vanaf de rand spring je hoog weg.
- Val je, dan houd je de punten van je combo en ben je alleen de vermenigvuldiging kwijt. Eerst was alles weg: een wilde rit met 38 goede sprongen eindigde op 0.

## Ronde 55: achter de boot door Giethoorn
- Derde keus bij Achter de boot. De gracht is smal en er liggen acht bruggen in de weg: eronderdoor, of met een goede sprong eroverheen ("Over de brug", 400). Wie net hoog genoeg komt, tikt de planken aan en is erover.
- Eigen doelen (negen), eigen record. Zelfde tuinspullen. Test: `dorptocht.gd -- giethoorn`.
- De herhaling kiest in een dorp de kant zonder huis of boom ervoor. Je mooiste sprong ooit gaat vanzelf als foto het album in (`last/jump`).

## Ronde 56: les achter de boot
- De kern van het spel had als enige geen oefening. Lesje "Achter de boot" (`lesson.gd`, "plank"): naar buiten over de golf, terug en precies op de golf springen, en dan een veeg. Op de golf gaat de tijd langzamer, zodat je beide duimen kunt vinden. Komt vanzelf bij de eerste trickrun, en staat tussen de andere lesjes.
- Elk ritje achter de boot op een ander uur: dag, avondzon, vroege ochtend (`LIGHT` in `main.gd`).

## Ronde 57: verhaal deel 15, "De bonte was"
- Vier opdrachten achter de boot, met de spullen van ronde 53 t/m 55: vijf waslijnen in Kalenberg, vier terrasjes in Giethoorn, over twee bruggen springen, en een slotshow met de vlag als cape. Nieuw soort opdracht `yard` (`story.gd`), `tuinen.gd` legt dan alleen neer wat de opdracht vraagt (`only`). Film 14, rang "Drager van de vlag".
- Lichter: de nieuwste plaatjes en tien modellen stonden nog op de standaardinstellingen van de motor (geen compressie, tangenten, schaduwkopie). Rechtgezet, ruim 4 MB minder te downloaden. `quality.gd` bewaakt het.

## Ronde 58: alle doelen op een rij

- Op het startblad achter de boot staat een knop "Doelen 3 / 9". Die opent een pagina met alle 27 doelen, per water een kaart, met een vinkje bij wat gehaald is.
- Achter de boot in een dorp kijkt het menu langs het water in plaats van rond de rider: anders staat er riet of een boom in beeld.

## Ronde 59: ook het dorp in de trucs

- De pagina Trucs heeft voor alles achter de boot een blok "In het dorp": je eigen poppetje springt van een trampoline, glijdt over een steiger en gaat over een brug (`showoff.gd`, `YARD`). De decorstukken komen alleen op dat moment op het water.

## Ronde 60: de aap

- `tests/aap.gd`: een aap met een telefoon. Drukt lukraak (het liefst op wat hij nog niet kent), stuurt, springt, veegt, draait het scherm en reist. `-- <zaad> <seconden> <dorp>`; een even zaad heeft het verhaal al uit.
- Gevonden en hersteld: de knoppen Slalom, Samen en Gaan bij Nieuw lieten de boot staan waar de plank hoorde; een hengellijn van nul lang.
- `menu.gd` controleert nu ook Nieuw, Doelen, Kopie, Natuurkaart en Trucs op passen.

## Ronde 61: de banaan

- Derde keus bij Vrij varen (`banaan.gd`, model `banaan`): vier vrienden op een opblaasbanaan achter je eigen boot, 90 seconden op de wijde. In een harde bocht zwiept hij uit en raakt ieders grip op, de achterste het eerst. Hoe meer er tegelijk af vliegen, hoe meer punten (200, 600, 1200, strike 2500). Tegen de kant telt niet.
- Wie in het water ligt haal je op met je gas los: dat maakt van de standen van het gas een spelletje.
- Sterren bij 3000, 8000 en 15000; prijzen Bananenschudder en Strike; een foto in het album; een kaartje bij Nieuw.
- `tests/banaan.gd` (`beeld`): drie soorten schippers, drie boten.
- Ook om de beurt: met twee, drie of vier op één telefoon, ieder een minuut aan het roer terwijl de rest op de banaan zit (`beurt.gd`, `banana`).

## Ronde 62: updates van een paar MB

- Het pakket van het spel (`index.pck`, 17 MB) gaat in ruim vijftig stukken online (`art/knip.py`, `docs/stuk/`), geknipt op de grenzen van bestanden en genoemd naar hun inhoud. De laadpagina plakt ze weer aan elkaar. Na een update haalt een telefoon alleen de stukken op die anders zijn: 2 tot 5 MB in plaats van alles. De stukken van de versie die nu online staat blijven een keer langer liggen, voor wie net aan het laden is.
- `index.pck` zelf staat na het exporteren in `blender/preview/` (niet in git), om de online stukken mee te vergelijken.

## Ronde 63: de driekamp

- Vierde keus bij Vrij varen: met twee, drie of vier op één telefoon trucs achter de boot, de banaan en een race over De Wijde (`beurt.gd`, `PARTS`). Wie een onderdeel wint krijgt zoveel punten als er spelers zijn; gelijk is gelijk. Boot, baan en records van jezelf blijven zoals ze waren. Prijs: De patat is geregeld.
- `tests/driekamp.gd` (`beeld`).

## Ronde 64: de verhuizing

- Vijfde keus bij Vrij varen: huisraad op een dekschuit achter je eigen boot, door Belt-Schutsloot, Giethoorn of Kalenberg (`verhuis.gd`, model `verhuizing`). De schuit volgt als een aanhanger en voelt elke bocht en elke stoot tegen de kant. Elk stuk heeft zijn eigen grip: opa's klok gaat het eerst, de piano het laatst. Wat erop staat schuift mee. Overboord drijft het, en met je gas los hijs je het weer op.
- Gemeten met de stuurman: vast 13 m/s geeft drie sterren, 15 tot 17 kost twee stukken, volgas houdt alleen de piano over. Harder kan dus alleen door in de bochten in te houden.
- Een vriend zit op de bank, waar die ook heen gaat.
- Verre wilgen en elzen zijn dezelfde vorm in een andere kleur, en gaan nu in een keer: 385 naar 355 tekenopdrachten in het dorp, zonder zichtbaar verschil.
- Prijzen: Erkend verhuizer en Alles droog over. `tests/verhuis.gd` (`beeld`).

## Ronde 65: Vrij varen op kaarten

- Vrij varen opent met vijf kaarten met een foto uit het spel: een hele dag, vrij varen, de banaan, de verhuizing en de driekamp (`menus.water`, `OUTING_CARDS`). Na afloop kom je daar ook weer uit. De foto's maakt `tests/ui_varen.gd`.
- De lichtbundel boven een doel vervaagt van dichtbij, en de aanwijspijl blijft van de knoppen af.

## Ronde 66: verhaal deel 16, "Links bij links"

- Riet vindt alleen linkerlaarzen, Sjaak verliest alleen linkerklompen: hij gaat bij haar wonen. Vier opdrachten (65 t/m 68): de inboedel van Sjaak, uitnodigingen in Giethoorn, het vrijgezellenfeest op de banaan, en de piano naar Kalenberg. Met een filmpje vooraf.
- Twee nieuwe soorten opdracht: `move` (de schuit van `verhuis.gd`, `keep` is een stuk dat er echt bij moet zijn) en `banana` (`banaan.gd`). `main._hitch()` hangt ze achter de boot.
- Nieuwe rang bij 194 sterren: Verhuizer van de Wieden.

## Ronde 67: teksten die passen, lading die waarschuwt

- `tests/past.gd` loopt alle menupagina's na, liggend en rechtop, met en zonder sterren: niets buiten beeld, geen knop kleiner dan zijn tekst. Op de grote kaarten krimpt de letter als een regel te lang is (`Menus.fit`).
- De verhuizing: "Aan boord 6 / 6" kleurt oranje en rood zodra de lading het zwaar krijgt (`verhuis.strain`, 1 = het schuift), met "het schuift!" erbij voor wie geen kleuren ziet. Giethoorn krijgt 70 seconden.
- Een nieuw spel begint zonder meldingen van het vorige.
- `tests/tijd.gd` meet wat een stap en een beeld kosten in alle dorpen en spellen, ook de traagste beelden.
- De foto van wat overboord gaat is nu schuin van achter de schuit genomen, terwijl het in de lucht hangt (`verhuis._picture`).
- Prijzenkast: wat je bijna hebt hangt vooraan, dan wat je hebt, dan de rest (`prizes.order`).
- Ook de foto van de banaan: van dichtbij, schuin van voren, als er twee door de lucht vliegen (`banaan._picture`).
- Leeg fotoalbum: een knop naar Vrij varen. Vanaf Nieuws kom je in het verhaal meteen bij deel 16.
- Slepen telt op het scherm in meters (300/600) en in de prijzenkast in kilometers.

## Ronde 68: de vloot opnieuw

- **Kleur die klopt:** alle modellen met kleuren in de hoeken waren te donker, zwart liep dicht. De spelmotor leest die getallen zoals ze op het scherm staan en niet als licht; `flatten` slaat ze nu zo op. Geldt voor boten, dieren, molens, schuren, alles uit `FLEET`.
- **Schaduw in de hoeken** (`shade`): per hoekpunt hoeveel lucht het ziet, vooraf uitgerekend. Diepte zonder een lamp erbij, het kost het spel niets.
- **Vormen:** ronde banden op rubberboot en politieboot, strepen die de romp volgen (`decal`), stootranden (`strake`), een zwaan met veren en een ronde hals, planken met ronde punten, een kap die op het dek ligt, een windscherm met zijkanten, een tuinstoel met latten, een motorkap met luchtrooster.
- **Lichter:** consoleboot van 22 naar 5 tekenopdrachten, moerasboot 22 naar 6, roeiboot 20 naar 11, punter 16 naar 6. De meeste boten 10 tot 25 procent minder driehoeken. Alle modellen samen van 21,7 naar 17,0 MB.
- **Verven:** de hoeken van de lak hebben een 1 in hun UV; donker in de hoek blijft donker, en een tweede kleur gaat over de kale boot (`Craft._corners`).
- `tests/vloot.gd` maakt van elke boot twee foto's en telt wat hij kost. De foto's in het menu zijn opnieuw gemaakt.
- **Verhaal:** het hele verhaal, wat er niet werkt en een voorstel staan in `VERHAAL.md`. Aan het verhaal in het spel is niets veranderd.

## Ronde 69: Het vlot

- **Nieuw verhaal naast het oude** (`zomer.gd`): een zomer in zes weekends van vier opdrachten, met Sproet, Lange en Krullie als hoofdpersonen (getekend, `ui/figuren`). De eerste drie van een weekend mogen in elke volgorde, de vierde is de avond. De opdrachten staan in `Story.JOBS` achter de 68 van het dorp, dus oude opslag blijft kloppen (`Story.FIRST`).
- **Het vlot** (`vlot.gd`, model `bouwsel`): na elke opdracht valt er een stuk op je eigen vlot (`reveal`). Wat er is wordt één vorm, dus één tekenopdracht; de vrienden zitten erop. In weekend 5 slaat het los, in weekend 6 komt alles terug.
- **Thuisbasis:** het vlot ligt achter het hoofdmenu, vrij varen in Belt-Schutsloot begint ernaast, en je mag er bommetjes van doen (`bommetje.mid_`).
- **Alles wat het spel kan komt langs:** varen, vrienden halen, bommetje, slepen, trucs, schans, vissen, stil varen, vluchten, spuiterij en riet, bouwen in de schuur, de banaan, de tuinen, gooien, een spoor volgen, de verhuizing, de sluis, mist, storm en een race. Nieuwe soorten: `plons`, `vis`, `dier`; `shed` opent eerst de schuur; `friends` kan met `many` en `to: ons`.
- **Beginscherm:** Het vlot (verhaal), Vrij varen, Vandaag (dagrace, drie klussen, een hele dag), en daaronder de wedstrijden. De verhalen van het dorp zitten achter een knop op de verhaalpagina.
- Zeven nieuwe filmpjes in `scene.gd`, allemaal rond het vlot zoals het er op dat moment bij ligt.
- `tests/vlot.gd` loopt de hele zomer door; `tests/story.gd` speelt alle 92 opdrachten.
- Klussen op het scherm: getallen vielen half weg (0/6 in plaats van 0/600), nu passen ze.
- **Even zitten** (`zitten.gd`, `vlot.sit`): naast je eigen vlot kun je aanleggen. Je hoort een gesprekje dat past bij hoe ver je bent (26 stuks), en het wordt later: van dag naar avond, naar nacht, en weer dag. 's Avonds brandt de vuurkorf.
- **Foto per weekend:** aan het eind van elk weekend komt er een foto van het vlot in het album (`vlot.PHOTO`).
- **In beeld:** het aftelcijfer staat niet meer door de tekst, de radiotekst wacht op wat er midden in beeld staat, en vijf opdrachten begonnen met een brug voor de camera.
- **Schuim:** het spoor achter elke boot kolkt vlak achter de motor en lost verderop op in draden; het leek op berkenbast (`WAKE` in `world.gd`).

## Ronde 70: De Koffer vaart

- **Nieuwe boot: De Koffer** (`koffer` in `boat.gd`, `craft.gd`, model `koffer`): een stuk van je eigen vlot met rieten dak, de bank van Truus aan het roer en de koffer als tafel. Je krijgt hem niet met sterren, maar als alle 24 opdrachten van het vlot af zijn (`summer`, `_lack`). Na de laatste opdracht kun je er meteen mee wegvaren.
- **Brabbelstemmen** (`sound/make_brabbel.py`, `Sound.mumble`): in gesprekken en filmpjes brabbelt iedereen mee met de tekst, elk op een eigen toonhoogte. `tests/brabbel.gd`.
- **Schuim** rustiger, ook ver achter de boot waar je op de plank staat.
- **Staand scherm:** in een achtervolging gaan de klussen en de radiotekst weg voor de sterren.
- **Na zonsondergang** hoor je kikkers en krekels in plaats van vogels (`sound/make_avond.py`, `kikkers`), en de vuurkorf op je vlot knettert als je dichtbij bent. `tests/avond.gd`.

## Ronde 71: Je eigen vlot

- **Inrichten** (`vlot.gd` `FLAGS`, `BESIDE`, `furnish`; `menus.gd` `raft`): ga op je vlot even zitten en kies een vlag (koffer, piraat, kikker, pul, oranje) en iets ernaast (flamingo, glijbaan, hottub). Elk weekend van het verhaal geeft iets nieuws; de uitslag zegt wat. Je ziet het ook in het hoofdmenu.
- **Tegenlicht** (`MOODS` `shine`, `spark` in `world.gd`): overdag, in de ochtend, in mist, winter en nacht werd het water en elk dek wit als je tegen de zon in keek. Nu glinstert het, en hout blijft hout.
- **Kiezen:** bij Tijdrace, Achtervolging en Vrij varen zie je weer de boot die je kiest, met het vlot erachter.
- **Tip en bordje** ("Beide duimen", "Ochtend") staan niet meer over elkaar.
- **Glijbaan** (`bommetje.gd` `slide`, `chute`, `slope`): staat hij ernaast, dan kies je bij "Bommetje doen!" tussen plank en glijbaan. `tests/glijbaan.gd`.

## Ronde 72: Welkom, en trek op het vlot

- **Nieuwe speler:** een tik op "Het vlot" begint meteen met het verhaal in plaats van een lijst vol slotjes. Tijdens de les geen bordjes achter de leskaart (`praise.quiet`).
- **Uitslag** korter: alles voor de schuur op een regel, alles voor Vrij varen op een regel (`_and`).
- **Bestelling** (`bestelling.gd`): sta je op van de bank op je vlot, dan heeft er iemand trek (de eerste keer altijd, daarna om en om). Haal het bij De Natte Hap en breng het terug voor het koud is of smelt. Medaille "Bezorgdienst". `tests/bestelling.gd`.
- **Rust in beeld** (`hud.gain`): kleine punten ("Kano om! +200", "IJsbreker! +80", combo) staan nu klein boven de snelheidsmeter in plaats van midden in beeld. Gemeten in vijf minuten vrij varen: van een tekst per twee seconden, die belangrijke berichten wegveegde, naar een per vier tot negen. `tests/rust.gd`.

## Ronde 73: Wat je ziet

- **De banaan blijft in beeld**, staand en liggend: de camera schuift mee met wie er achter de boot zwiept (`swung`), staat iets hoger en verder weg, en de snelheidswaas gaat eraf zodra er iemand aan het touw hangt.
- **Wie vlak naast je roept** vult niet meer het hele scherm (`shout.fit`): nooit breder dan de helft.
- **Kano's:** wie er eentje aanvaart krijgt er geen punten bij als die daarna omslaat, en een kano die al omligt kost niets meer.
- **Klusjes achter de boot:** alleen wat daar kan (`chores.mine`).
- De puntenregel staat boven de ronde knop. `tests/rust.gd`.
- **Winter** met minder nevel en meer zon: het dorp verdwijnt niet meer in het wit.

## Ronde 74: De jury

- **De jury** (`jury.gd`): een truc binnen 56 meter van je eigen vlot, varend of achter de boot (de lus komt er elke anderhalve minuut langs), en er gaan drie cijfers omhoog. Dezelfde truc telt steeds minder. Wouter geeft altijd een zes, oma is mild, Siem moppert. Beste cijfer blijft bewaard, medaille "Bijna een tien". `tests/jury.gd`.
- Nieuwskaartje: "Bekijken" en "Proberen" zetten je naast je eigen vlot neer.
- **De regel bovenin** zegt nu wat je telt ("Vaten 2 / 6", "Haal 800 punten", "Niet geflitst worden") in plaats van alleen cijfers (`story.COUNTED`).
- Je beste cijfer levert een kiekje van het vlot op (`jury._photo`), ook voor het album. Achter de boot hoor je vooraf dat de jury klaarzit.
- **De bleke schipper** (opdracht 28) was te streng: foutloos varen gaf net een ster en een tik was verlies. Hij vaart nu 23,2 in plaats van 24,4; met een botsing win je nog, foutloos geeft een of twee sterren.

## Ronde 75: niemand loopt vast in het verhaal

- **Gemeten met trage duimen.** De testspeler kreeg menselijke handen: een kwart seconde te laat, alleen een flauwe of scherpe bocht, en soms even niet opletten. Die haalde alle ritten, maar verloor alle twaalf races, en het verhaal gaat pas verder als je wint.
- **Elke verloren poging maakt de volgende milder**, tot en met de vierde: tegenstanders varen rustiger, er is meer tijd, je hoeft minder punten, een achtervolging duurt korter met minder politie, verdachten vluchten minder hard, op het ponton staat alles vaster en het waait minder. Het verliesscherm zegt wat er milder wordt.
- **Hoogstens twee sterren** op een mildere poging. Heb je hem eenmaal gehaald, dan is het weer het echte werk, voor de derde ster.
- De trage testspeler wint elke race nu uiterlijk bij de vierde poging. De eerste race (Rinus) begint iets rustiger.
- Nalopen: `tests/groentje.gd -- 5,11 duim vaak`, en `DUIM=1 KEER=3` voor `tests/story.gd`.
- **Vrienden op de kant zeuren niet meer**: vaar je door, dan blijven ze steeds langer weg, en na twee keer roepen ze alleen nog vanaf de kant.
- **Echte druppels** achter de boot, de plank en bij een plons, in plaats van zachte witte bollen; even zwaar om te tekenen.
- **Berichten in beeld** blijven staand vrij van het lijstje met klussen.

## Ronde 76: hoe heet je boot?

- **Een naam op de spiegel** (`naam.gd`): twee woorden, links en rechts van de motor, op alle boten. Je kijkt er de hele rit tegenaan. Twintig namen om uit te kiezen in de schuur (Bouwen, Naam); de boot draait daar vanzelf met zijn achterkant naar je toe.
- **Zelf verzinnen** kan ook, met het invoervenstertje van de telefoon. Een naam van een woord krijgt er de thuishaven Belt naast, net als bij echte boten.
- Lichte letters op een donkere boot en donkere op een lichte, ook na overschilderen.
- **Ze lezen hem voor:** nu en dan roept iemand op de kant of in een andere boot je bij de naam.
- Nieuwtje "Een naam op je boot", met een knop naar de schuur. Proef: `tests/naam.gd`.
- **De gele pijl leunt altijd naar je toe.** Wees hij opzij, dan was hij plat van de zijkant gezien een naald; nu lees je links, rechts en achter je in een oogopslag.
- **De lichtzuil** bij een bestemming vervaagt als je er vlakbij bent, in plaats van het halve scherm wit te maken.
- Staand loopt de tekst van de radio niet meer door de regel met je doel.

## Ronde 77: minder zwemmen

- **Gemeten achter de boot, met trage duimen en vegen op goed geluk:** zes tot tien keer eraf per minuut, bijna altijd omdat de veeg te laat kwam. De draai begon terwijl er geen tijd meer voor was.
- **Te laat geveegd is nu een klein kunstje** (Zwieper, Bokje, Knikje of Wiebel, 40 punten) met "Eerder vegen" erbij, en je blijft staan. Een tweede veeg voor een dubbele blijft een gok, en schuttingen, bomen en ramen blijven hard. Dezelfde speler gaat er op open water nu nul of een keer per minuut af.
- Geldt ook voor de boot op de schansen.
- **Tijdrit.** Gemeten op alle negen banen met drie boten: een goede stuurman haalt 96 tot 99% van de volle vaart, een gewone duim ongeveer 62%, en twee sterren vroegen 76%. Nu 70% en 85%.
- **Na de race zie je wat je tijd kostte** (`tijd.gd`): hoeveel seconden je nog mist tot de volgende ster, en een tip over het ergste: boomstammen, botsingen, gras, riet of te weinig flow. Goed gevaren is geen preek.
- **Achtervolging.** Elf niveaus gemeten met trage duimen. Wie vol op een wegversperring voer, bleef er tien keer op rij tegenaan botsen; nu ram je je erdoorheen: twee boten tollen opzij, je bent je vaart kwijt en de rest zit dichter achter je. Door het gat blijft slimmer.
- **Botsen is geen schuilplek meer.** Tijdens de korte bescherming na een klap zakte de greep van de politie, dus wie bleef botsen werd nooit gepakt. Nu wachten ze naast je. Een gewone speler wint nog steeds de meeste niveaus en wordt soms gepakt.

## Ronde 78: daag een vriend uit

- **Na elke tijdrit: "Daag vriend uit".** Je deelt een link; daarin zit je hele rit (`uitdaging.gd`): baan, boot, tijd, de naam van je boot en eens per seconde je plek, samen ongeveer 170 tekens voor 50 seconden varen. Geen server, geen account, geen persoonsgegevens. Het deel achter het hekje gaat niet eens naar de webserver.
- **Wie de link opent** krijgt een kaartje, dezelfde boot (ook als die nog niet verdiend is) en de rit als geest met de naam erboven. De dagrace van een andere dag ligt er dan weer, maar telt niet voor vandaag. Na afloop: "Stuur terug".
- **Speel je vanaf je beginscherm,** dan opent de telefoon links in de gewone browser. Bij de tijdraces kun je daarom ook een link plakken.
- Wat van buiten komt wordt eerst gecontroleerd: vaste lengtes, bekende banen en boten, een controlegetal en alleen gewone letters in de naam. `tests/uitdaging.gd` knoeit er 400 keer mee.
- **Ook achter de boot:** na een trickrun stuur je je punten door. Je vriend krijgt hetzelfde plankje op hetzelfde water en ziet rechtsboven wat er te verslaan valt. Die link is maar 27 tekens lang.

## Ronde 79: helder water, en opstaan uit het water

- **De verte van het water.** Bij de horizon spiegelde het water de lichtste strook van de lucht en liep het bijna wit weg. Golven die naar je toe hellen spiegelen hogere lucht, en minder: nu is er weer een horizon, en overdag blijft het meer zeegroen.
- **De waterstart.** Tijdens het aftellen lig je op je buik op het kneeboard, of zit je met je plank voor je in het water; je steekt je hand op als je klaar bent. Dan trekt het touw strak en kom je in opspattend water overeind (`main.gd` `_rise`, `crew.gd` `WAITS`). Je maat naast je doet hetzelfde. Na een val pak je zo ook de lijn weer op.

## Ronde 80

- **Kaartje achter de boot.** Op het meer was het kaartje een lege blauwe cirkel. Nu staat je ronde erop, met rode stippen voor de schansen en oranje voor de slalomboeien.
- **De Belterwijde is weer een meer.** Vanaf het water zag je rondom alleen horizon, als op zee. De echte oever (uit de waterkaart, ook het stuk buiten ons kaartvenster) staat er nu als lage bomenrij omheen (`shore.gd`). Dichtbij zakt hij weg, daar staan de echte bomen. Kleur gaat mee met winter, nacht, storm en mist.
- **De hekgolf is van water.** Hij was grijsbruin en glad, en leek op een weg waar je achteraan reed. Nu heeft hij de kleur van het water eromheen, schijnt het licht door de top, spiegelt er lucht in en breekt er schuim af.
- **De dubbele golf.** Op vijf plekken in de ronde, in de gaten tussen de slalomrijen, kruist de boot zijn eigen golf en zwelt er een brede roller op (`dubbel.gd`, `rider.gd` `roller`). Je maat roept het. Spring je bovenop, dan kom je 5 tot 6,5 meter hoog: hoger dan waar ook, met tijd voor twee trucs. Te vroeg of niets doen kost niets. Nieuw doel: pak er twee in één ritje.

## Ronde 81

- **Schuim langs geen liniaal.** De twee schuimstrepen achter je eigen boot waren strak en vlak. Nu zijn de randen rafelig en breekt het schuim open naarmate het ouder wordt.
- **Zonder klok.** Achter de boot kun je nu ook hangen zolang je wilt. Geen tijd, geen record, geen doelen; punten en je maat naast je blijven. Na een kleine minuut zakt langzaam de zon. Op pauze staat "Klaar", dan zie je je beste sprong terug.
- **Hoogste sprong.** Na elke trickrun zie je hoe hoog je kwam, en je record. Kom je onderweg hoger dan ooit, dan staat het meteen in beeld. Alleen een sprong die je landt telt.

## Ronde 82

- **Elke rit een andere lucht.** De wolken stonden altijd op dezelfde plek. Nu krijgt elke rit een eigen lucht, van bijna leeg tot vol, met stapelwolken aan de horizon: vlak van onderen, bol van boven, zoals het boven dit land hoort (`world.gd` `SKY`, `new_sky`). Bij mist vallen ze weg.
- **De herhaling zegt hoe hoog.** Onder je mooiste sprong staat nu ook de hoogte.
- **Klimop en lisdodden.** De blaadjes onder de stammen waren vierkantjes en de lisdodden oranje blokjes. Nu hangt er klimop met puntige blaadjes, en zijn de sigaren bruin en rond.
- **Verre bomen.** De kruinen verder dan 80 m stonden binnenstebuiten en hadden per vlakje een andere tint: daardoor leken het keien. Nu staan ze goed om, met plukken blad en een rafelige rand (`world.gd` `FAR`, `_crown`), zonder extra driehoeken. Verder dan 300 m zonder rafelrand.

## Ronde 83

- **De echte oever rond de Beulaker.** Daar stond een grove lijn met gaten; je keek op de horizon tegen kaal water aan. Nu ligt de hele omtrek er, uit de waterkaart, net als bij de Belterwijde (`shore.gd` `BANKS`).
- **Een buitje, en een regenboog.** Vaar je vrij rond op een zonnige dag, dan trekt er na een paar minuten een kort buitje over: 40 seconden regen, geen onweer. Daarna staat er ruim een minuut een regenboog, altijd tegenover de zon. Erop af varen levert 300 punten op (`buitje.gd`, `world.gd` `rainbow`, `rain`; `tests/buitje.gd`).
- **De camera schiet niet meer door bruggen.** Op rustig tempo, met een bocht vlak na de brug, kwam de camera omhoog terwijl hij zelf nog onder het dek hing. Dat gebeurde bij 13 bruggen in vier plaatsen. Hij kijkt nu ook naar wat er boven hemzelf zit (`map.gd` `below`; `tests/camera.gd` vaart alle rondes).
- **Koeien gaan aan de kant.** Je voer dwars door ze heen. Nu stappen ze opzij met een hupje en geloei, en in vrij varen krijg je er 60 punten voor (`world.gd` `ASIDE`, `cows_near`).
- **De scheve wilgen.** De springstammen langs de sloot hadden kale groene ballen en losse ringen. Nu is het één stam met bast en een afgesleten rug, en jonge scheuten met dezelfde geschilderde blaadjes als de andere wilgen (`world.gd` `_back`, `_tufts`).

## Ronde 84: de ijsbaan, en een rustiger achtervolging

Gevonden door achtervolgingen en de winterrit beeld voor beeld na te lopen.

- **De ijsbaan van ijsclub De Gladde Bocht** (`ijsbaan.gd`). In de winter ligt er in Belt-Schutsloot, Giethoorn, Kalenberg en Zwartsluis een ondergelopen weitje naast de vaart: schaatsers, een kind achter een keukenstoel, lampjes en koek en zopie. Met je boot erop heb je geen grip en geen rem. Een hele draai is een "Pirouette!" (300). Wie je raakt glijdt op zijn rug weg en staat weer op. `Map.rink` en `Map.icy()` zeggen waar het ijs ligt; `boat.gd` regelt het glijden; `plants.gd` laat er geen gras doorheen groeien.
- **'s Winters staan de koeien op stal.** Klopt beter, en het weitje is vrij.
- **Een zeil vlak voor de camera valt even weg**, anders zag je alleen wit.
- **Politie vlak achter je:** de camera kijkt nu meer omlaag, zodat je eigen boot niet achter de snelheidsmeter zakt.
- **De pijl naar de sluis** verdwijnt als je er bewust van wegvaart; het bolletje aan de rand blijft.
- **Meldingen passen altijd** tussen de knoppen en het kaartje (`hud._fit`), en het lijstje klussen wijkt voor een lange zin.
- **Gepakt door Wouter aan boord** zegt nu wat er echt gebeurde.

## Ronde 85: mensen die op mensen lijken

Gevonden door alle tussenscènes na te kijken: van dichtbij waren het oranje poppen met een badmuts als haar.

- **Echt haar** (`make_person.py`, `mane`): een haarlijn, lokken, een nek; kort haar met een slag, lang haar met plukken langs het gezicht, de paardenstaart zonder kale plek. Onder een pet ligt het vanzelf plat (`person._dress`).
- **Gezichten:** wenkbrauwen met een boog, oogleden, een mond met lippen, een blos op wangen en neus.
- **Kleren:** aflopende schouders, een kraag, plooien, naden en een kniebocht. Een blote borst is huid en geen strak shirt.
- **Kleuren** zijn minder schreeuwend: avondlicht is zelf al warm, dus felle verf wordt getemperd in de shader.
- **Tussenscènes:** lange zinnen lopen niet meer onder het portret door, en Truus staat in haar eigen shot.

## Ronde 86: iedereen op de kant, en winterkleren

- **Wandelaars, fietsers en toeristen** (`mapdata/people.py`) hebben nu ook een gezicht, een kapsel en schouders. Nieuw: iemand in een jurk met een paardenstaart, en een oma op een rode fiets met een krat bloemen voorop.
- **De hond aan de lijn.** Draaft op eigen pootjes mee, kwispelt, en blaft ("WOEF!", eigen geluid) naar wie te hard langs vaart.
- **Winterkleren** (`person._warm`): zodra er sneeuw ligt heeft iedereen een lange broek, mouwen en een muts, ook je vrienden aan boord; achter de boot een wetsuit. Wat je zelf in de schuur koos blijft staan.
- **Lichter op afstand** (`figures/lods.gd`): elke figuur heeft drie eenvoudiger versies voor verder weg, vooraf uitgerekend. Van dichtbij 6.000 driehoeken, op 50 meter een kwart daarvan.

## Ronde 87: tuinen en dieren van dichtbij

- **Fijnere tuinplanten** (`mapdata/tuin.py` -> `game/figures/garden.bin`, op elke kaart dezelfde): hortensia's met bollen van losse bloemetjes, rozen, lavendel met dunne aren, geraniums in een pot met rand, buxusbollen, heggen met blaadjes langs de rand en appelbomen met echte takken. Heggen en bomen alleen dichtbij in de fijne versie.
- **Koeien** met heupen, uier, oormerken en echte vlekken; ongeveer een op de vijf is roodbont. Ze zwaaien met hun staart en bewegen langzaam hun kop.
- **Schapen met lammeren** in een op de vier weilanden. Ze gaan net zo aan de kant, en zeggen "bèèèh".
- Proef: `tests/tuin.gd` telt of er niemand kwijt is en luistert of elk dier het goede geluid maakt.

## Ronde 88: rust in beeld, en nieuwe plaatjes

- **De grote pijl trekt zich terug** als je een paar seconden de goede kant op vaart, zodat je je boot ziet. Moet je sturen, dan staat hij er meteen weer. Vaar je in vrij varen langer van je doel weg, dan blijft alleen de speld aan de rand.
- **Startscherm**: nieuwe plaatjes voor Het vlot, Vrij varen (met vrienden aan boord, geen politie meer vooraan) en Achter de boot (jij op het kneeboard, een vriend in de lucht).
- **Donkere huidskleuren** iets lichter, zodat ook in de schaduw elk gezicht te zien is.
- **Wilde dieren opnieuw geboetseerd**: ree, otter, ooievaar en roerdomp zijn nu elk één vloeiend lijf in plaats van losse bollen. Nieuwe hulp in `make_models.py`: `melt()` smelt onderdelen samen en laat elk stukje zijn eigen kleur houden. De plaatjes op de natuurkaart zijn mee vernieuwd.

## Ronde 89: het watergevecht

- **Nieuw spel** (`nat.gd`, kaart bij Vrij varen): anderhalve minuut op De Wijde met drie vrienden en een emmer waterballonnen, tegen vier andere boten. Je vrienden gooien vanzelf naar wie dichtbij is; jij stuurt.
- **Ontwijken**: een rode ring op het water krimpt naar de plek waar hun ballon neerkomt. Hoe langer het duurt, hoe vaker ze gooien.
- **Emmer**: rustig varen vult hem snel bij, maar dan ben je zelf een makkelijk doel.
- **Zonder ballon**: een drift vlak langs een boot gooit "de volle laag", en eroverheen springen maakt ze in een keer drijfnat.
- **Reeks**: elke boot die je natgooit zonder zelf geraakt te worden is meer waard. Na negen seconden zijn ze weer droog en doen ze weer mee.
- Ook met zijn vieren op één telefoon (`beurt.gd` "nat"). Twee prijzen: Hoosbui en Kurkdroog. Proef: `tests/nat.gd`, met drie soorten schippers.
- **In het verhaal**: "Om de mooiste plek" (weekend 6) is nu een watergevecht met Rinus en Siem in plaats van nog een race (type "fight").
- Gemeten: stap 0,27 ms en beeld 0,83 ms, evenveel tekenwerk als de banaan.

## Ronde 90: 33 graden

- **Een hele dag, zesde soort: "Hitte"**. Na de patat vaar je de plas op en moet je drie boten drijfnat gooien, met je eigen drie vrienden aan de emmers. Eigen regels op de foto-pagina en bij het kampvuur, en een prijs: Tropenrooster.
- **Groepsfoto's**: de fotograaf vaart nu mee. Eerst bleef hij staan waar de boot was, en dan vielen de hoofden van de foto als je doorvoer.
- **De visser op de kant** roept alleen de eerste keer groot door het beeld; daarna is het wolkje boven zijn hoofd genoeg.
- Lang haar hoort bij een shirt of een zwemvest.
- **Van de brug** (`bommetje.gd`): lig stil bij een hoge brug (vrij varen, in elk dorp; niet de ophaalbruggen) en klim met twee vrienden op de reling. Aftellen, springen op "NU!", oprollen. Tegelijk geeft een meter extra; wie blijft staan krijgt een duw. Prijs Bruggenspringer en een nieuw klusje. Proef: `tests/brug.gd` (met de naam van een dorp erachter kijkt hij daar).
- **Wat is er nieuw?**: liggend vielen de laatste regels van een kaart af. De kaarten zijn nu zo hoog als de langste tekst nodig heeft, en een proef let daarop.

## Ronde 91: de wind op het meer

- **Kitesurfers en windsurfers** (`surfers.gd`) op de Beulaker, en een paar op De Wijde en bij Zwartsluis. Ze varen heen en weer dwars op de wind, op de klok, en kiters springen vanzelf. Rakelings langs geeft punten, tegelijk in de lucht 400 en de prijs Luchtpost. Vaar je ze omver, dan liggen ze even in het water en gaan ze daarna verder. Bij storm en in het donker is iedereen thuis.
- **De tjalk**: een zeilschip van achttien meter met bruine zeilen, roef, luiken, zwaarden en drie mensen aan boord, dat zijn ronde over de Beulaker vaart.
- Modellen in `make_models.py`: `tjalk`, `vlieger_*`, `surf_*`. Proef: `tests/surfers.gd`.

## Ronde 92: keilen

- **Steentjes keilen** (`keilen.gd`): lig stil waar minstens 42 meter water voor je ligt en er komt een knop. Je staat met een vriend in de boot. Snel vegen is hard gooien. Daarna is het ritme: elke stuiter heeft één tik, op tijd houdt de steen zijn vaart. Zonder tikken een keer of zes, op tijd twaalf tot twintig. Trommelen helpt niet. Drie stenen elk, de beste telt.
- De ring op het water sluit zich waar de steen neerkomt. Raak je een boot, dan roept er iemand terug.
- Prijzen Keilkoning en Steenrijk, een klus, een kaart bij Nieuw. Proef: `tests/keilen.gd`.

## Ronde 93: Weekend 7, Nazomer

- **Een toegift van vier opdrachten** na De laatste avond (`zomer.gd`, `SUMMER := 24` blijft het einde van de zomer en de prijs De Koffer). Alles wat er sinds het verhaal bij kwam, komt er nu in terug:
  - *Drie, twee, één*: met Sproet en Lange van de brug (`brug`, telt in meters plons).
  - *Platte stenen*: keilen tegen Krullie, wie verliest wast af (`keil`). Na elke keer verliezen gooit Krullie iets minder ver.
  - *De vijfde kaart*: Slof is al maanden op de Beulaker aan het surfen. Scheer langs vijf verschillende surfers (`surf`).
  - *Vijf koffers*: iedereen gaat naar huis met de tjalk, en vergeet zijn koffer (`tjalk`). Blijf ernaast varen, dan vliegen ze aan boord. Daarna springen ze er alle vijf weer af.
- Vier stukken op het vlot: zwemtrap, emmer stenen, de vlieger van Slof, vijf natte koffers. Slof heeft een gezicht en een stem.
- Uitroepen blijven nu ook van het kaartje en binnen het beeld (`shout.gd`, `panels`).

## Ronde 94: gitaar bij het vuur

- **Gitaar** (`gitaar.gd`): kroonkurken rollen over de gitaarhals vanuit het midden naar je twee duimen. Tik je op tijd, dan klinkt de noot; de melodie speel je dus echt zelf. Gaat de melodie omhoog, dan is het rechts, omlaag is links. Heel snelle noten gaan vanzelf mee.
- **Warmte bij het vuur**: gaat het goed, dan tikt er iemand mee op het hout, dan klappen ze, en daarna zingen Krullie, Lange en Sproet de tekst mee (Sproet altijd net te laag). Gaat het mis, dan gaan de handen over de oren.
- Vijf oude wijsjes die van iedereen zijn, met een eigen tekst: De tank is leeg, Mijn zwembroek, En als het vlot, De natte schipper, De Vlooienmars. Snaar, hout, klap en stemmen komen uit `sound/make_gitaar.py`.
- Het spel leert hoeveel je telefoon achterloopt en rekent daarmee (`lag`).
- Te vinden op een kaart bij Vrij varen, en 's avonds bij het vuur na een hele dag. Proef: `tests/gitaar.gd`.

## Ronde 95: geen zuchtje wind

- **Een windstille dag** (`dag.gd`, soort `stil`): zevende soort dag met je vrienden. Na de patat gaat de motor uit en keil je tegen een van hen om de eer.
- **Spiegelwater** (`world.gd`, `CALM`, `still()`): zonder wind liggen de oevers en de wolken op hun kop in het water. Een beetje in de vroege ochtend, de mist en de avond, helemaal op de windstille dag.
- Wie bij het keilen in de boot zit waar jij staat, duikt even weg. De lichtzuil van de route blijft uit beeld.
- Op een dag met je vrienden begint er geen puntgolf meer: die heeft een klok, de dag niet.

## Ronde 96: de waterspelen

- **De waterspelen** (`beurt.gd`, `main.play_still`): de driekamp op één telefoon krijgt drie onderdelen erbij: keilen, bommetjes van het grote vlot en het watergevecht. Kies zelf: de driekamp van altijd, drie uit de hoed, of alle zes. De race is altijd het slot.
- Bij keilen en bommetjes speel je als een van de vrienden; de volgende kijkt over je schouder mee. Je eigen records blijven van jou.
- De wegwijzer hangt lager als de radio daar iets zingt. Een lange regel op een spelkaart loopt door op de volgende regel.
- Proef: `tests/waterspelen.gd`.

## Ronde 97: de voordeur

- **Vijfde plank achter de boot: de voordeur** (`rider.gd`, `deur`; model `deur()` in `make_models.py`). Huisnummer 13, brievenbus, deurknop, raampje en een deurmat voor de grip. Hij springt niet hoog, maar plat op het water tellen de draaien dubbel (`DOOR`): draaideur, achterdeur, en aanbellen met een echte bel (`sound/make_bel.py`).
- Eigen houding, wijd en laag, met een voet op de mat. Acht luchttrucs van tochtdeur tot met de deur in huis. Ook in de schuur, bij de trucs en in uitdagingen.

## Ronde 98: brugspringen

- **Achtste soort dag: "Brugspringen"** (`dag.gd`, `brug`). Na de patat naar de hoge voetbrug op de terugweg. Stil liggen is genoeg: het doek valt en jullie staan met zijn drieën op de leuning, met de vrienden die vandaag aan boord zijn. Drie sprongen, een foto, en door naar huis. Eigen praatje bij het vuur, eigen regel bij het cijfer en eigen medaille.

## Ronde 99: je eigen racebaan

- **Eigen baan** (`baan.gd`), de laatste baan bij Tijdrace. Kies een dorp, vaar vrij rond, tik op Start hier en vaar de baan voor tot Finish hier (240 tot 2400 meter). Jouw rit is meteen de eerste tijd en de eerste geest. Een punt per twaalf meter is alles wat bewaard wordt; poorten, pijl en lijn volgen daaruit.
- **De hele baan past in de link** (`uitdaging.gd`, soort 3, hooguit zo'n 1750 tekens). Een vriend krijgt dezelfde baan, dezelfde boot en jouw geest. Wat van buiten komt wordt nagekeken: de punten moeten in het water liggen. Jouw eigen baan blijft staan.

## Ronde 100: surfen zonder touw

- **Zesde plank: wakesurf** (`rider.gd`, `surf`; model `surf()` in `make_models.py`). Je begint aan een touw van zeven meter. Vlak achter de boot staat een hoge golf met een lichte plek erop die heen en weer schuift. Zit je daar een seconde goed op, dan gaat het touw los en is het de golf die trekt: op de plek kruip je naar de boot toe, ernaast zak je terug, en voorbij tien meter ben je de golf kwijt en krijg je het touw weer. Hoe langer je surft, hoe wilder de plek beweegt.
- Elke drie tellen op de golf vult je combo, vlak achter de boot het meest. Eigen trucs plat (tien tenen over de rand) en in de lucht (shove-it, kickflip, rodeo), eigen houding met de armen wijd, eigen medaille. Boeien en de vriend naast je blijven weg: daar kom je met zo'n kort touw niet.
- Proef `golf.gd`: precies sturen haalt zo'n 40 tellen, trage duimen 30, een stilstaande duim 19 en niets doen 4.

## Ronde 101: weekend 8, Nummer 13

- **Achtste weekend van Het vlot** (`zomer.gd`): er drijft een voordeur langs. *Een deur op het water* (punten halen op de deur), *Is deze van u?* (soort `bel`: in Giethoorn aanbellen bij vijf huizen, de dichtstbijzijnde bewoner roept terug), *Het touw is op* (soort `golf`: twaalf tellen surfen zonder touw) en *Aangifte van een deur* (achtervolging met de deur dwars over de boeg). De deur blijkt van Slof, die daarom zo laat was.
- **Vier stukken op het vlot** (`bouwsel`): een deurmat, een brievenbus, de plank van Geert en een voordeur zonder huis, precies voor het zwemtrapje.
- Zo leert het verhaal je nu ook de deur en het wakesurfen. 100 opdrachten, 300 sterren.

## Ronde 102: de touwslinger

- **In elk dorp een boom met een touw** (`slinger.gd`, model `slingerboom()` in `make_models.py`): lig er stil naast en er komt een knop. Vasthouden is zwaaien, loslaten is vliegen, en in de lucht is vasthouden weer oprollen, net als bij het bommetje. Rond de 45 graden loslaten brengt je het verst, zo'n vijftien meter. Wie nooit loslaat valt er na drie keer heen en weer vanzelf af.
- Tien punten per meter, 25 per salto, 30 voor wie in de band landt. Plat landen kost punten, op de kant landen levert er geen op. Drie keer, de beste telt.
- De plekken zijn gezocht met een script: droge oever, diep water ervoor, geen huis, brug of schans in de buurt. De camera zoekt zelf de kant met het meeste water.
- **De waterspelen zijn nu een zevenkamp**, en het touw zit ook in de hoed. Twee nieuwe medailles, een plaatje op de kaart en een nieuwtje op het beginscherm.
- Proef `slinger.gd`: elk moment van loslaten, met en zonder oprollen, in alle vijf de dorpen.

## Ronde 103: blijven slapen

- **Negende soort dag: "Kamperen"** (`dag.gd`, `tent`). Na de patat naar een veldje buiten het dorp, daar waar de ronde door de weilanden terugkomt. Tent opzetten, vuurtje (met gitaar), slapen, en de volgende ochtend door de mist iedereen naar huis voor het ontbijt. Het avondvuur aan het eind van de dag vervalt dan: dat was gisteren al.
- **De tent** (`tent.gd`): zes haringen, twee klappen per haring. De ring krimpt, tik als hij past. Tussendoor twee windvlagen: vasthouden, of er schiet een haring los. Het doek is een net van 72 vlakken dat dertig keer per seconde meebeweegt met de haringen, de wind en hoe scheef hij staat.
- Onder de 55 procent recht zakt hij 's nachts in, met iedereen eronder. Dat kost geen dag: je vaart gewoon naar huis, met een ander verhaal en een andere foto.
- Proef `dag_tent.gd`, ook met `los`: slecht geslagen en niets vastgehouden.
- **Een dag die je al had, kun je opnieuw kiezen** op de startkaart, met je cijfer erbij. Anders blijft het een verrassing.

## Ronde 104: een vrachtschip in Zwartsluis

- **`schip.gd`**: een binnenvaartschip van 46 meter vol aardappelen vaart rond over het brede water bij Zwartsluis. Waar het is volgt alleen uit de klok, net als het andere verkeer. In de bocht vaart het langzaam en zwaait het zijn kont naar de brede kant.
- **Golven die iets doen.** Twee lange rollers vanaf de boeg en vier achter het hek. Wat je ziet en wat de boot voelt komt uit dezelfde formule. Op snelheid kom je er van los: "Over de grote golf".
- Het wijkt voor niemand. Lig je voor de boeg, dan krijg je de hoorn (`sound/make_hoorn.py`) en word je opzij geduwd. Alleen bij vrij varen, nooit in een race of het verhaal.
- Medaille "Meesurfen met de piepers", een nieuwsbericht dat je er achter zet, en een merk op de kaart. Proef `schip.gd`.

## Ronde 105: het filmpje

- **Je mooiste sprong als filmpje.** Na een trickrun staat naast de uitslag een knop. Het filmpje duurt een seconde of negen: eerst zoals een vriend met een telefoon op de boot het ziet, dan langzaam van opzij, dan de naam van het spel. Delen gaat via het deelscherm van de telefoon.
- Het opnemen doet de browser zelf (`spelFilm` in `shell.html`, aangestuurd door `film.gd`): beeld van het canvas, en het geluid wordt alleen tijdens het filmen afgetapt. Kan een browser het niet, dan is de knop er niet.
- `herhaal.gd` bewaart nu ook de aanloop. Een tik stopt het filmen en gooit de opname weg.
- Nagekeken in Chrome: een mp4 van 9 seconden met beeld en geluid. **Niet nagekeken op een iPhone.**
- Fout onderweg: het script dat nieuw werk opzij zet brak af, en daardoor stond dit filmpje kort ongetest online. Vastleggen kan nu alleen als het spel gelijk is aan de geteste kopie.

## Ronde 106: ook een filmpje van de boot

- Bij vrij varen en in een race onthoudt het spel je mooiste sprong met de boot. De knop staat onder pauze en naast de uitslag. Het eerste stuk is gefilmd door iemand op de kant, die inzoomt en meedraait.
- `herhaal.gd` zoekt zelf een plek op de kant met vrij zicht: geen huis, boom, riet of brug ertussen.
- Proef `filmpje.gd`, in alle vier de dorpen: drie sprongen per dorp, in beeld blijven, camera vrij, en daarna ligt de boot waar hij lag.

## Ronde 107: weekend 9, Met vakantie

- **Negende weekend van Het vlot** (`zomer.gd`), zodat de touwslinger, het vrachtschip en de tent ook in het verhaal terugkomen. *Met vakantie* (soort `slinger`: 90 punten in één zwaai), *Acht haringen* (Lange moest haringen halen voor de tent en kwam terug met vis), *Drie zakken piepers* (soort `schip`: drie keer van de golven van het vrachtschip springen, elke sprong een zak; tussen twee zakken heeft de schipper zes tellen nodig) en *De overkant* (soort `tent`: aanleggen, zes haringen slaan, en een nacht met Wouter erbij). Zakt de tent onder de 72% recht, dan valt hij midden in de nacht om.
- **Een tweede vlotje** naast het eerste (`bouwsel`): vaten en planken, een lijn met haringen, drie zakken piepers en de tent van Geert, met Rinus in de beste stoel. De camera's van het vlot, het hoofdscherm en de albumfoto gaan daarvoor een stap achteruit.
- In het verhaal vaart het schip altijd net voor je uit (`schip.lead`). 104 opdrachten, 312 sterren.

## Ronde 108: schansen van alles, en duimen die iets te vroeg zijn

- **Vier nieuwe schansen** (`blender/make_models.py`, `world.gd wreck`): een hooiwagen, een gezonken halve steiger met meeuw, een omgevallen frietreclame van Rinus en de schans van de wakeclub. Samen met de omgeslagen boot vijf soorten, in alle vijf de dorpen. De eerste keer van elke soort telt in beeld mee, soms roept er iemand iets, en alle vijf geeft de medaille *Van alles af*.
- **Springen ging soms niet, terwijl je het wel goed deed.** De nieuwe test sprong van alle 137 schansen: bij 33 daarvan werd de duim op de helling geweigerd, omdat de boot een vingerdikte boven het hout zweefde. Dat telt nu gewoon als varen op de helling (`boat.gd`, `rider.gd`).
- **Te vroeg drukken mag** (`main._jump`): vlak voor een schans of vlak voor de landing wacht de sprong op het goede moment.
- Test: `tests/schansen.gd -- <plaats>`.

## Ronde 109: gitaar op het vlot, en vier eigen banen

- **Gitaar op je eigen vlot** (`vlot.gd music`): zit je even op het vlot en zijn jullie met zijn vieren, dan staat naast *Inrichten* de knop *Gitaar*. Jij zit op het krat voor de bank, de rest klapt, zwaait en zingt op zijn eigen plek mee. Daarna praten ze gewoon verder.
- **Vier eigen racebanen bewaren** (`baan.gd all/pick/keep`): kiezen op de pagina van *Eigen baan*, elk met een eigen record en geest. Een vijfde baan duwt de oudste weg. Bedenk je je bij *Nieuwe baan*, dan staan de oude er nog.

## Ronde 110: de trailer achteruit de helling af

- **Bij de trailerhelling in Belt** (`helling.gd`, model `trailer`): leg je boot ernaast en je kruipt achter het stuur van een oude stationwagen. Drie boten moeten erin, elk schever neergezet dan de vorige. Duim links zwaait de kont van de auto naar links, en de trailer doet het omgekeerde. Beide duimen is een stukje vooruit, en dat wordt geteld.
- De auto en de trailer rollen zoals echte: lange trailer traag, korte trailer nerveus, te krap is geschaard. Stippen laten zien waar de as van de trailer heen gaat als je het stuur zo houdt.
- Ligt de boot erin, dan nog de **handrem**. Te laat, en de auto rijdt erachteraan. Foto voor het album.
- Er groeit niets meer op het erf (`Map.paved`). Medailles *Zonder te vloeken* en *Handrem vergeten*. Test: `tests/helling.gd`.
- De apentest kijkt nu ook naar tekst die over elkaar of buiten beeld staat (`KIJK=1`).

## Ronde 111: weekend 10, Het optreden

- **Tiende weekend van Het vlot** (`zomer.gd`). Rinus heeft een band geboekt, en die is zeeziek voordat hij vaart. *De band komt* (soort `helling`: drie boten achteruit het water in, samen 140 punten), *Reclame in de lucht* (soort `plak`: in Kalenberg van vier schansen springen, waarna er een affiche naast staat), *Soundcheck* (60 seconden met de boxen voor de politie uit) en *Het optreden* (soort `optreden`: zelf spelen op je eigen podium).
- **Een podium naast het vlot** (`bouwsel`): vloer van de band, affiche, geluidsboxen uit een koelkast en een laken met een ster. Speel je op het vlot gitaar, dan voortaan daar, en wie staat draait zich naar je om.
- Het lot van de waterspelen kiest nu uit acht onderdelen, met de trailerhelling erbij.
- 108 opdrachten, 324 sterren.

## Ronde 112: glijden achter de boot

- **Vier glijbanen op het meer** (`glij.gd`, modellen `glij_*`): een rioolbuis, een regenboog uit een speeltuin, tien picknicktafels op een rij en een half gezonken caravan. Steeds twee naast elkaar, op de twee rechtste stukken van de ronde. Je vaart er vanzelf tegenop, en wie bijna goed zit krijgt een zetje.
- Een veeg bovenop is een truc die dubbel telt. Van het eind vlieg je nog net hoog genoeg voor een sprongtruc. Te laag van opzij schraap je er alleen langs, dat is geen val.
- Alleen achter de boot: wie zelf vaart, komt ze niet tegen. Twee doelen erbij, medaille *Buizenpost*. Test: `tests/glij.gd`.

## Ronde 113: de barbecue

- **Bakken bij het vuur** (`bakken.gd`, model `rooster`): een half olievat met een rooster, achttien worsten, burgers en maïskolven, en vier hongerige vrienden. Alles is tikken: goud rondje, dan draait het om; nog een keer goud, dan vliegt het naar het bord. Je ziet het ook aan het eten zelf (een shader met per kant een eigen gaarheid) en je hoort het sissen (`sound/make_braden.py`).
- Vet vat vlam: dan gaat het ruim twee keer zo snel, tot je erop tikt. En twee keer per avond komt er een eend langs.
- Te vroeg tikken kost niets. Te laat is houtskool. Ook het negende onderdeel in de hoed van de waterspelen. Test: `tests/bakken.gd`.

## Ronde 114: het steekspel

- **Steken op het water** (`steken.gd`): twee punters varen op elkaar af, op elk een plank met iemand erop en een stok met een bal. Je sleept je bal op de buik van de ander tot het klapt, en blijft daarna staan door op de andere kant te drukken. Vijf dorpsgenoten op volgorde van stevigheid: Gijs, Siem, Riet, ome Geert en brigadier Wouter. Drie droge broeken.
- Te spelen bij Vrij varen, naast het grote vlot (knop onder het bommetje), en als tiende onderdeel in de hoed van de waterspelen. Drie medailles. Test: `tests/steken.gd`.
- De spelletjeskeuze is een tegelwand geworden: rechtop twee naast elkaar, zodat je ziet wat het is.

## Ronde 115: weekend 11, Oma wordt tachtig

- **Elfde weekend van Het vlot** (`zomer.gd`), waarin de nieuwe spelen in het verhaal komen. *Over de hele tafel* (soort `glij`: achter de boot over twee glijbanen, zoals oma op haar veertigste), *Vijf lagen* (soort `taart`), *Wie zit er naast oma* (soort `steek`: stoot er drie van hun plank) en *Tachtig kaarsjes* (soort `bak`: barbecueën voor de jarige).
- **De taart op de boeg** (`taart.gd`, model `taart`): vijf losse lagen. Bochten, remmen en landen laten hem hangen; te ver, en de bovenste laag gaat overboord. Botsen kost er altijd één.
- **Een lange tafel voor het podium** (`bouwsel`), met de taart, twee steekstokken met een scorebord en een halve ton als barbecue. Gijs en Riet zijn aangeschoven.
- 112 opdrachten, 336 sterren.

## Ronde 116: filmpjes voor weekend 8 tot en met 11

- **Elk weekend van Het vlot opent nu met een filmpje** (`scene.gd`, delen 23 tot en met 26): er wordt geklopt en jullie hebben geen deur, Krullie pakt koffers in die nog niet uitgepakt waren, Rinus heeft een plan en al een stempel, en Truus brengt een verrassing van vijf lagen.
- In een filmpje kunnen nu ook losse spullen drijven of op een boot staan (`stuff`).

## Ronde 117: banen en achtervolgingen als tegelwand

- **Je ziet nu wat er te kiezen valt**: elf banen en twaalf achtervolgingen als kaarten met een plaatje uit het spel, waar je eerst met pijltjes doorheen moest.
- Op elke kaart staan je sterren. Bij de banen staat je beste tijd, met de boot waarmee je hem voer. Op slot is ook echt te zien, met wat je ervoor moet doen.
- De plaatjes maakt het spel zelf: `tests/jacht_art.gd` en `tests/baan_art.gd`.

## Ronde 118: licht om bij te varen

- **Een lamp op je boeg** (`vaarlicht.gd`): bij nacht, kerstnacht en oudjaar schijnt een warme bundel over het water, langs het riet, de bomen, de kademuren en de bruggen. Bij storm brandt hij zachter. Wie de zoeklicht-boeg kocht, ziet verder.
- **Rood, groen en wit** op alle boten in de buurt: je ziet in het donker welke kant ze op varen.
- Met de politie achter je gaat je lamp uit. Zo moeilijk hoef je het jezelf niet te maken.
- Het hekwater is 's nachts niet meer bruin.
- Zonder echte lichtbron: één richting en plek die elke tekenaar kent. Overdag kost het niets (`tests/licht.gd`).

## Ronde 119: racen tegen je vrienden

- **Naast Start staat nu "Tegen vrienden"**, op elke baan, ook de dagrace en je eigen baan (`strijd.gd`). Sproet, Lange, Krullie en Slof staan met hun eigen boot aan de start, roepen iets als ze langskomen, wijken voor je uit en springen over boomstammen en schansen.
- Je plek staat in beeld, en op de kaart na afloop zegt de winnaar er wat van. Je tijd telt gewoon mee voor je record en je sterren.
- Hun snelheid hoort bij jouw boot. Wie foutloos vol gas vaart, wint; op 80 procent word je vierde. Na elke winst zijn ze op die baan iets sneller, tot vier keer.
- Een beker per baan op de tegelwand, en twee medailles.
- Kleine dingen: een lange uitslag past nu ook op een laag scherm, en de knop om een baan uit te zetten zat onder het kaartje.

## Ronde 120: herfst

- **Een nieuwe sfeer bij Vrij varen: Herfst** (`herfst.gd`, gedeelde waarde `fall`). Elke boom kiest zijn eigen kleur, van geel tot rood, en een paar blijven nog groen. Het riet en het gras worden geler, en er dwarrelen blaadjes die op het water blijven drijven.
- **Het verhaal loopt mee met het jaar**: in weekend 7 (september) begint het te verkleuren, vanaf weekend 8 (oktober) is het volop herfst. De teksten zeiden dat al; nu zie je het.
- Bloemen en waterlelies zijn dan weg, net als in de winter.

## Ronde 121: de cup

- **Twee cups tegen je vrienden** (`cup.gd`): de Slotencup, vier korte races in Giethoorn en Belt-Schutsloot, en de Wiedencup, vijf lange races, in elk dorp een. Tien punten voor wie wint, dan 7, 5, 3 en 1. Na elke race een tussenstand.
- Je mag tussendoor stoppen: de stand wordt bewaard, ook als het spel dicht gaat.
- Aan het eind een prijsuitreiking: drie blokken op een ponton op de Wijde, confetti, een beker, en Ome Geert die niet aan discussie doet.
- De cup is de twaalfde tegel op de wand van de banen; daarmee is er ook geen gat meer. Een medaille voor wie wint.
- Win je een cup, dan zijn ze de volgende keer iets sneller.

## Ronde 122: elf november

Weekend 12 van Het vlot (vier opdrachten, het verhaal telt er nu 116). Negen suikerbieten uit het water vissen; langs zeven deuren en het liedje uitzingen; een lichtjesstoet van vijf boten door het dorp, waarbij hard varen en windvlagen de lampionnen uitblazen; en 's avonds een nieuw liedje op het podium. Op het vlot komen bieten met een gezicht, een emmer mandarijnen, elf lampionnen en een maan van papier, die in het donker licht geven.

- `lampion.gd`: de lampionnen, de stoet die je spoor volgt, en het zingen. Bovenin zie je hoe de vijf branden, want de stoet vaart achter je.
- `vaarlicht.gd`: `glows`, andere lichten in het donker, in dezelfde ene tekenopdracht.
- Staand liepen lange tips van het scherm af. Ze gaan nu over twee regels.

## Ronde 123: het jaar uit

Weekend 13 van Het vlot, het laatste van het jaar (120 opdrachten in totaal). Dwars door het ijs om het dorp open te varen, drie pirouettes op de ijsbaan, een race tegen je vier vrienden om wie als eerste de nieuwjaarsduik moet doen, en om twaalf uur vuurpijlen vanaf het vlot. Dat laatste is een nieuw spel: iedereen telt af, bij elke tel tik je er een de lucht in, en Slof telt de zeven twee keer. Op het vlot komen ijspegels, zes paar schaatsen, een sneeuwpop die op een schots kwam aandrijven, en een bord dat aftelt naar de zomer.

- `knal.gd`: het aftellen. `vlot.midnight` zet je ervoor aan het vlot, met de lucht erboven in beeld.
- In het verhaal is oudejaarsnacht wit, bij vrij varen niet.
- Daarmee zitten ijsbreken, de ijsbaan, het vuurwerk en de race tegen je vrienden ook in het verhaal.

## Ronde 124: het hoofdscherm gaat met de seizoenen mee

Achter het menu was het altijd een zomeravond. Nu gaat het weer daar mee met je verhaal: een zomeravond, dan herfst, dan een nacht met lampionnen. Is het jaar uit, dan volgt het de echte kalender. Het vlot heeft een eigen verf (`COAT` in `vlot.gd`): in de winter ligt er sneeuw op alles wat niet onder het dak staat, en 's nachts schijnt je eigen lamp erop. Met het podium erbij staat de camera verder weg, zodat het hele vlot in beeld is.

## Ronde 125: je hoort ze komen

Vrienden in een race en politie achter je aan hadden geen motorgeluid. Nu hoor je de boot die het dichtst bij je is: harder als hij nadert, en de toon zakt op het moment dat hij je voorbij is (`beside` in `sound.gd`).

## Ronde 126: kleine dingen aan de start en bij de bruggen

- De taluds van de verkeersbruggen eindigden in een harde punt. Ze lopen nu rond de hoek naar het landhoofd, met stenen langs het water (`shoulders` in `bridges.gd`).
- Bij de start staat de opdracht niet meer dubbel boven de titel, "Beide duimen tegelijk" staat liggend boven de snelheid, en er vaart geen kano meer precies waar jij begint.

## Ronde 127: lente

- **Een nieuwe sfeer bij Vrij varen: Lente** (gedeelde waarde `bloom`). Bijna de helft van de bomen staat in bloesem, de rest in jong groen. Gele weilanden, dotterbloemen langs het riet en bloemblaadjes op het water (dezelfde blaadjes als in de herfst, met een andere kleur).
- **Zes kuikens zoeken hun moeder** (`kuikens.gd`), alleen in de lente. Je vaart er rustig heen en dan zwemmen ze in een rij achter je boot aan. Ga je te hard, dan blijven ze piepend achter tot je ze ophaalt. Een medaille voor vijf gezinnen.
- Een boom houdt nu van dichtbij dezelfde kleur als van ver, ook in de herfst.
- Is het hele verhaal uit, dan is het achter het menu van maart tot en met mei lente.

## Ronde 128: weer van voren af aan

Weekend 14 van "Het vlot" maakt het jaar rond. Het is april.

- **Zes kuikens.** Een eend heeft in de slaapzak van Slof gebroed. Stapvoets breng je de kleintjes naar hun moeder.
- **Warm of koud.** Oma heeft zeven eieren in de sloten gegooid. Er is geen pijl: ze roept hoe warm je bent.
- **Een bos per deur.** Acht huizen krijgen tulpen, omdat het dorp een jaar lang naar ons heeft geluisterd. De bossen blijven bij de deur staan.
- **Eén weekend.** Het laatste lied, en het gesprek dat teruggaat naar de eerste dag.
- Vier nieuwe stukken op het vlot: een eendenhuis, een tak met eieren, een bad vol tulpen en een bankje waar VRIJ op staat.
- De sneeuwpop en de ijspegels zijn in het voorjaar weg, en komen terug als het sneeuwt.

## Ronde 129: het jaar in een halve minuut

- Na het laatste lied komt een slotfilm: het vlot in mei, juli, oktober, december en april, zoals het er toen uitzag. De plaatjes wisselen op de maat van "Eén weekend", dat de vrienden zelf zingen, met bij elke regel een stem erbij.
- Aan het eind staat wat je zelf hebt gedaan: weekenden, sterren en kilometers.
- Bij de uitslag stond bij acht soorten opdrachten "Drie sterren: 3 punten". Daar staat nu wat je moet doen (`wish` in `story.gd`).

## Ronde 130: het volle vlot is lichter

- Het vlot met alle 56 stukken telde 95.000 driehoeken, ook van ver, en nog eens zoveel voor de schaduw. Alle punten liggen nu in één vaste lijst; een vlot is alleen nog een keuze van driehoeken. Daardoor blijven de vereenvoudigde versies van ieder stuk bestaan.
- Op 80 meter is het vlot nu ruim een derde van wat het was, dichtbij scheelt het 60.000 driehoeken, en samenvoegen duurt 8 in plaats van 40 ms.
- De schaduw komt van een grof vlot zonder de kleine spullen.

## Ronde 131: filmpjes terugkijken

- Bij elk weekend en elk deel dat je hebt gehad staat een knop "Film", en bij een einde ook "Slotfilm". Het vlot ligt er in die film zoals het toen was.
- Appelbomen staan in de lente in bloesem in plaats van vol rode appels.
- Een lange opdrachtnaam wordt kleiner in plaats van afgekapt.

## Ronde 132: verstoppertje

- Nieuwe tegel bij Vrij varen, in alle vijf de dorpen. Je vier vrienden liggen met hun bootjes in de sloten om je heen, achter een doos, een parasol, een struik en een hooiberg. Elke keer ergens anders.
- Geen pijl. Ze giechelen harder naarmate je dichterbij komt, en bovenaan staat hoe warm je bent.
- Wie je vindt vaart in een rijtje achter je aan, wijst even de volgende aan en roept of je warmer of kouder wordt. Duurt het lang, dan gaat iemand zwaaien.
- Je snelste tijd wordt per dorp onthouden. Na vijf minuten houdt het vanzelf op, ook als er nog iemand weg is.

## Ronde 133: de kano

- Een kano in de schuur, vanaf 6 sterren: groen linnen over houten ribben, gevlochten bankjes, een rugzak met de naam van je boot erop.
- Er zit geen motor in. Hij vaart rustig door, maar wie links en rechts om en om tikt peddelt mee en gaat een stuk harder. Je hoort alleen de peddel.
- Dieren die anders wegvluchten blijven zitten, het riet houdt hem nauwelijks tegen en de politie hoort hem pas laat.
- Er is plaats voor een vriend voorin. Een plank erachter kan niet.

## Ronde 134: kleine dingen

- Verschijnt of verdwijnt de balk van de browser terwijl een menu open staat, dan schuift het menu mee. Eerst konden knoppen onder de rand vallen.
- Te lange doelen in het verhaal zijn korter gemaakt, zodat ze op het kaartje passen.

## Ronde 135: de kalender van Truus

- Nieuw uitstapje onder Vrij varen: "De kalender". Truus wil zes dieren uit het dorp op haar kalender. Je leent haar kano en hebt twaalf foto's.
- Dichtbij en langzaam geeft de meeste punten. Een kader om het dier laat zien hoe goed de foto nu zou worden: wit, goud of groen. Een schuw dier dat schrikt, is weg.
- De beste foto van elk dier komt op de kalender, met sterren en een record per dorp. De kalender kun je rondsturen.
- Dieren van de natuurkaart staan niet meer verder van het vaarwater dan je kunt zien. In Belt-Schutsloot stond bijna de helft te ver weg.

## Ronde 136: geluid dat niet kraakt

- Gemeten: met radio, motor, plons en gejuich tegelijk kwam het geluid 3,6 dB boven wat een luidspreker aankan. In een op de tien metingen op zo'n moment ging het te hard.
- De webpagina heeft nu een begrenzer (`shell.html`): alleen de pieken worden zachter, de rest blijft gelijk. Nagemeten in Chrome: 8 dB te hard komt eruit als net niet te hard, zacht geluid blijft even zacht. De filmpjes krijgen hetzelfde geluid.

## Ronde 137: fierljeppen

- **In elk dorp een sloot met een stok** (`fierljep.gd`): een aanloop van planken, een polsstok en een zandbak aan de overkant. Lig je er stil, dan komt er een knop.
- Links en rechts om de beurt tikken is rennen, en in de stok is het klimmen. Omhoog vegen (of de knop) is loslaten. De stok is echt nagerekend: ren je te langzaam, dan komt hij terug, en klim je te vroeg, dan blijft hij bovenin hangen.
- Tien punten per meter en 30 voor wie droog overkomt. Drie sprongen, de verste telt. Twee medailles, een kaart onder Vrij varen, en ook in de hoed bij de waterspelen.
- De sloten zijn gezocht met een script: negen tot elf meter breed, gras aan beide kanten, geen huis, boom of brug in de weg.
- Proef `fierljep.gd`: te langzaam, goed, te lang gewacht, en gewone duimen.

## Ronde 138: de waterspelen in je eentje

- De waterspelen (driekamp, drie uit de hoed, zevenkamp) kun je nu ook alleen spelen (`beurt.gd`, `solo`). Je neemt het op tegen Sproet, Lange, Krullie en Slof. Ieder heeft iets waar hij goed in is, en zegt dat van tevoren ook.
- Na elk onderdeel de stand, en aan het eind de drie blokken op het water met de beker (`cup.gd`, `blocks`). Win je, dan zijn ze de volgende keer beter; word je laatste, dan doen ze rustiger aan.
- Medaille "Kampioen van de waterspelen". Voor je eigen records telt het niet.
- Op de kaarten van Vrij varen staan de kalender en het fierljeppen nu goed in beeld.
- Een hele dag: kwam je vroeg thuis (het dier van de dag zat dan vlak bij huis), dan zat iedereen op klaarlichte dag bij het vuur. Nu stappen ze pas uit als de zon zakt, en die haast zich een beetje.
- Nieuwe test `geheugen`: alle spelletjes worden steeds opnieuw gestart en gestopt, en er mag niets blijven groeien. Er bleek geen lek te zijn.

## Ronde 139: leesbaar

- Liggend werden de onderschriften op de tegels van Vrij varen afgekapt ("Hoor je dat? Iemand giec"). Ze lopen nu over twee regels.
- Fierljeppen: de aanloop zie je nu van achteren, over de planken naar de stok toe. Bij de stok draait de camera naar opzij. Per dorp gekozen aan welke kant, zodat er geen boom of waslijn voor hangt.

## Ronde 140: SLOOT

- Achter de boot kun je nu een potje SLOOT spelen tegen een vriend (`sloot.gd`, bouwt voort op `naast.gd`). Om de beurt doet iemand een truc voor. Lukt het de ander niet, dan krijgt die een letter. Wie het hele woord heeft, is de sloot en verliest.
- Elke truc mag maar één keer. In het begin zijn het de makkelijke, later ook dubbele. Zelf vallen bij het voordoen kost je alleen de beurt.
- Je speelt eerst tegen Slof, dan Lange, Bolle, Sproet en Krullie. Iedereen wordt moe, dus een potje duurt twee tot drie minuten.
- Twee medailles, en een plek op de lijst met nieuws.

## Ronde 141: Wouter is vrij

- Weekend 15 van het vlot. De agent heeft vakantie en komt op het bankje zitten, in zijn vrijetijdsuniform.
- Vier opdrachten, met wat er de laatste rondes bij kwam: "Droog overkomen" (fierljeppen), "Sst, Wouter" (de kalender van Truus, met Wouter voorin de kano), "Loes valt in" (op de vlucht met een agent aan boord) en "De kampioen van 1994" (een potje SLOOT tegen Wouter zelf).
- Op het vlot: een springstok, de kalender, een ligstoel met een parasol en vijf letters aan een lijn. Wouter zit op het bankje.
- Wie in een opdracht meevaart en wat die roept, staat nu bij de opdracht zelf (`rider` en `chat`).

## Ronde 142: onder zeil

- Een zeiljol in de schuur (9 sterren): geen motor, wel wind. Dwars op de wind gaat hij het hardst, er recht tegenin nauwelijks. De giek hangt naar lij, de wimpel wijst, en jij zit altijd aan de hoge kant.
- Op open water komen vlagen. Stuur de wind in en je krijgt vaart, stuur eraf en je ligt plat. Tussen de huizen merk je er weinig van.
- Bij elke brug en onder bomen gaat de mast vanzelf plat (`zeil.gd`), en daarna weer omhoog.
- De zeilwedstrijd (`wedstrijd.gd`): twee rondes om drie boeien tegen Krullie, Lange en Slof, met een geleende jol. Zij zeilen op dezelfde wind en kruisen ook. Gemeten: recht op de boei af is laatste, om en om is tweede, en wie ook de vlagen pakt wint.
- Twee medailles, een tegel en een nieuwsbericht.

## Ronde 143: de barones, en een kampioen

- Wie de zeilwedstrijd twee keer wint, krijgt de barones tegenover zich, op de plaats van Slof. Zij kruist niet. Zij vaart stug recht tegen de wind in, en niemand zegt het woord motor.
- Bij de start liggen de anderen vóór je, zodat je ziet wat ze doen en er geen zeil voor de camera hangt. Rechtdoor de wind in varen verliest nu altijd (12 metingen).
- SLOOT heeft een zesde tegenstander: Wouter, en vrij is hij beter in vorm dan in het verhaal. Na 14 beurten kost elke plons een letter, ook bij het voordoen: een potje bij Sproet kon anders negen minuten duren.
- De regel bovenin (doel, plek, tijd over) staat op een donker strookje, zodat je hem ook over riet, wolken en zeilen kunt lezen.

## Ronde 144: kale takken

- In de winter zijn de bomen kaal: elk bosje bladeren wordt een takje met sneeuw erop, en een knotwilg krijgt rechte twijgen. Zelfde model, dus geen extra gewicht; er wordt juist minder getekend.
- Op het water drijft in de herfst gevallen blad en in de winter ijsgruis, in plaats van altijd groen kroos.

## Ronde 145: weekend 16, motorvrij

- Het verhaal gaat verder in juni: Loes roept een motorvrij weekend uit. Vier klussen met wat er de laatste rondes bij kwam: de zeilwedstrijd, verstoppertje met de kano, patat bezorgen onder zeil, en 's avonds winnen van de barones en haar "karakter".
- Het vlot krijgt er een hoek bij: een windwijzer van een koekenpan, een buutpaal, een hangmat van een oud zeil en de motor van de barones, met zes bloemen in de cilinders.
- Lukt een wedstrijd niet, dan gaan de anderen bij elke poging iets rustiger varen. Wie vaker laatste wordt, hoeft alleen nog uit te varen.

## Ronde 146: het zeil klappert

- Recht tegen de wind in valt het zeil stil: het klappert heen en weer, met geluid. Zo voel je zonder uitleg dat je schuin moet varen. Daarbuiten bolt het naar de kant waar de wind heen gaat; eerst bolde het de helft van de tijd verkeerd om.
- Foto maken met de telefoon rechtop: verschijnt de balk van de browser, dan schuiven de knoppen mee in plaats van onder de rand te vallen. En het aftelcijfer staat niet meer over de tekst.
- `tests/tijd.gd` meet nu ook de zeilwedstrijd. Die meting vond een fout: begon je meteen na het watergevecht aan iets anders, dan bleef het gevecht half doorlopen. Elk uitje ruimt nu alles op wat er nog liep (`_drop`).

## Ronde 147: Modder, en de eerste minuut

- In een les is het water van jou: geen koeienpont of toerist die dwars door je eerste bochten vaart, en geen vondst op de natuurkaart waarvan de melding achter het leskaartje verdwijnt. Eerst stond er na twee seconden "1000 punten" zonder dat iemand wist waarom.
- **Een hond aan boord** (`hond.gd`, model `hond`): Modder, een kooikerhondje. De eerste keer zit hij in het vrije varen ergens op de kant; vaar je rustig langs, dan springt hij op je boeg en blijft hij. Vaar je hem voorbij, dan rent hij vooruit naar de volgende kant. Oren in de wind, meekijken en blaffen naar wie er langs vaart.
- Gooi je een flesje, dan springt hij erachteraan en zwemt hij terug langs je eigen spoor, dus door de sloten en niet dwars door de tuinen. Medaille "Braaf!".
- Niet in het verhaal, daar is de boeg voor de spullen. In de schuur (Ik, Hond) blijft hij thuis of krijgt hij een andere halsdoek. Is hij niet mee, dan zit hij op het vlot. Proef: `tests/hond.gd`.

## Ronde 148: hij kijkt achterom
- Hang je zelf achter de boot, dan zit Modder op de boeg van de sleepboot, met zijn rug naar het water en zijn ogen op jou. Een hoge sprong of een val is een "WOEF!" waard (`hond.saw`).

## Ronde 149: weekend 17, een hond van niemand
- Juli op het vlot. Vier klussen met Modder: zijn natte pootjes volgen tot je hem op de kant vindt, hem vijf lege flessen van Truus laten ophalen, samen vluchten omdat hij niet is aangelijnd, en 's avonds een wedstrijd tegen de barones. Van haar viel hij drie jaar geleden van boord. Of hij sprong.
- Op het vlot: een hok van een halve roeiboot (daar zit hij als hij niet mee is), een rek vol statiegeld, een riem zonder hond, en zijn portret in olieverf.
- Nieuwe soorten klus in `story.gd`: `hond` (spoor en dan zoeken) en `flesjes` (`_bottles_ahead`). In klussen met `dog` zit hij altijd op de boeg.

## Ronde 150: hij ruikt iets
- Modder ruikt dieren die nog niet op je natuurkaart staan, van zo'n tachtig meter ver (`hond._nose`). Dan houdt hij zijn mond, kijkt die kant op, en zie je in beeld links of rechts en hoe ver. Alleen in het vrije varen, en met rust ertussen.

## Ronde 151: het beestenkoor
- Een nieuw spelletje bij het vuur (`koor.gd`): vier vrienden zijn een eend, een koe, een hond en een schaap. Ze doen een rij voor, jij tikt hem na, en elke keer komt er eentje bij. Rij vijf, acht en elf doe je met je ogen dicht: dan zie je alleen het woord. Omdat het woord er altijd staat, kan het ook met het geluid uit.
- Eén fout mag, daarna is het klaar. Ook om de beurt op één telefoon, en in de hoed van de driekamp. In het verhaal wijst "Tachtig kaarsjes" ernaar. Proef: `tests/koor.gd`.

## Ronde 152: Varen en Spelletjes
- Veertien kaarten op één pagina gaf heel kleine letters met de telefoon liggend. Vrij varen heeft nu twee kanten: Varen (zes) en Spelletjes (acht). Kom je terug, dan sta je weer aan de kant waar je was.

## Ronde 153: weekend 18, Harm is weg
- Augustus op het vlot. Boer Harm gaat voor het eerst sinds 1987 op vakantie en laat zijn beesten bij de neef en zijn vrienden achter. Vier klussen: negen balen hooi uit het water vissen, met de stok over de sloot om het hek te sluiten, eerder bij het vlot zijn dan Berta, en 's avonds het beestenkoor, want zonder Harm slaapt er niemand.
- Op het vlot: een bank van hooi (daar zit Slof nu), een hek dat altijd dicht is met niets eromheen, een melkbus met een kraantje, en een schaap dat niet mee naar huis wil.
- Nieuwe soort klus in `story.gd`: `koor`, bij hetzelfde vuur als `bak`.

## Ronde 154: niet aankijken, die gans
- In het vrije varen staat er af en toe een gans op de kant (`gans.gd`, model `gans`). Vaar je haar voorbij, dan komt ze achter je aan: laag over het water, langs je eigen spoor, en eerst sneller dan jij. Met vol gas raak je haar kwijt (500 punten, medaille "Niet aangekeken"). Vaar je rustig, dan staat ze op je boeg, en ben je de helft van je vaart en een stuk broodje kwijt.
- Zit Modder aan boord, dan durft hij haar soms weg te jagen. Niet 's nachts, niet in een les, het verhaal, een race of een achtervolging.

## Ronde 155: lichter vlot, en kwaken na een lange dag
- Het vlot heeft nu 72 stukken en was het zwaarste model van het spel. Van over het meer blijven de kleine dingen weg uit de grofste versie, en ook uit de schaduw (`vlot.FAINT`): van ver ruim een derde minder driehoeken.
- Na een hele dag varen ligt bij het vuur niet alleen de gitaar klaar; je kunt er ook het beestenkoor doen.

## Ronde 156: je eigen vrienden
- Bij de opties staat nu "Vrienden": tik een vriend aan en geef een eigen naam. Vanaf dan heet Slof overal zo: in het verhaal, de films, de spelletjes, de race en op de foto's.
- Alles gaat door de vertaler van Godot (`namen.gd`), dus het verhaal zelf weet van niets. Zonder eigen namen is er geen vertaler, en kost het niets. De namen staan alleen op de eigen telefoon, en gaan mee in de kopie van je spel.

## Ronde 157: kijk eens omhoog
- 's Avonds en in de herfst hangt er een zwerm spreeuwen boven het water (`lucht.gd`): 700 vogels in één tekenopdracht, bewogen door de videokaart. Vaar eronderdoor (300 punten) en ze strijken verderop neer.
- Op de meren komt af en toe een luchtballon zakken tot de mand het water raakt. Ben je er op tijd bij, dan tik je hem aan (400 punten). Vaar je er vlak onder, dan trekken ze hun voeten op. Twee medailles erbij.

## Ronde 158: weekend 19, oma wil omhoog
- September. Oma is tachtig en wil het dorp een keer van boven zien, en de barones heeft een ballon uit de aanbieding. Vier klussen: zes drijvende gasflessen opvissen, oma haar vergeten spullen aangeven telkens als de mand even het water raakt, vijf keer onder de spreeuwen door om ze weg te krijgen, en 's avonds de weggewaaide ballon aan een touw naar huis slepen.
- Aan het touw mag je niet te hard: rustig blijft het heel, vol gas en het glipt uit je handen. Dan waait oma een stukje verder.
- Drie nieuwe soorten klus in `lucht.gd` (`mand`, `zwerm`, `touw`), zodat wat er in het vrije varen boven je hangt ook in het verhaal terugkomt.
- Op het vlot: een mandstoel (daar zit oma nu), een verrekijker, een flat voor spreeuwen en een windzak. Niemand zit meer op twee plekken tegelijk.

## Ronde 159: zelf de lucht in
- Een luchtballon over het echte dorp (`mand.gd`), bij Vrij varen, of door in te stappen als je op de Wijde een mand hebt aangetikt. Sturen kan niet: hoog waait het naar rechts, laag naar links. Je duim is het vuur. Onder je liggen je vrienden in de vaart, elk met een pijl erboven, en de ring laat zien waar je broodje nu zou neerkomen. Van hoog raak gooien geeft meer punten; midden op schoot nog meer.
- De weg volgt de vaart door het dorp, maar slingert er elke keer anders overheen, dus je moet echt sturen. Halverwege komt er een foto in het album. Eén medaille: 25 broodjes.
- Van boven is de nevel dunner, zodat je het hele dorp ziet liggen.
- Ballon en spreeuwen worden al getekend terwijl je op de start wacht (`lucht.warm`): de eerste zwerm kost dan geen hapering.

## Ronde 160: draaien aan het eind
- Draaide je je telefoon terwijl het eindscherm van een spelletje openstond, dan vielen "Nog eens" en "Weer varen" buiten beeld en zat je vast. Alle tien de spelletjes zetten hun knoppen nu opnieuw neer (`main._ends`).

## Ronde 161: ook boven Giethoorn
- De luchtballon vaart nu over alle vijf dorpen, telkens over de strook waar de meeste huizen aan het water staan (`mand.FROM`), met een eigen record per dorp. Instappen kan overal waar een ballon het water raakt.
- De ballon zit ook in de hoed van de driekamp, om de beurt op één telefoon. Dan is de weg voor iedereen dezelfde.

## Ronde 162: lichtere wandelaars
- De mensen op de kant waren in Giethoorn een kwart van alles wat er getekend werd, want ze hadden op 180 meter nog al hun knoopjes. Voorbij de 40 meter krijgen ze nu een vorm met een kwart van de driehoeken, zonder schaduw (`figures/tourist_lods.gd`, `people._part`). Midden in Giethoorn scheelt dat 13 procent van het hele beeld.

## Ronde 163: spreeuwen om je mand
- Bij de avondvlucht hangt de zwerm spreeuwen boven het dorp, een eind naar links of rechts van je weg. Stuur je erdoorheen, dan stuiven ze uiteen: 75 punten, één keer per vlucht. Om de beurt vlieg je overdag, dus daar verandert niets.
- Op de echte site geprobeerd: een heel kort tikje bij "Hou vast" telde niet, omdat het al voorbij was voor het spel keek. Nu wel. En achter het startscherm ligt geen sneeuw meer als je net uit de winter komt.

## Ronde 164: wie ligt daar beneden?
- Boven de bootjes onder de ballon staat nu wie er wacht, en een broodje is bezorgd bij Slof in plaats van zomaar bezorgd. Heb je je vrienden een eigen naam gegeven, dan staat die er.

## Ronde 165: de avondvlucht telt mee
- Met de ballon door de spreeuwen telt nu ook voor de medaille "Onder de zwerm", en in het nieuws staat dat je soms 's avonds vliegt.
- De visproef kreeg meer worpen: de zeldzame meerval beet eens in de honderd keer niet, en dan leek er iets stuk.

## Ronde 166: de oever in het water
- Het water spiegelt nu echt wat er op de kant staat: huizen, riet, bruggen, verlichte ramen en de lucht. De kaart weet hoe ver de oever is in de richting waarin het licht terugkaatst, en op dat punt wordt het beeld van het scherm gelezen (`world.gd`, MIRROR). Dat kost een kopie van het beeld. Daarom laat een tragere telefoon dit als eerste los (`main.STEPS`, `world.mirror`).

## Ronde 167: zon en schaduw
- De zon doet nu het meeste en de lucht de rest. Daken hebben een zonkant, bomen een schaduw, en schaduwkanten zijn koeler. In de sneeuw minder, anders brandt het uit.
- Geteerd hout is verweerd: grijze strepen, een lichte rand per plank, groen onderaan. En muren worden bij de grond donkerder, zodat een huis op het gras staat.

## Ronde 168: de oever loopt af
- Langs het riet is het water helder: je ziet de bodem weglopen, bruin van het veen, zonder harde rand (`world.gd`, SHALLOW). Kattenstaarten zijn aren van bloemkransen in plaats van twee roze vlakken. Bomen hebben schors met groeven (`blender/schors.py`) in plaats van blokjes.
- Wie de link doorstuurt ziet nu een plaatje met naam en omschrijving (`shell.html`, `start/delen.jpg`).

## Ronde 169: van dichtbij
- Hagen, struiken en appelbomen hebben dichtbij echte blaadjes in twee lagen, elk blad met een eigen draai en tint (`world.gd`, `leaflet`). Verderop gaat dat over in de rustige kleur van eerst.
- Het gras heeft pollen, ook de strook achter de beschoeiing. Het matje van de schipper bestaat uit vijftien lokken die uitwaaieren (`make_person.py`, `locks`).
- Lichte kleuren lopen zacht uit in plaats van hard af te kappen (`tonemap_white`).
- **Borden met een eigen naam:** `?bord=Naam` achter het adres zet langs de ronde borden met die naam (`bord.gd`). Bedoeld om een ondernemer te laten zien hoe die in het spel zou staan. Er wordt niets bewaard, en zonder die toevoeging staat er niets.

## Ronde 170: riet, regen en bloesem
- Rietpluimen dichtbij zijn negen dunne slierten in plaats van een vlak (`plants.gd`, `_plume`).
- Bloesem bestaat uit spikkels met takjes ertussen, recht op de kroon geprojecteerd, zowel ver weg als op de appelbomen (`world.gd`, BLOSSOM). In de regen glimmen steen en asfalt, gras niet meer.
- Wat je alleen van dichtbij ziet (pollen, blaadjes) gaat op een trage telefoon uit, samen met de spiegeling (`near_by`).
- De klus "Ruimte!" geeft wat meer tijd. De plaatjes in het menu zijn opnieuw gemaakt met het nieuwe licht.
- `tests/trailer.gd` filmt scènes uit het spel en `blender/trailer.sh` plakt ze aan elkaar, liggend of staand.

## Ronde 171: rimpels, rijp en gezichten
- Dichtbij trekt de wind fijne, langgerekte rimpels over het water, dwars op de grote golven (`world.gd`, WATER, `fine`). Een trage telefoon laat ze los, samen met de spiegeling.
- Verre bomen hebben een ronde kroon in plaats van een punt (een rij leek op bergen), en hun blad wordt recht op de kroon geprojecteerd in plaats van uitgesmeerd (FAR, `_crown`).
- De wakeboardschans heeft verweerde verf met krassen waar de boten eroverheen gaan (`make_models.py`, `tex_wake`). Riet draagt in de winter rijp in plaats van spierwitte sneeuw, en de pluimen zijn fijner.
- Bij laagstaande zon krijgen mensen wat licht terug van het water, anders zie je alleen zwarte vormen (`low_sun`).

## Ronde 172: horizon en schuur
- De overkant van de plas heeft losse boomkronen, elk met een eigen hoogte en tint, en vervaagt met de afstand (`shore.gd`, `crown`). Hij loopt nu rond zonder gat bij de uitvaart naar het dorp.
- Rond de schuren ligt gras met pollen in plaats van een effen groen vlak, en asfalt bij de winkels (`workshop.gd`, YARD). De botenschuur heeft een rieten dak met bundels. Het naambord van de watersportwinkel zat half achter de dakrand.
- Kleding heeft van dichtbij echte plooien waar het licht overheen speelt: van de oksel naar het midden, rond de arm en bij de knie (`person.gd`).
- Blote ruggen hebben een ruggengraat en schouderbladen. De hond draait zijn kop altijd langs voren: hij kon hem achterlangs draaien, als een uil (`hond.gd`).
- De trailer heeft een storm op de plas en een kerstnacht in plaats van gewone winter.

## Ronde 173: hele golven
- Het water met spiegeling telde als doorzichtig, waardoor de achterkant van een golf in de storm over zijn eigen top heen werd getekend (rechte happen uit de golven, sinds ronde 166). Het schrijft nu zijn diepte weg (`world.gd`, WATER), en het grove watervlak duikt onder het fijne.
- De parkeerplaats aan de vaart in Belt was een leeg veld. Er staan nu zes stationwagens in eigen kleuren, twee met een lege trailer, en er zijn vakken (`parkeer.gd`, dezelfde auto als op de trailerhelling). Asfalt is grijs in plaats van bruin.
- Gevels in de schaduw krijgen licht van de lucht en het water: bakstenen blijven daar rood in plaats van zwart (`world.gd`, VILLAGE).
- Wandelaars en toeristen zwaaien met een echte hand: palm, vier vingers en een duim in plaats van een bol (`mapdata/people.py`, `hand`). Hun jas heeft zachte plooien, een rits en een zoom, en in avondlicht houden ze vorm (`people.gd`).
- Van bovenaf (luchtballon) zweefde de horizonlijn van ronde 172 als een ring boven het meer. Hij zakt nu weg terwijl je stijgt (`shore.gd`, `low_`).

## Ronde 174: samen in de mand
- In de luchtballon staan jij en Bolle in plaats van twee pionnen: jij aan de brander, Bolle gooit de broodjes, wijst en juicht. De mand is gevlochten en een broodje is een stokbrood met inkepingen (`mand.gd`, `ballon` in make_models.py).
- Het erf bij de trailerhelling is grind met mos en wielsporen in plaats van een kale zandvlakte (`helling.gd`, YARD). Er stond een koe half in beeld bij de barbecue; koeien blijven nu twaalf meter van een vuur (`world.gd`, `camp`). De donkere rand om uitlegteksten verdwijnt samen met de tekst.

## Ronde 175: een kaart voor in de groepsapp
- In het filmpje van Weerman Wim zie je de boot weer: de camera zit dichterbij en hoger boven de golven (`scene.gd`).
- Een foto uit het album delen geeft geen kale foto meer, maar een staande kaart van 1080 bij 1350: de afdruk met onderschrift en datum, de naam van het spel en het adres waar je hem speelt (`album.gd`, `card`). Het adres komt uit de adresbalk en klopt dus vanzelf na een verhuizing. In het album zelf verandert niets.
- Zonlicht kaatst van het water terug: het danst onder bruggen en op de planken langs de sloot (`world.gd`, VILLAGE). De onderkant van een brug was pikzwart.
- Onder de beschoeiing groeide felgroen gras tot in het water. Dat is nu natte aarde (`world.gd`, GROUND, `under`).
- Gras vlakbij leek gebreid, omdat het patroon zich elke dertien centimeter herhaalde. Twee gedraaide lagen, scheef getrokken, breken dat open.
- Winter: de sneeuw was overal even wit. Nu ligt hij in duintjes met een zonkant en een blauwe kant, en vlakbij glinstert hij (`world.gd`, GROUND). IJsschotsen zijn troebel, met barsten en stuifsneeuw (`ijs.gd`, ICE), en sneeuwpoppen hebben deuken (`winter.gd`, PACKED). Een lampje vlak voor de camera verblindt niet meer.
- De lampjes in de kerstbomen langs de vaart waren uit sinds de modellen tot één materiaal zijn samengevoegd. Ze branden weer, en `tests/ijs.gd` let daar nu op.

## Ronde 176: limonade in de krat
- Bij de opties staat "In de krat: Bier of Limonade". Met limonade zegt niemand meer bier, zijn de flesjes oranje, blijven de twee liedjes over bier van de radio en staan er geen bierige bootnamen in de lijst. Voor een school of het Nationaal Park gaat het vanzelf met `?limonade` achter het adres, zonder iets te bewaren (`namen.gd`, `SWEET`). De test zoekt alle teksten in het spel na op wat er nog over is.
- Alle plaatjes op de tegels van het beginscherm, de banen en de achtervolgingen zijn opnieuw uit het spel gemaakt (`tests/ui_art.gd -- cards`, `baan_art.gd`, `jacht_art.gd`), met het water, het gras en de huizen van nu.
- **Een hapering die er altijd al zat.** In de luchtballon was elke meting het onrustigst, steeds om de acht beelden. Je boot ligt dan stil, en het spel dacht dus dat niemand het zou merken als het stemmen en politieboten ging klaarzetten: tot 45 ms per keer op een drukke computer. Bij alle spelletjes waar je uit de boot bent, op het vlot en in een filmpje wacht dat nu. Het zwaarste beeld van een hele vlucht: 2,4 ms.

## Ronde 177: een zoeklicht dat licht geeft
- De zoekstraal van de helikopter was een glazen kegel met harde randen, overdag even fel als 's nachts. Nu een bundel: het felst bij de lamp, zonder rand, met stofjes, en op het water dansende draden licht. Overdag zie je hem nauwelijks, 's nachts des te meer.
- De stapelwolken langs de einder waren vlak wit met losse harde snippers erboven. Ze hebben nu een gesloten omtrek en bolle koppen: elke bol een kant in de zon en een plooi ernaast. De hoge bewolking kreeg ook een licht- en een schaduwkant.
- **De bomen.** Elke tak met blad had zijn eigen vaste lichtkant, dus een kruin was een bos oplichtende scherven, met blaadjes zo groot als een voetbal. Het licht loopt nu om de hele kruin heen, binnenin is het schemerig, en er zitten twee keer zoveel blaadjes van half formaat aan. Zelfde aantal driehoeken.
- **Iedereen lijkt op zijn tekening.** `person.gd` heeft een garderobe per hoofdpersoon (`WHO`): Geert met schipperspet, ruitjeshemd en tuinbroek, Truus met rode krullen en een schort, Wouter met snor, Loes in een oranje hesje, Gijs met strohoed, vest en strik, Sproet in een bloemetjeshemd, Lange in strepen, de barones met gouden knopen. In het verhaal, de politiedienst, de wedstrijden en op het vlot dragen ze nu overal hetzelfde; de barones en Loes voeren soms nog rond als een willekeurige man.

## Ronde 178: dezelfde vrienden, nat en droog
- Sproet, Lange, Krullie en Slof achter de boot en aan boord hebben nu hetzelfde haar, dezelfde huid en dezelfde kleuren als in het verhaal en op hun tekening.
- Wie limonade kiest, ziet nu ook oranje flesjes in het krat (`crate.gd`), meteen als je de optie omzet.
- De knotwilg heeft echte wilgentakken: lang, dun, elk een eigen lengte en puntig. Eerst waren het rechte lappen blad.
- Het licht van je boeglamp sterft zacht weg op het water; op de wijde was het een plas met een harde rand.
- Hengelaars staan naast hun kruk als ze boos opspringen (eerst erin), en de kruk heeft kruispoten.
- **Winterbomen met echte twijgen.** De takken werden een kwartslag gedraaid getekend, als losse streepjes in de lucht. Nu loopt elke twijg van de stam af, bij wilg en els. In de lente krijgt de wilg geen witte bloesem meer.
- Bloesembomen in de lente zijn helder wit en roze met jong groen ertussen; aan de schaduwkant waren ze grauw.
- Waterlelies hebben ronde bladen met nerven, een inkeping en een roodbruin randje (waren achthoeken), en dat met twee derde minder driehoeken.
- Alle plaatjes op de tegels opnieuw gemaakt, met de nieuwe bomen en kleren. `blender/clip.sh` maakt losse filmpjes van één grap.
- Nieuw plaatje bij de gedeelde link: avond, knotwilg, ophaalbrug, kabouters en een badeend.

## Ronde 179: hout is hout en stro is stro
- Schansen, feestvlotten, de snackbar, molens, de verhuisschuit, de tjalk en jullie eigen vlot hadden gladde kleurvlakken. `World.GRAIN` geeft ze nu nerf op bruin hout, stro op hooi en riet, en slijtage op verf. Op kleur, dus de modellen en de download blijven even groot.
- Bomen op middenafstand hebben een rafelige bladrand en rond licht; het waren hoekige ballonnen.
- In de winter ligt er sneeuw op vlotten, schansen en molens, en je boeglamp schijnt erop.
- Appelbomen vangen licht in de kroon in plaats van bijna zwart te zijn.

## Ronde 180: oude balken en echte plassen
- Balken en palen onder bruggen en steigers zijn verweerd eiken met nerf, groen vlak boven het water; het waren zwarte vlakken.
- Regenplassen liggen alleen nog in de lage plekken, met een vochtige rand. Eerst leek een pad in de storm op een koeienhuid.
- De losse blaadjes van een appelboom zijn niet meer feller dan de boom zelf.
- Onbekenden op andere boten, vissers en zeilers dragen strepen, ruiten en bloemen in plaats van allemaal een effen shirt (`Person.shirt`).

## Ronde 181: minder werk voor de telefoon
- De schaduw was de grootste kostenpost: 27% van de driehoeken en 38% van de tekenopdrachten in het dorp. Heggen en appelbomen verder dan 44 meter werpen er geen meer; daar vervaagt de schaduw al.
- De polsstokspringbaan bestond uit 29 losse delen en is nu één stuk, plus de stok.
- 37 modellen (snackbar, molens, schansen, tjalk) hebben nu versimpelde versies voor op afstand. De snackbar werd altijd met 26.648 driehoeken getekend, ook als stip aan de horizon.
- Gemeten in het dorp: 468 naar 415 tekenopdrachten op de drukste plek, in totaal 4 tot 11% minder in Belt-Schutsloot.
- De zeilvloot kwam in één beeld het water op, een hapering van ruim 22 ms (en op een telefoon een veelvoud). Nu één boot per beeld, en de modellen van andere boten, surfers en vliegers liggen klaar (`klaar.gd`): 5 ms.

## Ronde 182
- Versimpelde versies alleen nog voor wat je echt van ver ziet (snackbar, molens, schansen, pont, kerktoren). Dat scheelt ongeveer een halve MB in de download.
- Winter klopt nu ook in de tuinen: appelbomen zijn berijpte takken (ze stonden nog groen in de sneeuw), en op heggen en potstruiken ligt sneeuw.

## Ronde 183
- De luchtballon heeft een echte brander: een open bus met koperen spiraal, gasflessen met slang, zandzakken aan de mand en een vlam die blauw begint, wit gloeit en oranje lekt. Het was een witte capsule.
- Fotokalender ("Sst, Wouter" en Truus): joeg je alle dieren van één soort weg, dan kwam er nooit meer een terug, verdween de pijl en kon je de opdracht niet afmaken (2 op de 10 ritten van de testspeler). Nu wijst de pijl naar waar ze zaten, en komen ze na twintig stille tellen terug als je niet kijkt. De oorzaak zat dieper: je zag een dier pas op 22 meter en op 16 meter schrok het al. Nu krijg je op tijd "Sst! Verderop zit een roerdomp. Gas los", en kijkt het dier eerst even op voor het vlucht. 24 van 24 ritten slagen, in twee minuten in plaats van vier.
- Nat riet glimt niet meer als sneeuw in de storm.

## Ronde 185
- Herfst tot in de tuinen: appelbomen geel of roest met de appels er nog in, heggen dof olijfgroen.
- Mist is mist: de hemel loopt over in het land, wolken nog maar een zweem.

## Ronde 186
- De sneeuwpoppen hadden vlekken als een koe: de deuken in de sneeuw waren veel te diep. Nu egaal aangeklopt.

## Ronde 187: wandelaars lopen weer
- Sinds ronde 41 werd van wie al in beeld stond alleen de plek bijgewerkt: wandelaars en fietsers gleden over het pad, en een vuist ging pas omhoog als ze even uit beeld waren geweest. Nu lopen ze door; `wandelaars.gd` bewaakt het (faalt op de oude versie).
- Wie stilstaat, zet de voeten naast elkaar.
- Hun schaduw komt van de lichte versie: in Giethoorn 28.000 driehoeken minder.

## Ronde 188: water dat op water lijkt
- De helling van elk golfje stond op één as omgekeerd (groen in de golfkaart wijst omhoog in het plaatje, tegen z in). Voer je schuin over de kaart, dan smeerde het water uit in strepen naar je toe. Nu liggen de golfjes dwars op je blik, met twee kruisende richtingen. Kost niets extra: alleen een min-teken.
- Overdag kaatst open water het blauw van hogerop terug in plaats van de crèmekleurige rand van de lucht, en schijnt de zon door de zijde van een golfje.
- Gras is niet meer gifgroen: vlekken stro en klaver, minder hard contrast, ook op de strook achter de beschoeiing.
- De planken van het fierljeppen zijn verweerd hout; het was mahonie.
- Riet vlak voor de camera duikt weg, zodat je je boot blijft zien.
- `prizes.gd` faalde op dagen waarop de echte dagklus al eerder in de test gedaan was (zoals 28 december); de wachtrij wordt nu eerst geleegd.

## Ronde 189: lichter riet, vrije teksten
- Riet kostte op de drukste plekken een vijfde van het hele beeld. Dichtbij staat het nu in kwart-vakken (wat naast of achter je staat valt weg), alleen het dichtste kwart heeft alle sprietjes in de pluim, daarna een derde ervan, drie keer zo breed, uit dezelfde halmen. Vlak na de start in Belt van 616.000 naar 519.000 driehoeken, rietvaart in Giethoorn van 607.000 naar 477.000. Gras op afstand heeft rechte halmen.
- Roepteksten blijven onder de grote tekst in het midden.
- Losse schansen zijn van verweerd hout.

## Ronde 190: het kerkje, wolken met krullen en schuim in de storm

- **Het kerkje van Belt-Schutsloot** was kapot: in het 3D-register zitten losse stukken dak in de lucht, vlak bij het begin van de route. `mapdata/kerk.py` haalt dat gebouw uit het dorp en zet er een neer met dezelfde plattegrond en hoogte, naar de luchtfoto: schip, zijbeuk, portaal en een wit klokkentorentje, met glas in lood. Draaien na `village.py`, met de python van Blender. De andere gebouwen met veel losse binnenwanden langs de routes zijn nagekeken en in orde.
- **Wolken** met gekrulde, scherpere randen: rechtop op een telefoon is de helft van het beeld lucht.
- **Bomen:** bladgroepen die je precies van opzij ziet, werden lange groene sprieten. Die blijven nu weg; er zit genoeg blad achter.
- **Storm:** witte koppen van gescheurd schuim op de golven, in plaats van egale lichte vlekken. Natte brugdekken glimmen minder.
- **Trucs achter de boot:** de naam van de vorige truc maakt plaats voor de meetring, en de tekst ernaast is duidelijker.

## Ronde 191: half zoveel rekenwerk per beeld, een echte brugbel

- **Hoekpunten delen:** de dorpen, tuinplanten, wandelaars en alle in het spel gebouwde planten bewaarden elk hoekpunt drie tot zes keer. `mapdata/bundel.py` (de laatste stap na `village.py` en `kerk.py`) laat driehoeken hun hoekpunten delen, `Map.mesh()` leest dat. Per beeld van 956.000 naar 513.000 hoekpunten in Belt-Schutsloot, 892.000 naar 467.000 in Kalenberg en 559.000 naar 301.000 in Zwartsluis, met precies hetzelfde beeld. Uitgepakt gaat Zwartsluis van 83 naar 57 MB geheugen, en alle kaarten zijn ook als download kleiner. `quality.gd` bewaakt het.
- **De bel bij de brug** zag eruit als een lampenkap: nu een bronzen scheepsbel met een touwtje, aan een arm met een schoor.
- **'s Nachts** gloeien hortensia's en heggen niet meer in felle kleuren.

## Ronde 192: wit schroefwater

- **Kielzog:** vlak achter de schroef is het water nu wit en vol belletjes, en het valt verderop uiteen in draden. Op open water is het minder bruin.
- **"Ruimte!"** (rakelings langs vijf zeilboten) krijgt 170 in plaats van 130 seconden: de tijd die je kwijt bent hangt af van waar de zeilers toevallig varen, en dat was soms te krap.

## Ronde 193: klinkers in het dorp, nieuwe plaatjes in het menu

- **Klinkers:** straten en parkeerplaatsen waren egaal grijs asfalt. Nu liggen er klinkers in keperverband, met mos langs de rand. Verderop blijft alleen de kleur over, zodat het beeld rustig is.
- **Taluds bij de bruggen** leken op een geschoren heg. Nu is het ruig gras dat langs de helling hangt.
- **Plaatjes op de kaarten** van races, achtervolgingen en vrij varen zijn opnieuw gemaakt, met het water en de lucht van nu.
- **Wachtrij voor de proef:** alle tests en klussen draaien nu in één rij (13 tegelijk). Dezelfde 140 en 146, in 7 in plaats van 17 minuten.

## Ronde 194: sneeuw op het feestvlot en een hint die wijkt

- **Sneeuw op vloeren, luifels en rieten daken** lag in harde witte vlekken op oranje hout, als een koeienvel. Nu is het een sluier: hier dun, daar dikker, met de planken er nog doorheen.
- **"Beide duimen tegelijk"** stond onder de knop "Bommetje doen!". De hint wijkt nu voor elke grote knop in het midden.
- **Minder tekenopdrachten:** verre heggen, hekjes, walkanten en bomen stonden in tientallen kleine vakken, en elk vak is een opdracht aan de videokaart. Daar is een telefoon in de browser juist traag in. Nu staan ze in grote vakken en verdwijnt elk stuk vanzelf zodra de gedetailleerde versie verschijnt. In het dorp 413 → 358 opdrachten, elders 10 tot 14% minder, met hetzelfde beeld.
- **Letters op borden** hadden een eigen kortere grens die later overal weer op 130 meter werd gezet. Die blijft nu staan.

## Ronde 195: de kano legt zichzelf uit

- **Aanwijzingen in de kano:** daar stonden "flauwe bocht", "scherpe bocht" en "Beide duimen tegelijk: springen", terwijl je er om en om tikt. Nu staat er links en rechts een groot vlak met "tik links" en "tik rechts", en eronder "Om en om, op de maat". De gasknop zegt er "Stevig" in plaats van "Vol gas".
- **Appelbomen:** dat waren bollen met een bladplaatje en losse felle blaadjes. Nu hebben ze een kroon van echte twijgen, net als de grote bomen, met takken erin (`blender/appelboom.py`). Bloesem in de lente, vuur in de herfst, kaal met sneeuw in de winter, en dan ook geen appels. De boom is lichter dan de oude (de helft minder hoekpunten) en blijft op elke afstand dezelfde: geen overgang meer op 44 meter.
- **Rietschoven op het land:** leken van planken. Nu zijn het dertien bossen riet tegen elkaar, halm voor halm getekend, met een touw erom en pluimen erboven (`blender/rietschoof.py`). Ook iets lichter dan het oude model.

## Ronde 196: de was hangt buiten

- **Waslijnen:** daar hingen gladde lappen. Nu een geruit overhemd (aan de zoom, zoals het hoort), de onderbroek van oma met stippen, sokken met strepen, een spijkerbroek, een rode lange onderbroek, een handdoek en een laken, met knijpers. Alles beweegt in de wind, harder als het regent (`blender/waslijn.py`).
- **Boten aan de kant:** het waren drie dezelfde dozen met een vlak zeil. Nu een roeiboot met riemen en een touwtje, een sloep onder een verschoten zeil en een geteerde rietpunter, soms vol met bossen riet. Elke romp en elk zeil heeft een eigen kleur, de motoren hebben vorm, en ze dobberen (`blender/ligplaats.py`). Een kwart minder hoekpunten dan eerst.

## Ronde 197: bomen in de verte

- **Verre bomen:** vanaf 80 meter werd elke boom een donkere, rafelige klont, terwijl de bomen dichtbij licht en vol blad zijn. Nu staat daar een foto van diezelfde boom (elzen en wilgen, van twee kanten, met blad en kaal) op een vlak dat naar je toe draait, met het licht om de kroon heen berekend. Kleur, herfst, bloesem en sneeuw zijn gelijk aan dichtbij. Twee driehoeken per boom in plaats van negentig, en drie tekenlagen worden er een (`blender/bomenfoto.gd` en `.py`).

## Ronde 198: gras van sprietjes

- **Gras:** van dichtbij krulde het als wormpjes, omdat het uit vervormde ruis bestond. Nu liggen er echte sprietjes, een geschilderd plaatje van 512 punten dat naadloos doorloopt (`blender/gras.py`), in twee lagen door elkaar zodat je geen patroon ziet. Ook op het randje achter de beschoeiing.
- **Heggen:** kleinere blaadjes die elk hun eigen licht vangen, jonge scheuten bovenin, donker aan de voet, en lange zachte golven in de kleur.

## Ronde 199: zachte weerschijn

- **Weerschijn van het water:** onder een dakrand kronkelden scherpe, lichtgevende draden. Hoe hoger boven het water, hoe breder en zachter het licht nu is; vlak boven het water blijft het een helder netje.
- **Brugpalen:** de houtnerf liep dwars over de staande palen; nu loopt hij bij elke balk in de lengte.

## Ronde 200: de overkant hoort erbij

- **Verre oever (`shore.gd`):** de bomenrand aan de horizon was veel donkerder dan de echte bomen ernaast. Hij heeft nu dezelfde kleur zon op de blaadjes, ook 's avonds, en verkleurt in de herfst mee.
- **Verstoppertje:** de struik van Lange was een stapel gladde ballen en de hooiberg van Sproet een toren van potten. Het zijn nu een echte struik van blaadjes en echte rietschoven, met ogen erin.
- **Gras in de verte:** minder oranje vegen; de gele en groene plekken zie je vooral dichtbij.
- **Gemaaid rietland:** de bruine en groene vlekken gaan zacht in elkaar over in plaats van als een camouflagepak.
- **Plaatjes in het menu:** steekspel, verstoppertje, fierljeppen, luchtballon, vlot en zeilwedstrijd opnieuw gefotografeerd, met de bomen, het gras en de lucht van nu.

## Ronde 201: koeien, dieren en ansichtkaarten

- **Koeien op de pont en Berta:** de zwarte vlekken volgden de vierkantjes van het model. De hoekpunten schuiven nu naar de rand van de vlek (`make_models.py` `patches`), dus ronde vlekken.
- **Dieren:** waar twee kleuren elkaar raken liep de rand in zaagtandjes. Die wordt nu strak getrokken (`even`, voor alles wat door `melt` gaat). De ooievaar heeft zwarte vleugelveren, de grote vuurvlinder echte ronde vleugels, en vacht en veren glimmen niet meer als plastic.
- **Diepe kleuren tegen de zon in:** elk model kreeg standaard zoveel glans dat de kleuren tegen het licht in een bleek waas werden. Bij het inlezen (`tests/import_mat.gd`, dus zonder werk voor de telefoon) krijgen verf en hout nu weinig glans, vacht en veren bijna niets, en houden metaal en glas alles.
- **Reisplaatjes:** alle vijf de dorpen opnieuw gefotografeerd vanuit de boot.

## Ronde 202: Bolle krijgt een gezicht
- **Bolle** was de enige vriend zonder tekening (alleen een letter B). Nu heeft hij er drie, in de stijl van de anderen (`game/ui/figuren/bolle_*.webp`), een eigen stem, drie gesprekjes op het vlot (na weekend 19), en in het spel de kleren van zijn tekening: een open hemd vol palmbladeren (`person.gd`, print 12).
- **Watervogels zwemmen nergens meer doorheen:** zeventien groepjes lagen in een omgevallen boom of schans, en dan stond er op je dierenfoto alleen hout. Ze schuiven nu een stukje op (`birds.gd` `_free`).
- **Alle menuplaatjes** (banen, achtervolgingen, vrij varen, kampvuur, foto's) zijn opnieuw gemaakt, met de diepe kleuren van ronde 201.

## Ronde 203: weekend 20, Bolle komt aandrijven
- Eind september. Bolle zou in mei komen, en is ook in mei vertrokken: op een band, met de stroom mee. Vier opdrachten met spelsoorten die er al waren: zeshonderd meter op sleeptouw, zes koelboxen opvissen, een watergevecht terwijl hij zijn koffie drinkt, en 's avonds een bommetje.
- Op het vlot: zijn band als stoel (daar hangt hij in), drie koelboxen, een ton waterballonnen en een opblaaspalm (`bouwsel.glb`).
- **Mensen op het vlot verdwenen van dichtbij.** Ze hingen aan het midden van het vlot, en zodra dat uit beeld was, was iedereen weg: oma, Slof, Wouter, de barones. Nu zit iedereen op zijn eigen plek (`vlot.gd` `_act`), met zijn gezicht de goede kant op. Gijs en Riet zitten eindelijk ook aan de lange tafel, en Sjaak achter zijn eigen piano.
- **Riet van dichtbij:** slankere stelen, bladeren die buigen, en een natte donkere voet waar ze uit het water komen (`plants.gd`).
- **Boot op het gras bij het kampvuur.** Op één plek in het dorp buigt de oever weg en lag de boot 6,5 meter op het land (`vuur.gd` `pier`). Nu zoekt hij het dichtstbijzijnde water; `tests/vuur.gd` loopt alle 129 plekken na.

## Ronde 204: het frietbord
- De schans van Rinus was een vlakke rode plaat met losse gele streepjes: de puntzak stond binnenstebuiten en was dus onzichtbaar. Nu zeven planken met afgebladderde verf, een gele lijst met lampjes (een paar stuk), een blauw-witte puntzak met mayonaise, en letters met een schaduw (`schans_bord` in `make_models.py`).
- **De kerstboom** was een stapel gladde kappen; nu twaalf kransen van echte takken met naaldpunten, sneeuw op de rug, lampjes aan de punten en een ster die je van alle kanten ziet (`kerstboom`).
- **Fuiken:** tussen de palen hing een dichte bruine balk. Nu een doorhangend net met mazen en kurken, per fuik één stuk (`life.gd` `NET`), en palen met een natte voet.

## Ronde 205: boeien, speeltuin en maanlicht
- **Vaarwegboeien** waren gladde flessen. Nu een drijver met rubberring en algenrand, een open kooi met kleurplaten, hijsogen en een nummer (rood even, groen oneven, zoals het hoort), en bovenop een blok of een kegel.
- **De speeltuin** in het dorp: het zand was wit uitgebeten en alles was van dunne buis. Nu bol zand binnen een rand van paaltjes, een houten schommel, een wipwap en een zandkasteel.
- **Nacht:** meer maanlicht. Het deel van het beeld dat bijna zwart is, is gehalveerd; op een telefoon zag je de oever niet.
- Het meetscript voor de tekentijd mat stiekem altijd Belt-Schutsloot. Nu echt de gevraagde plek en het gevraagde weer.

## Ronde 206: hout en steen langs het water
- **Houtnerf op palen** liep dwars, als een veer. De houtverf (`GRAIN`) ziet nu zelf of iets een ronde staande paal is en laat de nerf dan omhoog lopen: meerpalen, fuikpalen, steigers, vlot.
- **Voet van gestapelde stenen** onder het groene talud van de bruggen, met algen bij de waterlijn. Het gras liep eerst gewoon door tot onder water.
- Alle menuplaatjes opnieuw, met het nieuwe maanlicht, de netten en het hout.

## Ronde 207: weg met het stotteren
- **Oorzaak:** elk materiaal wordt door de telefoon uitgerekend op het moment dat het voor het eerst in beeld komt. Elke ronde bracht nieuwe materialen, dus elke ronde meer hapers. De gemiddelden bleven gelijk; daarom viel het in de metingen niet op.
- **Verf vooraf** (`klaar.gd`): alle soorten verf, letters, netten en boten worden achter het laadscherm een keer getekend, als stipje. Wat bij een ander jaargetijde of spel hoort, komt na de start een voor een, en op een traag apparaat pas als het in beeld komt.
- **Een recept, een keer:** `World.mix_` bewaart elke shader. Eerst maakte elke boot met een golf zijn eigen exemplaar.
- **Lichtere dorpsverf** (`World.only`): koeien, boten, bomen en oevers dragen niet langer de hele verf van de huizen mee.
- **Meten:** voortaan ook de langste beelden en het aantal hapers, in een echte browser zonder voorraad, met een schipper die een vaste ronde vaart. Nieuwe test `verf.gd`.
