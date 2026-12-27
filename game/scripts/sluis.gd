extends Node3D
## The Arembergersluis at Zwartsluis, the way in from Belt-Schutsloot. The ditch lies lower than the Zwarte Water: you sail
## in, the gates close behind you, the keeper takes his toll with a clog on a fishing rod, and the water lifts you up.
## How high the water stands is worked out in map.gd (level) and, with the same sums, in the shader LOOKUP of world.gd.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Look = preload("res://scripts/look.gd")
const HALF := 4.1          # from the middle of the chamber to its wall
const TOP := 1.55          # what you have to jump over
const SWING := 1.6         # seconds for a pair of gates
const FILL := 5.5          # seconds for the water
const TOLL := 50
const WORDS := ["Klompje geld, graag!", "Tol! In de klomp!", "Eerst betalen, dan water!", "Knopen tellen niet!", "Rustig aan, ik ben de baas hier!"]

signal toll
signal lifted(up: bool)
signal shut
signal hopped
signal sounded(what: String)

## Per end (0 north, 1 south): 1 is wide open.
var open := [1.0, 0.0]
var goal := [1.0, 0.0]
## Which end the water is level with, or goes to.
var side := 0
var state := "vrij"        # vrij, dicht, tol, water, uit
var _t := 0.0
var _leaves := [[], []]
var _lamps := [[], []]
var _keeper: Node3D
var _rod: Node3D
var _clog: Node3D
var _paid := 0.0
var _last := -99.0
var _word := 0


static func here() -> bool: return Map.place == "zwartsluis"


## Along the lock from the north gates, and off its middle.
static func along(p: Vector2) -> Vector2:
	var r := p - Map.LOCK_N
	return Vector2(r.dot(Map.LOCK_D), r.cross(Map.LOCK_D))


static func at(a: float, off: float) -> Vector2:
	return Map.LOCK_N + Map.LOCK_D * a - Vector2(-Map.LOCK_D.y, Map.LOCK_D.x) * off


func setup() -> void:
	Map.lock_level = Map.LOCK_LOW
	RenderingServer.global_shader_parameter_set("lock", Vector2(Map.lock_level, 1.0 if here() else 0.0))
	if not here(): return
	position = Vector3(Map.LOCK_N.x, 0, Map.LOCK_N.y)
	rotation.y = atan2(Map.LOCK_D.x, Map.LOCK_D.y)
	# From here on: z runs south through the chamber, x is across it.
	var brick := World.material(Color(0.36, 0.20, 0.15))
	var stone := World.material(Color(0.40, 0.38, 0.34))
	var tar := World.material(Color(0.13, 0.12, 0.11))
	var white := World.material(Color(0.93, 0.92, 0.87))
	var green := World.material(Color(0.07, 0.27, 0.17))
	var walls := Node3D.new()
	add_child(walls)
	var long: float = Map.LOCK_LONG
	for s in [-1.0, 1.0]:
		World.add(walls, World.box(0.7, 2.3, long + 9.0), brick, Vector3(s * (HALF + 0.35), -0.85, long * 0.5))
		World.add(walls, World.box(0.9, 0.16, long + 9.2), stone, Vector3(s * (HALF + 0.40), 0.36, long * 0.5))
		for k in 6: World.add(walls, World.cyl(0.13, 0.5, 0.17), tar, Vector3(s * (HALF + 0.55), 0.66, 3.5 + k * (long - 7.0) / 5.0))
		# Ladders and a scale that shows how high the water stands.
		for z in [long * 0.30, long * 0.72]:
			for k in 6: World.add(walls, World.box(0.05, 0.05, 0.5), white, Vector3(s * (HALF - 0.06), -1.1 + k * 0.28, z))
	for k in 8: World.add(walls, World.box(0.04, 0.12, 0.34), white if k % 2 else tar, Vector3(-HALF + 0.02, -1.25 + k * 0.2, long * 0.5))
	World.melt(walls)
	for end in 2:
		for s in [-1.0, 1.0]:
			var leaf := Node3D.new()
			add_child(leaf)
			leaf.position = Vector3(s * HALF, 0, long * end)
			var w := HALF * 1.075
			for k in 7: World.add(leaf, World.box(w / 7.0 - 0.02, 2.35, 0.16), green if k % 6 else white, Vector3(-s * (k + 0.5) * w / 7.0, -0.55, 0))
			for h in [-0.35, 0.45]: World.add(leaf, World.box(w, 0.16, 0.24), white, Vector3(-s * w * 0.5, h, 0))
			# The balance beam you push with your back, and a rail to hold on to.
			World.add(leaf, World.box(w + 3.0, 0.26, 0.28), white, Vector3(-s * (w * 0.5 - 1.5), 0.82, 0))
			World.add(leaf, World.box(w, 0.05, 0.05), tar, Vector3(-s * w * 0.5, 1.45, 0))
			for k in 3: World.add(leaf, World.box(0.05, 0.6, 0.05), tar, Vector3(-s * (0.2 + k * (w - 0.4) * 0.5), 1.15, 0))
			World.melt(leaf)
			_leaves[end].append(leaf)
		# A light for whoever comes along: red is wait, green is come in.
		var post := Node3D.new()
		add_child(post)
		var out := -1.0 if end == 0 else 1.0
		post.position = Vector3(-HALF - 0.9, 0, long * end + out * 4.4)
		World.add(post, World.cyl(0.06, 3.0), tar, Vector3(0, 1.6, 0))
		World.add(post, World.box(0.42, 0.95, 0.24), tar, Vector3(0, 3.2, 0))
		for k in 2:
			var m: StandardMaterial3D = World.material([Color(0.95, 0.10, 0.06), Color(0.15, 0.95, 0.35)][k], 0.1)
			World.add(post, World.cyl(0.14, 0.06), m, Vector3(0, 3.42 - k * 0.44, out * 0.13), Vector3(PI * 0.5, 0, 0))
			_lamps[end].append(m)
		_board(post, "AREMBERGERSLUIS", Vector3(0, 2.35, out * 0.10), 0.0 if out > 0.0 else PI)
	_keeper = Person.new()
	add_child(_keeper)
	_keeper.wear("officer", {1: Color(0.13, 0.17, 0.30), 2: Color(0.10, 0.11, 0.16), 4: Color(0.80, 0.79, 0.76)})
	_keeper.position = Vector3(HALF + 1.25, 0.42, long * 0.46)
	_keeper.rotation.y = PI * 0.5
	_rod = Node3D.new()
	add_child(_rod)
	_rod.position = _keeper.position + Vector3(-0.35, 1.15, 0)
	World.add(_rod, World.cyl(0.03, 3.6, 0.012), World.material(Color(0.66, 0.48, 0.26)), Vector3(-1.75, 0.0, 0), Vector3(0, 0, PI * 0.5))
	_clog = Node3D.new()
	add_child(_clog)
	World.add(_clog, World.cyl(0.008, 1.0), white, Vector3(0, 0.55, 0))
	var shoe: Node3D = load("res://models/klomp.glb").instantiate()
	shoe.scale = Vector3.ONE * 0.34
	_clog.add_child(shoe)
	for m in find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 260.0
	reset()


func _board(parent: Node3D, text: String, p: Vector3, turn: float) -> void:
	var wide := Look.big().get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.0042 + 0.3
	World.add(parent, World.box(wide, 0.50, 0.06), World.material(Color(0.05, 0.16, 0.46)), Vector3(0, p.y, 0))
	var w := Label3D.new()
	w.text = text
	w.font = Look.big()
	w.font_size = 64
	w.outline_size = 0
	w.pixel_size = 0.0042
	w.double_sided = false
	w.position = p
	w.rotation.y = turn
	parent.add_child(w)


## Everything at rest: the gates open towards the ditch.
func reset() -> void:
	state = "vrij"
	side = 0
	open = [1.0, 0.0]
	goal = [1.0, 0.0]
	_paid = 0.0
	_last = -99.0
	if here(): _water(Map.LOCK_LOW)


func _water(level: float) -> void:
	Map.lock_level = level
	RenderingServer.global_shader_parameter_set("lock", Vector2(level, 1.0))


func _height(end: int) -> float: return Map.LOCK_LOW if end == 0 else 0.0


## Shut gates are solid: [x, z, yaw, width, length, height, id].
func blocks(me: Vector2) -> Array:
	if not here() or me.distance_squared_to(Map.LOCK_N) > 10000.0: return []
	var list := []
	for end in 2:
		if open[end] < 0.75:
			var p := at(Map.LOCK_LONG * end, 0.0)
			list.append([p.x, p.y, rotation.y, HALF * 2.0, 0.5, TOP, 974 + end])
	return list


## towed: whoever hangs behind the boat has to be inside as well.
func step(dt: float, boat, towed := Vector2.INF) -> void:
	if not here(): return
	boat.hold = -1.0
	var far: float = boat.pos.distance_to(at(Map.LOCK_LONG * 0.5, 0.0))
	if far > 260.0:
		if state != "vrij": reset()
		return
	var a := along(boat.pos)
	var inside := a.x > -1.0 and a.x < Map.LOCK_LONG + 1.0 and absf(a.y) < HALF + 0.5
	for end in 2:
		var line: float = Map.LOCK_LONG * end
		if absf(_last - line) < 6.0 and (_last - line) * (a.x - line) < 0.0 and absf(a.y) < HALF and boat.y > TOP - 0.2 and open[end] < 0.75: hopped.emit()
	_last = a.x
	for end in 2:
		# Gates never close on a boat.
		if goal[end] < open[end] and absf(a.x - Map.LOCK_LONG * end) < 6.0 and absf(a.y) < HALF + 1.0: continue
		open[end] = move_toward(open[end], goal[end], dt / SWING)
	_t += dt
	match state:
		"vrij":
			if inside and not boat.airborne and boat.y < 1.0:
				var gone := (a.x if side == 0 else Map.LOCK_LONG - a.x)       # how far you have come in
				# Slow down by yourself; a boat has no brakes.
				boat.hold = clampf((Map.LOCK_LONG * 0.60 - gone) * 0.8, 0.0, 9.0) if gone > 2.0 else 9.0
				var clear := gone > 8.0
				if towed != Vector2.INF:
					var b := along(towed)
					clear = clear and (b.x if side == 0 else Map.LOCK_LONG - b.x) > 2.0 or boat.speed < 0.6 and gone > 12.0
				if clear:
					goal[side] = 0.0
					_go("dicht")
					sounded.emit("deur")
			elif not inside:
				# Whoever comes from the other side finds the lock ready.
				var from := 0 if a.x < 0.0 else 1
				if from != side and far < 150.0: 
					goal[side] = 0.0
					if open[side] <= 0.0:
						_water(move_toward(Map.lock_level, _height(from), -Map.LOCK_LOW * dt / FILL * 1.6))
						if is_equal_approx(Map.lock_level, _height(from)):
							side = from
							goal[from] = 1.0
		"dicht":
			boat.hold = 0.0
			if not inside: _free()
			elif open[side] <= 0.0:
				shut.emit()
				_go("tol")
				_word += 1
				sounded.emit("tol")
		"tol":
			boat.hold = 0.0
			_paid = clampf(_t / 1.1, 0.0, 1.0)
			if _t > 1.9:
				toll.emit()
				_go("water")
				sounded.emit("water")
		"water":
			boat.hold = 0.0
			_paid = clampf(1.0 - _t / 0.9, 0.0, 1.0)
			var k := smoothstep(0.0, 1.0, minf(_t / FILL, 1.0))
			_water(lerpf(_height(side), _height(1 - side), k))
			if not inside: _free()
			elif _t >= FILL:
				side = 1 - side
				goal[side] = 1.0
				_go("uit")
				sounded.emit("deur")
				lifted.emit(side == 1)
		"uit":
			if open[side] < 0.95: boat.hold = 0.0
			if not inside: _go("vrij")
			elif _t > 25.0 and boat.speed < 0.5: _t = 5.0


## Somebody jumped out half way: make ready for the next one.
func _free() -> void:
	goal = [0.0, 0.0]
	_water(_height(side))
	goal[side] = 1.0
	_paid = 0.0
	_go("vrij")


func _go(to: String) -> void:
	state = to
	_t = 0.0


func word() -> String: return WORDS[_word % WORDS.size()]


func mouth() -> Vector3: return to_global(_keeper.position + Vector3(0, 2.3, 0))


func update(dt: float, t: float, boat) -> void:
	if not here() or boat.pos.distance_squared_to(Map.LOCK_N) > 90000.0: return
	for end in 2:
		var o := smoothstep(0.0, 1.0, open[end])
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			# Shut they lean against each other and against the high water; open they lie along the wall.
			_leaves[end][k].rotation.y = -s * lerpf(0.36, -1.50, o) if end == 1 else -s * lerpf(0.36, 1.53, o)
		var go: bool = open[end] > 0.9 and state == "vrij" or state == "uit" and end == side
		_lamps[end][0].emission_energy_multiplier = 0.05 if go else 3.0
		_lamps[end][1].emission_energy_multiplier = 3.0 if go else 0.05
	var b := to_local(Vector3(boat.pos.x, boat.y, boat.pos.y))
	var swing := clampf(b.z - _keeper.position.z, -7.0, 7.0) if _paid > 0.0 else 0.0
	_rod.rotation.y = lerp_angle(_rod.rotation.y, lerpf(1.25, atan2(swing, 3.4), _paid), 1.0 - exp(-7.0 * dt))
	_rod.rotation.z = lerpf(-0.35, 0.06, _paid)
	var tip: Vector3 = _rod.transform * Vector3(-3.5, 0, 0)
	_clog.position = tip + Vector3(0.06 * sin(t * 2.3), -1.05, 0.06 * cos(t * 1.9))
	_clog.rotation.y = t * 0.8
	_keeper.pose({"hip": Vector3(0, 0.93, 0), "hl": Vector3(-0.10, 1.12, -0.42), "hr": Vector3(0.14, 1.18, -0.30), "look": Vector3(-0.08, clampf(swing * 0.12, -0.7, 0.7) + 0.08 * sin(t * 0.7), 0)}, dt)
