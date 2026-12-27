extends Node3D
## What you recognise the area by: tjaskers and a mill that turn, a lookout tower, and people fishing from the bank.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
## Which model, around which point of the lap, how far from the water at least and at most.
## The mills and tjaskers stand around Dwarsgracht and Giethoorn, not at Belt-Schutsloot.
const PLACES := {"belt": [["toren", 352, 5.0, 16.0]], "giethoorn": [["molen", 62, 11.0, 26.0], ["tjasker", 86, 4.0, 14.0], ["tjasker", 312, 4.0, 14.0], ["toren", 352, 5.0, 16.0], ["tjasker", 640, 4.0, 14.0], ["tjasker", 700, 4.0, 14.0], ["molen", 742, 11.0, 26.0], ["tjasker", 800, 4.0, 14.0]], "beulaker": [], "zwartsluis": [],
	"kalenberg": [["toren", 335, 5.0, 16.0], ["tjasker", 610, 4.0, 14.0], ["molen", 705, 11.0, 26.0], ["tjasker", 775, 4.0, 14.0]]}
const ANGLERS := 20       # somewhere else along the lap every time
signal chased(at: Vector3)
## For the map: place and picture.
var marks: Array = []
var mills: Array = []
var anglers: Array = []
var _wind := 0.0


func setup() -> void:
	for d in PLACES[Map.place]:
		var p := _spot(d[1], d[2], d[3], 4.0 if d[0] == "molen" else 2.2)
		if p == Vector2.INF: continue
		var n: Node3D = load("res://models/%s.glb" % d[0]).instantiate()
		add_child(n)
		World.rough(n)
		marks.append([p, "kijker" if d[0] == "toren" else "molen"])
		n.position = Vector3(p.x, maxf(Map.ground(p), 0.15), p.y)
		if d[0] == "tjasker": n.scale = Vector3.ONE * 1.35
		var to: Vector2 = Map.route[Map.nearest_route(p)] - p
		# The mills all stand in the same wind; the tower looks out over the water.
		n.rotation.y = 0.75 + 0.12 * sin(d[1]) if d[0] != "toren" else atan2(-to.x, -to.y)
		for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 420.0
		var s := n.find_child("sails*", true, false)
		if s: mills.append([s, 0.55 if d[0] == "molen" else 1.5, s.basis, Vector3(0, 0, -1) if d[0] == "molen" else Vector3(0, sin(0.654), -cos(0.654))])
	var n := Map.route.size()
	var from := randi() % n
	for i in ANGLERS:
		var p := _spot((from + int((i + randf_range(-0.35, 0.35)) * n / ANGLERS)) % n, 0.9, 1.7, 0.6)
		if p == Vector2.INF or anglers.any(func(a): return a.p.distance_to(p) < 9.0): continue
		var who := Person.new()
		add_child(who)
		who.wear(["fisher", "man", "tourist"][i % 3], {1: [Color(0.30, 0.36, 0.26), Color(0.62, 0.22, 0.16), Color(0.20, 0.34, 0.50)][i % 3], 2: Color(0.28, 0.27, 0.24), 4: [Color(0.62, 0.60, 0.57), Color(0.34, 0.20, 0.11), Color(0.60, 0.42, 0.20)][i % 3], 5: Color(0.70, 0.62, 0.42), 8: Color(0.82, 0.78, 0.68)}, i % 3 == 1, [], [7, 0, 5][i % 3])
		var to: Vector2 = -Map.to_bank(p)
		who.position = Vector3(p.x, maxf(Map.ground(p), 0.25), p.y)
		who.rotation.y = atan2(-to.x, -to.y)
		# A stool, a bucket, and a rod with a float.
		World.add(who, World.box(0.46, 0.06, 0.40), World.material(Color(0.20, 0.36, 0.24)), Vector3(0, 0.46, 0.10))
		for x in [-0.20, 0.20]:
			for lean in [-0.62, 0.62]: World.add(who, World.box(0.03, 0.54, 0.03), World.material(Color(0.55, 0.56, 0.57)), Vector3(x, 0.22, 0.10), Vector3(lean, 0, 0))
		World.add(who, World.cyl(0.13, 0.26, 0.16), World.material([Color(0.88, 0.30, 0.10), Color(0.16, 0.36, 0.60)][i % 2]), Vector3(0.55, 0.13, 0.0))
		var rod := World.add(who, World.cyl(0.020, 3.4, 0.007), World.material(Color(0.18, 0.13, 0.10)), Vector3(0.10, 1.62, -1.85), Vector3(-1.12, 0, 0))
		var float_ := World.add(who, World.cyl(0.05, 0.16, 0.02), World.material(Color(0.95, 0.16, 0.08)), Vector3(0.1, -0.1, -4.2))
		for m in who.find_children("*", "MeshInstance3D", true, false):
			m.visibility_range_end = 90.0
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anglers.append({"node": who, "p": p, "rod": rod, "float": float_, "cross": 0.0})
	print_verbose("herkenningspunten: %d molens, %d vissers" % [mills.size(), anglers.size()])


## Dry, open ground near a point of the lap, away from houses, roads and trees.
func _spot(i: int, least: float, most: float, room: float) -> Vector2:
	for step in 60:
		var at := posmod(i + (step + 1) / 2 * (1 if step % 2 else -1), Map.route.size())
		var d := (Map.route[(at + 2) % Map.route.size()] - Map.route[posmod(at - 2, Map.route.size())]).normalized()
		for side in [1.0, -1.0]:
			for f in range(6, 90):
				var p: Vector2 = Map.route[at] + Vector2(-d.y, d.x) * side * f * 0.5
				var w := Map.water_distance(p)
				if w > most + 4.0: break
				# Behind a house nobody sees it.
				var hidden := false
				for h in Map.near(p, "house"):
					if Vector2(h[0], h[1]).distance_to(p) < minf(h[3], h[4]) * 0.5 + 0.5: hidden = true
				if hidden: break
				if w < least or w > most or Map.road_distance(p) < room + (2.0 if room > 1.0 else 0.8) or Map.forest(p) > 0.2 or Map.cover(p, 0) > 0.3 or Map.cover(p + Vector2(-d.y, d.x) * side * -5.0, 0) > 0.5: continue
				var free := Map.route[Map.nearest_route(p)].distance_to(p) > least + 3.5
				for h in Map.near(p, "house") + Map.near(p, "block"):
					if Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + room + 1.0: free = false
				for b in Map.bridges:
					if Vector2(b[0], b[1]).distance_to(p) < b[3] * 0.5 + 9.0: free = false
				for t in Map.trees:
					if absf(t[0] - p.x) < room + 1.0 and absf(t[1] - p.y) < room + 1.0: free = false
				if free: return p
	return Vector2.INF


var _beat := 0
func update(me: Vector2, speed: float, t: float, dt: float) -> void:
	_wind += dt * (1.0 + 0.25 * sin(t * 0.21))
	for m in mills:
		if m[0].global_position.distance_squared_to(Vector3(me.x, 0, me.y)) < 180000.0: m[0].basis = m[2] * Basis(m[3], _wind * m[1])
	for a in anglers:
		var gap: float = me.distance_to(a.p)
		if gap > 90.0: continue
		# From a distance their arms move every fourth picture.
		_beat += 1
		if gap > 35.0 and a.cross <= 0.0 and _beat % 4: continue
		# Racing past chases the fish away: they get up and shake a fist.
		if gap < 11.0 and speed > 13.0:
			if a.cross <= 0.0: chased.emit(a.node.position + Vector3(0, 2.1, 0))
			a.cross = 4.0
		a.cross = maxf(0.0, a.cross - dt)
		var bob := 0.03 * sin(t * 2.1 + a.p.x)
		a.float.position.y = -a.node.position.y + 0.04 + bob
		if a.cross > 0.0: a.node.pose({"hip": Vector3(0, 0.93, -0.34), "fl": Vector3(-0.11, 0.08, -0.30), "fr": Vector3(0.11, 0.08, -0.38), "hl": Vector3(-0.30, 1.72 + 0.14 * sin(t * 15.0), -0.56), "hr": Vector3(0.16, 1.12, -0.70), "look": Vector3.ZERO}, dt)
		else: a.node.pose({"hip": Vector3(0, 0.56, 0.08), "fl": Vector3(-0.14, 0.08, -0.42), "fr": Vector3(0.14, 0.08, -0.38), "hl": Vector3(-0.02, 0.92, -0.42), "hr": Vector3(0.10, 0.86, -0.28), "knee": Vector3(0, 0.6, -0.8), "look": Vector3(-0.18 + 0.05 * sin(t * 0.7), 0.1 * sin(t * 0.4 + a.p.y), 0)}, dt)
