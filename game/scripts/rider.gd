extends "res://scripts/stunt.gd"
## Someone on a plank behind a boat. The boat drives a fixed circuit; the player swings on the rope.
## Has the same outside as boat.gd, so camera, dials and score work for both.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")

const ROPE := 15.0
## Upwards at most (m/s) when you let the wake do it.
const FLAT := 3.0
## wide: furthest out to the side, carve: how fast it gets there (radians, per second), answer: how quickly it turns over.
## hop and pop: jump from flat water and from a wave. land: how much of a trick must be done when it comes down.
const BOARDS := {
	"plank": {"name": "Plankje", "info": "Zelf getimmerd. Vergeeft veel en doet van alles een beetje.", "wide": 1.0, "carve": 0.58, "answer": 4.0, "hop": 3.6, "pop": 3.8, "land": 0.8, "time": 0.62,
		"tricks": {"left": ["Spin links", Vector3(0, 1, 0), 200, 1.0], "right": ["Spin rechts", Vector3(0, -1, 0), 200, 1.0], "up": ["Backflip", Vector3(1, 0, 0), 300, 1.0], "down": ["Frontflip", Vector3(-1, 0, 0), 300, 1.0], "up_left": ["Schroef links", Vector3(0, 0, 1), 400, 1.1], "up_right": ["Schroef rechts", Vector3(0, 0, -1), 400, 1.1], "down_left": ["Kurkentrekker links", Vector3(1, 1, 0), 550, 1.35], "down_right": ["Kurkentrekker rechts", Vector3(1, -1, 0), 550, 1.35]}},
	"kneeboard": {"name": "Kneeboard", "info": "Laag en stabiel. Draait snel rond en valt bijna nooit.", "wide": 0.95, "carve": 0.52, "answer": 5.0, "hop": 3.2, "pop": 4.2, "land": 0.6, "time": 0.50,
		"tricks": {"left": ["Knie-spin links", Vector3(0, 1, 0), 150, 1.0], "right": ["Knie-spin rechts", Vector3(0, -1, 0), 150, 1.0], "up": ["Backroll", Vector3(0, 0, 1), 250, 1.0], "down": ["Frontroll", Vector3(0, 0, -1), 250, 1.0], "up_left": ["Knie-salto", Vector3(1, 0, 0), 350, 1.2], "up_right": ["Knie-salto voorover", Vector3(-1, 0, 0), 350, 1.2], "down_left": ["Tolroll links", Vector3(0, 1, 1), 450, 1.4], "down_right": ["Tolroll rechts", Vector3(0, -1, 1), 450, 1.4]}},
	"wakeboard": {"name": "Wakeboard", "info": "Snijdt hard en springt het hoogst. Land wel op tijd.", "wide": 1.08, "carve": 0.74, "answer": 5.5, "hop": 4.0, "pop": 4.9, "land": 0.88, "time": 0.70,
		"tricks": {"left": ["Backside 360", Vector3(0, 1, 0), 300, 1.0], "right": ["Frontside 360", Vector3(0, -1, 0), 300, 1.0], "up": ["Tantrum", Vector3(1, 0, 0), 450, 1.0], "down": ["Frontflip", Vector3(-1, 0, 0), 450, 1.0], "up_left": ["Raley links", Vector3(0, 0, 1), 550, 1.1], "up_right": ["Raley rechts", Vector3(0, 0, -1), 550, 1.1], "down_left": ["Mobe links", Vector3(1, 1, 0), 750, 1.35], "down_right": ["Mobe rechts", Vector3(1, -1, 0), 750, 1.35]}},
	"band": {"name": "Trekkerband", "info": "Je ligt op je buik en houdt je vast. Hij glijdt lang door en stuitert op elke golf.", "wide": 0.92, "carve": 0.62, "answer": 1.6, "hop": 2.6, "pop": 5.0, "land": 0.5, "time": 0.60,
		"tricks": {"left": ["Rondje links", Vector3(0, 1, 0), 150, 1.0], "right": ["Rondje rechts", Vector3(0, -1, 0), 150, 1.0], "up": ["Superman", Vector3(0.0, 0, 0), 200, 1.0], "down": ["Losse handen", Vector3(0.0, 0, 0), 200, 1.0], "up_left": ["Pannenkoek links", Vector3(0, 0, 1), 350, 1.2], "up_right": ["Pannenkoek rechts", Vector3(0, 0, -1), 350, 1.2], "down_left": ["Koprol", Vector3(1, 0, 0), 400, 1.3], "down_right": ["Koprol achterover", Vector3(-1, 0, 0), 400, 1.3]}},
}

## Flat on the water, between two jumps: small things that keep your combo going. [name, points, seconds]
const SKIMS := {"left": ["Platte draai links", 80, 0.85], "right": ["Platte draai rechts", 80, 0.85], "up": ["Eén hand los", 60, 1.0], "down": ["Achterstevoren", 120, 1.9]}

var board: Dictionary = BOARDS.plank
var tricks: Dictionary:
	get: return board.tricks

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
var on_land := false
var in_reeds := false
var immune := 0.0
var air_time := 0.0

## The boat in front.
var tow_at := 0.0
## Where on the lap it begins, in metres.
var from := 0.0
var tow_pos := Vector2.ZERO
var tow_yaw := 0.0
var tow_speed := 0.0
var angle := 0.0
var swing := 0.0
## How far the board is on its edge; follows the thumb with some weight.
var edge := 0.0
## How well the last jump was timed on the wake, 0 to 1.
var timing := 0.0
## What you are doing on the water, and how far along, 0 to 1.
var skim := ""
var skim_t := 0.0
var _skims: Array = []
var _since_ground := 0.0
var _since_slope := 9.0
var _last_surface := 0.0


func place(_p := Vector2.ZERO, _heading := Vector2.ZERO, start_speed := 0.0) -> void:
	tow_at = from
	tow_speed = start_speed
	angle = 0.0
	swing = 0.0
	edge = 0.0
	steer = 0.0
	flow = 0.0
	vy = 0.0
	no_tricks()
	skim = ""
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
	timing = 0.0
	if launched:
		# Best right on the crest, and the harder you come across it the more it gives.
		timing = 1.0 - smoothstep(0.25, 1.5, absf(absf(sin(angle)) * ROPE - crest()))
		if Map.ramp(pos) > 0.0: timing = 1.0
		vy = minf(maxf(vy, 0.0), FLAT) + board.pop * (0.80 + 0.45 * timing) + 1.5 * clampf(absf(swing) * ROPE / 10.0, 0.0, 1.0)
		if timing > 0.75:
			flow = minf(1.0, flow + 0.05)
			event.emit("Perfecte afzet", 60)
	else: vy = maxf(vy, 0.0) + board.hop
	y += 0.02
	_since_ground = 1.0
	return true


func do_trick(which: String) -> bool:
	if airborne: return super(which)
	if skim != "" or immune > 0.0 or _since_ground > 0.12 or not SKIMS.has(which): return false
	skim = which
	skim_t = 0.0
	return true


## How far round you are on the water.
func skim_yaw() -> float:
	match skim:
		"left": return TAU * smoothstep(0.0, 1.0, skim_t)
		"right": return -TAU * smoothstep(0.0, 1.0, skim_t)
		"down": return PI * smoothstep(0.0, 0.24, skim_t) * (1.0 - smoothstep(0.76, 1.0, skim_t))
	return 0.0


func _skim(dt: float) -> void:
	if skim == "": return
	# A jump or a fall comes in between: then it was nothing.
	if airborne or immune > 0.0:
		skim = ""
		return
	skim_t += dt / SKIMS[skim][2]
	if skim_t < 1.0: return
	var q: Array = SKIMS[skim]
	_skims.append(skim)
	if _skims.size() > 5: _skims.pop_front()
	skim = ""
	flow = minf(1.0, flow + 0.03)
	event.emit(q[0], maxi(10, int(q[1] * WORN[mini(_skims.count(_skims[-1]) - 1, 3)] / 10.0) * 10))


func trick_book() -> Dictionary: return board.tricks
func _air_left() -> float: return (vy + sqrt(maxf(0.0, vy * vy + 2.0 * Boat.GRAVITY * maxf(y, 0.0)))) / Boat.GRAVITY
func trick_time() -> float: return board.time
func needed() -> float: return board.land


func crash(reason: String) -> void:
	if immune > 0.0:
		return
	immune = 1.6
	skim = ""
	flow = 0.0
	tow_speed *= 0.45
	swing = 0.0
	no_tricks()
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
		var want := clampf((board.wide * edge - angle) * 1.5, -board.carve, board.carve)
		if absf(steer) < 0.05:
			want = clampf(-angle * 0.35, -0.10, 0.10)
		if brake:
			want *= 0.4
		swing = lerpf(swing, want, 1.0 - exp(-board.answer * dt))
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
		# The wake alone only gives you a flat little hop. A real ramp throws you.
		vy = rise if Map.ramp(pos) > 0.0 else minf(rise, FLAT)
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
	_turn_on(dt)
	_skim(dt)


func _land() -> void:
	if not _touch_down(needed()):
		crash("Plons!")
		return
	if launched and air_time > 0.4:
		flow = minf(1.0, flow + 0.06 + 0.10 * tricks_in_air)
		if tricks_in_air == 0:
			event.emit("Lekker sprongetje", 50)
	landed.emit(air_time)
	tricks_in_air = 0
	launched = false
