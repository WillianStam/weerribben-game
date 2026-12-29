extends Node3D
## Someone who comes after you: the water police, or a fisherman whose fyke poles you hit. They follow exactly the
## water you sailed, so where you jumped over land or a log they get stuck.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Crew = preload("res://scripts/crew.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const CRUMB := 1.5

signal caught
signal shaken(why: String)

var model := ""
var fast := 26.0
var tired := 22.0
var stamina := 15.0
var give_up := 40.0
var busy := false
## Slowed to a stop next to you after a catch.
var holding := 0.0
var pos := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var home := Vector2.ZERO
var home_yaw := 0.0
var time := 0.0
var _grip := 0.0
var _hidden := 0.0
var _path: Array = []   # [place, passable]
var _stuck := 0.0
var _away := 0.0
var crew: Node3D
var mate: MeshInstance3D
var body: Node3D
var lamps: Array[StandardMaterial3D] = []
var _wake: MeshInstance3D
var _turn := 0.0


## Extra words for the pose of whoever steers, for the films.
var act := {}


func build(new_model: String, outfit: String, colours: Dictionary, plaid := false) -> void:
	model = new_model
	body = Node3D.new()
	add_child(body)
	var m: Node3D = load("res://models/%s.glb" % model).instantiate()
	body.add_child(m)
	# The cow is part of her boat.
	if outfit != "koe":
		crew = Crew.new()
		m.add_child(crew)
		crew.helm(model, m, outfit, colours, plaid)
	if model == "politie":
		mate = Person.new()
		m.add_child(mate)
		mate.wear("officer", colours.merged({0: Color(0.55, 0.36, 0.26)}))
		lamps = badge(m)
	elif model == "politieski":
		var glow := World.material(Color(0.05, 0.18, 0.75))
		glow.emission_enabled = true
		glow.emission = Color(0.10, 0.35, 1.0)
		glow.emission_energy_multiplier = 0.0
		lamps.append(glow)
		World.add(m, World.box(0.26, 0.12, 0.12), glow, Vector3(0, 1.45, 1.25))
	_wake = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1)
	flat.subdivide_depth = 6
	_wake.mesh = flat
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)


## Blue lights and the word on both sides; gives back the lights.
static func badge(m: Node3D) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for i in 2:
		var glow := World.material(Color(0.05, 0.18, 0.75))
		glow.emission_enabled = true
		glow.emission = Color(0.10, 0.35, 1.0)
		glow.emission_energy_multiplier = 0.0
		out.append(glow)
		World.add(m, World.box(0.34, 0.14, 0.18), glow, Vector3(-0.26 if i == 0 else 0.26, 2.43, 1.92))
	for side in [-1.0, 1.0]:
		var word := Label3D.new()
		word.text = "POLITIE"
		word.font_size = 64
		word.outline_size = 0
		word.pixel_size = 0.0042
		word.modulate = Color(0.04, 0.10, 0.36)
		word.double_sided = false
		word.position = Vector3(side * 0.415, 0.80, -0.30)
		word.rotation.y = side * PI * 0.5
		word.visibility_range_end = 70.0
		m.add_child(word)
	return out


## Two boats are two rows of three circles. Gives the push that takes the second one out of the first, or zero.
## a, b: [place, yaw, radius, distance of the outer circles from the middle].
static func overlap(a: Array, b: Array) -> Vector2:
	if a[0].distance_to(b[0]) > a[2] + b[2] + a[3] + b[3]: return Vector2.ZERO
	var deep := 0.0
	var out := Vector2.ZERO
	for i in [-1, 0, 1]:
		var p: Vector2 = a[0] + Boat.dir(a[1]) * a[3] * i
		for k in [-1, 0, 1]:
			var d: Vector2 = b[0] + Boat.dir(b[1]) * b[3] * k - p
			var long := d.length()
			var into: float = a[2] + b[2] - long
			if into > deep:
				deep = into
				out = (d / long if long > 0.01 else Boat.dir(a[1] + PI * 0.5)) * into
	return out


## The shape of the boat you sail.
static func hull(boat) -> Array:
	return [boat.pos, boat.yaw, 0.85, 1.9 if boat.type.name == "Punter" else 1.5]


func rest(at: Vector2, way: float) -> void:
	home = at
	home_yaw = way
	pos = at
	yaw = way
	speed = 0.0
	busy = false
	holding = 0.0
	_away = 0.0


## crumbs: where the player has been, newest last.
func start(crumbs: Array, from := -1) -> void:
	busy = true
	time = 0.0
	_grip = 0.0
	_hidden = 0.0
	_stuck = 0.0
	_away = 0.0
	speed = 8.0
	var first := from
	if first < 0:
		var best := INF
		for i in crumbs.size():
			var d: float = crumbs[i][0].distance_squared_to(pos)
			if d <= best:
				best = d
				first = i
	_path = crumbs.slice(maxi(first, 0))


func crumb(p: Vector2, open: bool) -> void:
	if busy:
		_path.append([p, open])


func stop() -> void:
	busy = false
	_away = 1.0


func step(dt: float, boat) -> void:
	if holding > 0.0:
		holding -= dt
		speed = move_toward(speed, 0.0, 30.0 * dt)
		if holding <= 0.0:
			_away = 1.0
	elif busy:
		time += dt
		var gap := pos.distance_to(boat.pos)
		var want := minf(fast, boat.type.cruise + boat.type.flow - 1.8) if time < stamina else tired
		if gap > 45.0 and time < stamina: want += 3.0
		if gap < 7.0: want = minf(want, boat.speed + 2.5)
		if _stuck > 0.0:
			_stuck -= dt
			want = 0.0
			if _stuck <= 0.0:
				busy = false
				_away = 1.0
				shaken.emit("over")
				return
		speed = move_toward(speed, want, 14.0 * dt)
		var left := speed * dt
		while left > 0.0 and not _path.is_empty():
			var next: Vector2 = _path[0][0]
			if not _path[0][1]:
				if _stuck <= 0.0: _stuck = 0.9
				break
			var d := next - pos
			if d.length() <= left:
				left -= d.length()
				pos = next
				_path.pop_front()
			else:
				pos += d.normalized() * left
				left = 0.0
		if _path.size() > 2:
			var ahead: Vector2 = _path[mini(4, _path.size() - 1)][0] - pos
			if ahead.length() > 0.5: _face(atan2(-ahead.x, -ahead.y), dt)
		if boat.y < 1.2:
			var push := overlap(hull(boat), [pos, yaw, 1.1, 1.8])
			if push != Vector2.ZERO:
				pos += push
				speed = minf(speed, boat.speed)
		_hidden = _hidden + dt if boat.in_reeds and gap > 9.0 else maxf(0.0, _hidden - dt)
		_grip = _grip + dt if gap < 7.5 else maxf(0.0, _grip - 0.6 * dt)
		if _grip > 1.1:
			busy = false
			holding = 2.4
			caught.emit()
		elif _hidden > 1.6:
			stop()
			shaken.emit("riet")
		elif gap > 85.0 or time > give_up:
			stop()
			shaken.emit("weg")
	elif _away > 0.0:
		# Turns up at his own spot again once you are out of sight.
		speed = move_toward(speed, 0.0, 6.0 * dt)
		if pos.distance_to(boat.pos) > 130.0:
			rest(home, home_yaw)


func _face(want: float, dt: float) -> void:
	var was := yaw
	yaw = lerp_angle(yaw, want, 1.0 - exp(-6.0 * dt))
	_turn = lerpf(_turn, clampf(-angle_difference(was, yaw) / maxf(dt, 0.001) * 0.6, -1.0, 1.0), 1.0 - exp(-8.0 * dt))


var _beat := 0
func update(dt: float, t: float, me: Vector3, sight: float) -> void:
	var far := pos.distance_to(Vector2(me.x, me.z))
	visible = far < sight
	if not visible: return
	var quick := clampf(speed / 26.0, 0.0, 1.0)
	body.position = Vector3(pos.x, Map.wave(pos, t) + 0.05 + 0.05 * quick * sin(t * 13.0), pos.y)
	body.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.28 * _turn * quick) * Basis(Vector3.RIGHT, 0.09 * quick)
	var local := body.transform.affine_inverse() * me
	var to := atan2(-local.x, -local.z)
	# Far away the people on board move at a third of the pace of the picture.
	_beat += 1
	var turn_: bool = far < 45.0 or _beat % 3 == 0
	if far >= 45.0: dt *= 3.0
	if crew and turn_: crew.helm_pose(dt, {"steer": _turn, "speed": quick, "angry": (busy or holding > 0.0) and far < 45.0, "back": 0.0 if busy else clampf(to, -0.9, 0.9) * float(far < 50.0)}.merged(act, true))
	if mate and turn_:
		var stop_sign := (busy and far < 60.0) or holding > 0.0
		var gun := not busy and holding <= 0.0 and far < 80.0 and _away <= 0.0
		var side := clampf(to, -1.6, 1.6)
		var f := Basis(Vector3.UP, side)
		var hip := Vector3(0, 1.05, 1.25)
		mate.pose({"hip": hip, "turn": Vector3(-0.05, side * 0.6, -0.12 * _turn), "bend": Vector3(-0.05, side * 0.4, 0), "look": Vector3(0, side * 0.3, 0), "fl": Vector3(-0.32, 0.30, 1.10), "fr": Vector3(0.32, 0.30, 1.35),
			"hl": hip + f * Vector3(-0.10, 0.52, -0.42) if gun else Vector3(-0.24, 1.02, 0.95), "hr": hip + (f * Vector3(0.10, 0.52, -0.44) if gun else (Vector3(0.34 + 0.16 * sin(t * 6.0), 1.12, -0.15) if stop_sign else Vector3(0.24, 0.0, -0.30))), "pr": Vector3(0, 0, -1)}, dt, 9.0)
	for i in lamps.size():
		var on := busy or holding > 0.0
		lamps[i].emission_energy_multiplier = (6.0 if fmod(t * 3.2 + i * 0.5, 1.0) < 0.5 else 0.2) if on else 0.0
	_wake.visible = quick > 0.2
	if _wake.visible:
		var back := Boat.dir(yaw) * -8.5
		_wake.transform = Transform3D(Basis(Vector3.UP, yaw + PI).scaled(Vector3(5.5, 1, 13)), Vector3(pos.x + back.x, Map.wave(pos, t) + 0.10, pos.y + back.y))
