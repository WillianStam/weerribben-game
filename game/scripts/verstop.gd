extends Node3D
## Hide and seek on the water. Your four friends have hidden with their boats in the ditches around you, each behind something
## nobody would believe. They cannot keep quiet: the closer you are the more they giggle. Whoever you find sails along behind
## you and shouts whether you are getting warm.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Nav = preload("res://scripts/nav.gd")
const World = preload("res://scripts/world.gd")
const Rival = preload("res://scripts/rival.gd")

const FOUND := 9.0
const TIME := 300.0
const APART := 46.0
## How far in steps of four metres they dare to go, one after the other.
const DARE := [[9, 16], [16, 28], [28, 44], [42, 62]]
const CREW := [
	{"id": "slof", "name": "Slof", "boat": "punter", "what": "Een doos met benen. Het was Slof.", "says": "\"Hoe wist je dat? Ik zei NIETS.\""},
	{"id": "krullie", "name": "Krullie", "boat": "fluister", "what": "Een parasol, in de schaduw. Krullie dus.", "says": "\"Ik lag net lekker.\""},
	{"id": "lange", "name": "Lange", "boat": "boat", "what": "Een struik met een lange hals. Lange!", "says": "\"Sorry. Ik moest niezen.\""},
	{"id": "sproet", "name": "Sproet", "boat": "visser", "what": "Een hooiberg die lacht: Sproet!", "says": "\"NOG EEN KEER!\""}]
const WARMTH := [[16.0, "Heet!"], [32.0, "Warm"], [58.0, "Lauw"], [95.0, "Koud"], [INF, "IJskoud"]]
const HOT := ["Heet! HEET!", "Warm! Warmer!", "Je wordt warm!"]
const COLD := ["Koud!", "Kouder!", "Brrr, ijskoud!"]

var main: Node
var on := false
var time := 0.0
var par := 0.0
## {r, who, spot, found, was, t, mask, peek}
var hidden: Array = []
var found := 0
var _nav: Nav
var _trail := PackedVector2Array()
var _warm := -1
var _giggle := 1.0
var _quiet := 0.0            # seconds since something happened
var _tip := 0.0
var _tip_at := Vector2.ZERO
var _told := 0.0             # until whoever has been found tells on the others
var _teller := {}
var _after := 0.0            # everybody is there: a moment to laugh
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()


func begin(boat) -> void:
	stop()
	on = true
	time = 0.0
	_quiet = 0.0
	_after = 0.0
	_told = 0.0
	_trail = PackedVector2Array([boat.pos])
	_nav = Nav.new()
	_nav.tick(boat.pos, true)
	var taken: Array[Vector2] = [boat.pos]
	for i in CREW.size():
		var c := _spot(DARE[i][0], DARE[i][1], taken)
		if c < 0: continue
		taken.append(Nav.place(c))
		_hide(i, c)
	# As the crow flies does not work here: a ditch is a third longer.
	var at: Vector2 = boat.pos
	par = 25.0
	var left := hidden.map(func(h): return h.spot)
	while not left.is_empty():
		left.sort_custom(func(a, b): return a.distance_to(at) < b.distance_to(at))
		par += (left[0] as Vector2).distance_to(at) * 1.4 / 11.0 + 9.0
		at = left.pop_front()
	_nav = null


## A place at the bank, preferably where you do not come by yourself.
func _spot(from: int, to: int, taken: Array[Vector2]) -> int:
	var best := -1
	var good := -INF
	for k in 160:
		var c := _nav.pick(_rng, from, to)
		if c < 0: continue
		var p := Nav.place(c)
		var deep := -Map.water_distance(p)
		if deep < 1.5 or deep > 5.0: continue
		if taken.any(func(q): return q.distance_to(p) < APART): continue
		if not Map.bridge_at(p).is_empty() or Map.near(p, "log").any(func(l): return Vector2(l[0], l[1]).distance_to(p) < l[3] + 3.0): continue
		if main.vlot.visible and p.distance_to(main.vlot.MID) < 26.0: continue
		var way: float = Map.route[Map.nearest_route(p)].distance_to(p)
		var worth := minf(way, 45.0) - 4.0 * absf(deep - 2.0) + _rng.randf() * 14.0
		if worth > good:
			good = worth
			best = c
	return best


func _hide(i: int, c: int) -> void:
	var who: Dictionary = CREW[i]
	var r := Rival.new()
	add_child(r)
	var look: Array = main.scene.CAST[who.id]
	r.build(who.boat, look[1], look[2])
	r._wake.material_override = main.world._shader(World.WAKE)
	r.pos = Nav.place(c)
	# Along the ditch, bow towards the way out.
	var out := _nav.toward(r.pos, 3) - r.pos
	r.yaw = atan2(-out.x, -out.y) if out.length() > 0.5 else 0.0
	r.speed = 0.0
	r.crew.visible = false
	var mask := _mask(who.id)
	r.body.add_child(mask)
	mask.position = Vector3(0, 0.30, 0.55)
	hidden.append({"r": r, "who": who, "spot": r.pos, "found": false, "place": 0, "t": 0.0, "mask": mask, "peek": _rng.randf_range(3.0, 7.0), "from": r.pos, "slack": 0.0})


## What they think you will not notice.
func _mask(id: String) -> Node3D:
	var n := Node3D.new()
	match id:
		"slof":
			var card := World.material(Color(0.72, 0.53, 0.32))
			World.add(n, World.box(0.95, 1.05, 0.95), card, Vector3(0, 0.62, 0))
			World.add(n, World.box(0.97, 1.07, 0.12), World.material(Color(0.86, 0.72, 0.48)), Vector3(0, 0.62, 0))
			for s in [-1.0, 1.0]:
				World.add(n, World.box(0.44, 0.03, 0.95), card, Vector3(s * 0.66, 1.22, 0), Vector3(0, 0, s * 0.5))
				# Holes to look through, on both sides.
				for z in [-0.49, 0.49]: World.add(n, World.box(0.16, 0.10, 0.03), World.material(Color(0.05, 0.05, 0.05)), Vector3(s * 0.17, 0.86, z))
			var l := Label3D.new()
			l.text = "LEEG"
			l.font_size = 60
			l.pixel_size = 0.0055
			l.modulate = Color(0.16, 0.11, 0.07)
			l.double_sided = false
			l.position = Vector3(0, 0.40, 0.51)
			n.add_child(l)
			var m := l.duplicate()
			m.position.z = -0.51
			m.rotation.y = PI
			n.add_child(m)
		"krullie":
			World.add(n, World.cyl(0.03, 2.0), World.material(Color(0.90, 0.88, 0.82)), Vector3(0.1, 0.8, 0.15), Vector3(0.45, 0, 0))
			for odd in 2:
				var cloth := World.add(n, _fan(odd), World.material([Color(0.92, 0.26, 0.30), Color(0.97, 0.94, 0.86)][odd]), Vector3(0.1, 1.55, 0.62), Vector3(0.45, 0, 0))
				(cloth.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		"lange":
			for k in 9:
				var a := k * 2.4
				var ball := SphereMesh.new()
				ball.radius = 0.40
				ball.height = 0.72
				ball.radial_segments = 9
				ball.rings = 5
				World.add(n, ball, World.material([Color(0.09, 0.22, 0.05), Color(0.14, 0.29, 0.07), Color(0.06, 0.16, 0.04)][k % 3]), Vector3(cos(a) * 0.34, 0.35 + 0.17 * k * 0.8, sin(a) * 0.34))
			# The neck of a bottle, and two eyes in the green.
			for s in [-0.12, 0.12]:
				for z in [-0.62, 0.62]: World.add(n, World.cyl(0.055, 0.03), World.material(Color(0.97, 0.96, 0.92)), Vector3(s, 1.02, z * 0.88), Vector3(PI * 0.5, 0, 0))
				for z in [-0.64, 0.64]: World.add(n, World.cyl(0.025, 0.03), World.material(Color(0.05, 0.05, 0.05)), Vector3(s, 1.02, z * 0.88), Vector3(PI * 0.5, 0, 0))
		"sproet":
			for k in 4:
				World.add(n, World.cyl(0.78 - 0.17 * k, 0.40, 0.66 - 0.17 * k), World.material([Color(0.62, 0.45, 0.14), Color(0.52, 0.36, 0.10)][k % 2]), Vector3(0, 0.18 + 0.36 * k, 0))
			for k in 26:
				var a := k * 2.4
				World.add(n, World.cyl(0.012, 0.42), World.material(Color(0.74, 0.58, 0.24)), Vector3(cos(a) * (0.72 - 0.012 * k), 0.15 + 0.05 * k, sin(a) * (0.72 - 0.012 * k)), Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9))
	World.melt(n)
	return n


## Half of the eight pieces of a parasol; the other half has the other colour.
static func _fan(odd: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(odd, 8, 2):
		var a := k * TAU / 8.0
		var b := a + TAU / 8.0
		for p in [Vector3.ZERO, Vector3(cos(b) * 1.25, -0.62, sin(b) * 1.25), Vector3(cos(a) * 1.25, -0.62, sin(a) * 1.25)]: st.add_vertex(p)
	st.index()
	st.generate_normals()
	return st.commit()


func stop() -> void:
	on = false
	for h in hidden: h.r.queue_free()
	hidden.clear()
	found = 0
	_warm = -1
	_tip = 0.0


func done() -> bool: return on and (_after > 2.6 or time > TIME)
func stars() -> int: return 0 if found < hidden.size() or hidden.is_empty() else 3 if time <= par else 2 if time <= par * 1.7 else 1


func nearest() -> Dictionary:
	var best := {}
	var least := INF
	for h in hidden:
		if h.found: continue
		var d: float = h.spot.distance_to(main.boat.pos)
		if d < least:
			least = d
			best = h
	return best


func warmth() -> int:
	var h := nearest()
	if h.is_empty(): return 0
	var far: float = h.spot.distance_to(main.boat.pos)
	return WARMTH.find_custom(func(q): return far < q[0] or q[0] == INF)


func step(dt: float, boat) -> void:
	if not on: return
	if found == hidden.size():
		_after += dt
	else: time += dt
	_quiet += dt
	_tip = maxf(0.0, _tip - dt)
	if _trail[-1].distance_to(boat.pos) > 1.0:
		_trail.append(boat.pos)
		if _trail.size() > 90: _trail = _trail.slice(20)
	for h in hidden:
		if h.found: _follow(h, dt, boat)
		elif h.spot.distance_to(boat.pos) < FOUND and not boat.airborne: _got(h)
	var h := nearest()
	if h.is_empty(): return
	if _told > 0.0:
		_told -= dt
		if _told <= 0.0:
			_show(h)
			main.hud.say(_teller.who.says, "En dan: \"%s zit die kant op!\"" % h.who.name)
	var far: float = h.spot.distance_to(boat.pos)
	# They cannot help it.
	_giggle -= dt
	if _giggle <= 0.0 and far < 80.0:
		_giggle = lerpf(1.6, 5.0, far / 80.0)
		_hihi(h.who.id, far)
		if far < 34.0: main.life.shout.call_out("Hihihi!", Vector3(h.spot.x, 2.6, h.spot.y))
	var now := warmth()
	if now != _warm:
		var before := _warm
		_warm = now
		if before >= 0 and found > 0 and _quiet > 3.0 and now != 3:
			var f: Dictionary = hidden.filter(func(q): return q.found)[-1]
			_quiet = minf(_quiet, 20.0)
			main.life.shout.call_out(HOT[now] if now < before and now < 3 else COLD[_rng.randi() % 3], Vector3(f.r.pos.x, 2.6, f.r.pos.y), f.r)
		if before > now and now <= 1: main.sound.one("point", 1.5 - 0.3 * now, 0.5)
	# Nobody has to sail around for minutes: after a while the nearest one gives himself away.
	if _quiet > 38.0:
		_quiet = 0.0
		_show(h)
		main.hud.say("%s kan niet stilzitten" % h.who.name, "Kijk snel waar er gezwaaid wordt")


func _show(h: Dictionary) -> void:
	_tip = 4.5
	_tip_at = h.spot
	h.peek = 0.0


func _hihi(id: String, far: float) -> void:
	var loud := clampf(1.0 - far / 85.0, 0.0, 1.0)
	for k in 4:
		get_tree().create_timer(0.13 * k, false).timeout.connect(func():
			if on: main.sound.one("brabbel_i", main.sound.PITCH.get(id, 1.0) * (1.55 - 0.09 * k), 0.5 * loud * loud))


func _got(h: Dictionary) -> void:
	h.found = true
	h.t = 0.0
	h.from = h.r.pos
	h.place = found
	found += 1
	_quiet = 0.0
	_warm = -1
	h.r.crew.visible = true
	main.score += 500
	main.sound.one("splash", 1.2, 0.5)
	main.sound.one("gate", 1.0 + 0.1 * found, 0.8)
	main.life.shout.call_out("Hahaha!", Vector3(h.r.pos.x, 2.8, h.r.pos.y), h.r)
	main.hud.say("Gevonden! %d van %d" % [found, hidden.size()], h.who.what)
	if found == hidden.size(): return
	_told = 2.8
	_teller = h


## Behind you in a row, over the water you have just sailed yourself.
func _follow(h: Dictionary, dt: float, boat) -> void:
	h.t += dt
	var r = h.r
	var back: float = 9.0 + 7.5 * h.place
	var p: Vector2 = boat.pos
	var k := _trail.size() - 1
	var way := Boat.dir(boat.yaw)
	while k >= 0 and back > 0.0:
		var d := p.distance_to(_trail[k])
		if d > 0.01: way = (p - _trail[k]).normalized()
		if d >= back:
			p = p.lerp(_trail[k], back / d)
			back = 0.0
		else:
			back -= d
			p = _trail[k]
			k -= 1
	# There is not enough of a trail yet: wait.
	if back > 0.0: p = r.pos
	p = (h.from as Vector2).lerp(p, smoothstep(0.6, 4.5, h.t))
	# Never on top of you when you turn round.
	var gap: Vector2 = p - boat.pos
	if gap.length() < 4.5: p = boat.pos + (gap.normalized() if gap.length() > 0.1 else Vector2(-way.y, way.x)) * 4.5
	var was: Vector2 = r.pos
	r.pos = was.lerp(p, 1.0 - exp(-6.0 * dt))
	var v: float = was.distance_to(r.pos) / maxf(dt, 0.001)
	r.speed = lerpf(r.speed, minf(v, 26.0), 1.0 - exp(-4.0 * dt))
	if v > 0.8: r._face(atan2(-(r.pos.x - was.x), -(r.pos.y - was.y)), dt)
	# Over whatever you jumped over.
	var high := 0.0
	for l in Map.near(r.pos, "log"): if Vector2(l[0], l[1]).distance_to(r.pos) < l[3] + 2.5: high = 1.3
	r.lift = move_toward(r.lift, high, 5.0 * dt)


func update(dt: float, boat) -> void:
	if not on: return
	var me := Vector3(boat.pos.x, 1.0, boat.pos.y)
	for h in hidden:
		var r = h.r
		r.act = {"cheer": true} if h.found and (h.t < 3.0 or _after > 0.0) else {}
		r.update(dt, boat.time, me, 240.0)
		if h.found:
			# Up in the air with it.
			if h.mask.visible:
				h.mask.position += Vector3(1.6, 9.0 - 14.0 * h.t, 1.0) * dt
				h.mask.rotation += Vector3(3.0, 1.0, 5.0) * dt
				if h.t > 1.6: h.mask.visible = false
			continue
		# Now and then a look outside. From close by they shake with laughter.
		h.peek -= dt
		if h.peek < -1.5: h.peek = _rng.randf_range(4.0, 8.0)
		var up := sin(PI * clampf(-h.peek / 1.5, 0.0, 1.0))
		r.crew.visible = up > 0.05
		var far: float = h.spot.distance_to(boat.pos)
		var shake := 0.035 * clampf(1.0 - far / 40.0, 0.0, 1.0)
		h.mask.position = Vector3(shake * sin(boat.time * 41.0), 0.30 + 0.75 * up + shake * absf(sin(boat.time * 33.0)), 0.55)
		h.mask.rotation = Vector3(-0.35 * up, 0, shake * 1.5 * sin(boat.time * 37.0))


## Somebody is pointing: only for a moment.
func target() -> Variant: return _tip_at if on and _tip > 0.0 else null


func dots() -> Array:
	if not on: return []
	return hidden.filter(func(h): return h.found).map(func(h): return [h.r.pos, Color(1.0, 0.72, 0.20), 6.0])


func line() -> String:
	return "Gevonden %d / %d" % [found, hidden.size()] + ("   %s" % WARMTH[warmth()][1] if found < hidden.size() else "")
