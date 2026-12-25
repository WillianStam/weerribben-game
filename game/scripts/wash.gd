extends RefCounted
## The wave behind the boat: two crests that run outwards. The faster you go and the more the boat lies over, the higher.
## The same sums as in the shader WAKE of world.gd, so that what you see is what hits you.

const COUNT := 44
const SPACE := 1.6       # metres between two points of the trail
const LIVES := 3.6       # seconds


## How high the crest is right behind the boat.
static func power(boat) -> float:
	var tilt := minf(absf(boat.slip), 0.9) * 0.9 + absf(boat.steer) * 0.45
	return boat.type.wake * 1.2 * smoothstep(5.0, 25.0, boat.speed) * (1.0 + tilt)


## Metres from the middle to the crest after so many seconds.
static func crest(age: float) -> float:
	return 0.9 + 1.9 * age


## The highest wave at a place right now, or nothing.
static func at(p: Vector2, trail: Array[Vector4], time: float) -> float:
	var most := 0.0
	for i in range(1, trail.size()):
		var q := trail[i]
		var age := time - q.z
		if age > LIVES: break
		var far := p.distance_to(Vector2(q.x, q.y))
		if absf(far - crest(age)) < 1.1: most = maxf(most, q.w * exp(-age / 3.5))
	return most
