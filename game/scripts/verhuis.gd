extends Node3D
## Moving house, the way it goes here: everything on a barge behind your boat, and through the village. Nothing is tied
## down. In a fast bend it slides, over the edge it goes swimming; whoever throttles back can pick it up again.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Line = preload("res://scripts/line.gd")
const Mate = preload("res://scripts/mate.gd")

const ROPE := 2.6
const HALF := 2.75
const DECK := 0.41
const REACH := 7.5
const CALM := 11.0
## From where to where along the route, and the seconds that are fine.
const TRIPS := {
	"belt": {"name": "Belt-Schutsloot", "from": 57, "to": 252, "par": 56.0, "who": "Sjaak"},
	"giethoorn": {"name": "Giethoorn", "from": 72, "to": 262, "par": 70.0, "who": "Tante Truus"},
	"kalenberg": {"name": "Kalenberg", "from": 22, "to": 218, "par": 66.0, "who": "De brugwachter"},
}
## What there is to move: where it stands, how much of a push it can take, what it is worth, and what it stands on.
const GOODS := [
	["bed", "Het bed", Vector2(0.0, 1.55), 9.2, 200, -1, 0.38],
	["bank", "De bank", Vector2(0.0, 1.55), 8.2, 300, 0, 0.0],
	["piano", "De piano", Vector2(0.0, -0.35), 10.5, 800, -1, 1.23],
	["palm", "De palm", Vector2(0.40, -0.40), 7.0, 150, 2, 0.0],
	["koelkast", "De koelkast", Vector2(-0.45, -1.65), 8.8, 400, -1, 0.0],
	["klok", "Opa's klok", Vector2(0.45, -1.65), 6.4, 600, -1, 0.0],
]
const LOST := {
	"bed": ["\"Het is een waterbed geworden.\""], "bank": ["\"Ik zat net zo lekker!\"", "\"Hij drijft beter dan jouw boot.\""],
	"piano": ["\"Dat was een lage noot.\"", "\"Watermuziek!\""], "palm": ["\"Hij had toch dorst.\""],
	"koelkast": ["\"Mijn kroketten!\"", "\"Lekker koel zo.\""], "klok": ["\"Hoe laat is het?\" \"Nat.\"", "\"Tijd om te zwemmen.\""]}
const SCARED := ["Rustig aan!", "Dat schuift!", "Denk om opa's klok!", "Niet zo wild!"]

var main: Node
var on := false
## Runs up: whoever is late gets less.
var time := 0.0
var trip: Dictionary = {}
## Each piece: {i, state, at (on the deck), v, pos, was, y, was_y, vy, w (its speed over the water), t, spin, node}. State: on, fly, swim, climb.
var goods: Array = []
var pos := Vector2.ZERO
var yaw := 0.0
var lost := 0
var _was := Vector2.ZERO
var _was_yaw := 0.0
var _v := Vector2.ZERO
var _push := Vector2.ZERO
## How hard it is for what holds on least: from 1 it slides. Quick to rise, slow to fall, so that you see it.
var strain := 0.0
## Above 1 after a lost try in the story: somebody has tied things down.
var firm := 1.0
var _said := 0.0
var _hurry := 0.0
var _hit := 0.0
var _told := false
var _shot := false
var _model: Node3D
var _hull: Node3D
var _rope: MeshInstance3D
var _friend: Person
## How hard a storm shoves from the side.
var wind := 0.0
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	visible = false


func _build() -> void:
	_model = load("res://models/verhuizing.glb").instantiate()
	add_child(_model)
	World.rough(_model)
	_hull = _model.find_child("schuit", true, false)
	_rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.88, 0.78, 0.55), 0.2), Vector3.ZERO)
	_rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_friend = Person.new()
	add_child(_friend)


func begin(boat) -> void:
	if not _model: _build()
	stop()
	on = true
	visible = true
	var tale: Dictionary = main.story.job if main.game == "story" else {}
	trip = tale.get("trip", TRIPS.get(Map.place, TRIPS.belt))
	wind = tale.get("wind", 0.0)
	var mild: int = main.story.mild() if tale else 0
	firm = 1.0 + 0.22 * mild
	wind *= 1.0 - 0.18 * mild
	time = 0.0
	lost = 0
	strain = 0.0
	_said = 0.0
	_told = false
	_shot = false
	_push = Vector2.ZERO
	Mate.dress(_friend, _rng.randi() % Mate.FRIENDS.size())
	for i in GOODS.size():
		goods.append({"i": i, "state": "on", "at": GOODS[i][2], "v": Vector2.ZERO, "pos": Vector2.ZERO, "was": Vector2.ZERO, "y": 0.0, "was_y": 0.0, "vy": 0.0, "w": Vector2.ZERO, "t": 0.0, "spin": 0.0,
			"node": _model.find_child(GOODS[i][0], true, false)})
	_put_behind(boat)


func stop() -> void:
	on = false
	visible = false
	goods.clear()


func _put_behind(boat) -> void:
	yaw = boat.yaw
	pos = _hook(boat) - Boat.dir(yaw) * (ROPE + HALF)
	_was = pos
	_was_yaw = yaw
	_v = Boat.dir(yaw) * boat.speed


func _hook(boat) -> Vector2: return boat.pos - Boat.dir(boat.yaw) * 2.2


func has(what: String) -> bool: return goods.any(func(g): return GOODS[g.i][0] == what and g.state in ["on", "climb"])


func aboard() -> int: return goods.filter(func(g): return g.state in ["on", "climb"]).size()


func step(dt: float, boat) -> void:
	if not on: return
	time += dt
	_said = maxf(0.0, _said - dt)
	_hit = maxf(0.0, _hit - dt)
	_pull(dt, boat)
	var now := 0.0
	for g in goods:
		if g.state == "on": now = maxf(now, _push.length() / GOODS[g.i][3] / firm)
		g.t += dt
		g.was = g.pos
		g.was_y = g.y
		match g.state:
			"on": _slide(g, dt, boat)
			"fly": _fly(g, dt)
			"swim": _swim(g, boat)
			"climb":
				if g.t > 0.6: g.state = "on"
	strain = maxf(now, strain - 0.9 * dt)


## The barge follows like a trailer, and feels every bend, every tug and every bank.
func _pull(dt: float, boat) -> void:
	_was = pos
	_was_yaw = yaw
	var hook := _hook(boat)
	if pos.distance_to(hook) > 25.0: _put_behind(boat)
	var nose := pos + Boat.dir(yaw) * HALF
	var line := hook - nose
	if line.length() > ROPE: nose = hook - line.normalized() * ROPE
	var way := nose - pos
	yaw = lerp_angle(yaw, atan2(-way.x, -way.y), 1.0 - exp(-9.0 * dt))
	pos = nose - Boat.dir(yaw) * HALF
	var jolt := Vector2.ZERO
	# Along the bank it scrapes, and against something hard it bumps.
	for end: float in [1.8, -1.8]:
		var p: Vector2 = pos + Boat.dir(yaw) * end
		var deep := Map.water_distance(p) + 1.1
		if deep > 0.0:
			var off := -Map.to_bank(p)
			pos += off * deep * 0.7
			yaw = lerp_angle(yaw, yaw + Boat.dir(yaw).cross(off) * signf(end) * -0.35 * deep, 0.5)
			if deep > 0.12 and _hit <= 0.0: jolt += off * clampf(deep * 4.0, 0.6, 2.4)
	if _hit <= 0.0:
		for b in Map.near(pos, "house") + Map.near(pos, "block") + boat.around:
			var d := pos - Vector2(b[0], b[1])
			var u := Vector2(sin(b[2]), cos(b[2]))
			var deep := Vector2(b[4] * 0.5 + 1.2 - absf(d.dot(u)), b[3] * 0.5 + 1.2 - absf(d.cross(u)))
			if deep.x <= 0.0 or deep.y <= 0.0: continue
			var off: Vector2 = u * signf(d.dot(u)) if deep.x < deep.y else -u.orthogonal() * signf(d.cross(u))
			pos += off * minf(minf(deep.x, deep.y), 0.6)
			jolt += off * 1.8
			break
	var v := (pos - _was) / dt
	var hard := (v - _v) / dt
	_v = v
	# What stands on it wants to go straight on.
	_push = _push.lerp(_eased(-hard), 1.0 - exp(-7.0 * dt))
	if wind > 0.0:
		# In gusts, always from the same side: you feel it coming.
		var gust := maxf(0.0, sin(time * 0.9) + 0.35 * sin(time * 2.3)) * wind
		pos += Vector2(0.75, 0.66) * gust * 0.22 * dt
		_push += Vector2(0.75, 0.66) * gust * 0.55 * dt * 7.0
	if jolt != Vector2.ZERO:
		_hit = 0.7
		main.sound.one("thud", _rng.randf_range(0.85, 1.05), 0.6)
		for g in goods:
			if g.state == "on": g.v -= _local(jolt) * _rng.randf_range(0.5, 1.0)


## Pulling away and slowing down count for less than a bend: that is what makes it fair.
func _eased(a: Vector2) -> Vector2:
	var f := Boat.dir(yaw)
	return (f * a.dot(f) * 0.36 + f.orthogonal() * a.dot(f.orthogonal()) * 0.8).limit_length(14.0)


## Across and along the deck, seen from the barge.
func _local(p: Vector2) -> Vector2:
	var f := Boat.dir(yaw)
	return Vector2(p.dot(Vector2(-f.y, f.x)), -p.dot(f))


func _world(p: Vector2) -> Vector2:
	var f := Boat.dir(yaw)
	return pos + Vector2(-f.y, f.x) * p.x - f * p.y


func _below(g: Dictionary) -> Dictionary:
	var k: int = GOODS[g.i][5]
	return {} if k < 0 or goods[k].state != "on" or (goods[k].at as Vector2).distance_to(g.at) > 0.75 else goods[k]


func _slide(g: Dictionary, dt: float, boat) -> void:
	var what: Array = GOODS[g.i]
	var push := _local(_push)
	var grip: float = what[3] * firm
	var under := _below(g)
	if (g.v as Vector2).length() < 0.05 and push.length() < grip:
		g.v = Vector2.ZERO
		# When it is quiet, the friend on the barge shoves everything back.
		if boat.speed < CALM: g.at = (g.at as Vector2).move_toward(what[2], 0.30 * dt)
	else:
		g.v += push * dt
		g.v = (g.v as Vector2).move_toward(Vector2.ZERO, grip * 0.80 * dt)
	g.at += g.v * dt
	# What stands on something goes along with it.
	if not under.is_empty(): g.at += under.v * dt
	if absf(g.at.x) > 0.98 or absf(g.at.y) > HALF - 0.1:
		_over(g)
		return
	if absf(g.at.x) > 0.62 and _said <= 0.0:
		_said = 4.0
		main.life.shout.call_out(SCARED[_rng.randi() % SCARED.size()], Vector3(pos.x, 2.8, pos.y))


func _over(g: Dictionary) -> void:
	g.state = "fly"
	g.t = 0.0
	g.pos = _world(g.at)
	g.was = g.pos
	g.y = _height(g)
	g.was_y = g.y
	g.w = _v * 0.55 + (_world(g.at) - _world(Vector2(0, g.at.y))).normalized() * 2.2
	g.vy = 1.6
	g.spin = signf(g.at.x)
	lost += 1
	main.sound.one("whoosh", 0.8, 0.6)
	main.hud.say("%s gaat overboord!" % GOODS[g.i][1], LOST[GOODS[g.i][0]][_rng.randi() % LOST[GOODS[g.i][0]].size()])


## Seen from behind the barge, on the side where it falls: there everything shows its face, and the piece hangs in the air.
func _picture(g: Dictionary) -> void:
	_shot = true
	var f := Boat.dir(yaw)
	var side: Vector2 = Vector2(-f.y, f.x) * g.spin
	var from: Vector2 = pos - f * 5.4 + side * 2.6
	if Map.water_distance(from) > -0.6: from = pos - f * 5.4 + side * 0.4
	var on_it: Vector2 = (g.pos as Vector2).lerp(pos, 0.45)
	main.sound.one("click", 0.7)
	main.hud.album.take(Vector3(from.x, 2.5, from.y), Vector3(on_it.x, 1.0, on_it.y), 46.0, "%s, vlak voor de plons." % GOODS[g.i][1])


func _height(g: Dictionary) -> float:
	var under := _below(g)
	return DECK + (0.0 if under.is_empty() else float(GOODS[under.i][6]))


func _fly(g: Dictionary, dt: float) -> void:
	if not _shot and g.t > 0.16: _picture(g)
	g.vy -= Boat.GRAVITY * dt
	g.y += g.vy * dt
	var next: Vector2 = g.pos + g.w * dt
	if Map.water_distance(next) < -0.9: g.pos = next
	else:
		g.w = -g.w * 0.3
		if Map.water_distance(g.pos) > -0.9: g.pos -= Map.to_bank(g.pos) * 5.0 * dt
	if g.y > -0.2 or g.vy > 0.0: return
	g.y = -0.2
	if Map.water_distance(g.pos) > -0.8 and g.t < 4.0: return
	g.state = "swim"
	g.t = 0.0
	main._drip(Vector3(g.pos.x, 0.1, g.pos.y), 1.6)
	main.sound.one("splash", _rng.randf_range(0.7, 0.9), 0.9)
	if GOODS[g.i][0] == "piano": main.sound.one("gate", 0.45, 0.8)
	if not _told:
		_told = true
		main.hud.say("Haal het weer op", "Gas los en vaar er vlak langs")


func _swim(g: Dictionary, boat) -> void:
	if g.t < 0.8: return
	if minf(g.pos.distance_to(boat.pos), g.pos.distance_to(pos)) > REACH: return
	if boat.speed > CALM:
		if _hurry < time:
			_hurry = time + 4.0
			main.hud.say("Te hard!", "Gas los, dan hijsen we het erop")
		return
	g.state = "climb"
	g.t = 0.0
	g.at = GOODS[g.i][2]
	g.v = Vector2.ZERO
	main.sound.one("krat", _rng.randf_range(0.8, 1.0), 0.8)
	main.hud.say("%s staat er weer op" % GOODS[g.i][1], "Alleen een beetje nat")


func end() -> Vector2: return Map.route[trip.to]


## At the door, and slow enough to unload.
func there(boat) -> bool:
	if not on or boat.pos.distance_to(end()) > 15.0: return false
	if boat.speed <= CALM: return true
	if _hurry < time:
		_hurry = time + 3.0
		main.hud.say("Hier is het!", "Gas los om uit te laden")
	return false


func worth() -> int:
	var sum := 0
	for g in goods:
		if g.state in ["on", "climb"]: sum += GOODS[g.i][4]
	return sum


func early() -> int: return maxi(0, int((trip.par * 1.6 - time) * 20.0 * aboard() / GOODS.size()))


func stars() -> int:
	var n := aboard()
	return 3 if n == GOODS.size() and time <= trip.par else 2 if n >= 5 else 1 if n >= 3 else 0


## Where to go: what floats close by first, then the door.
func target():
	if not on: return null
	var best = null
	for g in goods:
		if g.state == "swim" and g.pos.distance_to(main.boat.pos) < 90.0 and (best == null or g.pos.distance_squared_to(main.boat.pos) < best.distance_squared_to(main.boat.pos)): best = g.pos
	return end() if best == null else best


func dots() -> Array:
	if not on: return []
	return goods.filter(func(g): return g.state in ["swim", "fly"]).map(func(g): return [g.pos, Color(1.0, 0.55, 0.13), 6.0]) + [[end(), Color(0.45, 0.85, 0.45), 7.0]]


func line() -> String: return "Aan boord  %d / %d%s" % [aboard(), GOODS.size(), "   het schuift!" if strain > 1.0 else ""]


func room() -> float: return 0.95 if visible else 0.0


func update(dt: float, boat) -> void:
	if not visible: return
	var k := Engine.get_physics_interpolation_fraction()
	var p := _was.lerp(pos, k)
	var turn_ := lerp_angle(_was_yaw, yaw, k)
	var push := _local(_push)
	var high := Map.wave(p, boat.time) * 0.35 - 0.02
	var deck := Transform3D(Basis(Vector3.UP, turn_) * Basis(Vector3.BACK, clampf(-push.x * 0.006, -0.07, 0.07)) * Basis(Vector3.RIGHT, 0.012 * sin(time * 1.7)), Vector3(p.x, high, p.y))
	_hull.global_transform = deck
	var from: Vector3 = main.body.global_transform * Vector3(0, 0.55, 2.1)
	Line.lay(_rope.mesh, from, deck * Vector3(0, 0.45, -HALF), 0.12)
	for g in goods:
		var n: Node3D = g.node
		var what: Array = GOODS[g.i]
		match g.state:
			"on", "climb":
				# It leans before it goes.
				var lean: Vector2 = (push / float(what[3])).limit_length(1.2) * 0.075
				var at: Vector2 = g.at
				var spot := deck * Transform3D(Basis(Vector3.BACK, -lean.x) * Basis(Vector3.RIGHT, lean.y) * Basis(Vector3.UP, (g.at.x - what[2].x) * 0.35), Vector3(at.x, _height(g), at.y))
				if g.state == "climb":
					var c := smoothstep(0.0, 0.6, g.t)
					spot.origin = Vector3(g.pos.x, 0.0, g.pos.y).lerp(spot.origin, c) + Vector3(0, sin(c * PI) * 1.6, 0)
				n.global_transform = spot
			_:
				var q: Vector2 = (g.was as Vector2).lerp(g.pos, k)
				var h: float = lerpf(g.was_y, g.y, k)
				var roll: float = clampf(g.t * 2.6, 0.0, 1.2) if g.state == "fly" else 1.2 + 0.08 * sin(g.t * 2.0 + g.i)
				if g.state == "swim": h = -0.12 + Map.wave(q, boat.time) + 0.05 * sin(g.t * 1.6 + g.i)
				n.global_transform = Transform3D(Basis(Vector3.UP, turn_ if g.state == "fly" else g.i * 1.3 + g.t * 0.12) * Basis(Vector3.BACK, -roll * (g.spin if g.spin != 0.0 else 1.0)), Vector3(q.x, h, q.y))
	# The friend sits on the sofa, wherever that goes.
	var sofa: Dictionary = goods[1] if goods.size() > 1 else {}
	if sofa.is_empty(): return
	var wet: bool = sofa.state in ["fly", "swim"]
	var seat: Transform3D = sofa.node.global_transform
	_friend.global_transform = Transform3D(Basis(Vector3.UP, seat.basis.get_euler().y + PI), Vector3(seat.origin.x, seat.origin.y + 0.55, seat.origin.z)) if wet else seat * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.38, -0.02, 0.05))
	var fear := clampf(push.length() / 6.0, 0.0, 1.0)
	_friend.pose({"hip": Vector3(0, 0.48, 0.0), "bend": Vector3(-0.10, 0, clampf(push.x * 0.04, -0.3, 0.3)), "look": Vector3(0.05, 0.4 * sin(time * 0.6), 0), "fl": Vector3(-0.16, 0.05, -0.55), "fr": Vector3(0.16, 0.05, -0.55), "knee": Vector3(0, 0.4, -1),
		"hl": Vector3(-0.50, lerpf(0.72, 1.45, fear), -0.15), "hr": Vector3(0.50, lerpf(0.72, 1.35, fear), -0.15)}, dt, 9.0)
