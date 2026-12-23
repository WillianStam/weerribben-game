extends Node3D
## The police chase as a game of its own. Five stars: every half minute, and every time you shake them off, it gets
## worse. Patrol boats, jet skis, boats across the water and a helicopter with a searchlight. Crates on the water help.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Nav = preload("res://scripts/nav.gd")
const Hunter = preload("res://scripts/hunter.gd")
const World = preload("res://scripts/world.gd")
const Crew = preload("res://scripts/crew.gd")
const STEP := 28.0
## Patrol boats and jet skis for each number of stars.
const FORCE := [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2], [3, 2]]
## Where and when; each has its own record. need: stars in the one before.
const LEVELS := {
	"dorp": {"name": "Dorp", "at": 110, "mood": "dag", "from": 1, "times": [45.0, 90.0, 150.0], "goal": "Blijf uit handen van de waterpolitie. Kratten, riet en boomstammen helpen. Vaar ongezien door Siems spuiterij en je raakt twee sterren kwijt."},
	"nacht": {"name": "Nacht", "at": 356, "mood": "nacht", "from": 2, "times": [45.0, 90.0, 150.0], "goal": "Nachtdienst. Je begint met twee sterren en je ziet minder. Zij ook: in het donker ben je ze sneller kwijt."},
	"mist": {"name": "Mist", "at": 618, "mood": "mist", "from": 3, "times": [45.0, 90.0, 140.0], "goal": "Dichte mist en drie sterren. De blokkades zie je pas op het laatst. Gelukkig geldt dat ook voor jou."},
	"wraak": {"name": "Wraak", "at": 8, "mood": "avond", "from": 5, "times": [30.0, 60.0, 110.0], "goal": "Wouter is er klaar mee. Alles wat vaart en vliegt komt achter je aan, vanaf de eerste seconde."},
	"sneeuw": {"name": "Sneeuw", "free": true, "at": 160, "mood": "winter", "from": 2, "times": [45.0, 90.0, 150.0], "goal": "Kerstdienst. Wouter had vrij en is er toch. Vaar sneeuwpoppen om: elke pop leidt ze even af."},
	"dienst": {"name": "Politie", "free": true, "cop": true, "at": 100, "mood": "dag", "from": 0, "times": [2, 4, 7], "goal": "Nu ben jij de politie. Blijf vlak achter een vluchter of ram hem tot hij stopt. Elke aanhouding geeft extra tijd."},
}
const Shed = preload("res://scripts/shed.gd")
const COATS := {1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.30, 0.20, 0.12), 8: Color(0.85, 0.70, 0.20)}
const GOODS := {"paling": "Emmer paling", "tank": "Jerrycan", "friet": "Bak friet"}
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
void fragment() { ALBEDO = vec3(1.0, 0.95, 0.80); ALPHA = power * 0.16 * pow(UV.y, 0.6) * (0.4 + 0.6 * abs(NORMAL.z)); }
"
const POOL := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(1.0, 0.95, 0.80); ALPHA = power * 0.42 * (1.0 - smoothstep(0.55, 1.0, r)); }
"
const SLICK := "
shader_type spatial;
render_mode depth_draw_never;
uniform float t = 0.0;
uniform float age = 0.0;
float eel(vec2 q, float s) { float y = q.y + 0.10 * sin(q.x * 11.0 + t * 7.0 + s * 9.0); return smoothstep(0.050, 0.022, abs(y)) * smoothstep(0.44, 0.34, abs(q.x)); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float a = 0.0;
	for (int i = 0; i < 9; i++) { float s = float(i); float r = s * 2.4 + 0.4 * sin(t * 0.7 + s); vec2 c = vec2(cos(s * 2.39), sin(s * 2.39)) * sqrt(s / 9.0) * 0.72; vec2 p = q - c; a = max(a, eel(mat2(vec2(cos(r), -sin(r)), vec2(sin(r), cos(r))) * p, s)); }
	ALBEDO = mix(vec3(0.02, 0.05, 0.03), vec3(0.05, 0.06, 0.04), a); ROUGHNESS = 0.12; SPECULAR = 0.8;
	ALPHA = max(a, 0.35 * (1.0 - smoothstep(0.6, 1.0, length(q)))) * (1.0 - smoothstep(0.8, 1.0, age));
}
"

signal over(caught: bool)
signal raised(stars: int)
signal shaken
signal sprayed

var main: Node
var on := false
var stars := 0
var most := 5
var time := 0.0
var points := 0.0
## 0 free, 1 caught.
var grip := 0.0
var item := ""
var goods: Array = []       # {kind, pos, node}
var slicks: Array = []      # {pos, age, node}
var units: Array = []
## Seconds until fresh boats arrive after you shook everyone off.
var calm := 0.0
var lost := 0.0
var used := 0
var blocks_passed := 0
var spins := 0
var heli := {"on": false, "pos": Vector2.ZERO, "spot": Vector2.ZERO, "v": Vector2.ZERO, "blind": 0.0, "away": 0.0, "lit": false}
var _nav: Nav
var _rng := RandomNumberGenerator.new()
var _pool: Array = []       # every hunter ever made, for use again
var _wait := 0.0
var _next_goods := 0.0
var _next_block := 0.0
var _gate := {}
var _heli: Node3D
var _rotor: Node3D
var _tail: Node3D
var _beam: MeshInstance3D
var _pool_light: MeshInstance3D
var _bump := 0.0
var _star_t := 0.0
var _world: Node3D
var level := "dorp"
var sheds: Node3D


func setup(new_main: Node, world: Node3D) -> void:
	main = new_main
	_world = world
	_nav = Nav.new()
	_heli = load("res://models/heli.glb").instantiate()
	add_child(_heli)
	_rotor = _heli.find_child("rotor*", true, false)
	_tail = _heli.find_child("tail*", true, false)
	_beam = World.add(self, World.cyl(0.35, 1.0, 1.0), world._shader(BEAM), Vector3.ZERO)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.rings = 1
	_beam.mesh = cone
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	_pool_light = World.add(self, flat, world._shader(POOL), Vector3.ZERO)
	for m in [_beam, _pool_light]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show_heli(false)
	sheds = Shed.new()
	add_child(sheds)
	sheds.setup()
	sheds.watched.connect(func(): main.hud.say("Ze kijken!", "Schud ze eerst af, dan pas verven"))
	sheds.painted.connect(_paint)


func _show_heli(yes: bool) -> void:
	for n in [_heli, _beam, _pool_light]: n.visible = yes


## from: stars to begin with. top: it never gets worse than this.
func start(from := 1, top := 5) -> void:
	stop()
	on = true
	_rng.randomize()
	stars = from
	most = top
	time = 0.0
	points = 0.0
	grip = 0.0
	item = ""
	calm = 0.0
	lost = 0.0
	used = 0
	spins = 0
	blocks_passed = 0
	_star_t = 0.0
	_wait = 0.8
	_next_goods = 5.0
	_next_block = 14.0
	heli.away = 0.0
	sheds.reset()
	sheds.visible = true
	_nav.tick(main.boat.pos, true)
	_reinforce(true)


func stop() -> void:
	on = false
	if sheds: sheds.visible = false
	for u in units: _drop(u)
	units.clear()
	for g in goods: g.node.queue_free()
	goods.clear()
	for s in slicks: s.node.queue_free()
	slicks.clear()
	_gate = {}
	heli.on = false
	heli.lit = false
	_show_heli(false)


func _drop(u) -> void:
	u.gone = true
	u.busy = false
	u.visible = false


func _unit(ski: bool) -> Node3D:
	for u in _pool:
		if u.gone and u.ski == ski: return u
	var u := Hunter.new()
	u.ski = ski
	add_child(u)
	u.build("politieski" if ski else "politie", "officer", COATS.merged({0: [Color(0.76, 0.53, 0.40), Color(0.52, 0.34, 0.24)][_pool.size() % 2]}, true))
	u._wake.material_override = _world._shader(World.WAKE)
	u.spun.connect(func(): spins += 1)
	_pool.append(u)
	return u


## Brings the number of boats up to what goes with the stars.
func _reinforce(first := false) -> void:
	var me: Vector2 = main.boat.pos
	var front := Boat.dir(main.boat.vel_yaw)
	for sort in 2:
		var have := units.filter(func(u): return u.ski == (sort == 1) and not u.block).size()
		while have < FORCE[stars][sort]:
			have += 1
			# The first one starts right behind you; the others come from anywhere out of sight.
			var c := _nav.pick(_rng, 9, 14, me, -front) if first and units.is_empty() else _nav.pick(_rng, 22, 36, me, front if _rng.randf() < 0.35 else Vector2.ZERO)
			if c < 0: c = _nav.pick(_rng, 5, 40)
			if c < 0: return
			var u := _unit(sort == 1)
			var at := Nav.place(c)
			var to := _nav.toward(at) - at
			u.flank = [-0.8, 0.8, 0.0, -0.4, 0.4][units.size() % 5]
			u.quick = (22.6 if sort == 0 else 24.2) + 0.7 * stars
			u.appear(at, atan2(-to.x, -to.y), 14.0)
			units.append(u)


## Two boats across the water ahead, with a way through.
func _barricade() -> void:
	var i := Map.nearest_route(main.boat.pos)
	if main.boat.pos.distance_to(Map.route[i]) > 22.0: return
	var n := Map.route.size()
	var d := (Map.route[(i + 2) % n] - Map.route[posmod(i - 2, n)]).normalized()
	var way := 1 if d.dot(Boat.dir(main.boat.vel_yaw)) > 0.0 else -1
	for step in range(26, 38):
		var at := posmod(i + way * step, n)
		var half := -Map.water_distance(Map.route[at])
		if half < 3.5 or half > 11.0 or not Map.near(Map.route[at], "ramp").is_empty() or not Map.near(Map.route[at], "log").is_empty() or not Map.bridge_at(Map.route[at]).is_empty(): continue
		var p := Map.route[at]
		var dir := (Map.route[(at + 2) % n] - Map.route[posmod(at - 2, n)]).normalized()
		var side := Vector2(-dir.y, dir.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
		# From one bank inward, so that the gap is always on the other side.
		var gap := 4.2
		var room := half * 2.0 - gap
		var out := half - 2.9
		var boats := 1 if room < 7.0 else 2
		for k in boats:
			var u := _unit(false)
			if u.gone: u.gone = false
			u.appear(p + side * (out - k * 6.0), atan2(-side.x, -side.y), 0.0)
			u.block = true
			u.flank = -0.6 if k == 0 else 0.6
			u.quick = 22.6 + 0.7 * stars
			units.append(u)
		_gate = {"p": p, "d": dir * way, "open": p - side * (half - gap * 0.5), "age": 0.0}
		main.hud.say("Blokkade!", "Zoek het gat")
		return


## Uses what you picked up.
func use() -> bool:
	if not on or item == "": return false
	var boat = main.boat
	match item:
		"paling":
			var back: Vector2 = boat.pos - Boat.dir(boat.vel_yaw) * 5.0
			var flat := PlaneMesh.new()
			flat.size = Vector2(7.5, 7.5)
			var node := World.add(self, flat, _world._shader(SLICK), Vector3(back.x, 0.16, back.y))
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			slicks.append({"pos": back, "age": 0.0, "node": node})
			main.hud.say("Paling overboord!")
			main.sound.one("splash", 1.3, 0.7)
		"tank":
			boat.boost = maxf(boat.boost, 3.2)
			boat.flow = 1.0
			main.hud.say("Volle bak!")
			main.sound.one("go", 1.2, 0.6)
		"friet":
			distract(3.5)
			grip = 0.0
			main.hud.say("Friet voor de politie!", "\"Eet smakelijk, brigadier\"")
			main.sound.one("bank", 0.8, 0.8)
	item = ""
	used += 1
	return true


## Everyone nearby lets go of the wheel for a moment.
func distract(seconds: float) -> void:
	for u in units:
		if not u.block and u.pos.distance_to(main.boat.pos) < 32.0: u.dazed = maxf(u.dazed, seconds)


func _crate(kind: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var wood := World.material(Color(0.55, 0.38, 0.20))
	var c: Color = {"paling": Color(0.20, 0.55, 0.62), "tank": Color(0.80, 0.12, 0.08), "friet": Color(0.95, 0.72, 0.15)}[kind]
	World.add(n, World.box(1.25, 0.28, 1.25), wood, Vector3(0, 0.06, 0))
	if kind == "paling":
		World.add(n, World.cyl(0.32, 0.62, 0.42), World.material(c), Vector3(0, 0.50, 0))
		for i in 3: World.add(n, World.cyl(0.05, 0.55), World.material(Color(0.07, 0.09, 0.06)), Vector3(-0.15 + 0.15 * i, 0.95, 0.05 * i), Vector3(0.5 - 0.4 * i, 0, 0.6 * (i - 1)))
	elif kind == "tank":
		World.add(n, World.box(0.62, 0.78, 0.30), World.material(c), Vector3(0, 0.58, 0))
		World.add(n, World.box(0.34, 0.12, 0.10), World.material(c), Vector3(-0.08, 1.05, 0))
		World.add(n, World.cyl(0.07, 0.18), World.material(Color(0.9, 0.9, 0.85)), Vector3(0.22, 1.04, 0))
	else:
		World.add(n, World.cyl(0.24, 0.60, 0.40), World.material(Color(0.85, 0.12, 0.10)), Vector3(0, 0.50, 0))
		for i in 9: World.add(n, World.box(0.07, 0.62, 0.07), World.material(c), Vector3(0.24 * sin(i * 2.4) * (0.4 + 0.07 * i), 0.92, 0.24 * cos(i * 2.4) * (0.4 + 0.07 * i)), Vector3(0.3 * cos(i * 2.4), 0, -0.3 * sin(i * 2.4)))
	var ring := TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.42
	ring.rings = 24
	ring.ring_segments = 4
	World.add(n, ring, World.material(Color(1.0, 0.72, 0.20), 1.0), Vector3(0, 0.12, 0))
	return n


func step(dt: float) -> void:
	if not on: return
	var boat = main.boat
	_nav.tick(boat.pos)
	time += dt
	_bump = maxf(0.0, _bump - dt)
	if calm > 0.0:
		calm -= dt
		if calm <= 0.0:
			_up()
			_reinforce()
	else:
		points += dt * 10.0 * stars
		_star_t += dt
		if _star_t > STEP and stars < most: _up()
		_wait -= dt
		if _wait <= 0.0:
			_wait = 3.0
			_reinforce()
	_units(dt, boat)
	_helicopter(dt, boat)
	_crates(dt, boat)
	if grip >= 1.0:
		on = false
		over.emit(true)


## Another colour: they are looking for a boat that is no longer there.
func _paint() -> void:
	stars = maxi(1, stars - 2)
	_star_t = 0.0
	points += 300
	_lose_them(8.0)
	sprayed.emit()


func _lose_them(rest: float) -> void:
	lost = 0.0
	grip = 0.0
	calm = rest
	for u in units.duplicate():
		_drop(u)
		units.erase(u)
	_gate = {}
	heli.away = 18.0


func _up() -> void:
	_star_t = 0.0
	if stars < most:
		stars += 1
		raised.emit(stars)


func _units(dt: float, boat) -> void:
	var near := 0.0
	var seen := false
	var closest := INF
	for u in units:
		u.hunt(dt, boat, _nav, units)
		var gap: float = u.pos.distance_to(boat.pos)
		if u.block:
			if not _gate.is_empty() and _gate.has("passed") or gap > 170.0:
				u.block = false
			continue
		closest = minf(closest, gap)
		seen = seen or u.sees and not (boat.in_reeds and gap > 12.0)
		if u.dazed > 0.0: continue
		# Never on top of you: they are pushed aside, not you.
		var least := 1.5 if u.ski else 2.1
		if gap < least and boat.y < 1.0: u._slide((u.pos - boat.pos).normalized() * (least - gap))
		if gap < 7.0 and boat.y < 1.6: near += 1.0 - 0.6 * smoothstep(3.0, 7.0, gap)
		# A ram.
		if gap < (1.9 if u.ski else 2.7) and boat.y < 1.0 and _bump <= 0.0:
			_bump = 1.2
			boat.speed *= 0.91
			boat.flow = maxf(0.0, boat.flow - 0.25)
			var push: Vector2 = (boat.pos - u.pos).normalized()
			boat.vel_yaw = lerp_angle(boat.vel_yaw, atan2(-push.x, -push.y), 0.22)
			u.speed *= 0.7
			main.shake = maxf(main.shake, 0.6)
			main.sound.one("thud", 1.1, 0.8)
			grip += 0.03
			if u.ski and boat.speed > 18.0: u.hit(0.8)
	# Slow and close is what gets you caught.
	var slow := 1.0 - smoothstep(9.0, 19.0, boat.speed)
	if near > 0.0 and boat.immune <= 0.0: grip += dt * minf(near, 2.0) * (0.03 + 0.28 * slow) * lerpf(0.2, 1.0, smoothstep(3.0, 14.0, time))   # time to get going
	else: grip -= dt * 0.22
	grip = clampf(grip, 0.0, 1.0)
	# Far behind and out of the way: bring them round again somewhere ahead.
	for u in units.duplicate():
		if not u.block and (_nav.far(Nav.afloat(u.pos)) < 0 and u.pos.distance_to(boat.pos) > 40.0 or u.pos.distance_to(boat.pos) > 150.0):
			_drop(u)
			units.erase(u)
	if calm <= 0.0 and time > 4.0:
		if not seen and not heli.lit and closest > 38.0 or boat.in_reeds and closest > 14.0 and not heli.lit: lost += dt
		else: lost = maxf(0.0, lost - 2.0 * dt)
		if lost > (4.0 if main.world.now in ["dag", "avond"] else 2.8):
			_lose_them(7.0)
			points += 500 * stars
			shaken.emit()
	sheds.step(dt, boat, calm <= 0.0 and (closest < 20.0 and seen or heli.lit))
	_next_block -= dt
	if stars >= 3 and calm <= 0.0 and _next_block <= 0.0 and _gate.is_empty():
		_next_block = 4.0
		_barricade()
	if not _gate.is_empty():
		_gate.age += dt
		var past: float = (boat.pos - _gate.p).dot(_gate.d)
		if not _gate.has("passed") and past > 1.0 and boat.pos.distance_to(_gate.p) < 16.0:
			_gate.passed = true
			blocks_passed += 1
			main._on_event("Door de blokkade!", 300)
		if _gate.has("passed") or _gate.age > 25.0:
			for u in units: u.block = false
			_gate = {}
			_next_block = 24.0


func _helicopter(dt: float, boat) -> void:
	heli.away = maxf(0.0, heli.away - dt)
	var want: bool = stars >= 4 and calm <= 0.0 and heli.away <= 0.0
	if want and not heli.on:
		heli.on = true
		heli.pos = boat.pos - Boat.dir(boat.vel_yaw) * 130.0
		heli.spot = heli.pos
		heli.v = Vector2.ZERO
		heli.blind = 0.0
		main.hud.say("Helikopter!", "Het riet en de bomen verbergen je")
	if not heli.on: return
	var hidden: bool = boat.in_reeds or Map.forest(boat.pos) > 0.45 or not Map.bridge_at(boat.pos).is_empty()
	heli.blind = heli.blind + dt if hidden else maxf(0.0, heli.blind - 0.5 * dt)
	var goal: Vector2 = boat.pos + Boat.dir(boat.vel_yaw) * 9.0
	if heli.away > 0.0 or not want: goal = heli.pos + Vector2(80, 50)
	elif heli.blind > 1.2: goal = heli.spot + Vector2(sin(time * 0.9), cos(time * 0.7)) * 14.0
	var pull: Vector2 = ((goal - heli.pos) * 1.1).limit_length(31.0)
	heli.v = heli.v.lerp(pull, 1.0 - exp(-1.4 * dt))
	heli.pos += heli.v * dt
	var aim: Vector2 = boat.pos if heli.blind <= 1.2 else goal
	heli.spot += ((aim - heli.spot) * 2.6).limit_length(36.0) * dt
	heli.lit = heli.blind <= 1.2 and heli.spot.distance_to(boat.pos) < 7.0 and heli.away <= 0.0
	if heli.away > 0.0 and heli.pos.distance_to(boat.pos) > 260.0: heli.on = false
	if heli.blind > 5.0:
		heli.away = 16.0
		heli.blind = 0.0
		main._on_event("Helikopter kwijt!", 400)


func _crates(dt: float, boat) -> void:
	_next_goods -= dt
	if _next_goods <= 0.0:
		_next_goods = 9.0
		if goods.size() < 4:
			var c := _nav.pick(_rng, 14, 28, boat.pos, Boat.dir(boat.vel_yaw), 1.5)
			if c >= 0:
				var kind: String = ["paling", "tank", "paling", "friet"][_rng.randi() % 4]
				var p := Nav.place(c)
				var n := _crate(kind)
				n.position = Vector3(p.x, 0, p.y)
				goods.append({"kind": kind, "pos": p, "node": n})
	for g in goods.duplicate():
		var gap: float = g.pos.distance_to(boat.pos)
		if gap < 2.7 and boat.y < 1.8:
			item = g.kind
			main.hud.say(GOODS[item], "Tik op de knop om te gebruiken")
			main.sound.one("bank", 1.3, 0.8)
		if gap < 2.7 and boat.y < 1.8 or gap > 190.0:
			g.node.queue_free()
			goods.erase(g)
	for s in slicks.duplicate():
		s.age += dt
		for u in units:
			if not u.block and u.dazed <= 0.0 and s.age > 0.25 and u.pos.distance_to(s.pos) < 3.6:
				u.hit()
				points += 200
				main._on_event("Uitgegleden over paling!", 200)
		if s.age > 13.0:
			s.node.queue_free()
			slicks.erase(s)


## What your boat can hit.
func around(me: Vector2) -> Array:
	var out := []
	for i in units.size():
		var u = units[i]
		if u.block and u.pos.distance_to(me) < 26.0: out.append([u.pos.x, u.pos.y, u.yaw, 2.2, 5.6, 1.9, 920 + i])
	return out


func update(dt: float, t: float, me: Vector3) -> void:
	if on: sheds.update(t, Vector2(me.x, me.z))
	for u in units:
		u.update(dt, t, me, 200.0)
		if u.block:
			for i in u.lamps.size(): u.lamps[i].emission_energy_multiplier = 6.0 if fmod(t * 3.2 + i * 0.5, 1.0) < 0.5 else 0.2
	for g in goods:
		g.node.position.y = Map.wave(g.pos, t) + 0.05
		g.node.rotation = Vector3(0.05 * sin(t * 2.0 + g.pos.x), t * 0.7, 0.05 * cos(t * 1.7))
	for s in slicks:
		s.node.material_override.set_shader_parameter("t", t)
		s.node.material_override.set_shader_parameter("age", s.age / 13.0)
	_show_heli(heli.on)
	if not heli.on: return
	var high := 17.0
	_heli.position = Vector3(heli.pos.x, high + 0.6 * sin(t * 0.9), heli.pos.y)
	var v: Vector2 = heli.v
	var face: float = atan2(-v.x, -v.y) if v.length() > 2.0 else _heli.get_meta("way", 0.0)
	face = lerp_angle(_heli.get_meta("way", face), face, 1.0 - exp(-2.5 * dt))
	_heli.set_meta("way", face)
	_heli.basis = Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, -0.011 * v.length())
	if _rotor: _rotor.rotate_y(dt * 31.0)
	if _tail: _tail.rotate_x(dt * 40.0)
	var from := _heli.position + _heli.basis * Vector3(0, -0.9, -1.6)
	var to := Vector3(heli.spot.x, 0.25, heli.spot.y)
	var along := from - to
	_beam.position = (from + to) * 0.5
	_beam.basis = Basis(Quaternion(Vector3.UP, along.normalized())) * Basis.from_scale(Vector3(5.5, along.length(), 5.5))
	_pool_light.position = to
	_pool_light.scale = Vector3(5.6, 1, 5.6)


## How loud the siren is.
func siren() -> float:
	if not on: return 0.0
	var gap := INF
	for u in units: gap = minf(gap, u.pos.distance_to(main.boat.pos))
	return 0.08 + 0.42 * clampf(1.0 - gap / 80.0, 0.0, 1.0) if gap < INF else 0.0


func dots(clock: float) -> Array:
	var out := []
	var red := fmod(clock, 0.4) < 0.2
	for g in goods: out.append([g.pos, Color(1.0, 0.75, 0.25), 5.5])
	for u in units: out.append([u.pos, Color(0.95, 0.20, 0.18) if red != u.ski else Color(0.25, 0.50, 1.0), 5.5 if u.ski else 6.5])
	if heli.on: out.append([heli.pos, Color(1.0, 0.95, 0.7), 6.0])
	return out
