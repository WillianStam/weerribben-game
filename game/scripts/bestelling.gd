extends Node
## An errand for the raft. When you get up from the sofa somebody is hungry: fetch it at the chip shop out on the lake and
## bring it back before it is cold.

const Snack = preload("res://scripts/snack.gd")
## What they ask for, who asks, how it sounds on the way and what they say when it is there: warm, cold.
const LIST := [
	["Patat", "sproet", "\"Haal jij patat? Ik betaal. Morgen.\"", "\"Hij dampt nog! Je bent aangenomen.\"", "\"Koud. Maar het is patat, dus het is goed.\""],
	["Kroketten", "lange", "\"Haal jij kroketten? Vier. En voor jullie ook wat.\"", "\"Heet! Heet! Heet! Lekker.\"", "\"Een koude kroket is ook een kroket.\""],
	["Kibbeling", "krullie", "\"Neem jij kibbeling mee? Met extra van dat witte.\"", "\"Knapperig. Hoe doe je dat over water?\"", "\"Hij is weer half vis geworden.\""],
	["IJsjes", "sproet", "\"Haal jij ijsjes? En vaar door, want ze lopen weg.\"", "\"Nog helemaal vierkant!\"", "\"Dit is limonade met een stokje.\""],
]
const WARM := 70.0
const NEAR := 13.0

var main: Node
## "" nothing, "vraag" about to ask, "haal" on the way there, "breng" on the way back.
var state := ""
var what := 0
## Seconds it stays warm.
var warm := 0.0
var _wait := 0.0
var _up := 0


func setup(new_main: Node) -> void:
	main = new_main
	main.life.snack.served.connect(func(): if state == "haal": _got())


func reset() -> void:
	if state == "": return
	state = ""
	main.course.stop()


## You got up from the sofa: the first time somebody always wants something, after that every other time.
func ask() -> void:
	if state != "" or not main.vlot.home() or not main.vlot.shown.has("bank"): return
	_up += 1
	if _up % 2 == 0: return
	what = (what + 1) % LIST.size() if _up > 1 else randi() % LIST.size()
	state = "vraag"
	_wait = 2.6


func step(dt: float) -> void:
	if state == "": return
	if state == "vraag":
		_wait -= dt
		if _wait > 0.0: return
		state = "haal"
		main.course.begin(Snack.at)
		main.hud.say("%s!" % LIST[what][0], LIST[what][2])
		main.sound.one("plop", 1.1, 0.6)
		return
	if state == "breng": warm = maxf(0.0, warm - dt)
	var riding: bool = main.life.guests.state in ["in", "on"]
	var to: Vector2 = Snack.at if state == "haal" else _home()
	if not riding and not main.course.on and main.boat.pos.distance_to(to) > 40.0: main.course.begin(to)
	if state == "breng" and main.boat.pos.distance_to(main.vlot.MID) < NEAR: _there()


func _home() -> Vector2: return main.vlot.MID + main.vlot.MOOR


func _got() -> void:
	state = "breng"
	warm = WARM
	main.course.begin(_home())


## What the shop throws into your boat.
func bag() -> String: return LIST[what][0] if state == "haal" else "Bitterballen"


func _there() -> void:
	state = ""
	main.course.stop()
	var hot := warm > 0.0
	main.prizes.add("bestel")
	main._on_event("%s bezorgd" % LIST[what][0], 400 + (int(warm) * 10 if hot else 0))
	main.hud.say("%s!" % LIST[what][0], LIST[what][3] if hot else LIST[what][4])
	main.vlot._glad = 4.0
	main.sound.one("bank", 1.0, 0.8)


## The line at the top of the screen.
func line() -> String:
	match state:
		"haal": return "%s halen voor het vlot" % LIST[what][0]
		"breng":
			var cold := what == 3
			if warm <= 0.0: return "%s: %s" % [LIST[what][0], "gesmolten" if cold else "koud"]
			return ("Naar het vlot! Over %d s smelt het" if cold else "Naar het vlot! Nog %d s warm") % ceili(warm)
	return ""
