extends Node3D
## Short films, played by the game itself: the opening, the start of every part of the story, and the end.
## A place in a film is [metres along the lap, metres to the right of it, height], seen from the point "at" of the lap.
## With a fourth number it is metres east and south of the church tower instead.
## cam and see go from the first to the second place while the shot lasts; see may also be the name of somebody.
## stuff: a model that floats there: [name, along, side, turned], or with a name after it: on the bow of that boat.
## put: who is where at the start of the shot: [along, side, speed, extra]. Everybody stays until the film is over.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Chase = preload("res://scripts/chase.gd")
const Rival = preload("res://scripts/rival.gd")
const World = preload("res://scripts/world.gd")
## Boat, clothes, colours.
const Lampion = preload("res://scripts/lampion.gd")
const CAST := {
	"neef": ["fluister", "man", {0: Color(0.80, 0.57, 0.43), 1: Color(0.95, 0.52, 0.12), 2: Color(0.25, 0.30, 0.42), 4: Color(0.36, 0.21, 0.11)}],
	"jij": ["boat", "skipper", {}],
	"geert": ["boat", "skipper", {0: Color(0.72, 0.46, 0.34), 1: Color(0.20, 0.34, 0.24), 4: Color(0.72, 0.70, 0.66), 5: Color(0.16, 0.24, 0.42), 6: Color(0.80, 0.78, 0.70)}],
	"truus": ["punter", "woman", {0: Color(0.86, 0.62, 0.50), 1: Color(0.78, 0.22, 0.20), 2: Color(0.92, 0.90, 0.84), 4: Color(0.78, 0.42, 0.14)}],
	"rinus": ["console", "tourist", {0: Color(0.88, 0.52, 0.32), 1: Color(0.92, 0.35, 0.62), 2: Color(0.95, 0.94, 0.90), 4: Color(0.92, 0.76, 0.32), 5: Color(0.95, 0.93, 0.86), 6: Color(0.75, 0.20, 0.42)}],
	"wouter": ["politie", "officer", {0: Color(0.80, 0.56, 0.44), 1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.42, 0.24, 0.12), 8: Color(0.90, 0.74, 0.20)}],
	"agent": ["politie", "officer", {0: Color(0.52, 0.34, 0.24), 1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 8: Color(0.90, 0.74, 0.20)}],
	"loes": ["politieski", "woman", {0: Color(0.74, 0.54, 0.44), 1: Color(0.14, 0.20, 0.36), 2: Color(0.20, 0.22, 0.28), 4: Color(0.30, 0.30, 0.33)}],
	"siem": ["visser", "fisher", {0: Color(0.68, 0.45, 0.33), 1: Color(0.42, 0.44, 0.40), 2: Color(0.22, 0.30, 0.20), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)}],
	"sjaak": ["visser", "fisher", {0: Color(0.68, 0.45, 0.33), 1: Color(0.42, 0.44, 0.40), 2: Color(0.10, 0.20, 0.52), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)}],
	"riet": ["punter", "woman", {0: Color(0.76, 0.52, 0.40), 1: Color(0.14, 0.28, 0.18), 2: Color(0.40, 0.25, 0.14), 4: Color(0.66, 0.65, 0.62)}],
	"barones": ["zeilboot", "woman", {0: Color(0.90, 0.72, 0.62), 1: Color(0.42, 0.16, 0.42), 2: Color(0.88, 0.86, 0.80), 4: Color(0.88, 0.86, 0.82)}],
	"schipper": ["punter", "man", {}],
	"berta": ["berta", "koe", {}],
	"gijs": ["fluister", "tourist", {0: Color(0.82, 0.58, 0.44), 1: Color(0.12, 0.48, 0.40), 2: Color(0.90, 0.88, 0.80), 4: Color(0.72, 0.36, 0.12), 5: Color(0.12, 0.48, 0.40), 6: Color(0.92, 0.80, 0.30)}],
	"sproet": ["fluister", "tourist", {0: Color(0.88, 0.67, 0.54), 1: Color(0.85, 0.24, 0.18), 2: Color(0.94, 0.90, 0.80), 4: Color(0.70, 0.32, 0.12), 6: Color(0.92, 0.88, 0.70)}],
	"lange": ["fluister", "man", {0: Color(0.80, 0.58, 0.45), 1: Color(0.24, 0.42, 0.66), 2: Color(0.90, 0.88, 0.80), 4: Color(0.78, 0.60, 0.30)}],
	"krullie": ["fluister", "woman", {0: Color(0.58, 0.38, 0.26), 1: Color(0.94, 0.70, 0.14), 2: Color(0.16, 0.22, 0.38), 4: Color(0.12, 0.09, 0.07)}],
	"slof": ["fluister", "man", {0: Color(0.82, 0.58, 0.42), 1: Color(0.40, 0.20, 0.46), 2: Color(0.40, 0.20, 0.46), 4: Color(0.60, 0.42, 0.22)}],
	"harm": ["punter", "skipper", {0: Color(0.84, 0.56, 0.42), 1: Color(0.84, 0.58, 0.14), 2: Color(0.20, 0.30, 0.44), 4: Color(0.72, 0.30, 0.08), 5: Color(0.24, 0.36, 0.16), 6: Color(0.24, 0.36, 0.16)}],
	"oma": ["boat", "woman", {0: Color(0.86, 0.66, 0.56), 1: Color(0.36, 0.30, 0.62), 2: Color(0.36, 0.30, 0.62), 4: Color(0.94, 0.94, 0.95)}],
}
## By number of the part; "slot" comes after the last job.
const FILMS := {
	0: {"at": 118, "mood": "dag", "shots": [
		{"sec": 3.6, "cam": [[-46, 2, 15], [-22, 1, 8]], "see": [[30, 0, 2], [40, 0, 1]], "say": ["", "Belt-Schutsloot. Meer water dan straat, meer boten dan mensen."], "put": {"neef": [16, 0, 2.2]}},
		{"sec": 4.4, "cam": [[34, 1.6, 1.9], [35.5, 1.4, 1.8]], "see": "neef", "fov": 40, "say": ["jij", "\"Kom varen. Neem een koffer mee. O.\" Meer stond er niet op die kaart."], "put": {"neef": [25, -0.6, 1.4]}},
		{"sec": 3.0, "cam": [[43, -2.2, 1.3], [42, -2.2, 1.2]], "see": "geert", "fov": 58, "say": ["geert", "NEEF! OPZIJ!"], "sound": ["whoosh", 0.8], "put": {"neef": [31, -2.4, 0.4], "geert": [2, 1.7, 19.0, "hop"]}},
		{"sec": 4.2, "cam": [[39.5, -0.4, 2.0], [38.6, -0.2, 1.9]], "see": [[31, -0.2, 1.1], [31, 0.4, 1.1]], "fov": 48, "say": ["geert", "Zo vaar je hier niet. Hier: pet, overall. De baard komt vanzelf."], "put": {"neef": [31, -1.9, 0.0], "geert": [32, 1.7, 0.0]}},
		{"sec": 3.6, "cam": [[47, 2.4, 1.5], [55, 2.6, 1.9]], "see": "jij", "fov": 50, "title": true, "sound": ["go", 1.0], "put": {"neef": [-90, 0, 0.0], "geert": [-94, 0, 0.0], "jij": [36, -0.4, 6.0, "juich"]}}]},
	1: {"at": 346, "mood": "dag", "shots": [
		{"sec": 3.6, "cam": [[30, 3.0, 1.6], [31, 3.0, 1.5]], "see": "rinus", "fov": 46, "say": ["rinus", "Glijbanen! Een parkeerdek! En hier de frietmuur!"], "put": {"rinus": [6, -0.6, 7.0, "juich"]}},
		{"sec": 3.4, "cam": [[-8, -1.4, 2.6], [-5, -1.4, 2.4]], "see": [[24, 0, 0.8], [30, 0, 0.8]], "say": ["jij", "Oom, wie is dat?"], "put": {"jij": [2, -1.8, 0.0], "geert": [3, 1.6, 0.0], "rinus": [20, 0, 8.0]}},
		{"sec": 3.6, "cam": [[12, 0.6, 1.8], [10.6, 0.5, 1.7]], "see": "geert", "fov": 42, "say": ["geert", "Dat, neef, is ellende met een zonnebril."], "title": true, "put": {"rinus": [-90, 0, 0.0]}}]},
	2: {"at": 112, "mood": "dag", "shots": [
		{"sec": 3.6, "cam": [[13, 1.6, 1.8], [11.5, 1.4, 1.8]], "see": "wouter", "fov": 42, "say": ["wouter", "Mijn bordje. Mijn mooie zes. Weg."], "put": {"wouter": [2, -0.8, 0.0]}},
		{"sec": 3.8, "cam": [[66, -0.4, 2.0], [72, -0.4, 1.8]], "see": "jij", "fov": 44, "say": ["wouter", "PAK DIE NEEF!"], "sound": ["whoosh", 0.7], "title": true, "put": {"jij": [26, 1.2, 13.0], "wouter": [17, -1.6, 13.5, "zwaai"], "agent": [8, 1.8, 13.5, "zwaai"]}}]},
	3: {"at": 118, "mood": "kerstnacht", "dark": 1, "shots": [
		{"sec": 3.8, "cam": [[-20, 0, 7], [-12, 0, 5]], "see": [[30, 0, 1.5], [36, 0, 1.5]], "say": ["truus", "Vierduizend lampjes! Let op, daar gaat de stekker!"], "put": {"truus": [6, 1.0, 0.0], "geert": [8, -1.6, 0.0]}},
		{"sec": 4.0, "cam": [[-12, 0, 5], [-9, 0, 4.4]], "see": [[36, 0, 1.5], [34, 0, 1.5]], "say": ["geert", "...Truus?"], "sound": ["thud", 0.5], "off": true, "title": true}]},
	4: {"at": 100, "mood": "dag", "shots": [
		{"sec": 3.8, "cam": [[13, 1.6, 1.9], [12, 1.5, 1.8]], "see": "wouter", "fov": 42, "say": ["wouter", "Hatsjoe! Drie uur achter die ijsvogel aan gezwommen."], "put": {"wouter": [2, -0.6, 0.0]}},
		{"sec": 4.0, "cam": [[40, 1.8, 1.6], [44, 1.8, 1.6]], "see": "jij", "fov": 52, "say": ["wouter", "Voorzichtig met de lak! En niet aan dat knopje zitten!"], "sound": ["go", 1.0], "title": true, "put": {"wouter": [-90, 0, 0.0], "jij": [14, -0.8, 13.0, "juich"]}}]},
	5: {"at": 474, "mood": "dag", "shots": [
		{"sec": 3.8, "cam": [[36, 9, 2.6], [40, 9, 2.6]], "see": "barones", "fov": 50, "say": ["barones", "Geen zuchtje wind. Heerlijk zeilweer."], "put": {"barones": [0, -4, 13.0]}},
		{"sec": 3.6, "cam": [[-9, 3, 2.6], [-6, 3, 2.4]], "see": "barones", "fov": 44, "say": ["jij", "Waarom komt er rook uit haar mast?"], "title": true, "put": {"jij": [2, 0, 0.0], "truus": [3, 5.2, 0.0], "barones": [18, -4, 12.0]}}]},
	6: {"at": 440, "tower": true, "mood": "nacht", "shots": [
		{"sec": 4.0, "cam": [[24, -14, 1.6, 0], [17, -10, 1.8, 0]], "see": "toren", "fov": 46, "ring": true, "say": ["", "Wij hebben geen kerk. En toch luidt er een klok."]},
		{"sec": 4.0, "cam": [[22, 5, 1.5], [22, 4, 1.5]], "see": "schipper", "fov": 46, "say": ["schipper", "Oeoeoeoe..."], "title": true, "put": {"schipper": [0, -3, 4.0]}}]},
	7: {"at": 236, "mood": "dag", "shots": [
		{"sec": 3.8, "cam": [[33, 2.2, 1.7], [35, 2.2, 1.7]], "see": "berta", "fov": 48, "say": ["berta", "Boe."], "sound": ["boe", 1.0], "put": {"berta": [4, -0.6, 9.0]}},
		{"sec": 3.6, "cam": [[-7, 0.2, 2.6], [-4, 0.2, 2.4]], "see": "berta", "fov": 46, "say": ["jij", "Zag jij ook net een koe varen?"], "title": true, "put": {"jij": [2, -1.6, 0.0], "geert": [3, 1.6, 0.0], "berta": [16, 0, 10.0]}}]},
	8: {"at": 426, "mood": "storm", "shots": [
		{"sec": 3.8, "cam": [[-8, 3.4, 4.0], [24, 3.0, 3.6]], "see": "jij", "say": ["wim", "Er staat een licht briesje. Code paars."], "sound": ["donder", 1.0], "put": {"jij": [2, -1, 9.0]}},
		{"sec": 3.6, "cam": [[32, 3, 1.6], [35, 3, 1.6]], "see": "jij", "fov": 54, "say": ["jij", "LICHT BRIESJE?!"], "title": true, "put": {"jij": [10, -0.8, 12.0, "hop"]}}]},
	9: {"at": 92, "mood": "dag", "shots": [
		{"sec": 4.0, "cam": [[-24, 0, 9], [-12, 0, 5]], "see": [[34, 0, 1.5], [40, 0, 1.5]], "say": ["gijs", "Links een brug! Rechts een brug! En voor u: een brug!"], "put": {"gijs": [8, 0.6, 2.4]}},
		{"sec": 3.8, "cam": [[25, -1.2, 1.7], [26, -1.2, 1.7]], "see": "jij", "fov": 48, "say": ["jij", "Gewoon doen alsof je toerist bent. Dwars liggen en zwaaien."], "title": true, "put": {"gijs": [-90, 0, 0.0], "jij": [10, 0.6, 4.0, "juich"]}}]},
	10: {"at": 470, "mood": "avond", "shots": [
		{"sec": 4.2, "cam": [[40, 34, 6, 0], [27, 23, 4.5, 0]], "see": "toren", "fov": 46, "ring": true, "say": ["", "De Beulakerwijde. Hier lag het dorp. Tot het water kwam."]},
		{"sec": 3.8, "cam": [[19, 1.0, 1.9], [17.6, 0.9, 1.8]], "see": [[8, 0.4, 1.0], [8, 0.4, 1.0]], "fov": 46, "say": ["geert", "Omdraaien, neef. Hier varen wij niet."], "put": {"jij": [8, 2.4, 0.0], "geert": [7, -1.8, 0.0]}},
		{"sec": 4.0, "cam": [[12, -11, 2.2, 0], [9, -8, 2.6, 0]], "see": "toren", "fov": 52, "ring": true, "say": ["jij", "Er brandt licht in die toren."], "title": true}]},
	11: {"at": 346, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-14, 1.5, 6], [-4, 1.2, 4]], "see": [[30, 0, 0.8], [30, 0, 0.8]], "say": ["", "\"Kom varen. Neem een koffer mee.\" Drie kaarten. Dit keer zelf verstuurd."], "put": {"sproet": [20, 0.8, 1.0], "lange": [29, -1.2, 0.8], "krullie": [38, 1.0, 0.9]}},
		{"sec": 3.4, "cam": [[25, 1.0, 1.9], [26, 0.8, 1.8]], "see": "sproet", "fov": 46, "say": ["siem", "ER LIGGEN ER DRIE DWARS IN DE VAART!"], "sound": ["boe", 1.3], "put": {"sproet": [17, -0.6, 1.2, "juich"]}},
		{"sec": 3.8, "cam": [[14, 0.4, 1.8], [12.8, 0.3, 1.7]], "see": [[4, 0, 1.1], [4, 0, 1.1]], "fov": 50, "say": ["geert", "Neef. Volgens mij zijn die van jou."], "title": true, "put": {"sproet": [60, 0.6, 0.0], "lange": [70, -1, 0.0], "krullie": [80, 1, 0.0], "jij": [4, 1.7, 0.0], "geert": [5, -1.6, 0.0]}}]},
	12: {"line": [Vector2(-271, 161), Vector2(0.13, 0.99)], "at": 899, "shut": true, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-24, 1.0, 7], [-10, 0.8, 4.5]], "see": [[30, 0, 1.0], [30, 0, 1.0]], "say": ["", "Zwartsluis. Hier houdt de sloot op en begint de wereld. Als de sluis opengaat."], "put": {"jij": [6, -1.4, 1.0], "geert": [2, 1.5, 1.0]}},
		{"sec": 3.8, "cam": [[21.5, -1.0, 1.3], [21, -0.8, 1.3]], "see": "sjaak", "fov": 44, "say": ["sjaak", "GESLOTEN! Klomp kwijt!"], "sound": ["boe", 1.2], "put": {"sjaak": [17, 0.6, 0.0, "zwaai"], "jij": [6, -1.6, 0.0], "geert": [5, 1.6, 0.0]}},
		{"sec": 3.8, "cam": [[13, 0.4, 1.8], [12, 0.3, 1.7]], "see": [[5, 0, 1.1], [5, 0, 1.1]], "fov": 50, "say": ["jij", "Is dat Siem?"], "title": true, "put": {"sjaak": [60, 0, 0.0]}}]},
	14: {"at": 30, "mood": "dag", "shots": [
		{"sec": 4.0, "cam": [[-22, 2, 7], [-8, 1.5, 4.5]], "see": [[44, 0, 1.0], [48, 0, 1.0]], "say": ["", "Een dag na de storm. In Kalenberg hangt overal was. Alleen niet van henzelf."], "put": {"jij": [8, -1.6, 2.0], "geert": [4, 1.6, 2.0]}},
		{"sec": 3.8, "cam": [[25.5, -1.0, 1.7], [25, -0.8, 1.6]], "see": "truus", "fov": 44, "say": ["truus", "Dat laken is van mij. En dat ook. En dat is... o jee."], "put": {"truus": [20, 0.6, 0.0], "jij": [6, -1.6, 0.0], "geert": [5, 1.6, 0.0]}},
		{"sec": 3.8, "cam": [[13, 1.8, 1.8], [12, 1.7, 1.7]], "see": "geert", "fov": 44, "say": ["geert", "Truus. Waar is mijn vlag?"], "title": true, "put": {"truus": [30, 0, 0.0], "geert": [5, 1.6, 0.0], "jij": [-3, -1.8, 0.0]}}]},
	15: {"at": 118, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-30, 2, 8], [-12, 1.5, 5]], "see": [[40, 0, 1.0], [44, 0, 1.0]], "say": ["", "Op een dag stond er een piano op de steiger. Dat is hier meestal een slecht teken."], "put": {"jij": [8, -1.6, 2.0], "geert": [4, 1.6, 2.0]}},
		{"sec": 3.8, "cam": [[25.5, -1.0, 1.7], [25, -0.8, 1.6]], "see": "sjaak", "fov": 44, "say": ["sjaak", "IK BEN VERLIEFD!"], "put": {"sjaak": [20, 0.6, 0.0, "juich"], "jij": [6, -1.6, 0.0], "geert": [5, 1.6, 0.0]}},
		{"sec": 3.8, "cam": [[13, 1.8, 1.8], [12, 1.7, 1.7]], "see": "geert", "fov": 44, "say": ["geert", "Vijftig jaar niks horen. En dan dit."], "title": true, "put": {"sjaak": [30, 0, 0.0], "geert": [5, 1.6, 0.0], "jij": [-3, -1.8, 0.0]}}]},
	13: {"at": 30, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-30, 2, 9], [-14, 1.5, 6]], "see": [[40, 0, 1.0], [44, 0, 1.0]], "say": ["", "Kalenberg. Een gracht, een brug, en verder riet. Ergens daarin woont Riet."], "put": {"jij": [6, -1.6, 2.0], "geert": [2, 1.6, 2.0]}},
		{"sec": 3.8, "cam": [[37.5, -1.0, 1.7], [37, -0.8, 1.6]], "see": "riet", "fov": 44, "say": ["riet", "Laars."], "put": {"riet": [32, 0.6, 0.0], "jij": [16, -1.6, 0.0], "geert": [15, 1.6, 0.0]}},
		{"sec": 3.8, "cam": [[24, 0.4, 1.8], [23, 0.3, 1.7]], "see": [[15, 0, 1.1], [15, 0, 1.1]], "fov": 50, "say": ["jij", "Is dat een groet?"], "title": true, "put": {"riet": [70, 0, 0.0]}}]},
	# The summer: all of these play beside your own raft, as it is at that moment.
	16: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.4, "cam": [[-30, -19, 6], [-13, -9.5, 2.6]], "see": [[0, 0, 0.4], [0, 0, 0.4]], "say": ["", "Eind juni. Achter op de Belterwijde drijven vier vaten en een paar planken."], "put": {"neef": [-13, 8, 0.0], "geert": [-13, 12, 0.0]}},
		{"sec": 3.4, "cam": [[-6.5, 9.4, 1.8], [-7.4, 9.5, 1.7]], "see": "neef", "fov": 42, "say": ["jij", "Oom, wat is dat?"], "put": {"geert": [-14, 11, 0.0], "neef": [-13, 7.6, 0.0]}},
		{"sec": 3.8, "cam": [[-7.6, 9.4, 1.8], [-8.4, 9.6, 1.7]], "see": "geert", "fov": 42, "say": ["geert", "Dat, neef, is een begin."], "title": true}]},
	17: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-11, 8.5, 1.5], [-9.5, 8, 1.7]], "see": [[0, 0, 1.2], [0, 0, 1.2]], "fov": 50, "say": ["", "Het tweede weekend. Het vlot heeft een vlag. Het lekt ook, maar nu officieel."], "put": {"lange": [70, 12, 0.0]}},
		{"sec": 3.6, "cam": [[34, 8, 1.6], [30, 8.4, 1.5]], "see": "lange", "fov": 46, "say": ["sproet", "DAAR IS LANGE! Hij zwaait! Met allebei zijn handen!"], "sound": ["whoosh", 0.9], "put": {"lange": [54, 11, -9.0, "juich"]}},
		{"sec": 3.6, "cam": [[14, 13, 2.4], [15, 13.4, 2.2]], "see": [[4, 6, 1.0], [4, 6, 1.0]], "fov": 50, "say": ["lange", "Ik zie jullie vlag! Ik zie alleen de... boomstam niet."], "sound": ["thud", 0.7], "title": true, "put": {"lange": [-90, 40, 0.0]}}]},
	18: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "mist", "shots": [
		{"sec": 4.2, "cam": [[26, 14, 3.0], [20, 11, 2.2]], "see": "wouter", "fov": 46, "say": ["wouter", "Hier lag vorige week niks. En nu ligt er een bank. Met een snoek erop."], "put": {"wouter": [10, 7.5, 0.0]}},
		{"sec": 3.8, "cam": [[-9, 9, 1.8], [-8, 8.4, 1.7]], "see": [[0, 0, 1.2], [0, 0, 1.2]], "fov": 48, "say": ["sproet", "Niet bewegen. Dan denkt hij dat we een eiland zijn."], "title": true, "put": {"wouter": [22, 14, 0.0]}}]},
	19: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 3.8, "cam": [[30, 9.5, 1.7], [31, 9.5, 1.6]], "see": "rinus", "fov": 44, "say": ["rinus", "Hier komt de frietmuur! Dat drijvende ding kan weg!"], "put": {"rinus": [14, 7.5, 6.0, "juich"], "krullie": [60, 30, 0.0]}},
		{"sec": 3.8, "cam": [[21.5, 13.4, 1.7], [21, 13.2, 1.6]], "see": "krullie", "fov": 42, "say": ["krullie", "Ik ben van de personeelszaken. Ik zeg niks. Maar mooi vlot."], "put": {"rinus": [80, 8, 0.0], "krullie": [15, 12, 0.0]}},
		{"sec": 3.4, "cam": [[-11, 9, 2.2], [-9.5, 8.4, 2.0]], "see": [[0, 0, 1.4], [0, 0, 1.4]], "fov": 48, "say": ["lange", "Er ontbreekt alleen een dak."], "title": true}]},
	20: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "avond", "shots": [
		{"sec": 4.4, "cam": [[-24, 20, 5], [-14, 12, 2.6]], "see": [[0, 0, 1.6], [0, 0, 1.6]], "fov": 48, "say": ["", "Elke avond zet Geert een bord te veel neer. Niemand vraagt waarom."], "put": {"geert": [-6, 7.2, 0.0]}},
		{"sec": 3.6, "cam": [[0.6, 9.6, 1.8], [-0.4, 9.4, 1.7]], "see": "geert", "fov": 42, "say": ["krullie", "Voor wie is dat bord, Geert?"]},
		{"sec": 4.0, "cam": [[-0.4, 9.4, 1.7], [-1.0, 9.2, 1.65]], "see": "geert", "fov": 38, "say": ["geert", "Voor als er iemand komt."], "title": true}]},
	22: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "avond", "shots": [
		{"sec": 4.4, "cam": [[-26, 20, 6], [-15, 12, 3]], "see": [[0, 0, 1.6], [0, 0, 1.6]], "fov": 48, "say": ["", "September. De toeristen zijn weg. Het riet kleurt. En niemand zegt hardop dat het bijna voorbij is."]},
		{"sec": 4.0, "cam": [[0.6, 9.6, 1.8], [-0.4, 9.4, 1.7]], "see": [[0, 0, 1.2], [0, 0, 1.2]], "fov": 44, "say": ["sproet", "Zeg. Een weekendje. Hoeveel dagen heeft dat eigenlijk?"], "title": true}]},
	21: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.6, "cam": [[-20, 18, 7], [-12, 11, 3]], "see": [[0, 0, 0.8], [0, 0, 0.8]], "fov": 48, "say": ["", "Maandag. Zes vaten, een bank, en vier mensen die een tijdje niks zeggen."], "put": {"truus": [60, 10, 0.0]}},
		{"sec": 4.0, "cam": [[24, 4.4, 2.0], [23.2, 4.6, 1.9]], "see": "truus", "fov": 50, "say": ["truus", "WIE VAN JULLIE MIST ER EEN PIANO?"], "sound": ["boe", 1.2], "title": true, "put": {"truus": [34, 8.6, -1.6, "juich"]}}]},
	23: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "mist", "shots": [
		{"sec": 4.4, "cam": [[-26, 19, 5], [-15, 12, 2.8]], "see": [[0, 0, 1.4], [0, 0, 1.4]], "fov": 48, "say": ["", "Oktober. Iedereen is naar huis. Hier dus."]},
		{"sec": 3.4, "cam": [[-6.4, 8.8, 1.8], [-5.8, 8.4, 1.7]], "see": [[0, 0.6, 1.3], [0, 0.6, 1.3]], "fov": 44, "say": ["sproet", "Er wordt geklopt."], "sound": ["thud", 1.4], "stuff": [["deur", 0.4, 4.0, 0.4]]},
		{"sec": 4.0, "cam": [[-3.6, 9.6, 2.9], [-3.0, 9.0, 2.7]], "see": [[0.9, 4.0, 0.1], [0.9, 4.0, 0.1]], "fov": 44, "say": ["lange", "We hebben geen deur."], "sound": ["thud", 1.2], "title": true}]},
	24: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.6, "cam": [[-28, 20, 6], [-16, 13, 3]], "see": [[-1, 0, 1.4], [-1, 0, 1.4]], "fov": 48, "say": ["", "Op vakantie gaan is weggaan van waar je bent. Dat is lastig als je al weg bent."], "put": {"krullie": [44, 9, 0.0]}},
		{"sec": 3.6, "cam": [[21, 12.6, 1.8], [20.4, 12.2, 1.7]], "see": "krullie", "fov": 44, "say": ["krullie", "Ik heb de koffers ingepakt!"], "put": {"krullie": [15, 9, 0.6, "juich"]}},
		{"sec": 3.6, "cam": [[-9, 9.4, 2.0], [-8, 9, 1.9]], "see": [[0, 0, 1.3], [0, 0, 1.3]], "fov": 46, "say": ["lange", "Die waren nog niet uitgepakt."], "title": true}]},
	25: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.2, "cam": [[-30, 22, 7], [-17, 13, 3.4]], "see": [[-1, 0, 1.4], [-1, 0, 1.4]], "fov": 48, "say": ["", "Drie dagen lang gebeurde er niets. Iedereen vond dat prettig, op één na."], "put": {"rinus": [70, 9, 0.0]}},
		{"sec": 3.6, "cam": [[29, 12.4, 1.7], [28, 12.2, 1.6]], "see": "rinus", "fov": 44, "say": ["rinus", "IK HEB EEN PLAN! EN AL EEN STEMPEL!"], "sound": ["whoosh", 0.8], "put": {"rinus": [13, 9, 5.0, "juich"], "geert": [-90, 9, 0.0]}},
		{"sec": 4.0, "cam": [[-11, 13.6, 1.8], [-11.6, 13.2, 1.7]], "see": "geert", "fov": 40, "say": ["geert", "De vorige keer dat hij een plan had, dreef mijn schuur weg."], "title": true, "put": {"geert": [-17, 9.4, 0.0], "rinus": [70, 9, 0.0]}}]},
	26: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.4, "cam": [[-30, 22, 7], [-17, 14, 3.4]], "see": [[1, 0, 1.4], [1, 0, 1.4]], "fov": 48, "say": ["", "Oma telt haar verjaardagen niet. Ze telt wie er te laat is."], "put": {"truus": [70, 9, 0.0]}},
		{"sec": 3.8, "cam": [[25, 13.0, 1.9], [24.4, 12.6, 1.8]], "see": "truus", "fov": 46, "say": ["truus", "NIET KIJKEN! HET IS EEN VERRASSING!"], "put": {"truus": [17, 9, 0.8, "juich"]}, "stuff": [["taart", 0, 0, 0, "truus"]]},
		{"sec": 3.8, "cam": [[5.4, 6.4, 1.8], [4.8, 6.0, 1.75]], "see": [[1.4, 2.0, 1.4], [1.4, 2.0, 1.4]], "fov": 40, "say": ["oma", "Vijf lagen. Ze overdrijft weer."], "title": true}]},
	27: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "nacht", "shots": [
		{"sec": 4.6, "cam": [[-30, 24, 7], [-17, 15, 3.4]], "see": [[2, 0, 1.6], [2, 0, 1.6]], "fov": 48, "say": ["", "Elf november. Om vijf uur is het donker. Om zes uur komen er lichtjes over het water."], "put": {"krullie": [60, 10, 0.0], "slof": [66, 12, 0.0]}},
		{"sec": 3.8, "cam": [[27, 13.4, 1.8], [25.6, 13.0, 1.7]], "see": "krullie", "fov": 46, "say": ["sproet", "KINDEREN! VERSTOP HET SNOEP!"], "put": {"krullie": [16, 9.6, 2.0, "juich"], "slof": [10, 11.4, 2.0]}, "stuff": [["lampion", 0, 0, 0, "krullie"], ["lampion", 0, 0, 0, "slof"]]},
		{"sec": 4.0, "cam": [[-6, 13.4, 1.9], [-5.2, 12.8, 1.8]], "see": [[1, 1.6, 1.4], [1, 1.6, 1.4]], "fov": 44, "say": ["lange", "Dat zijn Krullie en Slof."], "title": true}]},
	28: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "winter", "shots": [
		{"sec": 4.6, "cam": [[-38, 30, 8], [-21, 18, 3.6]], "see": [[2, 0, 1.6], [2, 0, 1.6]], "fov": 48, "say": ["", "De laatste dag van het jaar. Er ligt sneeuw op het vlot, en niemand is naar huis."], "put": {"truus": [30, 13, 0.0]}},
		{"sec": 4.0, "cam": [[22, 13.6, 1.9], [21, 13.0, 1.8]], "see": "slof", "fov": 46, "say": ["slof", "Is het vlot nou korter geworden? Of ben ik gegroeid?"], "put": {"slof": [13, 9.8, 1.4, "zwaai"]}},
		{"sec": 4.0, "cam": [[-6, 13.4, 1.9], [-5.2, 12.8, 1.8]], "see": [[1, 1.6, 1.4], [1, 1.6, 1.4]], "fov": 44, "say": ["krullie", "Het is min vier, Slof. Zelfs het vlot krimpt."], "title": true}]},
	29: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "lente", "shots": [
		{"sec": 4.8, "cam": [[-38, 30, 9], [-20, 19, 3.8]], "see": [[2, 0, 1.6], [2, 0, 1.6]], "fov": 48, "say": ["", "April. Het ijs is weg, de eenden zijn terug, en het vlot ligt er nog."], "put": {"geert": [32, 14, 0.0]}},
		{"sec": 4.0, "cam": [[22, 13.6, 1.9], [21, 13.0, 1.8]], "see": "slof", "fov": 46, "say": ["slof", "Zijn wij eigenlijk ook trekvogels?"], "put": {"slof": [13, 9.8, 1.4, "zwaai"]}},
		{"sec": 4.0, "cam": [[-6, 13.4, 1.9], [-5.2, 12.8, 1.8]], "see": [[1, 1.6, 1.4], [1, 1.6, 1.4]], "fov": 44, "say": ["krullie", "Trekvogels gaan ook weer weg, Slof."], "title": true}]},
	"koffer": {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "avond", "shots": [
		{"sec": 4.8, "cam": [[-46, 40, 10], [-22, 20, 5]], "see": [[0, 0, 1.6], [0, 0, 1.6]], "fov": 48, "say": ["", "De laatste zaterdag van augustus. Een vlot voor zes, en iedereen is er."],
			"put": {"rinus": [15, 6, 0.0, "juich"], "loes": [-16, 9, 0.0], "siem": [20, -9, 0.0], "sjaak": [13, 14, 0.0, "juich"], "riet": [-13, -7, 0.0], "gijs": [8, 20, 0.0], "barones": [-14, -26, 1.0], "berta": [28, 14, 0.4]}},
		{"sec": 4.2, "cam": [[6.4, 6.6, 1.9], [5.6, 6.0, 1.9]], "see": [[1.2, 2.0, 1.5], [1.0, 2.0, 1.5]], "fov": 42, "say": ["oma", "Vijftig jaar, Geert. Je zei: ik kom zo."]},
		{"sec": 4.0, "cam": [[-3.4, 8.2, 1.8], [-2.8, 7.8, 1.8]], "see": [[0.4, 2.6, 1.6], [0.4, 2.6, 1.6]], "fov": 40, "say": ["geert", "Ik was er bijna, Oma. Er lag een boomstam."]},
		{"sec": 4.2, "cam": [[-8, 11, 2.4], [-9, 11.4, 2.5]], "see": [[0, 0, 1.6], [0, 0, 1.6]], "fov": 46, "say": ["jij", "Volgend jaar weer. Kom varen. Neem een koffer mee."]},
		{"sec": 7.5, "cam": [[-13, 16, 3.4], [-34, 40, 15]], "see": [[0, 0, 1.8], [0, 0, 5]], "fov": 48, "mood": "nacht", "end": ["Einde", "Het weekendje duurde de hele zomer."]}]},
	"vlot": {"line": [Vector2(1385, -325), Vector2(1, 0)], "at": 437, "mood": "avond", "shots": [
		{"sec": 4.6, "cam": [[-46, 40, 9], [-26, 26, 5]], "see": [[0, 0, 1.5], [0, 0, 1.5]], "fov": 50, "say": ["", "Alle boten. Alle koffers. Iedereen die ooit op een kaart stond."],
			"put": {"jij": [-26, 15, 5.0, "juich"], "geert": [-34, 19, 4.0], "truus": [14, 13, 0.0, "juich"], "oma": [-4, 10.5, 0.0, "juich"], "siem": [24, 7, 0.4], "rinus": [22, -8, 0.0, "juich"], "wouter": [-20, -9, 1.0, "zwaai"], "loes": [-18, 6, 0.4], "berta": [30, 14, 0.4], "gijs": [6, 17, 0.0], "barones": [-14, -26, 1.0]}},
		{"sec": 4.0, "cam": [[2.6, 13.6, 1.9], [1.8, 13.2, 1.8]], "see": "oma", "fov": 44, "say": ["oma", "Geen stoel te weinig. Er zijn namelijk geen stoelen."]},
		{"sec": 4.0, "cam": [[-1, 16.5, 1.9], [-2.2, 16.2, 1.8]], "see": [[-11, 13.8, 1.1], [-11, 13.8, 1.1]], "fov": 46, "say": ["geert", "En, neef? Morgen weer naar huis?"], "put": {"jij": [-11, 12.4, 0.0], "geert": [-11, 15.4, 0.0], "loes": [-30, 2, 0.0]}},
		{"sec": 3.6, "cam": [[-3.4, 12.2, 1.7], [-4.2, 12.2, 1.7]], "see": "jij", "fov": 38, "say": ["jij", "Morgen? Dan moet ik weer een boomstam over, oom."]},
		{"sec": 7.0, "cam": [[-16, 24, 4], [-34, 44, 16]], "see": [[0, 0, 2], [0, 0, 5]], "fov": 50, "mood": "nacht", "end": ["Einde", "Morgen weer. Zelfde tijd, zelfde water."]}]},
	30: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "lente", "shots": [
		{"sec": 4.4, "cam": [[34, 17, 4.2], [26, 14.5, 3.2]], "see": [[11, 2, 1.3], [11, 3, 1.3]], "fov": 46, "say": ["", "Mei. Er staat een bankje op het vlot. VRIJ, staat erop."], "put": {"wouter": [44, 13, 0.0]}},
		{"sec": 4.2, "cam": [[28, 13.4, 1.8], [27, 13.0, 1.7]], "see": "wouter", "fov": 44, "say": ["wouter", "Goedemiddag. Dit is geen controle. Ik ben vrij."], "put": {"wouter": [18, 9.6, 1.0, "zwaai"]}},
		{"sec": 4.0, "cam": [[8, 13.6, 2.0], [9, 12.6, 1.9]], "see": [[11.3, 4, 1.0], [11.3, 4, 1.0]], "fov": 44, "say": ["krullie", "Wie heeft dat bankje daar eigenlijk neergezet?"], "title": true}]},
	31: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.4, "cam": [[36, 17, 4.4], [27, 14.5, 3.2]], "see": [[12, 2, 1.3], [12, 3, 1.3]], "fov": 46, "say": ["", "Juni. Op het vlot hangt een briefje: MOTORVRIJ WEEKEND."], "put": {"loes": [44, 13, 0.0]}},
		{"sec": 4.2, "cam": [[28, 13.4, 1.8], [27, 13.0, 1.7]], "see": "loes", "fov": 44, "say": ["loes", "Motoren uit. Allemaal. Ook die van de koelkast."], "put": {"loes": [18, 9.6, 1.0, "zwaai"]}},
		{"sec": 4.0, "cam": [[8, 13.6, 2.0], [9, 12.6, 1.9]], "see": [[11.3, 4, 1.0], [11.3, 4, 1.0]], "fov": 44, "say": ["krullie", "En waar zit jij dan op, Loes?"], "title": true}]},
	32: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.4, "cam": [[37, 17, 4.4], [28, 14.5, 3.2]], "see": [[13, 2, 1.3], [13, 3, 1.3]], "fov": 46, "say": ["", "Juli. Op het vlot missen ze een deurmat, zes worsten en een slipper."], "put": {"barones": [60, 26, 0.0]}},
		{"sec": 4.2, "cam": [[9.4, 9.6, 1.9], [8.6, 9.0, 1.8]], "see": [[3, 1.5, 1.2], [3, 1.5, 1.2]], "fov": 44, "say": ["sproet", "Het was de hond! Die van de kant! Hij is zo LIEF!"]},
		{"sec": 4.0, "cam": [[24, 12.6, 2.0], [25, 12.0, 1.9]], "see": [[17.8, 4, 1.0], [17.8, 4, 1.0]], "fov": 44, "say": ["krullie", "Van wie is hij eigenlijk?"], "title": true}]},
	33: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.4, "cam": [[40, 17, 4.4], [31, 14.5, 3.2]], "see": [[15, 2, 1.3], [15, 3, 1.3]], "fov": 46, "say": ["", "Augustus. Er komt een boer aan boord. Met een koffer."], "put": {"harm": [60, 26, 0.0]}},
		{"sec": 4.4, "cam": [[30, 13.4, 1.8], [29, 13.0, 1.7]], "see": "harm", "fov": 44, "say": ["harm", "Dertig koeien. Twaalf schapen. Eén gans. Niet aankijken, die gans."], "put": {"harm": [20, 9.6, 1.0]}},
		{"sec": 4.0, "cam": [[8, 13.6, 2.0], [9, 12.6, 1.9]], "see": [[11.3, 4, 1.0], [11.3, 4, 1.0]], "fov": 44, "say": ["krullie", "Heeft iemand hier ooit een plant in leven gehouden?"], "title": true}]},
	34: {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "shots": [
		{"sec": 4.6, "cam": [[42, 24, 3.0], [34, 21, 2.4]], "see": [[22, -14, 9.0], [22, -14, 10.0]], "fov": 56, "say": ["", "September. Achter het vlot staat iets wat er gisteren niet stond."], "stuff": [["ballon", 24, -20, 0.6]], "put": {"oma": [60, 26, 0.0], "barones": [64, 30, 0.0]}},
		{"sec": 4.2, "cam": [[30, 13.4, 1.8], [29, 13.0, 1.7]], "see": "oma", "fov": 44, "say": ["oma", "Tachtig ben ik. En ik heb het dorp nog nooit van boven gezien."], "put": {"oma": [20, 9.6, 1.0]}},
		{"sec": 4.2, "cam": [[36, 14.6, 1.9], [35, 14.0, 1.8]], "see": "barones", "fov": 44, "say": ["barones", "Ik heb hem nog nooit gebruikt. Hij was in de aanbieding."], "title": true, "put": {"barones": [27, 9.6, 1.0]}}]},
	"jaar": {"line": [Vector2(850, 92), Vector2(1, 0)], "at": 408, "mood": "dag", "song": 6, "shots": [
		{"sec": 3.81, "raft": 4, "late": 0.0, "mood": "dag", "cam": [[-10, 13, 3.4], [-7, 10.5, 2.6]], "see": [[0, 0, 1.2], [0, 0, 1.2]], "fov": 46, "say": ["", "Mei. Vier vaten, een plank en een vlag."]},
		{"sec": 3.81, "raft": 19, "late": 0.0, "mood": "avond", "cam": [[9, 12.5, 3.2], [6, 10.5, 2.5]], "see": [[0, 0, 1.4], [0, 0, 1.4]], "fov": 46, "say": ["", "Juli. Er kwam een dak op. En een piano."]},
		{"sec": 3.81, "raft": 40, "late": 1.0, "mood": "herfst", "cam": [[16, 14, 3.6], [12, 13, 2.9]], "see": [[2.5, 0, 1.5], [2.5, 0, 1.5]], "fov": 48, "say": ["", "Oktober. Alle tenten waren weg. Behalve wij."]},
		{"sec": 3.81, "raft": 52, "late": 1.0, "mood": "winter", "cam": [[19, 13, 3.4], [16, 11, 2.7]], "see": [[7, 1, 1.4], [7, 1, 1.4]], "fov": 48, "say": ["", "December. Er lag ijs. Slof heeft het getest."]},
		{"sec": 3.81, "raft": 56, "late": -1.0, "mood": "lente", "cam": [[-17, 14, 3.2], [-13, 11, 2.4]], "see": [[-4, 1, 1.2], [-4, 1, 1.2]], "fov": 46, "say": ["slof", "Maandag ga ik echt naar huis."]},
		{"sec": 3.81, "raft": 56, "late": -1.0, "mood": "lente", "cam": [[9.4, 11.6, 2.3], [10.2, 10.4, 2.0]], "see": [[11.3, 4, 0.9], [11.3, 4, 0.9]], "fov": 44, "say": ["", "Slof ging die maandag niet naar huis."]},
		{"sec": 9.0, "raft": 56, "late": -1.0, "mood": "avond", "cam": [[2, 17, 3.6], [-16, 46, 17]], "see": [[1.5, 0, 1.8], [1, 0, 5]], "fov": 48, "end": ["Eén jaar", ""]}]},
	"slot": {"at": 488, "mood": "avond", "lamps": true, "shots": [
		{"sec": 3.6, "cam": [[29, -4.2, 1.7], [28.2, -4.4, 1.6]], "see": "oma", "fov": 42, "ring": true, "say": ["oma", "ETEN!"],
			"put": {"oma": [24, -6, 0.0, "juich"], "geert": [6, 2, 2.5], "truus": [17, 9, 1.0], "wouter": [-6, -7, 2.5, "zwaai"], "rinus": [-2, 12, 2.5, "juich"], "siem": [46, 2, 0.4], "berta": [38, 7, 0.6], "loes": [-10, 1, 2.5], "gijs": [6, 7, 1.5], "barones": [48, 16, 0.6]}},
		{"sec": 4.4, "cam": [[70, 13, 5.5], [60, 10, 4.2]], "see": [[24, -2, 1.5], [28, -3, 1.5]], "fov": 56, "ring": true, "say": ["", "Voor het eerst sinds 1974 kwam iedereen op tijd."]},
		{"sec": 4.0, "cam": [[37, 0.6, 1.9], [36, 0.5, 1.8]], "see": [[26, 0.2, 1.1], [26, 0.2, 1.1]], "fov": 44, "say": ["geert", "En, neef? Morgen weer naar huis?"], "put": {"jij": [26, 2.4, 0.0], "geert": [25, -1.8, 0.0], "berta": [12, -8, 0.0], "gijs": [10, 8, 0.0], "truus": [14, 12, 0.0], "wouter": [4, -4, 0.0], "loes": [2, 3, 0.0], "rinus": [6, 16, 0.0, "juich"]}},
		{"sec": 3.6, "cam": [[34, 2.9, 1.7], [33, 2.8, 1.7]], "see": "jij", "fov": 38, "say": ["jij", "Mijn koffer ligt nog in de sloot, oom."]},
		{"sec": 6.0, "cam": [[66, 4, 5], [84, 6, 15]], "see": [[30, -4, 3], [30, -4, 7]], "fov": 50, "ring": true, "mood": "nacht", "end": ["Einde", "Al ligt er morgen gewoon weer een boomstam in de vaart."], "put": {"oma": [20, -5, 0.0]}}]},
}

signal over
## Pictures of the last film change on the beat: this long is one line of the song.
const LINE := 3.81

var main: Node
var on := false
var film: Dictionary = {}
var shot := -1
var t := 0.0
var _part = 0
var _actors := {}
var _lamps: Array = []
var _paper: Node3D            # paper lanterns that somebody holds
var _stuff: Array = []       # [node, place or nothing]
var _then := Callable()
var _fov := 50.0
var _from: Array = []
var _was := {}


func setup(new_main: Node) -> void:
	main = new_main


## which: a part of the story, or "slot". then: called when it is over or skipped.
func begin(which, then: Callable, made := {}) -> void:
	stop()
	_part = which
	film = made if made else FILMS[which]
	_then = then
	on = true
	_was = {"tower": main.life.beulake.shown}
	main.boat_node.visible = false
	main.boat.place(_flat([0, 0, 0]), _flat([8, 0, 0]) - _flat([0, 0, 0]), 0.0)
	main.world.mood(film.mood)
	if film.has("dark"): main.world.lights(1.0)
	main.world.arrive(main.boat.pos)
	if film.has("tower"): main.life.beulake.show_up(true)
	for n in [main.life.traffic, main.life.police, main.life.fisher]: n.visible = false
	if _part is String and not made or not _part is String and _part == 10: main.life.beulake.lamp(true)
	if film.has("shut"): main.life.sluis.open = [0.0, 0.0]
	if film.has("lamps"):
		for i in 7:
			for side in [-1.0, 1.0]:
				var p := _flat([-14 + i * 11, side * 7.0 + 1.5, 0])
				_lamps.append(main.story._lantern(p))
				_lamps[-1].set_meta("at", p)
	shot = -1
	if film.has("song"): main.band.hum(film.song)
	_next()


func stop() -> void:
	if not on: return
	on = false
	for a in _actors.values(): a.queue_free()
	_actors.clear()
	for l in _lamps: l.queue_free()
	for q in _stuff: if is_instance_valid(q[0]): q[0].queue_free()
	_stuff.clear()
	if _paper:
		_paper.stop()
		_paper.queue_free()
		_paper = null
	_lamps.clear()
	main.band.hush()
	if film.has("song"):
		main.world.late = 0.0
		main.vlot.show_up(main.story.summer())
	main.boat_node.visible = true
	for n in [main.life.traffic, main.life.police, main.life.fisher]: n.visible = true
	main.life.beulake.show_up(_was.tower)
	main.life.beulake.lamp(main.life.beulake.lit())
	if film.has("dark"): main.world.lights(1.0)
	if film.has("shut"): main.life.sluis.reset()


func skip() -> void:
	if not on: return
	stop()
	main.hud.menus.close()
	over.emit()
	var f := _then
	_then = Callable()
	if f.is_valid(): f.call()


func next() -> void:
	# A tap goes on to the next picture, but not by accident straight after the last one.
	if on and t > 0.5: _next()


func _next() -> void:
	shot += 1
	t = 0.0
	if shot >= film.shots.size():
		skip()
		return
	var s: Dictionary = film.shots[shot]
	for id in s.get("put", {}): _put(id, s.put[id])
	for q in s.get("stuff", []):
		if q[0] == "lampion":
			if not _paper:
				_paper = Lampion.new()
				_paper.main = main
				add_child(_paper)
			_paper._stick(_actors[q[4]].body, Vector3(0.55, 0.55, -0.5), Lampion.PAPER[_paper._paper.size() % 5], 1.0)
			continue
		var n: Node3D = load("res://models/%s.glb" % q[0]).instantiate()
		if q.size() > 4:
			_actors[q[4]].body.add_child(n)
			n.position = Vector3(0, 0.62, -1.5)
			World.add(n, World.box(0.66, 0.40, 0.56), World.material(Color(0.62, 0.44, 0.24)), Vector3(0, -0.20, 0))
			# Its layers, one on top of the other.
			for m in n.find_children("laag*", "", true, false): m.position.y = 0.03 + 0.17 * int(String(m.name).trim_prefix("laag"))
		else:
			add_child(n)
			n.rotation.y = q[3]
			_stuff.append([n, _flat([q[1], q[2], 0])])
	if s.has("sound"): main.sound.one(s.sound[0], s.sound[1], 0.8)
	if s.has("ring"): main.life.beulake.ring()
	if s.has("late"): main.world.late = s.late
	if s.has("mood"):
		main.world.mood(s.mood)
		if main.world.winter.visible: main.world.winter.show_up(true)
	if s.has("raft"):
		# The raft as it was then.
		var before_ := {}
		for k in s.raft: before_[k] = 1
		main.vlot.show_up(before_)
	if s.has("off"): main.world.lights(0.0)
	main.hud.menus.film(s.get("say", []), _part if s.has("title") else -1, _credits() if s.has("raft") and s.has("end") else s.get("end", []), next, skip)


## Under the last picture: what you did yourself in that year.
func _credits() -> Array:
	var stars := 0
	for k in main.story.done: if k >= main.Story.FIRST: stars += int(main.story.done[k])
	return ["Eén jaar", "%d weekenden, %d sterren en %d kilometer water. En er is nog plek." % [14, stars, int(main.prizes.counts.get("km", 0.0))]]


func _put(id: String, p: Array) -> void:
	if not _actors.has(id):
		var c: Array = CAST[id]
		var a := Chase.new()
		add_child(a)
		a.build(c[0], c[1], c[2], id == "jij")
		a._wake.material_override = main.world._shader(World.WAKE)
		if id == "schipper": Rival.ghostly(a.body)
		if id == "oma": Rival.tray(a)
		if id in ["neef", "sproet", "lange", "krullie", "slof"]:
			# The famous suitcase.
			var red := World.material(Color(0.80, 0.16, 0.14))
			World.add(a.body, World.box(0.46, 0.66, 0.28), red, Vector3(0.12, 0.72, -0.75))
			for x in [-0.12, 0.36]: World.add(a.body, World.box(0.03, 0.42, 0.03), World.material(Color(0.2, 0.2, 0.22)), Vector3(x * 0.8 + 0.02, 1.2, -0.75))
			World.add(a.body, World.box(0.34, 0.03, 0.03), World.material(Color(0.2, 0.2, 0.22)), Vector3(0.12, 1.42, -0.75))
		_actors[id] = a
	var a: Node3D = _actors[id]
	a.set_meta("s", float(p[0]))
	a.set_meta("side", float(p[1]))
	a.set_meta("extra", p[3] if p.size() > 3 else "")
	a.speed = p[2]
	_move(a, 0.0)


func _move(a: Node3D, dt: float) -> void:
	var s: float = a.get_meta("s") + a.speed * dt
	a.set_meta("s", s)
	var side: float = a.get_meta("side")
	a.pos = _flat([s, side, 0])
	var d := _flat([s + 2.0, side, 0]) - _flat([s - 2.0, side, 0])
	if dt > 0.0: a._face(atan2(-d.x, -d.y), dt)
	else: a.yaw = atan2(-d.x, -d.y)
	a.busy = a.get_meta("extra") == "zwaai"


## From metres along the lap and beside it to the map.
func _flat(p: Array) -> Vector2:
	if film.has("line"):
		# On open water: along a line of its own.
		var way: Vector2 = film.line[1]
		return film.line[0] + way * p[0] + Vector2(-way.y, way.x) * p[1]
	var n := Map.route.size()
	var x: float = fposmod(film.at + p[0] / 4.0, n)
	var i := int(x)
	var q := Map.route[i].lerp(Map.route[(i + 1) % n], x - i)
	var d := (Map.route[(i + 3) % n] - Map.route[posmod(i - 2, n)]).normalized()
	return q + Vector2(-d.y, d.x) * p[1]


func _spot(p: Array) -> Vector3:
	if p.size() == 4: return Vector3(main.life.beulake.AT.x + p[0], p[2], main.life.beulake.AT.y + p[1])
	var q := _flat(p)
	return Vector3(q.x, p[2], q.y)


func _seen(what, k: float) -> Vector3:
	if what is Array: return _spot(what[0]).lerp(_spot(what[1]), k)
	if what == "toren": return main.life.beulake.node.position + Vector3(0, 4.6, 0)
	return _actors[what].body.position + Vector3(0, 1.15, 0)


## Every picture: move everybody, then point the camera.
func update(dt: float, clock: float) -> void:
	if not on: return
	t += dt
	var s: Dictionary = film.shots[shot]
	if t >= s.sec + (0.4 if s.has("say") and s.say[1].length() > 60 else 0.0):
		_next()
		if not on: return
		s = film.shots[shot]
	var me: Vector3 = main.cam.position
	for a in _actors.values():
		_move(a, dt)
		var extra: String = a.get_meta("extra")
		a.act = {"cheer": true} if extra == "juich" else {}
		a.update(dt, clock, me, 260.0)
		if extra == "hop":
			var u := fposmod(t, 1.7) / 1.1
			if u < 1.0:
				a.body.position.y += 5.2 * u * (1.0 - u)
				a.body.rotate_object_local(Vector3.RIGHT, 0.30 * (1.0 - 2.0 * u))
	if _paper: _paper.update(dt, clock, me)
	for q in _stuff: q[0].position = Vector3(q[1].x, Map.wave(q[1], clock) + 0.24, q[1].y)
	for l in _lamps:
		var p: Vector2 = l.get_meta("at")
		l.position.y = Map.wave(p, clock)


func shoot(cam: Camera3D, portrait: bool) -> void:
	var s: Dictionary = film.shots[shot]
	var k := smoothstep(0.0, 1.0, clampf(t / s.sec, 0.0, 1.0))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = s.get("fov", 52) * (1.45 if portrait else 1.0)
	cam.position = _spot(s.cam[0]).lerp(_spot(s.cam[1]), k)
	cam.position.y = maxf(cam.position.y, Map.wave(Vector2(cam.position.x, cam.position.z), main.boat.time) + 0.6)
	cam.look_at(_seen(s.see, k))
