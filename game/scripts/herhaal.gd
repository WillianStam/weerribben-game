extends RefCounted
## Your best jump behind the boat once more, slowly and from the side, before the points come. Every picture of the last
## seconds is kept; the best jump of the run is cut out of it.

const Boat = preload("res://scripts/boat.gd")
const Look = preload("res://scripts/look.gd")
const WHAT := ["pos", "y", "vy", "yaw", "vel_yaw", "trick", "trick_t", "tow_pos", "tow_yaw", "tow_speed", "edge", "angle", "steer", "slip", "airborne", "speed", "skim", "skim_t", "time", "immune"]
const ANGLES := ["yaw", "vel_yaw", "tow_yaw"]
const KEEP := 260            # pictures, a bit over four seconds
const BEFORE := 34           # what you see before the jump and after it
const AFTER := 30
const SLOW := 0.38

var on := false
var worth := 0.0
var name_ := ""
var _roll: Array = []
var _clip: Array = []
var _up := -1                # where in the roll the jump began
var _left := -1              # pictures still wanted after the landing
var _best_now := 0.0
var _said: Array = []
var _points := 0
var _at := 0.0
var _keep: Array = []
var _after: Callable
var _air := [0, 0]
## Which side the camera stands: where you come down.
var _side := 1.0
var _jump := [0, 0]


func clear() -> void:
	on = false
	worth = 0.0
	name_ = ""
	_roll = []
	_clip = []
	_up = -1
	_left = -1
	_said = []
	_points = 0


## Called after every step on the board.
func record(boat) -> void:
	_roll.append(WHAT.map(func(k): return boat.get(k)))
	if boat.airborne and _up < 0:
		_up = _roll.size() - 1
		_said = []
		_points = 0
	if _roll.size() > KEEP and _left < 0:
		_roll.pop_front()
		if _up > 0: _up -= 1
	if boat.immune > 0.0: _up = -1 if _left < 0 else _up
	if _left > 0:
		_left -= 1
		if _left == 0 or boat.airborne or boat.immune > 0.0: _cut()


func note(kind: String, points: int, is_trick: bool) -> void:
	if _up < 0 or _left >= 0: return
	_points += points
	if is_trick and not ": " in kind: _said.append(kind)


## Back on the water, on your feet.
func landed(air: float) -> void:
	if _up < 0 or _left >= 0: return
	var value := _points + air * 60.0
	if _said.is_empty() or value <= worth:
		_up = -1
		return
	_best_now = value
	_jump = [_up, _roll.size()]
	_left = AFTER


func _cut() -> void:
	var from := maxi(0, _jump[0] - BEFORE)
	_clip = _roll.slice(from)
	_air = [_jump[0] - from, _jump[1] - from]
	worth = _best_now
	name_ = " + ".join(_said) if _said.size() < 3 else "%s en nog %d" % [_said[0], _said.size() - 1]
	_left = -1
	_up = -1
	_roll = _roll.slice(-20)


func ready() -> bool: return _clip.size() > 40


func begin(boat, after: Callable) -> void:
	on = true
	_at = 0.0
	_after = after
	_keep = WHAT.map(func(k): return boat.get(k))
	_side = 1.0 if _clip[mini(_air[1], _clip.size() - 1)][WHAT.find("angle")] > 0.0 else -1.0


## A tap, or it is over.
func done(boat) -> void:
	if not on: return
	on = false
	for i in WHAT.size(): boat.set(WHAT[i], _keep[i])
	_after.call()


func step(dt: float, boat) -> void:
	# Slow in the air, at the normal pace towards it and away from it.
	var up := smoothstep(_air[0] - 8.0, _air[0] + 4.0, _at) * (1.0 - smoothstep(_air[1] - 2.0, _air[1] + 8.0, _at))
	_at += minf(dt, 0.05) * 60.0 * lerpf(0.9, SLOW, up)
	if _at >= _clip.size() - 1.01:
		done(boat)
		return
	var i := int(_at)
	var k := _at - i
	var a: Array = _clip[i]
	var b: Array = _clip[i + 1]
	for n in WHAT.size():
		var key: String = WHAT[n]
		var v = a[n]
		if key in ANGLES: v = lerp_angle(a[n], b[n], k)
		elif v is float and (not key in ["trick_t", "skim_t"] or b[n] > a[n]): v = lerpf(a[n], b[n], k)
		elif v is Vector2: v = a[n].lerp(b[n], k)
		boat.set(key, v)


## Beside you, a little ahead, and slowly walking round.
func view(cam: Camera3D, boat, tall: bool) -> void:
	var here := Vector3(boat.pos.x, maxf(boat.y, 0.0) * 0.75 + 0.8, boat.pos.y)
	var far := (4.4 + 0.5 * maxf(boat.y, 0.0)) * (1.5 if tall else 1.0)
	var a: float = boat.tow_yaw + PI + _side * lerpf(1.35, 0.65, _at / _clip.size())
	cam.fov = 48.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.position = here + Vector3(sin(a), 0, cos(a)) * far + Vector3(0, 0.35, 0)
	cam.position.y = maxf(cam.position.y, 0.9)
	cam.look_at(here)
