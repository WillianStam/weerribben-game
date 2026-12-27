extends Node3D
## A friend behind your boat, while you sail around freely. Every now and then somebody lies in the water with a board and
## waves. Come past quietly and the rope is theirs. In a bend they swing out wide, over your wake they fly, and when you
## throw them off you go back to fetch them. That is how a summer afternoon on this water goes.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const World = preload("res://scripts/world.gd")
const Crew = preload("res://scripts/crew.gd")
const Person = preload("res://scripts/person.gd")
const Line = preload("res://scripts/line.gd")
const Feest = preload("res://scripts/feest.gd")
const Album = preload("res://scripts/album.gd")

const ROPE := 7.5
## Close enough and slow enough to catch the rope.
const REACH := 7.0
const CALM := 11.0
const FRIENDS := [
	{"name": "Sproet", "board": "kneeboard", "parts": ["eyes", "crop", "bare", "palms", "shorts", "calves", "feet", "vest"], "pattern": 1, "skin": 1, "hair": 3},
	{"name": "Lange", "board": "plank", "parts": ["shades", "long", "bare", "palms", "shorts", "calves", "feet"], "pattern": 2, "skin": 0, "hair": 1},
	{"name": "Krullie", "board": "kneeboard", "parts": ["eyes", "krul", "bare", "palms", "shorts", "calves", "feet", "vest"], "pattern": 3, "skin": 2, "hair": 2},
	{"name": "Bolle", "board": "band", "parts": ["eyes", "beard", "cap", "hair", "bare", "palms", "shorts", "calves", "feet"], "pattern": 0, "skin": 3, "hair": 0},
	{"name": "Slof", "board": "wakeboard", "parts": ["shades", "crop", "bare", "palms", "shorts", "calves", "feet", "vest"], "pattern": 2, "skin": 1, "hair": 4},
]
const ASK := ["\"Hé! Neem me mee!\"", "\"Heb je nog een touw?\"", "\"Ik lig hier al een uur!\""]
const GO := ["\"Vol gas!\"", "\"Niet te zachtjes, hè!\"", "\"Wat kan die bak?\"", "\"Geef 'm van jetje!\""]
const WHEE := ["WHOEHOE!", "Harder!", "Nog zo een!", "Hahaha!", "Jaaaa!"]
const OFF := ["\"Blub. Nog een keer!\"", "\"Mijn zwembroek!\"", "\"Dat deed je expres!\"", "\"Water in mijn neus!\"", "\"Die telt niet!\""]

var main: Node
## "" nobody, "wait" in the water, "tow" behind you, "fly" on the way down, "swim" to be fetched.
var state := ""
var who := 0
var pos := Vector2.ZERO
var y := 0.0
## How far on the rope, in metres, since the last pick-up; and how often thrown off.
var metres := 0.0
var falls := 0
var _crew: Node3D
var _hold: Node3D
var _rope: MeshInstance3D
var _spots: Array = []
var _v := Vector2.ZERO
var _vy := 0.0
var _t := 0.0
var _rest := 4.0
## How often you sailed on: after every time it takes longer before somebody else asks.
var _passed := 0
## One photo for every time you pull somebody along.
var _shot := false
var _beat := 0.0
var _was := Vector2.ZERO
var _was_y := 0.0
var _yaw := 0.0
var _lean := 0.0
var _cross := 0.0
var _far := 0
var _spray: CPUParticles3D
var _since := 0.0
var _dry := 0.0
var _air := false
var _air_t := 0.0
var _air_all := 1.0
var _trick: Array = []
## How much of the turn is done. Pulling on the rope with a hard bend halfway stops it.
var _turned := 0.0
var _asked := false
var _count := 0.0
var _said := 0.0
var _left := Vector2.INF
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	_hold = Node3D.new()
	add_child(_hold)
	_rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	_rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope.visible = false
	visible = false
	# Wide enough for a boat to come round again.
	for i in range(12, Map.route.size() - 4, 14):
		var p: Vector2 = Map.route[i]
		var half := -Map.water_distance(p)
		if half < 3.6: continue
		var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
		var side := Vector2(-d.y, d.x) * (1.0 if i % 28 < 14 else -1.0)
		var at := p + side * minf(half - 2.0, 5.0)
		if Map.water_distance(at) < -1.4: _spots.append(at)
	if Map.place == "belt": _spots.append(Feest.MID + Vector2(2.0, 17.0))


## The same five the whole game through. dry: not in the water, so a shirt instead of the vest.
static func dress(p: Person, n: int, dry := false) -> void:
	# Less than nothing: that is you, and you are dressed already.
	if n < 0: return
	var f: Dictionary = FRIENDS[n]
	var skin: Color = Feest.SKINS[f.skin]
	# Four of the five are in the story as well: the same face, and dry the same clothes as in their drawing.
	var known: Array = Person.WHO.get(f.name.to_lower(), [])
	if known:
		if dry:
			p.wear(f.name.to_lower())
			return
		var ink: Dictionary = known[1]
		p.wear("feest", {0: ink[0], 1: ink[0], 2: ink[1], 3: Color(0.9, 0.88, 0.84), 4: ink[4], 5: Color(0.95, 0.45, 0.10)}, false, f.parts, f.pattern)
		return
	p.wear("feest", {0: skin, 1: Feest.TINTS[[1, 3, 2, 5, 4][n]] if dry else skin, 2: Feest.TINTS[(n * 2 + 1) % 6], 3: Color(0.9, 0.88, 0.84), 4: Feest.HAIRS[f.hair], 5: Color(0.95, 0.45, 0.10)}, false, shirt(n) if dry else f.parts, f.pattern)


static func shirt(n: int) -> Array:
	return FRIENDS[n].parts.filter(func(q): return q != "vest").map(func(q): return "sleeves" if q == "bare" else q)


func name_() -> String: return FRIENDS[who].name


func reset() -> void:
	state = ""
	visible = false
	_rest = 6.0
	_passed = 0
	_left = Vector2.INF
	falls = 0


## Somebody else, in the water at this place.
func appear(at: Vector2, which := -1) -> void:
	who = which if which >= 0 else (who + 1 + _rng.randi() % (FRIENDS.size() - 1)) % FRIENDS.size()
	for c in _hold.get_children(): c.queue_free()
	var f: Dictionary = FRIENDS[who]
	var m: Node3D = load("res://models/%s.glb" % f.board).instantiate()
	m.position.y = 0.06 if f.board != "band" else -0.02
	_hold.add_child(m)
	_crew = Crew.new()
	m.add_child(_crew)
	_crew.ride(f.board)
	dress(_crew.who, who)
	pos = at
	_was = at
	y = 0.0
	_was_y = 0.0
	_v = Vector2.ZERO
	state = "wait"
	_asked = false
	_t = 0.0
	_said = 0.0


## boat: yours. may: sailing around freely, nobody after you.
func step(dt: float, boat, may: bool) -> void:
	_was = pos
	_was_y = y
	_t += dt
	_said = maxf(0.0, _said - dt)
	if not may:
		if state == "tow":
			fall("")
			main.hud.say("%s laat los!" % name_(), "\"Jij bent van de politie, ik niet!\"")
		if state in ["", "wait"]:
			state = ""
			visible = false
		elif state == "fly": _fly(dt)
		_rest = maxf(_rest, 15.0)
		return
	match state:
		"": _look(dt, boat)
		"wait", "swim": _drift(dt, boat)
		"tow": _ride(dt, boat)
		"fly": _fly(dt)


## In the middle of a trick, seen from the back of the boat, where the one with the camera sits.
func _photo(boat) -> void:
	_shot = true
	var from: Vector3 = main.body.global_transform * ((boat.type.tow as Vector3) + Vector3(0.55, 1.0, 0.2))
	main.sound.one("click", 0.7)
	main.hud.album.take(from, Vector3(pos.x, y + 0.8, pos.y), 31.0, Album.PLANK[_rng.randi() % Album.PLANK.size()] % name_())


func _look(dt: float, boat) -> void:
	if main.game == "story" or main.day.on: return
	_rest -= dt
	if _rest > 0.0 or main.life.guests.state == "wait": return
	_rest = 1.0
	var ahead := Boat.dir(boat.vel_yaw)
	var best := Vector2.INF
	var len := 130.0
	for p in _spots:
		var d: float = p.distance_to(boat.pos)
		if d > 28.0 and d < len and (p - boat.pos).dot(ahead) > d * 0.3 and p.distance_to(_left) > 90.0:
			len = d
			best = p
	if best != Vector2.INF: appear(best)


func _drift(dt: float, boat) -> void:
	var d := pos.distance_to(boat.pos)
	y = 0.0
	if d > 150.0 and main.game != "story" and not main.day.on:
		if state == "swim": main.hud.say("%s zwemt wel naar huis" % name_(), "\"Lekker hoor. Fijne vriend.\"")
		_left = pos
		state = ""
		visible = false
		# You sailed on: every time they leave you alone a good while longer.
		_passed = mini(_passed + 1, 6)
		_rest = 25.0 * _passed * sqrt(_passed)
		return
	if d < 45.0 and not _asked:
		_asked = true
		# Twice in the middle of the screen is enough; after that they only call from the bank.
		if state == "wait" and _passed < 2: main.hud.say("%s wil achter de boot" % name_(), "Vaar er rustig langs")
		main.life.shout.call_out(ASK[_rng.randi() % ASK.size()].replace("\"", ""), Vector3(pos.x, 2.0, pos.y))
	if d > 60.0: _asked = false
	if d > REACH or _t < 1.2 or boat.airborne: return
	if boat.speed > CALM:
		if _said <= 0.0:
			_said = 4.0
			main.hud.say("Te hard!", "%s kan het touw niet pakken" % name_())
		return
	state = "tow"
	_shot = false
	_passed = 0
	_t = 0.0
	metres = 0.0
	_far = 0
	_v = Boat.dir(boat.vel_yaw) * boat.speed
	_air = false
	_dry = 0.0
	_since = 0.0
	_vy = 0.0
	if main.day.on: main.day.again()
	main.sound.one("krat", 1.2, 0.6)
	main.hud.say("%s hangt erachter!" % name_(), GO[_rng.randi() % GO.size()])


## Where the water stands for the board: waves, your wake, and a ramp.
func _floor(boat, across: float, along: float) -> float:
	var crest: float = 0.9 + along / maxf(boat.speed, 6.0) * 1.9
	var h: float = boat.type.wake * exp(-pow((absf(across) - crest) / 0.6, 2.0)) * clampf(boat.speed / 14.0, 0.0, 1.0)
	return maxf(Map.wave(pos, boat.time) * 0.6 + h, Map.ramp(pos))


func _ride(dt: float, boat) -> void:
	var fwd := Boat.dir(boat.yaw)
	var stern: Vector2 = boat.pos - fwd * 2.2
	if pos.distance_to(stern) > 30.0:
		# The boat was lifted to somewhere else: the friend as well.
		pos = stern - fwd * ROPE * 0.8
		_was = pos
		_v = fwd * boat.speed
	var pull: Vector2 = Boat.dir(boat.vel_yaw) * boat.speed
	var out := pos - stern
	var n := out / maxf(out.length(), 0.01)
	var side := n.orthogonal()
	var bank := Map.water_distance(pos)
	_since += dt
	_beat += dt * 1.25
	if not _air:
		_v *= exp(-0.45 * dt)
		# With room enough they carve from side to side themselves, away from the bank they steer.
		if boat.speed > 8.0: _v += side * sin(_beat) * 7.5 * clampf((-bank - 2.4) * 0.5, 0.0, 1.0) * dt
		if bank > -2.6: _v -= Map.to_bank(pos) * (bank + 2.6) * 14.0 * dt
	pos += _v * dt
	out = pos - stern
	var len := out.length()
	if len > ROPE:
		n = out / len
		pos = stern + n * ROPE
		var away: float = (_v - pull).dot(n)
		if away > 0.0: _v -= n * away
	var fast := _v.length()
	metres += fast * dt
	# Every 250 metres without a swim is worth more than the last.
	if metres > (_far + 1) * 250.0:
		_far += 1
		main._on_event("%s hangt er nog: %d m" % [name_(), _far * 250], 100 + 50 * mini(_far, 8))
		if _said <= 0.0: main.life.shout.call_out(WHEE[_rng.randi() % WHEE.size()], Vector3(pos.x, y + 2.2, pos.y))
	_count += fast * dt
	if _count > 100.0:
		_count -= 100.0
		main.prizes.add("sleep")
	var rel: Vector2 = pos - boat.pos
	var across := rel.cross(fwd)
	var along := absf(rel.dot(fwd))
	var over: float = absf(across) - (0.9 + along / maxf(boat.speed, 6.0) * 1.9)
	var swing := absf((_v - pull).dot(side))
	var s := _floor(boat, across, along)
	var before := y
	if _air:
		_air_t += dt
		if not _shot and _turned > 0.3 and metres > 40.0: _photo(boat)
		_turned += dt / _air_all * (1.25 - 0.75 * smoothstep(0.55, 0.95, absf(boat.steer)))
		_vy -= Boat.GRAVITY * dt
		y += _vy * dt
		if y <= s: _down(s, swing)
	else:
		var climb := (s - y) / maxf(dt, 0.001)
		# Off the end of a ramp, across the wake, or over a trunk they see coming.
		if s < y - 0.35: _hop(clampf(climb, 4.5, 7.5))
		elif along > 5.0 and signf(over) != signf(_cross) and swing > 3.2 and boat.speed > 11.0 and _since > 1.4: _hop(clampf(2.6 + 0.45 * swing, 3.4, 7.4))
		else:
			y = s
			for l in Map.near(pos, "log"):
				var to := Vector2(l[0], l[1]) - pos
				if fast > 6.0 and absf(to.dot(Boat.dir(l[2]))) < fast * 0.32 and absf(to.cross(Boat.dir(l[2]))) < l[3] + 0.5: _hop(5.2)
	_cross = over
	if absf(y - before) > 1.0 and not _air: y = move_toward(before, y, 1.0)
	_lean = lerpf(_lean, clampf((_v - pull).dot(Boat.dir(_yaw).orthogonal()) / 9.0, -1.0, 1.0), 1.0 - exp(-7.0 * dt))
	# Over the grass for a moment is funny. For longer it hurts.
	if bank > -0.15 and y < 0.6: _dry += dt
	else:
		if _dry > 0.12: main._on_event("Over het gras", 80)
		_dry = 0.0
	if _dry > 0.7: fall("De kant!")
	elif y < 1.0:
		for b in Map.near(pos, "house") + Map.near(pos, "block") + boat.around:
			var d := pos - Vector2(b[0], b[1])
			var u := Vector2(sin(b[2]), cos(b[2]))
			var a := d.dot(u)
			var c := d.cross(u)
			var deep := Vector2(b[4] * 0.5 + 0.3 - absf(a), b[3] * 0.5 + 0.3 - absf(c))
			if deep.x <= 0.0 or deep.y <= 0.0 or y >= (b[5] if b[5] is float else 4.5): continue
			# Along the side of a jetty it only scrapes; straight into it hurts.
			var off: Vector2 = u * signf(a) if deep.x < deep.y else -u.orthogonal() * signf(c)
			var into := -_v.dot(off)
			if into > 7.0 or minf(deep.x, deep.y) > 1.2:
				fall("Bonk!")
				return
			pos += off * minf(deep.x, deep.y)
			if into > 0.0: _v += off * into


func _hop(up: float) -> void:
	if _air: return
	_air = true
	_since = 0.0
	_vy = up
	_air_t = 0.0
	_air_all = 2.0 * up / Boat.GRAVITY
	y += 0.03
	_trick = []
	_turned = 0.0
	if up < 4.2: return
	var book: Dictionary = Rider.BOARDS[FRIENDS[who].board].tricks
	var keys := book.keys()
	_trick = book[keys[_rng.randi() % (4 if up < 5.6 else keys.size())]]
	main.sound.one("whoosh", _rng.randf_range(1.1, 1.3), 0.45)
	if _said <= 0.0:
		_said = 3.0
		main.life.shout.call_out(WHEE[_rng.randi() % WHEE.size()], Vector3(pos.x, y + 2.2, pos.y))


func _down(s: float, _swing: float) -> void:
	y = s
	_air = false
	_vy = 0.0
	main._drip(Vector3(pos.x, 0.1, pos.y), 0.5)
	if _trick.is_empty(): return
	if _turned < 0.78:
		fall("Te hard getrokken!")
		return
	main.prizes.add("vriend")
	main._on_event("%s: %s" % [name_(), _trick[0]], int(_trick[2]) / 2)
	main.sound.one("plop", 0.9, 0.5)


## why: what stopped them; empty when they let go themselves.
func fall(why: String) -> void:
	state = "fly"
	_t = 0.0
	falls += 1
	if main.day.on: main.day.again()
	main.prizes.most("sleepver", int(metres))
	_vy = 4.6
	_v *= 0.55
	_trick = []
	_air = false
	main.sound.one("whoosh", 0.8, 0.7)
	if why == "Te hard getrokken!": main.hud.say(why, "Stuur recht zolang je vriend in de lucht hangt")
	elif why != "": main.hud.say(why, "%s ligt eraf na %d m. Haal je vriend op!" % [name_(), int(metres)] if metres > 60.0 else "%s ligt eraf. Haal je vriend op!" % name_())


func _fly(dt: float) -> void:
	_vy -= Boat.GRAVITY * dt
	y += _vy * dt
	var next := pos + _v * dt
	if Map.water_distance(next) < -0.7: pos = next
	else:
		_v = -_v * 0.3
		if Map.water_distance(pos) > -0.7: pos -= Map.to_bank(pos) * 5.0 * dt
	if y <= 0.0 and _vy < 0.0:
		y = 0.0
		if _vy < -3.0 and _v.length() > 5.0:
			# Once more over the water like a flat stone.
			_vy = 2.6
			_v *= 0.6
			main._drip(Vector3(pos.x, 0.1, pos.y), 0.6)
			return
		if Map.water_distance(pos) > -0.7: return
		state = "swim"
		_t = 0.0
		_asked = true
		main._drip(Vector3(pos.x, 0.1, pos.y), 1.0)
		main.sound.one("splash", 1.0, 0.8)
		main.life.shout.call_out(OFF[_rng.randi() % OFF.size()].replace("\"", ""), Vector3(pos.x, 1.8, pos.y))


## One line for the corner of the screen, or nothing.
func line() -> String:
	return "%s  %d m" % [name_(), int(metres / 10.0) * 10] if state == "tow" else ""


## How far the camera should step back for it, 0 to 1.
func room() -> float: return 1.0 if state == "tow" else 0.0


func dots() -> Array:
	return [[pos, Color(1.0, 0.55, 0.13), 6.0]] if state in ["wait", "swim", "fly"] else []


func update(dt: float, boat) -> void:
	visible = state != ""
	if _spray: _spray.emitting = state == "tow" and not _air and _v.length() > 7.0
	if not visible: return
	var f := Engine.get_physics_interpolation_fraction()
	var p := _was.lerp(pos, f)
	var high := lerpf(_was_y, y, f)
	_rope.visible = state == "tow"
	var fig: Node3D = _crew.who
	if _crew.bar: _crew.bar.visible = state == "tow"
	if state in ["wait", "swim"]:
		var h := Map.wave(p, boat.time)
		var to: Vector2 = boat.pos - p
		_yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), 1.0 - exp(-4.0 * dt))
		# Arms over the board, one hand up.
		_hold.transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(p.x, h - 0.02, p.y))
		var close := to.length() < 60.0
		var wave := 0.16 * sin(_t * 9.0)
		fig.pose({"hip": Vector3(0, -0.25, 0.62), "turn": Vector3(-0.35, 0, 0), "bend": Vector3(-0.1, 0, 0), "look": Vector3(0.4, 0, 0), "fl": Vector3(-0.14, -1.0, 0.95), "fr": Vector3(0.14, -0.95, 1.05), "knee": Vector3(0, 0, -1), "hl": Vector3(-0.20, 0.16, 0.05),
			"hr": Vector3(0.32 + wave, 1.05, 0.25) if close else Vector3(0.20, 0.16, 0.05)}, dt, 9.0)
		return
	if state == "fly":
		var spin := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -_t * 7.0)
		_hold.transform = Transform3D(spin, Vector3(p.x, high + 0.5, p.y))
		fig.pose({"hip": Vector3(0, 0.75, 0), "hl": Vector3(-0.7, 1.5, 0.1), "hr": Vector3(0.7, 1.5, -0.1), "fl": Vector3(-0.4, 0.1, 0.2), "fr": Vector3(0.4, 0.1, -0.2)}, dt, 14.0)
		return
	var from: Vector3 = main.body.global_transform * (boat.type.tow as Vector3)
	var way := Vector2(from.x, from.z) - p
	var course := Vector2(-sin(atan2(-_v.x, -_v.y)), -cos(atan2(-_v.x, -_v.y)))
	if _v.length() > 2.0: way = way.normalized() + course * 0.8
	_yaw = lerp_angle(_yaw, atan2(-way.x, -way.y), 1.0 - exp(-9.0 * dt))
	var turn := Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, -0.42 * _lean)
	var doing := ""
	if _air and not _trick.is_empty():
		var axis: Vector3 = _trick[1]
		if axis.length() > 0.1: turn = turn * Basis(axis.normalized(), TAU * smoothstep(0.05, 0.95, _turned))
		doing = "up"
	_hold.transform = Transform3D(turn, Vector3(p.x, high + 0.02, p.y))
	if not _spray:
		_spray = main.spray.duplicate()
		_spray.amount = 36
		add_child(_spray)
	_spray.transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(p.x, high + 0.05, p.y))
	var handle: Vector3 = _hold.transform.affine_inverse() * from
	_crew.ride_pose(dt, {"steer": _lean, "edge": _lean, "air": _air, "speed": clampf(_v.length() / 20.0, 0.0, 1.0), "trick": doing}, handle)
	Line.lay(_rope.mesh, from, _crew.global_transform * _crew.tie(), 0.08 + (0.3 if _air else 0.0) + 1.2 * clampf(1.0 - Vector2(from.x, from.z).distance_to(p) / ROPE, 0.0, 1.0))
