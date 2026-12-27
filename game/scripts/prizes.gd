extends Node3D
## Things to collect: twenty rubber ducks, medals for what you have done, and one small job a day.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Book = preload("res://scripts/boek.gd")
## Chosen by tests/find_spots.gd: you can sail to every one of them.
const DUCKS := [Vector2(34, 14), Vector2(1054, -570), Vector2(-880, 746), Vector2(-870, -290), Vector2(-10, 878), Vector2(546, -418), Vector2(-632, 106), Vector2(330, 462), Vector2(-358, -318), Vector2(-256, 442), Vector2(-454, 874), Vector2(930, -274), Vector2(-682, 456), Vector2(300, -180), Vector2(178, 242), Vector2(680, -194), Vector2(-182, -126), Vector2(102, -170), Vector2(-142, 54), Vector2(506, -214)]
## The wooden shoes of Giethoorn.
const CLOGS := [Vector2(18, 30), Vector2(1256, 876), Vector2(-500, -520), Vector2(-446, 878), Vector2(866, -312), Vector2(350, 738), Vector2(-558, 50), Vector2(872, 386), Vector2(-250, -504), Vector2(-106, 538), Vector2(498, 84), Vector2(1370, 414), Vector2(1142, 34), Vector2(302, -450), Vector2(-582, -222), Vector2(-398, 310), Vector2(534, 454), Vector2(202, 458), Vector2(36, -578), Vector2(466, -206)]
## Bottles with a letter in them, on the Beulakerwijde.
const LETTERS := [Vector2(224, -292), Vector2(790, 836), Vector2(586, 258), Vector2(244, 872), Vector2(646, -560), Vector2(532, 664), Vector2(790, 562), Vector2(475, -376), Vector2(528, 60), Vector2(442, 862), Vector2(664, 616), Vector2(684, 336), Vector2(338, 834), Vector2(-250, -60), Vector2(-640, -520), Vector2(-840, 60), Vector2(-420, 120), Vector2(-60, 480), Vector2(-330, 730), Vector2(60, 150)]
## Boots the reed cutter of Kalenberg has lost. All left ones.
const BOOTS := [Vector2(-50, 10), Vector2(-888, 842), Vector2(1006, 498), Vector2(116, 880), Vector2(730, -406), Vector2(-888, -3), Vector2(-466, -566), Vector2(-386, 510), Vector2(454, 306), Vector2(66, -590), Vector2(1022, -2), Vector2(-468, -108), Vector2(26, 446), Vector2(420, -46), Vector2(-794, 438), Vector2(518, 870), Vector2(-338, 890), Vector2(-182, -326), Vector2(-534, 214), Vector2(-604, 762)]
## Lifebuoys the lock keeper at Zwartsluis has lost.
const HOOPS := [Vector2(-22, -2), Vector2(1378, -522), Vector2(798, 876), Vector2(-546, 878), Vector2(912, 104), Vector2(-770, -184), Vector2(274, -578), Vector2(274, 542), Vector2(-323, -580), Vector2(-644, 342), Vector2(-192, 420), Vector2(1014, -306), Vector2(510, 202), Vector2(710, 514), Vector2(650, -118), Vector2(-419, 609), Vector2(226, 258), Vector2(754, 282), Vector2(868, -106), Vector2(534, 22)]
## what is counted, how many, name, what it takes
const MEDALS := [
	["eend", 5, "Badmeester", "Vind 5 badeendjes"],
	["eend", 20, "Eendenkoning", "Vind ze alle 20. Er vaart er een mee op je boeg"],
	["klomp", 5, "Losse veter", "Vind 5 klompen in Giethoorn"],
	["klomp", 20, "Klompendans", "Vind ze alle 20. Er vaart er een mee op je boeg"],
	["post", 5, "Postbode", "Vis 5 keer flessenpost uit de Beulakerwijde"],
	["post", 20, "Verdronken post", "Vind ze alle 20. Er vaart er een mee op je boeg"],
	["hoepel", 5, "Man overboord", "Vind 5 reddingsboeien in Zwartsluis"],
	["hoepel", 20, "Reddingsbrigade", "Vind ze alle 20. Er vaart er een mee op je boeg"],
	["kaplaars", 5, "Natte sokken", "Vind 5 kaplaarzen in Kalenberg"],
	["kaplaars", 20, "Goed gelaarsd", "Vind ze alle 20. Er vaart er een mee op je boeg"],
	["stil", 3, "Stil genoten", "Laat 3 keer je motor zakken bij de otters van Kalenberg"],
	["doel", 6, "Op stoom", "Haal 6 doelen achter de boot"],
	["doel", 27, "Uitgeleerd", "Haal alle 27 doelen achter de boot"],
	["tuin", 15, "Tuinman", "Glij 15 keer door de was, een badje, een terras of over een trampoline"],
	["schut", 5, "Sluiswachter", "Laat je 5 keer schutten in de sluis van Zwartsluis"],
	["vis", 10, "Geduld", "Vang 10 vissen vanuit je boot. Lig stil en pak je hengel"],
	["vissoort", 8, "Visboer", "Vang alle 8 soorten vis"],
	["stam", 25, "Houthakker", "Spring 25 keer over een boomstam"],
	["brug", 1, "Bruggenbouwer", "Spring een keer over een brug"],
	["langs", 30, "Kapper", "Scheer 30 keer rakelings langs een boot"],
	["over", 5, "Overstekend wild", "Spring over 5 varende boten"],
	["bocht", 60, "Bochtenwerk", "Maak 60 strakke bochten of drifts"],
	["combo", 8, "Kettingzaag", "Haal een combo van 8"],
	["los", 8, "Spoorloos", "Schud de politie 8 keer af"],
	["blok", 8, "Door de zeef", "Vaar 8 keer door een blokkade"],
	["paling", 5, "Gladde aal", "Laat 5 politieboten uitglijden over paling"],
	["heli", 1, "Onder de radar", "Raak de helikopter kwijt"],
	["spuit", 5, "Kameleon", "Vaar 5 keer ongezien door Siems spuiterij"],
	["bekers", 1, "Kampioen van de sloot", "Win een race van je vier vrienden"],
	["bekers", 10, "Prijzenkast vol", "Win van je vrienden op 10 banen"],
	["cup", 1, "Op het hoogste blok", "Win de Slotencup of de Wiedencup"],
	["jacht", 9, "Wouters nachtmerrie", "Haal 9 sterren bij de achtervolgingen"],
	["pop", 20, "Dooi", "Vaar 20 sneeuwpoppen omver in de winter"],
	["golf", 1, "Golfslagbad", "Haal de puntgolf bij het vlot"],
	["hengel", 6, "Stoorzender", "Jaag 6 keer de vissen weg bij een hengelaar"],
	["plons", 25, "Zwemdiploma A", "Klap of plons 25 keer"],
	["klok", 1, "Klokkenluider", "Laat de klok van Beulake luiden, in het verhaal"],
	["hap", 10, "Vaste klant", "Haal 10 keer bitterballen bij De Natte Hap"],
	["soort", 6, "Vogelaar", "Spot 6 soorten dieren voor je natuurkaart"],
	["soort", 12, "Boswachter", "Spot alle 12 soorten dieren"],
	["fles", 15, "Statiegeld", "Gooi 15 keer je flesje weg in een sprong"],
	["modder", 10, "Braaf!", "Laat Modder 10 flesjes terughalen"],
	["touw", 10, "Touwtjespringer", "Spring 10 keer over het touw van de politie"],
	["wouter", 10, "Badmuts voor Wouter", "Gooi Wouter 10 keer van je boot"],
	["bezorgd", 25, "Zwarte markt", "Bezorg 25 keer paling in Smokkel"],
	["km", 100, "Honderd kilometer", "Vaar bij elkaar 100 kilometer"],
	["sleep", 50, "Sleepdienst", "Sleep vrienden bij elkaar 5 kilometer achter je boot"],
	["vriend", 40, "Zwieper", "Laat vrienden 40 trucs doen achter je boot"],
	["sjouw", 25, "Erkend verhuizer", "Breng 25 stukken huisraad over"],
	["droog", 1, "Alles droog over", "Verhuis zonder dat er iets in het water valt"],
	["banaan", 60, "Bananenschudder", "Gooi 60 vrienden van de banaan"],
	["strike", 1, "Strike", "Gooi alle vier tegelijk van de banaan"],
	["drijfnat", 25, "Hoosbui", "Gooi 25 boten drijfnat in het watergevecht"],
	["kurk", 1, "Kurkdroog", "Overleef een watergevecht zonder één spetter"],
	["bestel", 10, "Bezorgdienst", "Breng 10 keer eten naar je vlot"],
	["kuiken", 5, "Moedereend", "Breng in de lente 5 keer kuikens naar hun moeder"],
	["gevonden", 20, "Buut vrij", "Vind 20 keer een vriend bij verstoppertje"],
	["zeil", 1, "Admiraal van de Wijde", "Win de zeilwedstrijd"],
	["zeil_barones", 1, "Van goeden huize", "Versla de barones in de zeilwedstrijd"],
	["zeil", 5, "Zoutwaterbloed", "Win de zeilwedstrijd 5 keer"],
	["kalender", 1, "Hoffotograaf van Truus", "Haal drie sterren met de kalender"],
	["jury", 1, "Bijna een tien", "Haal gemiddeld een 8,5 van de jury op je eigen vlot"],
	["gast", 30, "Veerdienst", "Zet 30 vrienden af waar ze heen willen"],
	["nadoen", 25, "Aap", "Doe achter de boot 25 trucs van je vriend na"],
	["dag", 1, "Een hele dag", "Vaar een hele dag, van ochtend tot avondzon"],
	["dag", 4, "De hele zomer", "Beleef vier hele dagen met je vrienden"],
	["bom", 6, "Zwembad leeg", "Doe een bommetje van 6 meter hoog bij het grote vlot"],
	["slinger", 180, "Tarzan van de Wieden", "Haal 180 punten met één zwaai aan het touw"],
	["trailer", 255, "Zonder te vloeken", "Haal 255 punten met de drie trailers op de helling"],
	["trailer_nat", 1, "Handrem vergeten", "Laat de auto achter de boot aan rijden, het water in"],
	["slinger_band", 3, "Precies in de band", "Land 3 keer vanaf het touw in de band"],
	["keil", 12, "Keilkoning", "Laat een steentje 12 keer stuiteren"],
	["keil_winst", 5, "Steenrijk", "Win 5 keer met keilen van een vriend"],
	["gitaar", 1, "Kampvuurmuzikant", "Speel een liedje bij het vuur"],
	["gitaar_ster", 5, "Straatmuzikant", "Haal drie sterren op alle vijf de liedjes"],
	["bak", 60, "Voor de hele camping", "Bak 60 worsten, burgers en maïskolven"],
	["gans", 5, "Niet aangekeken", "Schud 5 keer de gans van Harm af"],
	["spreeuw", 6, "Onder de zwerm", "Ga 6 keer door de spreeuwen: varend of met de ballon"],
	["ballon", 3, "Natte mand", "Tik 3 keer een luchtballon aan"],
	["bezorgd", 25, "Vers van boven", "Bezorg 25 broodjes uit de luchtballon"],
	["koor", 10, "Kan met dieren praten", "Tik een rij van 10 na in het beestenkoor"],
	["bak_ster", 95, "Meester van de tang", "Haal 95 punten bij de barbecue"],
	["sloot", 1, "Droog gebleven", "Win een potje SLOOT achter de boot"],
	["sloot_alle", 5, "Meester van de sloot", "Versla al je vijf vrienden met SLOOT"],
	["sloot_wouter", 1, "De nieuwe kampioen", "Versla Wouter in vorm met SLOOT, na al je vrienden"],
	["spelen", 1, "Kampioen van de waterspelen", "Win de waterspelen in je eentje van je vier vrienden"],
	["fierljep", 130, "Fries bloed", "Haal 130 punten met één sprong bij het fierljeppen"],
	["fierljep_droog", 5, "Droge sokken", "Kom 5 keer droog aan de overkant bij het fierljeppen"],
	["steken", 25, "Nat pak", "Stoot 25 keer iemand van de plank bij het steekspel"],
	["steken_af", 1, "Kampioen van het steekspel", "Versla alle vijf de stekers op een rij"],
	["steken_droog", 1, "Kurkdroog", "Versla alle vijf de stekers zonder zelf nat te worden"],
	["samenlucht", 3, "Luchtpost", "Spring 3 keer tegelijk met een kitesurfer"],
	["bruggen", 3, "Bruggenspringer", "Spring met je vrienden van 3 verschillende bruggen"],
	["dag_hitte", 1, "Tropenrooster", "Beleef een bloedhete dag met je vrienden"],
	["golf", 30, "Eindeloze golf", "Surf 30 seconden achter de boot zonder touw"],
	["eigenbaan", 1, "Uitzetter", "Zet zelf een racebaan uit"],
	["glij", 10, "Buizenpost", "Glij 10 keer over een pijp, tafels, een caravan of een regenboog"],
	["schansen", 5, "Van alles af", "Spring van alle vijf de soorten schansen: van de frietreclame tot de hooiwagen"],
	["boeggolf", 10, "Meesurfen met de piepers", "Spring 10 keer van de golven van het vrachtschip"],
	["dag_tent", 1, "Kampeerder", "Blijf een nacht slapen met je vrienden"],
	["tent", 90, "Strak als een trommel", "Zet de tent voor 90 procent recht"],
	["dag_brug", 1, "Niet van de brug springen", "Beleef een dag brugspringen met je vrienden"],
	["dag_stil", 1, "Spiegeltje, spiegeltje", "Beleef een windstille dag met je vrienden"],
	["dag_kou", 1, "Nieuwjaarsduik", "Beleef een ijskoude dag met je vrienden"],
	["driekamp", 1, "De patat is geregeld", "Speel een hele driekamp met je vrienden"],
	["zeskamp", 1, "Olympisch nat", "Speel alle zeven de waterspelen op één avond"],
	["beurt", 1, "De telefoon rond", "Speel om de beurt achter de boot met een vriend"],
	["plat", 25, "Tolletje", "Doe 25 trucs plat op het water achter de boot"],
	["ijs", 25, "IJsbreker", "Vaar in de winter 25 keer door het ijs"],
	["kunstrijder", 3, "Kunstrijder", "Draai met je boot 3 pirouettes op de ijsbaan"],
	["slalom", 8, "Boeienbaas", "Slalom 8 keer om vier boeien achter de boot"],
	["nieuwjaar", 1, "Gelukkig nieuwjaar", "Vier middernacht op het water op oudejaarsnacht"],
	["carbid", 10, "Oren dicht", "Laat 10 melkbussen knallen op oudejaarsnacht"],
	["kopbal", 1, "Kopbal", "Vang het deksel van een melkbus met je hoofd"],
	["klus", 25, "Klusjesman", "Maak 25 klusjes af"],
	["vrij_los", 3, "Publieke vijand", "Haal bij vrij varen 3 keer iets uit onder de neus van Wouter en ontsnap"],
]
const DAILY := [
	["soort_dag", 5, "Spot 5 bijzondere dieren, geen eenden"],
	["stam", 6, "Spring 6 keer over een boomstam"], ["langs", 8, "Scheer 8 keer rakelings langs een boot"], ["bocht", 12, "Maak 12 strakke bochten"], ["los", 2, "Schud de politie 2 keer af"],
	["km", 6, "Vaar 6 kilometer"], ["blok", 2, "Vaar 2 keer door een blokkade"], ["over", 1, "Spring over een varende boot"], ["hengel", 2, "Verstoor 2 hengelaars"], ["paling", 1, "Laat een politieboot uitglijden"],
]
## Small jobs, three at a time; a finished one makes room for the next: [what, how many, for one, for more].
const CHORES := [
	["bocht", 4, "Maak een strakke bocht of drift", "Maak %d strakke bochten of drifts"], ["truc", 3, "Doe een truc", "Doe %d trucs"], ["langs", 2, "Scheer vlak langs een boot", "Scheer %d keer vlak langs een boot"],
	["stam", 2, "Spring over een boomstam", "Spring %d keer over een boomstam"], ["soort_dag", 2, "Spot een bijzonder dier", "Spot %d bijzondere dieren"], ["fles", 1, "Gooi in een sprong je flesje weg", "Gooi %d keer in een sprong je flesje weg"],
	["km", 3, "Vaar een kilometer", "Vaar %d kilometer"], ["hengel", 1, "Stoor een hengelaar", "Stoor %d hengelaars"], ["plons", 2, "Klap of plons een keer", "Klap of plons %d keer"],
	["hap", 1, "Haal bitterballen bij De Natte Hap", "Haal %d keer bitterballen"], ["over", 1, "Spring over een varende boot", "Spring over %d varende boten"],
	["sleep", 4, "Sleep een vriend 100 meter", "Sleep een vriend %d00 meter"], ["vriend", 2, "Laat een vriend achter je boot een truc doen", "Laat vrienden %d trucs doen achter je boot"],
	["gast", 2, "Zet een vriend af waar die heen wil", "Zet %d vrienden af waar ze heen willen"],
	["vis", 2, "Lig stil en vang een vis", "Lig stil en vang %d vissen"],
	["brugsprong", 1, "Stop bij een hoge brug en spring eraf", "Spring %d keer van een brug"],
	["keilen", 1, "Lig stil op open water en keil een steentje", "Keil %d keer met een vriend"],
]
const CHORE_POINTS := 1000
const MEDAL_POINTS := 1500
const DAY_POINTS := 3000
const DUCK_POINTS := 500

signal found(count: int)
## A chore went one further, or is finished: which of the three.
signal went(i: int)
signal won(title: String, text: String, points: int)

var counts := {}
var ducks := {}          # index -> true
var clogs := {}
var letters := {}
var hoops := {}
var boots := {}
## What there is to find in this village: the places, the ones found, the model and its name.
var spots: Array: get = _spots
var here: Dictionary: get = _here
var day := 0
var day_count := 0.0
var day_done := false
## The three small jobs of now: [number in CHORES, done so far]. chores_done: how many are finished.
var chores: Array = [[0, 0.0], [1, 0.0], [2, 0.0]]
var chores_done := 0
var _news: Array = []    # medals still to be announced
var _nodes: Array = []
var _dirty := false
var _since := 0.0
var _wait := 0.0


func _spots() -> Array: return {"eend": DUCKS, "klomp": CLOGS, "post": LETTERS, "hoepel": HOOPS, "kaplaars": BOOTS}[thing()]
func _here() -> Dictionary: return {"eend": ducks, "klomp": clogs, "post": letters, "hoepel": hoops, "kaplaars": boots}[thing()]
static func thing() -> String: return {"belt": "eend", "giethoorn": "klomp", "beulaker": "post", "zwartsluis": "hoepel", "kalenberg": "kaplaars"}[Map.place]


func setup() -> void:
	for i in spots.size():
		var n: Node3D = load("res://models/%s.glb" % thing()).instantiate()
		add_child(n)
		n.position = Vector3(spots[i].x, 0, spots[i].y)
		for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 260.0
		_nodes.append(n)
	var cfg := Book.open()
	if Book.used():
		counts = cfg.get_value("prizes", "counts", {})
		ducks = cfg.get_value("prizes", "ducks", {})
		clogs = cfg.get_value("prizes", "clogs", {})
		letters = cfg.get_value("prizes", "letters", {})
		hoops = cfg.get_value("prizes", "hoops", {})
		boots = cfg.get_value("prizes", "boots", {})
		day = cfg.get_value("prizes", "day", 0)
		day_count = cfg.get_value("prizes", "day_count", 0.0)
		day_done = cfg.get_value("prizes", "day_done", false)
		chores_done = cfg.get_value("prizes", "chores_done", 0)
		var kept: Array = cfg.get_value("prizes", "chores", chores)
		if kept.size() == 3 and kept.all(func(c): return c is Array and c.size() == 2 and int(c[0]) < CHORES.size()): chores = kept
	new_day()


static func today() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400.0)


## A new day brings a new job.
func new_day(now := today()) -> void:
	if now == day: return
	day = now
	day_count = 0.0
	day_done = false
	_dirty = true


## The job of today: [what, how many, text].
func job() -> Array:
	return DAILY[posmod(day * 7 + day / 9, DAILY.size())]


func has(i: int) -> bool:
	return counts.get(MEDALS[i][0], 0.0) >= MEDALS[i][1]


## How they hang in the cabinet: what you nearly have first, then what you have, then the rest, the furthest on in front.
func order() -> Array:
	var rank := func(i: int) -> float:
		if has(i): return 1.0 - i * 0.0001
		var part: float = counts.get(MEDALS[i][0], 0.0) / MEDALS[i][1]
		return (2.0 if part >= 0.5 else 0.0) + part * 0.9 - i * 0.0001
	var all := range(MEDALS.size())
	all.sort_custom(func(a, b): return rank.call(a) > rank.call(b))
	return all


func medals() -> int:
	return range(MEDALS.size()).filter(has).size()


## Something happened that counts.
func add(what: String, n := 1.0) -> void:
	var old: float = counts.get(what, 0.0)
	_set_count(what, old + n)
	_chore(what, n)
	var j := job()
	if j[0] == what and not day_done:
		day_count += n
		if day_count >= j[1]:
			day_done = true
			_news.append(["Klus van de dag klaar!", j[2], DAY_POINTS])
			_wait = maxf(_wait, 1.8)


## The biggest one so far.
func best(what: String, size: float) -> void:
	counts[what] = maxf(counts.get(what, 0.0), size)
	_dirty = true


## How many a chore takes: a little more every eleven that you finish, three times as many at most.
func chore_size(i: int) -> int:
	return roundi(CHORES[chores[i][0]][1] * minf(1.0 + 0.5 * (chores_done / CHORES.size()), 3.0))


## Pulling a friend counts per hundred metres; whoever reads it wants to see metres.
func chore_unit(i: int) -> int: return 100 if CHORES[chores[i][0]][0] == "sleep" else 1


func chore_text(i: int) -> String:
	var c: Array = CHORES[chores[i][0]]
	var n := chore_size(i)
	return c[2] if n == 1 else c[3] % n


func _chore(what: String, n: float) -> void:
	for i in 3:
		var c: Array = CHORES[chores[i][0]]
		if c[0] != what: continue
		var old: float = chores[i][1]
		chores[i][1] = old + n
		_dirty = true
		if chores[i][1] >= chore_size(i):
			_news.append(["Klusje klaar!", chore_text(i), CHORE_POINTS])
			_wait = maxf(_wait, 1.8)
			chores_done += 1
			# The next one in line that is not already here.
			var next: int = chores[i][0]
			while chores.any(func(d): return d[0] == next): next = (next + 1) % CHORES.size()
			chores[i] = [next, 0.0]
			add("klus")
			went.emit(i)
		elif floorf(old) != floorf(chores[i][1]): went.emit(i)
		return


## Something of which only the best counts.
func most(what: String, n: float) -> void:
	if n > counts.get(what, 0.0): _set_count(what, n)


func _set_count(what: String, now: float) -> void:
	var old: float = counts.get(what, 0.0)
	counts[what] = now
	_dirty = true
	for m in MEDALS:
		if m[0] == what and old < m[1] and now >= m[1]:
			_news.append(["Medaille: %s" % m[2], m[3], MEDAL_POINTS])
			_wait = maxf(_wait, 1.8)   # first let the message of the moment itself be read


var _metres := 0.0
func step(dt: float, boat) -> void:
	# Ten metres at a time: counting costs more than it seems.
	_metres += boat.speed * dt
	if _metres > 10.0:
		add("km", _metres / 1000.0)
		_metres = 0.0
	var at: Array = spots
	var got: Dictionary = here
	for i in _nodes.size():
		if got.has(i) or boat.pos.distance_squared_to(at[i]) > 14.0: continue
		_nodes[i].visible = false
		_near.erase(i)
		here[i] = true
		add(thing())
		found.emit(here.size())
	_wait -= dt
	if _wait <= 0.0 and not _news.is_empty():
		var n: Array = _news.pop_front()
		won.emit(n[0], n[1], n[2])
		_wait = 2.4
	_since += dt
	if _since > 5.0: save()


## With every pause and now and then while sailing.
func save() -> void:
	_since = 0.0
	if not _dirty: return
	_dirty = false
	var cfg := Book.open()
	for k in ["counts", "ducks", "clogs", "letters", "hoops", "boots", "day", "day_count", "day_done", "chores", "chores_done"]: cfg.set_value("prizes", k, get(k))
	Book.keep()


var _beat := 11
var _near: Array[int] = []
func update(t: float, me: Vector2, show_them: bool) -> void:
	_beat += 1
	if _beat % 12 == 0:
		var at: Array = spots
		var got: Dictionary = here
		_near.clear()
		for i in _nodes.size():
			_nodes[i].visible = show_them and not got.has(i) and me.distance_squared_to(at[i]) < 70000.0
			if _nodes[i].visible: _near.append(i)
	for i in _near:
		var n: Node3D = _nodes[i]
		n.position.y = 0.02 + 0.07 * sin(t * 1.7 + i)
		n.rotation = Vector3(0.05 * sin(t * 1.3 + i), t * 0.25 + i, 0.08 * sin(t * 1.9 + i))


## The nearest ducks that are still out there, for the little map.
func near(me: Vector2, far: float) -> Array:
	var out := []
	var at: Array = spots
	var got: Dictionary = here
	for i in _nodes.size():
		if me.distance_squared_to(at[i]) < far * far and not got.has(i): out.append(at[i])
	return out
