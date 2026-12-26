extends Node3D
## Things to slide over behind the boat, in the gaps of the lap where no slalom lies and no double wave comes. Two side by
## side: an easy one on the left and one with a hill in it on the right. You ride up onto it by yourself; swipe on top of it
## and the trick counts double.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const OUT := 3.7           # metres from the middle of the lap
const WIDE := 0.95         # so far beside the middle you are still on it
## model, what you slid over, length, and the points per metre
const KINDS := {
	"pijp": ["de pijp", 27.0, 14],
	"tafels": ["de picknicktafels", 24.4, 15],
	"caravan": ["het dak van de caravan", 17.0, 22],
	"boog": ["de regenboog", 23.0, 20],
}
const PAIRS := [["pijp", "boog"], ["tafels", "caravan"]]

var on := false
## [place of the middle, direction, kind]
var rails: Array = []


## How high it is, s metres from its beginning. The same lines as in make_models.py.
static func high(kind: String, s: float) -> float:
	var l: float = KINDS[kind][1]
	if s < 0.0 or s > l: return 0.0
	match kind:
		"pijp": return 0.72 * smoothstep(-1.2, 4.0, s)
		"tafels": return 0.80 * clampf(s / 3.4, 0.0, 1.0)
		"caravan": return 1.75 * smoothstep(-1.0, 5.2, s) - 1.35 * smoothstep(11.5, 17.5, s)
	return 0.10 + 1.75 * sin(PI * clampf(s / l, 0.0, 1.0))


func setup(spots: Array) -> void:
	for k in spots.size():
		var g: Dictionary = spots[k]
		var side: Vector2 = g.d.orthogonal()
		for j in 2:
			var kind: String = PAIRS[k % 2][j]
			var r := [g.p + side * OUT * (-1.0 if j == 0 else 1.0), g.d, kind]
			rails.append(r)
			var n: Node3D = load("res://models/glij_%s.glb" % kind).instantiate()
			n.position = Vector3(r[0].x, 0, r[0].y)
			n.rotation.y = atan2(-r[1].x, -r[1].y)
			add_child(n)
			World._until(n, 230.0)
	show_up(false)


func show_up(yes: bool) -> void:
	on = yes and not rails.is_empty()
	visible = on


## What lies under p: [height, sideways off the middle, kind], or nothing.
func under(p: Vector2, room := WIDE) -> Array:
	if not on: return []
	for r in rails:
		var to: Vector2 = p - r[0]
		if to.length_squared() > 230.0: continue
		var l: float = KINDS[r[2]][1]
		var s: float = to.dot(r[1]) + l * 0.5
		var off: float = to.cross(r[1])
		if s >= 0.0 and s <= l and absf(off) < room: return [high(r[2], s), off, r[2]]
	return []


## Just in front of one: how far sideways it still is, or nothing.
func ahead(p: Vector2) -> Array:
	if not on: return []
	for r in rails:
		var to: Vector2 = p - r[0]
		var s: float = to.dot(r[1]) + KINDS[r[2]][1] * 0.5
		var off: float = to.cross(r[1])
		if s < 0.0 and s > -16.0 and absf(off) < 2.3: return [off]
	return []


func dots(me: Vector2) -> Array:
	return rails.filter(func(r): return r[0].distance_to(me) < 150.0).map(func(r): return [r[0], Color(0.25, 0.85, 0.80), 3.5]) if on else []
