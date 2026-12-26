extends Node
## A race course of your own. You sail it first: from a tap on "Start hier" to a tap on "Finish hier", and that is also the first
## time to beat. What is kept is a point every twelve metres; the way, the gates and the arrows come out of that, so it all
## fits in a link and lies the same on the phone of a friend.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Book = preload("res://scripts/boek.gd")
const Ghost = preload("res://scripts/ghost.gd")
const FINE := 0.3          # what the link can tell apart, in metres
const APART := 12.0        # metres between two points
const RUNUP := 3           # points before the start
const LEG := 120.0         # metres between two gates, about
const STEP := 4.0
const LEAST := 240.0
const MOST := 2400.0
const SLOWEST := 400.0     # seconds
const KEEP := 4            # courses

var main: Node
var on := false
var time := 0.0
var far := 0.0
## Past the start.
var running := false
var _pts := PackedVector2Array()
var _box: Control
var _tap: Button
var _line: Label


func setup(new_main: Node) -> void:
	main = new_main
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.play_ui.add_child(_box)
	_tap = Look.button("Start hier", Look.ORANGE, 30, _tapped)
	_box.add_child(_tap)
	_line = Look.label("", 26)
	_line.add_theme_constant_override("outline_size", 10)
	_line.add_theme_color_override("font_outline_color", Color(Look.INK, 0.8))
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_line)


## What the page and the race need to know. pts: a point every twelve metres, the fourth one is the start.
static func card(place: String, pts: PackedVector2Array) -> Dictionary:
	if pts.size() < RUNUP + 2: return {"name": "Eigen baan", "place": place, "from": 0, "to": 0, "say": "Nog geen baan. Vaar hem zelf voor: jouw rit is meteen de tijd om te verslaan. Daarna kun je hem naar een vriend sturen."}
	var way := _way(pts)
	var long := (way.size() - 4 - _start(way, pts)) * STEP
	return {"name": "Eigen baan", "place": place, "from": 0, "to": maxi(2, roundi(long / LEG)), "far": long, "pts": pts, "say": "%d meter door %s, door jezelf uitgezet." % [int(long / 10.0) * 10, Map.PLACES[place].name]}


static func mine() -> Dictionary:
	var cfg := Book.open()
	var where: String = cfg.get_value("baan", "place", "belt")
	var out := card(where if Map.PLACES.has(where) else "belt", cfg.get_value("baan", "pts", PackedVector2Array()))
	out.id = cfg.get_value("baan", "id", "")
	return out


## All that you have laid, oldest first: {place, pts, id}. The id is in the name of its records.
static func all() -> Array:
	var cfg := Book.open()
	var list: Array = cfg.get_value("baan", "lijst", [])
	var now: PackedVector2Array = cfg.get_value("baan", "pts", PackedVector2Array())
	if list.is_empty() and not now.is_empty(): return [{"place": cfg.get_value("baan", "place", "belt"), "pts": now, "id": cfg.get_value("baan", "id", "")}]
	return list


## The one to race from now on.
static func pick(id: String) -> void:
	var cfg := Book.open()
	for c in all():
		if c.id != id: continue
		for k in c: cfg.set_value("baan", k, c[k])
	Book.keep()


## One more. Gives back what has to go to make room for it.
static func keep(new_card: Dictionary) -> Array:
	var cfg := Book.open()
	var list := all().duplicate()
	var id := str(int(Time.get_unix_time_from_system()))
	while list.any(func(c): return c.id == id): id += "a"
	list.append({"place": new_card.place, "pts": new_card.pts, "id": id})
	var gone := []
	while list.size() > KEEP: gone.append(list.pop_front())
	cfg.set_value("baan", "lijst", list)
	pick(id)
	new_card.id = id
	return gone


## Points four metres apart, flowing through the kept ones, and three more past the finish.
static func _way(pts: PackedVector2Array) -> PackedVector2Array:
	var n := pts.size()
	var out := PackedVector2Array([pts[0]])
	var was := pts[0]
	var left := STEP
	for i in n - 1:
		for k in range(1, 13):
			var p := pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, n - 1)], k / 12.0)
			var d := was.distance_to(p)
			while d >= left:
				was = was.move_toward(p, left)
				d -= left
				left = STEP
				out.append(was)
			left -= d
			was = p
	var on_ := (out[-1] - out[-2]).normalized() * STEP
	for k in 3: out.append(out[-1] + on_)
	return out


static func _start(way: PackedVector2Array, pts: PackedVector2Array) -> int:
	var best := 2
	for i in range(2, mini(way.size(), 24)):
		if way[i].distance_squared_to(pts[RUNUP]) < way[best].distance_squared_to(pts[RUNUP]): best = i
	return best


## On the map that is loaded.
static func lay(card_: Dictionary) -> void:
	if not card_.has("pts"): return
	var way := _way(card_.pts)
	var from := _start(way, card_.pts)
	var last := way.size() - 4
	Map.way = way
	Map.course = []
	for k in card_.to + 1:
		var i := from + roundi(float(k) * (last - from) / card_.to)
		Map.course.append({"p": way[i], "d": (way[i + 2] - way[i - 2]).normalized(), "half": clampf(-Map.water_distance(way[i]) - 0.6, 2.6, 6.0), "i": i})


## From somebody else: does it lie in the water here?
static func wet(pts: PackedVector2Array) -> bool:
	var dry := 0
	for p in pts:
		if not Rect2(Map.origin, Map.size).grow(-20.0).has_point(p): return false
		if Map.water_distance(p) > 1.0: dry += 1
	return dry <= pts.size() / 8


static func exact(p: Vector2) -> Vector2: return (p / FINE).round() * FINE


# --- Laying it out ------------------------------------------------------------

func begin() -> void:
	on = true
	running = false
	time = 0.0
	far = 0.0
	_pts = PackedVector2Array([main.boat.pos])
	_box.visible = true
	main.life._calm = 9999.0
	main.hud.chores.hide_now()
	main.hud.praise.praise("Zet je baan uit", "Vaar naar een mooie plek en tik op Start hier", Look.ORANGE, 24)


func stop() -> void:
	if not on: return
	on = false
	_box.visible = false
	main.life._calm = 0.0


func _tapped() -> void:
	if not on: return
	if running:
		if far >= LEAST: _done()
		return
	if _pts.size() < RUNUP + 1: return
	running = true
	time = 0.0
	far = 0.0
	# Three points to come up to speed, and then the line.
	if _pts[-1].distance_to(main.boat.pos) < APART * 0.55: _pts.remove_at(_pts.size() - 1)
	_pts = _pts.slice(-RUNUP)
	_pts.append(main.boat.pos)
	main.ghost.begin()
	main.ghost.record(0.0, main.boat)
	main.sound.one("beep", 1.5)
	main.hud.say("Start!", "Vaar zoals je de baan wilt hebben")


func step(dt: float) -> void:
	if not on: return
	var p: Vector2 = main.boat.pos
	if p.distance_to(_pts[-1]) >= APART:
		if running: far += p.distance_to(_pts[-1])
		_pts.append(p)
		if not running and _pts.size() > 8: _pts = _pts.slice(-8)
	if running:
		time += dt
		main.ghost.record(time, main.boat)
		if far >= MOST or time >= SLOWEST: _done()


func update() -> void:
	if not on: return
	var view: Vector2 = main.hud.play_ui.size
	var edge: Vector2 = main.hud.menus.edge
	_tap.size = Vector2(236, 78)
	_tap.position = Vector2(view.x - 236.0 - maxf(edge.x, 24.0), 300.0 if main.hud.tall else 178.0)
	_line.size = Vector2(236, 30)
	_line.position = _tap.position + Vector2(0, 82)
	var ready_ := _pts.size() > RUNUP if not running else far >= LEAST
	_tap.disabled = not ready_
	_tap.modulate.a = 1.0 if ready_ else 0.5
	_tap.text = "Finish hier" if running else "Start hier"
	_line.text = "%d m   %s" % [int(far / 10.0) * 10, main.Hud.clock(time)] if running else "Kies je plek" if ready_ else "Eerst een stukje varen"


func _done() -> void:
	if _pts[-1].distance_to(main.boat.pos) > 3.0: _pts.append(main.boat.pos)
	var kept := PackedVector2Array()
	for p in _pts: kept.append(exact(p))
	stop()
	main.laid(card(Map.place, kept), time)
