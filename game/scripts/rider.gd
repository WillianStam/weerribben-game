extends RefCounted
## Someone on a plank behind a boat. The boat drives a fixed circuit; the player swings on the rope.
## Has the same outside as boat.gd, so camera, dials and score work for both.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")

signal event(kind: String, points: int)
signal landed(power: float)
signal crashed(reason: String)

const ROPE := 15.0
## Furthest out to the side, and how fast the board can carve there (radians, per second).
const WIDE := 1.0
const CARVE := 0.58
const HOP := 3.6
const POP := 3.8
const TRICKS := Boat.TRICKS

var type: Dictionary = Boat.TYPES.boat
var pos := Vector2.ZERO
var y := 0.0
var vy := 0.0
var yaw := 0.0
var vel_yaw := 0.0
var speed := 0.0
var slip := 0.0
var flow := 0.0
var boost := 0.0
var time := 0.0
var steer := 0.0
var brake := false
var airborne := false
var launched := false
var on_land := false
var in_reeds := false
var immune := 0.0
var trick := ""
var trick_t := 0.0
var tricks_in_air := 0
var air_time := 0.0

## The boat in front.
var tow_at := 0.0
var tow_pos := Vector2.ZERO
var tow_yaw := 0.0
var tow_speed := 0.0
var angle := 0.0
var swing := 0.0
## How far the board is on its edge; follows the thumb with some weight.
var edge := 0.0
var _since_ground := 0.0
var _since_slope := 9.0
var _last_surface := 0.0


func place(_p := Vector2.ZERO, _heading := Vector2.ZERO, start_speed := 0.0) -> void:
	tow_at = 0.0
	tow_speed = start_speed
	angle = 0.0
	swing = 0.0
	edge = 0.0
	steer = 0.0
	flow = 0.0
	vy = 0.0
	trick = ""
	tricks_in_air = 0
	immune = 0.0
	airborne = false
	launched = false
	_since_slope = 9.0
	_since_ground = 0.0
	_tow(0.0)
	tow_yaw = _path_yaw()
	vel_yaw = tow_yaw
	yaw = tow_yaw
	pos = tow_pos - Boat.dir(tow_yaw) * ROPE
	y = surface(pos)
	_last_surface = y


func _path_yaw() -> float:
	var n := Map.circuit.size()
	var i := int(tow_at / 4.0) % n
	var f := fmod(tow_at, 4.0) / 4.0
	var a := (Map.circuit[(i + 1) % n] - Map.circuit[(i - 1 + n) % n]).normalized()
	var b := (Map.circuit[(i + 2) % n] - Map.circuit[i]).normalized()
	var d := a.lerp(b, f)
	return atan2(-d.x, -d.y)


func _tow(dt: float) -> void:
	var n := Map.circuit.size()
	tow_at = fposmod(tow_at + tow_speed * dt, n * 4.0)
	var i := int(tow_at / 4.0) % n
	tow_pos = Map.circuit[i].lerp(Map.circuit[(i + 1) % n], fmod(tow_at, 4.0) / 4.0)


## Where the crest of the wake runs, sideways from the middle, at the end of the rope.
func crest() -> float:
	return 0.9 + ROPE / maxf(tow_speed, 6.0) * 1.9


func surface(p: Vector2) -> float:
	var x := absf(sin(angle)) * ROPE
	var h: float = type.wake * exp(-pow((x - crest()) / 0.6, 2.0)) * clampf(tow_speed / 14.0, 0.0, 1.0)
	var s := Map.wave(p, time) * 0.6 + h
	return s if immune > 0.0 else maxf(s, Map.ramp(p))


func jump() -> bool:
	if _since_ground > 0.12:
		return false
	launched = _since_slope < 0.25
	vy = maxf(vy, 0.0) + (POP if launched else HOP)
	y += 0.02
	_since_ground = 1.0
	return true


func do_trick(which: String) -> bool:
	if not airborne or not launched or trick != "":
		return false
	trick = which
	trick_t = 0.0
	return true


func crash(reason: String) -> void:
	if immune > 0.0:
		return
	immune = 1.6
	flow = 0.0
	tow_speed *= 0.45
	swing = 0.0
	trick = ""
	tricks_in_air = 0
	crashed.emit(reason)


func step(dt: float) -> void:
	time += dt
	immune = maxf(0.0, immune - dt)
	_since_slope += dt
	# The better you ride, the harder your mate pulls.
	flow = maxf(0.0, flow - 0.02 * dt)
	var target: float = type.cruise * 0.8 + 5.0 * flow
	if immune > 0.5:
		target *= 0.5
	tow_speed = move_toward(tow_speed, target, 6.0 * dt)
	_tow(dt)
	var turned := angle_difference(tow_yaw, _path_yaw())
	tow_yaw += turned

	edge = lerpf(edge, 0.0 if immune > 0.8 else steer, 1.0 - exp(-(5.0 if absf(steer) > absf(edge) else 3.5) * dt))
	if not airborne:
		# The board carves out to the place that fits its edge and hangs there against the rope.
		# Flat on the water it only drifts back behind the boat, slowly. It never springs across.
		var want := clampf((WIDE * edge - angle) * 1.5, -CARVE, CARVE)
		if absf(steer) < 0.05:
			want = clampf(-angle * 0.35, -0.10, 0.10)
		if brake:
			want *= 0.4
		swing = lerpf(swing, want, 1.0 - exp(-4.0 * dt))
	else:
		swing *= 1.0 - 0.15 * dt
	angle = clampf(angle + swing * dt - turned * 0.6, -1.15, 1.15)
	slip = -edge * 0.55

	var before := pos
	pos = tow_pos - Boat.dir(tow_yaw + angle) * ROPE
	var v := (pos - before) / dt
	speed = v.length()
	vel_yaw = lerp_angle(vel_yaw, tow_yaw + angle * 0.25, 1.0 - exp(-6.0 * dt))
	if speed > 2.0 and not airborne:
		yaw = lerp_angle(yaw, atan2(-v.x, -v.y), 1.0 - exp(-12.0 * dt))

	var s := surface(pos)
	if s - y > 0.6 and s - _last_surface > 0.45:
		crash("Boem!")
		s = surface(pos)
	vy -= Boat.GRAVITY * dt
	y += vy * dt
	_since_ground += dt
	if y <= s:
		var rise := clampf((s - _last_surface) / dt, -4.0, 7.0)
		if rise > 2.0:
			_since_slope = 0.0
		vy = rise
		y = s
		_since_ground = 0.0
		if airborne:
			_land()
		airborne = false
	elif y - s > 0.3 and not airborne:
		airborne = true
		air_time = 0.0
		launched = launched or _since_slope < 0.25
	if airborne:
		air_time += dt
	_last_surface = s
	if trick != "":
		trick_t += dt / Boat.TRICK_TIME
		if trick_t >= 1.0:
			_finish_trick()


func _finish_trick() -> void:
	var done: Array = TRICKS[trick]
	trick = ""
	tricks_in_air += 1
	event.emit(done[0], done[2])


func _land() -> void:
	if trick != "":
		if trick_t < 0.8:
			crash("Plons!")
			return
		_finish_trick()
	if launched and air_time > 0.4:
		flow = minf(1.0, flow + 0.06 + 0.10 * tricks_in_air)
		if tricks_in_air == 0:
			event.emit("Lekker sprongetje", 50)
	landed.emit(air_time)
	tricks_in_air = 0
	launched = false
