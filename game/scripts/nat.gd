extends Node3D
## Water fight on the lake. Three friends in your boat with a bucket full of balloons, four other boats with the same plan.
## They throw by themselves at whoever is close: you bring them there, and you keep out of the rings on the water.
## Sailing quietly fills the bucket. A drift past somebody, or a jump over them, soaks the lot at once.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Rival = preload("res://scripts/rival.gd")
const Mate = preload("res://scripts/mate.gd")
const Guests = preload("res://scripts/guests.gd")
const Feest = preload("res://scripts/feest.gd")

const TIME := 90.0
const BUCKET := 12.0
const REACH := 19.0
## Below this speed there is a hand free to fill balloons.
const CALM := 12.5
## So many hits and they have had enough.
const SOAKED := 3
const DRY_AGAIN := 9.0
const FALL := 9.0
## Points for one, two and three stars.
const STARS := [2500, 8000, 15000]
## Every boat you soak while you stay dry yourself is worth this much more, up to so many.
const ROW := 200
const MOST := 5
const BOATS := ["boat", "rubber", "visser", "fluister"]
const PAINT := [Color(0.93, 0.24, 0.20), Color(0.98, 0.76, 0.12), Color(0.20, 0.62, 0.95), Color(0.95, 0.40, 0.70)]
const WET := ["Mijn telefoon!", "Koud! Koud!", "In mijn nek!", "Dat was mijn droge shirt!", "Wacht maar!", "Brrr!"]
const DONE := ["Genoeg! Genoeg!", "Wij geven ons over!", "Alles is nat. Alles.", "Heeft iemand een handdoek?"]
const FRESH := ["Wij zijn weer droog!", "Ronde twee!", "Nu pakken we je!"]
const MINE := ["\"Mijn kapsel!\"", "\"Stuur dan ook!\"", "\"Terugpakken!\"", "\"Het loopt in mijn broek!\""]
const OTHERS := ["Hé! Wij doen niet mee!", "Ik zit hier rustig!", "Nou moe!"]

var main: Node
var on := false
var left := 0.0
var bucket := BUCKET
## Boats that gave up, times you got wet yourself, throws and hits.
var drenched := 0
var mine := 0
var thrown := 0
var hits := 0
## Boats soaked since you last got wet, and the best of that.
var row := 0
var longest := 0
## {r: the boat, folk, wet, goal, cool, out, aside, drops, t}
var foes: Array = []
## In the air: {node, p, v, from: -1 you or the number of the boat, ring}
var balls: Array = []
var folk: Array = []
var _throw: Array = []      # per friend of yours: seconds since the last throw, and where to
var _model: Node3D
var _spots: Array[Vector2] = []
var _spare: Array = []
var _rings: Array = []
var _cool := 0.0
var _turn := 0
var _said := 0.0
var _empty := false
var _t := 0.0
var _beat := 0
var _skins: Array = []
var _dry: StandardMaterial3D
var _blue: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	visible = false


## arena: where the others are, when that is not in front of you. who: your friends, by number, for a day out.
func begin(boat, long := TIME, arena := Vector2.INF, who := []) -> void:
	stop()
	if _skins.is_empty():
		for c in PAINT: _skins.append(World.material(c, 0.1))
		_dry = World.material(Color(0.92, 0.93, 0.90))
		_blue = World.material(Color(0.12, 0.50, 0.95), 0.1)
	on = true
	visible = true
	left = long
	bucket = BUCKET
	drenched = 0
	mine = 0
	thrown = 0
	hits = 0
	row = 0
	longest = 0
	_t = 0.0
	_said = 0.0
	_cool = 1.0
	_empty = false
	_spots.clear()
	for q in Map.circuit:
		if q.distance_to(boat.pos if arena == Vector2.INF else arena) < 170.0 and Map.water_distance(q) < -14.0: _spots.append(q)
	_crew(who)
	if arena != Vector2.INF:
		for i in BOATS.size(): _foe(i, _spots[(i * 11) % _spots.size()] if not _spots.is_empty() else arena)
		return
	var way := Boat.dir(boat.yaw)
	for i in BOATS.size(): _foe(i, boat.pos + way * (48.0 + 17.0 * i) + way.orthogonal() * (13.0 if i % 2 else -13.0))


func stop() -> void:
	on = false
	if visible and main.day.on:
		for w in main.life.guests._who:
			if is_instance_valid(w): w.visible = true
	visible = false
	for f in foes: f.r.queue_free()
	foes.clear()
	for w in folk:
		if is_instance_valid(w): w.queue_free()
	folk.clear()
	_throw.clear()
	for b in balls: b.node.queue_free()
	balls.clear()
	for n in _spare + _rings: n.queue_free()
	_spare.clear()
	_rings.clear()


## The time is up: whatever hangs in the air is a wet miss.
func finish() -> void: on = false


## Your friends take the seats there are.
func _crew(who: Array) -> void:
	_model = null
	for c in main.body.get_children():
		if c.has_meta("model") and c is Node3D: _model = c
	if not _model: return
	var first := _rng.randi() % Mate.FRIENDS.size()
	for i in mini(3, Guests.SEATS.get(main.kind, []).size()):
		var p := Person.new()
		_model.add_child(p)
		Mate.dress(p, who[i] if i < who.size() else (first + i) % Mate.FRIENDS.size(), true)
		p.add_child(_balloon(i))
		folk.append(p)
		_throw.append([9.0, Vector2.ZERO])


func _balloon(i: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _round()
	n.material_override = _skins[i % _skins.size()]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static var _shape: SphereMesh
static func _round() -> SphereMesh:
	if not _shape:
		_shape = SphereMesh.new()
		_shape.radius = 0.15
		_shape.height = 0.34
		_shape.radial_segments = 10
		_shape.rings = 6
	return _shape


func _foe(i: int, at: Vector2) -> void:
	var r := Rival.new()
	add_child(r)
	r.build(BOATS[i], "man", {1: PAINT[i], 0: Feest.SKINS[i % 4], 4: Feest.HAIRS[(i + 1) % 5]})
	r._wake.material_override = main.world._shader(World.WAKE)
	r.pos = at
	r.yaw = _rng.randf() * TAU
	r.speed = 7.0
	var who := []
	for s in 2:
		var p := Person.new()
		r.body.get_child(0).add_child(p)
		var parts: Array = Guests.LOOKS[(i * 2 + s) % Guests.LOOKS.size()]
		p.wear("feest", {0: Feest.SKINS[(i + s + 1) % 4], 1: PAINT[i], 2: Feest.TINTS[(i + s) % 6], 3: Color(0.9, 0.88, 0.84), 4: Feest.HAIRS[(i + s * 2) % 5], 5: Color(0.86, 0.74, 0.46)}, false, parts, 0)
		who.append(p)
	# Three drops over the boat tell how wet they are.
	var drops := []
	for k in SOAKED:
		var d := World.add(r.body, _round(), _dry, Vector3((k - 1) * 0.55, 2.75, 0))
		d.scale = Vector3(1.25, 1.35, 1.25)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.append(d)
	foes.append({"r": r, "folk": who, "wet": 0, "goal": at, "cool": 3.0 + i, "out": 0.0, "side": 1.0 if i % 2 else -1.0, "drops": drops, "t": 9.0, "to": Vector2.ZERO, "vel": Vector2.ZERO, "sheet": 0.0, "ring": 0.0})


func step(dt: float, boat) -> void:
	if not on: return
	_t += dt
	left -= dt
	_said = maxf(0.0, _said - dt)
	_cool -= dt
	bucket = minf(BUCKET, bucket + dt * (2.6 if boat.speed < CALM else 0.5))
	if _empty and bucket >= BUCKET * 0.6:
		_empty = false
		main.sound.one("krat", 1.4, 0.5)
	for t in _throw: t[0] += dt
	var way := Boat.dir(boat.vel_yaw)
	for i in foes.size(): _sail(i, dt, boat, way)
	_aim(boat)
	for b in balls.duplicate(): _fly(b, dt, boat)


# ---------------------------------------------------------------- the others

func _sail(i: int, dt: float, boat, way: Vector2) -> void:
	var f: Dictionary = foes[i]
	var r: Node3D = f.r
	f.t += dt
	f.sheet = maxf(0.0, f.sheet - dt)
	var gap: float = r.pos.distance_to(boat.pos)
	var want := 9.0
	if f.out > 0.0:
		# Out of it: away from you, and dry again after a while.
		f.out -= dt
		f.goal = r.pos + (r.pos - boat.pos).normalized() * 30.0
		want = 6.0
		if f.out <= 0.0:
			f.wet = 0
			_paint(f)
			if gap < 60.0: main.life.shout.call_out(FRESH[_rng.randi() % FRESH.size()], Vector3(r.pos.x, 2.6, r.pos.y), r)
	elif gap < 62.0 and i < 3:
		# Comes and sails beside you, a balloon's throw away.
		var to: Vector2 = r.pos - boat.pos
		if absf(to.dot(way.orthogonal())) > 6.0: f.side = signf(to.dot(way.orthogonal()))
		f.goal = boat.pos + way * (8.0 + boat.speed * 0.5) + way.orthogonal() * f.side * (11.0 + 2.0 * i)
		want = clampf(gap * 0.45 + 3.0, 7.0, 15.5) if gap > 6.0 else 14.0
	elif r.pos.distance_to(f.goal) < 14.0 or f.goal == Vector2.ZERO or gap > 62.0 and _rng.randf() < 0.3 * dt:
		f.goal = _spots[_rng.randi() % _spots.size()] if not _spots.is_empty() else boat.pos
		# Never all of them on the far side of the lake.
		if gap > 95.0: f.goal = boat.pos
	var to_: Vector2 = f.goal - r.pos
	var ahead: Vector2 = r.pos + Boat.dir(r.yaw) * 13.0
	if Map.water_distance(ahead) > -5.0 and not _spots.is_empty():
		var near := _spots[0]
		for q in _spots:
			if q.distance_squared_to(r.pos) < near.distance_squared_to(r.pos): near = q
		to_ = near - r.pos
		want = 7.0
	for g in foes:
		var d: Vector2 = r.pos - g.r.pos
		if g != f and d.length() < 11.0: to_ += d.normalized() * 14.0
	r.speed = move_toward(r.speed, want, 6.0 * dt)
	var turn := angle_difference(r.yaw, atan2(-to_.x, -to_.y))
	var step_ := clampf(turn * 1.8, -1.05, 1.05) * dt
	r._face(r.yaw + step_ / maxf(1.0 - exp(-6.0 * dt), 0.01), dt)
	var was: Vector2 = r.pos
	var next: Vector2 = r.pos + Boat.dir(r.yaw) * r.speed * dt
	if Map.water_distance(next) < -1.4: r.pos = next
	else:
		r.pos -= Map.to_bank(r.pos) * 2.0 * dt
		r.speed = 2.0
	# You always win a push: they are lighter.
	if boat.y < 1.2:
		var push: Vector2 = Rival.overlap(Rival.hull(boat), [r.pos, r.yaw, 0.9, 1.6])
		if push != Vector2.ZERO: r.pos += push * 0.6
	# Where they really go, also when you push them along.
	f.vel = f.vel.lerp((r.pos - was) / dt, 1.0 - exp(-10.0 * dt))
	if f.out > 0.0: return
	_specials(f, boat, way, gap)
	f.cool -= dt
	if f.cool > 0.0 or gap > REACH + 2.0 or gap < 4.5 or _t < 4.0: return
	# The longer it lasts, the more they are after you.
	f.cool = _rng.randf_range(2.6, 4.2) * lerpf(1.0, 0.6, clampf(_t / 70.0, 0.0, 1.0))
	f.t = 0.0
	var time := _long(gap)
	var miss := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 2.2)
	var at: Vector2 = boat.pos + way * boat.speed * time + miss
	f.to = at
	_launch(Vector3(r.pos.x, 1.7, r.pos.y), at, time, i)


## The two that need no balloon.
func _specials(f: Dictionary, boat, way: Vector2, gap: float) -> void:
	if f.sheet > 0.0: return
	var to: Vector2 = f.r.pos - boat.pos
	if boat.airborne and boat.y > 0.7 and gap < 3.4:
		f.sheet = 2.5
		_wet(f, SOAKED, "Bom van boven!", 300)
	elif not boat.airborne and boat.speed > 12.0 and absf(boat.slip) > 0.30 and gap < 7.5:
		# The water flies out to the side the stern slides to.
		var out := way.orthogonal() * signf(way.orthogonal().dot(way - Boat.dir(boat.yaw)))
		if to.normalized().dot(out) < 0.25: return
		f.sheet = 2.5
		for k in 2: main._drip(Vector3(boat.pos.x, 0.2, boat.pos.y).lerp(Vector3(f.r.pos.x, 0.6, f.r.pos.y), 0.4 + 0.5 * k), 1.6)
		_wet(f, 2, "De volle laag!", 150)


# ---------------------------------------------------------------- throwing

static func _long(far: float) -> float: return 0.42 + far * 0.040


func _launch(from: Vector3, at: Vector2, time: float, who: int) -> void:
	var n: MeshInstance3D = _spare.pop_back() if not _spare.is_empty() else null
	if not n:
		n = _balloon(0)
		add_child(n)
	n.material_override = _skins[(who + 1 if who >= 0 else _turn) % _skins.size()]
	n.position = from
	n.visible = true
	var v := Vector3((at.x - from.x) / time, (0.5 - from.y) / time + 0.5 * FALL * time, (at.y - from.z) / time)
	var ring: MeshInstance3D = null
	if who >= 0:
		ring = _rings.pop_back() if not _rings.is_empty() else null
		if not ring:
			var t := TorusMesh.new()
			t.inner_radius = 0.86
			t.outer_radius = 1.0
			t.rings = 24
			t.ring_segments = 4
			var red := World.material(Color(1.0, 0.30, 0.16))
			red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring = World.add(self, t, red, Vector3.ZERO)
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = true
		ring.position = Vector3(at.x, 0.22, at.y)
	balls.append({"node": n, "p": from, "was": from, "v": v, "from": who, "ring": ring, "t": 0.0, "time": time, "at": at})
	main.sound.one("whoosh", _rng.randf_range(1.25, 1.5), 0.35 if who < 0 else 0.22)


## Yours: at the nearest one who still has something dry on.
func _aim(boat) -> void:
	if _cool > 0.0 or boat.airborne or _t < 1.5: return
	var best = null
	var least := REACH
	for f in foes:
		var gap: float = f.r.pos.distance_to(boat.pos)
		if f.out <= 0.0 and gap < least and gap > 2.0:
			least = gap
			best = f
	if best == null: return
	if bucket < 1.0:
		if not _empty:
			_empty = true
			main.hud.say("Emmer leeg!", "Gas los, dan vullen ze nieuwe ballonnen")
		return
	if _empty: return
	bucket -= 1.0
	thrown += 1
	_cool = 0.62
	var time := _long(least)
	# From a steady boat they aim well; from one that slides they throw at the birds.
	var off := 0.20 + 0.05 * least + 1.8 * absf(boat.slip) + 0.5 * absf(boat.steer)
	var at: Vector2 = best.r.pos + best.vel * time + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, off)
	var from := Vector3(boat.pos.x, 1.7 + boat.y, boat.pos.y)
	if not folk.is_empty():
		_turn = (_turn + 1) % folk.size()
		_throw[_turn] = [0.0, at]
		from = Vector3(boat.pos.x, 0.1 + boat.y, boat.pos.y) + Basis(Vector3.UP, boat.yaw) * ((Guests.SEATS[main.kind][_turn][0] as Vector3) + Vector3(0, 0.95, 0))
	_launch(from, at, time, -1)


## wide: how near is near enough. It bursts against the side as well.
func _inside(p: Vector3, at: Vector2, yaw: float, wide := 0.0) -> bool:
	var rel := Vector2(p.x, p.z) - at
	var d := Boat.dir(yaw)
	return absf(rel.dot(d)) < 2.8 + wide and absf(rel.dot(d.orthogonal())) < 1.35 + wide


func _fly(b: Dictionary, dt: float, boat) -> void:
	b.was = b.p
	b.t += dt
	b.v.y -= FALL * dt
	b.p += b.v * dt
	if b.v.y > 0.0: return
	if b.p.y < 1.5:
		if b.from >= 0:
			if boat.y < 1.0 and _inside(b.p, boat.pos, boat.yaw):
				_me(b)
				return
		else:
			for f in foes:
				if _inside(b.p, f.r.pos, f.r.yaw, 0.7):
					_gone(b, 0.9)
					hits += 1
					if f.out <= 0.0: _wet(f, 1, "", 0)
					return
			for o in main.life.traffic.near(Vector2(b.p.x, b.p.z), 3.0):
				_gone(b, 0.9)
				o.mood = 5.0
				main.life.shout.call_out(OTHERS[_rng.randi() % OTHERS.size()], Vector3(o.pos.x, 2.8, o.pos.y), o)
				return
	if b.p.y <= 0.05: _gone(b, 0.35)


func _gone(b: Dictionary, hard: float) -> void:
	main._drip(Vector3(b.p.x, maxf(b.p.y, 0.1), b.p.z), hard)
	b.node.visible = false
	_spare.append(b.node)
	if b.ring:
		b.ring.visible = false
		_rings.append(b.ring)
	balls.erase(b)
	var near: float = Vector2(b.p.x, b.p.z).distance_to(main.boat.pos)
	if near < 40.0: main.sound.one("plop" if hard < 0.5 else "splash", _rng.randf_range(1.1, 1.4), 0.5 if hard > 0.5 else 0.25)


func _me(b: Dictionary) -> void:
	_gone(b, 1.0)
	mine += 1
	var lost := row
	row = 0
	if main.game == "nat" or main.game == "story": main.score = maxi(0, main.score - 50)
	main.shake = maxf(main.shake, 0.22)
	if _said <= 0.0:
		_said = 4.0
		main.hud.say("Nat!" if main.day.on else "Nat! -50", "Daar gaat je reeks van %d" % lost if lost > 1 else MINE[_rng.randi() % MINE.size()])


func _paint(f: Dictionary) -> void:
	for k in SOAKED: f.drops[k].material_override = _blue if k < f.wet else _dry


## So many hits at once on this boat. extra: points on top, for how it was done.
func _wet(f: Dictionary, many: int, how: String, extra: int) -> void:
	f.wet = mini(f.wet + many, SOAKED)
	_paint(f)
	main.score += 100 * many + extra
	var at := Vector3(f.r.pos.x, 2.6, f.r.pos.y)
	main._drip(Vector3(at.x, 0.8, at.z), 1.3)
	main.prizes.add("nat", many)
	if f.wet >= SOAKED:
		drenched += 1
		f.out = DRY_AGAIN
		row += 1
		longest = maxi(longest, row)
		var worth := 100 + ROW * mini(row, MOST)
		main.score += worth
		main.prizes.add("drijfnat")
		main.hud.praise.praise(how if how != "" else "Drijfnat!", ("%d op rij   " % row if row > 1 else "") + "+%d" % (100 * many + extra + worth), Color(0.16, 0.60, 1.0), 44)
		main.sound.one("point", 1.2, 0.8)
		main.life.shout.call_out(DONE[_rng.randi() % DONE.size()], at, f.r)
	else:
		if how != "": main.hud.praise.praise(how, "+%d" % (100 * many + extra), Color(0.16, 0.60, 1.0), 36)
		main.sound.one("point", 0.9 + 0.1 * f.wet, 0.5)
		if _rng.randf() < 0.6: main.life.shout.call_out(WET[_rng.randi() % WET.size()], at, f.r)


# ---------------------------------------------------------------- what the game asks

func stars(points: int) -> int: return STARS.filter(func(q): return points >= q).size()


## Where to go when nobody is around.
func target():
	if not on: return null
	var best = nearest()
	return best if best != null and best.distance_to(main.boat.pos) > 32.0 else null


## The camera a step back: they come from all sides.
func room() -> float: return 0.42 if visible else 0.0


## The nearest one who is still dry.
func nearest():
	var best = null
	for f in foes:
		if f.out <= 0.0 and (best == null or f.r.pos.distance_squared_to(main.boat.pos) < best.distance_squared_to(main.boat.pos)): best = f.r.pos
	return best


func dots() -> Array:
	return foes.map(func(f): return [f.r.pos, Color(0.16, 0.60, 1.0) if f.out > 0.0 else Color(1.0, 0.42, 0.13), 6.0]) if on else []


func line() -> String: return ("%s   Drijfnat %d" + (" / %d" % main.day.SOAK if main.day.on else "")) % ["Emmer vullen %d" % int(bucket) if main.boat.speed < CALM and bucket < BUCKET - 0.5 else "Ballonnen %d" % int(bucket), drenched]


func blocks(at: Vector2) -> Array:
	var out := []
	if on:
		for i in foes.size():
			var r: Node3D = foes[i].r
			if r.pos.distance_squared_to(at) < 600.0: out.append([r.pos.x, r.pos.y, r.yaw, 1.5, 3.8, 1.35, 970 + i])
	return out


func update(dt: float, boat) -> void:
	if not visible: return
	# On a day out your friends are already in the boat. Two of everybody is one too many.
	if main.day.on:
		for w in main.life.guests._who:
			if is_instance_valid(w): w.visible = false
	_beat += 1
	var k := Engine.get_physics_interpolation_fraction()
	for b in balls:
		b.node.position = (b.was as Vector3).lerp(b.p, k)
		b.node.rotation = Vector3(b.t * 7.0, 0, b.t * 4.0)
		if b.ring:
			var s := lerpf(2.3, 1.15, clampf(b.t / b.time, 0.0, 1.0))
			b.ring.scale = Vector3(s, 1.0, s)
	var me := Vector3(boat.pos.x, 1.0, boat.pos.y)
	for i in foes.size():
		var f: Dictionary = foes[i]
		var r: Node3D = f.r
		r.act = {"cheer": true} if f.out > 0.0 and f.out > DRY_AGAIN - 3.0 else {}
		r.update(dt, boat.time, me, 220.0)
		var far: float = r.pos.distance_to(boat.pos)
		# Half of them move in this picture, the others in the next.
		var every := 4 if far > 60.0 else 2
		if not r.visible or (_beat + i) % every: continue
		for d in f.drops: d.visible = far < 70.0
		var seats: Array = Guests.SEATS[BOATS[i]]
		for s in f.folk.size():
			var to: Vector2 = (f.to if f.t < 0.6 and s == 0 else boat.pos) - r.pos
			_pose(f.folk[s], seats[s], angle_difference(r.yaw, atan2(-to.x, -to.y)), f.t if s == 0 else 9.0, f.out > 0.0, boat.time + i * 1.7 + s, dt * every, -r._turn)
	if not is_instance_valid(_model): return
	var mine_: Array = Guests.SEATS.get(main.kind, [])
	for i in folk.size():
		var near := boat.yaw as float
		var aim: Vector2 = _throw[i][1] - boat.pos
		var turn: float = angle_difference(near, atan2(-aim.x, -aim.y)) if _throw[i][0] < 1.6 else (mine_[i][1] as float)
		_pose(folk[i], mine_[i], turn, _throw[i][0], false, boat.time + i * 2.1, dt, clampf(boat.steer * 0.7 + boat.slip * 0.7, -1.0, 1.0))
		var hold: Node3D = folk[i].get_child(folk[i].get_child_count() - 1)
		hold.visible = _throw[i][0] > 0.75 and bucket > float(i)
		hold.position = (folk[i].now.hr as Vector3) + Vector3(0, 0.12, 0)


## Sitting, turned to who they are after. since: seconds since they threw. beaten: arms in the air, had enough.
func _pose(who: Person, s: Array, turn: float, since: float, beaten: bool, t: float, dt: float, lean: float) -> void:
	var seat: Vector3 = s[0]
	var yaw: float = s[1]
	var b := Basis(Vector3.UP, yaw)
	var drop: float = s[2] + 0.07 - seat.y
	var up := clampf(angle_difference(yaw, turn), -1.5, 1.5)
	var f := Basis(Vector3.UP, yaw + up * 0.7)
	var p := {"hip": seat + Vector3(-0.05 * lean, 0.115, 0), "turn": Vector3(0.02, yaw + up * 0.35, lean * 0.2), "bend": Vector3(-0.10, up * 0.35, 0), "look": Vector3(0.0, up * 0.35, 0), "knee": b * Vector3(0, 0.7, -0.7),
		"fl": seat + b * Vector3(-0.13, drop, -0.55 if drop > -0.12 else -0.42), "fr": seat + b * Vector3(0.13, drop, -0.50 if drop > -0.12 else -0.38),
		"hl": seat + f * Vector3(-0.30, 0.55, -0.32), "hr": seat + f * Vector3(0.34, 0.78 + 0.03 * sin(t * 3.0), 0.10)}
	if beaten:
		p.hl = seat + b * Vector3(-0.34 + 0.08 * sin(t * 9.0), 1.10, -0.08)
		p.hr = seat + b * Vector3(0.34 + 0.08 * sin(t * 9.0), 1.10, -0.08)
	elif since < 0.14:
		p.hr = seat + f * Vector3(0.24, 1.12, -0.28)
		p.bend = Vector3(-0.22, up * 0.35, 0)
	elif since < 0.42:
		p.hr = seat + f * Vector3(0.10, 0.62, -0.62)
		p.bend = Vector3(-0.34, up * 0.35, 0)
	elif since < 0.80: p.hr = seat + b * Vector3(0.26, 0.10, -0.20)
	who.pose(p, dt, 22.0 if since < 0.5 else 10.0)
