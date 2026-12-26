extends Node3D
## Four friends on an inflatable banana behind your boat, and you try to throw them off. In a bend it swings out wide and
## their grip runs out, the one at the back first. Whoever lies in the water has to be fetched: throttle back, sail past.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Line = preload("res://scripts/line.gd")
const Mate = preload("res://scripts/mate.gd")

const TIME := 90.0
const ROPE := 8.0
const REACH := 7.5
const CALM := 11.0
## Where they sit, front to back, and how well each of them can hold on.
const SEATS := [-1.05, -0.25, 0.55, 1.35]
const HOLD := [1.0, 0.86, 0.74, 0.62]
## So long after the last one it still counts as one throw.
const TOGETHER := 1.3
const WORTH := [0, 200, 600, 1200, 2500]
const CALLED := ["", "Eentje eraf!", "Twee tegelijk!", "Drie in een klap!", "STRIKE!"]
## Points for one, two and three stars.
const STARS := [3000, 8000, 15000]
const SCARED := ["\"Niet zo wild!\"", "\"Ik glijd!\"", "\"Hou me vast!\"", "\"Mijn handen!\""]
const DONE := ["\"Nog een keer!\"", "\"Ik zie mijn broek drijven!\"", "\"Blub!\"", "\"Dat was mijn goede knie!\"", "\"Wie stuurt er eigenlijk?\"", "\"Mijn bril!\""]
const BACK := ["\"Nu rustig, hè?\"", "\"Schuif eens op!\"", "\"Ik zit!\"", "\"Harder deze keer!\""]

const SNAPS := ["De banaan, vlak voor de klap.", "Ze zaten net zo lekker.", "Vier man erop. Even."]

var main: Node
var on := false
var left := 0.0
## The four: [who, state, grip, pos, y, v, vy, t, node]. State: on, fly, swim, climb.
var folk: Array = []
var pos := Vector2.ZERO
var y := 0.0
var thrown := 0
var most := 0
var _v := Vector2.ZERO
var _vy := 0.0
var _air := false
var _cross := 0.0
var _since := 0.0
var _dry := 0.0
var _yaw := 0.0
var _lean := 0.0
var _was := Vector2.ZERO
var _was_y := 0.0
var _row := 0
var _row_t := 0.0
var _said := 0.0
var _hurry := 0.0
var _told := false
## One photo each time.
var _shot := false
var _t := 0.0
var _model: Node3D
var _rope: MeshInstance3D
var _push := 0.0
var _old := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	visible = false


func _build() -> void:
	_model = load("res://models/banaan.glb").instantiate()
	add_child(_model)
	_rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	_rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lies ready behind the boat, with everybody on it.
## skip: who steers, and so is not on it.
func begin(boat, long := TIME, skip := -1) -> void:
	if not _model: _build()
	stop()
	on = true
	visible = true
	left = long
	thrown = 0
	most = 0
	_row = 0
	_t = 0.0
	_said = 0.0
	_told = false
	_shot = false
	_put_behind(boat)
	var five := range(Mate.FRIENDS.size())
	five.remove_at(skip if skip >= 0 else _rng.randi() % five.size())
	for i in 4:
		var p := Person.new()
		add_child(p)
		Mate.dress(p, five[i])
		folk.append({"who": five[i], "state": "on", "grip": 1.0, "pos": pos, "was": pos, "y": 0.0, "was_y": 0.0, "v": Vector2.ZERO, "vy": 0.0, "t": 0.0, "node": p})
		p.pose(_sit(0.0, 0.0, 0.0), 1.0, 90.0)


func stop() -> void:
	on = false
	visible = false
	for f in folk: f.node.queue_free()
	folk.clear()


func _put_behind(boat) -> void:
	var fwd := Boat.dir(boat.yaw)
	pos = boat.pos - fwd * (2.2 + ROPE * 0.95)
	_was = pos
	_v = fwd * boat.speed
	_yaw = boat.yaw
	y = 0.0
	_was_y = 0.0
	_vy = 0.0
	_air = false
	_dry = 0.0
	_lean = 0.0


func aboard() -> int: return folk.filter(func(f): return f.state in ["on", "climb"]).size()


func step(dt: float, boat) -> void:
	if not on: return
	_was = pos
	_was_y = y
	_t += dt
	_said = maxf(0.0, _said - dt)
	left -= dt
	_ride(dt, boat)
	for f in folk:
		f.was = f.pos
		f.was_y = f.y
		f.t += dt
		match f.state:
			"fly": _fly(f, dt)
			"swim": _swim(f, boat)
			"climb":
				if f.t > 0.5: f.state = "on"
	if _row > 0:
		_row_t -= dt
		if _row_t <= 0.0: _count_up()


## The time is up: what still hangs in the air counts.
func finish() -> void:
	if _row > 0: _count_up()
	on = false


func _earn(what: String, points: int) -> void:
	main.score += points
	if points >= 200:
		main.hud.praise.praise(what, "+%d" % points, Color(1.0, 0.55, 0.13), 30 + mini(points / 20, 50))
		main.sound.one("point", 0.9 + 0.12 * _row, 0.8)
	else: main.hud.say(what, "+%d" % points)


## The throw is over: the more at once, the better.
func _count_up() -> void:
	most = maxi(most, _row)
	_earn(CALLED[_row], WORTH[_row])
	if _row == 4: main.prizes.add("strike")
	_row = 0
	if aboard() == 0: main.hud.say("De banaan is leeg", "Gas los en haal ze op")
	elif not _told:
		_told = true
		main.hud.say("Haal je vriend op", "Gas los en vaar er vlak langs")


func _floor(boat, across: float, along: float) -> float:
	var crest: float = 0.9 + along / maxf(boat.speed, 6.0) * 1.9
	var h: float = boat.type.wake * exp(-pow((absf(across) - crest) / 0.6, 2.0)) * clampf(boat.speed / 14.0, 0.0, 1.0)
	return maxf(Map.wave(pos, boat.time) * 0.6 + h, Map.ramp(pos))


func _ride(dt: float, boat) -> void:
	var fwd := Boat.dir(boat.yaw)
	var stern: Vector2 = boat.pos - fwd * 2.2
	if pos.distance_to(stern) > 30.0: _put_behind(boat)
	var pull: Vector2 = Boat.dir(boat.vel_yaw) * boat.speed
	var bank := Map.water_distance(pos)
	_since += dt
	if not _air:
		# It slides sideways a long time: that is the joke of it.
		_v *= exp(-0.5 * dt)
		if bank > -2.2: _v -= Map.to_bank(pos) * (bank + 2.2) * 11.0 * dt
	pos += _v * dt
	var out := pos - stern
	var n := out / maxf(out.length(), 0.01)
	if out.length() > ROPE:
		pos = stern + n * ROPE
		var away: float = (_v - pull).dot(n)
		if away > 0.0: _v -= n * away
	var side := n.orthogonal()
	# What they feel: how hard the banana is thrown sideways.
	_push = lerpf(_push, absf((_v - _old).dot(Boat.dir(_yaw).orthogonal())) / dt, 1.0 - exp(-9.0 * dt))
	_old = _v
	# The tube brakes sideways as well, and never goes much more than half as fast again as the boat.
	if not _air: _v -= side * (_v - pull).dot(side) * 0.9 * dt
	_v = _v.limit_length(maxf(_v.length() - 30.0 * dt, boat.speed * 1.55 + 2.0))
	var swing := absf((_v - pull).dot(side))
	var rel: Vector2 = pos - boat.pos
	var across := rel.cross(fwd)
	var along := absf(rel.dot(fwd))
	var over: float = absf(across) - (0.9 + along / maxf(boat.speed, 6.0) * 1.9)
	var s := _floor(boat, across, along)
	var jolt := 0.0
	if _air:
		_vy -= Boat.GRAVITY * dt
		y += _vy * dt
		if y <= s:
			jolt = clampf(-_vy * 0.05, 0.0, 0.3)
			y = s
			_air = false
			_vy = 0.0
			main._drip(Vector3(pos.x, 0.1, pos.y), 0.8)
	elif s < y - 0.35 or signf(over) != signf(_cross) and swing > 3.6 and boat.speed > 11.0 and _since > 1.1:
		_air = true
		_since = 0.0
		_vy = clampf(1.8 + 0.34 * swing, 2.6, 5.4)
		y += 0.03
		main.sound.one("whoosh", _rng.randf_range(0.8, 0.95), 0.4)
	else: y = move_toward(y, s, 6.0 * dt)
	_cross = over
	_lean = lerpf(_lean, clampf((_v - pull).dot(Boat.dir(_yaw).orthogonal()) / 11.0, -1.0, 1.0), 1.0 - exp(-6.0 * dt))
	_hold_on(dt, jolt)
	_dry = _dry + dt if bank > -0.1 and y < 0.6 else 0.0
	if _dry > 0.6: _bump("De kant!", 4, boat)
	elif y < 1.0:
		for b in Map.near(pos, "house") + Map.near(pos, "block") + boat.around:
			var d := pos - Vector2(b[0], b[1])
			var u := Vector2(sin(b[2]), cos(b[2]))
			var deep := Vector2(b[4] * 0.5 + 0.5 - absf(d.dot(u)), b[3] * 0.5 + 0.5 - absf(d.cross(u)))
			if deep.x <= 0.0 or deep.y <= 0.0 or y >= (b[5] if b[5] is float else 4.5): continue
			var off: Vector2 = u * signf(d.dot(u)) if deep.x < deep.y else -u.orthogonal() * signf(d.cross(u))
			var into := -_v.dot(off)
			pos += off * minf(deep.x, deep.y)
			if into > 0.0: _v += off * into * 1.3
			if into > 7.0: _bump("Bonk!", 2, boat)
			break


## Swinging out hard costs grip, a landing takes a bite out of it, and sailing quietly gives it back.
func _hold_on(dt: float, jolt: float) -> void:
	var worst := 1.0
	for i in folk.size():
		var f: Dictionary = folk[i]
		if f.state != "on" or _t < 3.0: continue
		var hard: float = maxf(0.0, _push - 5.0 - 10.0 * HOLD[i]) * 0.036
		f.grip = clampf(f.grip + (0.30 if hard <= 0.0 and not _air else -hard) * dt - jolt * (1.5 - HOLD[i]), 0.0, 1.0)
		worst = minf(worst, f.grip)
		if f.grip <= 0.0: _off(f)
	if worst < 0.4 and worst > 0.0 and _said <= 0.0:
		_said = 5.0
		main.life.shout.call_out(SCARED[_rng.randi() % SCARED.size()].replace("\"", ""), Vector3(pos.x, y + 2.2, pos.y))


func _off(f: Dictionary) -> void:
	f.state = "fly"
	f.t = 0.0
	f.pos = _seat(folk.find(f))
	f.was = f.pos
	f.y = y + 0.4
	f.was_y = f.y
	var out := Boat.dir(_yaw).orthogonal() * signf(_v.dot(Boat.dir(_yaw).orthogonal()))
	f.v = _v * 0.62 + out * _rng.randf_range(1.0, 4.0)
	f.vy = _rng.randf_range(4.2, 6.0)
	thrown += 1
	_row = mini(_row + 1, 4)
	_row_t = TOGETHER
	main.prizes.add("banaan")
	main.sound.one("whoosh", _rng.randf_range(0.75, 1.05), 0.7)


## Into something hard: that does not earn a thing.
func _bump(why: String, many: int, boat) -> void:
	var at := pos
	for i in range(folk.size() - 1, -1, -1):
		if many > 0 and folk[i].state == "on":
			many -= 1
			_off(folk[i])
			thrown -= 1
	_row = 0
	if why == "De kant!": _put_behind(boat)
	if Map.water_distance(pos) > -0.6: pos = at
	if _said <= 0.0 or why == "De kant!":
		_said = 3.0
		main.hud.say(why, "Eraf gooien telt alleen op het water")
	main.sound.one("thud", 0.8, 0.7)


## From close by, in front and on the side where they fly: two in the air and the rest with their eyes shut.
func _picture(f: Dictionary) -> void:
	_shot = true
	var way := Boat.dir(_yaw)
	var out := way.orthogonal() * signf((f.pos - pos).dot(way.orthogonal()) + 0.001)
	var from: Vector2 = pos + way * 5.2 + out * 3.4
	var mid: Vector2 = pos.lerp(f.pos, 0.35)
	main.sound.one("click", 0.7)
	main.hud.album.take(Vector3(from.x, y + 1.5, from.y), Vector3(mid.x, y + 0.95, mid.y), 36.0, SNAPS[_rng.randi() % SNAPS.size()])


func _fly(f: Dictionary, dt: float) -> void:
	if _row >= 2 and not _shot and f.t > 0.2: _picture(f)
	f.vy -= Boat.GRAVITY * dt
	f.y += f.vy * dt
	var next: Vector2 = f.pos + f.v * dt
	if Map.water_distance(next) < -0.7: f.pos = next
	else:
		f.v = -f.v * 0.3
		if Map.water_distance(f.pos) > -0.7: f.pos -= Map.to_bank(f.pos) * 5.0 * dt
	if f.y > 0.0 or f.vy >= 0.0: return
	f.y = 0.0
	if f.vy < -3.0 and f.v.length() > 5.0:
		f.vy = 2.4
		f.v *= 0.55
		main._drip(Vector3(f.pos.x, 0.1, f.pos.y), 0.6)
		return
	if Map.water_distance(f.pos) > -0.7: return
	f.state = "swim"
	f.t = 0.0
	main._drip(Vector3(f.pos.x, 0.1, f.pos.y), 1.0)
	main.sound.one("splash", _rng.randf_range(0.9, 1.1), 0.7)
	if _said <= 0.0:
		_said = 2.5
		main.life.shout.call_out(DONE[_rng.randi() % DONE.size()].replace("\"", ""), Vector3(f.pos.x, 1.8, f.pos.y))


func _swim(f: Dictionary, boat) -> void:
	f.y = 0.0
	if f.t < 0.8: return
	if minf(f.pos.distance_to(boat.pos), f.pos.distance_to(pos)) > REACH: return
	if boat.speed > CALM:
		if _hurry < _t:
			_hurry = _t + 4.0
			main.hud.say("Te hard!", "Gas los, dan klimmen ze er weer op")
		return
	f.state = "climb"
	f.grip = 1.0
	f.t = 0.0
	main.sound.one("krat", _rng.randf_range(1.1, 1.3), 0.6)
	_earn("%s zit weer" % Mate.FRIENDS[f.who].name, 50)
	if aboard() == 4: main.hud.say("Iedereen zit!", BACK[_rng.randi() % BACK.size()])


func _seat(i: int) -> Vector2:
	return pos - Boat.dir(_yaw) * SEATS[i]


## Where to go: the nearest one in the water.
func target():
	if not on: return null
	var best = null
	for f in folk:
		if f.state == "swim" and (best == null or f.pos.distance_squared_to(main.boat.pos) < best.distance_squared_to(main.boat.pos)): best = f.pos
	return best


func dots() -> Array:
	return folk.filter(func(f): return f.state in ["swim", "fly"]).map(func(f): return [f.pos, Color(1.0, 0.55, 0.13), 6.0]) if on else []


func line() -> String: return "Op de banaan  %d / 4" % aboard()


func room() -> float: return 0.72 if visible else 0.0


func stars(points: int) -> int: return STARS.filter(func(q): return points >= q).size()


## Astride, both hands on the strap; the less grip, the further they hang out.
func _sit(hang: float, up: float, shiver: float) -> Dictionary:
	var h := hang * 0.34
	return {"hip": Vector3(h * 0.7, 0.70 + 0.16 * up, 0.0), "turn": Vector3(-0.22, 0, -hang * 0.55), "bend": Vector3(-0.30 - 0.2 * absf(hang), 0, -hang * 0.35), "look": Vector3(0.30, hang * 0.3, 0),
		"fl": Vector3(-0.42, 0.20 + 0.30 * up + maxf(0.0, hang) * 0.35, 0.05), "fr": Vector3(0.42, 0.20 + 0.30 * up + maxf(0.0, -hang) * 0.35, 0.05), "knee": Vector3(0, 0.1, -1), "tip": -0.4,
		"hl": Vector3(-0.12, 0.74 + shiver, -0.42), "hr": Vector3(0.12, 0.74 - shiver, -0.42), "pl": Vector3(0, -1, 0), "pr": Vector3(0, -1, 0)}


func update(dt: float, boat) -> void:
	if not visible: return
	var k := Engine.get_physics_interpolation_fraction()
	var p := _was.lerp(pos, k)
	var high := lerpf(_was_y, y, k)
	var from: Vector3 = main.body.global_transform * (boat.type.tow as Vector3)
	var way := Vector2(from.x, from.z) - p
	if _v.length() > 2.0: way = way.normalized() + _v.normalized() * 0.5
	_yaw = lerp_angle(_yaw, atan2(-way.x, -way.y), 1.0 - exp(-7.0 * dt))
	var nose := clampf(_vy * 0.05, -0.2, 0.3) if _air else 0.04 + 0.02 * sin(_t * 7.0)
	var turn := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, nose) * Basis(Vector3.BACK, -0.38 * _lean)
	_model.transform = Transform3D(turn, Vector3(p.x, high - 0.02, p.y))
	Line.lay(_rope.mesh, from, _model.transform * Vector3(0, 0.42, -2.2), 0.05 + 1.0 * clampf(1.0 - Vector2(from.x, from.z).distance_to(p) / (ROPE + 1.0), 0.0, 1.0))
	for i in folk.size():
		var f: Dictionary = folk[i]
		var fig: Node3D = f.node
		var at: Vector2 = (f.was as Vector2).lerp(f.pos, k)
		var h: float = lerpf(f.was_y, f.y, k)
		match f.state:
			"on", "climb":
				var seat := Transform3D(turn, _model.transform * Vector3(0, 0, SEATS[i]))
				var weak: float = 1.0 - f.grip
				if f.state == "climb":
					var c := smoothstep(0.0, 0.5, f.t)
					seat.origin = Vector3(at.x, 0.0, at.y).lerp(seat.origin, c) + Vector3(0, sin(c * PI) * 0.9, 0)
				fig.transform = seat
				fig.pose(_sit(clampf(_lean * (0.5 + 1.1 * weak), -1.3, 1.3), 1.0 if _air else 0.0, 0.03 * weak * sin(_t * 23.0 + i)), dt, 12.0)
			"fly":
				fig.transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -f.t * 7.5), Vector3(at.x, h + 0.4, at.y))
				fig.pose({"hip": Vector3(0, 0.55, 0), "hl": Vector3(-0.7, 1.3, 0.1), "hr": Vector3(0.7, 1.3, -0.1), "fl": Vector3(-0.45, -0.1, 0.2), "fr": Vector3(0.45, -0.1, -0.2)}, dt, 14.0)
			"swim":
				var to: Vector2 = boat.pos - at
				var wave := 0.16 * sin(f.t * 9.0 + i)
				fig.transform = Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.y)), Vector3(at.x, Map.wave(at, boat.time) - 1.22 + 0.05 * sin(f.t * 3.0 + i), at.y))
				fig.pose({"hip": Vector3(0, 0.9, 0.05), "look": Vector3(0.15, 0, 0), "fl": Vector3(-0.15, 0.1, 0.1 * sin(f.t * 5.0)), "fr": Vector3(0.15, 0.1, -0.1 * sin(f.t * 5.0)), "hl": Vector3(-0.55, 1.28, -0.15), "hr": Vector3(0.36 + wave, 2.0, 0.0)}, dt, 9.0)
