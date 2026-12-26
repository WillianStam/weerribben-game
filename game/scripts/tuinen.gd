extends Node3D
## What stands in the gardens when you come by behind the boat: washing, a trampoline, a paddling pool and somebody's coffee.
## Everything gives way, and everything gives points. Only there during the trip through the village.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Rider = preload("res://scripts/rider.gd")
const EVERY := 15          # points of the lap between two gardens
const REACH := 11.0        # metres from the middle of the canal the rope lets you come
const KINDS := ["laundry", "trampoline", "zwembad", "terrace"]
const WIDE := {"laundry": 2.1, "trampoline": 1.9, "zwembad": 1.5, "terrace": 1.4}
const WHAT := {"laundry": ["Door de was!", 250], "trampoline": ["Trampoline!", 200], "zwembad": ["Door het badje!", 200], "terrace": ["Koffie verkeerd!", 200]}
const CRY := {"laundry": ["\"Mijn goeie laken!\"", "\"Die was net droog!\"", "\"Dat is oma's onderbroek!\""],
	"trampoline": ["\"Eerst je schoenen uit!\"", "\"Ik was aan de beurt!\""],
	"zwembad": ["\"Er zat net schoon water in!\"", "\"Mijn eendje!\""],
	"terrace": ["\"Die was nog warm!\"", "\"En de rekening?\"", "\"Suiker erbij?\""]}
signal hit(kind: String)

## Only these kinds, for a job of the story. Empty: all of them.
var only: Array = []
var _laid: Array = []
var list: Array = []       # {kind, p, node, t}


func show_up(on: bool, meshes: Dictionary) -> void:
	if _laid != only:
		for q in list: q.node.queue_free()
		list = []
	if on and list.is_empty():
		_laid = only
		_lay(meshes)
	visible = on and not list.is_empty()
	for q in list:
		q.t = -1.0
		q.node.transform = q.form


func _lay(meshes: Dictionary) -> void:
	var line := Rider.line()
	var n := line.size()
	var from := int(float(Rider.START.get(Map.place, 0.0)) / 4.0)
	if only == ["brug"]:
		# A trampoline in front of every bridge, afloat beside the boat, so far that you are at your highest when you get there.
		var last := -9
		var side := 1.0
		for i in range(from + 14, from + 330):
			if i - last < 6 or Map.bridge_at(line[i % n]).is_empty(): continue
			var d := (line[i % n] - line[(i - 2) % n]).normalized()
			var out := Vector2(-d.y, d.x) * side
			var p := line[i % n] - d * 8.0 + out * 4.0
			if Map.near(p, "block").any(func(h): return Vector2(h[0], h[1]).distance_to(p) < 3.5): continue
			last = i
			side = -side
			_put("trampoline", p, atan2(-d.x, -d.y), meshes, out)
			list[-1].node.position.y = -0.32
			list[-1].form = list[-1].node.transform
		return
	var k := 0
	for i in range(from + 18, from + 330, EVERY):
		for try in 24:
			var at := posmod(i + try / 2, n)
			var d := (line[(at + 2) % n] - line[posmod(at - 2, n)]).normalized()
			var side := 1.0 if (try + k) % 2 else -1.0
			var p := _grass(line[at], Vector2(-d.y, d.x) * side)
			if p == Vector2.INF: continue
			_put(only[k % only.size()] if only else KINDS[k % KINDS.size()], p, atan2(-d.x, -d.y), meshes, Vector2(-d.y, d.x) * side)
			k += 1
			break


## A free bit of lawn within reach of the rope, straight out from the water.
func _grass(r: Vector2, out: Vector2) -> Vector2:
	for f in range(8, int(REACH * 2.0)):
		var p := r + out * f * 0.5
		if Map.water_distance(p) < 1.7: continue
		if Map.near(p, "house").is_empty() or Map.water_distance(p) > 3.4 or Map.road_distance(p) < 1.2 or not Map.bridge_at(p).is_empty(): return Vector2.INF
		for h in Map.near(p, "house") + Map.near(p, "block"):
			if Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 2.6: return Vector2.INF
		for x in range(-1, 2):
			for y in range(-1, 2):
				for t in Rider.trees_at(p + Vector2(x, y) * 8.0):
					if t.distance_to(p) < 3.0: return Vector2.INF
		return p
	return Vector2.INF


func _put(kind: String, p: Vector2, yaw: float, meshes: Dictionary, out: Vector2) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(p.x, Map.ground(p) - 0.02, p.y)
	n.rotation.y = yaw + (0.0 if kind != "terrace" else 0.6)
	if meshes.has(kind):
		var m := MeshInstance3D.new()
		m.mesh = meshes[kind]
		m.material_override = meshes.paint
		m.visibility_range_end = 130.0
		n.add_child(m)
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 1.0
		ring.outer_radius = 1.4
		ring.rings = 20
		ring.ring_segments = 7
		for q in [[0.18, Color(0.16, 0.52, 0.80)], [0.42, Color(0.95, 0.80, 0.25)]]: World.add(n, ring, World.material(q[1]), Vector3(0, q[0], 0))
		World.add(n, World.cyl(1.1, 0.06), World.material(Color(0.45, 0.78, 0.86), 0.15), Vector3(0, 0.40, 0))
		for m in n.get_children(): m.visibility_range_end = 130.0
	list.append({"kind": kind, "p": p, "node": n, "form": n.transform, "t": -1.0, "way": Vector2.ZERO, "out": out})


## The first one ahead that still stands.
func next(boat):
	var fwd := Vector2(-sin(boat.tow_yaw), -cos(boat.tow_yaw))
	var best = null
	var near := 1e9
	for q in list:
		var d: float = (q.p - boat.pos).dot(fwd)
		if q.t < 0.0 and d > -1.0 and boat.pos.distance_to(q.p) < near:
			near = boat.pos.distance_to(q.p)
			best = q.p
	return best


## What you slide through now, or "".
func step(boat) -> void:
	if not visible or boat.immune > 0.0: return
	for q in list:
		if q.t >= 0.0 or boat.y > 2.0 or q.p.distance_to(boat.pos) > WIDE[q.kind]: continue
		q.t = 0.0
		q.way = Vector2(sin(boat.vel_yaw), cos(boat.vel_yaw)) * -1.0
		if q.kind == "trampoline": boat.bounce(9.0)
		hit.emit(q.kind)


func update(dt: float) -> void:
	if not visible: return
	for q in list:
		if q.t < 0.0: continue
		q.t += dt
		var n: Node3D = q.node
		var axis := Vector3(-q.way.y, 0, q.way.x) * -1.0
		match q.kind:
			# Everything stays behind the way you left it.
			"laundry": n.transform = Transform3D(Basis(axis, -1.35 * minf(1.0, q.t * 3.0)) * q.form.basis, q.form.origin)
			"trampoline": n.scale.y = 1.0 - 0.35 * exp(-4.0 * q.t) * cos(q.t * 16.0)
			"zwembad": n.scale = Vector3.ONE * Vector3(1.0 + 0.25 * minf(1.0, q.t * 2.0), 1.0 - 0.75 * minf(1.0, q.t * 1.5), 1.0 + 0.25 * minf(1.0, q.t * 2.0))
			"terrace":
				var u := minf(q.t, 0.9)
				# Aside, away from the water, so that it does not land in the picture.
				var to: Vector2 = q.way * 4.0 + q.out * 5.0
				n.transform = Transform3D(Basis(axis, -5.0 * u) * q.form.basis, q.form.origin + Vector3(to.x * u, 7.0 * u * (0.9 - u) + 0.35 * u, to.y * u))
