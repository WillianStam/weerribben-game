extends RefCounted
## Goals for a run behind the boat: twelve for the lake and nine for each village, three open at a time. What you did stays done.

const Book = preload("res://scripts/boek.gd")
## what counts, how many, the words. "run": everything in one run. The order is from easy to hard.
const GOALS := {
	"belt": [
		["perfect", 3, "Zet 3 keer perfect af"],
		["truc", 4, "Doe 4 trucs in één ritje"],
		["punten", 10000, "Haal 10.000 punten"],
		["soort", 4, "Doe 4 verschillende trucs"],
		["heel", 45, "Blijf 45 seconden overeind"],
		["slalom", 1, "Vaar een rij boeien schoon"],
		["dubbel", 1, "Doe 2 trucs in één sprong"],
		["combo", 10, "Maak een combo van 10"],
		["punten", 50000, "Haal 50.000 punten"],
		["golf", 2, "Pak 2 dubbele golven in één ritje"],
		["slide", 1, "Glij over de pijp of de regenboog"],
		["boven", 2, "Doe 2 trucs bovenop een glijbaan"]],
	"kalenberg": [
		["gras", 25, "Glij 25 meter door een tuin"],
		["laundry", 1, "Neem de was mee"],
		["slide", 1, "Glij over een steiger of bootje"],
		["trampoline", 1, "Spring op een trampoline"],
		["punten", 10000, "Haal 10.000 punten"],
		["tuin", 4, "Raak 4 dingen in de tuinen"],
		["slide", 4, "Glij over 4 steigers of bootjes"],
		["heel", 60, "Blijf een minuut overeind"],
		["punten", 40000, "Haal 40.000 punten"]],
	"giethoorn": [
		["laundry", 1, "Haal de was van de lijn"],
		["gras", 30, "Glij 30 meter over het gras"],
		["punten", 15000, "Haal 15.000 punten"],
		["brug", 1, "Spring over een brug"],
		["terrace", 2, "Verstoor 2 terrasjes"],
		["soort", 5, "Doe 5 verschillende trucs"],
		["heel", 60, "Blijf een minuut overeind"],
		["brug", 3, "Spring over 3 bruggen in één ritje"],
		["punten", 60000, "Haal 60.000 punten"]]}
signal done(text: String, all: bool)
signal went(row: int)

var on := false
var place := "belt"
var _now := {}         # what counts -> how far in this run
var _sorts := {}
var _whole := 0.0
var _jump := 0         # tricks since the last landing
var got: Array = []    # words of what was reached in this run


static func kept(where: String) -> Array: return Book.open().get_value("doelen", where, [])
## What to go for now, as a line for the page before the start.
static func next(where: String) -> String:
	var had := kept(where)
	for i in GOALS[where].size():
		if not i in had: return "\nVolgend doel: %s." % GOALS[where][i][2].to_lower()
	return ""


static func count(where: String) -> int: return kept(where).size()
static func many(where: String) -> int: return GOALS[where].size()


func begin(where: String) -> void:
	on = GOALS.has(where)
	place = where
	_now = {}
	_sorts = {}
	_whole = 0.0
	_jump = 0
	got = []
	if on: _these = range(GOALS[place].size()).filter(func(i): return not i in kept(place)).slice(0, 3)


func stop() -> void: on = false


## The three of this run, as far as they are still open. New ones only come with the next run.
var _these: Array = []
func open() -> Array:
	var had := kept(place)
	return _these.filter(func(i): return not i in had)


## For the list on the screen: [words, how far, how many].
func rows() -> Array:
	return open().map(func(i):
		var g: Array = GOALS[place][i]
		return [g[2], mini(int(_now.get(g[0], 0)), g[1]), g[1]])


func add(what: String, n := 1) -> void: _count(what, _now.get(what, 0) + n)
func most(what: String, n: int) -> void: if n > _now.get(what, 0): _count(what, n)


func _count(what: String, n: int) -> void:
	if not on: return
	var old: int = _now.get(what, 0)
	_now[what] = n
	var list := open()
	for row in list.size():
		var g: Array = GOALS[place][list[row]]
		if g[0] != what: continue
		if n >= g[1]:
			var had := kept(place).duplicate()
			had.append(list[row])
			Book.open().set_value("doelen", place, had)
			Book.keep()
			got.append(g[2])
			done.emit(g[2], had.size() == GOALS[place].size())
			return
		# Seconds and points go too fast to show every one of them.
		if n != old and not what in ["punten", "heel", "gras"]: went.emit(row)


func note(kind: String, trick: bool) -> void:
	if not on: return
	if kind == "Perfecte afzet": add("perfect")
	elif kind.begins_with("Door de tuin,"): most("gras", kind.to_int())
	elif kind.begins_with("Glijden"): add("slide")
	elif kind.ends_with(" erbovenop"): add("boven")
	elif kind == "Over de brug": add("brug")
	elif kind == "Slalom!": add("slalom")
	elif kind == "Dubbele golf!": add("golf")
	elif trick and not ": " in kind:
		add("truc")
		_sorts[kind] = true
		most("soort", _sorts.size())
		_jump += 1
		if _jump >= 2: most("dubbel", 1)


func hit(kind: String) -> void:
	add(kind)
	add("tuin")


func fell() -> void:
	_whole = 0.0
	_jump = 0


func step(dt: float, airborne: bool, points: int, combo: int) -> void:
	if not on: return
	_whole += dt
	if not airborne: _jump = 0
	if int(_whole) > _now.get("heel", 0): _count("heel", int(_whole))
	if points > _now.get("punten", 0): _count("punten", points)
	if combo > _now.get("combo", 0): _count("combo", combo)
