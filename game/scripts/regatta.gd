extends Node3D
## The sailing club on the lake: eight boats that go round two marks all day, and the buoys of the channel.
## Where they are follows from the clock alone, like the other traffic.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const Traffic = preload("res://scripts/traffic.gd")
static var MID := Vector2(905, 405)
const SIZE := Vector2(33, 72)
const MANY := 8
const FIRST := 920         # numbers for collisions: boats from here
const WIND := Map.WIND
const SLALOM := 5
const TIME := 45.0
signal passed(count: int)
signal slalom

var boats: Array = []
var buoys: Array = []
var _run := {}
var _left := 0.0


func setup() -> void:
	MID = {"belt": Vector2(905, 405), "beulaker": Vector2(-150, -80)}.get(Map.place, Vector2(90000, 90000))
	for i in MANY:
		boats.append({"id": FIRST + i, "pos": Vector2.ZERO, "yaw": 0.0, "node": null, "crew": [], "sail": null, "rock": 0.0, "mood": 0.0, "last": 9.0, "push": Vector2.ZERO, "seed": 70 + i})
	step(0.0, 0.0, Vector2.ZERO)
	if Map.place == "giethoorn": return
	for k in 11:
		var i := (432 if Map.home() else 530) + k * 13
		var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
		for side in [-1.0, 1.0]:
			var p: Vector2 = Map.route[i] + Vector2(-d.y, d.x) * side * 13.0
			# Not in the way of a ramp or of the friends on their raft.
			var free := true
			for r in Map.ramps:
				if r.p.distance_to(p) < 14.0: free = false
			if not free: continue
			_buoy(p, "boei_rood" if side < 0.0 else "boei_groen")
	for s in [-1.0, 1.0]: _buoy(MID + Vector2(0, SIZE.y * 0.72 * s), "boei_rood")


func _buoy(p: Vector2, kind: String) -> void:
	var n: Node3D = load("res://models/%s.glb" % kind).instantiate()
	add_child(n)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = p.x
	World._until(n, 200.0)
	buoys.append({"p": p, "node": n, "shake": 0.0})


func step(dt: float, clock: float, me: Vector2) -> void:
	for i in boats.size():
		var b: Dictionary = boats[i]
		# Not all equally fast, but nobody ever wins either.
		var a: float = clock * 0.042 + TAU * i / MANY + 0.16 * sin(clock * 0.05 + i * 2.1)
		var lane := 1.0 + 0.09 * sin(i * 2.4)
		var at := MID + Vector2(cos(a) * SIZE.x, sin(a) * SIZE.y) * lane
		b.push = b.push.lerp(Vector2.ZERO, 1.0 - exp(-0.6 * dt))
		b.pos = at + b.push
		b.yaw = atan2(sin(a) * SIZE.x, -cos(a) * SIZE.y)
		b.rock = maxf(0.0, b.rock - 0.35 * dt)
		b.mood = maxf(0.0, b.mood - dt)
		b.last += dt
	_left = maxf(0.0, _left - dt)
	if _left <= 0.0: _run.clear()


## What you can bump into near a place.
func blocks(me: Vector2) -> Array:
	var out := []
	for b in boats:
		if b.pos.distance_squared_to(me) < 700.0: out.append([b.pos.x, b.pos.y, b.yaw, 1.7, 5.0, 5.0, b.id])
	return out


## A buoy gives way: it dances, you lose a little speed and nothing else. True when you have just hit one.
func knock(boat) -> bool:
	if boat.y > 1.9: return false
	for b in buoys:
		if b.shake > 0.3 or b.p.distance_squared_to(boat.pos) > 2.6: continue
		b.shake = 1.0
		boat.speed *= 0.88
		return true
	return false


## Did you just race close past one of them?
func look(boat) -> void:
	if boat.speed < 12.0: return
	for b in boats:
		if b.last < 6.0 or b.pos.distance_squared_to(boat.pos) > 49.0: continue
		b.last = 0.0
		b.mood = 3.0
		b.rock = 1.0
		_run[b.id] = true
		_left = TIME
		if _run.size() >= SLALOM:
			_run.clear()
			_left = 0.0
			slalom.emit()
		else: passed.emit(_run.size())


## The nearest one you have not just passed.
func next(me: Vector2):
	var best = null
	var least := INF
	for b in boats:
		var gap: float = b.pos.distance_to(me)
		if b.last > 6.0 and not _run.has(b.id) and gap < least:
			least = gap
			best = b.pos
	return best


## True when the number is one of ours.
func hit(id: int, from: Vector2) -> String:
	if id >= FIRST and id < FIRST + boats.size():
		var b: Dictionary = boats[id - FIRST]
		var fresh: bool = b.last > 1.5
		b.last = 0.0
		b.rock = 1.0
		b.mood = 5.0
		b.push = (b.push + (b.pos - from).normalized() * 0.12).limit_length(1.0)
		return "zeiler" if fresh else "-"
	return ""


func _build(b: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = b.seed
	var n: Node3D = load("res://models/zeilboot.glb").instantiate()
	add_child(n)
	b.node = n
	b.sail = n.find_child("sail*", true, false)
	for k in 2:
		var who := Person.new()
		n.add_child(who)
		who.wear(["man", "woman", "tourist"][rng.randi() % 3], {0: Traffic.SKINS[rng.randi() % Traffic.SKINS.size()], 1: Color(0.95, 0.45, 0.10) if k == 0 else Traffic.TOPS[rng.randi() % Traffic.TOPS.size()], 2: Color(0.20, 0.28, 0.42), 3: Color(0.75, 0.74, 0.70), 4: Traffic.HAIRS[rng.randi() % Traffic.HAIRS.size()], 5: Color(0.86, 0.74, 0.46)}, false, [], 5 if k == 1 else 0)
		b.crew.append({"who": who, "seat": Vector3(0.42, 0.47, 1.70) if k == 0 else Vector3(-0.35, 0.47, 0.30), "helm": k == 0, "phase": rng.randf() * TAU})


func update(dt: float, t: float, me: Vector3) -> void:
	var flat := Vector2(me.x, me.z)
	var lens := get_viewport().get_camera_3d()
	var eye := Vector2(lens.global_position.x, lens.global_position.z) if lens else Vector2.INF
	# The whole fleet in one picture was a hitch: one boat a picture.
	var room := 1
	for b in boats:
		var gap: float = b.pos.distance_to(flat)
		if gap > 330.0:
			if b.node: b.node.visible = false
			continue
		if not b.node:
			if room == 0 and gap > 30.0: continue
			room = 0
			_build(b)
		var n: Node3D = b.node
		# With the camera right in the sail you would see nothing but white.
		n.visible = b.pos.distance_squared_to(eye) > 15.0
		if b.sail: b.sail.visible = b.pos.distance_squared_to(eye) > 36.0
		var ahead := Vector2(-sin(b.yaw), -cos(b.yaw))
		var over := WIND.dot(Vector2(cos(b.yaw), -sin(b.yaw)))
		var behind := WIND.dot(ahead)
		n.position = Vector3(b.pos.x, Map.wave(b.pos, t) * 0.7 - 0.02, b.pos.y)
		n.rotation = Vector3(0.03 * sin(t * 1.1 + b.id), b.yaw, -0.20 * over - 0.02 * sin(t * 0.9 + b.id) - 0.22 * b.rock * sin(t * 5.0))
		# The boom hangs to leeward: far out before the wind, close in against it.
		if b.sail: b.sail.rotation.y = clampf(over * 4.0, -1.0, 1.0) * lerpf(0.22, 1.15, 0.5 + 0.5 * behind) + 0.03 * sin(t * 2.3 + b.id) - 0.36
		for c in b.crew:
			c.who.visible = gap < 75.0
			if not c.who.visible: continue
			var seat: Vector3 = c.seat
			seat.x = absf(seat.x) * (-1.0 if over > 0.0 else 1.0)   # everyone to windward
			var angry: bool = b.mood > 0.0
			var p := {"hip": seat + Vector3(0, 0.10, 0), "fl": seat + Vector3(-0.13, -0.28, -0.44), "fr": seat + Vector3(0.13, -0.28, -0.40), "knee": Vector3(0, 0.7, -0.7), "hl": seat + Vector3(-0.17, 0.20, -0.36), "hr": seat + Vector3(0.17, 0.20, -0.36), "look": Vector3(0, 0.4 * sin(t * 0.4 + c.phase), 0)}
			if c.helm: p.hl = Vector3(0.0, 0.92, 1.75)
			if angry: p.hr = seat + Vector3(0.30, 1.05 + 0.10 * sin(t * 15.0 + c.phase), -0.15)
			c.who.pose(p, dt, 9.0)
	for b in buoys:
		if b.p.distance_squared_to(flat) > 40000.0: continue
		b.shake = maxf(0.0, b.shake - dt * 0.5)
		b.node.position.y = Map.wave(b.p, t) * 0.8
		b.node.rotation = Vector3(0.05 * sin(t * 1.3 + b.p.x) + 0.45 * b.shake * sin(b.shake * 26.0), b.p.x, 0.05 * cos(t * 1.1 + b.p.y) + 0.35 * b.shake * cos(b.shake * 22.0))


func near(me: Vector2, reach: float) -> Array:
	return boats.filter(func(b): return b.pos.distance_squared_to(me) < reach * reach)
