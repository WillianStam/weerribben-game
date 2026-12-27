extends Node3D
## A race against your four friends, on any course: they stand at the start with you, shout when they pass, and get a little
## faster every time you win there. Your time counts as a time trial like always.

const Map = preload("res://scripts/map.gd")
const Rival = preload("res://scripts/rival.gd")
const World = preload("res://scripts/world.gd")
const Boat = preload("res://scripts/boat.gd")
const Book = preload("res://scripts/boek.gd")
## Who, in which boat, how fast next to the top speed of yours, and what they say when they pass, are passed, win and lose.
const CREW := [
	{"id": "sproet", "name": "Sproet", "boat": "boat", "pace": 0.93, "over": "Dag! Ik zwaai wel!", "under": "Hé! Dat was mijn bocht!", "first": "\"Eerst! Ik trakteer. Nee, jij.\"", "last": "\"Mijn motor had geen zin.\""},
	{"id": "lange", "name": "Lange", "boat": "fluister", "pace": 0.89, "over": "Sorry! Mag ik er even langs?", "under": "Ga maar, hoor!", "first": "\"Heb ik gewonnen? Mocht dat?\"", "last": "\"Ik heb wel een ijsvogel gezien.\""},
	{"id": "krullie", "name": "Krullie", "boat": "console", "pace": 0.86, "over": "Aan de kant!", "under": "Ik krijg je nog!", "first": "\"Zo doe je dat. Nog een keer?\"", "last": "\"Dit was de opwarmronde.\""},
	{"id": "slof", "name": "Slof", "boat": "punter", "pace": 0.80, "over": "Is dit de goede kant op?", "under": "Waren we al begonnen?", "first": "\"Ik zocht eigenlijk de wc.\"", "last": "\"Was het een wedstrijd?\""},
]
const SIDES := [1.6, -1.6, 2.4, -2.4]
const GRID := [26.0, 19.0, 12.0, 5.0]       # metres in front of you at the start
const FASTER := 0.015        # for every time you won here
const MOST := 4

var main: Node
## Whether the next race is one of these. It stays while the game loads another village.
static var wanted := false
var on := false
var rivals: Array = []
var place := 5
## Every four metres: from where you lie to well past the finish.
var path := PackedVector2Array()
var _i := 0
var _start := 8              # where in it the race begins and ends
var _end := 100
var _quiet := 0.0
var _done: Array = []        # who came in, in that order
var _in := false             # you too: the rest sails on behind the card


func setup(new_main: Node) -> void:
	main = new_main


static func cups() -> Dictionary: return Book.open().get_value("race", "bekers", {})


func stop() -> void:
	on = false
	for r in rivals: r.queue_free()
	rivals.clear()
	_done.clear()
	_in = false


## The course has been set and you lie before the start.
func begin() -> void:
	stop()
	on = true
	place = 5
	_i = 0
	_quiet = 3.0
	_lay()
	var type: Dictionary = Boat.TYPES[main.kind]
	# In a cup they remember who won the last one.
	var won: int = mini(int(Book.open().get_value("race", "cupwinst", 0) if main.cup.on else cups().get(main.track, 0)), MOST)
	for k in CREW.size():
		var c: Dictionary = CREW[k]
		var r := Rival.new()
		add_child(r)
		var look: Array = main.scene.CAST[c.id]
		r.build(c.boat, look[1], look[2])
		r._wake.material_override = main.world._shader(World.WAKE)
		r.name_ = c.name
		r.set_out(path, (type.cruise + type.flow) * (c.pace + FASTER * won), SIDES[k])
		# No playing about: whoever is fast is in front, but nobody sails out of sight.
		r._hard = 1.0
		r._pull = 0.08
		r.even = true
		r.at = GRID[k]
		r.goal = _end * 4.0
		r.offset = SIDES[k]
		r._place(0.0)
		r.passed_line.connect(func():
			if r.name_ not in _done: _done.append(r.name_)
			r.busy = true)
		rivals.append(r)


func _lay() -> void:
	path = PackedVector2Array()
	var marks := Map.marks()
	var t: Dictionary = main.TRACKS[main.track]
	if not Map.course.is_empty():
		path = Map.way
		_start = marks[t.from].i
		_end = marks[t.to].i
		return
	var n := Map.route.size()
	var from: int = marks[t.from % marks.size()].i
	var far := posmod(marks[t.to % marks.size()].i - from, n)
	if far == 0: far = n
	_start = 8
	_end = 8 + far
	for k in _end + 24: path.append(Map.route[posmod(from - 8 + k, n)])


## How far you are along it, in metres.
func mine() -> float:
	var me: Vector2 = main.boat.pos
	for wide in [14, 90]:
		var best := INF
		var at := _i
		for k in range(maxi(_i - 4 if wide == 14 else _i - wide, 0), mini(_i + wide, path.size() - 1)):
			var d := me.distance_squared_to(path[k])
			if d < best:
				best = d
				at = k
		_i = at
		if best < 900.0: break
	var way := (path[_i + 1] - path[_i]).normalized()
	return _i * 4.0 + clampf((me - path[_i]).dot(way), -2.0, 4.0)


func step(dt: float) -> void:
	if not on or not main.started or main.countdown > 0.0: return
	var m := mine()
	_quiet -= dt
	var was := place
	place = 1
	for k in rivals.size():
		var r = rivals[k]
		if r.at < path.size() * 4.0 - 16.0: r.race(dt, m)
		_shy(r, dt)
		var ahead: bool = r.at > m
		if ahead: place += 1
		if ahead != r.get_meta("ahead", true):
			r.set_meta("ahead", ahead)
			if _quiet <= 0.0:
				_quiet = 2.6
				main.life.shout.call_out(CREW[k].over if ahead else CREW[k].under, r.body.position + Vector3(0, 2.0, 0))
	if place != was and main.race_time > 2.0: main.hud.say("Je ligt eerste!" if place == 1 else "Plek %d van 5" % place)


## They do not sail through you: whoever comes alongside moves over.
func _shy(r, dt: float) -> void:
	var to: Vector2 = main.boat.pos - r.pos
	if to.length_squared() > 36.0 or main.boat.airborne: return
	var side := Vector2(cos(r.yaw), -sin(r.yaw))
	var off := to.dot(side)
	if absf(off) > 2.6: return
	r.offset = clampf(r.offset - (signf(off) if absf(off) > 0.05 else 1.0) * 3.5 * dt, -4.0, 4.0) if not r.path.is_empty() else r.offset


## You are over the line: [place, who won, what somebody says about it].
func over() -> Array:
	var first := _done.size() + 1
	_in = true
	if first == 1:
		var all := cups()
		all[main.track] = int(all.get(main.track, 0)) + 1
		Book.open().set_value("race", "bekers", all)
		Book.keep()
		main.prizes.most("bekers", all.size())
	var who: String = _done[0] if first > 1 else CREW[randi() % 4].name
	var c: Dictionary = CREW[CREW.find_custom(func(q): return q.name == who)]
	return [first, who, "%s: %s" % [who, c.first if first > 1 else c.last]]


## Everybody in the order in which they come in; you are "jij". Whoever is still out there comes in as they lie now.
func order() -> Array:
	var out := _done.duplicate()
	out.append("jij")
	var rest := rivals.filter(func(r): return r.name_ not in _done)
	rest.sort_custom(func(a, b): return a.at > b.at)
	return out + rest.map(func(r): return r.name_)


func update(dt: float, t: float, me: Vector3) -> void:
	for r in rivals:
		if _in and r.at < path.size() * 4.0 - 16.0: r.race(dt, r.at)
		r.update(dt, t, me, 220.0)


func dots() -> Array:
	return rivals.map(func(r): return [r.pos, Color(1.0, 0.45, 0.75), 5.5]) if on else []
