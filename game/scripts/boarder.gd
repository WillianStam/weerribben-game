extends Node3D
## Wouter jumps on board. When a patrol boat has been beside you for a while he leaps over and goes for your engine.
## Swing the boat from side to side, drift or jump, and overboard he goes. His colleagues have to fish him out.

const Boat = preload("res://scripts/boat.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
## Seconds before he finds the key.
const PATIENCE := 9.0
## Where he stands, in each boat.
const SPOT := {"boat": Vector3(0, 0.42, -1.15), "punter": Vector3(0, 0.44, -1.9), "console": Vector3(0, 0.78, -1.75), "moeras": Vector3(0, 0.52, -1.75)}
const TALK := ["\"Papieren graag!\"", "\"Waar zit hier het contact?\"", "\"Ik word zeeziek, meneer!\"", "\"Dit is een aanhouding!\""]
const BYE := ["\"Mijn pet! Red mijn pet!\"", "\"Dit komt in het rapport!\"", "\"Ik heb geen zwemdiploma!\"", "\"Koud! Koud! Koud!\""]

signal gone

var main: Node
## "", "leap", "on", "fly" or "swim".
var state := ""
var t := 0.0
var left := 0.0
## How loose he stands, 0 to 1.
var swing := 0.0
var rest := 0.0
var thrown := 0
var who: Person
var _ring: MeshInstance3D
var _side := 0.0
var _since := 9.0
var _air := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _lean := 0.0
var _said := false


func setup(new_main: Node) -> void:
	main = new_main
	who = Person.new()
	add_child(who)
	who.wear("officer", {0: Color(0.76, 0.53, 0.40), 1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.30, 0.20, 0.12), 8: Color(0.85, 0.70, 0.20)})
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.26
	hoop.outer_radius = 0.46
	hoop.rings = 14
	hoop.ring_segments = 7
	_ring = World.add(self, hoop, World.material(Color(0.95, 0.36, 0.10)), Vector3.ZERO)
	stop()


func stop() -> void:
	state = ""
	swing = 0.0
	rest = 12.0
	visible = false


func aboard() -> bool:
	return state == "leap" or state == "on"


## from: the boat he jumps off.
func leap(from: Vector2) -> void:
	state = "leap"
	t = 0.0
	left = PATIENCE
	swing = 0.0
	_side = 0.0
	_since = 9.0
	_said = false
	_from = Vector3(from.x, 1.0, from.y)
	visible = true
	_ring.visible = false
	who.snap({})
	main.hud.say("Wouter springt aan boord!", "Slinger of spring hem eraf")
	main.hud._message = 2.4
	main.sound.one("whoosh", 1.2, 0.8)


## Over he goes; the way the boat was swinging.
func throw_off() -> void:
	var b = main.boat
	state = "fly"
	t = 0.0
	thrown += 1
	rest = 22.0
	_from = who.global_position
	var out := Boat.dir(b.vel_yaw).orthogonal() * (1.0 if _side >= 0.0 else -1.0)
	var at: Vector2 = b.pos - Boat.dir(b.vel_yaw) * 2.0
	for k in [4.5, -4.5, 2.5, -2.5]:
		_to = Vector3(at.x + out.x * k, 0.0, at.y + out.y * k)
		if Map.water_distance(Vector2(_to.x, _to.z)) < -0.6: break
	main.sound.one("whoosh", 0.8, 0.8)
	main.hud.say("Man overboord!", BYE[thrown % BYE.size()])
	main.hud._message = 2.2
	gone.emit()


## Gives back true when he has found the key.
func step(dt: float, boat) -> bool:
	t += dt
	if state == "leap" and t > 0.55:
		state = "on"
		t = 0.0
		main.sound.one("thud", 1.3, 0.7)
		main.shake = maxf(main.shake, 0.4)
	if state != "on":
		rest = maxf(0.0, rest - dt)
		return false
	left -= dt
	_since += dt
	swing = maxf(0.0, swing - 0.05 * dt)
	var s: float = boat.steer
	if absf(s) > 0.35 and signf(s) != _side:
		if _since < 1.6: swing += 0.17
		_side = signf(s)
		_since = 0.0
	if absf(boat.slip) > 0.45: swing += 0.35 * dt
	if boat.trick != "": swing += 1.4 * dt
	if _air and not boat.airborne: swing += 0.26
	_air = boat.airborne
	# He pulls at the throttle.
	boat.flow = maxf(0.0, boat.flow - 0.10 * dt)
	if not _said and left < PATIENCE * 0.5:
		_said = true
		main.hud.say(TALK[thrown % TALK.size()], "Nog even en hij zet je motor uit")
	if swing >= 1.0 or boat.immune > 1.2:
		throw_off()
		return false
	return left <= 0.0


func update(dt: float, clock: float) -> void:
	if state == "": return
	var root_: Node3D = main.body
	var spot: Vector3 = SPOT.get(main.kind, SPOT.boat)
	var stand := root_.global_transform * spot
	var wild := 0.35 + 0.65 * swing
	if state == "leap":
		var f := clampf(t / 0.55, 0.0, 1.0)
		var p := _from.lerp(stand, f) + Vector3(0, 1.6 * 4.0 * f * (1.0 - f) * 0.5, 0)
		who.global_transform = Transform3D(Basis(Vector3.UP, main.boat.yaw + PI), p)
		who.pose({"hip": Vector3(0, 0.95, 0), "bend": Vector3(-0.35, 0, 0), "hl": Vector3(-0.45, 1.75, -0.45), "hr": Vector3(0.45, 1.75, -0.45), "fl": Vector3(-0.2, 0.35, 0.35), "fr": Vector3(0.2, 0.25, -0.45)}, dt, 18.0)
	elif state == "on":
		_lean = lerpf(_lean, clampf(main.boat.steer * 0.8 + main.boat.slip * 0.6, -1.0, 1.0), 1.0 - exp(-6.0 * dt))
		# He faces you, slides to the outside and tries to stay up.
		var slide := Vector3(_lean * 0.30 * wild, 0, 0)
		who.global_transform = Transform3D(root_.global_basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.BACK, _lean * 0.55 * wild + 0.10 * sin(clock * 9.0) * wild), root_.global_transform * (spot + slide))
		var w := clock * (7.0 + 6.0 * swing)
		var grab := fmod(t, 2.4) < 0.9 and swing < 0.5
		who.pose({"hip": Vector3(0.06 * sin(w * 0.7), 0.80 - 0.10 * swing, 0.05), "bend": Vector3(-0.30 - 0.25 * swing * sin(w), 0, 0.3 * _lean),
			"hl": Vector3(-0.62, 1.25 + 0.38 * sin(w) * wild, -0.15 + 0.25 * cos(w)), "hr": Vector3(0.20, 1.18, -0.62) if grab else Vector3(0.62, 1.25 + 0.38 * sin(w + 2.4) * wild, -0.15 + 0.25 * cos(w + 2.4)),
			"fl": Vector3(-0.27, 0.08, 0.10), "fr": Vector3(0.27, 0.08 + 0.18 * maxf(0.0, sin(w * 0.8)) * swing, -0.12)}, dt, 14.0)
	elif state == "fly":
		var f := clampf(t / 0.8, 0.0, 1.0)
		var p := _from.lerp(_to, f) + Vector3(0, 2.6 * 4.0 * f * (1.0 - f) * 0.6, 0)
		who.global_transform = Transform3D(Basis(Vector3.UP, clock * 3.0) * Basis(Vector3.RIGHT, f * 7.0), p + Vector3(0, 0.3 * (1.0 - f), 0))
		who.pose({"hip": Vector3(0, 0.93, 0), "hl": Vector3(-0.7, 1.7, 0.1), "hr": Vector3(0.7, 1.7, -0.1), "fl": Vector3(-0.4, 0.2, 0.2), "fr": Vector3(0.4, 0.2, -0.2)}, dt, 16.0)
		if f >= 1.0:
			state = "swim"
			t = 0.0
			who.snap({})
			_drops(_to)
			main.sound.one("splash", 0.9, 1.0)
	elif state == "swim":
		var h := Map.wave(Vector2(_to.x, _to.z), clock)
		_ring.visible = true
		_ring.global_position = _to + Vector3(0, h + 0.06, 0)
		var to: Vector2 = main.boat.pos - Vector2(_to.x, _to.z)
		who.global_transform = Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.y)), _to + Vector3(0, h - 1.18 + 0.05 * sin(clock * 3.0), 0))
		who.pose({"hl": Vector3(-0.42, 1.20, -0.25), "hr": Vector3(0.35, 1.95 + 0.15 * sin(clock * 11.0), -0.10 + 0.2 * cos(clock * 11.0)), "look": Vector3(0.25, 0, 0)}, dt, 10.0)
		if t > 14.0 or to.length() > 120.0:
			state = ""
			visible = false


func _drops(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var bit := World.box(0.13, 0.13, 0.13)
	bit.material = World.material(Color(0.92, 0.95, 0.96), 0.2)
	p.mesh = bit
	p.amount = 50
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.5
	p.gravity = Vector3(0, -14.0, 0)
	p.position = at
	add_child(p)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)
