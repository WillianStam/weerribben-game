extends RefCounted
## Boat state and arcade physics. No nodes, so tests can run it faster than real time.

const Map = preload("res://scripts/map.gd")

signal event(kind: String, points: int)
signal landed(tricks: int)
signal crashed(reason: String)

const CRUISE := 15.0
const BOOST_SPEED := 23.0
const LAND_SPEED := 7.0
const GRAVITY := 14.0
const JUMP := 7.0
const TRICK_TIME := 0.62
const TRICKS := {
	"left": ["Spin links", Vector3(0, 1, 0), 200],
	"right": ["Spin rechts", Vector3(0, -1, 0), 200],
	"up": ["Backflip", Vector3(1, 0, 0), 300],
	"down": ["Frontflip", Vector3(-1, 0, 0), 300],
}

var pos := Vector2(0, 8)
var y := 0.0
var vy := 0.0
var yaw := 0.0
var vel_yaw := 0.0
var speed := 0.0
var boost := 0.0
var time := 0.0
var steer := 0.0
var brake := false
var airborne := false
var on_land := false
var in_reeds := false
var reed_time := 0.0
var immune := 0.0
var trick := ""
var trick_t := 0.0
var tricks_in_air := 0
var _since_ground := 0.0
var _last_surface := 0.0


static func dir(angle: float) -> Vector2:
	return Vector2(-sin(angle), -cos(angle))


func surface(p: Vector2) -> float:
	var s := maxf(Map.ground(p), Map.wave(p, time))
	return s if immune > 0.0 else maxf(s, Map.ramp(p))


func jump() -> bool:
	if _since_ground > 0.12:
		return false
	vy = maxf(vy, 0.0) + JUMP
	y += 0.02
	_since_ground = 1.0
	return true


func do_trick(which: String) -> bool:
	if not airborne or trick != "":
		return false
	trick = which
	trick_t = 0.0
	return true


func crash(reason: String) -> void:
	if immune > 0.0:
		return
	immune = 1.5
	speed *= 0.2
	boost = 0.0
	trick = ""
	tricks_in_air = 0
	crashed.emit(reason)


func step(dt: float) -> void:
	time += dt
	immune = maxf(0.0, immune - dt)
	boost = maxf(0.0, boost - dt)

	var target := BOOST_SPEED if boost > 0.0 else CRUISE
	if not airborne:
		if on_land:
			target = LAND_SPEED
		if in_reeds:
			target *= 0.85
		if brake:
			target *= 0.45
		target *= 1.0 - 0.15 * absf(steer)
		speed = move_toward(speed, target, (9.0 if speed > target else 8.0) * dt)
		yaw -= steer * (2.6 if brake else 1.5) * dt
		vel_yaw = lerp_angle(vel_yaw, yaw, 1.0 - exp(-4.5 * dt))

	var before := pos
	pos += dir(vel_yaw) * speed * dt
	_keep_inside(dt)
	_houses()

	var s := surface(pos)
	if s - y > 0.7 and s - _last_surface > 0.5:
		crash("Boem!")
		s = surface(pos)
	vy -= GRAVITY * dt
	y += vy * dt
	_since_ground += dt
	if y <= s:
		vy = clampf((s - _last_surface) / dt, -4.0, 8.0)
		y = s
		_since_ground = 0.0
		if airborne:
			_land()
		airborne = false
	elif y - s > 0.35:
		airborne = true
	_last_surface = s
	# The road bank inside a canal is a ramp: it does not slow the boat down.
	var d := Map.water_distance(pos)
	in_reeds = y < 1.6 and Map.reeds(pos, d)
	if in_reeds:
		reed_time += dt
	else:
		if reed_time > 0.4:
			event.emit("Dwars door het riet", 50)
		reed_time = 0.0
	on_land = not airborne and d > 0.0 and Map.ground(pos) > Map.wave(pos, time) + 0.05

	if trick != "":
		trick_t += dt / TRICK_TIME
		if trick_t >= 1.0:
			var done: Array = TRICKS[trick]
			trick = ""
			tricks_in_air += 1
			event.emit(done[0], done[2])
	_check_logs(before)


func _land() -> void:
	if trick != "":
		if trick_t < 0.8:
			crash("Plons!")
			return
		var done: Array = TRICKS[trick]
		trick = ""
		tricks_in_air += 1
		event.emit(done[0], done[2])
	if tricks_in_air > 0:
		boost = minf(boost + 1.2 * tricks_in_air, 4.0)
	landed.emit(tricks_in_air)
	tricks_in_air = 0


func _check_logs(before: Vector2) -> void:
	for l in Map.LOGS:
		if (before.y < l.y) != (pos.y < l.y) and absf(pos.x - l.x) < Map.LOG_HALF:
			if y < Map.LOG_TOP:
				crash("Boomstam!")
			elif immune <= 0.0:
				event.emit("Over de boomstam", 150)


func _houses() -> void:
	for h in Map.HOUSES:
		var off: Vector2 = pos - h
		if y < 5.0 and off.length() < Map.HOUSE_R:
			pos = h + off.normalized() * Map.HOUSE_R
			crash("Bonk!")


func _keep_inside(dt: float) -> void:
	var lo: Vector2 = Map.MIN + Vector2(12, 12)
	var hi: Vector2 = Map.MAX - Vector2(12, 12)
	if pos.x < lo.x or pos.y < lo.y or pos.x > hi.x or pos.y > hi.y:
		pos = pos.clamp(lo, hi)
		var home := Map.LAKE - pos
		yaw = lerp_angle(yaw, atan2(-home.x, -home.y), 1.0 - exp(-4.0 * dt))
