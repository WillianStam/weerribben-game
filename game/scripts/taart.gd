extends Node3D
## The birthday cake on the bow: five layers high and not fastened to anything. Bends, braking and landings make it lean;
## lean too far, and the top layer goes overboard. The rest shakes itself upright again.

const World = preload("res://scripts/world.gd")
const MANY := 5
const H := 0.17
const SPRING := 17.0
const DAMP := 3.2
const OVER := 0.30
const SIZE := 1.15

var on := false
var left := MANY
## How far it leans: x to the right, y to the back.
var lean := Vector2.ZERO
## 0 to 1: how close to going over.
var danger := 0.0
var _go := Vector2.ZERO
var _layers: Array = []
var _loose: Array = []       # [node, speed, age]
var _dish: MeshInstance3D
var _speed := 0.0
var _yaw := 0.0
var _rest := 0.0
var _main: Node


func begin(main: Node) -> void:
	stop()
	_main = main
	on = true
	left = MANY
	lean = Vector2.ZERO
	_go = Vector2.ZERO
	_rest = 1.0
	_speed = main.boat.speed
	_yaw = main.boat.vel_yaw
	main.boat_node.add_child(self)
	position = Vector3(0, 0.62, -1.25)
	var whole: Node = load("res://models/taart.glb").instantiate()
	var parts := {}
	for m in whole.find_children("*", "MeshInstance3D", true, false): parts[str(m.name)] = m.mesh
	whole.free()
	_dish = MeshInstance3D.new()
	_dish.mesh = parts.schaal
	add_child(_dish)
	World.add(self, World.box(0.70, 0.34, 0.60), World.material(Color(0.62, 0.44, 0.24)), Vector3(0, -0.18, 0))
	for i in MANY:
		var m := MeshInstance3D.new()
		m.mesh = parts["laag%d" % i]
		add_child(m)
		_layers.append(m)
	scale = Vector3.ONE * SIZE


func stop() -> void:
	on = false
	for q in _loose: if is_instance_valid(q[0]): q[0].queue_free()
	_loose.clear()
	_layers.clear()
	for c in get_children(): c.queue_free()
	if get_parent(): get_parent().remove_child(self)


## Something hard: a bank, a boat, a tree.
func bump() -> void:
	if on and _rest <= 0.0: _drop()


## Back on the water after so many seconds.
func land(air: float) -> void:
	if on and air > 0.25: _go += Vector2(randf_range(-1.0, 1.0), 1.0).normalized() * minf(air * 1.9, 2.4)


func step(dt: float) -> void:
	if not on: return
	var b = _main.boat
	_rest -= dt
	# What the cake feels: outwards in a bend, forwards when you brake.
	var turn := angle_difference(_yaw, b.vel_yaw) / dt
	var push := Vector2(clampf(turn, -3.0, 3.0) * b.speed, clampf((b.speed - _speed) / dt, -14.0, 14.0))
	_yaw = b.vel_yaw
	_speed = b.speed
	if b.airborne: push = Vector2.ZERO
	_go += (push * 0.20 - lean * SPRING - _go * DAMP) * dt
	lean += _go * dt
	danger = clampf(lean.length() / OVER, 0.0, 1.0)
	if danger >= 1.0 and _rest <= 0.0: _drop()


func _drop() -> void:
	if left <= 0: return
	left -= 1
	_rest = 1.6
	var m: MeshInstance3D = _layers.pop_back()
	var at := m.global_transform
	remove_child(m)
	_main.add_child(m)
	m.global_transform = at
	var way: Vector3 = _main.boat_node.global_basis * Vector3(signf(lean.x + 0.001) * 2.2, 0, 0.4)
	var ahead: Vector2 = _main.Boat.dir(_main.boat.vel_yaw) * _main.boat.speed * 0.75
	_loose.append([m, way + Vector3(ahead.x, 2.6, ahead.y), 0.0])
	_go = -_go * 0.3
	lean *= 0.45
	_main.sound.one("splash", 1.5, 0.6)
	_main.hud.say("Daar gaat een laag!" if left > 0 else "Taart? Welke taart?", "Nog %d van de %d" % [left, MANY] if left > 0 else "")


func sway(dt: float) -> void:
	for q in _loose:
		q[2] += dt
		q[1].y -= 9.8 * dt
		var m: Node3D = q[0]
		if m.position.y > 0.1 or q[1].y > 0.0:
			m.position += q[1] * dt
			m.rotate_x(dt * 3.0)
		else:
			if q[1].x != 0.0:
				_main._drip(Vector3(m.position.x, 0.2, m.position.z), 0.8)
				q[1] = Vector3.ZERO
				m.rotation = Vector3(0.15, m.rotation.y, 0.1)
			m.position.y = 0.08 - maxf(0.0, q[2] - 6.0) * 0.2
	if _loose.any(func(q): return q[2] > 9.0):
		for q in _loose: if q[2] > 9.0: q[0].queue_free()
		_loose = _loose.filter(func(q): return q[2] <= 9.0)
	if not on: return
	# Every layer a bit further out than the one below.
	var at := Vector3(0, 0.03, 0)
	for i in _layers.size():
		var k := 0.35 + 0.28 * i
		var m: Node3D = _layers[i]
		m.basis = Basis(Vector3.BACK, -lean.x * k) * Basis(Vector3.RIGHT, lean.y * k)
		m.position = at
		at += m.basis * Vector3(0, H, 0) + Vector3(lean.x, 0, lean.y) * 0.13
