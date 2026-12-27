extends Node3D
## From tourist to local in twelve jobs, five more in the snow, four with the cap of the police, four around the regatta, four around a drowned village and four around a cow five in a storm five in Giethoorn, five with your grandmother, four with your own friends four at the lock of Zwartsluis and four in the reed of Kalenberg. What happens in each job stands in JOBS; the rest of this file plays them.

const Look = preload("res://scripts/look.gd")
const Cake = preload("res://scripts/taart.gd")
const Feest = preload("res://scripts/feest.gd")
const Lampion = preload("res://scripts/lampion.gd")
## Where on the lap the barbecue is lit.
const HEARTH := 90
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Rival = preload("res://scripts/rival.gd")
const Zomer = preload("res://scripts/zomer.gd")
const NAMES := {"geert": "Ome Geert", "truus": "Truus van De Natte Bever", "rinus": "Rinus Reuring", "wouter": "Brigadier Wouter", "siem": "Siem Fuik", "sjaak": "Sjaak Fuik", "riet": "Riet", "loes": "Loes van de Gemeente", "barones": "Barones van Beulake", "schipper": "De bleke schipper", "harm": "Boer Harm", "berta": "Berta", "wim": "Weerman Wim", "gijs": "Gids Gijs", "oma": "Oma", "sproet": "Sproet", "lange": "Lange", "krullie": "Krullie", "slof": "Slof", "jij": "Jij"}
const PARTS: Array = ["De toerist", "Halve local", "De Gouden Fuik", "Donkere dagen", "De pet van Wouter", "De Grote Regatta", "De klok van Beulake", "De koe van Harm", "Code paars", "De geitenhoorn", "Het eten staat klaar", "Kom varen", "De klomp van Sjaak", "Eén laars", "De bonte was", "Links bij links"] + Zomer.WEEKENDS
const RANKS := [[0, "Toerist"], [4, "Dagjesmens"], [9, "Campinggast"], [15, "Halve local"], [22, "Local"], [30, "Held van Schutsloot"], [44, "Legende van de Wieden"], [56, "Burgemeester van het riet"], [68, "Admiraal van de Wijde"], [80, "Schipper van Beulake"], [92, "Vriend van Berta"], [106, "Redder van de Wieden"], [118, "Hoornblazer van Giethoorn"], [133, "Kleinkind van Beulake"], [146, "Schipper van de zomer"], [158, "Schutpatroon van Zwartsluis"], [170, "Fluisteraar van het riet"], [182, "Drager van de vlag"], [194, "Verhuizer van de Wieden"], [225, "Vlotbouwer"], [258, "Kapitein van De Koffer"], [288, "Bewoner van nummer 13"], [302, "Kampeerder zonder haringen"], [318, "Zanger van het vlot"], [332, "Aan tafel bij oma"], [344, "Lichtje van de Wieden"], [356, "Schipper van twaalf maanden"], [368, "Blijver"], [380, "Vriend van de politie"], [392, "Kind van de wind"], [404, "Baasje van niemand"], [416, "Invalboer"], [428, "Ballonvaarder zonder papieren"]]

## at: where on the lap you start. way: 1 along, -1 against. Everything with three numbers is for one, two and three stars.
const VILLAGE := [
	{"part": 0, "name": "Aangespoeld", "goal": "Vaar langs de drie ringen", "type": "trip", "mode": "boat", "kind": "boat", "at": 2, "spots": [34, 62, 100], "stars": [150, 46, 32], "unit": "tijd",
		"before": [["geert", "Hé! Neef! Jij bent toch van mijn zus? Die met die rolkoffer?"], ["jij", "Ome Geert. Mooi... dorp heb je hier."], ["geert", "Dorp, dorp. Dit is het centrum van de wereld, jongen. Alleen weet de wereld dat nog niet.", 1], ["geert", "Hier, pak mijn bootje. Duim links of rechts om te sturen. Beide duimen tegelijk en je springt."], ["geert", "Er ligt een boomstam in de vaart. Die lag er al toen ik trouwde. Gewoon overheen."]],
		"after": [["geert", "Kijk! Droog gebleven! Nou ja. Bijna.", 1], ["geert", "Blijf jij maar een weekje. Ik heb wel wat klusjes."]]},
	{"part": 0, "name": "Krentenbrood", "goal": "Gooi bij iedereen een brood op de kant", "type": "deliver", "mode": "boat", "kind": "boat", "at": 92, "spots": [116, 138, 162, 188, 214], "limit": 75.0, "stars": [75, 42, 31], "unit": "tijd",
		"before": [["truus", "Jij bent die neef. Mooi. Heb jij armen?"], ["jij", "Twee."], ["truus", "Uitstekend. Vijf krentenbroden, vijf klanten. Gooi ze maar op de kant als je langsvaart.", 1], ["truus", "En niet afremmen. Koud krentenbrood is een baksteen met rozijnen."]],
		"after": [["truus", "Vijf klanten, drie blauwe ogen. Dat is een record.", 1], ["truus", "Je hebt een koffie verdiend. Betalen doe je zelf.", 1]]},
	{"part": 0, "name": "Zes is zes", "goal": "Breng de klok weg zonder geflitst te worden", "type": "sneak", "mode": "boat", "kind": "punter", "at": 226, "spots": [336], "mood": "mist", "limit": 90.0, "stars": [90, 46, 36], "unit": "tijd",
		"before": [["wouter", "Goedemiddag. Brigadier Wouter, waterpolitie. Ziet u dat bordje?"], ["jij", "Die zes?"], ["wouter", "Die zes. Ik heb het zelf geschilderd. Het is het mooiste wat ik heb."], ["geert", "Neef! Breng jij de klok van opa even naar de overkant? En rustig langs Wouter. Onder de 45 ziet hij het door de vingers."], ["wouter", "Dat heb ik niet gehoord."]],
		"after": [["wouter", "Netjes. Heel netjes. Ik heb een traan in mijn oog.", 1], ["geert", "De klok staat stil. Maar dat deed hij al sinds 1974."]]},
	{"part": 0, "name": "De fuik van Siem", "goal": "Tik drie fuikpalen aan en schud Siem af", "type": "poles", "mode": "boat", "kind": "boat", "at": 242, "need": 3, "limit": 100.0, "stars": [100, 52, 38], "unit": "tijd",
		"before": [["truus", "Siem Fuik heeft mijn mooiste theedoek als net gebruikt. Dat vraagt om een antwoord.", 2], ["jij", "Een goed gesprek?", 1], ["truus", "Nee. Tik drie van zijn palen aan en maak dat je wegkomt."], ["siem", "IK HOOR ALLES! GELUID DRAAGT VER OVER WATER!", 2]],
		"after": [["siem", "Jij... jij vaart als mijn vrouw. En dat is een compliment.", 1], ["siem", "Kom een keer paling eten. Neem je eigen theedoek mee."]]},
	{"part": 1, "name": "Truus wil een show", "goal": "Haal punten met sprongen en tricks", "type": "score", "mode": "boat", "kind": "boat", "at": 430, "limit": 60.0, "stars": [700, 1800, 3000], "unit": "punten",
		"before": [["truus", "Het terras zit vol en de band is ziek. Jij bent het voorprogramma."], ["jij", "Ik kan niet zingen."], ["truus", "Springen dan. Van de schansen, en in de lucht vegen voor een trick. Een minuut, en maak het een beetje gevaarlijk."]],
		"after": [["truus", "Tafel vier viel van zijn stoel. Tafel zes heeft bijbesteld.", 1], ["rinus", "Leuk, leuk. Amateurs. Ik ben Rinus. Rinus Reuring. Onthoud die naam, hij staat overal op.", 1]]},
	{"part": 1, "name": "Rinus Reuring", "goal": "Wees eerder bij de finish dan Rinus", "type": "race", "mode": "boat", "kind": "boat", "at": 346, "metres": 1060, "rivals": [["rinus", 22.2, 2.3]], "stars": [0, 1.5, 4], "unit": "voorsprong",
		"before": [["rinus", "Dit hele moeras wordt Reuring Waterpark. Glijbanen. Parkeerdek. Een drijvende frietmuur.", 1], ["jij", "En het dorp dan?"], ["rinus", "Dat wordt de souvenirshop.", 1], ["geert", "Neef. Vaar die man eruit.", 2]],
		"after": [["rinus", "Mijn motor was koud. En de zon stond verkeerd. En ik heb een zwakke pols.", 2], ["geert", "Wie zaterdag de Gouden Fuik wint, beslist wat er met het water gebeurt. Al honderd jaar zo."], ["jij", "Is dat wettelijk?"], ["geert", "Het staat op een bierviltje. Dus ja."]]},
	{"part": 1, "name": "Achter Ome Geert", "goal": "Haal punten achter de boot", "type": "score", "mode": "board", "kind": "boat", "plank": "plank", "at": 0, "limit": 70.0, "stars": [900, 2000, 3500], "unit": "punten",
		"before": [["geert", "Voor de Gouden Fuik moet je golven kunnen lezen. Hier. Plankje. Touwtje."], ["jij", "Dit is een keukenkastdeurtje.", 2], ["geert", "Eikenhout! Zwaai naar buiten, pak de hekgolf, en vegen in de lucht.", 1]],
		"after": [["geert", "Je oma deed dit met een theeblad. In haar zondagse jurk.", 1], ["geert", "Maar jij wordt ook wat."]]},
	{"part": 1, "name": "Foldertje erbij", "goal": "Scheer langs vijf boten en geef ze een folder", "type": "pass", "mode": "boat", "kind": "boat", "at": 100, "need": 5, "limit": 120.0, "stars": [120, 85, 60], "unit": "tijd",
		"before": [["truus", "\"Red het riet.\" Tweehonderd folders. Zelf getekend, vandaar de eend met vijf poten."], ["jij", "Moet ik aanleggen bij die boten?", 2], ["truus", "Ben je gek. Erlangs scheren en in hun schoot gooien. Of eroverheen, dat onthouden ze beter.", 2]],
		"after": [["truus", "Iedereen tekent! Uit angst, denk ik. Telt ook.", 1], ["wouter", "Allemaal stil! Mijn bordje is weg! De zes! GESTOLEN!", 2], ["rinus", "Goh. En wie voer daar net zo hard langs? Toch niet... die neef?", 1]]},
	{"part": 2, "name": "Het verdwenen bord", "goal": "Blijf 55 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "boat", "at": 112, "limit": 55.0, "force": [1, 3], "stars": [0, 700, 1500], "unit": "punten",
		"before": [["wouter", "In naam der wet en der bordjes: STILSTAAN!", 2], ["jij", "Ik heb het niet gedaan!", 2], ["geert", "Varen, neef! Praten kan altijd nog! Pak de kratten in het water: paling is glad, friet houdt ze bezig.", 2]],
		"after": [["jij", "Volgens mij ben ik ze kwijt.", 1], ["geert", "Rinus heeft gisteren een schilderijtje opgehangen in zijn botenhuis. Wit, rode rand. Een zes, zegt Siem."], ["siem", "GELUID DRAAGT VER OVER WATER!", 2]]},
	{"part": 2, "name": "Bewijs", "goal": "Pak vier stukken bewijs, met politie achter je aan", "type": "trip", "mode": "boat", "kind": "console", "at": 352, "spots": [404, 452, 520, 588], "limit": 110.0, "force": [2, 3], "stars": [110, 72, 56], "unit": "tijd",
		"before": [["truus", "Rinus is slordig. Zijn verfkwast, zijn bonnetje, zijn schroevendraaier en zijn selfie met het bord. Alles drijft rond."], ["jij", "Hij maakte een selfie?", 2], ["truus", "Zestien. Neem zijn eigen huurboot maar. Hij merkt het pas maandag."]],
		"after": [["jij", "Een selfie. Met duimen omhoog. En met zijn adres erop.", 1], ["truus", "Nu nog naar Wouter, voordat Wouter bij jou is."]]},
	{"part": 2, "name": "Zwaailicht in de nacht", "goal": "Breng het bewijs naar Wouter, dwars door de politie", "type": "trip", "mode": "boat", "kind": "boat", "at": 356, "spots": [640], "limit": 120.0, "force": [2, 5], "mood": "nacht", "stars": [120, 70, 55], "unit": "tijd",
		"before": [["geert", "Wouter zit aan de overkant te huilen bij een lege paal. Hij heeft wel alles achter je aan gestuurd."], ["jij", "Alles?", 2], ["geert", "Ook de helikopter. Die had hij nog tegoed. Het riet en de bomen zijn je vrienden."]],
		"after": [["wouter", "Dat is... mijn zes. En dat is de duim van Rinus."], ["wouter", "Ik bied mijn excuses aan. En ik scheur uw boete in tweeën. U betaalt de helft."], ["geert", "Morgen is de Gouden Fuik, neef. Ga slapen."]]},
	{"part": 2, "name": "De Gouden Fuik", "goal": "Win het hele rondje", "type": "race", "mode": "boat", "kind": "boat", "at": 8, "metres": 3240, "rivals": [["rinus", 24.0, 2.4], ["siem", 22.6, -2.4]], "mood": "avond", "stars": [0, 3, 8], "unit": "voorsprong",
		"before": [["wouter", "Dames en heren, de Gouden Fuik! Vandaag geldt de zes niet. Het doet me pijn, maar vandaag niet."], ["rinus", "Ik heb een grotere motor, een grotere boot en een grotere mond."], ["geert", "En hij heeft geen idee waar de boomstammen liggen. Ga, neef!", 2]],
		"after": [["wouter", "De winnaar... is onze neef! Van Geert! Uit het dorp!", 1], ["jij", "Uit het dorp?"], ["truus", "Je hebt drie keer in de sloot gelegen en je hebt schulden bij mij. Dan ben je van hier.", 1], ["rinus", "Mag ik... die frietmuur dan toch? Een kleintje?", 2], ["truus", "Eén frietje, Rinus. En je doet de afwas.", 1], ["geert", "Het riet blijft. De zes hangt weer. En jij blijft ook, of niet?", 1], ["jij", "Ik heb mijn rolkoffer al in de sloot gegooid.", 1]]},
	{"part": 3, "early": true, "name": "Zonder stroom", "goal": "Vis de vijf accu's van Rinus op", "type": "trip", "mode": "boat", "kind": "boat", "at": 352, "spots": [396, 440, 486, 534, 580], "limit": 110.0, "mood": "winter", "stars": [110, 52, 41], "unit": "tijd", "hit": "Accu aan boord!",
		"before": [["truus", "Neef! Heb je het gezien? Vierduizend lampjes. Zelf opgehangen. In het riet.", 1], ["jij", "Ik zie niks."], ["truus", "Nee. Want toen ik de stekker erin deed, ging het hele dorp uit.", 2], ["rinus", "Mijn elektrische waterfietsen hebben accu's! Hadden. Ze zijn gezonken. De fietsen. De accu's drijven nog, geloof ik.", 2], ["geert", "Overmorgen is het kerst. Ga vissen, neef."]],
		"after": [["jij", "Vijf accu's. En een waterfiets aan mijn schroef."], ["rinus", "Die mag je houden. Zie het als een cadeau. Met statiegeld.", 1]]},
	{"part": 3, "name": "Zonder vergunning", "goal": "Vaar acht sneeuwpoppen om", "type": "snow", "mode": "boat", "kind": "console", "at": 104, "need": 8, "limit": 90.0, "mood": "winter", "stars": [90, 40, 28], "unit": "tijd",
		"before": [["loes", "Loes, van de Gemeente. Ik tel hier drieëntwintig bouwwerken zonder vergunning."], ["jij", "Dat zijn sneeuwpoppen.", 2], ["loes", "Ze hebben een fundering, een gevel en een hoed. Ruim er acht op, dan krijgt Truus haar lampjesvergunning.", 2], ["truus", "Vlak erlangs varen, met gas. Je boeggolf doet de rest. En niet in hun ogen kijken."]],
		"after": [["loes", "Uitstekend. Formulier 12b, neemt u maar mee naar huis.", 1], ["siem", "MIJN SNEEUWPOPPEN! IK HAD ZE NAMEN GEGEVEN!", 2], ["jij", "Sorry, Siem.", 2], ["siem", "Die ene was jij.", 1]]},
	{"part": 3, "name": "Kerstpakketten", "goal": "Gooi bij acht huizen een pakket op de kant", "type": "deliver", "mode": "boat", "kind": "boat", "at": 190, "spots": [206, 226, 246, 266, 286, 306, 326, 346], "limit": 90.0, "mood": "winter", "stars": [90, 45, 32], "unit": "tijd", "gift": "Kerstpakket!", "thanks": ["Alweer paling!", "Een kaars! Die brandt!", "Is dit van vorig jaar?", "Au! Vrolijk kerstfeest!", "Mijn sneeuwschep!", "Een sok. Eén sok.", "Nog een paling!", "Wie is Geert?"],
		"before": [["geert", "Iedereen zit in het donker. Dus krijgt iedereen een pakket: een kaars, een worst en een paling."], ["jij", "In die volgorde?"], ["geert", "Van boven naar onder. Gooi ze maar op de kant. De paling vindt zijn eigen weg wel.", 1]],
		"after": [["truus", "Acht pakketten, acht keer gescholden. Ze zijn weer in de kerststemming.", 1], ["wouter", "STOP! Er is een piek gestolen! Van de grote boom! Goud! Glimmend! En er voer net een boot heel hard langs!", 2]]},
	{"part": 3, "name": "Kerstdienst", "goal": "Blijf 55 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "boat", "at": 160, "limit": 55.0, "force": [2, 4], "mood": "winter", "stars": [0, 2500, 6000], "unit": "punten",
		"before": [["jij", "Weer ik?!", 2], ["wouter", "U vaart altijd weg als ik kom. Dat is verdacht."], ["jij", "U komt altijd met vijf boten!", 2], ["geert", "Praten kan met kerst. Varen, neef! Omgevallen sneeuwpoppen leiden ze af."]],
		"after": [["loes", "Brigadier? Er zit iets glimmends in het nest van die ijsvogel."], ["wouter", "Dat is... de piek. De ijsvogel heeft hem gestolen."], ["wouter", "Vogel! In naam der wet en der pieken!", 2], ["geert", "Hij heeft een advocaat, Wouter. Laat maar.", 1]]},
	{"part": 3, "name": "Het licht aan", "goal": "Sluit in het hele dorp de lampjes aan", "type": "trip", "mode": "boat", "kind": "boat", "at": 96, "spots": [112, 140, 168, 198, 228, 258, 288, 310], "limit": 110.0, "mood": "kerstnacht", "lights": true, "stars": [110, 50, 39], "unit": "tijd", "hit": "Licht aan!",
		"before": [["truus", "Kerstavond. Vijf accu's, acht kastjes, een neef. Vaar het dorp door en steek overal de stekker erin."], ["jij", "En als het weer knalt?"], ["truus", "Dan hebben we vuurwerk. Dat is volgende week pas, maar goed.", 1], ["geert", "Het is aardedonker, neef. Vaar op de ringen. En op je gevoel. Nee, op de ringen."]],
		"after": [["truus", "Kijk nou. Kijk nou toch.", 1], ["loes", "Dit is ver boven de toegestane hoeveelheid lampjes. Prachtig is het.", 1], ["wouter", "Ik zie iedereen veel te hard varen en ik doe niks. Vrolijk kerstfeest.", 1], ["rinus", "Ik heb voor iedereen een bon voor een gratis waterfiets. Uit het water halen moet je zelf doen.", 1], ["siem", "IK HEB EEN NIEUWE SNEEUWPOP GEMAAKT. HIJ HEEFT EEN ROLKOFFER.", 1], ["geert", "Zie je, neef? Hier hoef je niks te zijn. Alleen op tijd voor het eten.", 1], ["jij", "Wat eten we?", 2], ["geert", "Paling."]]},
	{"part": 4, "name": "De pet van Wouter", "goal": "Hou twee overtreders aan. Blijf dichtbij of ram ze", "type": "arrest", "mode": "boat", "kind": "console", "cop": true, "at": 100, "who": ["toerist", "tukker"], "need": 2, "limit": 100.0, "stars": [100, 62, 42], "unit": "tijd",
		"before": [["wouter", "Hatsjoe. Ik ben drie uur achter die ijsvogel aan gezwommen. Nu heb ik longontsteking en een boete van mezelf.", 2], ["jij", "Beterschap, brigadier."], ["wouter", "Iemand moet mijn dienst draaien. Iemand die weet hoe boeven varen."], ["jij", "Waarom kijkt u naar mij?"], ["wouter", "Hier. Mijn pet. Niet wassen."]],
		"after": [["wouter", "Twee aanhoudingen! Dat haal ik in een heel jaar niet.", 1], ["truus", "Politie! O. Jij bent het. Mijn badeendjes zijn weg. Alle tweehonderd!", 2]]},
	{"part": 4, "name": "Kwaak en wederkwaak", "goal": "Volg het spoor van eendjes door de mist", "type": "trip", "mode": "boat", "kind": "console", "cop": true, "at": 8, "spots": [26, 48, 72, 98, 126, 158], "limit": 80.0, "mood": "mist", "stars": [80, 46, 34], "unit": "tijd", "hit": "Kwaak!",
		"before": [["truus", "Ze waren voor de eendenrace. Allemaal een nummer, allemaal een gezichtje. En nu dit. In de mist."], ["jij", "Er drijft er daar eentje."], ["truus", "Nummer 14! Dat is Kees! Er zit er vast nog een verderop. Volg het spoor!"]],
		"after": [["jij", "Zes eendjes. En allemaal een stempel op hun buik. Formulier 12b."], ["geert", "Ambtelijk. Heel ambtelijk. Dat moet haast wel Gladde Gerrit zijn."], ["jij", "Waarom?"], ["geert", "Het is altijd Gladde Gerrit.", 1]]},
	{"part": 4, "name": "Nachtdienst", "goal": "Hou de drie verdachten aan", "type": "arrest", "mode": "boat", "kind": "console", "cop": true, "at": 356, "who": ["gerrit", "bakker", "rinus"], "need": 3, "limit": 160.0, "mood": "nacht", "stars": [160, 105, 75], "unit": "tijd",
		"before": [["wouter", "Drie verdachten. Gerrit, want glad. Bram, want oliebollen. En Rinus, want Rinus."], ["jij", "Heeft u ook bewijs?"], ["wouter", "Bewijs komt altijd na de aanhouding. Pas op, ze gooien met zeep."]],
		"after": [["rinus", "Eendjes? Ik? Ik doe alleen nog in zwanen. Opblaasbaar. Vijftien euro per kwartier.", 1], ["siem", "Ik zag haar varen. Vannacht. Op een politiescooter. Met een bakfiets vol gekwaak."], ["jij", "Haar?"], ["siem", "MET EEN STEMPEL!", 2]]},
	{"part": 4, "name": "De Eendenkoningin", "goal": "Hou Loes aan. Spring over de zeep", "type": "arrest", "mode": "boat", "kind": "console", "cop": true, "at": 8, "who": ["loes"], "need": 1, "limit": 120.0, "mood": "avond", "stars": [120, 58, 36], "unit": "tijd",
		"before": [["loes", "Tweehonderd vaartuigen zonder registratie! Zonder lichten! Zonder schipper! Iemand moest ingrijpen!", 2], ["jij", "Het zijn badeendjes, Loes."], ["loes", "Dat zei u ook van die sneeuwpoppen!", 2], ["wouter", "Zij heeft mijn scooter! Pak haar! Voorzichtig met de scooter!", 2]],
		"after": [["loes", "Ik... ik heb ze allemaal een naam gegeven. In drievoud."], ["truus", "Weet je wat? Jij mag de eendenrace organiseren. Met formulieren en al.", 1], ["loes", "Met... startnummers? En een reglement?", 1], ["truus", "Zoveel reglement als je wilt, meid.", 1], ["wouter", "Mijn pet graag terug. Of eigenlijk. Hij staat jou beter.", 1]]},
	{"part": 5, "name": "Ruimte!", "goal": "Scheer rakelings langs vijf zeilboten", "type": "sail", "mode": "boat", "kind": "boat", "at": 474, "need": 5, "limit": 130.0, "stars": [130, 65, 45], "unit": "tijd",
		"before": [["barones", "Jongeman. Dit is de Grote Regatta van de Wijde. Al honderd jaar gewonnen door een Van Beulake."], ["jij", "Al honderd jaar?"], ["barones", "Al honderd jaar. Zelfs in 1976, toen er drie weken geen wind stond.", 1], ["truus", "Hoor je dat? Geen wind. En toch won ze. Vaar jij eens langs die zeilers en vraag wat ze gezien hebben."], ["truus", "Dichtbij. Zeilers praten alleen als ze schrikken.", 1]],
		"after": [["jij", "Vijf zeilers. Vijf keer uitgescholden."], ["truus", "En verder?"], ["jij", "Ze zeggen alle vijf dat de boot van de barones... bromt."]]},
	{"part": 5, "name": "Bitterballen voor de jury", "goal": "Breng de bitterballen heel naar de jury", "type": "cargo", "mode": "boat", "kind": "boat", "at": 112, "spots": [142, 176, 212, 250, 290, 326], "load": 6, "limit": 75.0, "stars": [1, 4, 6], "unit": "ballen",
		"before": [["truus", "De jury wil bitterballen. En een jury met volle mond stelt geen vragen, dus blijf even plakken en kijk rond."], ["jij", "Zes stuks? Voor de hele jury?"], ["truus", "De jury is Siem. Elke botsing kost je een bal. En ze moeten warm blijven, dus schiet op.", 1]],
		"after": [["siem", "HEET! HEET! HEET!", 2], ["jij", "Siem, jij bent de jury. Is je nooit iets opgevallen aan de barones?"], ["siem", "Er komt rook uit haar mast. Ik dacht: dat zal wel adel zijn.", 1]]},
	{"part": 5, "name": "Windstil", "goal": "Wees eerder bij de finish dan de barones", "type": "race", "mode": "boat", "kind": "boat", "at": 434, "metres": 500, "rivals": [["barones", 24.2, 2.6]], "mood": "avond", "stars": [0, 1.0, 2.5], "unit": "voorsprong",
		"before": [["barones", "Er staat geen zuchtje wind. Ik win dus met karakter.", 2], ["jij", "Mag ik meedoen? Met een motor?"], ["barones", "Tegen karakter helpt geen motor, jongeman.", 1], ["geert", "Hou haar kont in de gaten, neef. Die van de boot. Daar komt schuim uit."]],
		"after": [["jij", "Gewonnen! En ze deed negentig. Onder zeil. Zonder wind.", 1], ["loes", "Negentig? Een zeilboot mag zes. Dat is vijftien keer adel te veel.", 2], ["barones", "Bewijst u het maar. Ik vertrek. Goedenavond.", 2]]},
	{"part": 5, "name": "Adel op de vlucht", "goal": "Hou de barones aan. Spring over de champagne", "type": "arrest", "mode": "boat", "kind": "console", "cop": true, "at": 398, "who": ["barones"], "need": 1, "limit": 120.0, "mood": "avond", "stars": [120, 60, 38], "unit": "tijd",
		"before": [["wouter", "Ze gaat ervandoor met de beker! Honderd jaar oud! De beker! Zij ook bijna!", 2], ["wouter", "Hier. De pet. Hij was nog warm van de vorige keer."], ["barones", "Champagne! Gooi alle champagne overboord! Niet de goede!", 2]],
		"after": [["barones", "Goed dan. Er zit een motor in. Van mijn overgrootvader. Uit een tractor."], ["rinus", "Een tractor onder een zeil... Mevrouw, heeft u al een zakenpartner?", 1], ["truus", "De beker gaat naar wie echt gezeild heeft. Wie was er tweede?"], ["siem", "IK. IN 1976. IK WAS GAAN DRIJVEN EN IN SLAAP GEVALLEN.", 1], ["geert", "Zie je, neef? Als je maar lang genoeg blijft liggen, win je hier vanzelf.", 1]]},
	{"part": 6, "name": "Gelui in de mist", "goal": "Volg het gelui door de mist", "type": "trip", "mode": "boat", "kind": "boat", "at": 392, "spots": [412, 430, 448, 466, [885, 229]], "limit": 70.0, "mood": "mist", "toll": true, "hit": "Het klinkt dichterbij", "stars": [70, 28, 22], "unit": "tijd",
		"before": [["geert", "Neef. Wakker worden. Hoor je dat?", 2], ["jij", "Een kerkklok. Mooi. Slaap lekker.", 1], ["geert", "Wij hebben geen kerk."], ["truus", "Dat is Beulake. Een heel dorp, verdronken in een storm. Precies tweehonderdvijftig jaar geleden.", 2], ["truus", "Kerk, kroeg, alles. Als de klok luidt, vaart de bleke schipper uit. Ga jij even kijken?"], ["jij", "Waarom ik?"], ["truus", "Jij bent nog niet afbetaald, maar wel verzekerd.", 1]],
		"after": [["jij", "Er steekt een toren uit het water. Scheef. Met een klok. Hij luidde, en er hing niemand aan het touw.", 2], ["geert", "Zie je wel! En stond er een schipper bij?", 1], ["jij", "Nee. Alleen aalscholvers."], ["geert", "Dat zeggen ze allemaal. De eerste nacht."]]},
	{"part": 6, "name": "Lichtjes op het water", "goal": "Vis de negen drijvende lantaarns op", "type": "trip", "mode": "boat", "kind": "boat", "at": 490, "spots": [[862, 276], [874, 306], [816, 328], [842, 362], [804, 396], [834, 430], [790, 462], [826, 490], [784, 520]], "props": true, "limit": 75.0, "mood": "nacht", "hit": "Lantaarn aan boord", "stars": [75, 41, 32], "unit": "tijd",
		"before": [["loes", "Er drijven lichtjes op de Wijde. Onbeheerd. Vannacht. Zonder vergunning.", 2], ["truus", "Zielen van Beulake, zeggen ze."], ["loes", "Zielen hebben ook een vergunning nodig. Ophalen, allemaal."], ["jij", "En als de schipper ze terug wil?"], ["loes", "Dan mag hij een formulier invullen."]],
		"after": [["jij", "Negen lantaarns. Op de onderkant staat: made in China.", 1], ["truus", "Dat had Beulake in 1776 toch nog niet?"], ["geert", "Ze waren hun tijd vooruit, daar beneden.", 1]]},
	{"part": 6, "name": "De bleke schipper", "goal": "Wees eerder bij de finish dan het spook", "type": "race", "mode": "boat", "kind": "boat", "at": 434, "metres": 520, "rivals": [["schipper", 23.2, 2.6]], "mood": "nacht", "stars": [0, 1.0, 2.5], "unit": "voorsprong",
		"before": [["schipper", "Oeoeoeoe... wie stoort de rust van Beulake..."], ["jij", "Ik. Sorry. Mooie boot."], ["schipper", "Wie van mij wint... mag blijven leven. Wie verliest... betaalt vijfenzeventig euro.", 1], ["jij", "Vijfenzeventig euro?", 2], ["schipper", "...oeoeoe."]],
		"after": [["jij", "Gewonnen van een spook. En weet je wat gek is? Hij rook naar zonnebrand.", 1], ["truus", "Ik ken maar een man die in december naar zonnebrand ruikt.", 1], ["wouter", "Zeg niets meer. Ik haal mijn pet. Nee. Haal jij hem maar."]]},
	{"part": 6, "name": "Het laken", "goal": "Hou het spook aan. Blijf dichtbij of ram het", "type": "arrest", "mode": "boat", "kind": "console", "cop": true, "at": 470, "who": ["schipper"], "need": 1, "limit": 120.0, "mood": "mist", "stars": [120, 60, 36], "unit": "tijd",
		"before": [["wouter", "In naam der wet en der levenden! Blijf staan! Of zweven!", 2], ["schipper", "OEOEOE! Ik ben doorzichtig! U kunt mij niet bekeuren!", 1], ["wouter", "Dat zullen we nog weleens zien. Vaar maar, collega."]],
		"after": [["wouter", "En nu trek ik dit laken weg, en dan zien we... RINUS?", 0, "schipper_2"], ["rinus", "Spooktochten! Vijfenzeventig euro per persoon, inclusief gil! Het liep als een trein!", 1], ["loes", "Zonder vergunning voor bovennatuurlijke activiteiten?", 2], ["geert", "Slim, hoor. Maar die klok, Rinus. Hoe deed je de klok?"], ["rinus", "Klok? Welke klok? Ik had alleen dat laken.", 2], ["jij", "...", 2], ["truus", "...", 2], ["geert", "Zullen we naar huis?"]]},
	{"part": 7, "name": "De melkronde", "goal": "Gooi bij vijf klanten een fles melk op de kant", "type": "deliver", "mode": "boat", "kind": "punter", "at": 98, "spots": [118, 142, 170, 200, 232], "limit": 75.0, "stars": [75, 40, 30], "unit": "tijd", "gift": "Melk!", "thanks": ["Is dit boter?", "Nog warm!", "Ik wou halfvolle!", "Au! Volle melk!", "Er zit een haar in!"],
		"before": [["harm", "Jij daar. Ik ben Harm. Ik heb dertig koeien en een zere rug."], ["jij", "Aangenaam. Waar doet het pijn?"], ["harm", "Bij het melk rondbrengen. Vijf klanten in het dorp. En niet te wild varen, anders is het onderweg boter."], ["berta", "Boe."], ["harm", "Dat is Berta. Niet in haar ogen kijken. Ze leert dingen."]],
		"after": [["jij", "Vijf flessen, vijf klanten. Drie zeiden dat het boter was."], ["harm", "Dan reken ik ze boter. Zeg, heb jij mijn sloep ergens gezien?", 1], ["jij", "Die rode? Die voer net weg."], ["harm", "Met wie?", 2], ["jij", "Boe, zei ze."]]},
	{"part": 7, "name": "Berta is weg", "goal": "Blijf dicht bij Berta en spring over de vlaaien", "type": "arrest", "mode": "boat", "kind": "boat", "at": 236, "who": ["berta"], "need": 1, "limit": 130.0, "stars": [130, 60, 36], "unit": "tijd",
		"before": [["harm", "Ze keek al weken naar mijn sloep. Ik dacht: ze houdt van de kleur."], ["truus", "Een koe met een buitenboordmotor. En ze steekt nog haar hoef uit in de bocht ook. Netter dan jij.", 1], ["harm", "Breng haar terug voor het melken van zes uur. En pas op wat ze achterlaat."], ["jij", "Een spoor?"], ["harm", "Zo kan je het noemen."]],
		"after": [["berta", "Boe."], ["harm", "Ze zegt dat het gras in Giethoorn groener is.", 1], ["jij", "Verstaat u haar?"], ["harm", "Nee. Maar dat zeggen ze allemaal."]]},
	{"part": 7, "name": "Verstekeling", "goal": "Hou Berta 60 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "console", "at": 356, "limit": 60.0, "force": [2, 5], "mood": "avond", "stars": [0, 2000, 5000], "unit": "punten",
		"before": [["wouter", "Halt! Is dat een koe aan boord?", 2], ["jij", "Nee."], ["berta", "Boe."], ["wouter", "Een koe zonder zwemvest! Dat is artikel negen! Dat is mijn lievelingsartikel!", 2], ["jij", "Wouter, ik ben het. Ik had vorige week je pet nog op."], ["wouter", "Dan weet u precies hoe dit gaat."], ["jij", "Hou je vast, Berta.", 1]],
		"after": [["loes", "Brigadier, artikel negen gaat over kinderen onder de twaalf.", 2], ["wouter", "Hoe oud is die koe?"], ["harm", "Zeven."], ["wouter", "Zie je wel!", 1], ["berta", "Boe."], ["truus", "Weet je wat? Laat haar gewoon meedoen zondag. Dan is het sport."]]},
	{"part": 7, "name": "De Gouden Koebel", "goal": "Wees eerder bij de finish dan Berta en Rinus", "type": "race", "mode": "boat", "kind": "boat", "at": 346, "metres": 1500, "rivals": [["berta", 24.3, 2.4], ["rinus", 23.2, -2.4]], "stars": [0, 2, 5], "unit": "voorsprong",
		"before": [["wouter", "Dames, heren en rundvee! De Gouden Koebel! Een keer over het water, de eerste wint de bel."], ["rinus", "Ik verlies toch niet van een koe?", 2], ["berta", "Boe."], ["rinus", "Wat zei ze?"], ["harm", "Dat wil je niet weten."]],
		"after": [["wouter", "De winnaar is onze neef! Tweede: Berta! Laatste: de heer Reuring!", 1], ["rinus", "Ze sneed me af! Met opzet! Ze keek me aan!", 2], ["truus", "Geef haar de bel, neef. Kijk dan hoe ze kijkt."], ["jij", "Alsjeblieft, Berta. Je hebt hem verdiend.", 1], ["berta", "...", 2], ["berta", "Dank je.", 1], ["jij", "ZEI ZE NOU...?", 2], ["harm", "Boe. Ze zei boe.", 1]]},
	{"part": 8, "name": "Zand erover", "goal": "Gooi bij zeven huizen een zandzak op de kant", "type": "deliver", "mode": "boat", "kind": "console", "at": 96, "spots": [116, 142, 168, 198, 226, 252, 276], "limit": 85.0, "mood": "storm", "stars": [85, 47, 34], "unit": "tijd", "gift": "Zandzak!", "bag": Color(0.66, 0.56, 0.38), "thanks": ["Au! Dank je!", "Is dit alles?", "Mijn hortensia!", "Er zit een kat in!", "Heb je er nog een?", "Er zit krentenbrood in!", "Mijn hortensia! Alweer!"],
		"before": [["wim", "Goedenavond. Weerman Wim. Morgen zonnig. Vandaag code paars.", 1], ["jij", "Paars bestaat niet.", 2], ["wim", "Ik had alle andere kleuren al gehad. Er komt een storm. En het water komt mee.", 2], ["truus", "Zandzakken! Ik heb er zeven gevuld. Een met krentenbrood, het zand was op."], ["geert", "Vol gas, neef. Hoe harder je gooit, hoe steviger ze ligt."]],
		"after": [["truus", "Droge voeten in vijf huizen. En een kat.", 1], ["wim", "Mooi. Het wordt erger."], ["jij", "Hoeveel erger?", 2], ["wim", "Ik heb mijn moeder gebeld om dag te zeggen.", 2]]},
	{"part": 8, "name": "Het terras waait weg", "goal": "Vis de negen parasols van Truus uit de Wijde", "type": "trip", "mode": "boat", "kind": "boat", "at": 426, "spots": [[963, 127], [997, 157], [962, 182], [947, 223], [905, 238], [889, 279], [850, 310], [830, 360], [804, 396]], "props": "parasol", "hit": "Parasol aan boord", "limit": 65.0, "mood": "storm", "stars": [65, 37, 28], "unit": "tijd",
		"before": [["truus", "MIJN PARASOLS! Ze gingen een voor een! Als paardenbloemen!", 2], ["jij", "Waarom stonden die nog buiten?"], ["truus", "Het terras is open tot tien uur. Dan is het terras open tot tien uur."], ["wim", "Ik zie een lichte bries uit het westen.", 1], ["truus", "Er vloog net een schuur voorbij, Wim.", 2]],
		"after": [["truus", "Negen parasols! En een is niet eens van mij. Die hou ik.", 1], ["loes", "Mevrouw, op de camping van Rinus stonden ook mensen."], ["jij", "Stonden?", 2], ["loes", "Ze drijven nu.", 2]]},
	{"part": 8, "name": "Glamping", "goal": "Haal tien kampeerders uit het water", "type": "trip", "mode": "boat", "kind": "boat", "at": 498, "spots": [[846, 326], [816, 350], [835, 376], [813, 398], [832, 418], [804, 436], [830, 462], [798, 488], [784, 520], [822, 548]], "props": "kampeerder", "hit": "Kampeerder aan boord", "limit": 60.0, "mood": "storm", "stars": [60, 37, 28], "unit": "tijd",
		"before": [["rinus", "Rustig blijven! Dit hoort bij de belevenis! Reuring Glamping, nu met zwembad!", 1], ["loes", "Meneer Reuring, uw tenten liggen in de Wijde. Met inhoud.", 2], ["rinus", "Dan is het een waterpark. Dat kost extra.", 1], ["jij", "Ik ga wel."], ["geert", "Goed zo. Vraag of ze gegeten hebben."]],
		"after": [["jij", "Tien kampeerders. Een wil zijn geld terug, negen willen nog een keer.", 1], ["rinus", "Zie je wel! Nu nog wat meer water. Heel veel meer water.", 1], ["wim", "Hoe bedoelt u?"], ["rinus", "Niets, niets. Weet iemand waar de sleutel van de sluis ligt?", 1]]},
	{"part": 8, "name": "De sleutel van de sluis", "goal": "Hou de sleutel 55 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "boat", "at": 330, "limit": 55.0, "force": [2, 4], "mood": "storm", "stars": [0, 2500, 6000], "unit": "punten",
		"before": [["geert", "Rinus wil de sluis openzetten. Dan loopt het hele dorp onder en heeft hij zijn waterpark. Hier. De sleutel. Hou hem uit zijn buurt.", 2], ["wouter", "Halt! De heer Reuring meldt diefstal van een sleutel!", 2], ["jij", "Brigadier, het zit anders."], ["wouter", "Dat zeggen ze allemaal. Meestal zwemmend."]],
		"after": [["wouter", "Die sleutel... is van de sluis?"], ["jij", "Dat probeer ik al vier bochten uit te leggen."], ["wouter", "Dan heeft de heer Reuring gelogen tegen een ambtenaar in functie! In de regen!", 2], ["loes", "Brigadier? Meneer Reuring heeft een reservesleutel. En een snelle boot."]]},
	{"part": 8, "name": "Stormloop", "goal": "Wees eerder bij de sluis dan Rinus", "type": "race", "mode": "boat", "kind": "boat", "at": 590, "metres": 1010, "rivals": [["rinus", 24.6, 2.4], ["siem", 23.2, -2.4]], "mood": "storm", "stars": [0, 2, 5], "unit": "voorsprong",
		"before": [["rinus", "Te laat! Over een kwartier is dit dorp een golfslagbad!", 1], ["jij", "Siem, wat doe jij hier?"], ["siem", "IK HOORDE GOLFSLAGBAD. IK HEB MIJN HANDDOEK BIJ ME.", 1], ["geert", "Neef! Vaar! Voor het dorp! Voor de bitterballen!", 2]],
		"after": [["jij", "De sluis zit dicht. Hij blijft dicht. Ik zit er bovenop.", 1], ["rinus", "Prima. Prima! Waar is mijn hotel?", 2], ["wim", "Dat passeerde om kwart over negen Zwartsluis. Met ontbijt."], ["loes", "Zonder vergunning voor varend verblijf."], ["truus", "Het regent niet meer. Hoor je dat? Niets. Alleen de klok van Beulake."], ["geert", "Die luidt als het water zakt. Zeggen ze."], ["jij", "Wie trekt er dan aan dat touw?"], ["berta", "Boe."]]},
	{"part": 9, "place": "giethoorn", "name": "Vreemd water", "goal": "Verken Giethoorn, onder alle bruggen door", "type": "trip", "mode": "boat", "kind": "boat", "at": 92, "spots": [118, 146, 172, 198, 226], "limit": 70.0, "stars": [70, 28, 22], "unit": "tijd", "hit": "Brug gehad",
		"before": [["truus", "Neef. Kijk naar mijn muur. Wat zie je?"], ["jij", "Een spijker."], ["truus", "Precies. Daar hing de gouden geitenhoorn. Al sinds mijn overgrootmoeder. En waar hangt hij nu? In Giethoorn!", 2], ["geert", "Ze zeggen dat hij van hen is. Omdat ze zo heten. Dan is Zwolle zeker van de zwollen."], ["truus", "Ga kijken. Doe alsof je een toerist bent."], ["jij", "Hoe doe je dat?"], ["geert", "Dwars op het water liggen en zwaaien.", 1]],
		"after": [["gijs", "Welkom in Giethoorn! Ik ben Gijs, uw gids! Links een brug! Rechts een brug! Voor u... raad eens!"], ["jij", "Een brug?"], ["gijs", "U bent hier vaker geweest! En om vijf uur de gouden geitenhoorn. Eeuwenoud. Vorige week gevonden.", 1]]},
	{"part": 9, "place": "giethoorn", "name": "Stroopwafeldiplomatie", "goal": "Gooi bij vijf toeristen een stroopwafel op de kant", "type": "deliver", "mode": "boat", "kind": "punter", "at": 100, "spots": [114, 136, 158, 182, 206], "limit": 65.0, "stars": [65, 32, 24], "unit": "tijd", "gift": "Stroopwafel!", "bag": Color(0.80, 0.52, 0.20), "thanks": ["Sank joe!", "Is this cheese?", "Achter de molen!", "Hij hangt bij de brug!", "Welke brug? Ha!"],
		"before": [["geert", "Je moet weten waar ze hem bewaren. Vraag het de toeristen, die zien alles. Door een schermpje, maar toch."], ["truus", "Neem stroopwafels mee. Niemand liegt met een stroopwafel in zijn mond."], ["jij", "Omdat ze eerlijk worden?"], ["truus", "Omdat ze vastplakken.", 1]],
		"after": [["jij", "Hij ligt op een vlot in het meer. Met een lampje erop. En een bewaker."], ["geert", "Een bewaker?"], ["jij", "Een gans.", 1], ["truus", "Dan moet het in de mist. En stil."]]},
	{"part": 9, "place": "giethoorn", "name": "Fluisterstand", "goal": "Pak de hoorn en sluip langs de politie", "type": "sneak", "mode": "boat", "kind": "punter", "at": 212, "spots": [300], "props": "hoorn", "limit": 70.0, "mood": "mist", "stars": [70, 36, 29], "unit": "tijd",
		"before": [["wouter", "Ik ben uitgeleend aan Giethoorn. Er zou vannacht iets gestolen worden. Weet jij daar iets van?"], ["jij", "Nee."], ["wouter", "Mooi. Dan hoef ik dat niet op te schrijven.", 1], ["truus", "Hij flitst bij de ingang van het meer. Gas los als je hem ziet. En de gans heet Gerrit."]],
		"after": [["jij", "Ik heb hem! Hij is zwaar. En er staat iets op de onderkant.", 1], ["truus", "Wat dan?"], ["jij", "'Eigendom van De Natte Bever.' En een prijsje. Twee vijftig."], ["gijs", "HOUD DE DIEF! LINKS EEN DIEF! RECHTS EEN DIEF!", 2]]},
	{"part": 9, "place": "giethoorn", "name": "Houd de dief", "goal": "Hou de hoorn 60 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "boat", "at": 440, "limit": 60.0, "force": [2, 5], "mood": "avond", "stars": [0, 2500, 6000], "unit": "punten",
		"before": [["wouter", "In naam der wet, en van de VVV! Leg die hoorn neer!", 2], ["jij", "Hij is van Truus! Het staat eronder!", 2], ["wouter", "Dat kan iedereen er wel onder schrijven!"], ["jij", "Met een prijsje erbij?"], ["wouter", "...Ik ga eerst rijden en dan nadenken."]],
		"after": [["loes", "Stop! Allemaal! Er is een regel voor betwiste hoorns. Uit 1623.", 2], ["wouter", "Echt waar?", 1], ["loes", "Een rondje om het meer. Wie wint, mag blazen. Artikel twee gaat over wat er gebeurt als er een koe meedoet."], ["berta", "Boe."]]},
	{"part": 9, "place": "giethoorn", "name": "Om de hoorn", "goal": "Versla Gids Gijs en Berta. Wie wint, mag blazen", "type": "race", "mode": "boat", "kind": "boat", "at": 236, "metres": 1240, "rivals": [["gijs", 24.4, 2.4], ["berta", 23.0, -2.4]], "stars": [0, 2, 5], "unit": "voorsprong",
		"before": [["gijs", "Dames en heren, links ziet u een verliezer! Rechts ziet u niets, want daar vaar ik al!", 1], ["jij", "Een fluisterboot? Die gaat toch zes?", 2], ["gijs", "Deze fluistert heel hard.", 1], ["berta", "Boe."], ["harm", "Ze zegt dat ze meedoet voor de sport.", 1]],
		"after": [["gijs", "Verloren. Links tranen. Rechts ook.", 2], ["jij", "Hoe kwamen jullie eigenlijk aan dat ding?"], ["gijs", "Rommelmarkt. Twee euro vijftig. Van een man die naar zonnebrand rook."], ["truus", "RINUS!", 2], ["truus", "Hier Gijs, een stroopwafel. En nu stil. Neef, blaas.", 1], ["jij", "TOEEEEEET!", 1], ["geert", "Mooi. Dat hoorden ze tot in Beulake.", 1], ["jij", "Hoor je dat ook? Er blaast iemand terug. Van onder het water.", 2], ["truus", "Dat is de echo."], ["jij", "Die speelde een ander liedje."], ["truus", "...", 2], ["geert", "Morgen. We kijken er morgen naar."]]},
	{"part": 10, "place": "beulaker", "name": "Omdraaien, neef", "goal": "Volg de klok door de mist naar de toren", "type": "trip", "mode": "boat", "kind": "boat", "at": 340, "spots": [370, 404, 440, 478], "toll": true, "limit": 75.0, "mood": "mist", "stars": [75, 34, 28], "unit": "tijd",
		"before": [["jij", "Oom, de klok. Hij luidt weer. Altijd om zes uur."], ["geert", "Ik hoor niets."], ["truus", "Je houdt je oren dicht, Geert.", 2], ["geert", "Wij varen niet naar Beulake. Al sinds 1974 niet. Omdraaien, neef.", 2], ["jij", "1974? Net als uw klok?"], ["geert", "...Toeval.", 2], ["truus", "Ga maar kijken, jongen. Vaar op het geluid af. Ik hou hem wel vast."]],
		"after": [["jij", "Er brandt licht in de toren. Het ruikt er naar draadjesvlees.", 2], ["truus", "Naar draadjesvlees. Onder water."], ["jij", "En er hing een theedoek aan de wijzer. Gestreken."], ["geert", "Gestreken, zeg je?", 2], ["truus", "Je wordt wit, Geert.", 1], ["geert", "Dat is de mist."]]},
	{"part": 10, "place": "beulaker", "name": "Flessenpost", "goal": "Vis de zes flessen uit de Beulakerwijde", "type": "trip", "mode": "boat", "kind": "boat", "at": 236, "spots": [262, 292, 322, 352, 384, 416], "props": "fles", "limit": 80.0, "stars": [80, 42, 34], "unit": "tijd",
		"hits": ["1974: Het eten staat klaar. O.", "1981: Het wordt koud. O.", "1995: Ik heb het opgewarmd. O.", "2007: Is die baard nog niet klaar? O.", "2019: Dan geef ik het aan de koe. O.", "Vorige zomer: Dan schrijf ik je neef wel. O."],
		"before": [["siem", "ER ZIT GLAS IN MIJN FUIK. MET BRIEFJES ERIN.", 2], ["jij", "Van wie?"], ["siem", "VAN O. DAT STAAT ERONDER. IK KREEG ER IN 1981 OOK AL EEN.", 2], ["jij", "En dat zegt u nu pas?", 2], ["siem", "NIEMAND VROEG HET.", 2], ["jij", "O... Mijn kaart was ook van O. 'Kom varen. Neem een koffer mee.'"]],
		"after": [["jij", "Het eten staat klaar. Het wordt koud. Oom, wie is O?"], ["geert", "Je oma ging in 1974 even buiten koken. Ze zei: ik luid de klok wel als het klaar is."], ["jij", "En toen?"], ["geert", "Ik zei: ik kom zo. Ik was nog een motortje aan het afstellen."], ["truus", "Vijftig jaar, Geert?", 2], ["geert", "Het was een lastig motortje."]]},
	{"part": 10, "place": "beulaker", "name": "Niet met lege handen", "goal": "Breng de bitterballen heel naar de toren", "type": "cargo", "mode": "boat", "kind": "boat", "at": 236, "spots": [276, 316, 356, 396, 436, 478], "load": 6, "limit": 90.0, "mood": "storm", "stars": [1, 4, 6], "unit": "ballen",
		"before": [["truus", "Je komt niet met lege handen bij je oma. Zes bitterballen. Vers."], ["wim", "Er staat een zuchtje wind op de Wijde. Met een onderzuchtje.", 1], ["jij", "Hoe hoog zijn de golven, Wim?"], ["wim", "Ik zou je huisdieren vast inlichten.", 2], ["geert", "Zeg maar dat ik eraan kom. Zo."]],
		"after": [["oma", "Eindelijk! Laat je eens bekijken. Mager. Heb je de koffer bij je?", 1], ["jij", "Die ligt in de sloot. Bent u... woont u hier?"], ["oma", "De keuken is droog. Meestal. En de buren zijn stil.", 1], ["jij", "Blies u ook terug op die hoorn?"], ["oma", "Op de gieter. Berta brengt zondags melk. Keurig meisje. Zegt altijd dank je.", 1], ["jij", "ZIE JE WEL!", 2]]},
	{"part": 10, "place": "beulaker", "name": "Artikel 1776", "goal": "Hou de politie 60 seconden weg bij oma", "type": "chase", "mode": "boat", "kind": "boat", "at": 486, "limit": 60.0, "force": [2, 4], "mood": "avond", "stars": [0, 2000, 5000], "unit": "punten",
		"before": [["loes", "Hier woont iemand. In een monument. Onder water. Zonder brievenbus.", 2], ["rinus", "Ik zeg: hotel. Onderwaterhotel. Mevrouw mag blijven, als bezienswaardigheid.", 1], ["oma", "Wie is die roze meneer?", 2], ["wouter", "In naam der wet en van artikel 1776: deze toren wordt ontruimd!", 2], ["jij", "Oma, blijf koken. Ik hou ze wel bezig."]],
		"after": [["wouter", "Stop maar. Stop. Ik ruik draadjesvlees."], ["oma", "Wouter? Kleine Wouter van de sluis? Heb je je handen gewassen?", 1], ["wouter", "...Nee, mevrouw.", 2], ["loes", "Artikel 1776, lid twee. Wie luidt voor het eten, mag blijven. Het staat er echt.", 1], ["oma", "Iedereen is welkom. Maar Geert haal ik zelf wel op.", 1]]},
	{"part": 10, "place": "beulaker", "name": "Te laat voor het eten", "goal": "Wees eerder bij de toren dan oma en Rinus", "type": "race", "mode": "boat", "kind": "boat", "at": 230, "metres": 1000, "rivals": [["oma", 24.4, 2.4], ["rinus", 23.0, -2.4]], "mood": "avond", "film": "slot", "stars": [0, 1.5, 4], "unit": "voorsprong",
		"before": [["oma", "Zo. De laatste aan tafel doet de afwas.", 1], ["jij", "Oma, is dat een theeblad? Met een motor?", 2], ["oma", "Van Geert zijn werkbank. Hij was er nog mee bezig, dus ik heb hem afgemaakt.", 1], ["geert", "Mam.", 2], ["oma", "Vijftig jaar, Geert. Vijftig! Gas!", 2]],
		"after": [["jij", "Eerste! Ik hoef niet af te wassen!", 1], ["oma", "Je stuurt als je moeder en je springt als ik. Goed zo.", 1], ["geert", "Mam. Sorry. Ik kwam zo.", 2], ["oma", "Hier. Het sleuteltje van opa's klok. Dat had ik nog in mijn schort. Ik dacht: tijd heeft hij blijkbaar genoeg.", 1], ["geert", "Hij loopt weer.", 1], ["jij", "En die kaart? Waarom moest ik een koffer meenemen?"], ["oma", "Voor mij, jongen. Ik wil naar huis. Maar eerst eten we.", 1]]},
	{"part": 11, "name": "Instappen", "goal": "Haal je vrienden op en breng ze naar De Natte Hap", "type": "friends", "mode": "boat", "kind": "boat", "at": 346, "quay": 364, "to": "snack", "where": "De Natte Hap", "limit": 150.0, "stars": [0, 30, 60], "unit": "sfeer",
		"before": [["jij", "Oom, ik heb drie kaarten verstuurd. 'Kom varen. Neem een koffer mee.'", 1], ["geert", "En?"], ["jij", "Ze staan op de kant. Met drie koffers.", 1], ["oma", "Hebben ze al gegeten?", 2], ["geert", "Rustig aanleggen, neef. Dan springen ze vanzelf. En daarna niet meer rustig.", 1]],
		"after": [["truus", "Drie nieuwe klanten. Ze bestelden bitterballen en vroegen of dit het centrum is.", 1], ["geert", "Van de wereld. Heb je dat erbij gezegd?", 1], ["jij", "En hun koffers?"], ["siem", "DIE LIGGEN IN MIJN FUIK.", 2]]},
	{"part": 11, "name": "Wat kan die bak?", "goal": "Trek je vriend 700 meter achter de boot", "type": "tow", "mode": "boat", "kind": "boat", "at": 402, "swim": 414, "who": 0, "need": 700, "limit": 130.0, "stars": [130, 66, 50], "unit": "tijd",
		"before": [["jij", "Sproet ligt al in het water. Met een plank. En een grote mond.", 1], ["geert", "Rustig erlangs, touw in zijn handen, en dan pas gas."], ["oma", "In de bocht zwaaien ze naar buiten. Daar is de bocht voor.", 1], ["jij", "En als Sproet valt?"], ["oma", "Dan haal je Sproet op, jongen. Zo werkt dat met vrienden."]],
		"after": [["geert", "Zevenhonderd meter. En nog steeds die grote mond.", 1], ["oma", "Dat theeblad van mij was sneller.", 1], ["jij", "Morgen mag u, oma."], ["oma", "Morgen? Ik heb mijn jurk al aan.", 1]]},
	{"part": 11, "name": "Iedereen wil wat", "goal": "Doe vijf dingen die je vrienden vragen", "type": "wish", "mode": "boat", "kind": "boat", "at": 436, "need": 5, "limit": 130.0, "stars": [130, 75, 52], "unit": "tijd",
		"before": [["jij", "De een wil springen, de ander wil op de foto, en de derde wil door het riet.", 2], ["geert", "Dat heet passagiers."], ["truus", "Gewoon doen wat ze roepen. Doe ik ook met het terras. Behalve bij tafel zes."]],
		"after": [["jij", "Vijf wensen. Mijn stuurarm is op.", 1], ["wouter", "Ik heb uw foto gezien. Drie lachende mensen, geen zwemvest.", 2], ["jij", "Is dat een boete?"], ["wouter", "Nee. Ik wilde vragen of ik er ook een mag. Met mijn bordje.", 1]]},
	{"part": 11, "name": "De laatste avond", "goal": "Breng iedereen naar het grote vlot", "type": "friends", "mode": "boat", "kind": "boat", "at": 356, "quay": 372, "swim": 404, "who": 1, "to": "vlot", "where": "het grote vlot", "limit": 170.0, "mood": "avond", "stars": [0, 30, 60], "unit": "sfeer",
		"before": [["oma", "De zon zakt. Iedereen is al op het vlot. Bijna iedereen."], ["jij", "Drie op de kant en Lange ligt in het meer. Dat past nooit in een keer.", 2], ["geert", "Drie in de boot en een aan het touw. Dat pasten wij in 1973 ook.", 1], ["truus", "Met een krat ertussen.", 1], ["oma", "Hup. Het licht wacht op niemand."]],
		"after": [["jij", "Iedereen is er. Echt iedereen.", 1], ["oma", "Kijk ze nou zitten. Dat bedoelde ik met die kaart, jongen.", 1], ["jij", "Met die koffer?"], ["oma", "Die koffer had je nooit nodig.", 1]], "film": "vlot"},
	{"part": 12, "past": 3, "place": "zwartsluis", "name": "Eén klomp", "goal": "Vis de zes klompen uit het Zwarte Water", "type": "trip", "mode": "boat", "kind": "boat", "at": 560, "spots": [596, 634, 672, 710, 744, 774], "props": "klomp", "limit": 80.0, "stars": [80, 44, 36], "unit": "tijd",
		"hits": ["Maat 28: Een kinderklomp", "Maat 41: Er woont een eend in", "Maat 44: Een rechter", "Maat 44: Nog een rechter", "Maat 47: Van een reus", "Maat 44: Weer een rechter"],
		"before": [["jij", "Goedemorgen! Mogen wij erdoor?"], ["sjaak", "WAT ZEG JE?", 2], ["geert", "Dat is Sjaak. De tweelingbroer van Siem. Siem hoort alles, Sjaak hoort niks.", 1], ["sjaak", "MIJN KLOMP IS WEG! De linker! Geen klomp, geen tol. Geen tol, geen sluis.", 2], ["jij", "Een klomp drijft toch?"], ["sjaak", "Natuurlijk is hij duur!"], ["geert", "Ga maar vissen, neef.", 1]],
		"after": [["jij", "Zes klompen. Drie rechter, een van een reus en een met een eend.", 1], ["sjaak", "Ik zoek een linker.", 2], ["jij", "Van wie zijn die rechter dan allemaal?"], ["sjaak", "Van mij. Ik verlies altijd de linker eerst, dan gooi ik de rechter erachteraan.", 1]]},
	{"part": 12, "place": "zwartsluis", "name": "Op de pof", "goal": "Gooi bij zes huizen de rekening op de kant", "type": "deliver", "mode": "boat", "kind": "boat", "at": 6, "spots": [28, 52, 76, 96, 120, 138], "limit": 80.0, "stars": [80, 48, 38], "unit": "tijd", "gift": "Rekening!", "bag": Color(0.94, 0.93, 0.86), "thanks": ["Vijftig jaar tol?!", "Ik heb nooit een boot gehad!", "Mag het in knopen?", "Au! Met rente ook nog!", "Dat was mijn vader!", "Ik ben niet thuis!"],
		"before": [["sjaak", "Een nieuwe klomp kost geld. En de halve stad vaart hier al vijftig jaar op de pof."], ["jij", "Hoeveel staat er open?"], ["sjaak", "Zondag open, ja. Maar dan betaalt ook niemand.", 2], ["truus", "Zes rekeningen. Gooi ze op de kant en vaar door. Mensen met een rekening kunnen verrassend hard rennen.", 1]],
		"after": [["jij", "Zes rekeningen bezorgd. Er is betaald met een kip.", 1], ["sjaak", "Een schip? Dat past niet in een klomp."], ["loes", "Goedemiddag. Loes van de Gemeente. Mag ik uw tolvergunning even zien?", 1], ["sjaak", "Ja, mooi weer hè.", 1]]},
	{"part": 12, "place": "zwartsluis", "name": "Zwart water, zwart geld", "goal": "Hou de tolkist 60 seconden uit handen van de politie", "type": "chase", "mode": "boat", "kind": "boat", "at": 868, "limit": 60.0, "force": [2, 4], "mood": "avond", "stars": [0, 2500, 6000], "unit": "punten",
		"before": [["loes", "Tol heffen zonder vergunning. Sinds 1623. Die kist is in beslag genomen.", 2], ["wouter", "In naam der wet en der klompen!", 2], ["jij", "Waarom staat die kist in MIJN boot?", 2], ["sjaak", "HIJ IS NIET TE HARD, HOOR! VAAR MAAR DOOR!", 1], ["geert", "Je hoort het, neef.", 1]],
		"after": [["wouter", "Kist open! En... er zitten knopen in. Alleen maar knopen.", 2], ["loes", "Knopen zijn geen geld. Dan is het ook geen tol.", 1], ["wouter", "Er ligt een briefje bij. 'Sorry van je klomp. Ik had iets nodig om paling in te bewaren. S.'"], ["sjaak", "S? Dat ben ik zelf.", 2], ["jij", "Of... uw broer.", 1]]},
	{"part": 12, "place": "zwartsluis", "name": "De broers Fuik", "goal": "Wees eerder bij de sluis dan Siem en Sjaak", "type": "race", "mode": "boat", "kind": "boat", "at": 700, "metres": 1180, "rivals": [["siem", 24.6, 2.4], ["sjaak", 23.2, -2.4]], "stars": [0, 2, 5], "unit": "voorsprong",
		"before": [["siem", "IK HEB HEM GELEEND. IN 1974.", 2], ["sjaak", "WAT ZEGT HIJ?", 2], ["jij", "Dat hij hem geleend heeft!"], ["sjaak", "Vijftig jaar niet gesproken, en dan dit!", 2], ["siem", "HIJ HOORDE MIJ GEWOON NIET.", 2], ["truus", "Wie het eerst bij de sluis is, krijgt de klomp. Dan is het maar klaar.", 1]],
		"after": [["jij", "Eerste! Alstublieft, Sjaak. Uw linker.", 1], ["sjaak", "Er zit nog een paling in.", 1], ["siem", "DIE IS VOOR JOU. HIJ HEET SJAAK.", 1], ["sjaak", "...Dat hoorde ik.", 1], ["geert", "Vijftig jaar. Allebei even eigenwijs."], ["oma", "Van wie zou jij dat toch kennen, Geert?", 1], ["sjaak", "Vooruit. De sluis is open. Voor de neef gratis!", 1], ["jij", "Echt?", 1], ["sjaak", "Vijftig, zei ik!", 2]]},
	{"part": 13, "past": 3, "place": "kalenberg", "name": "Allemaal links", "goal": "Vis de zes laarzen van Riet uit de petgaten", "type": "trip", "mode": "boat", "kind": "boat", "at": 330, "spots": [360, 390, 420, 448, 476, 500], "props": "laars", "limit": 80.0, "stars": [80, 42, 34], "unit": "tijd",
		"hits": ["Links: Er zit een sok in", "Links: Er zit een halve vis in", "Links: Er zit een kikker in", "Rechts! O nee: Hij lag op zijn kop", "Links: Nog warm", "Links: Met kleine tandjes erin"],
		"before": [["geert", "Kalenberg, neef. De gracht is hier de hoofdstraat, en het riet de hoofdzaak."], ["jij", "Goedemorgen! Bent u Riet?"], ["riet", "Ja."], ["geert", "Rietsnijder. Al vijfenveertig jaar. Ze zegt één woord per keer, dan gaat ze langer mee.", 1], ["riet", "Laars.", 2], ["jij", "Eerst een klomp en nu een laars. Raakt hier ooit iemand iets rechts kwijt?", 1], ["riet", "Nee."]],
		"after": [["jij", "Zes laarzen, allemaal links. En er staan tandjes in.", 2], ["truus", "Kleine tandjes. Dan is het Siem niet, die heeft er nog maar twee.", 1], ["riet", "Hm.", 1], ["geert", "Zo! Ze heeft een praatbui.", 1]]},
	{"part": 13, "place": "kalenberg", "name": "Zes daken", "goal": "Gooi bij zes huizen een bos riet op de kant", "type": "deliver", "mode": "boat", "kind": "boat", "at": 8, "spots": [26, 48, 70, 96, 118, 136], "limit": 80.0, "stars": [80, 34, 27], "unit": "tijd", "gift": "Riet!", "bag": Color(0.86, 0.70, 0.34), "thanks": ["Au! Dat prikt!", "Er zit een muis in!", "Eindelijk weer droog!", "Ik heb dakpannen!", "Recht in de soep!", "Kan dat ook zachter?"],
		"before": [["riet", "Dak."], ["jij", "Dak?"], ["geert", "Zes huizen met een gat in het dak. Zij snijdt, jij bezorgt."], ["truus", "Gewoon op de kant gooien. Als ze Au roepen is het aangekomen.", 1], ["riet", "Raak."], ["jij", "Was dat een vraag?"], ["riet", "Nee."]],
		"after": [["jij", "Zes keer raak. Een mevrouw heeft dakpannen. Nu heeft ze ook riet.", 1], ["riet", "Mooi.", 1], ["wouter", "Goedemiddag. Er is aangifte gedaan van gepiep. Vannacht. Uit een laars.", 2], ["riet", "Hm.", 2]]},
	{"part": 13, "place": "kalenberg", "name": "Gepiep in de nacht", "goal": "Volg het spoor van de laarzendief", "type": "trip", "mode": "boat", "kind": "boat", "at": 556, "spots": [590, 624, 658, 694, 730, 766], "limit": 90.0, "mood": "nacht", "stars": [90, 48, 39], "unit": "tijd",
		"hits": ["Een spoor: Natte pootjes", "Een spoor: Een halve vis", "Een spoor: De andere helft", "Een spoor: Wol van een sok", "Een spoor: Gepiep in het riet", "Gevonden!: Daar beweegt iets"],
		"before": [["jij", "Vannacht liggen we op de loer. Heel stil."], ["riet", "Zacht."], ["jij", "Praten?"], ["riet", "Motor.", 2], ["geert", "Volg het spoor, neef. En niet gillen als het een monster is.", 1]],
		"after": [["jij", "Het is een otter! Met zes kleintjes. En ze slapen elk in een laars.", 1], ["geert", "Otters. Jarenlang zat er hier niet een meer. En nu zijn ze terug.", 1], ["jij", "Maar waarom altijd de linker?"], ["riet", "Rechts tocht.", 1], ["geert", "Twee woorden!", 2], ["rinus", "Baby-otters? OTTERLAND! Met een achtbaan!", 1]]},
	{"part": 13, "place": "kalenberg", "name": "Otterland", "goal": "Wees eerder bij Loes dan Rinus", "type": "race", "mode": "boat", "kind": "boat", "at": 10, "metres": 900, "rivals": [["rinus", 24.6, 2.4]], "stars": [0, 1.5, 4], "unit": "voorsprong",
		"before": [["rinus", "Een achtbaan, popcorn, en elk uur otterworstelen. Ik haal nu de vergunning!", 1], ["riet", "NEE.", 2], ["geert", "Zo hard heb ik haar nog nooit gehoord.", 2], ["loes", "Wie het eerst bij mijn boot is, krijgt het eerste formulier. Zo staat het in de regels."], ["riet", "Vaar.", 2]],
		"after": [["loes", "De neef is eerst. Dan schrijf ik op: stil gebied. Geen achtbaan. Maximaal zes.", 1], ["wouter", "Zes? ZES? Daar heb ik toevallig een bordje voor.", 1], ["jij", "En uw laarzen, Riet?"], ["riet", "Het riet praat de hele dag, jongen. Je moet alleen je motor even uitzetten.", 1], ["geert", "Veertien woorden. Dat was haar hele jaarvoorraad.", 2], ["jij", "Ze heeft wel gelijk. Luister maar."], ["riet", "Ssst.", 1]]},
	{"part": 14, "place": "kalenberg", "name": "De bonte was", "goal": "Haal achter de boot vijf waslijnen leeg", "type": "yard", "yard": ["laundry"], "what": "laundry", "word": "Waslijnen", "need": 5, "mode": "board", "kind": "boat", "plank": "kneeboard", "at": 0, "limit": 95.0, "stars": [95, 72, 54], "unit": "tijd",
		"before": [["truus", "Ik had alles in één keer gewassen. Tafelkleden, gordijnen, en Geerts vlag van de Gouden Fuik."], ["geert", "MIJN VLAG? Op hoeveel graden?", 2], ["truus", "Zestig.", 1], ["jij", "En waar is hij nu?"], ["truus", "Weggewaaid. Naar Kalenberg. Daar hangen ze alles wat ze vinden netjes aan de lijn."], ["riet", "Netjes."], ["jij", "Dan bel ik even aan."], ["geert", "Aanbellen? Pak je plank.", 1]],
		"after": [["jij", "Vijf lijnen. Drie lakens, een gordijn, en iets heel groots met bloemetjes.", 1], ["oma", "Dat zocht ik al sinds Pasen!", 1], ["geert", "En mijn vlag?", 2], ["riet", "Giethoorn."], ["geert", "Eén woord, en het is meteen raak.", 1]]},
	{"part": 14, "place": "giethoorn", "name": "Een vlag op tafel", "goal": "Trek op vier terrasjes het kleed van tafel", "type": "yard", "yard": ["terrace"], "what": "terrace", "word": "Terrasjes", "need": 4, "mode": "board", "kind": "boat", "plank": "plank", "at": 0, "limit": 95.0, "stars": [95, 62, 46], "unit": "tijd",
		"before": [["gijs", "En hier links ziet u een antiek tafelkleed. Met een fuik erop. Zeventiende eeuw!"], ["geert", "Dat is mijn vlag! Uit 1987!", 2], ["jij", "Op welk terras lag hij?"], ["gijs", "Dat zeg ik niet. Dat is de grote tour, die kost twaalf euro."], ["truus", "Dan trek je ze gewoon allemaal van tafel. Doe ik na sluitingstijd ook.", 1]],
		"after": [["jij", "Vier terrasjes. Geen vlag. Wel drie stukken appeltaart.", 1], ["geert", "Met slagroom?", 1], ["gijs", "Die vlag? Die hangt allang aan de brug. Voor de foto's."], ["jij", "Welke brug?"], ["gijs", "Dat is de héle grote tour.", 1]]},
	{"part": 14, "place": "giethoorn", "name": "Over de brug", "goal": "Spring over drie bruggen en gris de vlag mee", "type": "yard", "yard": ["brug"], "what": "brug", "word": "Bruggen", "need": 3, "mode": "board", "kind": "boat", "plank": "wakeboard", "at": 0, "limit": 95.0, "stars": [95, 55, 33], "unit": "tijd",
		"before": [["geert", "Een vlag aan een brugleuning. Daar kom je niet bij."], ["oma", "Met een theeblad wel. Ik deed het in 1961.", 1], ["jij", "Over een brug? Achter een boot?", 2], ["oma", "Truus heeft trampolines neergezet. Drijvende. Vlak voor de brug. En niet naar beneden kijken, daar staan toeristen."], ["truus", "Geleend. Van kinderen die toch op school zitten.", 1]],
		"after": [["jij", "HEBBES!", 1], ["wouter", "Over een brug springen. Daar heb ik geen bordje voor.", 2], ["loes", "Dan mag het dus.", 1], ["wouter", "Nog niet. Ik heb nog GEEN bordje.", 2], ["geert", "Kom maar gauw hier met die vlag.", 1]]},
	{"part": 14, "name": "De vlag in top", "goal": "Laat de vlag zien aan de hele Wieden", "type": "score", "flag": true, "mode": "board", "kind": "boat", "plank": "kneeboard", "at": 0, "limit": 75.0, "stars": [2500, 7000, 15000], "unit": "punten",
		"before": [["truus", "Heel Belt-Schutsloot zit op de steiger. Ik heb gezegd dat de vlag komt."], ["geert", "Bind hem om, neef. Als een cape.", 1], ["jij", "Hij is wel een beetje klein."], ["truus", "Zestig graden.", 1], ["geert", "Hij is niet klein. Hij is van dichtbij."]],
		"after": [["truus", "Staande ovatie! Nou ja, ze wilden toch al naar huis.", 1], ["geert", "In 1987 was hij groter dan mijn boot.", 2], ["oma", "In 1987 was jij ook groter dan je boot, jongen. Tenminste, dat zei je.", 1], ["jij", "Zal ik hem in de mast hangen?"], ["geert", "Nee. Hou jij hem maar. Hij past jou precies.", 1], ["riet", "Mooi.", 1]]},
	{"part": 15, "past": 3, "name": "De inboedel van Sjaak", "goal": "Breng minstens drie stukken huisraad over", "type": "move", "mode": "boat", "kind": "boat", "at": 58, "stars": [3, 5, 6], "unit": "stukken",
		"before": [["sjaak", "IK GA VERHUIZEN!", 1], ["jij", "Waar naartoe?"], ["sjaak", "Nee, niet morgen. Vandaag!", 2], ["geert", "Naar Riet. In Kalenberg. Zij vindt alleen linkerlaarzen, hij verliest alleen linkerklompen. Dat moest er een keer van komen.", 1], ["riet", "Links.", 1], ["siem", "ZIJN SPULLEN STAAN AL VIJFTIG JAAR IN MIJN SCHUUR. NEEM DE PIANO MAAR MEE.", 2], ["jij", "Is alles goed vastgebonden?"], ["siem", "NEE."]],
		"after": [["jij", "Aan de overkant! Bijna alles is nog droog.", 1], ["sjaak", "Mooi klokje, hè? Hij loopt al vijftig jaar achter."], ["geert", "Net als jij, Sjaak.", 1], ["sjaak", "Wat zeg je?", 2], ["geert", "NIKS."]]},
	{"part": 15, "place": "giethoorn", "name": "U bent uitgenodigd", "goal": "Gooi bij zes huizen de uitnodiging op de kant", "type": "deliver", "mode": "boat", "kind": "boat", "at": 90, "spots": [108, 128, 150, 172, 196, 220], "limit": 80.0, "stars": [80, 34, 27], "unit": "tijd", "gift": "Uitnodiging!", "bag": Color(0.92, 0.62, 0.70), "thanks": ["Is er taart?", "Wie is Sjaak?", "Mag de hond ook mee?", "Ik neem een linkersok mee!", "Au! Dat is dik papier!", "Ik ken ze niet, maar ik kom!"],
		"before": [["truus", "Een housewarming. In een rietdekkershuis. Ik noem het liever een brandoefening.", 1], ["jij", "Wie komen er allemaal?"], ["riet", "Zes."], ["sjaak", "ZESTIG? Gezellig!", 1], ["truus", "Zes uitnodigingen, neef. Voor haar familie in Giethoorn. Er staat niets op, behalve 'Kom'.", 1]],
		"after": [["jij", "Zes keer raak. Ze komen allemaal.", 1], ["riet", "Oei.", 2], ["gijs", "En hier ziet u een echte lokale uitnodiging! Vijf euro per foto!", 1], ["jij", "Gijs heeft er tachtig bijgedrukt.", 2]]},
	{"part": 15, "name": "Het vrijgezellenfeest", "goal": "Gooi de feestgangers van de banaan", "type": "banana", "mode": "boat", "kind": "boat", "at": 0, "limit": 75.0, "stars": [1200, 4500, 10000], "unit": "punten",
		"before": [["siem", "MIJN BROER GAAT DE DEUR UIT. DAAR HOORT EEN FEEST BIJ.", 1], ["rinus", "Ik heb een banaan geregeld! Opblaasbaar. Vier personen. Bijna geen gat.", 1], ["jij", "En wat is de bedoeling?"], ["rinus", "Dat ze er na afloop NIET meer op zitten.", 1], ["wouter", "Is daar een vergunning voor?", 2], ["loes", "Voor fruit niet.", 1]],
		"after": [["jij", "Iedereen is nat. Ik denk dat het geslaagd is.", 1], ["sjaak", "WAT EEN MOOIE BANAAN!", 1], ["siem", "DAT ZEI IK IN 1974 AL.", 1], ["geert", "Ze praten weer hoor. Al is het over fruit.", 1]]},
	{"part": 15, "place": "kalenberg", "name": "Links bij links", "goal": "Breng de piano en de rest naar het huis van Riet", "type": "move", "keep": "piano", "mode": "boat", "kind": "boat", "at": 22, "limit": 130.0, "stars": [4, 5, 6], "unit": "stukken",
		"before": [["riet", "Piano.", 1], ["jij", "Speelt u?"], ["riet", "Nee."], ["sjaak", "Ik wel! Heel hard. Dan hoor ik het zelf ook.", 1], ["geert", "Nog een keer door de bocht, neef. En die piano MOET droog blijven. Anders zegt ze straks een hele zin.", 2]],
		"after": [["sjaak", "Hij past precies naast het raam. En mijn klomp past precies naast jouw laars.", 1], ["riet", "Allebei links.", 1], ["sjaak", "Dat hoorde ik.", 1], ["oma", "Kijk. Dat je zolang iets kwijt bent, en dat iemand anders het al die tijd staat te bewaren.", 1], ["geert", "Zit u te huilen, moeder?", 2], ["oma", "Er zit een otter in mijn oog.", 1], ["wouter", "Ik wil niet storen, maar er staan tachtig toeristen voor de deur.", 2], ["riet", "Kom.", 1]]},
]
const COLUMN := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 paint = vec3(1.0, 0.55, 0.13);
void fragment() { ALBEDO = paint; ALPHA = mix(0.12, 1.0, smoothstep(16.0, 50.0, -VERTEX.z)) * pow(clamp(UV.y * 2.0, 0.0, 1.0), 2.2) * 0.42 * (0.8 + 0.2 * sin(t * 4.0 + UV.y * 30.0)); }
"

## One new thing at a time: what each job teaches, told when it starts.
const TIPS := {
	"De inboedel van Sjaak": "Niets staat vast. Valt er iets af? Gas los, en vaar er vlak langs",
	"Het vrijgezellenfeest": "Hard erin en scherp de bocht om. Zwemmers haal je op met je gas los",
	"Aangespoeld": "Beide duimen tegelijk is springen: zo kom je over een boomstam",
	"Krentenbrood": "Duim laag op het scherm stuurt scherp, halverwege stuurt flauw",
	"Zes is zes": "Tweede duim erbij houden remt. Blijf vasthouden en je ligt stil",
	"De fuik van Siem": "Door het riet kan ook: jij gaat trager, maar je bent er niet te zien",
	"Truus wil een show": "Neem een schans en veeg een keer in de lucht. Druppel in het groen is goed landen",
	"Rinus Reuring": "Strak langs de kant een scherpe bocht, dat geeft vaart. Vaar vloeiend door voor flow",
	"Achter Ome Geert": "Zwaai naar buiten, stuur terug en spring precies op de top van de hekgolf",
	"Foldertje erbij": "Over een bootje heen springen telt ook. De kromme wilgen langs de kant zijn je schans",
	"Het verdwenen bord": "De kegels op het kaartje zijn hun ogen. Blauw zoekt, rood ziet je. In smalle sloten win jij",
	"Bewijs": "De consoleboot is snel maar zwaar: stuur eerder in. Op open water houden ze je bij",
	"Zwaailicht in de nacht": "Stil tegen de kant of in het riet vaart de politie zo voorbij",
	"De Gouden Fuik": "Alles bij elkaar: schansen, korte bochten en doorvaren",
	"Instappen": "Leg stil naast je vrienden. Sprongen en drift maken sfeer, botsen kost sfeer",
	"Wat kan die bak?": "Te hard getrokken? Stuur recht zolang je vriend in de lucht hangt",
	"Eén klomp": "Neem de bochten ruim, dan ligt de volgende klomp al recht voor je",
	"Zwart water, zwart geld": "De sluis ligt vlakbij, zie het kaartje. Als de deuren achter jou dichtgaan, staan zij buiten",
	"Allemaal links": "In open water mag het gas erop. Kijk al naar de volgende laars",
	"De bonte was": "De lichtzuil wijst de volgende lijn aan. Over de kant glijden mag, tegen een boom niet",
	"Een vlag op tafel": "Stuur vroeg naar buiten: het touw brengt je tot in de tuin",
	"Over de brug": "Glij over de trampoline onder de lichtzuil: die gooit je over de brug",
	"Gepiep in de nacht": "De sloten zijn smal en donker. Volg het licht en stuur vroeg in",
	"Iedereen wil wat": "Bovenin staat wat ze willen. Een drift is hard insturen en even vasthouden",
}
const OMA := {0: Color(0.86, 0.66, 0.56), 1: Color(0.36, 0.30, 0.62), 2: Color(0.36, 0.30, 0.62), 4: Color(0.94, 0.94, 0.95)}
## How much better Ome Geert has made the engine by then.
const TUNES := [1.0, 1.04, 1.08, 1.11]
var _lost := 0          # bitterballen overboard
var _dropped := -9.0
signal finished(good: bool, stars: int, value: float, why: String)

var main: Node
var done := {}
## How often you have lost a job you have never won. Nobody has to get stuck: every time it becomes a little kinder.
var tries := {}
const KINDEST := 4
## What the rivals take off their speed after one, two, three lost races.
const SLOWER := [0.0, 0.08, 0.19, 0.30, 0.38]
## Number of the job that runs, or -1.
var now := -1
var job: Dictionary = {}
var time := 0.0
var count := 0
var running := false
var rivals: Array = []
var _spots: Array = []
var _ring: Node3D
var _folk: Array = []
var _cake: Node3D          # on the bow, see taart.gd
var _hearth := Vector2.ZERO
var _lights: Node3D        # the lanterns, see lampion.gd
var _paper: Array = []     # the posters on the ramps
var _throws: Array = []
## How warm it was the last time oma shouted.
var _told := -1
var _props: Array = []       # lanterns on the water
var _toll := 0.0
var _mine := 0.0
var _last := 0
var _place := 1
var _tail := 0.0
var _glad := 0.0
var _far := 0.0           # how much of the rope we counted already
var _bags: Array = []


func setup(new_main: Node) -> void:
	main = new_main
	_ring = Node3D.new()
	add_child(_ring)
	var tube := CylinderMesh.new()
	tube.top_radius = 3.0
	tube.bottom_radius = 3.0
	tube.height = 14.0
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 28
	tube.rings = 1
	var m: ShaderMaterial = main.world._shader(COLUMN)
	World.add(_ring, tube, m, Vector3(0, 7, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hoop := TorusMesh.new()
	hoop.inner_radius = 2.8
	hoop.outer_radius = 3.1
	hoop.rings = 32
	hoop.ring_segments = 5
	World.add(_ring, hoop, World.material(Color(1.0, 0.60, 0.15), 1.0), Vector3(0, 0.15, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false


## Every job there is: first the stories of the village, then the summer with the raft. The numbers stay as they are: what
## somebody has done is kept by number.
static var JOBS: Array = VILLAGE + Zomer.JOBS
static var LEARN: Dictionary = TIPS.merged(Zomer.LEARN)
## Where the summer begins.
static var FIRST: int = VILLAGE.size()


## What is done of the summer, counted from its first job.
func summer() -> Dictionary:
	var out := {}
	for k in done: if int(k) >= FIRST: out[int(k) - FIRST] = true
	return out


## How many weekends there are on the raft.
static var WEEKENDS := (JOBS.size() - FIRST) / 4


## Is the raft itself finished? The last weekend is an encore.
func summer_over() -> bool: return range(Zomer.SUMMER).all(func(k): return done.has(FIRST + k))


func total() -> int:
	var n := 0
	for k in done: n += int(done[k])
	return n


func rank() -> String:
	var name := ""
	for r in RANKS:
		if total() >= r[0]: name = r[1]
	return name


## The first job that is not done yet, or the last one.
func next_job() -> int:
	for i in range(FIRST, JOBS.size()):
		if not done.has(i): return i
	return JOBS.size() - 1


## The same for the stories of the village.
func next_old() -> int:
	for i in FIRST:
		if not done.has(i): return i
	return FIRST - 1


## What to play after this one: the next in its own story that you have not done yet. -1: that was all.
func after(i: int) -> int:
	if i < FIRST: return i + 1 if i + 1 < FIRST else -1
	var n := next_job()
	return -1 if done.has(n) else n


func open(i: int) -> bool:
	return may(i, done)


## The winter jobs may be played around Christmas without finishing the rest first; the one at the lock once you know how to sail.
static func may(i: int, finished_: Dictionary) -> bool:
	if i >= FIRST:
		var k := (i - FIRST) % 4
		var start := i - k
		if finished_.has(i) or i == FIRST: return true
		if k == 3: return range(start, i).all(func(q): return finished_.has(q))
		return finished_.has(FIRST) if start == FIRST else finished_.has(start - 1)
	return i == 0 or finished_.has(i - 1) or finished_.has(i) or JOBS[i].has("early") and World.december() or JOBS[i].has("past") and finished_.has(JOBS[i].past)


static func tune(part: int) -> float:
	if part >= 16: part -= 16
	return TUNES[clampi(part, 0, TUNES.size() - 1)]


## The part you have got to by now.
func part() -> int:
	return clampi(maxi(JOBS[next_old()].part, JOBS[next_job()].part - 16), 0, 99)


func clear() -> void:
	now = -1
	if job.get("type") == "kalender": main.kalender.stop()
	if main and main.world: main.world.late = 0.0
	if main and main.sky and main.sky.task != "": main.sky.reset()
	if main and main.life and main.life.surfers: main.life.surfers.board(false)
	if job.has("lights"): main.world.lights(1.0)
	job = {}
	running = false
	if main and main.course: main.course.stop()
	_ring.visible = false
	for n in _folk: n.node.queue_free()
	if main and main.chicks.led: main.chicks.reset()
	if _lights:
		_lights.stop()
		_lights.queue_free()
		_lights = null
	if _cake:
		_cake.stop()
		_cake.queue_free()
		_cake = null
	for n in _paper: n.queue_free()
	_paper.clear()
	for n in _throws: n.node.queue_free()
	for r in rivals: r.queue_free()
	for n in _props + _bags: n.queue_free()
	_bags.clear()
	if main and main.life and main.life.guests:
		main.life.guests.reset()
		main.life.mate.reset()
	_props.clear()
	_toll = 0.0
	_folk.clear()
	_throws.clear()
	rivals.clear()
	_spots.clear()


func mercy(i: int) -> int:
	return 0 if done.has(i) else mini(tries.get(i, 0), KINDEST)


## The same for whatever is not in the job itself: how fast a suspect sails, how firmly things stand on the barge.
func mild() -> int:
	return mercy(now) if now >= 0 else 0


## The same job for somebody who has lost it `n` times: slower rivals, more time, fewer points, a shorter chase.
static func kinder(j: Dictionary, n: int) -> Dictionary:
	if n <= 0: return j
	var out := j.duplicate(true)
	for r in out.get("rivals", []): r[1] *= 1.0 - SLOWER[n]
	if j.unit in ["punten", "sfeer"]: out.stars = j.stars.map(func(s): return int(snappedf(s * (1.0 - 0.16 * n), 50.0 if j.unit == "punten" else 1.0)))
	if j.type == "move": out.stars[0] = maxi(j.stars[0] - n, 2)
	if j.type in ["yard", "snow", "pass", "bel"]: out.need = maxi(j.need - n / 2, 1)
	if j.type == "golf":
		out.need = j.need - n
		out.goal = j.goal.replace(str(j.need), str(out.need))
	if j.type == "slinger":
		out.stars = j.stars.map(func(s): return s - 15 * n)
		out.goal = j.goal.replace(str(j.stars[0]), str(out.stars[0]))
	if j.type == "zeil" and n > 1:
		# The last one but one does as well, in the end.
		if not j.has("lady"):
			out.stars[0] = 1
			out.goal = "Zeil de wedstrijd uit"
	if j.type == "fierljep":
		out.stars = j.stars.map(func(s): return s - 0.8 * n)
		out.goal = j.goal.replace("%d meter" % j.stars[0], ("%.1f meter" % out.stars[0]).replace(".", ","))
	if j.type == "kalender":
		out.stars = j.stars.map(func(s): return s - 40 * n)
		out.goal = j.goal.replace(str(j.stars[0]), str(out.stars[0]))
	if j.type == "helling":
		out.stars = j.stars.map(func(s): return s - 20 * n)
		out.goal = j.goal.replace(str(j.stars[0]), str(out.stars[0]))
	if j.type == "plak": out.need = maxi(j.need - n / 2, 1)
	if j.type == "stoet": out.limit = j.limit * (1.0 + 0.12 * n)
	if j.type in ["glij", "steek"]:
		out.need = maxi(j.need - (n + 1) / 2, 1)
		if out.need != j.need: out.goal = j.goal.replace("drie", ["", "één", "twee"][out.need]) if j.need == 3 else j.goal.replace("twee glijbanen", "één glijbaan")
		if j.type == "steek": out.stars = [out.need, j.stars[1], j.stars[2]]
	if j.type == "schip": out.need = maxi(j.need - n / 2, 1)
	if j.type == "cargo": out.load = j.load + n
	# Fewer police, and they start further from their worst.
	if j.has("force"):
		out.force[0] = maxi(j.force[0] - n / 2, 1)
		out.force[1] = maxi(j.force[1] - n, out.force[0])
	if j.get("need", j.stars[0]) == 3 and out.get("need", out.stars[0]) == 2: out.goal = j.goal.replace("drie", "twee")
	if j.has("limit"):
		var by: float = 1.0 - 0.12 * n if j.type == "chase" else 1.0 if j.type in ["score", "banana", "fight"] else 1.0 + 0.20 * n
		out.limit = snappedf(j.limit * by, 5.0)
		out.goal = j.goal.replace("%d seconden" % j.limit, "%d seconden" % out.limit)
	return out


## What to say about it after losing.
func comfort(why := "") -> String:
	if why == "Gepakt!" and job.type != "chase": return "Volgende keer komt er minder politie" if job.has("force") else ""
	match job.type:
		"race": return "Volgende keer vaart %s wat rustiger" % rivals[0].name_ if rivals.size() == 1 else "Volgende keer varen ze wat rustiger"
		"score", "banana", "fight": return "Volgende keer hoef je minder te halen"
		"chase": return "Volgende keer hoeft het korter"
		"move": return "Volgende keer staat alles wat vaster"
		"arrest": return "Volgende keer vluchten ze minder hard"
		"golf": return "Volgende keer hoef je minder lang te surfen"
		"cargo": return "Volgende keer krijg je er een bitterbal bij"
		"slinger", "helling": return "Volgende keer hoef je minder te halen"
		"fierljep": return "Volgende keer hoef je minder ver"
		"kalender": return "Volgende keer is Truus sneller tevreden"
		"zeil": return "Volgende keer waait het voor hen wat minder"
		"buut": return "Volgende keer giechelen ze harder"
		"hond", "flesjes": return "Volgende keer krijg je meer tijd"
		"sloot": return "Volgende keer is Wouter sneller moe"
		"optreden": return "Volgende keer zingen we wat harder mee"
		"steek": return "Volgende keer hoeven er minder in het water"
		"ijs": return "Volgende keer krijg je meer tijd"
		"draai": return "Volgende keer krijg je meer tijd"
		"knal": return "Volgende keer tellen ze duidelijker"
		"stoet": return "Volgende keer waait het minder hard"
		"zing": return "Volgende keer zingen we wat sneller"
		"taart": return "Volgende keer plakken we hem vast"
		"bak": return "Volgende keer eet Sproet mee. Die lust alles"
		"mand": return "Volgende keer blijft de mand langer liggen"
		"touw": return "Volgende keer is het touw wat droger"
		"koor": return "Volgende keer slaapt er al een schaap"
		"tent": return "Volgende keer mag hij wat schever staan"
		"keil": return "Volgende keer gooit %s wat minder ver" % main.keil.friend()
	return "Volgende keer krijg je meer tijd" if job.has("limit") else ""


## Puts everything ready; main.gd then shows the conversation and calls go().
const SKY := ["mand", "zwerm", "touw"]
func prepare(i: int) -> void:
	clear()
	main.life.schip.lead(-1)
	now = i
	job = kinder(JOBS[i], mercy(i))
	time = 0.0
	count = 0
	_mine = 0.0
	_bridge = []
	_rung.clear()
	if job.type == "schip": main.life.schip.lead(int(job.at) + 22)
	if job.type in ["bak", "koor"]:
		var there: Array = main.fire.spot(Map.route[HEARTH])
		_hearth = main.fire.pier(there)
	if job.type == "taart":
		_cake = Cake.new()
		_cake.begin(main)
	if job.type in ["zing", "stoet"]:
		_lights = Lampion.new()
		add_child(_lights)
		_lights.begin(main, job.type)
	if job.type == "tent": main.day._find_field()
	_chat = 5.0
	if job.type == "kuik": main.chicks.lead(job.from, job.to)
	if main.life.surfers:
		main.life.surfers.met.clear()
		main.life.surfers.board(job.type == "tjalk")
		if job.type == "tjalk": main.life.surfers.meet(Map.route[(int(job.at) + 34) % Map.route.size()], main.life.clock)
	_lost = 0
	_told = -1
	_dropped = -9.0
	_place = 1
	_tail = 0.0
	_glad = 0.0
	_far = 0.0
	for s in job.get("spots", []): _spots.append(Vector2(s[0], s[1]) if s is Array else Map.route[s])
	if job.type in SKY: main.sky.lead(job.type, _spots, mild())
	if job.type == "zoek":
		for k in _spots.size(): _props.append(_egg(_spots[k], k))
	if job.has("props"):
		for p in _spots: _props.append(_horn(p) if job.props is String and job.props == "hoorn" else _parasol(p) if job.props is String and job.props == "parasol" else _bottle(p) if job.props is String and job.props == "fles" else _vat(p) if job.props is String and job.props == "vat" else _wreck(p, _props.size()) if job.props is String and job.props == "wrak" else _krat(p) if job.props is String and job.props == "krat" else _shoe(p, job.props) if job.props is String and job.props in ["klomp", "laars"] else _beet(p) if job.props is String and job.props == "biet" else _bale(p) if job.props is String and job.props == "baal" else _gas(p) if job.props is String and job.props == "gas" else _haring(p) if job.props is String and job.props == "haring" else _camper(p) if job.props is String else _lantern(p))
	if job.type in ["deliver", "zing", "stoet"]:
		for k in job.spots.size(): _folk.append(_customer(job.spots[k], k))
	if job.type == "race":
		for d in job.rivals:
			var r := Rival.new()
			add_child(r)
			if d[0] == "barones": r.build("zeilboot", "man", main.duty.CAST.barones[4])
			elif d[0] == "berta": r.build("berta", "koe", {})
			elif d[0] == "gijs": r.build("fluister", "tourist", {0: Color(0.82, 0.58, 0.44), 1: Color(0.12, 0.48, 0.40), 2: Color(0.90, 0.88, 0.80), 4: Color(0.72, 0.36, 0.12), 5: Color(0.12, 0.48, 0.40), 6: Color(0.92, 0.80, 0.30)})
			elif d[0] == "schipper":
				r.build("punter", "man", {})
				r.haunt()
			elif d[0] == "oma":
				r.build("boat", "woman", OMA)
				Rival.tray(r)
			elif d[0] == "geert":
				var c: Array = main.scene.CAST.geert
				r.build(c[0], c[1], c[2])
			elif d[0] == "rinus": r.build("console", "man", {0: Color(0.86, 0.56, 0.38), 1: Color(0.92, 0.90, 0.86), 2: Color(0.75, 0.20, 0.42), 4: Color(0.86, 0.70, 0.32), 3: Color(0.95, 0.94, 0.92)})
			elif d[0] == "sjaak": r.build("visser", "fisher", {1: Color(0.42, 0.44, 0.40), 2: Color(0.10, 0.20, 0.52), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)})
			elif d[0] in ["sproet", "lange", "krullie", "slof"]:
				var c: Array = main.scene.CAST[d[0]]
				r.build({"lange": "fluister", "krullie": "console", "slof": "punter"}.get(d[0], "boat"), c[1], c[2])
			else: r.build("visser", "fisher", {1: Color(0.42, 0.44, 0.40), 2: Color(0.22, 0.30, 0.20), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)})
			r._wake.material_override = main.world._shader(World.WAKE)
			r.name_ = NAMES[d[0]]
			r.line_up(job.at, job.metres, d[1], d[2])
			# Two rows of two.
			if rivals.size() > 1: r.at -= 6.0
			rivals.append(r)
		_last = job.at


func _customer(i: int, k: int) -> Dictionary:
	var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
	var s := Vector2(-d.y, d.x)
	var best := Vector2.ZERO
	# The nearest dry spot beside the water, on whichever side that is.
	for f in range(4, 60):
		for side in [1.0, -1.0]:
			var p: Vector2 = Map.route[i] + s * side * f * 0.5
			if best == Vector2.ZERO and Map.water_distance(p) > 0.9 and Map.road_distance(p) > -9.0:
				var free := true
				for h in Map.near(p, "house") + Map.near(p, "block"):
					if Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 0.8: free = false
				if free: best = p
	if best == Vector2.ZERO: best = Map.route[i] + s * 4.0
	var who := Person.new()
	add_child(who)
	who.wear(["man", "woman", "tourist"][k % 3], {1: [Color(0.75, 0.30, 0.22), Color(0.18, 0.42, 0.55), Color(0.86, 0.66, 0.20)][k % 3], 2: Color(0.25, 0.30, 0.42), 4: [Color(0.62, 0.60, 0.57), Color(0.48, 0.22, 0.10), Color(0.34, 0.20, 0.11)][k % 3]})
	var to := Map.route[i] - best
	who.position = Vector3(best.x, maxf(Map.ground(best), 0.2), best.y)
	who.rotation.y = atan2(-to.x, -to.y)
	return {"node": who, "p": best, "got": false}


func _lantern(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	World.add(n, World.box(1.0, 0.12, 1.0), World.material(Color(0.42, 0.30, 0.18)), Vector3(0, 0.05, 0))
	World.add(n, World.box(0.56, 0.72, 0.56), World.material(Color(1.0, 0.66, 0.26), 1.6), Vector3(0, 0.50, 0))
	for x in [-0.3, 0.3]:
		for z in [-0.3, 0.3]: World.add(n, World.box(0.06, 0.80, 0.06), World.material(Color(0.20, 0.12, 0.08)), Vector3(x, 0.50, z))
	World.add(n, World.cyl(0.52, 0.28, 0.08), World.material(Color(0.55, 0.12, 0.10)), Vector3(0, 1.02, 0))
	return n


## An egg as big as a skippy ball, half in the water. You see it only when you are close: until then somebody shouts.
const PAINTS := [Color(0.94, 0.28, 0.24), Color(0.98, 0.78, 0.20), Color(0.26, 0.60, 0.86), Color(0.42, 0.76, 0.36), Color(0.88, 0.50, 0.80), Color(0.96, 0.52, 0.16), Color(0.40, 0.76, 0.76)]
func _egg(p: Vector2, k: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation = Vector3(0.25, k * 1.3, 0.18)
	var skin := World.material(PAINTS[k % PAINTS.size()], 0.10)
	var band := World.material(Color(0.97, 0.95, 0.88))
	# Slices of an egg, with two bands painted round it.
	var high := [0.0, 0.16, 0.36, 0.56, 0.76, 0.94, 1.08, 1.18]
	var wide := [0.18, 0.36, 0.44, 0.45, 0.40, 0.29, 0.16, 0.02]
	for i in 7: World.add(n, World.cyl(wide[i], high[i + 1] - high[i], wide[i + 1]), band if i in [2, 4] else skin, Vector3(0, (high[i] + high[i + 1]) * 0.5 - 0.22, 0))
	for m in n.get_children(): m.visibility_range_end = 32.0
	return n


## How far the nearest egg is that is still there.
func _nearest_egg() -> float:
	var least := INF
	for k in _spots.size(): if _props[k].visible: least = minf(least, main.boat.pos.distance_to(_spots[k]))
	return least


const WARMTH := [[14.0, "HEET!"], [26.0, "Warm!"], [44.0, "Lauw"], [70.0, "Koud"], [INF, "IJskoud"]]
func _warmth() -> int:
	var far := _nearest_egg()
	return WARMTH.find_custom(func(q): return far < q[0] or q[0] == INF)


## A sugar beet with its leaves still on, as big as a football.
func _beet(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var skin := World.material(Color(0.84, 0.74, 0.56))
	World.add(n, World.cyl(0.40, 0.42, 0.30), skin, Vector3(0, 0.10, 0))
	World.add(n, World.cyl(0.05, 0.50, 0.40), skin, Vector3(0, -0.34, 0))
	World.add(n, World.cyl(0.30, 0.16, 0.14), World.material(Color(0.62, 0.62, 0.36)), Vector3(0, 0.38, 0))
	for k in 7:
		var a := k * TAU / 7.0
		World.add(n, World.box(0.17, 0.72, 0.03), World.material(Color(0.24, 0.46, 0.16) if k % 2 else Color(0.32, 0.54, 0.20)), Vector3(0.20 * cos(a), 0.74, 0.20 * sin(a)), Vector3(0.45 * sin(a), -a + PI * 0.5, -0.45 * cos(a)))
	return n


## A bale of hay, half under, with two strings round it.
func _bale(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = p.x * 1.7
	var tip := Node3D.new()
	n.add_child(tip)
	tip.rotation = Vector3(0.10, 0, 0.14)
	World.add(tip, World.box(1.55, 0.78, 0.85), World.material(Color(0.86, 0.67, 0.25)), Vector3(0, 0.22, 0))
	for k in 5: World.add(tip, World.box(1.50, 0.05, 0.07), World.material(Color(0.95, 0.80, 0.40)), Vector3(0.03 * k, 0.62, -0.34 + 0.17 * k), Vector3(0, 0.10 * (k - 2), 0))
	for s in [-0.42, 0.42]: World.add(tip, World.box(0.06, 0.82, 0.89), World.material(Color(0.72, 0.16, 0.10)), Vector3(s, 0.22, 0))
	return n


## A gas bottle for a balloon, on its side, with its brass tap up in the air.
func _gas(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation = Vector3(0, p.x * 1.3, 0.16)
	var skin := World.material(Color(0.95, 0.42, 0.08))
	World.add(n, World.cyl(0.40, 1.10), skin, Vector3(0, 0.20, 0), Vector3(PI * 0.5, 0, 0))
	for z in [-0.50, 0.50]: World.add(n, World.cyl(0.43, 0.08), World.material(Color(0.72, 0.28, 0.04)), Vector3(0, 0.20, z), Vector3(PI * 0.5, 0, 0))
	World.add(n, World.cyl(0.40, 0.20, 0.16), skin, Vector3(0, 0.20, 0.64), Vector3(PI * 0.5, 0, 0))
	World.add(n, World.cyl(0.07, 0.26), World.material(Color(0.86, 0.66, 0.24)), Vector3(0, 0.20, 0.82), Vector3(PI * 0.5, 0, 0))
	World.add(n, World.box(0.34, 0.07, 0.07), World.material(Color(0.86, 0.66, 0.24)), Vector3(0, 0.20, 0.90))
	World.add(n, World.box(0.42, 0.02, 0.30), World.material(Color(0.97, 0.94, 0.84)), Vector3(0, 0.605, 0))
	World.melt(n)
	return n


## The golden goat's horn, on a small raft with a lamp.
func _horn(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var gold := World.material(Color(0.93, 0.62, 0.10), 0.12)
	World.add(n, World.box(1.9, 0.16, 1.9), World.material(Color(0.42, 0.30, 0.18)), Vector3(0, 0.06, 0))
	World.add(n, World.box(0.9, 0.55, 0.9), World.material(Color(0.62, 0.12, 0.14)), Vector3(0, 0.40, 0))
	# A ram's horn: a long arc, wide at the bell and thin at the tip.
	for i in 16:
		var a := -0.15 + i * 0.175
		var wide := lerpf(0.27, 0.035, pow(i / 15.0, 0.8))
		World.add(n, World.cyl(wide, 0.135, lerpf(0.27, 0.035, pow(minf((i + 1) / 15.0, 1.0), 0.8))), gold if i % 4 else World.material(Color(0.70, 0.46, 0.10)), Vector3(0, 0.88 + 0.72 * sin(a), 0.62 * cos(a) + 0.05), Vector3(-a, 0, 0))
	for x in [-0.85, 0.85]: World.add(n, World.cyl(0.05, 1.3), World.material(Color(0.30, 0.20, 0.12)), Vector3(x, 0.75, 0.85))
	World.add(n, World.box(0.22, 0.26, 0.22), World.material(Color(1.0, 0.80, 0.42), 2.2), Vector3(0.85, 1.48, 0.85))
	return n


## A bottle with a letter in it, on a cork ring with a flag so that you can find it.
func _bottle(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var tip := Node3D.new()
	n.add_child(tip)
	tip.rotation = Vector3(0.35, 0, 0.2)
	tip.scale = Vector3.ONE * 1.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.20, 0.62, 0.36, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.15
	World.add(tip, World.cyl(0.13, 0.62), World.material(Color(0.95, 0.90, 0.76)), Vector3(0, 0.52, 0))
	World.add(tip, World.cyl(0.24, 0.80, 0.22), glass, Vector3(0, 0.50, 0))
	World.add(tip, World.cyl(0.22, 0.26, 0.09), glass, Vector3(0, 1.03, 0))
	World.add(tip, World.cyl(0.09, 0.34), glass, Vector3(0, 1.32, 0))
	World.add(tip, World.cyl(0.10, 0.16), World.material(Color(0.66, 0.46, 0.26)), Vector3(0, 1.55, 0))
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.42
	hoop.outer_radius = 0.72
	hoop.rings = 18
	hoop.ring_segments = 8
	World.add(n, hoop, World.material(Color(0.90, 0.36, 0.16)), Vector3(0, 0.10, 0))
	return n


## A blue oil drum on its side.
func _vat(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	World.add(n, World.cyl(0.42, 1.30), World.material(Color(0.12, 0.38, 0.72)), Vector3(0, 0.18, 0), Vector3(PI * 0.5, 0, 0))
	for z in [-0.62, -0.22, 0.22, 0.62]: World.add(n, World.cyl(0.445, 0.07), World.material(Color(0.07, 0.24, 0.50)), Vector3(0, 0.18, z), Vector3(PI * 0.5, 0, 0))
	World.add(n, World.cyl(0.08, 0.06), World.material(Color(0.92, 0.90, 0.84)), Vector3(0.16, 0.34, 0.66), Vector3(PI * 0.5, 0, 0))
	World.melt(n)
	return n


## Pieces of your own raft, found by others: a little smaller, or the roof would fill the canal.
func _wreck(p: Vector2, i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var m := MeshInstance3D.new()
	m.mesh = main.vlot.part(["dak", "hangmat", "bord", "tol", "piano", "vuurkorf", "was", "naam"][i % 8])
	n.add_child(m)
	var box := m.get_aabb()
	var k := minf(1.0, 2.6 / maxf(box.size.x, box.size.z))
	m.scale = Vector3.ONE * k
	m.position = -box.get_center() * k + Vector3(0, box.size.y * 0.5 * k - 0.12, 0)
	n.rotation = Vector3(0.10, i * 1.3, 0.12)
	return n


## An empty crate with a bottle beside it.
func _krat(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var yellow := World.material(Color(0.92, 0.66, 0.10))
	for x in [-0.42, 0.42]: World.add(n, World.box(0.06, 0.52, 0.66), yellow, Vector3(x, 0.24, 0), Vector3(0, 0, 0.2))
	for z in [-0.32, 0.32]: World.add(n, World.box(0.88, 0.52, 0.06), yellow, Vector3(0, 0.24, z), Vector3(0, 0, 0.2))
	World.add(n, World.box(0.86, 0.06, 0.64), World.material(Color(0.45, 0.28, 0.06)), Vector3(0, 0.02, 0), Vector3(0, 0, 0.2))
	for x in [0.95, 1.25]:
		World.add(n, World.cyl(0.10, 0.44), World.material(Color(0.14, 0.40, 0.18)), Vector3(x, 0.10, x - 1.0), Vector3(1.3, x * 3.0, 0))
		World.add(n, World.cyl(0.04, 0.24), World.material(Color(0.14, 0.40, 0.18)), Vector3(x + 0.1, 0.16, x - 0.72), Vector3(1.3, x * 3.0, 0))
	World.melt(n)
	return n


## A herring as long as your arm, on its side, and it is not amused.
func _haring(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var tip := Node3D.new()
	n.add_child(tip)
	tip.rotation = Vector3(0.0, 0.0, 0.35)
	tip.position.y = 0.30
	var silver := World.material(Color(0.74, 0.80, 0.86), 0.25)
	var back := World.material(Color(0.16, 0.30, 0.42), 0.35)
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	World.add(tip, ball, silver, Vector3.ZERO).scale = Vector3(0.38, 0.62, 1.75)
	World.add(tip, ball, back, Vector3(0, 0.13, 0.02)).scale = Vector3(0.30, 0.46, 1.62)
	for s in [-1.0, 1.0]:
		World.add(tip, World.box(0.05, 0.20, 0.52), back, Vector3(0, 0.17 * s, 1.0), Vector3(0.75 * s, 0, 0))
		World.add(tip, ball, World.material(Color(0.97, 0.97, 0.94)), Vector3(0.15 * s, 0.07, -0.60)).scale = Vector3.ONE * 0.15
		World.add(tip, ball, World.material(Color(0.05, 0.05, 0.06)), Vector3(0.20 * s, 0.07, -0.63)).scale = Vector3.ONE * 0.08
	World.add(tip, World.box(0.04, 0.24, 0.34), back, Vector3(0, 0.36, 0.05), Vector3(-0.35, 0, 0))
	World.melt(n)
	return n


## A clog or a boot as big as a bucket, half sunk.
func _shoe(p: Vector2, what: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var shoe: Node3D = load("res://models/%s.glb" % ("klomp" if what == "klomp" else "kaplaars")).instantiate()
	n.add_child(shoe)
	shoe.scale = Vector3.ONE * 1.3
	shoe.rotation = Vector3(0.12, 0, 0.10)
	return n


## A parasol of the terrace, on its side.
func _parasol(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var tip := Node3D.new()
	n.add_child(tip)
	tip.rotation = Vector3(1.15, 0, 0)
	tip.position.y = 0.70
	tip.scale = Vector3.ONE * 1.55
	for i in 8:
		var a := i * TAU / 8.0
		var cloth := World.add(tip, World.box(0.95, 0.05, 1.30), World.material(Color(0.88, 0.20, 0.14) if i % 2 else Color(0.96, 0.94, 0.88), 0.25), Vector3(sin(a) * 0.72, 0.0, cos(a) * 0.72))
		cloth.rotation = Vector3(0.32, a, 0)
		cloth.rotation_order = EULER_ORDER_YXZ
	World.add(tip, World.cyl(0.05, 2.2), World.material(Color(0.60, 0.45, 0.28)), Vector3(0, -0.95, 0))
	return n


## Somebody in an inflatable ring, waving.
func _camper(p: Vector2) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	var k := _props.size()
	var who := Person.new()
	n.add_child(who)
	who.wear(["tourist", "woman", "swimmer"][k % 3], {1: [Color(0.95, 0.80, 0.15), Color(0.20, 0.55, 0.70), Color(0.85, 0.35, 0.25)][k % 3], 2: Color(0.30, 0.45, 0.60)})
	who.position.y = -1.02
	who.snap({})
	n.set_meta("who", who)
	n.scale = Vector3.ONE * 1.35
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.27
	hoop.outer_radius = 0.52
	hoop.rings = 18
	hoop.ring_segments = 8
	World.add(n, hoop, World.material([Color(1.0, 0.45, 0.65), Color(1.0, 0.80, 0.20), Color(0.35, 0.75, 0.95)][k % 3], 0.2), Vector3(0, 0.10, 0))
	return n


## A job with your own friends in it?
func friends() -> bool:
	return now >= 0 and job.type in ["friends", "tow", "wish"]


## Where they want to go.
func place() -> Vector2:
	return {"snack": main.life.guests.Snack.at, "vlot": main.life.feest.MID + Vector2(0, 13), "ons": main.vlot.MID + Vector2(-9, -3)}.get(job.get("to", ""), Vector2(9000, 9000))


## Whoever has to be there, is there: on the bank, in the water or on board. Also after you sailed on without them.
func _call_friends() -> void:
	var guests = main.life.guests
	var mate = main.life.mate
	if job.has("quay") and guests.state == "" and _glad <= 0.0:
		var best: Vector2 = guests._quays[0]
		for q in guests._quays: if q.distance_to(Map.route[job.quay]) < best.distance_to(Map.route[job.quay]): best = q
		guests.appear(best, job.get("many", 3))
		if _bags.is_empty():
			var side: Vector2 = Map.to_bank(best)
			for i in job.get("many", 3):
				var p: Vector2 = best + side * 0.7 + side.orthogonal() * (i - 1) * 0.85
				_bags.append(_bag(Vector3(p.x, maxf(Map.ground(p), 0.12), p.y), i))
	if job.type == "wish" and guests.state == "":
		guests.appear(main.boat.pos, 3)
		guests.board()
	if job.has("swim") and mate.state == "" and _glad <= 0.0:
		var p := Map.route[job.swim]
		mate.appear(p + Map.to_bank(p) * clampf(-Map.water_distance(p) - 2.2, 0.0, 3.0), job.who)


func _bag(p: Vector3, i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	n.rotation.y = i * 1.3
	World.add(n, World.box(0.46, 0.62, 0.26), World.material([Color(0.80, 0.16, 0.14), Color(0.12, 0.42, 0.55), Color(0.90, 0.66, 0.14)][i]), Vector3(0, 0.34, 0))
	World.add(n, World.box(0.03, 0.34, 0.03), World.material(Color(0.2, 0.2, 0.22)), Vector3(-0.14, 0.80, 0))
	World.add(n, World.box(0.03, 0.34, 0.03), World.material(Color(0.2, 0.2, 0.22)), Vector3(0.14, 0.80, 0))
	World.add(n, World.box(0.31, 0.03, 0.03), World.material(Color(0.2, 0.2, 0.22)), Vector3(0, 0.98, 0))
	return n


## Nobody gets off before the one on the rope is there too.
func may_land() -> bool:
	if not running or not job.has("to"): return false
	if not job.has("swim") or main.life.mate.state == "tow" or count > 0: return true
	if main.hud._message <= 0.0: main.hud.say("Nog niet compleet", "%s ligt nog in het water" % main.life.mate.name_())
	return false


## Everybody off.
func home(fun: float) -> void:
	_glad = maxf(fun, 0.01)
	_win()


func go() -> void:
	running = true
	if job.type == "arrest": main.duty.start(job.who, true, 12)
	if job.type == "kalender": main.kalender.begin(main.boat)
	if job.type == "buut": main.verstop.begin(main.boat)
	if job.type == "sloot":
		main.beside = main.pals[1]
		main.beside.begin(job.pal)
	if job.has("force"): main.pursuit.start(job.force[0], job.force[1])


func target():
	if now < 0: return null
	if job.type == "race":
		var n := Map.route.size()
		return Map.route[(job.at + int(job.metres / 4.0)) % n]
	if job.type == "score" and job.mode == "boat": return _ramp()
	if job.type == "yard": return main.gardens.next(main.boat)
	if job.type == "move": return main.sjouw.target()
	if job.type == "banana": return main.banaan.target()
	if job.type == "fight": return main.nat.target()
	if job.type == "snow": return _snowman()
	if job.type == "brug":
		if _bridge.is_empty(): _bridge = _find_bridge()
		return null if _bridge.is_empty() else (_bridge[1] as Vector2) + (_bridge[2] as Vector2) * 7.0
	if job.type == "keil": return Map.route[job.at] if main.boat.pos.distance_to(Map.route[job.at]) > 30.0 else null
	if job.type == "slinger": return main.slinger.berth()[0] if main.boat.pos.distance_to(main.slinger._spot) > 19.0 else null
	if job.type == "helling": return main.helling.berth()[0] if main.boat.pos.distance_to(main.helling._spot) > 22.0 else null
	if job.type == "fierljep": return main.fierljep.berth()[0] if main.boat.pos.distance_to(main.fierljep.berth()[0]) > 13.0 else null
	if job.type == "ijs": return _floes()
	if job.type == "kuik": return main.chicks.target()
	if job.type == "zoek": return null
	if job.type in SKY: return main.sky.goal()
	if job.type == "draai": return main.world.baan.mid if not main.boat.on_land else null
	if job.type in ["optreden", "knal"]: return main.vlot.MID + main.vlot.MOOR if main.boat.pos.distance_to(main.vlot.MID + main.vlot.MOOR) > 9.0 else null
	if job.type == "plak": return _ramp()
	if job.type == "steek": return Feest.MID + Vector2(-4.0, 17.0) if main.boat.pos.distance_to(Feest.MID) > 26.0 else null
	if job.type in ["bak", "koor"]: return _hearth if not main.fire.on else null
	if job.type == "schip": return main.life.schip.crest(main.boat.pos)
	if job.type == "tent": return null if main.day.tent.on else main.day._moor
	if job.type == "surf": return main.life.surfers.next(main.boat.pos)
	# Right beside it there is nothing left to point at.
	if job.type == "tjalk": return main.life.surfers.barge.get("pos") if main.life.surfers.beside(main.boat.pos) > 9.0 else null
	if job.type in ["plons", "vis"]: return main.vlot.MID + Vector2(-9, -3) if job.type == "plons" or count == 0 and main.boat.pos.distance_to(main.vlot.MID) > 45.0 else null
	if job.type == "dier" and count >= _spots.size(): return _animal.get("at")
	if job.type == "hond" and count >= _spots.size(): return main.hond.pos if main.hond.state == "kant" else null
	if job.type == "flesjes": return _next_bottle()
	if job.type == "poles": return _pole()
	if job.type == "pass": return _boat_ahead()
	if job.type == "arrest": return main.duty.target()
	if job.type == "sail": return main.life.regatta.next(main.boat.pos)
	if friends():
		var guests = main.life.guests
		var mate = main.life.mate
		if guests.state == "wait": return guests.at
		if mate.state in ["wait", "swim", "fly"]: return mate.pos
		return guests.to if guests.state in ["in", "on"] and job.has("to") else null
	return _spots[count] if count < _spots.size() else null


## The next field of ice ahead that is still whole.
func _floes():
	if count >= job.need: return null
	var n := Map.route.size()
	var best = null
	var least := 9999
	for f in main.world.ijs.fields:
		if f.done: continue
		if not f.has("at"): f.at = Map.nearest_route(f.p)
		var off := posmod(f.at - main.route_at + 2, n)
		if off < least:
			least = off
			best = f.p
	return best


## The first fyke pole ahead that still stands straight; the one closest to where you sail.
func _pole():
	if count >= job.need: return null
	var n := Map.route.size()
	var me: int = main.route_at
	var best = null
	var least := INF
	for p in main.life.poles:
		if p.shake > 0.0: continue
		if not p.has("at"):
			p.at = Map.nearest_route(p.p)
			p.off = p.p.distance_to(Map.route[p.at])
		# Just missed them: turning round is quicker than on to the next row.
		var on := posmod(p.at - me, n)
		var v: float = (on * 4.0 if on < n - 50 else (n - on) * 6.0) + p.off
		if v < least:
			least = v
			best = p.p
	return best


## Close beside the next boat in front of you: that is where the leaflet goes on board.
func _boat_ahead():
	var boat = main.boat
	var fwd: Vector2 = Boat.dir(boat.vel_yaw)
	var best = null
	var least := INF
	for b in main.life.traffic.near(boat.pos, 170.0):
		var rel: Vector2 = b.pos - boat.pos
		if b.last < 4.0 or rel.dot(fwd) < 2.0 or rel.length() >= least: continue
		least = rel.length()
		var way: Vector2 = Boat.dir(b.yaw).orthogonal() * (main.life.traffic.KINDS[b.kind].half.x + 1.4)
		best = b.pos + (way if Map.water_distance(b.pos + way) < Map.water_distance(b.pos - way) else -way)
	return best


func _snowman():
	var n := Map.route.size()
	var me := Map.nearest_route(main.boat.pos, main.route_at)
	var best = null
	var least := n
	for m in main.world.winter.men:
		if m.fall > 0.0: continue
		var ahead := posmod(Map.nearest_route(m.p) - me + 1, n)
		if ahead < least:
			least = ahead
			best = m
	if best == null: return null
	# They stand on the bank: point at the water right in front of them, or you sail up the grass.
	if not best.has("edge"):
		var mid: Vector2 = Map.route[Map.nearest_route(best.p)]
		best.edge = best.p
		for k in 12:
			if Map.water_distance(best.edge) < -0.5: break
			best.edge = (best.edge as Vector2).move_toward(mid, 0.3)
	return best.edge


## The first ramp ahead along the lap, so you know where the points are.
func _ramp():
	var n := Map.route.size()
	var me := Map.nearest_route(main.boat.pos, main.route_at)
	var best = null
	var least := n
	for r in Map.ramps:
		if r.has("park"): continue
		if not r.has("at"): r.at = Map.nearest_route(r.p)
		var ahead := posmod(r.at - me, n)
		if ahead >= 2 and ahead < least and Map.route[r.at].distance_to(r.p) < 6.0:
			least = ahead
			best = r.p
	return best


func step(dt: float) -> void:
	if now < 0: return
	for r in rivals:
		if running: r.race(dt, _mine)
	if not running: return
	time += dt
	var boat = main.boat
	# The bell gets louder as you come nearer.
	if job.has("toll"):
		_toll -= dt
		if _toll <= 0.0:
			_toll = 4.2
			main.sound.one("klok", 1.0, clampf(1.0 - boat.pos.distance_to(_spots[-1]) / 420.0, 0.12, 0.9))
	if job.has("chat"):
		_chat -= dt
		if _chat <= 0.0:
			_chat = 11.0
			main.life.shout.call_out(job.chat[int(time / 11.0) % job.chat.size()], Vector3(boat.pos.x, 3.4, boat.pos.y) + Vector3(boat.dir(boat.vel_yaw).x, 0, boat.dir(boat.vel_yaw).y) * 13.0)
	match job.type:
		"fierljep":
			if main.fierljep.on: return
			_mine = _mine + dt if boat.pos.distance_to(main.fierljep.berth()[0]) < 14.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.fierljep.begin()
		"sloot": main.beside.step(dt)
		"plons":
			if main.bom.on: return
			if boat.pos.distance_to(main.vlot.MID) < 24.0 and absf(boat.speed) < 7.5 and not boat.airborne:
				_mine += dt
				if _mine > 0.5:
					_mine = 0.0
					main.bom.begin(main.vlot.MID)
			else: _mine = 0.0
		"brug":
			if main.bom.on: return
			var under = target()
			if under != null and boat.pos.distance_to(under) < 13.0 and absf(boat.speed) < 7.5 and not boat.airborne:
				_mine += dt
				if _mine > 0.5:
					_mine = 0.0
					main.bom.begin(Vector2.ZERO, _bridge)
			else: _mine = 0.0
		"keil":
			if main.keil.on: return
			var way := Vector2.ZERO
			if boat.pos.distance_to(Map.route[job.at]) < 45.0 and absf(boat.speed) < 7.5 and not boat.airborne: way = main.keil.room(boat.pos, boat.dir(boat.vel_yaw))
			_mine = _mine + dt if way != Vector2.ZERO else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.keil.begin(way)
		"slinger":
			if main.slinger.on: return
			_mine = _mine + dt if boat.pos.distance_to(main.slinger._spot) < 21.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.slinger.begin()
		"helling":
			if main.helling.on: return
			_mine = _mine + dt if boat.pos.distance_to(main.helling._spot) < 24.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.helling.begin()
		"optreden":
			if main.vlot.sitting: return
			_mine = _mine + dt if boat.pos.distance_to(main.vlot.MID) < 17.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.4:
				_mine = 0.0
				main.vlot.gig(_played, job.get("song", 2))
		"zing":
			var door: Vector2 = _spots[count]
			if _lights.sing(dt, boat.pos.distance_to(door) < (12.0 if _lights.sung > 0.0 else 10.0) and absf(boat.speed) < (9.0 if _lights.sung > 0.0 else 7.5) and not boat.airborne, 1.0 + 0.3 * mild()):
				_treat(_folk[count])
				count += 1
				if count >= _spots.size():
					_win()
					return
		"stoet":
			if not _lights.parade(dt):
				_lose("Alle lampionnen zijn uit")
				return
			if boat.pos.distance_to(_spots[count]) < 7.5:
				_folk[count].got = true
				main.life.shout.call_out(["Kijk, mama! Lichtjes!", "Mooi!", "Ze varen!", "Zingen jullie niet?", "Nog een rondje!"][count % 5], _folk[count].node.position + Vector3(0, 2.2, 0))
				count += 1
				main.sound.one("gate", 1.0 + 0.08 * count, 0.8)
				if count >= _spots.size():
					_glad = _lights.lit()
					_win()
					return
		"knal":
			if main.knal.on: return
			_mine = _mine + dt if boat.pos.distance_to(main.vlot.MID + main.vlot.MOOR) < 9.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.vlot.midnight(_fired, mild())
		"mand", "zwerm", "touw":
			if main.sky.work(dt) and job.type == "zwerm" and not main.sky.finished(): main.hud.say("%d van %d" % [main.sky.got, _spots.size()], ["Truus: \"Ze gaan al!\"", "Lange: \"Er zit er een op mijn pet.\"", "Truus: \"Zachtjes, zei ik!\"", "Lange: \"Ik ben de tel kwijt.\""][main.sky.got % 4])
			count = main.sky.got
			if main.sky.finished():
				_glad = count
				if job.type == "mand" and count < job.stars[0]: _lose("Oma heeft haar spullen niet")
				else: _win()
				return
		"kuik":
			main.chicks.step(dt)
			if main.chicks.state == "thuis" and main.chicks._left < 5.4:
				_win()
				return
		"zoek":
			for k in _spots.size():
				if _props[k].visible and boat.pos.distance_to(_spots[k]) < 5.5:
					_props[k].visible = false
					count += 1
					_told = -1
					main.sound.one("gate", 1.0 + 0.08 * count, 0.8)
					main.hud.say("Ei %d van %d" % [count, _spots.size()], ["Dat is een eendenei. Met een strik.", "Oma: \"Die was makkelijk!\"", "Er zit een deuk in. Van het gooien.", "Sproet heeft er al van gelikt.", "Oma: \"Nu wordt het moeilijk!\"", "Nog eentje!", ""][mini(count - 1, 6)])
			if count >= _spots.size():
				_win()
				return
			# Oma shouts when it changes, not all the time.
			var warm := _warmth()
			if warm != _told and _told >= 0 and main.hud._message <= 0.6:
				main.sound.one("plop", 1.7 - 0.22 * warm, 0.6)
				if warm < _told and warm <= 1: main.hud.say(WARMTH[warm][1], "Oma: \"%s\"" % ["Je ligt er bovenop!", "Je komt in de buurt!"][warm])
			_told = warm
		"steek":
			if main.steek.on: return
			_mine = _mine + dt if boat.pos.distance_to(Feest.MID) < 27.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.5:
				_mine = 0.0
				main.steek.begin()
		"bak", "koor":
			if main.fire.on: return
			_mine = _mine + dt if boat.pos.distance_to(_hearth) < 12.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.4:
				_mine = 0.0
				_grill()
		"taart":
			_cake.step(dt)
			if _cake.left <= 0:
				_lose("Alleen de schaal is er nog")
				return
			if boat.pos.distance_to(_spots[count]) < 6.5:
				count += 1
				main.sound.one("gate", 1.0 + 0.08 * count, 0.8)
				if count >= _spots.size():
					_glad = _cake.left
					_win()
					return
				main.hud.say("%d van %d" % [count, _spots.size()], "Nog %d lagen. Rustig aan" % _cake.left)
		"glij":
			if count >= job.need and not boat.airborne and boat.deck <= 0.0 and main.combo_left < 1.2:
				main._bank()
				_win()
				return
		"plak":
			if count >= job.need:
				_win()
				return
		"tent":
			if main.day.tent.on: return
			_mine = _mine + dt if boat.pos.distance_to(main.day._moor) < 12.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
			if _mine > 0.4:
				_mine = 0.0
				_pitch()
		"schip":
			if count >= job.need:
				_win()
				return
		"tjalk":
			_toll -= dt
			var barge: Dictionary = main.life.surfers.barge
			if _toll <= 0.0 and main.life.surfers.beside(boat.pos) < 7.5:
				_toll = 1.7
				_case(barge)
				count += 1
			if count >= job.need and _throws.is_empty():
				_win()
				return
		"vis":
			if count >= job.need and main.vissen.state in ["", "uit", "wacht"] or count >= job.need and main.vissen._t > 2.0:
				_win()
				return
		"flesjes":
			_bottles_ahead(boat)
		"trip", "sneak", "deliver", "cargo", "dier", "hond":
			if job.type == "hond" and count >= _spots.size():
				_find_him()
				return
			if job.type == "dier" and count >= _spots.size():
				_follow_animal()
				if running and time > job.limit: _lose("De tijd is om")
				return
			var p: Vector2 = _spots[count]
			if boat.pos.distance_to(p) < (7.0 if job.type == "deliver" else 12.0 if job.get("mood", "") == "storm" else 5.5):      # you fly from roller to roller and cannot steer up there
				if job.type == "deliver": _throw(_folk[count])
				if job.has("props"): _props[count].visible = false
				count += 1
				main.sound.one("gate", 1.0 + 0.08 * count, 0.8)
				if count >= _spots.size() and job.type == "dier":
					_put_animal()
					return
				if count >= _spots.size() and job.type != "hond":
					# At the end of the trail: there they are.
					if job.name == "Gepiep in de nacht": main.life.stil.calm = 1.0
					_win()
					return
				if job.has("lights"): main.world.lights(float(count) / _spots.size())
				if job.type == "cargo": main.hud.say("%d van %d" % [count, _spots.size()], "Nog %d bitterballen aan boord" % left())
				elif job.has("hits"): main.hud.say(job.hits[count - 1].get_slice(": ", 0), job.hits[count - 1].get_slice(": ", 1))
				elif job.has("hit"): main.hud.say(job.hit, "%d van %d" % [count, _spots.size()])
				elif job.type != "deliver": main.hud.say("%d van %d" % [count, _spots.size()])
		"race":
			var i := Map.nearest_route(boat.pos, _last)
			_mine += angle_difference(_last * TAU / Map.route.size(), i * TAU / Map.route.size()) / TAU * Map.route.size() * 4.0
			_last = i
			var before := _place
			_place = 1
			for r in rivals:
				if r.at - job.at * 4.0 > _mine: _place += 1
			if _place != before and time > 3.0: main.hud.say("Je ligt eerste!" if _place == 1 else "Plek %d" % _place)
			if _mine >= job.metres:
				# The others may already be in.
				var first := rivals.filter(func(r): return not r.busy)
				if first.is_empty(): _win()
				else: _lose(first[0].name_ + " was eerder")
				return
			for r in rivals:
				if not r.busy:
					_tail += dt
					if _tail > 6.0 or rivals.size() == 1 and _tail > 0.5:
						_lose(r.name_ + " was eerder")
						return
		"chase":
			if time >= job.limit:
				_win()
				return
		"score":
			if time >= job.limit and (not boat.airborne or time > job.limit + 3.0):
				main._bank()
				if main.score >= job.stars[0]: _win()
				else: _lose("%d van de %d punten" % [main.score, job.stars[0]])
				return
		"move":
			if main.sjouw.there(boat):
				if job.has("keep") and not main.sjouw.has(job.keep): _lose("De %s ligt nog in het water" % job.keep)
				elif main.sjouw.aboard() < job.stars[0]: _lose("Er is maar %d van de %d over" % [main.sjouw.aboard(), main.sjouw.GOODS.size()])
				else: _win()
				return
		"banana":
			if time >= job.limit and not boat.airborne:
				main.banaan.finish()
				if main.score >= job.stars[0]: _win()
				else: _lose("%d van de %d punten" % [main.score, job.stars[0]])
				return
		"fight":
			if time >= job.limit and not boat.airborne:
				main.nat.finish()
				if main.score >= job.stars[0]: _win()
				else: _lose("%d van de %d punten" % [main.score, job.stars[0]])
				return
		"tow":
			var mate = main.life.mate
			if mate.state == "tow":
				_mine += maxf(0.0, mate.metres - _far)
				_far = mate.metres
				if _mine >= job.need:
					_win()
					return
			else: _far = 0.0
		"wish":
			if count >= job.need:
				_win()
				return
		"poles":
			if count >= job.need and not main.life.fisher.busy:
				_win()
				return
		"golf":
			count = maxi(count, mini(int(boat.surfed), job.need))
			if boat.surfed >= job.need:
				_win()
				return
		"pass", "snow", "arrest", "sail", "yard", "surf", "bel", "ijs", "draai":
			if count >= job.need:
				_win()
				return
	if job.has("limit") and job.type not in ["score", "chase", "banana", "fight"] and time > job.limit: _lose("De tijd is om")


## Something happened that a job may be waiting for.
func note(what: String) -> void:
	if not running: return
	if _cake and what == "klap": _cake.bump()
	if _lights and what == "klap": _lights.bump()
	if job.type == "glij" and (what.begins_with("Glijden over de ") or what.begins_with("Glijden over het ")):
		count += 1
		main.hud.say("Glijbaan %d van %d" % [mini(count, job.need), job.need], "\"%s\"" % ["Zo deed ik het ook!", "Rechtop! Thee morsen kost punten!", "Dát is mijn familie!"][clampi(count - 1, 0, 2)])
		return
	if what == "ijs" and job.type == "ijs" and count < job.need:
		count += 1
		main.hud.say("%d van %d" % [count, job.need], "\"%s\"" % ["KRAK! Mooi!", "Dat was mijn schaatsbaan!", "Eindelijk! Brood!", "Harder!", "Ik stond er nog op!", "De eend bedankt je!", "Nog eentje, ijsbeer!", "OLIEBOLLEN!"][(count - 1) % 8])
		return
	if what == "pirouette" and job.type == "draai" and count < job.need:
		count += 1
		main.hud.say("Pirouette %d van %d" % [count, job.need], "Sproet geeft een %s" % ["zes", "acht", "tien. Lange een half"][mini(count - 1, 2)])
		return
	if what == "flits" and job.type == "sneak": _lose("Geflitst!")
	elif what == "paal" and job.type == "poles" and count < job.need:
		count += 1
		main.hud.say("%d van %d palen" % [count, job.need], "Nu wegwezen!" if count >= job.need else "")
	elif what == "surfer" and job.type == "surf":
		count += 1
		main.hud.say("Surfer %d van %d" % [mini(count, job.need), job.need], "\"%s\"" % ["Slof? Die is verderop!", "Nee, ik ben Bart!", "Is het al mei?", "Slof? Paars pak! Doorvaren!", "JA! DAT BEN IK!"][clampi(count - 1, 0, 4)])
	elif what == "bel" and job.type == "bel": _ring_at()
	elif what == "schip" and job.type == "schip" and time - _dropped < BAG and count > 0: main.hud.say("Nog een rondje!", "Hij pakt net een nieuwe zak")
	elif what == "schip" and job.type == "schip":
		_dropped = time
		count += 1
		main.hud.say("Zak piepers %d van %d" % [mini(count, job.need), job.need], "\"%s\"" % ["Zwaaien ze nou? Gooi maar een zak!", "Daar zijn ze weer! Nog een!", "Eet smakelijk! En nu van mijn golf af!"][clampi(count - 1, 0, 2)])
	elif what == "langs" and job.type == "pass":
		count += 1
		main.hud.say("Folder %d van %d" % [count, job.need])
	elif what == "pop" and job.type == "snow":
		count += 1
		main.hud.say("Sneeuwpop %d van %d" % [count, job.need])
	elif job.type == "yard" and what == job.what:
		count += 1
	elif what == "arrest" and job.type == "arrest": count += 1
	elif what == "wens" and job.type == "wish":
		count += 1
		main.hud.labels.message.text = "Wens %d van %d" % [count, job.need]
	elif what == "zeil" and job.type == "sail":
		count += 1
		main.hud.say("Zeiler %d van %d" % [count, job.need], "\"%s\"" % ["Hij bromt! Haar boot bromt!", "Ruimte!", "Mijn thee!", "Diesel! Ik rook diesel!", "Protest!"][count % 5])
	elif what in ["bots", "klap"] and job.type == "cargo" and time - _dropped > 1.5:
		_dropped = time
		_lost += 1 if what == "bots" else 2
		if left() <= 0: _lose("Alle bitterballen in de vaart")
		else: main.hud.say("Plons! Bitterbal!", "Nog %d aan boord" % left())
	elif what == "gepakt": _lose("Gepakt!")


## The bell of the door you are standing on: whoever lives closest looks out, once.
const HOME := ["Ik heb al een deur!", "Verkeerde nummer!", "Wie belt er aan op het WATER?", "Wij kopen niks!", "Dertien? Die waait altijd open!"]
const BELLS := 26.0
var _rung := []
func _ring_at() -> void:
	var at: Vector2 = main.boat.pos
	var best = null
	for h in Map.near(at, "house"):
		var p := Vector2(h[0], h[1])
		if _rung.any(func(q): return q.distance_to(p) < 4.0) or p.distance_to(at) > BELLS: continue
		if best == null or p.distance_to(at) < best.distance_to(at): best = p
	if best == null:
		main.hud.say("Niemand thuis", "Vaar eerst door naar een ander huis")
		return
	_rung.append(best)
	main.life.shout.call_out(HOME[count % HOME.size()], Vector3(best.x, 3.4, best.y))
	count += 1
	main.hud.say("Aangebeld bij %d van %d" % [count, job.need], "\"%s\"" % HOME[(count - 1) % HOME.size()])


## The animal at the end of the trail: close to the last thing it dropped, and shy.
var _animal := {}
func _put_animal() -> void:
	_animal = {}
	var nature = main.life.nature
	nature.reset()
	nature.rest = 0.0
	for a in nature.list:
		if a.kind != job.animal: continue
		if _animal.is_empty(): _animal = a
	# The trail leads back to where you started: they live under your own raft.
	_animal.at = main.vlot.MID + Vector2(5.6, 5.2)
	_animal.yaw = 0.6
	main.hud.say("Daar beweegt iets, bij jullie vlot!", "Gas los. Zachtjes erheen")


func _follow_animal() -> void:
	if _animal.is_empty() or _animal.seen:
		_win()
		return
	# Frightened: it comes up again, a little later.
	if _animal.gone > 3.0:
		_animal.gone = 0.0
		_animal.look = 0.0
	elif _animal.gone > 0.0 and _animal.gone < 0.1: main.hud.say("Weg is hij!", "Rustiger. Hij komt zo weer boven")


## Back from the board of your own raft.
func jumped(metres: float) -> void:
	if not running or job.type not in ["plons", "brug"]: return
	_glad = metres
	_win()


var _chat := 0.0
## So long the skipper needs to fetch the next bag.
const BAG := 6.0


## Three times on the rope: the best one counts.
func swung(points: int) -> void:
	if not running or job.type != "slinger": return
	_glad = points
	if points >= job.stars[0]: _win()
	else: _lose("Beste zwaai: %d van de %d punten" % [points, job.stars[0]])


## Three boats down the slip: what they are worth together.
func backed(points: int) -> void:
	if not running or job.type != "helling": return
	_glad = points
	if points >= job.stars[0]: _win()
	else: _lose("Samen %d van de %d punten" % [points, job.stars[0]])


## Three times over the ditch: the best one counts.
func vaulted(metres: float) -> void:
	if not running or job.type != "fierljep": return
	_glad = metres
	if metres >= job.stars[0]: _win()
	else: _lose(("Je verste was %.1f meter" % metres).replace(".", ","))


## The calendar hangs.
func pictured(points: int) -> void:
	if not running or job.type != "kalender": return
	_glad = points
	if points >= job.stars[0]: _win()
	else: _lose("%d van de %d punten" % [points, job.stars[0]])


## At the end of the trail he sits on a bank. Sail past him, and he runs on to the next one.
func _find_him() -> void:
	var dog = main.hond
	if dog.state == "weg": dog.wait_ahead()
	if dog.aboard(): _win()
	elif time > job.limit: _lose("De tijd is om")


## The empties of Truus: close enough, and he is off. The one he went for counts when he is back aboard.
func _bottles_ahead(boat) -> void:
	if time > job.limit:
		_lose("De tijd is om")
		return
	if not main.hond.aboard() or main.hond._bottle.visible: return
	for i in _spots.size():
		if _props[i].visible and boat.pos.distance_to(_spots[i]) < 13.0:
			main.hond.fetch(Vector3(_spots[i].x, 0.0, _spots[i].y), _props[i])
			return


func _next_bottle():
	if main.hond.state in ["sprong", "zwem", "terug"]: return main.hond.pos
	var n := Map.route.size()
	var best = null
	var least := 9999
	for i in _spots.size():
		if not _props[i].visible: continue
		var off := posmod(Map.nearest_route(_spots[i]) - main.route_at + 4, n)
		if off < least:
			least = off
			best = _spots[i]
	return best


## He is back with a bottle: one of these, or one of your own.
func fetched() -> void:
	if not running or job.type != "flesjes": return
	count += 1
	main.hud.say("%d van %d" % [count, job.need], "Braaf!")
	main.sound.one("gate", 1.0 + 0.08 * count, 0.8)
	if count >= job.need: _win()


## Round the buoys. In the evening it is only about her.
func sailed(place: int, ahead: bool) -> void:
	if not running or job.type != "zeil": return
	_glad = maxi(5 - place, 2) if ahead and job.has("lady") else 5 - place
	if ahead if job.has("lady") else _glad >= job.stars[0]: _win()
	else: _lose("De barones was eerder" if job.has("lady") else "Je werd laatste")


## Everybody found, or not.
func sought(stars: int, left_: int) -> void:
	if not running or job.type != "buut": return
	_glad = stars
	if stars > 0: _win()
	else: _lose("Er %s nog %d verstopt" % ["zat" if left_ == 1 else "zaten", left_])


## Five letters: how many you did not get.
func spelled(won: bool, spare: int) -> void:
	if not running or job.type != "sloot": return
	_glad = spare
	if won: _win()
	else: _lose("Jij bent de sloot!")


## So many of the village off their plank.
func jousted(many: int) -> void:
	if not running or job.type != "steek": return
	_glad = many
	if many >= job.need: _win()
	else: _lose("%d van de %d in het water" % [many, job.need])


## The fire is lit, and grandmother has the best seat.
func _grill() -> void:
	main.started = false
	main.controls.clear()
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	var looks := [func(p): p.wear("woman", OMA)] if job.type == "bak" else [func(p): main.life.mate.dress(p, 3, true)]
	for n in 3: looks.append(func(p): main.life.mate.dress(p, n, true))
	if not main.fire.begin(main, Map.route[HEARTH], looks, [], Callable()):
		_win()
		return
	main.menu_open = true
	main.hud.menu_open(true)
	main.boat.place(main.fire.moor, main.fire.out.orthogonal(), 0.0)
	main.world.arrive(main.boat.pos)
	main.world.between("avond", "nacht", 0.10)
	main.get(job.type).begin(_fed)


func _fed() -> void:
	main.fire.stop()
	main.world.mood(job.get("mood", "avond"))
	main.hud.menus.close()
	main.hud.menu_open(false)
	main.menu_open = false
	main.started = true
	main.hud.play_ui.visible = true
	_glad = main.get(job.type).stars + (1 if mild() > 1 else 0)
	if _glad >= 1.0: _win()
	else: _lose("Oma eet alleen het stokbrood" if job.type == "bak" else "De schapen zijn nu klaarwakker")


## Off a ramp, and the poster is on it.
func pasted(r: Dictionary) -> void:
	if not running or job.type != "plak" or r in _rung: return
	_rung.append(r)
	count += 1
	_paper.append(_affiche(r, count == 3))
	main.sound.one("thud", 1.5, 0.7)
	main.hud.say("Affiche %d van %d" % [mini(count, job.need), job.need], ["\"Vlotfest? Is dat besmettelijk?\"", "\"Hij zit scheef!\"", "\"Hij hangt ondersteboven!\"", "\"Twaalf euro?!\""][clampi(count - 1, 0, 3)])


## Red letters on a cream sheet, beside the ramp where the jump begins.
func _affiche(r: Dictionary, over: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var at: Vector2 = r.p + r.d * 1.2 + r.d.orthogonal() * 2.3
	n.position = Vector3(at.x, 0, at.y)
	n.rotation.y = atan2(r.d.x, r.d.y) + PI
	var wood := World.material(Color(0.42, 0.30, 0.18))
	for x in [-0.55, 0.55]: World.add(n, World.box(0.09, 2.6, 0.09), wood, Vector3(x, 0.9, 0.05))
	var sheet := Node3D.new()
	n.add_child(sheet)
	sheet.position = Vector3(0, 1.75, 0)
	if over: sheet.rotation.z = PI
	else: sheet.rotation.z = 0.07
	World.add(sheet, World.box(1.7, 1.25, 0.05), World.material(Color(0.96, 0.91, 0.76)), Vector3.ZERO)
	for side in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = "VLOT\nFEST"
		l.font = Look.big()
		l.font_size = 96
		l.pixel_size = 0.0052
		l.line_spacing = -34.0
		l.modulate = Color(0.85, 0.16, 0.10)
		l.outline_size = 0
		l.position = Vector3(0, 0, 0.032 * side)
		l.rotation.y = 0.0 if side > 0.0 else PI
		sheet.add_child(l)
	return n


## The song is over. One star will do; the choir helps whoever has tried before.
func _fired(hits: int) -> void:
	if not running: return
	_glad = hits
	if hits >= job.stars[0]: _win()
	else: _lose("%d van de 12 op de tel" % hits)


func _played(stars: int) -> void:
	if not running or job.type != "optreden": return
	_glad = stars + (1 if mild() > 1 else 0)
	if _glad >= 1.0: _win()
	else: _lose("Zelfs de kikkers zijn weg")


## Out of the boat with everything. The tent is the one of a day with your friends (tent.gd).
func _pitch() -> void:
	main.started = false
	main.controls.clear()
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	var camp: Array = main.day._camp
	main.boat.place(main.day._moor, Vector2(camp[1].orthogonal()))
	main.world.arrive(main.boat.pos)
	main.day.tent.begin(main, camp, [0, 1, 2], _pitched)


func _pitched() -> void:
	var tent = main.day.tent
	_glad = tent.score()
	if _glad < tent.RIGHT - 0.12 * mild():
		tent.stop()
		main.started = true
		main.hud.play_ui.visible = true
		_lose("De tent ligt plat")
		return
	main.menu_open = true
	main.hud.menu_open(true)
	main.world.mood("nacht")
	var lines := [["lange", "Welke haring is van mij?"], ["krullie", "Die naar vis ruikt."], ["", "Boeee.", "boe"], ["wouter", "Goedenavond. Wildkamperen is hier verboden."], ["slof", "Kom erbij. Er is nog een plekje."], ["wouter", "...Is er koffie?"]]
	if _glad < 0.72: lines += [["", "krak"], ["wouter", "Dat was de middelste haring."]]
	tent.night(lines, _slept)


## The sun is up, and everybody has a stiff neck.
func _slept() -> void:
	main.world.mood("dag")
	main.day.tent.stop()
	main.hud.menus.close()
	main.hud.menu_open(false)
	main.menu_open = false
	main.started = true
	main.hud.play_ui.visible = true
	_win()


## Three stones each, and who had the most.
func skipped(yours: int, theirs: int) -> void:
	if not running or job.type != "keil": return
	_glad = yours
	if yours > theirs: _win()
	else: _lose("%s wint met %d tegen %d" % [main.keil.friend(), theirs, yours] if theirs > yours else "Gelijk! Dat telt niet als winnen")


## The first bridge from the start of the job that you can jump off.
var _bridge := []
func _find_bridge() -> Array:
	for i in Map.route.size():
		var p: Vector2 = Map.route[(job.at + i) % Map.route.size()]
		for b in Map.near(p, "bridge"):
			if b[6] != "foot" or p.distance_to(Vector2(b[0], b[1])) > 12.0: continue
			var spot: Array = main.bom.edge(b)
			if not spot.is_empty(): return spot
	return []


## A suitcase to the barge, that sails on in the meantime.
const CASES := [Color(0.80, 0.20, 0.14), Color(0.14, 0.42, 0.60), Color(0.94, 0.68, 0.14), Color(0.36, 0.52, 0.24), Color(0.48, 0.30, 0.62)]
const THANKS := ["Mijn koffer!", "Au! Dank je!", "Pas op, de klok!", "Is dat alles?", "Die is van Slof!"]
func _case(barge: Dictionary) -> void:
	var n := World.add(self, World.box(0.95, 0.62, 0.30), World.material(CASES[count % 5]), Vector3.ZERO)
	World.add(n, World.box(0.26, 0.07, 0.07), World.material(Color(0.20, 0.13, 0.08)), Vector3(0, 0.36, 0))
	for x in [-0.28, 0.28]: World.add(n, World.box(0.07, 0.64, 0.32), World.material(Color(0.20, 0.13, 0.08)), Vector3(x, 0, 0))
	var to := Vector3(barge.pos.x, 2.0, barge.pos.y) + Basis(Vector3.UP, barge.yaw) * Vector3(0, 0, 1.0 + count * 0.8)
	_throws.append({"node": n, "from": Vector3(main.boat.pos.x, main.boat.y + 1.2, main.boat.pos.y), "to": to, "t": 0.0})
	main.sound.one("whoosh", 0.9, 0.7)
	main.cheer = 1.2
	main.life.shout.call_out(THANKS[count % 5], to + Vector3(0, 0.9, 0))


## Something on the hook.
func fished(what: String) -> void:
	if not running or job.type != "vis" or what in main.vissen.JUNK: return
	count += 1


func left() -> int:
	return maxi(0, int(job.get("load", 0)) - _lost)


func _throw(c: Dictionary, what := "", said: Array = []) -> void:
	c.got = true
	main.hud.praise.praise("Bezorgd!", ("%d van %d" % [count + 1, _spots.size()]) if what == "" else "+500", Color(0.16, 0.60, 0.52))
	main.sound.one("bank", 1.25, 0.8)
	main.cheer = 1.6
	if job.has("blooms"): _bunch(c)
	var n := World.add(self, World.box(0.42, 0.20, 0.24), World.material(job.bag if job.has("bag") else Color(0.78, 0.14, 0.12) if job.has("gift") else Color(0.58, 0.34, 0.14)), Vector3.ZERO)
	n.scale = Vector3.ONE * 1.7
	_throws.append({"node": n, "from": Vector3(main.boat.pos.x, main.boat.y + 1.2, main.boat.pos.y), "to": c.node.position + Vector3(0, 1.1, 0), "t": 0.0})
	var words: Array = said if said else job.get("thanks", ["Dank je! Au!", "Nog warm!", "Mijn raam!", "Goeie worp!", "Heb je ook boter?"])
	main.life.shout.call_out(words[(count if what == "" else main.pursuit.dropped) % words.size()], c.node.position + Vector3(0, 2.2, 0))
	main.hud.say(what if what != "" else job.get("gift", "Krentenbrood!"), "\"%s\"" % words[(count if what == "" else main.pursuit.dropped) % words.size()])


## A bunch of tulips stays standing where it landed.
func _bunch(c: Dictionary) -> void:
	var to: Vector2 = main.boat.pos - c.p
	var at: Vector2 = c.p + to.normalized().rotated(0.9) * 0.75
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(at.x, c.node.position.y + 0.12, at.y)
	World.add(n, World.cyl(0.13, 0.28, 0.17), World.material(Color(0.30, 0.46, 0.66)), Vector3(0, 0.14, 0))
	for k in 9:
		var a := k * 2.4
		var r := 0.045 * sqrt(k) * 2.0
		var tall := 0.56 + 0.07 * sin(k * 1.9)
		World.add(n, World.cyl(0.013, tall), World.material(Color(0.28, 0.52, 0.20)), Vector3(cos(a) * r * 0.8, 0.22 + tall * 0.5, sin(a) * r * 0.8))
		World.add(n, World.cyl(0.055, 0.13, 0.035), World.material([Color(0.90, 0.12, 0.12), Color(0.99, 0.76, 0.10), Color(0.94, 0.42, 0.62)][(k + count) % 3]), Vector3(cos(a) * r, 0.24 + tall, sin(a) * r))
	World.melt(n)
	_props.append(n)


## The song is over: something comes flying from the bank.
func _treat(c: Dictionary) -> void:
	c.got = true
	var q: Array = job.treats[count % job.treats.size()]
	main.hud.praise.praise(q[0], "%d van %d" % [count + 1, _spots.size()], Color(0.90, 0.48, 0.10))
	main.sound.one("bank", 1.25, 0.8)
	main.cheer = 1.6
	var n := World.add(self, World.cyl(0.10, 0.18, 0.12), World.material(q[2]), Vector3.ZERO)
	n.scale = Vector3.ONE * 1.5
	_throws.append({"node": n, "from": c.node.position + Vector3(0, 1.4, 0), "to": Vector3(main.boat.pos.x, main.boat.y + 1.0, main.boat.pos.y), "t": 0.0})
	main.life.shout.call_out(q[1], c.node.position + Vector3(0, 2.2, 0))


func _win() -> void:
	running = false
	var v := time
	var stars := 1
	if job.unit == "punten": v = main.score + (main.pursuit.points if job.type == "chase" else 0.0)
	if job.unit == "ballen": v = left()
	if job.unit == "stukken": v = main.sjouw.aboard()
	if job.unit in ["plons", "stuiters", "zwaai", "sterren", "lagen", "nat", "gaar", "lichtjes", "pijlen", "sprong", "kalender", "letters", "plek", "buut", "manden"]: v = _glad
	if job.unit in ["sfeer", "recht"]: v = roundf(_glad * 100.0)
	if job.unit == "voorsprong":
		v = 99.0
		for r in rivals: v = minf(v, (_mine - (r.at - job.at * 4.0)) / 24.0)
	for k in [1, 2]:
		if (v <= job.stars[k] if job.unit == "tijd" else v >= job.stars[k]): stars = k + 1
	# The third star is for the real thing.
	if mercy(now) > 0: stars = mini(stars, 2)
	finished.emit(true, stars, v, "")


func _lose(why: String) -> void:
	running = false
	finished.emit(false, 0, 0.0, why)


## One line for the screen: what is left to do.
## What you are counting there: "Vaten 2 / 6" says more than "2 / 6". One place to go to needs no counting at all.
const COUNTED := {
	"Aangespoeld": "Ringen", "Negen bieten": "Bieten", "Negen balen": "Balen", "Zes flessen gas": "Gasflessen", "Krentenbrood": "Broden", "Bewijs": "Bewijs", "Zwaailicht in de nacht": "Naar Wouter", "Zonder stroom": "Accu's", "Kerstpakketten": "Pakketten",
	"Het licht aan": "Lampjes", "Kwaak en wederkwaak": "Eendjes", "Gelui in de mist": "Gelui", "Lichtjes op het water": "Lantaarns", "De melkronde": "Flessen melk",
	"Zand erover": "Zandzakken", "Het terras waait weg": "Parasols", "Glamping": "Kampeerders", "Vreemd water": "Bruggen", "Stroopwafeldiplomatie": "Stroopwafels",
	"Omdraaien, neef": "Volg de klok", "Flessenpost": "Flessen", "Eén klomp": "Klompen", "Op de pof": "Rekeningen", "Allemaal links": "Laarzen", "Zes daken": "Bossen riet",
	"Gepiep in de nacht": "Sporen", "U bent uitgenodigd": "Uitnodigingen", "De rolkoffer": "Ringen", "Zes blauwe vaten": "Vaten", "Licht uit, neef uit": "Naar de sluis",
	"Een dak van Riet": "Bossen riet", "Er luidt iets": "Gelui", "Wat drijft, komt aan": "Opgehaald", "De lege stoel": "Volg de klok", "Acht haringen": "Haringen", "Patat onder zeil": "Patat", "Een bos per deur": "Tulpen"}


func line() -> String:
	if now < 0: return ""
	if friends():
		var guests = main.life.guests
		var mate = main.life.mate
		if job.type == "tow":
			if mate.state != "tow": return "Haal %s op   %d / %d m" % [mate.name_(), int(_mine), job.need]
			return "%s   %d / %d m" % [mate.name_(), int(_mine), job.need]
		if job.type == "wish": return "%d / %d   %s" % [count, job.need, guests.WISH[guests._wish] if guests._wish >= 0 else "..."]
		if guests.state in ["wait", ""]: return "Haal %s op" % (main.life.mate.FRIENDS[job.pal].name if job.has("pal") else "je vrienden")
		if job.has("swim") and mate.state != "tow": return "Haal %s op   Sfeer %d%%" % [mate.name_(), roundi(guests.fun * 100.0)]
		return guests.line()
	match job.type:
		"plons": return "Leg stil naast jullie vlot"
		"brug": return "Leg stil voor de hoge brug"
		"keil": return "Leg stil op het meer"
		"helling": return "Leg stil bij de trailerhelling"
		"fierljep": return "Leg stil bij de springsloot"
		"kalender": return main.kalender.line()
		"zeil": return main.wedstrijd.line()
		"buut": return main.verstop.line()
		"sloot": return ""      # the card says it
		"optreden": return "Leg stil naast het vlot"
		"glij": return "Glijbanen %d / %d" % [mini(count, job.need), job.need]
		"steek": return "Leg stil naast het grote vlot"
		"ijs": return "IJs %d / %d" % [count, job.need]
		"draai": return "Pirouettes %d / %d" % [count, job.need]
		"knal": return "Leg stil naast het vlot"
		"kuik": return main.chicks.line()
		"zoek": return "Eieren %d / %d   %s" % [count, _spots.size(), WARMTH[_warmth()][1]] if count < _spots.size() else ""
		"zing": return "Zingen..." if _lights and _lights.sung > 0.0 else "Deuren %d / %d" % [count, _spots.size()]
		"stoet": return ("Windvlaag! Gas los" if _lights and _lights.gust() else "Lampionnen %d van 5" % (_lights.lit() if _lights else 5)) + "   punt %d / %d" % [count, _spots.size()]
		"bak", "koor": return "Leg aan bij het vuur"
		"mand", "zwerm", "touw": return main.sky.line(job.get("gives", []))
		"taart": return ("Hij hangt!  " if _cake and _cake.danger > 0.62 else "") + "Taart: %d lagen   punt %d / %d" % [_cake.left if _cake else 0, count, _spots.size()]
		"plak": return "Affiches %d / %d" % [mini(count, job.need), job.need]
		"slinger": return "Leg stil bij de boom met het touw"
		"tent": return "Leg aan bij het veldje"
		"schip": return "Zakken piepers %d / %d" % [mini(count, job.need), job.need]
		"golf": return "Op de golf %d / %d s" % [mini(int(main.boat.surfed), job.need), job.need] if main.boat.loose else "Zoek de lichte plek op de golf"
		"bel": return "Aangebeld %d / %d" % [count, job.need]
		"surf": return "Surfers %d / %d" % [mini(count, job.need), job.need]
		"tjalk": return "Koffers %d / %d" % [count, job.need]
		"vis": return "Vissen %d / %d" % [count, job.need]
		"hond": return "Sporen %d / %d" % [count, _spots.size()] if count < _spots.size() else "Rustig naar Modder toe"
		"flesjes": return "Flesjes %d / %d%s" % [count, job.need, "   gas los!" if main.hond.state == "terug" and main.boat.speed > 14.0 else ""]
		"dier": return "Spoor %d / %d" % [count, _spots.size()] if count < _spots.size() else "Zachtjes naar de %s" % job.animal
		"trip", "deliver": return "%s %d / %d" % [COUNTED.get(job.name, ""), count, _spots.size()] if _spots.size() > 1 else COUNTED.get(job.name, "")
		"sneak": return "Niet geflitst worden"
		"poles": return "Palen %d / %d" % [mini(count, job.need), job.need] if count < job.need else "Schud Siem af"
		"snow": return "Poppen %d / %d" % [count, job.need]
		"arrest": return "Aangehouden %d / %d" % [count, job.need]
		"sail": return "Zeilers %d / %d" % [count, job.need]
		"cargo": return "Bitterballen %d   punt %d / %d" % [left(), count, _spots.size()]
		"pass": return "Folders %d / %d" % [count, job.need]
		"race": return "Plek %d van %d" % [_place, rivals.size() + 1]
		"yard": return "%s %d / %d" % [job.word, count, job.need]
		"move": return main.sjouw.line()
		"banana": return "%s   doel %d" % [main.banaan.line(), job.stars[0] if main.score < job.stars[0] else job.stars[1] if main.score < job.stars[1] else job.stars[2]]
		"fight": return "%s   doel %d" % [main.nat.line(), job.stars[0] if main.score < job.stars[0] else job.stars[1] if main.score < job.stars[1] else job.stars[2]]
		"score": return "Haal %d punten" % (job.stars[0] if main.score < job.stars[0] else job.stars[1] if main.score < job.stars[1] else job.stars[2])
		"chase": return "Volhouden"
	return ""


func clock() -> float:
	return maxf(job.limit - time, 0.0) if job.has("limit") else time


func text(v: float) -> String:
	match job.unit:
		"tijd": return "%.1f s" % v
		"punten": return "%d punten" % v
		"plons": return "Een plons van %.1f meter" % v
		"stuiters": return "%d keer gestuiterd" % v
		"ballen": return "%d bitterballen heel" % v
		"stukken": return "%d van de 6 stukken over" % v
		"sfeer": return "%d%% sfeer" % v
		"sprong": return ("Een sprong van %.1f meter" % v).replace(".", ",")
		"kalender": return "Een kalender van %d punten" % v
		"letters": return "Nog %d van de 5 letters over" % v
		"plek": return ["", "Laatste", "Derde", "Tweede", "Eerste"][clampi(int(v), 1, 4)] + " over de streep"
		"buut": return "Alle vier gevonden"
		"zwaai": return ("Samen %d punten" if job.type == "helling" else "Een zwaai van %d punten") % v
		"sterren": return "Een liedje van %d %s" % [v, "ster" if v < 2.0 else "sterren"]
		"lagen": return "%d van de 5 lagen heel" % v
		"nat": return "%d van de 5 in het water" % v
		"manden": return "%d van de 5 dingen aangegeven" % v
		"pijlen": return "%d van de 12 op de tel" % v
		"lichtjes": return "%d van de 5 lampionnen aan" % v
		"gaar": return "Een maal van %d %s" % [v, "ster" if v < 2.0 else "sterren"]
		"recht": return "De tent stond %d%% recht" % v
	return "%.1f s voor" % v


## What it takes for three stars, said so that you know what to do.
static func wish(j: Dictionary) -> String:
	var v: float = j.stars[2]
	match j.unit:
		"tijd": return "binnen %d s" % v
		"voorsprong": return "win met %d s voorsprong" % v
		"ballen": return "alle %d bitterballen heel" % v
		"stukken": return "alle zes over"
		"sfeer": return "%d%% sfeer" % v
		"plons": return "een plons van %.1f meter" % v
		"stuiters": return "%d keer stuiteren" % v
		"sprong": return "kom droog aan de overkant"
		"kalender": return "van elk dier een foto met een groen kader"
		"letters": return "krijg zelf hooguit één letter"
		"plek": return "word eerste"
		"buut": return "vind ze zonder omwegen"
		"zwaai": return ("samen %d punten" if j.type == "helling" else "een zwaai van %d punten") % v
		"sterren": return "zo speel je bijna geen noot mis"
		"lagen": return "%s 5 lagen heel" % ("alle" if v >= 5.0 else "%d van de" % v)
		"nat": return "%s 5 in het water" % ("alle" if v >= 5.0 else "%d van de" % v)
		"manden": return "geef oma alles aan"
		"pijlen": return "%d van de 12 op de tel" % v
		"lichtjes": return "%s 5 lampionnen aan" % ("alle" if v >= 5.0 else "%d van de" % v)
		"gaar": return "alles goudbruin, en niets voor de eend"
		"recht": return "zet de tent %d%% recht" % v
	return "%d punten" % v


func update(dt: float, t: float, me: Vector3) -> void:
	# Already there while you still talk about them.
	if friends(): _call_friends()
	if now >= 0 and job.has("rider") and main.life.guests.state == "": main.life.guests.along(job.rider)
	for r in rivals: r.update(dt, t, me, 220.0)
	if _cake: _cake.sway(dt)
	if _lights: _lights.update(dt, t, me)
	for i in _props.size():
		var n: Node3D = _props[i]
		n.position.y = Map.wave(_spots[i], t)
		n.rotation = Vector3(0.09 * sin(t * 1.5 + i), t * 0.3 + i, 0.09 * cos(t * 1.2 + i))
		if n.has_meta("who") and n.visible:
			n.rotation.y = atan2(_spots[i].x - me.x, _spots[i].y - me.z)
			n.get_meta("who").pose({"hl": Vector3(-0.42, 1.95 + 0.12 * sin(t * 10.0 + i), 0.0), "hr": Vector3(0.42, 1.95 - 0.12 * sin(t * 10.0 + i), 0.0), "look": Vector3(0.2, 0, 0)}, dt)
	var p = target() if now >= 0 else main.pursuit.drop.get("goal")
	# Around a moving boat the column of light would hide who it is: there the arrow is enough.
	_ring.visible = p != null and (running or now < 0 or main.countdown > 0.0) and not (now >= 0 and job.type in ["arrest", "sail", "friends", "tow", "wish", "surf", "tjalk"])
	if _ring.visible:
		_ring.position = Vector3(p.x, 0, p.y)
		_ring.get_child(0).material_override.set_shader_parameter("t", t)
		_ring.get_child(1).scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 4.0))
	for i in _folk.size():
		var f: Dictionary = _folk[i]
		f.node.visible = Vector2(me.x, me.z).distance_to(f.p) < 120.0
		if not f.node.visible: continue
		greet(f, i, dt, t)
	for th in _throws.duplicate():
		th.t += dt / 0.7
		th.node.position = th.from.lerp(th.to, minf(th.t, 1.0)) + Vector3(0, 2.4 * sin(PI * minf(th.t, 1.0)), 0)
		th.node.rotation = Vector3(th.t * 9.0, th.t * 5.0, 0)
		if th.t > 1.0:
			th.node.queue_free()
			_throws.erase(th)


## A customer waves, and jumps for joy with the parcel.
func greet(f: Dictionary, i: int, dt: float, t: float) -> void:
	var wave := 0.12 * sin(t * 9.0 + i)
	if f.got: f.node.pose({"hip": Vector3(0, 0.93 + 0.10 * absf(sin(t * 6.0)), 0), "hl": Vector3(-0.28, 1.75 + wave, 0.0), "hr": Vector3(0.28, 1.75 - wave, 0.0)}, dt)
	else: f.node.pose({"hl": Vector3(-0.25, 1.15, -0.35), "hr": Vector3(0.45 + wave, 1.72, -0.05)}, dt)


func dots() -> Array:
	var out := []
	for r in rivals: out.append([r.pos, Color(1.0, 0.45, 0.75) if r.model == "console" else Color(0.45, 0.80, 0.35), 6.0])
	return out
