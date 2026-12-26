extends RefCounted
## Your best jump behind the boat once more, slowly and from the side, before the points come. Every picture of the last
## seconds is kept; the best jump of the run is cut out of it.

const Boat = preload("res://scripts/boat.gd")
const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Rider = preload("res://scripts/rider.gd")
const BOAT := ["pos", "y", "vy", "yaw", "vel_yaw", "trick", "trick_t", "steer", "slip", "airborne", "speed", "small", "small_t", "time", "immune", "on_land"]
const WHAT := ["pos", "y", "vy", "yaw", "vel_yaw", "trick", "trick_t", "tow_pos", "tow_yaw", "tow_speed", "edge", "angle", "steer", "slip", "airborne", "speed", "skim", "skim_t", "small", "small_t", "time", "immune"]
const ANGLES := ["yaw", "vel_yaw", "tow_yaw"]
const KEEP := 330            # pictures, five and a half seconds
const BEFORE := 34           # what you see before the jump and after it
const AFTER := 30
const LEAD := 110            # the film begins earlier: you see somebody coming
const HOLD := 1.5            # seconds of the last picture, with the name of the game
const SLOW := 0.38

var on := false
## What is kept of every picture: behind the boat, or at the helm.
var what: Array = WHAT
var helm := false
## Where somebody stands on the bank with a phone while you jump with the boat.
var _stand := Vector2.ZERO
## A film to send round: first from the boat, like a friend with a phone, then slowly from the side, then the name.
var film := false
enum {SIDE, PHONE, END}
var shot := SIDE
var _hold := 0.0
var _in := 0                 # where the slow part begins in the clip
var _aim := Vector3.INF
var _told := 0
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
	film = false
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
	if helm != not boat is Rider:
		clear()
		helm = not helm
		what = BOAT if helm else WHAT
	_roll.append(what.map(func(k): return boat.get(k)))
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
	if (is_trick or helm and kind.begins_with("Over ")) and not ": " in kind and _said.size() < 6: _said.append(kind)


## Back on the water, on your feet.
func landed(air: float) -> void:
	if _up < 0 or _left >= 0: return
	var value := _points + air * 60.0
	if helm and _said.is_empty() and air > 0.9: _said.append("Een flinke sprong")
	if _said.is_empty() or value <= worth or helm and air < 0.55:
		_up = -1
		return
	_best_now = value
	_jump = [_up, _roll.size()]
	_left = AFTER


func _cut() -> void:
	var from := maxi(0, _jump[0] - LEAD)
	_in = maxi(0, _jump[0] - BEFORE - from)
	_clip = _roll.slice(from)
	_air = [_jump[0] - from, _jump[1] - from]
	worth = _best_now
	name_ = " + ".join(_said) if _said.size() < 3 else "%s en nog %d" % [_said[0], _said.size() - 1]
	_left = -1
	_up = -1
	_roll = _roll.slice(-20)


## How high it went, as words.
func high() -> String:
	var top := 0.0
	for q in _clip.slice(_in): top = maxf(top, q[1])
	return ("  %.1f m hoog" % top).replace(".", ",") if top >= 1.0 else ""


func ready() -> bool: return _clip.size() > 40


func begin(boat, after: Callable, as_film := false) -> void:
	on = true
	film = as_film
	shot = PHONE if film else SIDE
	_snapped = film
	_hold = 0.0
	_told = 0
	_aim = Vector3.INF
	_at = 0.0 if film else float(_in)
	_after = after
	_keep = what.map(func(k): return boat.get(k))
	if helm:
		_side = 1.0
		_stand = _bank()
	else: _side = 1.0 if _clip[mini(_air[1], _clip.size() - 1)][WHAT.find("angle")] > 0.0 else -1.0
	# In a village there is a house or a tree on that side sometimes: then from the other one.
	if (helm or not Map.home()) and _in_the_way(_side) > _in_the_way(-_side): _side = -_side


## How far along the slow part is.
func _part(i: float) -> float: return clampf((i - _in) / maxf(_clip.size() - _in, 1.0), 0.0, 1.0)


## Leaving the water and coming down, each once per shot: for the sound.
func moment() -> String:
	if not on or shot == END or _told > 1 or _at < _air[_told]: return ""
	_told += 1
	return "up" if _told == 1 else "down"


## How many pictures of the clip something stands between the camera and you.
func _in_the_way(side: float) -> int:
	var n := 0
	for i in range(_in, _clip.size(), 6):
		var a: float = _clip[i][what.find("vel_yaw" if helm else "tow_yaw")] + PI + side * lerpf(1.35, 0.65, _part(i))
		var me: Vector2 = _clip[i][0]
		for far: float in [3.0, 5.0, 7.0, 9.0] if helm else [2.2, 3.6, 5.0]:
			if _shut(me + Vector2(sin(a), cos(a)) * far):
				n += 1
				break
	return n


## A house, a tree, reeds or a bridge: nothing you can film through.
func _shut(p: Vector2) -> bool:
	if Map.near(p, "house").any(func(h):
		var rel := p - Vector2(h[0], h[1])
		var u := Vector2(sin(h[2]), cos(h[2]))
		return absf(rel.dot(u)) < h[4] * 0.5 + 0.8 and absf(rel.cross(u)) < h[3] * 0.5 + 0.8): return true
	for x in [-1.5, 1.5]:
		for z in [-1.5, 1.5]:
			for t in Rider.trees_at(p + Vector2(x, z)):
				if t.distance_to(p) < 1.6: return true
	return Map.reeds(p) or not Map.bridge_at(p).is_empty()


## The place to stand while the boat comes past: beside where it comes down, with a clear view of the whole jump.
func _bank() -> Vector2:
	var land: Array = _clip[mini(_air[1], _clip.size() - 1)]
	var yaw: float = land[what.find("vel_yaw")]
	var f := Vector2(-sin(yaw), -cos(yaw))
	var best: Vector2 = land[0] + Vector2(-f.y, f.x) * 6.0
	var least := 999
	for far: float in [9.0, 7.0, 12.0, 5.5]:
		for side: float in [1.0, -1.0]:
			for on_: float in [7.0, 12.0, 2.0]:
				var p: Vector2 = land[0] + f * on_ + Vector2(-f.y, f.x) * side * far
				var n := 40 if _shut(p) else 0
				for i in range(0, _clip.size(), 12):
					var d: Vector2 = _clip[i][0] - p
					if d.length() < 3.6: n += 30
					for k in range(1, 5):
						if _shut(p + d * k / 5.0): n += 1
				if n < least:
					least = n
					best = p
	return best


## A tap, or it is over.
func done(boat) -> void:
	if not on: return
	on = false
	for i in what.size(): boat.set(what[i], _keep[i])
	_after.call()


func step(dt: float, boat) -> void:
	if shot == END:
		_hold += dt
		if _hold >= HOLD: done(boat)
		return
	# Slow in the air, at the normal pace towards it and away from it.
	var up := smoothstep(_air[0] - 8.0, _air[0] + 4.0, _at) * (1.0 - smoothstep(_air[1] - 2.0, _air[1] + 8.0, _at))
	_at += minf(dt, 0.05) * 60.0 * (1.0 if shot == PHONE else lerpf(0.9, SLOW, up))
	if _at >= _clip.size() - 1.01:
		if not film:
			done(boat)
			return
		_told = 0
		if shot == PHONE:
			shot = SIDE
			_at = _in
		else:
			shot = END
			return
	var i := int(_at)
	var k := _at - i
	var a: Array = _clip[i]
	var b: Array = _clip[i + 1]
	for n in what.size():
		var key: String = what[n]
		var v = a[n]
		if key in ANGLES: v = lerp_angle(a[n], b[n], k)
		elif v is float and (not key in ["trick_t", "skim_t", "small_t"] or b[n] > a[n]): v = lerpf(a[n], b[n], k)
		elif v is Vector2: v = a[n].lerp(b[n], k)
		boat.set(key, v)


## Once, about halfway through the air.
var _snapped := false
func halfway() -> bool:
	if _snapped or _at < lerpf(_air[0], _air[1], 0.45): return false
	_snapped = true
	return true


var eye_on := Vector3.ZERO
## Beside you, a little ahead, and slowly walking round.
func view(cam: Camera3D, boat, tall: bool) -> void:
	if shot == PHONE:
		_phone(cam, boat, tall)
		return
	var here := Vector3(boat.pos.x, maxf(boat.y, 0.0) * 0.75 + 0.8, boat.pos.y)
	var far := (4.4 + 0.5 * maxf(boat.y, 0.0)) * (1.5 if tall else 1.0)
	if helm:
		here.y = maxf(boat.y, 0.0) * 0.85 + 0.9
		far = (8.2 + 0.5 * maxf(boat.y, 0.0)) * (1.45 if tall else 1.0)
	var a: float = (boat.vel_yaw if helm else boat.tow_yaw) + PI + _side * lerpf(1.35, 0.65, _part(_at))
	cam.fov = 48.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.position = here + Vector3(sin(a), 0, cos(a)) * far + Vector3(0, 0.35, 0)
	cam.position.y = maxf(cam.position.y, 0.9)
	eye_on = here
	cam.look_at(here)


## Standing at the back of the tow boat with a phone: a bit late, a bit shaky, and it zooms in when you go up.
func _phone(cam: Camera3D, boat, tall: bool) -> void:
	var at := _stand
	if not helm: at = boat.tow_pos - Vector2(-sin(boat.tow_yaw), -cos(boat.tow_yaw)) * 2.5
	var me := Vector3(boat.pos.x, maxf(boat.y, 0.0) + 0.75, boat.pos.y)
	if _aim == Vector3.INF: _aim = me
	_aim = _aim.lerp(me, 0.22)
	var t := _at / 60.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.position = Vector3(at.x, 1.95 + 0.05 * sin(t * 7.0), at.y)
	cam.fov = lerpf(33.0, 25.0, smoothstep(0.0, 1.0, _at / maxf(_air[0], 1.0))) * (1.5 if tall else 1.0)
	if helm:
		# Zooming along: far away it is small, close by it fills the screen.
		var gap := cam.position.distance_to(_aim)
		cam.fov = clampf(rad_to_deg(2.0 * atan(3.4 / maxf(gap, 1.0))) * (1.7 if tall else 1.0), 16.0, 74.0)
	eye_on = _aim
	cam.look_at(_aim + Vector3(0.10 * sin(t * 3.1), 0.12 * sin(t * 4.3 + 1.0), 0.10 * sin(t * 2.3 + 2.0)))
	cam.rotate_object_local(Vector3.BACK, 0.025 * sin(t * 1.9))
