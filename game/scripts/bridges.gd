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
			World.add(pole, World.box(0.95, 0.50, 0.05), World.material(Color(0.12, 0.28, 0.60)), Vector3(0, 1.75, 0.10))
			World.melt(pole)
			var bell := Node3D.new()
			pole.add_child(bell)
			bell.position = Vector3(0.55, 2.44, 0)
			World.add(bell, World.cyl(0.24, 0.40, 0.11), World.material(Color(0.95, 0.70, 0.16), 0.25), Vector3(0, -0.24, 0))
			World.add(bell, World.cyl(0.05, 0.12), World.material(Color(0.2, 0.15, 0.1)), Vector3(0, -0.47, 0))
			var word := Label3D.new()
			word.text = "BRUG: BEL!"
			word.font = preload("res://scripts/look.gd").big()
			word.font_size = 48
			word.outline_size = 0
			word.pixel_size = 0.0032
			word.position = Vector3(0, 1.75, 0.14)
			pole.add_child(word)
			one.bells.append({"p": q, "bell": bell, "swing": 0.0})
		list.append(one)
	_rng.randomize()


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
