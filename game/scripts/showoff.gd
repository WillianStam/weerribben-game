extends RefCounted
## Your own figure shows every trick: one turn, two, three and the combos, and the basics besides. It uses the same rules
## as the real thing (stunt.gd), only the points do not count. Behind the page "trucs" of the menu.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const Stunt = preload("res://scripts/stunt.gd")

signal left_water
signal back_on_water

const WAYS := ["left", "right", "up", "down", "up_left", "up_right", "down_left", "down_right"]
const KINDS := [["1", "Trucs"], ["2", "Dubbel"], ["3", "Driedubbel"], ["combo", "Combo's"], ["water", "Op het water"], ["dorp", "In het dorp"], ["basis", "Basis"]]
const PAIRS := [["left", "up"], ["right", "down"], ["up", "down"], ["up_left", "up_right"], ["down", "up_left"], ["up_right", "left"], ["down_left", "right"], ["down_right", "up"]]
const BASICS := {
	"boat": [["Springen", "Beide duimen tegelijk", "tap"], ["Driften", "Duim onderin en vasthouden", "hold"], ["Strak landen", "Klaar vlak voor het water: bonus", "tidy"]],
	"board": [["Springen", "Beide duimen, boven op de golf", "tap"], ["Snijden", "Duim onderin en vasthouden", "hold"], ["Strak landen", "Klaar vlak voor het water: bonus", "tidy"]],
}
## Only behind the boat: what the villages are good for. [name, how, points, prop, how long]
const YARD := [["Trampoline", "Vaar eroverheen, hij gooit je omhoog", 200, "trampoline", 1.75], ["Glijden", "Spring op een steiger of een bootje", 300, "steiger", 1.25], ["Over de brug", "Hoog genoeg, dan ga je eroverheen", 400, "brug", 1.45]]
const World = preload("res://scripts/world.gd")
const DECK := 0.75
const G := 14.0
const REST := 1.0

var on := false
var what := "boat"      # or one of the planks
var kind := "1"
var pick := 0
## Goes on to the next by itself, until you choose one.
var all := true
## Seconds into this turn: below zero is the run-up.
var t := 0.0
var _long := 0.0
var _swipes: Array = []
var _done := 0
var _at := 0.0
var _rounds := 0
## Where the props go, and the ones the world has made already.
var room: Node3D
var yard := {}
var _props := {}


func start(which: String) -> void:
	on = true
	what = which
	kind = "1"
	pick = 0
	all = true
	_again()


## A boat has nothing to do flat on the water but sail.
func kinds() -> Array: return KINDS.filter(func(k): return not k[0] in ["water", "dorp"] or what != "boat")


func book() -> Dictionary: return Boat.TRICKS if what == "boat" else Rider.BOARDS[what].tricks


func _flat() -> Dictionary: return Rider.flat(Rider.BOARDS[what])


## Everything on the page: [name, second line, points, ways].
func list() -> Array:
	var b := book()
	if kind == "basis": return BASICS["boat" if what == "boat" else "board"].map(func(q): return [q[0], q[1], 0, []])
	if kind == "dorp": return YARD.map(func(q): return [q[0], "", q[2], []])
	if kind == "water": return Rider.SKIMS.keys().map(func(w): return [_flat()[w][0], "", _flat()[w][1], [w]])
	if kind == "combo":
		return PAIRS.map(func(p):
			var sum: int = b[p[0]][2] + b[p[1]][2]
			return [b[p[0]][0], "+ " + str(b[p[1]][0]).to_lower(), sum + int(sum * 0.5 / 10.0) * 10, p])
	var n := int(kind)
	return WAYS.map(func(w): return [b[w][0], "", int(b[w][2] * Stunt.WORTH[n] / 10.0) * 10, [w]])


func choose(i: int) -> void:
	pick = i
	all = false
	_again()


func turn_to(new_kind: String) -> void:
	kind = new_kind
	pick = 0
	_again()


func with(new_what: String) -> void:
	what = new_what
	if what == "boat" and kind in ["water", "dorp"]: kind = "1"
	pick = mini(pick, list().size() - 1)
	_again()


## The name as the game calls it out.
func title() -> String:
	var q: Array = list()[pick]
	if kind == "combo": return "%s %s" % [q[0], q[1]]
	if kind in ["2", "3"]: return Stunt.TIMES[int(kind)] + str(q[0]).to_lower()
	return q[0]


func points() -> int: return list()[pick][2]


## What the thumb does now: [sort, way, how far along 0 to 1], or empty.
func hand() -> Array:
	if kind == "basis":
		var sort: String = BASICS["boat" if what == "boat" else "board"][pick][2]
		if sort == "hold": return ["hold", "", clampf(t / 0.3, 0.0, 1.0)] if t > 0.0 and t < 2.2 else []
	if kind == "dorp" and pick == 0 and t < 0.12: return []
	if kind != "water" and t > -0.35 and t < 0.10: return ["tap", "", (t + 0.35) / 0.45]
	for s in _swipes:
		if t > s[0] - 0.05 and t < s[0] + 0.32: return ["swipe", s[1], clampf((t - s[0] + 0.05) / 0.25, 0.0, 1.0)]
	return []


func words() -> String:
	if kind == "basis": return list()[pick][1]
	if kind == "dorp": return YARD[pick][1]
	if kind == "water": return "Veeg op het water: zo blijft je combo lopen"
	if kind == "combo": return "Veeg, en nog in de lucht een andere kant op"
	return ["", "Een keer vegen", "Twee keer dezelfde kant op", "Drie keer dezelfde kant op"][int(kind)]


func _again() -> void:
	t = -0.9 if kind != "dorp" else -1.7
	_rounds = 0
	_plan()


func _plan() -> void:
	_done = 0
	_swipes = []
	var b := book()
	var one: float = Boat.TRICK_TIME if what == "boat" else Rider.BOARDS[what].time
	if kind == "basis":
		var sort: String = BASICS["boat" if what == "boat" else "board"][pick][2]
		if sort == "tidy": _swipes = [[0.12, "up"]]
		_long = 2.4 if sort == "hold" else 0.9 if sort == "tap" else 0.12 + one * b.up[3] + 0.12
		return
	if kind == "dorp":
		_long = YARD[pick][4]
		if YARD[pick][3] != "steiger": _swipes = [[0.22, "up" if pick == 0 else "left"]]
		return
	var ways: Array = list()[pick][3]
	var need := 0.12
	if kind == "water":
		_swipes = [[0.12, ways[0]]]
		_long = _flat()[ways[0]][2] + 0.3
		return
	if kind == "combo":
		_swipes = [[0.12, ways[0]], [0.12 + one * 0.55, ways[1]]]
		need += one * (b[ways[0]][3] + b[ways[1]][3])
	else:
		for i in int(kind): _swipes.append([0.12 + 0.26 * i, ways[0]])
		need += one * b[ways[0]][3] * (1.0 + Stunt.NEXT_TURN * (int(kind) - 1))
	# The highest jump is not endless: a triple goes a little quicker, just as when you sail yourself.
	_long = clampf(maxf(need * 0.79, minf(need, 1.70)) + 0.15, 0.9, 2.2)


## Moves the boat (or the plank) along, instead of its own step.
func step(dt: float, boat) -> void:
	dt = minf(dt, 0.05)
	boat.set_block_signals(true)
	var was := t
	t += dt
	_go_on(dt, boat)
	var holds: bool = kind == "basis" and BASICS["boat" if what == "boat" else "board"][pick][2] == "hold"
	boat.steer = 0.0
	var bend := 0.0
	if holds:
		bend = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(1.8, 2.3, t))
		boat.steer = bend
	if what == "boat":
		boat.slip = 0.75 * bend
		boat.yaw = boat.vel_yaw - 0.62 * bend
	else:
		boat.edge = bend
		boat.angle = -0.42 * bend
		boat.pos = boat.tow_pos - Boat.dir(boat.tow_yaw + boat.angle) * Rider.ROPE
		boat.yaw = boat.vel_yaw - 0.45 * bend
	if kind == "water" and was <= 0.12 and t > 0.12:
		boat._since_ground = 0.0
		boat.do_trick(_swipes[0][1])
	if what != "boat": boat._skim(dt)
	var glide: bool = kind == "dorp" and YARD[pick][3] == "steiger"
	_set_out(boat)
	if glide and not boat.airborne:
		var lies := t > 0.0 and t < _long
		boat.y = DECK + 0.04 if lies else DECK * sin(clampf((t + 0.32) / 0.32, 0.0, 1.0) * PI * 0.5) if t <= 0.0 else DECK * (1.0 - pow(minf((t - _long) / 0.28, 1.0), 2.0))
		if was <= -0.32 and t > -0.32: left_water.emit()
	if not holds and not glide and kind != "water" and was <= _off() and t > _off():
		boat.no_tricks()
		boat._last.clear()
		boat.airborne = true
		boat.launched = true
		boat.y = 0.02
		boat.vy = G * _long * 0.5
		boat.set_block_signals(false)
		left_water.emit()
		boat.set_block_signals(true)
	if boat.airborne:
		boat.vy -= G * dt
		boat.y += boat.vy * dt
		while _done < _swipes.size() and t >= _swipes[_done][0]:
			boat.do_trick(_swipes[_done][1])
			_done += 1
		boat._turn_on(dt)
		if boat.y <= 0.0 and boat.vy < 0.0:
			boat.y = 0.0
			boat._touch_down(0.0)
			boat.no_tricks()
			boat.verdict = ""
			boat.airborne = false
			boat.launched = false
			back_on_water.emit()
	elif not glide or t < -0.32 or t > _long + 0.28: boat.y = Map.wave(boat.pos, boat.time) * 0.6
	boat.set_block_signals(false)
	if t > _long + REST and not boat.airborne:
		t = -0.45
		_rounds += 1
		if all:
			pick += 1
			if pick >= list().size():
				pick = 0
				var names := kinds().map(func(k): return k[0])
				kind = names[(names.find(kind) + 1) % names.size()]
		if kind == "dorp": t = -1.7
		_plan()


## You jump well before the bridge, but only on the trampoline itself.
func _off() -> float: return -0.62 if kind == "dorp" and pick == 2 else 0.0


## The jetty, the bridge or the trampoline, straight ahead of you.
func _set_out(boat) -> void:
	var need: String = YARD[pick][3] if kind == "dorp" and on else ""
	for k in _props: _props[k].visible = k == need
	if need == "" or not room: return
	if not _props.has(need):
		_props[need] = _build(need)
		room.add_child(_props[need])
	var n: Node3D = _props[need]
	if t < -0.4:
		var way := Boat.dir(boat.tow_yaw)
		var p: Vector2 = boat.tow_pos - way * Rider.ROPE + way * 11.0 * -t
		n.position = Vector3(p.x, -0.32 if need == "trampoline" else 0.0, p.y)
		n.rotation.y = boat.tow_yaw
		n.scale = Vector3.ONE * smoothstep(-1.7, -1.35, t) + Vector3.ONE * 0.01


func clear() -> void:
	on = false
	for k in _props: _props[k].queue_free()
	_props.clear()


func _build(need: String) -> Node3D:
	var n := Node3D.new()
	if need == "trampoline":
		var m := MeshInstance3D.new()
		m.mesh = yard.get("trampoline")
		m.material_override = yard.get("paint")
		n.add_child(m)
		return n
	var wood := World.material(Color(0.46, 0.33, 0.22))
	var pale := World.material(Color(0.62, 0.50, 0.36))
	if need == "steiger":
		var long := 11.0 * float(YARD[1][4])
		for i in 24: World.add(n, World.box(1.7, 0.07, long / 24.0 - 0.05), pale, Vector3(0, DECK - 0.04, -(i + 0.5) * long / 24.0))
		for i in 5:
			for s: float in [-0.8, 0.8]: World.add(n, World.cyl(0.09, 1.9), wood, Vector3(s, 0.0, -0.2 - i * (long - 0.4) / 4.0))
		return n
	for s: float in [-0.75, 0.75]:
		World.add(n, World.box(11.0, 0.22, 0.14), wood, Vector3(0, 1.45, s))
		World.add(n, World.box(11.0, 0.07, 0.07), pale, Vector3(0, 2.25, s))
		for i in 7: World.add(n, World.box(0.07, 0.8, 0.07), pale, Vector3(-5.1 + i * 1.7, 1.9, s))
		for x: float in [-4.6, 4.6]: World.add(n, World.cyl(0.12, 3.0), wood, Vector3(x, 0.4, s))
	World.add(n, World.box(11.0, 0.07, 1.6), pale, Vector3(0, 1.58, 0))
	return n


## Along the round on the lake where the planks are always towed.
func _go_on(dt: float, boat) -> void:
	if what == "boat":
		var n := Map.circuit.size()
		_at = fposmod(_at + 13.0 * dt, n * 4.0)
		var i := int(_at / 4.0) % n
		var a: Vector2 = Map.circuit[i].lerp(Map.circuit[(i + 1) % n], fmod(_at, 4.0) / 4.0)
		var b: Vector2 = Map.circuit[(i + 3) % n].lerp(Map.circuit[(i + 4) % n], fmod(_at, 4.0) / 4.0)
		boat.pos = a
		boat.vel_yaw = lerp_angle(boat.vel_yaw, atan2(a.x - b.x, a.y - b.y), 1.0 - exp(-4.0 * dt)) if boat.speed > 0.0 else atan2(a.x - b.x, a.y - b.y)
		boat.speed = 13.0
		return
	boat.tow_speed = 11.0
	boat.speed = 11.0
	boat._tow(dt)
	boat.tow_yaw = lerp_angle(boat.tow_yaw, boat._path_yaw(), 1.0 - exp(-4.0 * dt))
	boat.vel_yaw = boat.tow_yaw


## From the side and a little ahead, so that you see the whole jump.
func view(cam: Camera3D, boat, tall: bool, dt: float) -> void:
	var here := Vector3(boat.pos.x, boat.y * 0.62 + 0.8, boat.pos.y)
	var high: float = maxf(boat.y, 0.0)
	var far := (7.2 if what == "boat" else 4.6) + 0.7 * high
	if tall: far *= 1.9 if what == "boat" else 1.55
	var a: float = boat.vel_yaw + PI + 0.95 + 0.16 * sin(boat.time * 0.4)
	var way := Vector3(sin(a), 0, cos(a))
	cam.fov = 50.0
	cam.position = here + way * far + Vector3(0, 2.3 if kind == "water" else 0.9, 0)
	cam.position.y = maxf(cam.position.y, 1.2)
	cam.look_at(here)
	cam.h_offset = 0.0 if tall else far * 0.29
	cam.v_offset = -far * 0.20 if tall else 0.0
