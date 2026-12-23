extends Node3D
## Siem's paint shop: a roof over the water beside the lap. Sail through it unseen during a chase and you come out
## in another colour, with two stars less.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
## Where on the lap, on which side, how far from the middle.
const PLACES := [[38, 1.0, 4.4], [126, -1.0, 3.6], [380, -1.0, 3.6], [652, 1.0, 4.4]]
const REST := 45.0       # seconds before the same one works again

signal painted
signal watched

var spots: Array = []    # {pos, d, node, rest, light}
var _told := 0.0


func setup() -> void:
	var file := load("res://models/spuiterij.glb")
	for q in PLACES:
		var d: Vector2 = (Map.route[q[0] + 2] - Map.route[q[0] - 2]).normalized()
		var p: Vector2 = Map.route[q[0]] + Vector2(-d.y, d.x) * q[1] * q[2]
		var n: Node3D = file.instantiate()
		add_child(n)
		n.position = Vector3(p.x, 0, p.y)
		n.rotation.y = atan2(-d.x, -d.y)
		for way in [0.0, PI]:
			var word := Label3D.new()
			word.text = "SIEMS SPUITERIJ"
			word.font = preload("res://scripts/look.gd").big()
			word.font_size = 72
			word.outline_size = 0
			word.pixel_size = 0.0062
			word.modulate = Color(1.0, 0.94, 0.80)
			word.double_sided = false
			word.position = Vector3(0, 3.27, 0) + Vector3(0, 0, 4.18).rotated(Vector3.UP, way)
			word.rotation.y = way
			n.add_child(word)
		var glow := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(4.4, 7.6)
		glow.mesh = flat
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.55, 0.20, 0.42)
		glow.material_override = m
		glow.position.y = 0.32
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(glow)
		spots.append({"pos": p, "d": d, "node": n, "rest": 0.0, "glow": glow})
	visible = false


func reset() -> void:
	for s in spots: s.rest = 0.0
	_told = 0.0


## seen: somebody of the police is close enough to watch.
func step(dt: float, boat, seen: bool) -> void:
	_told = maxf(0.0, _told - dt)
	for s in spots:
		s.rest = maxf(0.0, s.rest - dt)
		var rel: Vector2 = boat.pos - s.pos
		if s.rest > 0.0 or boat.y > 1.6 or absf(rel.dot(s.d)) > 2.5 or absf(rel.cross(s.d)) > 2.1: continue
		if seen:
			if _told <= 0.0: watched.emit()
			_told = 4.0
			continue
		s.rest = REST
		painted.emit()


func update(t: float, me: Vector2) -> void:
	for s in spots:
		s.node.visible = me.distance_squared_to(s.pos) < 48000.0
		s.glow.visible = s.rest <= 0.0
		if s.glow.visible: s.glow.material_override.albedo_color = Color.from_hsv(fmod(t * 0.13, 1.0), 0.75, 0.13 + 0.05 * sin(t * 4.0))


## The nearest one that is ready for use, for the little map.
func open(me: Vector2) -> Array:
	var out := []
	var least := INF
	for s in spots:
		if s.rest <= 0.0 and me.distance_to(s.pos) < least:
			least = me.distance_to(s.pos)
			out = [s.pos]
	return out
