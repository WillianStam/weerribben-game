extends RefCounted
## The map as pure functions: the visuals and the boat physics both read these.

const MIN := Vector2(-190, -350)
const MAX := Vector2(90, 70)
const ROAD_Z := -140.0
const LAKE := Vector2(0, -250)
const LAKE_R := 70.0
const HALF_WIDTH := 7.0

## Centre line of the canals, x/z. Together with the lake they form one lap.
const CANALS := [
	[Vector2(0, 20), Vector2(0, -190)],
	[Vector2(-55, -250), Vector2(-120, -200)],
	[Vector2(-120, -200), Vector2(-120, -40)],
	[Vector2(-120, -40), Vector2(-60, 20)],
	[Vector2(-60, 20), Vector2(0, 20)],
]
## Overturned boats: centre, direction of travel, length, width, height.
const RAMPS := [
	{"p": Vector2(2, -95), "d": Vector2(0, -1), "l": 6.0, "w": 3.0, "h": 1.8},
	{"p": Vector2(0, -235), "d": Vector2(0, -1), "l": 6.0, "w": 3.0, "h": 1.8},
	{"p": Vector2(-28, -262), "d": Vector2(-1, 0), "l": 6.0, "w": 3.0, "h": 1.8},
	{"p": Vector2(-118, -105), "d": Vector2(0, 1), "l": 6.0, "w": 3.0, "h": 1.8},
]
## Fallen trees lying across a north-south canal.
const LOGS := [Vector2(0, -60), Vector2(-120, -75)]
const LOG_HALF := 8.0
const LOG_TOP := 0.7
## Race gates in order. The first one, between the fyke poles, is start and finish.
const GATES := [
	Vector2(0, -20), Vector2(0, -175), Vector2(-10, -262),
	Vector2(-88, -225), Vector2(-120, -160), Vector2(-120, -50), Vector2(-60, 20), Vector2(-6, 19),
]
const GATE_R := 9.0


## Farmhouses: x, z. The canal side is towards x = 0.
const HOUSES := [
	Vector2(-19, -12), Vector2(19, -4), Vector2(-19, -33), Vector2(20, -29), Vector2(-20, -54),
	Vector2(19, -51), Vector2(-19, -82), Vector2(20, -76), Vector2(-20, -112), Vector2(19, -106),
]
const HOUSE_R := 6.2
## Reed beds in open water: x, z, radius. You can sail straight through them.
const BEDS := [
	Vector3(4.7, -38, 3.6), Vector3(-34, -222, 12), Vector3(30, -238, 14), Vector3(24, -284, 13),
	Vector3(-30, -296, 12), Vector3(-90, -8, 7), Vector3(-122, -135, 4.5),
]


static func reeds(p: Vector2, d: float) -> bool:
	if absf(p.y - ROAD_Z) < 10.0:
		return false
	for b in BEDS:
		if p.distance_squared_to(Vector2(b.x, b.y)) < b.z * b.z:
			return d < 1.0
	return d > -2.6 and d < 1.2 and sin(p.x * 0.13 + p.y * 0.21) + sin(p.y * 0.09 - p.x * 0.17) > -0.45


static func water_distance(p: Vector2) -> float:
	var d := p.distance_to(LAKE) - LAKE_R
	for c in CANALS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, c[0], c[1])) - HALF_WIDTH)
	return d


static func ground(p: Vector2) -> float:
	var d := water_distance(p)
	var h := 0.4 * smoothstep(0.0, 5.0, d) if d > 0.0 else maxf(-1.5, d * 0.75)
	var road := 1.6 * clampf((8.5 - absf(p.y - ROAD_Z)) / 6.0, 0.0, 1.0)
	return maxf(h, road) if road > 0.0 else h


static func wave(p: Vector2, t: float) -> float:
	return 0.10 * sin(p.x * 0.35 + t * 1.3) + 0.08 * sin(p.y * 0.45 - t * 1.7 + p.x * 0.1)


static func ramp(p: Vector2) -> float:
	for r in RAMPS:
		var rel: Vector2 = p - r.p
		var along: float = rel.dot(r.d) + r.l * 0.5
		if along >= 0.0 and along <= r.l and absf(rel.cross(r.d)) < r.w * 0.5:
			return r.h * along / r.l
	return -10.0
