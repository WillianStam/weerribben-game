extends RefCounted
## Thumbs on glass. Where a thumb rests decides the turn: halfway up is gentle, low is sharp.
## Both thumbs put down together is a jump; a second thumb added later brakes.

signal jump
signal swipe(which: String)

const TOGETHER := 0.2
const BRAKE_AFTER := 0.3
const SWIPE := 55.0
const GENTLE := 0.3

var size := Vector2(1280, 720)
var touches := {}
var power := 1.0


## Left is negative. Between -1 and 1.
static func strength(p: Vector2, view: Vector2) -> float:
	var x := p.x / view.x - 0.5
	return signf(x) * smoothstep(0.02, 0.09, absf(x)) * lerpf(GENTLE, 1.0, smoothstep(0.52, 0.84, p.y / view.y))


func clear() -> void:
	touches.clear()


func press(id: int, p: Vector2) -> void:
	var now := {"pos": p, "flick": p, "t": 0.0, "pair": false}
	for f in touches.values():
		if not f.pair and f.t < TOGETHER and (f.pos.x < size.x * 0.5) != (p.x < size.x * 0.5):
			f.pair = true
			now.pair = true
	touches[id] = now
	if now.pair:
		jump.emit()


func move(id: int, p: Vector2, in_air: bool) -> void:
	if not touches.has(id):
		return
	var f: Dictionary = touches[id]
	f.pos = p
	var d: Vector2 = p - f.flick
	if in_air and d.length() > SWIPE:
		f.flick = p
		swipe.emit(("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up"))


func release(id: int) -> void:
	touches.erase(id)


## Returns [steer, brake].
func read(dt: float) -> Array:
	var steer := 0.0
	var left := false
	var right := false
	for f in touches.values():
		f.t += dt
		# The flick origin trails the thumb: slow sliding never counts as a swipe.
		f.flick = f.flick.lerp(f.pos, 1.0 - exp(-5.0 * dt))
		steer += strength(f.pos, size) * power
		if f.t > BRAKE_AFTER and not f.pair:
			left = left or f.pos.x < size.x * 0.5
			right = right or f.pos.x >= size.x * 0.5
	return [clampf(steer, -1.0, 1.0), left and right]
