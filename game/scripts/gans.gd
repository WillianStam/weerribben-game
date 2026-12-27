extends Node3D
## The goose of farmer Harm. She stands on a bank and looks at you. Come close and she comes after you, low over the water
## and faster than you at first; but she tires. Get away and it is worth something. If not, she takes it out on your boat.

const Map = preload("res://scripts/map.gd")
const Hond = preload("res://scripts/hond.gd")
const SIZE := 1.45
const REWARD := 500
## So close and it is on. And so far, or so many seconds, and you are rid of her.
const NEAR := 24.0
const FREE := 52.0
const BREATH := 17.0
const SAYS := ["\"Ze heeft mijn pet!\"", "\"AU! In mijn kuit!\"", "\"Niet mijn broodje!\"", "\"Wie keek haar aan?!\""]

var main
## weg, kant: on the bank, boos: after you, raak: on the boat, zat: had enough and flies off
var state := "weg"
var pos := Vector2.ZERO
var _y := 0.0
var _yaw := 0.0
var _speed := 0.0
var _t := 0.0
## Seconds of sailing about until she turns up.
var _wait := 75.0
var _honk := 0.0
var _near := 0.0
var _hinted := false
var _neck := 0.0
var _flap := 0.0
var _off := Vector2.ZERO
var _body: Node3D
var _head: Node3D
var _wings: Array = []


func setup() -> void:
	visible = false


func _build() -> void:
	if _body: return
	var m: Node3D = load("res://models/gans.glb").instantiate()
	add_child(m)
	m.scale = Vector3.ONE * SIZE
	_body = m.find_child("lijf*", true, false)
	_head = m.find_child("hals*", true, false)
	_wings = [m.find_child("vleugel_l*", true, false), m.find_child("vleugel_r*", true, false)]


## Only when you have nothing else on your mind.
func may() -> bool:
	return main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.lesson.on and not main.day.on and not main.pursuit.on and not main.duty.aboard and not main.turns.on and not main.world.now in ["nacht", "kerstnacht", "oudjaar"]


func reset(wait := 75.0) -> void:
	state = "weg"
	visible = false
	_wait = wait
	_hinted = false


## She sits down on a bank ahead of you.
func come() -> bool:
	# Not where the dog is waiting: that one you want to come close to.
	var dog: float = main.hond.pos.distance_to(main.boat.pos) if main.hond.state == "kant" else 0.0
	var there: Array = Hond.bank(main, maxf(70.0, dog + 60.0), 520.0)
	if there.is_empty() or dog > 0.0 and there[0].distance_to(main.hond.pos) < 50.0: return false
	_build()
	pos = there[0]
	_y = there[1]
	_yaw = there[2]
	state = "kant"
	visible = true
	return true


func update(dt: float) -> void:
	if not may():
		if state != "weg": reset(maxf(_wait, 40.0))
		return
	_honk -= dt
	_t += dt
	var boat = main.boat
	var to: Vector2 = boat.pos - pos
	var far := to.length()
	match state:
		"weg":
			_wait -= dt
			if _wait <= 0.0 and not come(): _wait = 25.0
			return
		"kant":
			if far < 80.0: _yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), 1.0 - exp(-4.0 * dt))
			_neck = lerpf(_neck, smoothstep(55.0, NEAR, far), 1.0 - exp(-4.0 * dt))
			if far < 58.0 and not _hinted:
				_hinted = true
				main.hud.say("De gans van Harm", "Niet aankijken!")
			if far < 50.0 and _honk <= 0.0: _call(2.2)
			# First you sail past her, with those eyes on you. Then she comes.
			var past: bool = to.dot(boat.dir(boat.yaw)) > -2.0
			_near = _near + dt if far < NEAR else 0.0
			if far < NEAR and (past or _near > 3.0): _go()
			elif far > 520.0 or _hinted and far > 110.0: reset(60.0)
		"boos": _chase(dt, boat, far)
		"raak":
			var b: Transform3D = main.body.global_transform
			var at := b * Vector3(0.0, 1.15 + 0.12 * absf(sin(_t * 13.0)), -0.2)
			global_position = global_position.lerp(at, 1.0 - exp(-14.0 * dt))
			_yaw = boat.yaw + PI + 0.5 * sin(_t * 9.0)
			pos = Vector2(global_position.x, global_position.z)
			_y = global_position.y
			_neck = 0.6 + 0.4 * sin(_t * 21.0)
			if _t > 1.5:
				state = "zat"
				_t = 0.0
				_off = Vector2.from_angle(randf() * TAU)
		"zat":
			# Off she goes, head up, as if nothing happened.
			_neck = lerpf(_neck, 0.0, 1.0 - exp(-3.0 * dt))
			_yaw = lerp_angle(_yaw, atan2(-_off.x, -_off.y), 1.0 - exp(-3.0 * dt))
			pos += Vector2(-sin(_yaw), -cos(_yaw)) * 15.0 * dt
			_y += 3.6 * dt
			if _t > 5.0: reset(randf_range(170.0, 280.0))
	_pose(dt)


func _go() -> void:
	state = "boos"
	_t = 0.0
	_speed = 6.0
	_call(1.8, false)
	main.sound.one("whoosh", 0.8, 0.6)
	main.hud.say("Je keek haar aan", "GAS!")


func _chase(dt: float, boat, far: float) -> void:
	# Quicker than your boat at first. After that it becomes heavy work.
	var pace: float = boat.type.cruise * lerpf(1.10, 0.62, smoothstep(4.0, BREATH, _t))
	_speed = move_toward(_speed, pace, 9.0 * dt)
	var goal: Vector2 = boat.pos
	if far > 14.0:
		# The way you went: a goose does not fly through a house either.
		var trail: Array = main.life._crumbs
		var best := -1
		var least := 500.0
		for i in trail.size():
			var d: float = pos.distance_squared_to(trail[i][0])
			if d <= least:
				least = d
				best = i
		if best >= 0: goal = trail[mini(best + 3, trail.size() - 1)][0]
	var way := goal - pos
	_yaw = lerp_angle(_yaw, atan2(-way.x, -way.y), 1.0 - exp(-7.0 * dt))
	pos += way.limit_length(_speed * dt)
	_y = lerpf(_y, maxf(Map.ground(pos), 0.0) + 0.85 + (0.4 if far < 5.0 else 0.0), 1.0 - exp(-4.0 * dt))
	_neck = lerpf(_neck, 1.0, 1.0 - exp(-6.0 * dt))
	if _honk <= 0.0: _call(randf_range(1.0, 1.9))
	if far > FREE or _t > BREATH:
		main.prizes.add("gans")
		main._on_event("De gans afgeschud", REWARD)
		_leave()
	elif far < 9.0 and _t > 2.0 and main.hond.aboard() and main.hond.brave():
		main.hud.say("Modder jaagt haar weg", "Goed zo!")
		_leave()
	elif far < 2.6 and _t > 2.2 and not boat.airborne:
		state = "raak"
		_t = 0.0
		boat.speed *= 0.55
		main.prizes.add("gans_raak")
		main.hud.say("De gans is aan boord", SAYS.pick_random())
		main.sound.one("thud", 1.3, 0.7)
		_call(9.0, false)


## On the little map, and in words while she is behind you: from there you cannot see her.
func dots() -> Array: return [[pos, Color(1.0, 0.36, 0.24), 5.5]] if visible and state in ["kant", "boos"] else []


func line() -> String: return "Gans: nog %d m" % int(pos.distance_to(main.boat.pos)) if state == "boos" else ""


func _leave() -> void:
	state = "zat"
	_t = 0.0
	_off = (pos - main.boat.pos).normalized()


func _call(again: float, aloud := true) -> void:
	_honk = again
	if aloud: main.life.shout.call_out(["GAK!", "GAK GAK!", "SSSS!"].pick_random(), global_position + Vector3(0, 1.7, 0), self, 1.0)
	main.sound.one("quack", randf_range(0.56, 0.66), 0.8)


func _pose(dt: float) -> void:
	var up := state != "kant"
	var lean := -0.12 if state == "boos" else 0.12 if state == "zat" else 0.0
	if state != "raak": global_position = Vector3(pos.x, _y, pos.y)
	global_basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, lean)
	# Anger goes forward: the neck comes down until it points at you.
	_head.rotation.x = -1.25 * _neck + (0.05 * sin(_t * 3.0) if not up else 0.0)
	_flap = lerpf(_flap, 1.0 if up else 0.35 * _neck, 1.0 - exp(-8.0 * dt))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_wings[i].visible = _flap > 0.08
		_wings[i].scale = Vector3(clampf(_flap * 1.3, 0.05, 1.0), 1, 1)
		_wings[i].rotation.z = s * (0.25 + 0.62 * sin(_t * (15.0 if up else 8.0))) * _flap
