extends Node3D
## What really stands there according to the open map: street names, small windmills, mooring posts and the playground.
## The places come from mapdata/real.py.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Look = preload("res://scripts/look.gd")

var mills: Array = []      # {node, at, speed}
var signs: Array = []
var _wind := 0.0


func setup() -> void:
	var post := World.material(Color(0.62, 0.64, 0.66))
	var blue := World.material(Color(0.05, 0.16, 0.46))
	var white := World.material(Color(0.93, 0.93, 0.92))
	var pole := World.material(Color(0.24, 0.18, 0.13))
	var played := false
	for q in Map.real:
		var p := Vector2(q[1], q[2])
		var at := Vector3(p.x, maxf(Map.ground(p), 0.15), p.y)
		match q[0]:
			"straat":
				var n := Node3D.new()
				add_child(n)
				n.position = at
				n.rotation.y = q[3]
				var font := Look.big()
				var wide := font.get_string_size(tr(q[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * 0.0062 + 0.30
				World.add(n, World.cyl(0.045, 2.5, 0.045), post, Vector3(-wide * 0.5 + 0.08, 1.25, 0))
				World.add(n, World.cyl(0.045, 2.5, 0.045), post, Vector3(wide * 0.5 - 0.08, 1.25, 0))
				World.add(n, World.box(wide + 0.06, 0.50, 0.03), white, Vector3(0, 2.28, 0))
				World.add(n, World.box(wide, 0.44, 0.05), blue, Vector3(0, 2.28, 0))
				World.melt(n)
				for s in [1.0, -1.0]:
					var w := Label3D.new()
					w.text = q[4]
					w.font = font
					w.font_size = 48
					w.outline_size = 0
					w.pixel_size = 0.0062
					w.double_sided = false
					w.position = Vector3(0, 2.28, 0.032 * s)
					w.rotation.y = 0.0 if s > 0 else PI
					w.visibility_range_end = 70.0
					n.add_child(w)
				_far(n, 110.0)
				signs.append(n)
			"molentje":
				var n: Node3D = load("res://models/weidemolen.glb").instantiate()
				add_child(n)
				n.position = at
				n.rotation.y = 0.75 + 0.3 * sin(p.x)
				World.rough(n)
				_far(n, 260.0)
				var s := n.find_child("sails*", true, false) as Node3D
				if s: mills.append({"node": s, "at": p, "speed": 2.1 + 0.6 * sin(p.y)})
			"paal":
				_far(World.add(self, World.cyl(0.13, 2.4, 0.11), pole, Vector3(p.x, 0.5, p.y)), 120.0)
			"speel":
				# The map has five things within a few metres; the model is all of them together.
				if played: continue
				played = true
				var n: Node3D = load("res://models/speeltuin.glb").instantiate()
				add_child(n)
				World.rough(n)
				n.position = at
				_far(n, 140.0)


func _far(n: Node3D, metres: float) -> void:
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = metres
		if metres < 130.0: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update(dt: float, me: Vector2, windy: float) -> void:
	_wind += dt * (1.0 + windy)
	for m in mills:
		if m.at.distance_squared_to(me) < 70000.0: m.node.rotation.z = _wind * m.speed
