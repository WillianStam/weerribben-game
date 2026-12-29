extends Node3D
## The drawbridges. Now and then one opens for you, and ringing the bell on the pole in the water always works. Behind you
## the leaf comes down again, and a patrol boat with a blue light on its roof does not fit under it.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Boat = preload("res://scripts/boat.gd")
const HIGH := 1.22       # radians

signal opening(rung: bool)
signal through
signal down
var list: Array = []     # {b, p, d, leaf, beam, rods, up, goal, bells, rest, left}
var _rng := RandomNumberGenerator.new()


func setup(draws: Array, loose: Dictionary, paint: Material) -> void:
	for i in draws.size():
		var j: Dictionary = draws[i]
		var p := Vector2(j.at[0], j.at[1])
		var b: Array = []
		for q in Map.bridges:
			if Vector2(q[0], q[1]).distance_to(p) < 1.0: b = q
		var one := {"p": p, "b": b, "j": j, "up": 0.0, "goal": 0.0, "bells": [], "rest": 0.0, "left": 0.0, "fresh": 99.0}
		for part in ["leaf", "beam", "rods"]:
			var at: Array = j["leaf" if part == "rods" else part]
			one[part] = World.add(self, loose[part + str(i)], paint, Vector3(at[0], at[1], at[2]))
			one[part].visibility_range_end = 520.0
		# A bell on a pole in the water, on both sides.
		var n := Map.route.size()
		var r := Map.nearest_route(p)
		for s in [-1, 1]:
			var at := posmod(r + s * 17, n)
			var d := (Map.route[(at + 2) % n] - Map.route[posmod(at - 2, n)]).normalized()
			var half := -Map.water_distance(Map.route[at])
			var q: Vector2 = Map.route[at] - Vector2(-d.y, d.x) * float(s) * clampf(half - 1.4, 1.5, 3.6)
			var pole := Node3D.new()
			add_child(pole)
			pole.position = Vector3(q.x, 0, q.y)
			pole.rotation.y = atan2(d.x * s, d.y * s)
			World.add(pole, World.cyl(0.09, 3.4), World.material(Color(0.30, 0.22, 0.15)), Vector3(0, 0.9, 0))
			World.add(pole, World.box(0.80, 0.07, 0.07), World.material(Color(0.30, 0.22, 0.15)), Vector3(0.3, 2.5, 0))
			var brace: Node3D = World.add(pole, World.box(0.42, 0.05, 0.05), World.material(Color(0.30, 0.22, 0.15)), Vector3(0.19, 2.36, 0))
			brace.rotation.z = 0.75
			World.add(pole, World.box(1.03, 0.58, 0.03), World.material(Color(0.93, 0.92, 0.86)), Vector3(0, 1.75, 0.08))
			World.add(pole, World.box(1.06, 0.61, 0.03), World.material(Color(0.42, 0.33, 0.24)), Vector3(0, 1.75, 0.055))
			World.add(pole, World.box(0.95, 0.50, 0.05), World.material(Color(0.12, 0.28, 0.60)), Vector3(0, 1.75, 0.10))
			World.melt(pole)
			var bell := Node3D.new()
			pole.add_child(bell)
			bell.position = Vector3(0.55, 2.44, 0)
			World.add(bell, _bronze(), World.material(Color(0.80, 0.56, 0.20), 0.22), Vector3(0, -0.06, 0))
			World.add(bell, World.cyl(0.05, 0.10), World.material(Color(0.2, 0.15, 0.1)), Vector3(0, -0.47, 0))
			World.add(bell, World.cyl(0.012, 0.45), World.material(Color(0.80, 0.74, 0.60)), Vector3(0, -0.72, 0))
			var word := Label3D.new()
			word.text = "BRUG: BEL!"
			word.font = preload("res://scripts/look.gd").big()
			word.font_size = 48
			word.outline_size = 0
			word.pixel_size = 0.0032
			word.position = Vector3(0, 1.75, 0.14)
			pole.add_child(word)
			World._until(pole, 170.0)
			World._until(bell, 90.0)
			word.visibility_range_end = 90.0
			one.bells.append({"p": q, "bell": bell, "swing": 0.0})
		list.append(one)
	_rng.randomize()


## A ship's bell: a round shoulder, a slim waist and a lip that turns outwards.
static func _bronze() -> Mesh:
	var side := [Vector2(0.0, 0.0), Vector2(0.07, -0.01), Vector2(0.115, -0.05), Vector2(0.128, -0.13), Vector2(0.145, -0.24), Vector2(0.185, -0.33), Vector2(0.235, -0.385), Vector2(0.228, -0.41), Vector2(0.17, -0.37)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in side.size():
		var a: Vector2 = side[maxi(i - 1, 0)]
		var c: Vector2 = side[mini(i + 1, side.size() - 1)]
		var out := Vector2(a.y - c.y, c.x - a.x).normalized()
		for k in 15:
			var way := Vector3(cos(TAU * k / 14.0), 0, sin(TAU * k / 14.0))
			st.set_normal(way * out.x + Vector3.UP * out.y)
			st.add_vertex(way * side[i].x + Vector3.UP * side[i].y)
	for i in side.size() - 1:
		for k in 14:
			var q := i * 15 + k
			for n in [q, q + 1, q + 15, q + 1, q + 16, q + 15]: st.add_index(n)
	st.index()
	return st.commit()


## The grassy shoulders of the road bridges go round the corner to the abutment, with stones along the water.
func shoulders(paint: Material) -> void:
	var rng := RandomNumberGenerator.new()
	for b in Map.bridges:
		var top: float = b[5]
		if not b[6] in ["road", "draw"] or top < 1.6: continue
		rng.seed = int(b[0] * 10.0) * 7919 + int(b[1] * 10.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var along := Vector3(sin(b[2]), 0, cos(b[2]))
		var side := Vector3(cos(b[2]), 0, -sin(b[2]))
		var out: float = minf(1.3, b[3] * 0.12)
		for s in [-1.0, 1.0]:
			for t in [-1.0, 1.0]:
				var tip: Vector3 = along * s * b[3] * 0.5 + side * t * b[4] * 0.5 + Vector3.UP * top
				var ring := func(k: float, i: int) -> Vector3:
					var a := PI * 0.5 * i / 6.0
					# A little hollow, like earth that has settled.
					var bump := 1.0 + 0.10 * sin(i * 2.3 + b[0]) if i > 0 else 1.0
					return tip + (side * t * cos(a) * top * 0.9 - along * s * sin(a) * out) * k * bump + Vector3.DOWN * (top + 0.35) * k
				for r in [[0.0, 0.5], [0.5, 1.0]]:
					for i in 6:
						for q in [[r[0], i], [r[1], i], [r[1], i + 1], [r[0], i], [r[1], i + 1], [r[0], i + 1]]:
							var p: Vector3 = ring.call(q[0], q[1])
							var a: float = PI * 0.5 * q[1] / 6.0
							st.set_color(Color(0.36, 0.50, 0.20, 10.0 / 25.5))
							st.set_normal((side * t * cos(a) - along * s * sin(a) + Vector3.UP * 0.8).normalized())
							st.set_uv(Vector2(a * 2.4, q[0] * 3.0))
							st.add_vertex(p)
				for i in 8:
					var foot: Vector3 = ring.call(0.93, 0).lerp(ring.call(0.93, 6), 0.0) if i == 0 else ring.call(0.90 + rng.randf() * 0.08, mini(i, 6))
					_stone(st, foot + side * t * rng.randf_range(-0.15, 0.25), rng.randf_range(0.20, 0.38), rng)
		st.index()
		var node := World.add(self, st.commit(), paint, Vector3(b[0], 0, b[1]))
		node.visibility_range_end = 170.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


const CORNERS := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
func _stone(st: SurfaceTool, at: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var turn := Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)).scaled(Vector3(1.25, 0.75, 1.0) * size)
	var grey := rng.randf_range(0.40, 0.56)
	st.set_color(Color(grey, grey * 0.98, grey * 0.92, 0.0))
	st.set_uv(Vector2.ZERO)
	for i in 4:
		for up in [0, 5]:
			# Each side of the stone in four, so that it is a boulder and not a dice.
			var a: Vector3 = CORNERS[up]
			var b: Vector3 = CORNERS[1 + i]
			var c: Vector3 = CORNERS[1 + (i + 1) % 4]
			var ab := (a + b).normalized() * 0.92
			var bc := (b + c).normalized() * 1.05
			var ca := (c + a).normalized() * 0.92
			for f in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
				st.set_normal((turn * (f[0] + f[1] + f[2])).normalized())
				for v in f: st.add_vertex(at + turn * v)


func reset() -> void:
	for o in list:
		o.goal = 0.0
		o.up = 0.0
		o.rest = 0.0
		o.fresh = 99.0
		_show(o)


## folk: the walkers, who may finish crossing first.
func step(dt: float, boat, folk: Array) -> void:
	for o in list:
		var gap: float = boat.pos.distance_to(o.p)
		o.rest = maxf(0.0, o.rest - dt)
		o.fresh += dt
		for b in o.bells:
			b.swing = maxf(0.0, b.swing - dt)
			if gap < 90.0 and b.swing <= 0.0 and boat.pos.distance_to(b.p) < 5.5 and o.goal < 0.5 and (o.p - boat.pos).dot(Boat.dir(boat.vel_yaw)) > 0.0:
				b.swing = 3.0
				_open(o, true)
		if gap < 105.0 and gap > 45.0 and o.rest <= 0.0 and o.goal < 0.5 and (o.p - boat.pos).normalized().dot(Boat.dir(boat.vel_yaw)) > 0.75:
			o.rest = 45.0
			# Somebody on a rope cannot wait: then it always opens.
			if _rng.randf() < 0.4 or boat.get("canal"): _open(o, false)
		if o.goal > 0.5:
			o.left -= dt
			var crossing := folk.any(func(f): return Vector2(f.at.x, f.at.z).distance_to(o.p) < 8.5)
			if o.up < 0.02 and crossing and o.left > 13.0: continue
			if gap < 6.0 and o.up > 0.45: o.inside = true
			elif o.has("inside"):
				o.erase("inside")
				o.goal = 0.0
				o.fresh = 0.0
				through.emit()
			elif o.left <= 0.0 and gap > 14.0: o.goal = 0.0
		var was: float = o.up
		o.up = move_toward(o.up, o.goal, dt / (1.7 if o.goal > 0.5 else 1.3))
		if was > 0.0 and o.up == 0.0 and gap < 90.0: down.emit()
		if o.up != was: _show(o)


func _open(o: Dictionary, rung: bool) -> void:
	o.goal = 1.0
	Map.ringing[_key(o)] = true
	o.left = 14.0
	opening.emit(rung)


static func _key(o: Dictionary) -> Vector2i:
	return Vector2i(int(o.b[0]), int(o.b[1]))


func _show(o: Dictionary) -> void:
	var f: float = smoothstep(0.0, 1.0, o.up)
	var j: Dictionary = o.j
	var axis := Vector3(j.axis[0], j.axis[1], j.axis[2]).normalized()
	var turn := Basis(axis, HIGH * f * float(j.side))
	o.leaf.basis = turn
	o.beam.basis = turn
	# The rods stay upright and go up with the point of the leaf they hang on.
	var along := Vector3(sin(o.b[2]), 0, cos(o.b[2])) * -float(j.side) * float(j.arm)
	o.rods.position = Vector3(j.leaf[0], j.leaf[1], j.leaf[2]) + turn * along - along
	if o.up > 0.45: Map.raised[_key(o)] = true
	else: Map.raised.erase(_key(o))
	if o.up <= 0.0 and o.goal < 0.5: Map.ringing.erase(_key(o))


## Is a leaf that has just come down between these two places?
func shut(before: Vector2, now: Vector2) -> bool:
	for o in list:
		if o.fresh > 14.0 or now.distance_to(o.p) > 12.0 or o.up > 0.45: continue
		var u := Vector2(sin(o.b[2]), cos(o.b[2]))
		if (before - o.p).cross(u) * (now - o.p).cross(u) < 0.0: return true
	return false


func update(t: float) -> void:
	for o in list:
		for b in o.bells: b.bell.rotation.z = 0.8 * sin(t * 14.0) * clampf(b.swing - 1.4, 0.0, 1.0)
