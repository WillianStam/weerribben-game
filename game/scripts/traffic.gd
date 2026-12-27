extends Node3D
## Others on the water. Each boat goes up and down its own stretch of the lap; where it is follows from the
## clock alone, so in a race the same boats come by at the same moment every time.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const Capsize = preload("res://scripts/capsize.gd")
const SIGHT := 125.0
const TURN := 9.0
## half: half width and half length. tall: what you have to clear to jump over it. seats: place, way they look, sort.
const KINDS := {
	"fluister": {"name": "fluisterboot", "speed": 2.0, "half": Vector2(0.95, 2.6), "tall": 1.25, "share": 0.36, "seats": [[Vector3(0.10, 0.43, 1.85), 0.0, "helm"], [Vector3(-0.60, 0.38, 0.75), -1.35, "sit"], [Vector3(0.60, 0.38, 0.05), 1.35, "sit"], [Vector3(-0.60, 0.38, -0.40), -1.2, "sit"]]},
	"sloep": {"name": "sloep", "speed": 2.4, "half": Vector2(1.15, 3.1), "tall": 1.45, "share": 0.20, "seats": [[Vector3(0.32, 0.62, 1.95), 0.0, "wheel"], [Vector3(-0.66, 0.64, 0.45), -1.3, "sit"], [Vector3(0.25, 0.64, -0.85), 2.9, "sit"]]},
	"kano": {"name": "kano", "speed": 1.7, "half": Vector2(0.5, 2.4), "tall": 0.95, "share": 0.20, "seats": [[Vector3(0, 0.21, 1.10), 0.0, "paddle"], [Vector3(0, 0.21, -0.80), 0.0, "paddle"]]},
	"sup": {"name": "supper", "speed": 1.3, "half": Vector2(0.45, 1.7), "tall": 1.6, "share": 0.14, "seats": [[Vector3(0, 0.0, 0.15), 0.0, "sup"]]},
	"koepont": {"name": "koeienpont", "speed": 1.8, "half": Vector2(1.45, 4.1), "tall": 2.0, "share": 0.0, "seats": [[Vector3(0.0, 0.29, 3.40), 0.0, "stand"]]},
	"rondvaart": {"name": "rondvaartboot", "speed": 2.1, "half": Vector2(1.35, 5.4), "tall": 2.1, "share": 0.10, "seats": [[Vector3(0, 0.12, 4.35), 0.0, "stand"], [Vector3(-0.55, 0.49, 2.05), 0.0, "sit"], [Vector3(0.45, 0.49, 1.10), 0.0, "sit"], [Vector3(-0.35, 0.49, 0.15), 0.0, "sit"], [Vector3(0.60, 0.49, -0.75), 0.0, "sit"], [Vector3(-0.60, 0.49, -1.70), 0.0, "sit"]]},
}
const TOPS := [Color(0.80, 0.78, 0.70), Color(0.18, 0.42, 0.55), Color(0.75, 0.30, 0.22), Color(0.86, 0.66, 0.20), Color(0.35, 0.50, 0.30), Color(0.55, 0.25, 0.42), Color(0.20, 0.24, 0.34), Color(0.88, 0.52, 0.42)]
const SKINS := [Color(0.76, 0.53, 0.40), Color(0.80, 0.58, 0.45), Color(0.52, 0.34, 0.24), Color(0.70, 0.48, 0.34)]
const HAIRS := [Color(0.34, 0.20, 0.11), Color(0.66, 0.50, 0.28), Color(0.10, 0.08, 0.07), Color(0.62, 0.60, 0.57), Color(0.48, 0.22, 0.10)]

var boats: Array = []
var _wide := PackedFloat32Array()
var _frame := 0


func setup() -> void:
	var n := Map.route.size()
	for i in n:
		var least := 99.0
		for k in range(-2, 3):
			least = minf(least, -Map.water_distance(Map.route[posmod(i + k, n)]))
		_wide.append(least)
	# Logs, ramps, the start and low bridges are the ends of a stretch.
	var shut := []
	for l in Map.logs: shut.append(Map.nearest_route(Vector2(l[0], l[1])))
	for r in Map.ramps + Map.crooked:
		var i := Map.nearest_route(r.p)
		if r.p.distance_to(Map.route[i]) < 8.0: shut.append(i)
	shut.append(10)
	shut.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in shut.size():
		var a: int = shut[k] + 7
		var b: int = (shut[k + 1] if k + 1 < shut.size() else shut[0] + n) - 7
		var len := (b - a) * 4.0
		if len < 60.0: continue
		# Everyone on a stretch keeps the same pace apart, so they never run into each other.
		var many := maxi(1, roundi(len / (105.0 if Map.place != "giethoorn" else 78.0)))
		var start := rng.randf()
		for m in many:
			var kind := _pick(rng, a, b)
			boats.append({"id": boats.size(), "kind": kind, "a": a * 4.0, "len": len, "phase": fmod(start + float(m) / many, 1.0), "pos": Vector2.ZERO, "yaw": 0.0, "push": Vector2.ZERO, "rock": 0.0, "mood": 0.0, "last": 9.0, "node": null, "crew": [], "seed": rng.randi()})
	# Two loads of cows, where the water is wide enough and not on the lake.
	var left := 2
	for b in boats:
		var a := int(b.a / 4.0)
		var least := 99.0
		for i in range(a, a + int(b.len / 4.0)):
			least = minf(least, _wide[i % n])
		if left == 0 or least < 3.8 or least > 12.0 or b.kind == "rondvaart" or boats.any(func(c): return c.a == b.a and c.kind == "koepont"): continue
		b.kind = "koepont"
		left -= 1
	# One pace per stretch: the slowest of them.
	for b in boats:
		b.speed = 9.0
		for c in boats:
			if c.a == b.a: b.speed = minf(b.speed, KINDS[c.kind].speed)


func _pick(rng: RandomNumberGenerator, a: int, b: int) -> String:
	var least := 99.0
	for i in range(a, b): least = minf(least, _wide[i % _wide.size()])
	while true:
		# Giethoorn is full of tourists in hired whisper boats.
		if Map.place == "giethoorn" and rng.randf() < 0.45: return "fluister"
		var r := rng.randf()
		for k in KINDS:
			r -= KINDS[k].share
			if r <= 0.0:
				if k in ["rondvaart", "koepont"] and least < 3.4 or k == "sloep" and least < 2.9: break
				return k
	return "kano"


## Where a boat is at a moment: place, heading.
func spot(b: Dictionary, t: float) -> Array:
	var run: float = b.len / b.speed
	var u := fposmod(t + b.phase * 2.0 * (run + TURN), 2.0 * (run + TURN))
	var back := u >= run + TURN
	if back: u -= run + TURN
	var s: float = minf(u * b.speed, b.len)
	var c := 1.0
	var spin := 0.0
	if u > run:
		var f := smoothstep(0.0, 1.0, (u - run) / TURN)
		c = cos(PI * f)
		spin = PI * f
	if back:
		s = b.len - s
		c = -c
		spin += PI
	var x: float = (b.a + s) / 4.0
	var i := int(x)
	var n := Map.route.size()
	var p := Map.route[i % n].lerp(Map.route[(i + 1) % n], x - i)
	var d := (Map.route[(i + 2) % n] - Map.route[(i - 1 + n) % n]).normalized().lerp((Map.route[(i + 3) % n] - Map.route[i % n]).normalized(), x - i).normalized()
	var k: Dictionary = KINDS[b.kind]
	# Everyone keeps right. On the lake there is room enough to stay well clear.
	var wide := lerpf(_wide[i % n], _wide[(i + 1) % n], x - i)
	var off: float = clampf(wide - k.half.x - 0.45, 0.6, lerpf(3.2, 6.5, smoothstep(10.0, 18.0, wide)))
	return [p + Vector2(-d.y, d.x) * off * c, atan2(-d.x, -d.y) + spin]


var _beat := 0
func step(dt: float, clock: float, me: Vector2) -> void:
	_beat += 1
	var every := dt
	for b in boats:
		dt = every
		# Out of sight they catch up every fourth picture.
		if b.pos != Vector2.ZERO and b.pos.distance_squared_to(me) > 40000.0:
			if (_beat + b.id) % 4: continue
			dt *= 4.0
		var q := spot(b, clock)
		# Upside down in the water it goes nowhere; afterwards it catches up with itself.
		b.push = b.hold - q[0] if b.has("hold") else b.push.lerp(Vector2.ZERO, 1.0 - exp(-0.35 * dt))
		b.pos = q[0] + b.push
		b.yaw = q[1]
		b.rock = maxf(0.0, b.rock - 0.35 * dt)
		b.mood = maxf(0.0, b.mood - dt)
		b.last += dt


## Whoever is sailing right where you are about to start, or in front of your nose, goes somewhere else on their stretch.
func make_room(me: Vector2, clock: float) -> void:
	for b in boats:
		var old: float = b.phase
		for i in 6:
			if spot(b, clock)[0].distance_to(me) > 17.0: break
			b.phase = fposmod(b.phase + 0.11, 1.0)
		if b.phase != old: b.push = Vector2.ZERO


func near(me: Vector2, reach: float) -> Array:
	if not visible: return []
	return boats.filter(func(b): return b.pos.distance_squared_to(me) < reach * reach)


func _build(b: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = b.seed
	var k: Dictionary = KINDS[b.kind]
	var node := Node3D.new()
	var m: Node3D = load("res://models/%s.glb" % b.kind).instantiate()
	node.add_child(m)
	if b.kind == "rondvaart": m.scale.y = 0.9
	add_child(node)
	b.node = node
	b.crew = []
	for s in k.seats:
		var who := Person.new()
		m.add_child(who)
		var outfit: String = ["man", "woman", "tourist"][rng.randi() % 3]
		if s[2] in ["paddle", "sup"]: outfit = "paddler" if s[2] == "paddle" else "swimmer"
		if s[2] == "stand": outfit = "man"
		var cloth: Array = Person.shirt(b.seed / 7 + b.crew.size() * 3) if outfit in ["man", "woman", "tourist"] else [false, 0]
		who.wear(outfit, {0: SKINS[rng.randi() % SKINS.size()], 1: TOPS[rng.randi() % TOPS.size()], 2: Color(0.62, 0.56, 0.44) if rng.randf() < 0.5 else Color(0.20, 0.28, 0.42), 3: Color(0.75, 0.74, 0.70), 4: HAIRS[rng.randi() % HAIRS.size()], 5: Color(0.86, 0.74, 0.46), 8: Color(0.90, 0.72, 0.10) if outfit == "paddler" else Color(0.90, 0.87, 0.80)}, cloth[0], [], cloth[1])
		var c := {"who": who, "seat": s[0], "yaw": s[1], "sort": s[2], "phase": rng.randf() * TAU, "phone": rng.randf() < 0.45, "tool": null}
		if s[2] in ["paddle", "sup"]:
			c.tool = Node3D.new()
			m.add_child(c.tool)
			var long := 1.35 if s[2] == "paddle" else 2.0
			World.add(c.tool, World.cyl(0.016, long), World.material(Color(0.60, 0.42, 0.24)), Vector3(0, -long * 0.5 + 0.03, 0))
			World.add(c.tool, World.box(0.17, 0.42, 0.02), World.material(Color(0.85, 0.32, 0.12)), Vector3(0, -long - 0.15, 0))
		elif c.phone and s[2] == "sit":
			c.tool = World.add(m, World.box(0.075, 0.15, 0.012), World.material(Color(0.06, 0.06, 0.08)), Vector3.ZERO)
		b.crew.append(c)
		_sit(c, b, 0.0, 0.0, Vector3(0, 1, -30), true)


## me: the player, in the coordinates of this boat.
func _sit(c: Dictionary, b: Dictionary, t: float, dt: float, me: Vector3, at_once := false) -> void:
	var seat: Vector3 = c.seat
	var p := {}
	var turn: float = c.yaw
	var close := me.length() < 30.0
	var to := atan2(-(me.x - seat.x), -(me.z - seat.z))
	var angry: bool = b.mood > 0.0
	var ph: float = t + c.phase
	match c.sort:
		"paddle", "sup":
			var stand: bool = c.sort == "sup"
			var beat: float = t * (2.6 if not stand else 2.1) + (0.0 if stand else 0.3 * seat.z)
			var side := 1.0 if fmod(beat, TAU * 8.0) < TAU * 4.0 else -1.0
			var s := sin(beat)
			var down := cos(beat)
			var h := 1.05 if stand else 0.42
			var top := seat + Vector3(side * 0.10, h + 0.34 + 0.05 * down, -0.42 + 0.14 * s)
			var low := seat + Vector3(side * 0.40, h - 0.16 + 0.10 * down, -0.40 - 0.24 * s)
			if angry: top.y += 0.5
			p.hip = seat + (Vector3(0, 0.90, 0.05) if stand else Vector3(0, 0.11, 0))
			p.turn = Vector3(-0.06 - 0.10 * s, -0.10 * side * s, 0)
			p.bend = Vector3(-0.08 - 0.10 * s, 0.16 * side, 0)
			p.fl = seat + (Vector3(-0.17, 0.085, -0.12) if stand else Vector3(-0.16, -0.10, -0.74))
			p.fr = seat + (Vector3(0.17, 0.085, 0.10) if stand else Vector3(0.16, -0.10, -0.74))
			p.hl = low if side < 0.0 else top
			p.hr = top if side < 0.0 else low
			if not stand: p.knee = Vector3(0, 1, -0.3)
			var tool: Node3D = c.tool
			var line: Vector3 = (c.who.now.hl as Vector3) - c.who.now.hr
			if side > 0.0: line = -line
			tool.position = c.who.now.hr if side < 0.0 else c.who.now.hl
			tool.basis = Basis(Quaternion(Vector3.DOWN, line.normalized() if line.length() > 0.05 else Vector3.DOWN))
		"wheel", "stand":
			p.hip = seat + Vector3(0, 0.12 if c.sort == "wheel" else 0.92, 0.0)
			p.hl = seat + Vector3(-0.16, 0.48 if c.sort == "wheel" else 1.05, -0.42)
			p.hr = seat + Vector3(0.16, 0.48 if c.sort == "wheel" else 1.05, -0.42)
			p.fl = seat + (Vector3(-0.14, -0.45, -0.45) if c.sort == "wheel" else Vector3(-0.12, 0.08, 0))
			p.fr = seat + (Vector3(0.14, -0.45, -0.45) if c.sort == "wheel" else Vector3(0.12, 0.08, 0))
		_:
			var f := Basis(Vector3.UP, turn)
			p.hip = seat + Vector3(0, 0.105, 0)
			p.turn = Vector3(0.05, turn, 0)
			p.fl = seat + f * Vector3(-0.13, -0.28, -0.44)
			p.fr = seat + f * Vector3(0.13, -0.28, -0.40)
			p.hl = seat + f * Vector3(-0.17, 0.20, -0.36)
			p.hr = seat + f * Vector3(0.17, 0.20, -0.36)
			p.knee = Vector3(0, 0.7, -0.7)
			if c.sort == "helm": p.hl = seat + Vector3(-0.12, 0.42, 0.10)
			elif angry:
				p.hr = seat + f * Vector3(0.30, 1.05 + 0.10 * sin(ph * 15.0), -0.15)
			elif close and c.phone:
				var way := Basis(Vector3.UP, clampf(angle_difference(turn, to), -1.0, 1.0) + turn)
				p.hl = seat + way * Vector3(-0.05, 0.78, -0.40)
				p.hr = seat + way * Vector3(0.06, 0.78, -0.40)
			elif close:
				p.hr = seat + f * Vector3(0.36 + 0.12 * sin(ph * 8.0), 1.12, -0.10)
				p.pr = Vector3(0, 0, -1)
			if c.phone and c.tool:
				c.tool.position = (c.who.now.hl + c.who.now.hr) * 0.5 + Vector3(0, 0.05, 0)
				c.tool.rotation.y = to if close else turn
				c.tool.rotation.x = 0.0 if close else -1.0
	var look := clampf(angle_difference(turn, to), -1.25, 1.25) if me.length() < 55.0 else 0.3 * sin(ph * 0.35)
	p.look = Vector3(0.02 * sin(ph * 1.3), look, 0)
	if at_once: c.who.snap(p)
	else: c.who.pose(p, dt, 9.0)


func update(dt: float, t: float, me: Vector3) -> void:
	_frame += 1
	var at := Vector2(me.x, me.z)
	var made := false
	for b in boats:
		var far: float = b.pos.distance_to(at)
		if far > SIGHT:
			if b.node:
				if far > SIGHT + 40.0:
					b.node.queue_free()
					b.node = null
					b.crew = []
				else: b.node.visible = false
			continue
		if not b.node:
			# One new boat at a time, so nothing stutters.
			if made: continue
			made = true
			_build(b)
		b.node.visible = true
		var sway: float = (0.02 + 0.16 * b.rock) * sin(t * 2.6 + b.id)
		b.node.transform = Transform3D(Basis(Vector3.UP, b.yaw) * Basis(Vector3.BACK, sway + Capsize.roll(b)) * Basis(Vector3.RIGHT, 0.5 * sway * sin(t * 1.7)), Vector3(b.pos.x, Map.wave(b.pos, t) + 0.02, b.pos.y))
		if far < 45.0 or (_frame + b.id) % 4 == 0:
			var local: Vector3 = b.node.transform.affine_inverse() * me
			for c in b.crew:
				_sit(c, b, t, dt if far < 45.0 else dt * 4.0, local)
