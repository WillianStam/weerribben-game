extends RefCounted
## Thumbs on glass. Where a thumb rests decides the turn: halfway up is gentle, low is sharp.
## Both thumbs put down together is a jump; a second thumb added later brakes.

signal jump
signal swipe(which: String)

const TOGETHER := 0.2
const BRAKE_AFTER := 0.3
const SWIPE := 55.0
## One stroke of the thumb is one swipe, however long it is. Lift the thumb or hold it still for a moment to swipe again.
const STILL := 0.10
## On the water a thumb also slides to steer: there a swipe has to be a long, quick one, and straight.
const FLAT := 115.0
const APART := 0.16      # two thumbs that swipe together count once
const GENTLE := 0.3

var size := Vector2(1280, 720)
var touches := {}
var power := 1.0
var _since := 9.0


## Left is negative. Between -1 and 1.
static func strength(p: Vector2, view: Vector2) -> float:
	var x := p.x / view.x - 0.5
	return signf(x) * smoothstep(0.02, 0.09, absf(x)) * lerpf(GENTLE, 1.0, smoothstep(0.52, 0.84, p.y / view.y))


func clear() -> void:
	touches.clear()


func press(id: int, p: Vector2) -> void:
	var now := {"pos": p, "flick": p, "t": 0.0, "pair": false, "used": false, "still": 0.0, "was": p}
	for f in touches.values():
		if not f.pair and f.t < TOGETHER and (f.pos.x < size.x * 0.5) != (p.x < size.x * 0.5):
			f.pair = true
			now.pair = true
	touches[id] = now
	if now.pair:
		jump.emit()


func move(id: int, p: Vector2, in_air: bool, flat := false) -> void:
	if not touches.has(id):
		return
	var f: Dictionary = touches[id]
	f.pos = p
	var d: Vector2 = p - f.flick
	if (in_air and d.length() > SWIPE or flat and d.length() > FLAT and not "_" in way(d)) and not f.used and _since > APART:
		f.used = true
		_since = 0.0
		swipe.emit(way(d))


## Eight ways: straight ones are a little wider than the slanting ones.
static func way(d: Vector2) -> String:
	var side := "right" if d.x > 0 else "left"
	var high := "down" if d.y > 0 else "up"
	var steep := absf(d.y) / maxf(absf(d.x), 0.001)
	if steep > 1.7: return high
	return side if steep < 0.6 else high + "_" + side


func release(id: int) -> void:
	touches.erase(id)


## Returns [steer, brake].
func read(dt: float) -> Array:
	var steer := 0.0
	var left := false
	var right := false
	_since += dt
	for f in touches.values():
		f.t += dt
		f.still = f.get("still", 0.0) + dt if f.pos.distance_to(f.get("was", f.pos)) < 4.0 else 0.0
		f.was = f.pos
		if f.used and f.still > STILL:
			f.used = false
			f.flick = f.pos
		# The flick origin trails the thumb: slow sliding never counts as a swipe.
		f.flick = f.flick.lerp(f.pos, 1.0 - exp(-5.0 * dt))
		steer += strength(f.pos, size) * power
		if f.t > BRAKE_AFTER and not f.pair:
			left = left or f.pos.x < size.x * 0.5
			right = right or f.pos.x >= size.x * 0.5
	return [clampf(steer, -1.0, 1.0), left and right]
