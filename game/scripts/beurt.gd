extends RefCounted
## Taking turns on one phone, as one of the friends: a minute behind the boat, a minute of throwing the others off the
## banana, or all of it and a race besides. Then the phone goes round. Whoever has the least fetches the chips.
## Nothing of it counts for your own record.

const Look = preload("res://scripts/look.gd")
const Mate = preload("res://scripts/mate.gd")
const TIME := 60.0
## A race that nobody finishes has to end some time.
const LONG := 150.0
const WORDS := ["", "Alleen", "Met zijn tweeën", "Met zijn drieën", "Met zijn vieren"]
const LAST := ["%s haalt de patat.", "%s doet morgen de afwas.", "%s mag de band oppompen.", "%s leegt de hoosemmer."]
const PARTS := {
	"plank": ["Trucs", "Een minuut achter de boot, zo veel mogelijk punten."],
	"banaan": ["De banaan", "Een minuut lang de anderen van de banaan gooien."],
	"nat": ["Het watergevecht", "Een minuut lang zo veel mogelijk boten drijfnat gooien."],
	"keil": ["Keilen", "Drie platte stenen. De steen die het vaakst stuitert, telt."],
	"bom": ["Bommetje", "Drie sprongen van het grote vlot. De hoogste plons telt."],
	"touw": ["De touwslinger", "Drie keer zwaaien aan het touw. De beste zwaai telt."],
	"helling": ["De trailerhelling", "Drie boten achteruit het water in. Alle punten samen tellen."],
	"bak": ["De barbecue", "Een rooster vol voor de anderen. Wie het mooist bakt, wint."],
	"steek": ["Het steekspel", "Stoot het dorp van de plank. Drie droge broeken, alle punten tellen."],
	"race": ["De Wijde", "Een race over het grote water. De snelste tijd telt."],
}
const ALL := ["plank", "banaan", "race"]
## All there is, wet and dry in turn, and the race for the end.
const SEVEN := ["keil", "plank", "bom", "banaan", "touw", "nat", "race"]
## How long an evening it is going to be.
const PLANS := [["drie", "De driekamp"], ["lot", "Het lot kiest er drie"], ["zes", "De zevenkamp"]]
const ABOUT := {
	"drie": "Eerst trucs achter de boot, dan de anderen van de banaan gooien, en tot slot een race over De Wijde.",
	"lot": "Trucs, banaan, race, keilen, bommetjes, het touw, de trailerhelling, de barbecue, het steekspel of een watergevecht: drie van de tien, en elke keer andere.",
	"zes": "Keilen, trucs, bommetjes, de banaan, het touw, een watergevecht en een race. Reken op een hele avond.",
}

var main: Node
var on := false
## Who is in it, by their number in mate.gd, and what they had: the more the better, null when not been yet.
var who: Array = []
var had: Array = []
var now := 0
var parts: Array = []
var at := 0
## Over the parts together: whoever wins one gets as many points as there are players.
var sum: Array = []
## Three out of a hat, and other ones when you play again.
var lot := false
var _was := {}


## Three out of the hat: a race is always last.
static func draw() -> Array:
	var hat := SEVEN + ["helling", "bak", "steek"]
	hat.shuffle()
	hat = hat.slice(0, 3)
	hat.sort_custom(func(a, b): return a != "race" and b == "race")
	return hat


## new_parts: empty for whatever comes out of the hat.
func begin(new_main: Node, many: int, new_parts := ["plank"]) -> void:
	main = new_main
	lot = new_parts.is_empty()
	parts = new_parts if not lot else draw()
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	who = five.slice(0, many)
	if _was.is_empty(): _was = {"lap": main.lap, "tow_where": main.tow_where, "kind": main.kind}
	if parts.size() > 1: main.tow_where = "belt"
	_round()


func _round() -> void:
	if lot and on and at > 0: parts = draw()
	on = true
	at = 0
	sum = who.map(func(_q): return 0)
	_next_part()


func _next_part() -> void:
	now = 0
	had = who.map(func(_q): return null)
	_pass_on()


func stop() -> void:
	on = false
	if _was.is_empty(): return
	var other: bool = main.kind != _was.kind
	for k in _was: main.set(k, _was[k])
	_was = {}
	if other: main._set_player()


func name_(i: int) -> String: return Mate.FRIENDS[who[i]].name


## Everybody who has been, the best first.
func order() -> Array:
	var out := range(who.size()).filter(func(i): return had[i] != null)
	out.sort_custom(func(a, b): return had[a] > had[b])
	return out


func total() -> Array:
	var out := range(who.size())
	out.sort_custom(func(a, b): return sum[a] > sum[b])
	return out


func _show(i: int) -> String:
	if parts[at] == "bom": return ("%.1f meter" % (had[i] / 10.0)).replace(".", ",")
	if parts[at] in ["touw", "helling", "bak", "steek"]: return "%d punten" % had[i]
	if parts[at] == "keil": return "%d keer" % had[i]
	if parts[at] != "race": return str(had[i])
	return "niet gehaald" if had[i] <= -LONG * 100.0 else main.Hud.clock(-had[i] / 100.0)


## What there is to beat, below the clock.
func line() -> String:
	var best := order()
	return "" if best.is_empty() else "%s: %s" % [name_(best[0]), _show(best[0])]


## Between two runs: the phone goes to the next one.
func _pass_on() -> void:
	main.hud.menu_open(true)
	var best := order()
	var rows := ["Geef de telefoon aan speler %d. %s" % [now + 1, PARTS[parts[at]][1]]]
	if parts.size() > 1: rows.push_front("Onderdeel %d van %d: %s" % [at + 1, parts.size(), PARTS[parts[at]][0].to_lower()])
	if not best.is_empty(): rows.append("%s staat voor met %s." % [name_(best[0]), _show(best[0])])
	main.hud.menus.result({"title": "%s is aan de beurt" % name_(now), "rows": rows, "buttons": [["Klaar voor de start", true, go], ["Stoppen", false, main._main_menu]]})


func go() -> void:
	var part: String = parts[at]
	if part == "banaan":
		main.play_banana()
		Mate.dress(main.crew.who, who[now], true)
		return
	if part == "nat":
		main.play_fight()
		Mate.dress(main.crew.who, who[now], true)
		return
	if part == "bak":
		main.play_grill()
		return
	if part in ["keil", "bom", "touw", "helling", "steek"]:
		main.play_still(part)
		return
	var need := "board" if part == "plank" else "boat"
	# Nobody can hang behind the air boat.
	if need == "board" and main.kind in ["moeras", "kanadees"]: main.kind = "boat"
	if main.mode != need:
		main.mode = need
		main._set_player()
	if part == "race": main.lap = "wijde"
	main.play(true)
	Mate.dress(main.crew.who, who[now], part == "race")
	if part == "race": main.ghost.hide()
	# The one beside you is somebody who does not play. In a village there is no room for two.
	elif main.tow_where == "belt": main.beside.begin(range(Mate.FRIENDS.size()).filter(func(q): return q not in who)[0])


func came(points: int) -> void:
	had[now] = points
	now += 1
	if now < who.size():
		_pass_on()
		return
	var best := order()
	main.prizes.add("beurt")
	main.prizes.save()
	main.hud.menu_open(true)
	var rows := range(best.size()).map(func(i): return "%d.  %s   %s" % [i + 1, name_(best[i]), _show(best[i])])
	if parts.size() > 1:
		# The same result, the same points.
		for i in who.size(): sum[i] += had.filter(func(q): return q <= had[i]).size()
		var all := total()
		if at + 1 < parts.size():
			rows = range(all.size()).map(func(i): return "%s   %s   samen %d" % [name_(all[i]), _show(all[i]), sum[all[i]]])
			main.hud.menus.result({"title": "%s: %s" % [PARTS[parts[at]][0], "gelijk!" if had[best[0]] == had[best[1]] else name_(best[0]) + " wint"], "rows": rows, "buttons": [["Verder: " + PARTS[parts[at + 1]][0].to_lower(), true, _on], ["Stoppen", false, main._main_menu]]})
			return
		rows = range(all.size()).map(func(i): return "%d.  %s   %d punten" % [i + 1, name_(all[i]), sum[all[i]]])
		_end(all, sum[all[0]] == sum[all[1]], rows)
		return
	_end(best, had[best[0]] == had[best[1]], rows)


func _on() -> void:
	at += 1
	_next_part()


func _end(best: Array, draw: bool, rows: Array) -> void:
	rows.append(LAST[randi() % LAST.size()] % name_(best[-1]))
	if parts.size() > 1: main.prizes.add("driekamp")
	if parts.size() == SEVEN.size(): main.prizes.add("zeskamp")
	main.prizes.save()
	main.hud.menus.result({"title": "Gelijkspel!" if draw else "%s wint!" % name_(best[0]), "rows": rows, "buttons": [["Revanche", true, _round], ["Klaar", false, main._main_menu]]})
