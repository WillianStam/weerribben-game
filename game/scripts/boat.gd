extends RefCounted
## Boat state and arcade physics. No nodes, so tests can run it faster than real time.
## Speed comes from clean driving ("flow"). Jumps only pay off when there was something to jump from.

const Map = preload("res://scripts/map.gd")

signal event(kind: String, points: int)
signal landed(power: float)
signal crashed(reason: String)

const CRUISE := 20.0
const FLOW_SPEED := 8.0
const BOOST_SPEED := 6.0
const LAND_SPEED := 8.0
const GRAVITY := 14.0
const HOP := 4.9
const POP := 5.5
const TRICK_TIME := 0.62
const TRICKS := {
	"left": ["Spin links", Vector3(0, 1, 0), 200],
	"right": ["Spin rechts", Vector3(0, -1, 0), 200],
	"up": ["Backflip", Vector3(1, 0, 0), 300],
	"down": ["Frontflip", Vector3(-1, 0, 0), 300],
}

var pos := Vector2.ZERO
var y := 0.0
var vy := 0.0
var yaw := 0.0
var vel_yaw := 0.0
var speed := 0.0
var flow := 0.0
var boost := 0.0
var time := 0.0
var steer := 0.0
var brake := false
var airborne := false
## True after leaving a ramp, wave or bridge; false for a plain hop on flat water.
var launched := false
var on_land := false
var in_reeds := false
var near_edge := false
var immune := 0.0
var trick := ""
var trick_t := 0.0
var tricks_in_air := 0
var air_time := 0.0
var bank := -9.0
var _since_ground := 0.0
var _since_slope := 9.0
var _last_surface := 0.0
var _last_steer := 0.0
var _turn := 0.0
var _turn_edge := 0.0
var _bridge_done := []


static func dir(angle: float) -> Vector2:
	return Vector2(-sin(angle), -cos(angle))


func place(p: Vector2, heading: Vector2, start_speed := 0.0) -> void:
	pos = p
	yaw = atan2(-heading.x, -heading.y)
	vel_yaw = yaw
	speed = start_speed
	y = 0.0
	vy = 0.0
	flow = 0.0
	boost = 0.0
	steer = 0.0
	trick = ""
	tricks_in_air = 0
	immune = 0.0
	airborne = false
	launched = false
	_turn = 0.0
	bank = Map.water_distance(pos)
	y = surface(pos, bank)
	_last_surface = y
	_since_ground = 0.0
	_since_slope = 9.0


func surface(p: Vector2, d: float) -> float:
	var s := maxf(Map.ground(p), Map.wave(p, time, d))
	if y > Map.DECK - 0.5 and not Map.bridge_at(p).is_empty():
		s = maxf(s, Map.DECK + 0.12)
	return s if immune > 0.0 else maxf(s, Map.ramp(p))


func jump() -> bool:
	if _since_ground > 0.12:
		return false
	launched = _since_slope < 0.25
	vy = maxf(vy, 0.0) + (POP if launched else HOP)
	if not launched:
		flow = maxf(0.0, flow - 0.08)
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
	immune = 1.5
	speed *= 0.35
	boost = 0.0
	flow = 0.0
	trick = ""
	tricks_in_air = 0
	_turn = 0.0
	crashed.emit(reason)


func step(dt: float) -> void:
	time += dt
	immune = maxf(0.0, immune - dt)
	boost = maxf(0.0, boost - dt)
	_since_slope += dt
	if not airborne:
		_drive(dt)

	var before := pos
	pos += dir(vel_yaw) * speed * dt
	_keep_inside(dt)
	_houses()
	bank = Map.water_distance(pos)

	var s := surface(pos, bank)
	if s - y > 0.75 and s - _last_surface > 0.5:
		crash("Boem!")
		s = surface(pos, bank)
	vy -= GRAVITY * dt
	y += vy * dt
	_since_ground += dt
	if y <= s:
		var rise := clampf((s - _last_surface) / dt, -4.0, 8.0)
		if rise > 2.5:
			_since_slope = 0.0
		vy = rise
		y = s
		_since_ground = 0.0
		if airborne:
			_land()
		airborne = false
	elif y - s > 0.35 and not airborne:
		airborne = true
		air_time = 0.0
		launched = launched or _since_slope < 0.25
	if airborne:
		air_time += dt
	_last_surface = s
	on_land = not airborne and bank > 0.0 and y < 1.5
	in_reeds = y < 1.4 and Map.reeds(pos)

	if trick != "":
		trick_t += dt / TRICK_TIME
		if trick_t >= 1.0:
			_finish_trick()
	_check_logs(before)
	_check_bridges()


func _drive(dt: float) -> void:
	near_edge = bank > -3.2 and bank < -0.5
	var rate := 0.085
	if on_land:
		rate = -0.6
	elif in_reeds:
		rate = -0.22
	elif brake:
		rate = -0.4
	elif absf(steer) > 0.85:
		rate = -0.08
	elif near_edge and absf(steer) > 0.2:
		rate = 0.22
	flow = clampf(flow + rate * dt - 0.05 * absf(steer - _last_steer), 0.0, 1.0)
	_last_steer = steer

	var target := CRUISE + FLOW_SPEED * flow + (BOOST_SPEED if boost > 0.0 else 0.0)
	if on_land:
		target = LAND_SPEED
	if in_reeds:
		target *= 0.82
	if brake:
		target *= 0.5
	target *= 1.0 - 0.16 * steer * steer
	speed = move_toward(speed, target, (8.0 if speed > target else 10.0) * dt)
	var turn := steer * (2.7 if brake else 1.75) * dt
	yaw -= turn
	vel_yaw = lerp_angle(vel_yaw, yaw, 1.0 - exp(-5.5 * dt))
	_corner(turn)

	# Scraping along the bank turns the boat along it, instead of throwing it on the grass.
	if bank > -1.3 and bank < 0.8:
		var out := Map.to_bank(pos)
		var v := dir(vel_yaw)
		var hit := v.dot(out)
		if hit > 0.0 and hit < 0.8:
			var along := (v - out * (hit + 0.10)).normalized()
			var a := atan2(-along.x, -along.y)
			var k := 1.0 - exp(-9.0 * dt * smoothstep(-1.3, 0.0, bank))
			vel_yaw = lerp_angle(vel_yaw, a, k)
			yaw = lerp_angle(yaw, a, k * 0.7)
			speed *= 1.0 - 0.8 * hit * dt
			_turn_edge = -99.0


## A real corner, driven close to the bank without touching it, earns points and flow.
func _corner(turn: float) -> void:
	if absf(steer) < 0.15 or signf(turn) != signf(_turn) and _turn != 0.0:
		if absf(_turn) > 0.75 and _turn_edge > -3.4 and _turn_edge < 0.0 and speed > CRUISE * 0.75:
			flow = minf(1.0, flow + 0.12)
			event.emit("Strakke bocht", 100)
		_turn = 0.0
		_turn_edge = -9.0
	if absf(steer) >= 0.15 and not on_land and not in_reeds:
		_turn += turn
		if _turn_edge > -90.0:
			_turn_edge = maxf(_turn_edge, bank)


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
	if launched and air_time > 0.45:
		boost = minf(boost + 0.6 + 1.1 * tricks_in_air, 4.0)
		flow = minf(1.0, flow + 0.08)
	landed.emit(air_time)
	tricks_in_air = 0
	launched = false


func _check_logs(before: Vector2) -> void:
	for l in Map.near(pos, "log"):
		var at := Vector2(l[0], l[1])
		var d := dir(l[2])
		if ((before - at).dot(d) < 0.0) != ((pos - at).dot(d) < 0.0) and absf((pos - at).cross(d)) < l[3]:
			if y < Map.LOG_TOP:
				crash("Boomstam!")
			elif immune <= 0.0:
				event.emit("Over de boomstam", 100)


func _check_bridges() -> void:
	var b := Map.bridge_at(pos)
	if b.is_empty():
		_bridge_done = []
	elif y > Map.DECK_LOW and y < Map.DECK - 0.5:
		crash("Hoofd stoten!")
	elif y >= Map.DECK - 0.5 and _bridge_done != b:
		_bridge_done = b
		event.emit("Over de brug", 400)


func _houses() -> void:
	for h in Map.near(pos, "house"):
		var rel := pos - Vector2(h[0], h[1])
		var u := Vector2(sin(h[2]), cos(h[2]))
		var v := Vector2(u.y, -u.x)
		var a := rel.dot(u)
		var b := rel.dot(v)
		var ha: float = h[4] * 0.5 + 0.9
		var hb: float = h[3] * 0.5 + 0.9
		if absf(a) < ha and absf(b) < hb and y < 4.5:
			if ha - absf(a) < hb - absf(b):
				a = ha * (1.0 if a >= 0.0 else -1.0)
			else:
				b = hb * (1.0 if b >= 0.0 else -1.0)
			pos = Vector2(h[0], h[1]) + u * a + v * b
			crash("Bonk!")


func _keep_inside(dt: float) -> void:
	var lo: Vector2 = Map.origin + Vector2(40, 40)
	var hi: Vector2 = Map.origin + Map.size - Vector2(40, 40)
	if pos.x < lo.x or pos.y < lo.y or pos.x > hi.x or pos.y > hi.y:
		pos = pos.clamp(lo, hi)
		var home := (lo + hi) * 0.5 - pos
		yaw = lerp_angle(yaw, atan2(-home.x, -home.y), 1.0 - exp(-4.0 * dt))
