extends "res://scripts/chase.gd"
## Someone to race against: follows the lap, brakes for corners, jumps the logs, and waits a little if you fall behind.

signal passed_line
var lift := 0.0
var at := 0.0          # metres along the lap
var goal := 0.0
var pace := 24.0
var offset := 1.2
var _v := 0.0
var _keep := 0.0
## How much faster they can go when you are in front.
var _hard := 1.5
var _pull := 0.10
var _from := 0.0
var _over := 0.0
var name_ := ""
## Its own way, a point every four metres, instead of the lap.
var path := PackedVector2Array()
## True: a fair race, without staying close in front of you until the last part.
var even := false


## Turns boat and skipper into something you can see through.
func haunt() -> void: ghostly(body)


## Grandmother's tea tray: takes the place of the boat, the motor and whoever steers it stay.
static func tray(r) -> void:
	var m: Node3D = r.body.get_child(0)
	var motor: Node = m.find_child("motor*", true, false)
	for g in m.find_children("*", "MeshInstance3D", true, false):
		if r.crew.is_ancestor_of(g) or motor and (motor == g or motor.is_ancestor_of(g)): continue
		g.visible = false
	var tin := World.material(Color(0.80, 0.16, 0.16), 0.15)
	var edge := World.material(Color(0.93, 0.76, 0.34), 0.2)
	var plate := World.add(m, World.cyl(1.0, 0.10), tin, Vector3(0, 0.16, -0.1))
	plate.scale = Vector3(0.92, 1, 1.75)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.93
	hoop.outer_radius = 1.05
	hoop.rings = 36
	hoop.ring_segments = 8
	World.add(m, hoop, edge, Vector3(0, 0.23, -0.1)).scale = Vector3(0.92, 1.4, 1.75)
	for z in [-1.92, 1.72]: World.add(m, World.box(0.62, 0.07, 0.10), edge, Vector3(0, 0.34, z))
	# The tea stands on it.
	var china := World.material(Color(0.94, 0.93, 0.88))
	World.add(m, World.cyl(0.17, 0.26, 0.13), china, Vector3(0.1, 0.36, -1.15))
	World.add(m, World.cyl(0.04, 0.10, 0.02), china, Vector3(0.1, 0.54, -1.15))
	World.add(m, World.cyl(0.03, 0.24, 0.02), china, Vector3(-0.13, 0.42, -1.15), Vector3(0, 0, 0.9))
	for x in [-0.30, 0.42]: World.add(m, World.cyl(0.06, 0.10, 0.09), china, Vector3(x, 0.27, -0.95))


static func ghostly(body: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 1.0, 0.82, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.emission_enabled = true
	m.emission = Color(0.25, 0.85, 0.62)
	m.emission_energy_multiplier = 0.45
	for g in body.find_children("*", "MeshInstance3D", true, false):
		g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func line_up(index: int, metres: float, new_pace: float, side: float) -> void:
	at = index * 4.0 + 5.0
	_from = index * 4.0
	goal = _from + metres
	pace = new_pace
	offset = side
	speed = 0.0
	lift = 0.0
	busy = true
	_place(0.0)


func set_out(way: PackedVector2Array, new_pace: float, side: float) -> void:
	path = way
	at = 0.0
	_from = 0.0
	goal = (way.size() - 1) * 4.0 - 26.0
	pace = new_pace
	offset = 0.0
	_keep = side
	# Among friends it stays close until the last metre: one bump and you are second.
	_hard = 4.5
	_pull = 0.22
	lift = 0.0
	busy = true


func _spot(s: float) -> Vector2:
	if not path.is_empty():
		var u := clampf(s / 4.0, 0.0, path.size() - 1.001)
		return path[int(u)].lerp(path[int(u) + 1], u - int(u))
	var n := Map.route.size()
	var x := s / 4.0
	var i := int(x)
	return Map.route[i % n].lerp(Map.route[(i + 1) % n], x - i)


func _place(dt: float) -> void:
	var p := _spot(at)
	var d := (_spot(at + 5.0) - _spot(at - 3.0)).normalized()
	var room := clampf(-Map.water_distance(p) - 1.3, 0.0, 4.0)
	pos = p + Vector2(-d.y, d.x) * clampf(offset, -room, room)
	if dt > 0.0: _face(atan2(-d.x, -d.y), dt)
	else: yaw = atan2(-d.x, -d.y)


## mine: how far the player is along the same line.
func race(dt: float, mine: float) -> void:
	if not busy: return
	var a := (_spot(at + 8.0) - _spot(at + 2.0)).normalized()
	var b := (_spot(at + 24.0) - _spot(at + 16.0)).normalized()
	var bend := absf(a.angle_to(b))
	var want := pace * (1.0 - 0.38 * clampf(bend / 1.3, 0.0, 1.0))
	# They wait for whoever is behind, but only push a little when you lead: a good lap has to pay.
	# On open water you want to see them: just in front most of the way, and there to be caught in the last part.
	var aim := lerpf(22.0, -9.0, smoothstep(0.55, 0.95, at / goal)) if not path.is_empty() and not even else 0.0
	want += clampf((mine - at + _from + aim) * _pull, -6.0, _hard)
	speed = move_toward(speed, want, 9.0 * dt)
	at += speed * dt
	if not path.is_empty(): offset = move_toward(offset, _keep, 0.8 * dt)
	for l in Map.near(pos, "log"):
		if lift <= 0.0 and Vector2(l[0], l[1]).distance_to(_spot(at + 5.0)) < 3.5: _v = 5.2
	if even and lift <= 0.0:
		for r in Map.near(pos, "ramp"):
			if r.p.distance_to(_spot(at + 4.0)) < 3.2: _v = 6.5
	lift = maxf(0.0, lift + _v * dt)
	_v = _v - 14.0 * dt if lift > 0.0 else maxf(_v, 0.0)
	_place(dt)
	if at >= goal:
		busy = false
		passed_line.emit()


func update(dt: float, t: float, me: Vector3, sight: float) -> void:
	super(dt, t, me, sight)
	if visible: body.position.y += lift
