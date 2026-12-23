extends "res://scripts/chase.gd"
## Someone to race against: follows the lap, brakes for corners, jumps the logs, and waits a little if you fall behind.

signal passed_line
var lift := 0.0
var at := 0.0          # metres along the lap
var goal := 0.0
var pace := 24.0
var offset := 1.2
var _v := 0.0
var _from := 0.0
var _over := 0.0
var name_ := ""


## Turns boat and skipper into something you can see through.
func haunt() -> void:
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


func _spot(s: float) -> Vector2:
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
	want += clampf((mine - at + _from) * 0.10, -6.0, 1.5)
	speed = move_toward(speed, want, 9.0 * dt)
	at += speed * dt
	for l in Map.near(pos, "log"):
		if lift <= 0.0 and Vector2(l[0], l[1]).distance_to(_spot(at + 5.0)) < 3.5: _v = 5.2
	lift = maxf(0.0, lift + _v * dt)
	_v = _v - 14.0 * dt if lift > 0.0 else maxf(_v, 0.0)
	_place(dt)
	if at >= goal:
		busy = false
		passed_line.emit()


func update(dt: float, t: float, me: Vector3, sight: float) -> void:
	super(dt, t, me, sight)
	if visible: body.position.y += lift
