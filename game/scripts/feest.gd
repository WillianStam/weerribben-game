extends Node3D
## The big raft on blue drums in the top right corner of the lake, on the way to the lock. All your friends are on it,
## their boats lie around it and half of them is in the water. Come alongside and you get a cheer and something to drink.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
static var MID := Vector2(1385, -325)
const FAR := 280.0
const NEAR := 95.0
const DECK := 0.45
const SKINS := [Color(0.80, 0.58, 0.45), Color(0.88, 0.67, 0.54), Color(0.58, 0.38, 0.26), Color(0.76, 0.52, 0.38), Color(0.53, 0.34, 0.24)]
const HAIRS := [Color(0.34, 0.20, 0.10), Color(0.78, 0.60, 0.30), Color(0.12, 0.09, 0.07), Color(0.60, 0.28, 0.12), Color(0.50, 0.38, 0.22)]
const TINTS := [Color(0.10, 0.45, 0.52), Color(0.85, 0.28, 0.20), Color(0.94, 0.74, 0.18), Color(0.20, 0.34, 0.62), Color(0.88, 0.40, 0.58), Color(0.28, 0.52, 0.26)]
## what, where on the raft, which way they face, parts, pattern of the shorts
const FRIENDS := [
	["bar", Vector3(-3.6, DECK, -2.75), PI, ["shades", "snor", "crop", "sleeves", "fists", "trousers", "sneakers"], 3],
	["stool", Vector3(-5.0, 1.10, -1.10), 0.0, ["eyes", "long", "bare", "palms", "shorts", "calves", "feet"], 1],
	["stool", Vector3(-4.25, 1.10, -1.10), 0.0, ["eyes", "crop", "bare", "palms", "shorts", "calves", "feet"], 2],
	["stool", Vector3(-2.75, 1.10, -1.10), 0.0, ["shades", "straw", "hair", "sleeves", "palms", "shorts", "calves", "feet"], 3],
	["sofa", Vector3(0.85, 0.84, -2.15), PI, ["shades", "krul", "bare", "palms", "shorts", "calves", "feet"], 2],
	["sofa", Vector3(1.95, 0.84, -2.15), PI, ["eyes", "staart", "sleeves", "palms", "shorts", "calves", "feet"], 0],
	["sofa", Vector3(-0.68, 0.84, -0.60), -PI * 0.5, ["eyes", "beard", "cap", "hair", "bare", "palms", "shorts", "calves", "feet"], 1],
	["dance", Vector3(1.0, DECK, 1.95), 0.6, ["eyes", "long", "bare", "palms", "shorts", "calves", "feet"], 2],
	["dance", Vector3(2.35, DECK, 2.25), -0.8, ["shades", "crop", "bare", "palms", "slip", "calves", "feet"], 0],
	["cook", Vector3(-1.90, DECK, 1.85), PI, ["eyes", "snor", "schipper", "hair", "bare", "palms", "shorts", "calves", "sneakers"], 3],
	["lie", Vector3(-4.4, 0.60, 1.55), PI, ["shades", "staart", "bare", "palms", "shorts", "calves", "feet"], 1],
	["edge", Vector3(0.0, DECK, 3.72), PI, ["eyes", "krul", "bare", "palms", "shorts", "calves", "feet", "vest"], 0],
	["edge", Vector3(-0.75, DECK, 3.72), PI, ["eyes", "crop", "bare", "palms", "shorts", "calves", "feet"], 2],
	["slide", Vector3(4.4, 0, 0), PI, ["eyes", "crop", "bare", "palms", "shorts", "calves", "feet"], 1],
]
const SWIMMERS := [Vector2(1.2, 7.4), Vector2(-3.6, 7.0), Vector2(-5.4, 8.6), Vector2(7.6, 9.4)]
## Boats tied up around it: model, where, which way the bow points (at the raft), length.
const TIED := [["console", Vector2(9.2, -1.8), PI * 0.5, 5.6], ["boat", Vector2(8.6, 1.9), PI * 0.5 + 0.12, 4.2], ["sloep", Vector2(-9.6, 0.9), -PI * 0.5, 6.2], ["rubber", Vector2(-8.7, -2.6), -PI * 0.5 - 0.10, 4.0], ["zwaan", Vector2(-3.4, -6.6), PI, 3.6], ["speed", Vector2(0.6, -7.4), PI - 0.06, 5.6], ["ski", Vector2(3.9, -6.2), PI + 0.1, 3.0]]

signal arrived
signal moored
signal cheering(at: Vector3)

var _raft: Node3D
var _folk: Array = []
var _wet: Array = []
var _boats: Array = []
var _ring: MeshInstance3D
var _glad := 0.0
var _been := false
var _still := 0.0
var _had := false
var _quiet := 0.0
var _splash := 0.0


func setup() -> void:
	MID = Vector2(1385, -325) if Map.place == "belt" else Vector2(90000, 90000)
	visible = false
	if Map.place != "belt": return
	_raft = load("res://models/eiland.glb").instantiate()
	add_child(_raft)
	World.rough(_raft)
	_raft.position = Vector3(MID.x, 0, MID.y)
	for i in FRIENDS.size():
		var f: Array = FRIENDS[i]
		var who := _friend(i, f[3], f[4])
		_raft.add_child(who)
		_folk.append(who)
	for i in SWIMMERS.size():
		var who := _friend(i + 3, ["eyes", ["long", "crop", "krul", "staart"][i], "bare", "palms", "shorts", "calves", "feet"], i % 3)
		add_child(who)
		_wet.append(who)
	# One of them hangs in a tyre.
	var tube := TorusMesh.new()
	tube.inner_radius = 0.30
	tube.outer_radius = 0.58
	tube.rings = 20
	tube.ring_segments = 9
	_ring = World.add(self, tube, World.material(Color(0.07, 0.07, 0.08), 0.5), Vector3.ZERO)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d in TIED:
		var m: Node3D = load("res://models/%s.glb" % d[0]).instantiate()
		add_child(m)
		_boats.append(m)
		# The line to the raft.
		var bow: Vector2 = d[1] + Vector2(-sin(d[2]), -cos(d[2])) * d[3] * 0.46
		var to := Vector2(clampf(bow.x, -5.9, 5.9), clampf(bow.y, -3.7, 3.7))
		var a := Vector3(MID.x + bow.x, 0.62, MID.y + bow.y)
		var b := Vector3(MID.x + to.x, DECK + 0.05, MID.y + to.y)
		if a.distance_to(b) > 0.15:
			var line := World.add(self, World.cyl(0.018, a.distance_to(b)), World.material(Color(0.86, 0.80, 0.62)), (a + b) * 0.5)
			line.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The diving board, for bommetje.gd.
	var plank := World.add(self, World.box(0.52, 0.07, 2.75), World.material(Color(0.20, 0.52, 0.66)), Vector3(MID.x + 3.1, 0.625, MID.y + 4.25))
	World.add(plank, World.box(0.54, 0.075, 0.30), World.material(Color(0.95, 0.92, 0.84)), Vector3(0, 0, 1.24))
	for z in [2.98, 3.66]: World.add(self, World.box(0.60, 0.18, 0.12), World.material(Color(0.36, 0.24, 0.16)), Vector3(MID.x + 3.1, 0.52, MID.y + z))
	for who in _folk + _wet: who.visibility_range_end = NEAR + 15.0


func _friend(i: int, parts: Array, pattern: int) -> Person:
	var who := Person.new()
	var c: Color = TINTS[i % TINTS.size()]
	who.wear("feest", {0: SKINS[(i * 3) % 5], 1: c if parts.has("sleeves") else SKINS[(i * 3) % 5], 2: TINTS[(i + 2) % TINTS.size()], 3: Color(0.9, 0.88, 0.84), 4: HAIRS[(i * 2) % 5], 5: TINTS[(i + 4) % TINTS.size()]}, false, parts, pattern)
	return who


func reset() -> void:
	_been = false
	_had = false
	_still = 0.0
	_glad = 0.0


func bash() -> void: _glad = 3.0


## boat: yours. may: sailing around freely, so there is something to win.
func step(dt: float, boat, may: bool) -> void:
	_quiet = maxf(0.0, _quiet - dt)
	var d: float = MID.distance_to(boat.pos)
	if d > 60.0:
		_still = 0.0
		return
	if boat.airborne and d < 34.0 and _quiet <= 0.0:
		_quiet = 5.0
		_glad = 2.5
		cheering.emit(Vector3(MID.x + 2.0, 3.0, MID.y + 2.0))
	if not may: return
	if d < 30.0 and not _been:
		_been = true
		_glad = 4.0
		arrived.emit()
	if d < 16.0 and absf(boat.speed) < 2.5 and not _had:
		_still += dt
		if _still > 1.2:
			_had = true
			_glad = 5.0
			moored.emit()


func blocks(at: Vector2) -> Array:
	if at.distance_to(MID) > 60.0: return []
	var out := [[MID.x, MID.y, 0.0, 12.1, 7.6, 1.5, 920]]
	for i in TIED.size():
		var b: Array = TIED[i]
		out.append([MID.x + b[1].x, MID.y + b[1].y, b[2], 1.3 if b[0] == "ski" else 1.8, b[3] - 0.5, 1.3, 921 + i])
	return out


func update(dt: float, t: float, me: Vector3) -> void:
	var far := MID.distance_to(Vector2(me.x, me.z))
	visible = far < FAR
	if not visible: return
	_glad = maxf(0.0, _glad - dt)
	_raft.position.y = Map.wave(MID, t) * 0.4
	_raft.rotation = Vector3(0.006 * sin(t * 0.8), 0, 0.007 * sin(t * 0.95 + 1.0))
	for i in TIED.size():
		var b: Array = TIED[i]
		var p: Vector2 = MID + b[1]
		_boats[i].transform = Transform3D(Basis(Vector3.UP, b[2] + 0.03 * sin(t * 0.4 + i)) * Basis(Vector3.BACK, 0.03 * sin(t * 1.2 + i * 2.0)), Vector3(p.x, Map.wave(p, t) + 0.05, p.y))
	if far > NEAR: return
	var mine := me - _raft.position
	for i in _folk.size(): _act(_folk[i], FRIENDS[i], i, t, dt, mine)
	for i in _wet.size():
		var spot: Vector2 = SWIMMERS[i] + Vector2(cos(t * 0.13 + i * 2.0), sin(t * 0.17 + i)) * 0.9
		var p := MID + spot
		var h := Map.wave(p, t)
		var to := atan2(-(me.x - p.x), -(me.z - p.y))
		var who: Person = _wet[i]
		if i == 2:
			# Bottom in the tyre, legs over the edge.
			who.transform = Transform3D(Basis(Vector3.UP, t * 0.10), Vector3(p.x, h + 0.02, p.y))
			who.pose({"hip": Vector3(0, 0.02, 0.10), "turn": Vector3(0.75, 0, 0), "look": Vector3(-0.3, 0, 0), "fl": Vector3(-0.16, 0.12, -0.92), "fr": Vector3(0.16, 0.10, -0.90), "knee": Vector3(0, 1, 0), "hl": Vector3(-0.52, 0.16, 0.10), "hr": Vector3(0.52, 0.16, 0.10) if _glad <= 0.0 else Vector3(0.35, 0.95, 0.2)}, dt, 8.0)
			_ring.transform = Transform3D(who.basis, who.position + Vector3(0, 0.05, 0))
			continue
		who.transform = Transform3D(Basis(Vector3.UP, to), Vector3(p.x, h - 1.20 + 0.04 * sin(t * 2.6 + i), p.y))
		var wave := 1.0 if _glad > 0.0 or fmod(t + i * 3.1, 9.0) < 2.0 else 0.0
		who.pose({"hl": Vector3(-0.46, 1.17, -0.30 + 0.12 * sin(t * 3.0 + i)), "hr": Vector3(0.46, 1.17, -0.30 - 0.12 * sin(t * 3.0 + i)).lerp(Vector3(0.34 + 0.12 * sin(t * 9.0), 1.98, -0.1), wave), "look": Vector3(0.2, 0, 0)}, dt, 8.0)


func _act(who: Person, f: Array, i: int, t: float, dt: float, me: Vector3) -> void:
	var at: Vector3 = f[1]
	var yaw: float = f[2]
	var b := Basis(Vector3.UP, yaw)
	var ph := t + i * 1.7
	var look := clampf(angle_difference(yaw, atan2(-(me.x - at.x), -(me.z - at.z))), -1.15, 1.15) if me.length() < 45.0 else 0.35 * sin(ph * 0.4)
	var cheer := _glad > 0.0
	var up := b * Vector3(0.32 + 0.08 * sin(ph * 9.0), 1.12, -0.12)
	var p := {"look": Vector3(0, look, 0)}
	match f[0]:
		"stool", "sofa", "edge":
			var drop: float = {"stool": -0.42, "sofa": -0.33, "edge": -0.42}[f[0]]
			var out := -0.34 if f[0] != "sofa" else -0.52
			var kick := 0.10 * sin(ph * 2.0) if f[0] == "edge" else 0.0
			p.hip = at + Vector3(0, 0.11, 0)
			p.turn = Vector3(0.10 if f[0] == "sofa" else -0.05, yaw, 0)
			p.fl = at + b * Vector3(-0.13, drop, out + kick)
			p.fr = at + b * Vector3(0.13, drop, out - kick)
			p.knee = b * Vector3(0, 0.7, -0.7)
			p.hl = at + b * Vector3(-0.20, 0.22, -0.34)
			# A sip now and then.
			p.hr = at + (up if cheer else b * Vector3(0.10, 0.72, -0.26) if fmod(ph, 8.0) < 1.6 else b * Vector3(0.22, 0.34, -0.36))
		"dance", "bar", "cook":
			var swing := 1.0 if f[0] == "dance" else 0.25
			var hop := absf(sin(ph * 4.2)) * (0.07 * swing + (0.10 if cheer else 0.0))
			var way := yaw + 0.5 * sin(ph * 0.7) * swing
			b = Basis(Vector3.UP, way)
			p.look = Vector3(0, look * 0.5, 0)
			p.hip = at + b * Vector3(0.05 * swing * sin(ph * 4.2), 0.91 + hop, 0)
			p.turn = Vector3(0, way, 0.06 * swing * sin(ph * 4.2))
			p.fl = at + b * Vector3(-0.14, 0.08 + hop * 0.6, 0)
			p.fr = at + b * Vector3(0.14, 0.08 + hop * 0.6, 0)
			if f[0] == "dance" or cheer:
				p.hl = at + b * Vector3(-0.36, 1.50 + 0.28 * sin(ph * 4.2), -0.18)
				p.hr = at + b * Vector3(0.36, 1.60 - 0.28 * sin(ph * 4.2), -0.18)
			else:
				p.hl = at + b * Vector3(-0.24, 1.08, -0.32)
				p.hr = at + b * Vector3(0.22 + 0.10 * sin(ph * 2.3), 1.10 + 0.05 * sin(ph * 4.6), -0.42)
		"lie":
			p = {"hip": at + Vector3(0, 0.13, 0), "turn": Vector3(1.12, yaw, 0), "look": Vector3(-0.3, 0, 0), "fl": at + b * Vector3(-0.14, 0.10, -0.80), "fr": at + b * Vector3(0.14, 0.30 if fmod(ph, 12.0) < 6.0 else 0.10, -0.60), "knee": Vector3(0, 1, 0), "hl": at + b * Vector3(-0.20, 0.60, 0.72), "hr": at + b * Vector3(0.36, 0.20, 0.12) if not cheer else at + b * Vector3(0.3, 1.1, 0.4)}
		"slide":
			_slide(who, at, fmod(t, 13.0), dt)
			return
	who.pose(p, dt, 9.0)


## Up the ladder, down the slide, into the water, and back round to the ladder.
func _slide(who: Person, at: Vector3, s: float, dt: float) -> void:
	var x := at.x
	if s < 3.2:
		var h := DECK + 2.0 * clampf(s / 2.8, 0.0, 1.0)
		var beat := sin(s * 9.0) * 0.16
		who.pose({"hip": Vector3(x, h + 0.86, 1.18), "turn": Vector3.ZERO + Vector3(0, PI, 0), "look": Vector3.ZERO, "fl": Vector3(x + 0.13, h + 0.08 + maxf(beat, 0.0), 1.42), "fr": Vector3(x - 0.13, h + 0.08 + maxf(-beat, 0.0), 1.42), "knee": Vector3(0, 0, 1), "hl": Vector3(x + 0.34, h + 1.32 + beat, 1.55), "hr": Vector3(x - 0.34, h + 1.32 - beat, 1.55)}, dt, 18.0)
	elif s < 5.0:
		var k := (s - 3.2) / 1.8
		k *= k
		var z := lerpf(1.8, 5.2, k)
		var y: float = lerpf(2.45, 0.55, smoothstep(0.0, 0.9, k))
		who.pose({"hip": Vector3(x, y + 0.12, z), "turn": Vector3(0.45, PI, 0), "look": Vector3(-0.2, 0, 0), "fl": Vector3(x + 0.12, y - 0.10, z + 0.80), "fr": Vector3(x - 0.12, y - 0.10, z + 0.80), "knee": Vector3(0, 1, 0), "hl": Vector3(x + 0.42, y + 1.1, z - 0.1), "hr": Vector3(x - 0.42, y + 1.1, z - 0.1)}, dt, 24.0)
		_splash = 0.0
	else:
		if _splash == 0.0:
			_splash = 1.0
			var drops := CPUParticles3D.new()
			var bit := World.box(0.11, 0.11, 0.11)
			bit.material = World.material(Color(0.92, 0.95, 0.96), 0.2)
			drops.mesh = bit
			drops.amount = 26
			drops.lifetime = 0.8
			drops.one_shot = true
			drops.explosiveness = 0.95
			drops.direction = Vector3.UP
			drops.spread = 40.0
			drops.initial_velocity_min = 2.0
			drops.initial_velocity_max = 5.0
			drops.position = _raft.position + Vector3(x, 0.1, 5.9)
			drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(drops)
			drops.emitting = true
			drops.finished.connect(drops.queue_free)
		# Swims back round the corner to the little ladder and walks over the deck.
		var k := (s - 5.0) / 8.0
		if k < 0.62:
			var q := Vector2(x, 6.0).lerp(Vector2(1.6, 4.9), smoothstep(0.12, 0.6, k))
			var turn := PI if k < 0.12 else 1.2
			var h := -1.20 + 0.05 * sin(s * 5.0) - 0.5 * maxf(0.0, 1.0 - k * 16.0)
			var f := Basis(Vector3.UP, turn)
			var base := Vector3(q.x, h, q.y)
			who.pose({"hip": base + Vector3(0, 0.93, 0), "turn": Vector3(-0.25, turn, 0), "look": Vector3(0.2, 0, 0), "fl": base + Vector3(-0.1, 0.1, 0), "fr": base + Vector3(0.1, 0.1, 0), "hl": base + f * Vector3(-0.35, 1.15, -0.40 + 0.2 * sin(s * 6.0)), "hr": base + f * Vector3(0.35, 1.15, -0.40 - 0.2 * sin(s * 6.0))}, dt, 14.0)
		else:
			var w := (k - 0.62) / 0.38
			var q := Vector2(1.6, 3.4).lerp(Vector2(x, 1.18), w)
			var f := Basis(Vector3.UP, -0.9)
			var beat := sin(s * 9.0)
			var base := Vector3(q.x, DECK, q.y)
			who.pose({"hip": base + Vector3(0, 0.92, 0), "turn": Vector3(0, -0.9, 0), "look": Vector3.ZERO, "fl": base + f * Vector3(-0.12, 0.08 + 0.08 * maxf(0.0, beat), -0.24 * beat), "fr": base + f * Vector3(0.12, 0.08 + 0.08 * maxf(0.0, -beat), 0.24 * beat), "hl": base + f * Vector3(-0.30, 0.95, 0.2 * beat), "hr": base + f * Vector3(0.30, 0.95, -0.2 * beat)}, dt, 14.0)
