extends Node3D
## Spring: six ducklings that lost their mother. Go to them slowly and they swim along in a row behind your boat, as long as
## you do not go faster than they can. Too fast and they stay behind, peeping, until you come back for them.

const Map = preload("res://scripts/map.gd")
const MANY := 6
## Metres a second that a duckling can do when it tries very hard.
const SWIM := 5.4
const NEAR := 10.0
const LOST := 24.0
const FIRST := 14.0
const AGAIN := 55.0

var main: Node
## "" nothing, "roept" they lie there peeping, "volgt" in a row behind you, "wacht" left behind, "thuis" with their mother.
var state := ""
var spot := Vector2.ZERO
var mother := Vector2.ZERO
var wait := FIRST
## In a job of the story: the pointer of the job shows the way, and nothing starts by itself.
var led := false
var _p: Array[Vector2] = []
var _yaw: Array[float] = []
var _trail: Array[Vector2] = []
var _t := 0.0
var _left := 0.0
var _peep := 0.0
var _small: MultiMesh
var _hen: MultiMesh


func setup(new_main: Node) -> void:
	main = new_main
	_small = _bird("chick", MANY)
	_hen = _bird("hen", 1)
	visible = false


func _bird(kind: String, n: int) -> MultiMesh:
	var from: MultiMeshInstance3D = null
	for c in main.life.birds.get_children():
		if c is MultiMeshInstance3D and c.multimesh == main.life.birds._multi[kind]: from = c
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = from.multimesh.mesh
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = from.material_override
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(8000, 40, 8000))
	add_child(node)
	return mm


func _way(to: Vector2) -> void: if not led: main.course.begin(to)


func reset() -> void:
	if state != "" and not led: main.course.stop()
	led = false
	state = ""
	visible = false
	wait = FIRST


func _may() -> bool:
	return led or main.world.now == "lente" and main.game == "vrij" and main.mode == "boat" and not main.day.on and not main.pursuit.on and not main.duty.on and main.order.state == ""


## Water wide enough to turn in, along the way you are going, about so many metres on. Not out on the lake: ducklings keep
## to the banks.
func _place(from: int, far: float) -> int:
	var n := Map.route.size()
	for k in range(0, 60):
		var at := posmod(from + int(far / 4.0) + k, n)
		var deep := Map.water_distance(Map.route[at])
		if deep < -3.4 and deep > -15.0: return at
	return -1


func step(dt: float) -> void:
	if not _may():
		if state != "": reset()
		return
	_t += dt
	if state == "":
		if led: return
		if main.course.on or main.life.guests.state in ["in", "on"]: return
		wait -= dt
		if wait > 0.0: return
		_begin()
		return
	_swim(dt)
	var me: Vector2 = main.boat.pos
	match state:
		"roept", "wacht":
			var far := me.distance_to(_p[0])
			_peep -= dt
			if _peep <= 0.0 and far < 45.0:
				_peep = randf_range(0.5, 1.3)
				main.sound.one("quack", randf_range(2.1, 2.7), 0.30 * (1.0 - far / 50.0))
			if far < NEAR and absf(main.boat.speed) < SWIM + 0.8:
				_join()
			elif far < 6.0 and main.boat.speed > 9.0 and _left <= 0.0:
				_left = 4.0
				main.hud.say("Rustig!", "Van zo'n golf schrikken ze")
			_left -= dt
			if not main.course.on and far > 30.0: _way(_p[0])
		"volgt":
			if _trail[-1].distance_to(me) > 0.5:
				_trail.append(me)
				if _trail.size() > 160: _trail.remove_at(0)
			if me.distance_to(_p[0]) > LOST:
				state = "wacht"
				spot = _p[0]
				_way(spot)
				main.hud.say("Piep! Piep!", "Ze kunnen niet zo hard. Ga ze even halen")
			elif _p[0].distance_to(mother) < 9.0 or me.distance_to(mother) < 6.0: _home()
			elif not main.course.on: _way(mother)
		"thuis":
			_left -= dt
			if _left <= 0.0:
				state = ""
				visible = false
				wait = AGAIN


func _begin() -> void:
	var a := _place(main.route_at, 110.0)
	var b := _place(a, 230.0) if a >= 0 else -1
	if b < 0 or Map.route[a].distance_to(Map.route[b]) < 60.0 or not main.course.begin(Map.route[a]):
		wait = 20.0
		return
	_lay(a, b)
	main.hud.say("Hoor je dat?", "Zes kuikens zijn hun moeder kwijt. Vaar er rustig heen")


## For the story: from this spot on the way to that one.
func lead(a: int, b: int) -> void:
	reset()
	led = true
	_lay(a, b)


func _lay(a: int, b: int) -> void:
	spot = Map.route[a]
	mother = Map.route[b]
	# She lies beside the fairway, not in the middle of it.
	var d := (Map.route[(b + 2) % Map.route.size()] - mother).normalized()
	mother += Vector2(-d.y, d.x) * 1.6
	state = "roept"
	_p.clear()
	_yaw.clear()
	for k in MANY:
		_p.append(spot + Vector2(cos(k * 1.05), sin(k * 1.05)) * 0.9)
		_yaw.append(k * 1.05)
	visible = true


func _join() -> void:
	state = "volgt"
	_trail = [_p[0], main.boat.pos] as Array[Vector2]
	_way(mother)
	main.sound.one("point", 1.4, 0.6)
	main.gear = 0
	main.hud.say("Ze denken dat jij het bent", "Breng ze stapvoets naar hun moeder")


func _home() -> void:
	state = "thuis"
	_left = 7.0
	if not led: main.course.stop()
	main.gear = 2
	main.sound.one("quack", 1.0, 0.7)
	main.prizes.add("kuiken")
	main._on_event("Gezin compleet", 600)
	main.hud.say("Daar is ze!", "Ze kijkt je aan. Dat is eendentaal voor bedankt")


## Where the first of the row wants to be: some metres behind the boat, on the way it came.
func _behind(far: float) -> Vector2:
	var last: Vector2 = main.boat.pos
	var i := _trail.size() - 1
	while i >= 0:
		var d := last.distance_to(_trail[i])
		if d >= far: return last.lerp(_trail[i], far / d)
		far -= d
		last = _trail[i]
		i -= 1
	return last


func _swim(dt: float) -> void:
	for k in MANY:
		var to: Vector2
		var fast := SWIM
		match state:
			"volgt": to = _behind(3.7 + 0.62 * k) + Vector2(sin(_t * 1.9 + k * 2.1), cos(_t * 1.6 + k * 1.7)) * 0.16
			"thuis":
				var a := _t * 0.7 + k * TAU / MANY
				to = mother + Vector2(cos(a), sin(a)) * (0.9 + 0.2 * sin(k * 3.0))
				fast = 3.0
			_:
				var a := _t * 0.5 + k * TAU / MANY
				to = spot + Vector2(cos(a), sin(a)) * (0.7 + 0.25 * sin(_t * 0.8 + k * 2.0))
				fast = 1.0
		var gap := to - _p[k]
		var go := gap.limit_length(minf(fast * dt, gap.length() * (1.0 - exp(-5.0 * dt))))
		# Never through the bank: round a corner they take the way the boat went.
		if Map.water_distance(_p[k] + go) > -0.3 and state == "volgt":
			var i := 0
			for j in _trail.size(): if _trail[j].distance_squared_to(_p[k]) < _trail[i].distance_squared_to(_p[k]): i = j
			go = (_trail[mini(i + 2, _trail.size() - 1)] - _p[k]).limit_length(fast * dt)
			_p[k] += go
		elif Map.water_distance(_p[k] + go) < -0.2: _p[k] += go
		if go.length() > 0.12 * dt: _yaw[k] = lerp_angle(_yaw[k], atan2(-go.x, -go.y), 1.0 - exp(-7.0 * dt))


func update(t: float) -> void:
	if not visible: return
	var turn: float = atan2(mother.x - _p[0].x, mother.y - _p[0].y) if state == "volgt" else t * 0.15
	for k in MANY:
		var hop := 0.05 * absf(sin(t * 11.0 + k)) if state == "volgt" and main.boat.speed > 3.0 else 0.0
		_small.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _yaw[k]).scaled(Vector3.ONE * 2.1), Vector3(_p[k].x, Map.wave(_p[k], t) - 0.01 + hop, _p[k].y)))
		_small.set_instance_custom_data(k, Color(0, 0, t * 5.0 + k, 0))
	_hen.set_instance_transform(0, Transform3D(Basis(Vector3.UP, turn + PI).scaled(Vector3.ONE * 1.5), Vector3(mother.x, Map.wave(mother, t) - 0.015, mother.y)))
	_hen.set_instance_custom_data(0, Color(0, 0, t * 2.6, 0))


## How far back the camera goes, so that you see them paddle behind you.
func room() -> float: return 0.5 if state in ["volgt", "thuis"] else 0.0


## Where to go now.
func target() -> Variant:
	return _p[0] if state in ["roept", "wacht"] else mother if state == "volgt" else null


## The line at the top of the screen.
func line() -> String:
	match state:
		"roept": return "Zes kuikens roepen"
		"wacht": return "De kuikens wachten op je"
		"volgt": return "Rustig aan, ze zwemmen achter je" if main.boat.speed < SWIM else "Te hard voor kleine pootjes"
	return ""
