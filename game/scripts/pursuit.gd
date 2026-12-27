extends Node3D
## The police chase as a game of its own. Shake them off three times and you have escaped. Five stars: the longer they
## have you in sight, the more there come; shaking them off takes one away. Patrol boats, jet skis, boats across the water and a helicopter with a searchlight. Crates on the water help.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Nav = preload("res://scripts/nav.gd")
const Hunter = preload("res://scripts/hunter.gd")
const World = preload("res://scripts/world.gd")
const Crew = preload("res://scripts/crew.gd")
const Boarder = preload("res://scripts/boarder.gd")
const STEP := 28.0
const NEED := 3          # times shaking them off before you have escaped
const REST := 18.0       # seconds of quiet water after shaking them off
## Patrol boats and jet skis for each number of stars.
const FORCE := [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2], [3, 2]]
## Where and when; each has its own record. need: stars in the one before.
const LEVELS := {
	"dorp": {"name": "Dorp", "at": 110, "mood": "dag", "from": 1, "goal": "Schud de politie drie keer af. In smalle slootjes en onder stammen raken ze je kwijt, op open water halen ze je in."},
	"nacht": {"name": "Nacht", "at": 356, "mood": "nacht", "from": 2, "goal": "Nachtdienst. Je begint met twee sterren en je ziet minder. Zij ook: in het donker ben je ze sneller kwijt."},
	"mist": {"name": "Mist", "at": 618, "mood": "mist", "from": 3, "goal": "Dichte mist en drie sterren. De blokkades zie je pas op het laatst, maar zij zien jou ook slecht: een flinke voorsprong is genoeg."},
	"wraak": {"name": "Wraak", "at": 8, "mood": "avond", "from": 5, "goal": "Wouter is er klaar mee. Alles wat vaart en vliegt komt achter je aan, vanaf de eerste seconde."},
	"sneeuw": {"name": "Sneeuw", "free": true, "at": 160, "mood": "winter", "from": 2, "goal": "Kerstdienst. Wouter had vrij en is er toch. Vaar sneeuwpoppen om: elke pop leidt ze even af."},
	"onweer": {"name": "Onweer", "free": true, "at": 330, "mood": "storm", "from": 2, "goal": "Windkracht acht op de Wijde. De golven zijn schansen en de helikopter blijft aan de grond. De bliksem raakt soms ook een politieboot."},
	"giethoorn": {"name": "Giethoorn", "free": true, "place": "giethoorn", "at": 90, "mood": "dag", "from": 2, "goal": "Zes bruggen, smalle grachten en overal fluisterboten. Ook de politie zit klem tussen de toeristen. Zwaai terug: dat hoort hier."},
	"meer": {"name": "Het meer", "free": true, "place": "beulaker", "at": 60, "mood": "avond", "from": 2, "goal": "Open water, nergens een slootje. Maar ze kijken tegen de lage zon in: pak een voorsprong en duik achter de dam."},
	"sluis": {"name": "De sluis", "free": true, "place": "zwartsluis", "at": 868, "mood": "avond", "from": 2, "goal": "Op het Zwarte Water halen ze je in, maar jij kent de sluiswachter. Vaar de sluis in en de deur gaat achter je dicht. Twee keer achter elkaar telt niet."},
	"petgat": {"name": "De petgaten", "free": true, "place": "kalenberg", "at": 330, "mood": "mist", "from": 2, "goal": "Mist boven Kalenberg. Honderd smalle slootjes tussen het riet, en jij weet welke doodlopen. Zij niet."},
	"smokkel": {"name": "Smokkel", "free": true, "drops": true, "at": 205, "mood": "avond", "from": 1, "times": [5, 10, 16], "goal": "Siem verkoopt paling zonder bon. Gooi bij elk adres een pakket op de kant, met de politie achter je aan. Elke klant houdt ze even op."},
	"dienst": {"name": "Politie", "free": true, "cop": true, "at": 100, "mood": "dag", "from": 0, "times": [2, 4, 7], "goal": "Nu ben jij de politie. Blijf vlak achter een vluchter of ram hem tot hij stopt. Elke aanhouding geeft extra tijd."},
}
## On the wall of chases: what it is about, in a few words, and its colour.
const CARDS := {"dorp": ["Schud ze af in de slootjes", Color(0.16, 0.28, 0.58)], "nacht": ["Zij zien ook minder", Color(0.16, 0.18, 0.42)], "mist": ["Drie sterren, geen zicht", Color(0.30, 0.42, 0.44)],
	"wraak": ["Vijf sterren vanaf het begin", Color(0.62, 0.18, 0.16)], "sneeuw": ["Met sneeuwpoppen", Color(0.26, 0.44, 0.62)], "onweer": ["Golven zijn schansen", Color(0.26, 0.30, 0.38)],
	"giethoorn": ["Zes bruggen vol toeristen", Color(0.28, 0.42, 0.20)], "meer": ["Nergens een slootje", Color(0.10, 0.44, 0.60)], "sluis": ["De deur gaat achter je dicht", Color(0.50, 0.30, 0.14)],
	"petgat": ["Honderd slootjes in het riet", Color(0.38, 0.44, 0.18)], "smokkel": ["Paling zonder bon", Color(0.62, 0.40, 0.12)], "dienst": ["Nu ben jij de politie", Color(0.12, 0.42, 0.40)]}
const Shed = preload("res://scripts/shed.gd")
const COATS := {1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.30, 0.20, 0.12), 8: Color(0.85, 0.70, 0.20)}
const GOODS := {"paling": "Emmer paling", "tank": "Jerrycan", "friet": "Bak friet", "vuurpijl": "Vuurpijl", "kippen": "Krat kippen"}
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
// A beam, not a cone of glass: no edge, brightest at the lamp, and gone when you are in the middle of it yourself.
varying vec3 axis;
void vertex() { axis = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; }
void fragment() {
	float down = clamp(UV.y * 2.0, 0.0, 1.0);
	// How deep you look through it: measured across the beam, or it vanishes when it comes straight at you.
	vec3 a = normalize(axis); vec3 v = normalize(VIEW);
	float rim = min(1.0, abs(dot(normalize(NORMAL), v)) / max(length(v - a * dot(v, a)), 0.08));
	float dust = 0.80 + 0.20 * sin(down * 23.0 - TIME * 1.3 + sin(UV.x * 18.85 + TIME * 0.4) * 2.0) * down;
	ALBEDO = vec3(1.0, 0.95, 0.80);
	ALPHA = power * mix(0.46, 0.13, sqrt(down)) * rim * rim * dust * smoothstep(1.0, 0.86, down) * smoothstep(3.0, 14.0, -VERTEX.z);
}
"
const POOL := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
// Light on ripples: threads that shimmer, not a grey cloth on the water.
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float n = texture(noise, at * 0.11 + vec2(TIME * 0.05, 0.0)).r + texture(noise, at * 0.17 - vec2(0.02, TIME * 0.06)).r;
	float thread = smoothstep(0.16, 0.0, abs(n - 1.0));
	ALBEDO = vec3(0.92, 0.97, 0.86);
	ALPHA = power * (1.0 - smoothstep(0.45, 1.0, r)) * (0.07 + 0.30 * thread * thread);
}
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
## They bumped into something, or a stunt made them lose the plot: where.
signal silly(at: Vector2, what: String)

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
## Quiet water: seconds until they come looking again after you shook everyone off.
var calm := 0.0
var rest := REST
## How far you are with shaking them off, in seconds, and how many it takes.
var lost := 0.0
## Seconds that nobody has seen you, and the last place they know.
var unseen := 0.0
## How far they can see now.
var reach := 62.0
var known := Vector2.ZERO
var prize := 0
var shakes := 0
var _lock_at := -1
var _stunned := 0.0
var _ditch := 0.0
var _ditch_rest := 0.0
## Which way you seem to be going, and seconds until they fall for a feint again.
var _lean := 0.0
var _wise := 0.0
## Caught because he stood on your boat and turned the key.
var motor_off := false
## How open the water around you is, 0 to 1.
var open := 0.0
## They have come close since they started looking. Before that somebody on the bank tells them where you are.
var met := false
var _hunt := 0.0
var _told := 0.0
var _flown := 0.0
var _shove := 0.0
var _air := false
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
## The police rope across the water: jump over it. {p, d, node, age}
var _rope := {}
var _next_rope := 0.0
var _rockets: Array = []    # {node, from, goal, t}
var _hens: Array = []       # {node, left}
## The customer you are on your way to in the smuggling level. {node, p, got, goal, i}
var drop := {}
var dropped := 0
var _old: Array = []        # customers that have had their eel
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
## Wouter, when he is on your boat.
var wouter: Node3D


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
	cone.radial_segments = 32
	cone.rings = 1
	_beam.mesh = cone
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	_pool_light = World.add(self, flat, world._shader(POOL), Vector3.ZERO)
	for m in [_beam, _pool_light]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show_heli(false)
	wouter = Boarder.new()
	add_child(wouter)
	wouter.setup(main)
	wouter.gone.connect(_overboard)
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
	unseen = 0.0
	met = false
	_hunt = 0.0
	known = main.boat.pos
	_told = 0.0
	_flown = 0.0
	_shove = 0.0
	_stunned = 0.0
	_ditch = 0.0
	_ditch_rest = 0.0
	_lean = 0.0
	_wise = 0.0
	shakes = 0
	_lock_at = -1
	used = 0
	spins = 0
	blocks_passed = 0
	_star_t = 0.0
	_wait = 0.8
	_next_goods = 5.0
	_next_block = 14.0
	_next_rope = 9.0
	dropped = 0
	wouter.stop()
	motor_off = false
	wouter.thrown = 0
	heli.away = 0.0
	sheds.reset()
	sheds.visible = true
	_nav.tick(main.boat.pos, true)
	_reinforce(true)
	if main.game == "jacht" and LEVELS[level].has("drops"): _customer()


func stop() -> void:
	on = false
	if wouter: wouter.stop()
	if sheds: sheds.visible = false
	for u in units: _drop(u)
	units.clear()
	for g in goods: g.node.queue_free()
	goods.clear()
	for s in slicks: s.node.queue_free()
	slicks.clear()
	_no_gate()
	_no_rope()
	for r in _rockets: r.node.queue_free()
	_rockets.clear()
	for h in _hens: h.node.queue_free()
	_hens.clear()
	for c in _old + ([drop] if not drop.is_empty() else []): c.node.queue_free()
	_old.clear()
	drop = {}
	heli.on = false
	heli.lit = false
	_show_heli(false)


func _drop(u) -> void:
	u.gone = true
	u.busy = false
	u.visible = false


## One more of this kind for later, put away until it is needed.
func spare(ski: bool) -> Node3D:
	var u := _make(ski)
	u.gone = true
	u.visible = false
	return u


func _unit(ski: bool) -> Node3D:
	for u in _pool:
		if u.gone and u.ski == ski: return u
	return _make(ski)


func _make(ski: bool) -> Node3D:
	var u := Hunter.new()
	u.ski = ski
	u.bridges = _world.bridges
	add_child(u)
	u.build("politieski" if ski else "politie", "officer", COATS.merged({0: [Color(0.76, 0.53, 0.40), Color(0.52, 0.34, 0.24)][_pool.size() % 2]}, true))
	u._wake.material_override = _world._shader(World.WAKE)
	u.spun.connect(func(): spins += 1)
	u.bonked.connect(func():
		if u.pos.distance_to(main.boat.pos) > 75.0: return
		points += 150
		main._on_event("Zwaailicht eraf!" if not u.ski else "Bukken, agent!", 150)
		main.sound.one("thud", 1.4, 0.6))
	u.bashed.connect(func(what):
		if u.pos.distance_to(main.boat.pos) > 75.0: return
		_splash(u.pos)
		silly.emit(u.pos, "Mijn boot!" if what != "brug" else "Doe open!")
		main.sound.one("thud", 0.9, 0.8)
		if what == "brug":
			points += 300
			main._on_event("De brug zit dicht, agent!", 300)
		else:
			points += 150
			main._on_event("Politie tegen een %s!" % what, 150))
	_pool.append(u)
	return u


## Water in the air where a police boat is thrown about.
func _splash(at: Vector2) -> void:
	var p := CPUParticles3D.new()
	p.mesh = World.puff(0.42, Color(0.93, 0.97, 1.0, 0.9))
	p.amount = 34
	p.lifetime = 0.95
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -13.0, 0)
	p.position = Vector3(at.x, 0.3, at.y)
	add_child(p)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


## You did something they cannot do: whoever is close behind loses the plot. how: 1 for a trick, less for less.
func corner() -> void:
	## A sharp corner close to the bank: whoever is right behind you overshoots it.
	if not on or calm > 0.0: return
	var any := false
	for u in units:
		if u.block or u.idle or u.dazed > 0.0 or not u.sees or u.pos.distance_to(main.boat.pos) > 34.0: continue
		u._wide = maxf(u._wide, 0.45 if u.ski else 0.75)
		u._sure = 3.0
		any = true
	if any:
		grip = maxf(0.0, grip - 0.15)
		main.boat.boost = maxf(main.boat.boost, 0.7)


func stunt(how := 1.0) -> void:
	if not on or _stunned > 0.0 or calm > 0.0: return
	var hit := 0
	for u in units:
		if u.block or u.idle or u.dazed > 0.0 or u.pos.distance_to(main.boat.pos) > 30.0: continue
		u.spin = 0.7 * how
		u.dazed = 1.0 + 1.1 * how
		_splash(u.pos)
		if hit == 0: silly.emit(u.pos, ["Wat doet die nou?", "Dat mag niet!", "Hoe dan?", "Ik word misselijk!"].pick_random())
		hit += 1
	if hit == 0: return
	_stunned = 4.0
	grip = maxf(0.0, grip - 0.45 * how)


## Brings the number of boats up to what goes with the stars.
func _reinforce(first := false) -> void:
	var me: Vector2 = main.boat.pos
	var front := Boat.dir(main.boat.vel_yaw)
	var base := lerpf(20.0, main.boat.type.cruise, 0.7)
	for sort in 2:
		var have := units.filter(func(u): return u.ski == (sort == 1) and not u.block).size()
		while have < FORCE[stars][sort]:
			have += 1
			# The first one starts right behind you; the others come from anywhere out of sight.
			var c := _nav.pick(_rng, 9, 14, me, -front) if first and units.is_empty() else _nav.pick(_rng, 22, 36, me, front if _rng.randf() < 0.25 else Vector2.ZERO)
			if c < 0: c = _nav.pick(_rng, 5, 40)
			if c < 0: return
			var u := _unit(sort == 1)
			var at := Nav.place(c)
			var to := _nav.toward(at) - at
			u.flank = [-0.8, 0.8, 0.0, -0.4, 0.4][units.size() % 5]
			u.quick = base + (1.4 if sort == 0 else 2.6) + 0.5 * stars
			u.appear(at, atan2(-to.x, -to.y), 14.0)
			units.append(u)


## The first one after you is somebody who was lying there already.
func lead(at: Vector2, way: float) -> void:
	if units.is_empty():
		var u := _unit(false)
		u.flank = -0.8
		u.quick = lerpf(20.0, main.boat.type.cruise, 0.7) + 1.4 + 0.5 * stars
		units.append(u)
	units[0].appear(at, way, 8.0)


## Room for your boat from 9 metres before p to 9 metres past it: water, and no jetty or moored boat in the way.
static func way_through(p: Vector2, d: Vector2) -> bool:
	for k in range(-9, 10, 2):
		var q := p + d * k
		if Map.water_distance(q) > -1.2: return false
		for h in Map.near(q, "house") + Map.near(q, "block"):
			var rel := q - Vector2(h[0], h[1])
			var u := Vector2(sin(h[2]), cos(h[2]))
			if absf(rel.dot(u)) < h[4] * 0.5 + 1.5 and absf(rel.dot(Vector2(u.y, -u.x))) < h[3] * 0.5 + 1.5: return false
	return true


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
		if not way_through(p - side * (half - gap * 0.5), dir): side = -side
		if not way_through(p - side * (half - gap * 0.5), dir): continue
		var room := half * 2.0 - gap
		var out := half - 2.9
		var boats := 1 if room < 7.0 else 2
		for k in boats:
			var u := _unit(false)
			if u.gone: u.gone = false
			u.appear(p + side * (out - k * 6.0), atan2(-side.x, -side.y), 0.0)
			u.block = true
			u.flank = -0.6 if k == 0 else 0.6
			u.quick = 22.0 + 0.55 * stars
			units.append(u)
		_gate = {"p": p, "d": dir * way, "open": p - side * (half - gap * 0.5), "age": 0.0}
		# A pontoon in front of the outer boat: over it is allowed as well.
		var jump := {"p": p + side * out - dir * way * 8.0, "d": dir * way}
		if way_through(jump.p, jump.d) and Map.water_distance(jump.p + jump.d * 14.0) < -1.2:
			_gate.ramp = jump
			_gate.node = _world.ramp(jump, 3)
			Map.lay_ramp(jump)
		main.hud.say("Blokkade!", "Zoek het gat, of neem de schans" if _gate.has("ramp") else "Zoek het gat")
		return


func _no_gate() -> void:
	if _gate.has("ramp"):
		Map.take_ramp(_gate.ramp)
		_gate.node.queue_free()
	_gate = {}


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
		"vuurpijl":
			var from := Vector3(boat.pos.x, boat.y + 1.6, boat.pos.y)
			var goal := from + Vector3(0, 16, 0)
			var up: bool = heli.on and heli.away <= 0.0
			if up: goal = Vector3(heli.pos.x, 16.0, heli.pos.y)
			var n := Node3D.new()
			add_child(n)
			World.add(n, World.cyl(0.09, 0.55), World.material(Color(0.85, 0.12, 0.10)), Vector3.ZERO)
			World.add(n, World.cyl(0.14, 0.22, 0.0), World.material(Color(0.95, 0.80, 0.20)), Vector3(0, 0.38, 0))
			World.add(n, World.cyl(0.10, 0.7, 0.02), World.material(Color(1.0, 0.75, 0.25), 3.0), Vector3(0, -0.6, 0))
			n.position = from
			_rockets.append({"node": n, "from": from, "goal": goal, "t": 0.0, "up": up})
			main.sound.one("go", 1.8, 0.7)
		"kippen":
			var near := units.filter(func(u): return not u.block and u.pos.distance_to(boat.pos) < 45.0)
			near.sort_custom(func(a, b): return a.pos.distance_squared_to(boat.pos) < b.pos.distance_squared_to(boat.pos))
			for u in near.slice(0, 2):
				u.dazed = maxf(u.dazed, 5.5)
				for k in 4:
					var hen := _hen([Color(0.88, 0.86, 0.80), Color(0.60, 0.30, 0.15)][k % 2])
					u.body.add_child(hen)
					hen.position = Vector3(0.45 * (k % 2 * 2 - 1), 1.0, -1.4 + 0.8 * k) * (0.6 if u.ski else 1.0)
					_hens.append({"node": hen, "left": 5.5, "k": k, "y": hen.position.y})
			grip = 0.0
			main.hud.say("Kippen aan boord!" if near else "De kippen zijn vrij", "\"Brigadier, er zit er een op mijn hoofd\"" if near else "Niemand om op te zitten")
			main.sound.one("splash", 1.7, 0.5)
	item = ""
	used += 1
	return true


## Everyone nearby lets go of the wheel for a moment.
func distract(seconds: float) -> void:
	for u in units:
		if not u.block and u.pos.distance_to(main.boat.pos) < 32.0: u.dazed = maxf(u.dazed, seconds)


func _hen(c: Color) -> Node3D:
	var n := Node3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	var m := World.material(c)
	World.add(n, ball, m, Vector3(0, 0.26, 0)).scale = Vector3(0.28, 0.30, 0.42)
	World.add(n, ball, m, Vector3(0, 0.50, -0.18)).scale = Vector3(0.15, 0.24, 0.15)
	World.add(n, World.box(0.03, 0.09, 0.12), World.material(Color(0.82, 0.10, 0.08)), Vector3(0, 0.64, -0.18))
	World.add(n, World.cyl(0.03, 0.09, 0.0), World.material(Color(0.95, 0.65, 0.15)), Vector3(0, 0.52, -0.29), Vector3(-PI * 0.5, 0, 0))
	World.add(n, World.box(0.06, 0.24, 0.16), m, Vector3(0, 0.42, 0.24), Vector3(0.6, 0, 0))
	for s in [-1.0, 1.0]:
		var wing := World.add(n, World.box(0.34, 0.03, 0.24), m, Vector3(s * 0.24, 0.34, 0.02))
		wing.set_meta("side", s)
	return n


func _burst(at: Vector3) -> void:
	for c in [Color(1.0, 0.25, 0.08), Color(0.10, 0.45, 1.0)]:
		var p := CPUParticles3D.new()
		var bit := World.box(0.34, 0.34, 0.34)
		bit.material = World.material(c, 0.55)
		p.mesh = bit
		p.amount = 44
		p.lifetime = 1.3
		p.one_shot = true
		p.explosiveness = 1.0
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 9.0
		p.initial_velocity_max = 17.0
		p.gravity = Vector3(0, -5.0, 0)
		p.damping_min = 3.0
		p.damping_max = 5.0
		p.position = at     # before it joins the tree: the sparks start where it is at that moment
		add_child(p)
		get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _no_rope() -> void:
	if not _rope.is_empty(): _rope.node.queue_free()
	_rope = {}


## A rope with floats from bank to bank: jump, or it ends up in your propeller.
func _stretch() -> void:
	var boat = main.boat
	var i := Map.nearest_route(boat.pos)
	if boat.pos.distance_to(Map.route[i]) > 16.0: return
	var n := Map.route.size()
	var way := 1 if (Map.route[(i + 2) % n] - Map.route[posmod(i - 2, n)]).dot(Boat.dir(boat.vel_yaw)) > 0.0 else -1
	for step in range(24, 40):
		var at := posmod(i + way * step, n)
		var p := Map.route[at]
		var half := -Map.water_distance(p)
		if half < 3.0 or half > 9.0: continue
		var free := true
		for k in range(-5, 6):
			var q := Map.route[posmod(at + k, n)]
			if not Map.near(q, "ramp").is_empty() or not Map.near(q, "log").is_empty() or not Map.bridge_at(q).is_empty(): free = false
		if not free: continue
		var d := (Map.route[(at + 2) % n] - Map.route[posmod(at - 2, n)]).normalized() * way
		var side := Vector2(-d.y, d.x)
		var ends := []
		for s in [1.0, -1.0]:
			var out := half
			while out < half + 9.0 and Map.water_distance(p + side * s * out) < -0.4: out += 0.5
			ends.append(p + side * s * out)
		var long: float = ends[0].distance_to(ends[1])
		if long > 26.0: continue
		var node := Node3D.new()
		add_child(node)
		var mid: Vector2 = (ends[0] + ends[1]) * 0.5
		node.position = Vector3(mid.x, 0.0, mid.y)
		node.rotation.y = atan2(-d.x, -d.y)
		World.add(node, World.cyl(0.05, long), World.material(Color(0.95, 0.80, 0.15)), Vector3(0, 0.26, 0), Vector3(0, 0, PI * 0.5))
		var many := int(long / 1.1)
		for k in many: World.add(node, World.cyl(0.17, 0.42), World.material(Color(0.88, 0.16, 0.10) if k % 2 else Color(0.95, 0.94, 0.90), 0.25), Vector3((k + 0.5 - many * 0.5) * 1.1, 0.26, 0), Vector3(0, 0, PI * 0.5))
		for s in [-0.5, 0.5]: World.add(node, World.cyl(0.10, 1.5), World.material(Color(0.10, 0.20, 0.50)), Vector3(s * long, 0.6, 0))
		_rope = {"p": mid, "d": d, "node": node, "age": 0.0, "half": long * 0.5, "told": false}
		return


func _ropes(dt: float, boat) -> void:
	if main.game != "jacht": return
	_next_rope -= dt
	if _rope.is_empty():
		if stars >= 2 and calm <= 0.0 and unseen < 1.0 and _next_rope <= 0.0 and _gate.is_empty():
			_next_rope = 3.0
			_stretch()
		return
	_rope.age += dt
	var rel: Vector2 = boat.pos - _rope.p
	var past := rel.dot(_rope.d)
	if not _rope.told and past > -48.0 and past < 0.0 and rel.length() < 60.0:
		_rope.told = true
		main.hud.say("Touw!", "Spring eroverheen")
		main.sound.one("beep", 1.2, 0.8)
	if past > 0.0 and past < 6.0 and absf(rel.cross(_rope.d)) < _rope.half:
		if boat.y > 0.30:
			points += 250
			main._on_event("Over het touw!", 250)
		elif boat.immune <= 0.0:
			boat.speed *= 0.42
			boat.boost = 0.0
			boat.flow = 0.0
			grip = minf(0.95, grip + 0.10)
			main.shake = maxf(main.shake, 0.5)
			main.sound.one("thud", 0.8, 0.9)
			main.hud.say("Touw in de schroef!", "Volgende keer springen")
		_no_rope()
		_next_rope = 16.0
	elif _rope.age > 22.0 or past > 6.0:
		_no_rope()
		_next_rope = 9.0


## The next address: always further along the lap, with a bank nearby.
func _customer() -> void:
	var n := Map.route.size()
	var i := Map.nearest_route(main.boat.pos)
	var at := i + _rng.randi_range(36, 50)
	for k in 90:
		if -Map.water_distance(Map.route[at % n]) < 8.0 and Map.bridge_at(Map.route[at % n]).is_empty() and at % n > 4 and at % n < n - 5: break
		at += 1
	at %= n
	drop = main.story._customer(at, dropped)
	drop.goal = Map.route[at]
	main.hud.say("Volgende klant" if dropped > 0 else "Paling aan boord!", "Vaar naar de lichtzuil en gooi een emmer op de kant")


func _deliveries(boat) -> void:
	if drop.is_empty(): return
	var gap: float = boat.pos.distance_to(drop.goal)
	if gap < 34.0 and not drop.has("told"):
		drop.told = true
		main.life.shout.call_out("Hier! Paling!", drop.node.position + Vector3(0, 2.2, 0))
	if gap < 7.0:
		main.story._throw(drop, "Paling!", ["Heb je een bonnetje? Nee? Mooi.", "Ruikt goed. Ruikt heel goed.", "Politie? Welke politie?", "Zeg maar dat ik niet thuis was.", "Hier, voor de moeite: niks."])
		dropped += 1
		points += 400
		grip = maxf(0.0, grip - 0.5)
		distract(1.6)
		boat.boost = maxf(boat.boost, 1.0)
		main._on_event("Paling bezorgd!", 100)
		_splash(boat.pos)
		_old.append(drop)
		_customer()
	else:
		# Sailed past: that one eats bread tonight.
		var n := Map.route.size()
		var past := posmod(Map.nearest_route(boat.pos) - Map.nearest_route(drop.goal), n)
		if past > 14 and past < n / 2:
			main.hud.say("Klant gemist", "Op naar de volgende")
			_old.append(drop)
			_customer()
	while _old.size() > 2: _old.pop_front().node.queue_free()


func _crate(kind: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var wood := World.material(Color(0.55, 0.38, 0.20))
	var c: Color = {"paling": Color(0.20, 0.55, 0.62), "tank": Color(0.80, 0.12, 0.08), "friet": Color(0.95, 0.72, 0.15), "vuurpijl": Color(0.85, 0.12, 0.10), "kippen": Color(0.88, 0.86, 0.80)}[kind]
	World.add(n, World.box(1.25, 0.28, 1.25), wood, Vector3(0, 0.06, 0))
	if kind == "paling":
		World.add(n, World.cyl(0.32, 0.62, 0.42), World.material(c), Vector3(0, 0.50, 0))
		for i in 3: World.add(n, World.cyl(0.05, 0.55), World.material(Color(0.07, 0.09, 0.06)), Vector3(-0.15 + 0.15 * i, 0.95, 0.05 * i), Vector3(0.5 - 0.4 * i, 0, 0.6 * (i - 1)))
	elif kind == "vuurpijl":
		for i in 3:
			World.add(n, World.cyl(0.11, 0.70), World.material(c), Vector3(-0.32 + 0.32 * i, 0.60, 0), Vector3(0, 0, 0.25 - 0.25 * i))
			World.add(n, World.cyl(0.17, 0.26, 0.0), World.material(Color(0.95, 0.80, 0.20)), Vector3(-0.44 + 0.44 * i, 1.06, 0), Vector3(0, 0, 0.25 - 0.25 * i))
	elif kind == "kippen":
		for i in 5: World.add(n, World.box(0.06, 0.55, 0.9), wood, Vector3(-0.5 + 0.25 * i, 0.45, 0))
		for i in 2:
			var hen := _hen([c, Color(0.60, 0.30, 0.15)][i])
			n.add_child(hen)
			hen.position = Vector3(-0.28 + 0.56 * i, 0.55, 0.1 - 0.2 * i)
			hen.rotation.y = 0.6 - 1.4 * i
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
	# For a blink they still know which corner you took.
	if unseen < 0.8 and calm <= 0.0: known = boat.pos
	_nav.tick(known)
	time += dt
	_told = maxf(0.0, _told - dt)
	_bump = maxf(0.0, _bump - dt)
	if calm > 0.0:
		calm -= dt
		points += dt * 5.0
		if calm <= 0.0: _back("Daar zijn ze weer", "Een nieuwe patrouille heeft je gezien")
	else:
		points += dt * 10.0 * stars
		if unseen < 1.0: _star_t += dt
		if _star_t > STEP and stars < most: _up()
		_wait -= dt
		if _wait <= 0.0 and unseen < 1.0:
			_wait = 3.5
			_reinforce()
	_stunned = maxf(0.0, _stunned - dt)
	_wave(dt, boat)
	_dive(dt, boat)
	_feint(dt, boat)
	_units(dt, boat)
	_helicopter(dt, boat)
	_crates(dt, boat)
	_ropes(dt, boat)
	_deliveries(boat)
	for r in _rockets.duplicate():
		r.t += dt / 0.7
		if r.t < 1.0: continue
		_burst(r.goal)
		r.node.queue_free()
		_rockets.erase(r)
		main.sound.one("thud", 0.6, 1.0)
		main.shake = maxf(main.shake, 0.3)
		if r.up:
			heli.away = 20.0
			points += 400
			main._on_event("Helikopter ziet sterretjes!", 400)
		else:
			distract(3.8)
			main.hud.say("Oeh! Aah!", "De politie kijkt omhoog")
	if wouter.step(dt, boat):
		motor_off = true
		main.hud.say("Motor uit!", "\"Zo. En nu de papieren.\"")
		grip = 1.0
	if grip >= 1.0:
		on = false
		over.emit(true)


## You are being put back in the water: they drift until you are there.
func hold(dt: float) -> void:
	if not on: return
	for u in units:
		u.speed = move_toward(u.speed, 3.0, 12.0 * dt)
		if not u.block: u._slide(Boat.dir(u.yaw) * u.speed * dt)


## Lightning: now and then the radio of a patrol boat takes the blow.
func struck() -> void:
	if not on or _rng.randf() > 0.55: return
	var near := units.filter(func(u): return not u.block and u.dazed <= 0.0 and u.pos.distance_to(main.boat.pos) < 70.0)
	if near.is_empty(): return
	var u = near[_rng.randi() % near.size()]
	u.hit(1.2)
	_burst(Vector3(u.pos.x, 2.0, u.pos.y))
	points += 200
	main._on_event("Kortsluiting bij de politie!", 200)


## Everyone stops to fish him out of the water.
func _overboard() -> void:
	points += 400
	main._on_event("Wouter overboord!", 400)
	main.prizes.add("wouter")
	grip = 0.0
	distract(3.2)


## Another colour: they are looking for a boat that is no longer there.
func _paint() -> void:
	stars = maxi(1, stars - 2)
	_star_t = 0.0
	points += 300
	prize = 300
	_lose_them(12.0, true)
	sprayed.emit()
	shakes += 1
	shaken.emit()


## The gates of the lock went shut between you and them. Twice in a row gives you your rest, but no star.
func locked() -> bool:
	var fresh := not lock_used()
	_lose_them(12.0, true)
	if not fresh: return false
	points += 300
	prize = 300
	shakes += 1
	_lock_at = shakes
	shaken.emit()
	return true


## The last time you shook them off was with the lock.
func lock_used() -> bool: return _lock_at == shakes and shakes > 0


func _lose_them(seconds: float, at_once := false) -> void:
	lost = 0.0
	grip = 0.0
	calm = seconds
	rest = seconds
	unseen = 9.0
	for u in units.duplicate():
		u.block = false
		if at_once or u.pos.distance_to(main.boat.pos) > 70.0:
			_drop(u)
			units.erase(u)
		else:
			u.idle = true
			u.busy = false
	_no_gate()
	_no_rope()
	_next_rope = 9.0
	_next_block = maxf(_next_block, 8.0)
	heli.away = 18.0


## The rest is over.
func _back(text: String, sub: String) -> void:
	calm = 0.0
	unseen = 0.0
	met = false
	_hunt = 0.0
	lost = 0.0
	known = main.boat.pos
	_nav.tick(known, true)
	for u in units:
		u.idle = false
		u.busy = true
	_reinforce()
	_wait = 5.0
	main.hud.say(text, sub)
	main.sound.one("beep", 1.1, 0.8)


## They sail to where they think you are going. Lean one way for a moment, then shoot off the other way.
func _feint(dt: float, boat) -> void:
	_wise = maxf(0.0, _wise - dt)
	var had := _lean
	_lean = lerpf(_lean, boat.steer, 1.0 - exp(-2.4 * dt))
	if _wise > 0.0 or calm > 0.0 or boat.airborne or boat.on_land or absf(had) < 0.30 or absf(boat.steer) < 0.55 or signf(had) == signf(boat.steer): return
	var hit := 0
	for u in units:
		if u.block or u.idle or not u.sees or u.dazed > 0.0 or u.pos.distance_to(boat.pos) > 26.0: continue
		u.fool(boat, signf(had))
		hit += 1
	if hit == 0: return
	_wise = 5.0
	_lean = 0.0
	grip = maxf(0.0, grip - 0.15)
	points += 100
	main._on_event("Schijnbeweging!", 100)


## Out of the open and into a ditch with them behind you: that is how you do it.
func _dive(dt: float, boat) -> void:
	open = lerpf(open, smoothstep(8.0, 20.0, -Map.water_distance(boat.pos)), 1.0 - exp(-1.5 * dt))
	_ditch_rest = maxf(0.0, _ditch_rest - dt)
	var small: bool = not boat.on_land and boat.bank > -4.2 and boat.pos.distance_to(Map.route[Map.nearest_route(boat.pos)]) > 13.0
	_ditch = _ditch + dt if small else maxf(0.0, _ditch - 2.0 * dt)
	if _ditch < 0.7 or _ditch_rest > 0.0 or calm > 0.0 or not met: return
	_ditch_rest = 14.0
	boat.boost = maxf(boat.boost, 1.4)
	lost += 0.8
	points += 200
	main._on_event("Het slootje in!", 200)


## Coming down from a jump in the middle of them: your wave throws them aside.
func _wave(dt: float, boat) -> void:
	_shove = maxf(0.0, _shove - dt)
	var down: bool = _air and not boat.airborne
	_air = boat.airborne
	if not down or _shove > 0.0 or boat.immune > 0.0: return
	var hit := 0
	# The heavy console boat makes the biggest wave.
	var reach: float = 8.0 + (2.0 + 2.5 * boat.skill if main.like() == "console" else 0.0)
	for u in units:
		var gap: float = u.pos.distance_to(boat.pos)
		if u.block or u.idle or gap > reach: continue
		u._slide((u.pos - boat.pos).normalized() * maxf(1.0, 3.6 - 0.25 * gap))
		_splash(u.pos)
		u.speed *= 0.4
		u.dazed = maxf(u.dazed, 1.4)
		hit += 1
	if hit == 0: return
	_shove = 7.0 - (1.5 * boat.skill if main.like() == "console" else 0.0)
	grip = maxf(0.0, grip - 0.35)
	points += 100 * hit
	main._on_event("Natte politie!", 100 * hit)
	main._blow_water(1.0)


func _up() -> void:
	_star_t = 0.0
	if stars < most:
		stars += 1
		raised.emit(stars)


func _units(dt: float, boat) -> void:
	var near := 0.0
	var seen := false
	var closest := INF
	# Eyes reach less far in the dark and in the fog, and further when they already have you.
	var eyes := 62.0 if main.world.now in ["dag", "avond", "winter"] else 44.0
	if main.world.now == "mist": eyes = 26.0      # in fog you may lose them on open water too
	elif level == "meer" and time > 20.0: eyes = minf(eyes, 34.0)      # low sun on the water: they squint, and there is little else to hide behind
	if unseen > 1.0: eyes *= 0.72
	eyes *= boat.type.get("quiet", 1.0) if main.mode == "boat" else 1.0
	# Two at a time; the others stay a little behind.
	var line := units.filter(func(u): return not u.block and u.dazed <= 0.0)
	line.sort_custom(func(a, b): return a.pos.distance_squared_to(boat.pos) < b.pos.distance_squared_to(boat.pos))
	for i in line.size():
		line[i].wait = i >= 2
		line[i].ease = fmod(time, 24.0) > 16.0
	# Among the houses everybody takes it a little easier, so there is time to see what happens there.
	var town: bool = main.mode == "boat" and Nav.room(Nav.cell(boat.pos)) < 7.0 and Map.near(boat.pos, "house").any(func(h): return Vector2(h[0], h[1]).distance_squared_to(boat.pos) < 500.0)
	if main.mode == "boat": boat.pace = move_toward(boat.pace, 0.86 if town else 1.0, 0.25 * dt)
	reach = eyes
	for u in units:
		u.hunt(dt, boat, _nav, units, calm <= 0.0 and unseen < 1.0, eyes, _rng)
		var gap: float = u.pos.distance_to(boat.pos)
		if u.block:
			if not _gate.is_empty() and _gate.has("passed") or gap > 170.0:
				u.block = false
			continue
		closest = minf(closest, gap)
		if u.idle:
			# Right under his nose is not hiding.
			seen = seen or u.sees and gap < 20.0 and calm < rest - 5.0
			continue
		if u.dazed > 0.0:
			var off := Hunter.overlap(Hunter.hull(boat), u.shape()) if boat.y < 1.2 else Vector2.ZERO
			if off != Vector2.ZERO: u._slide(off)
			continue
		seen = seen or u.sees
		# Never on top of you: they are pushed aside, not you.
		# Where there is no room for them to go, you give way a little too.
		var push := Hunter.overlap(Hunter.hull(boat), u.shape()) if boat.y < 1.2 else Vector2.ZERO
		if push != Vector2.ZERO:
			u._slide(push)
			var rest_: Vector2 = Hunter.overlap(Hunter.hull(boat), u.shape())
			if rest_ != Vector2.ZERO and Map.water_distance(boat.pos - rest_) < -0.8: boat.pos -= rest_
			elif rest_ != Vector2.ZERO: u.pos -= Boat.dir(boat.vel_yaw) * rest_.length()
			u.speed = minf(u.speed, maxf(boat.speed, 3.0))
		if gap < 7.0 and boat.y < 1.6: near += 1.0 - 0.6 * smoothstep(3.0, 7.0, gap)
		# A ram.
		if push != Vector2.ZERO and _bump <= 0.0:
			_bump = 1.2
			boat.speed *= 0.91
			boat.flow = maxf(0.0, boat.flow - 0.25)
			var shove_: Vector2 = (boat.pos - u.pos).normalized()
			boat.vel_yaw = lerp_angle(boat.vel_yaw, atan2(-shove_.x, -shove_.y), 0.22)
			u.speed *= 0.7
			main.shake = maxf(main.shake, 0.42)
			main.sound.one("thud", 1.1, 0.8)
			grip += 0.03
			if u.ski and boat.speed > 18.0: u.hit(0.8)
		# Long enough side by side: he comes over.
		if gap < 5.2 and not u.ski and grip > 0.30 and time > 12.0 and stars >= 2 and wouter.state == "" and wouter.rest <= 0.0 and boat.y < 1.0 and main.mode == "boat" and boat.immune <= 0.0:
			wouter.leap(u.pos)
			grip = 0.15
			u.dazed = 2.6
	# Slow and close is what gets you caught.
	var slow := 1.0 - smoothstep(9.0, 19.0, boat.speed)
	if near > 0.0 and boat.immune <= 0.7: grip += dt * minf(near, 1.6) * (0.025 + 0.22 * slow) * (1.0 + 0.9 * open) * lerpf(0.2, 1.0, smoothstep(3.0, 14.0, time))   # time to get going
	elif near <= 0.0: grip -= dt * 0.22      # a blow is no hiding place: they wait next to you
	grip = clampf(grip, 0.0, 1.0)
	# Far behind and out of the way: bring them round again somewhere ahead.
	for u in units.duplicate():
		if u.idle and u.pos.distance_to(boat.pos) > 75.0 or not u.block and not u.idle and (unseen < 1.0 or u.pos.distance_to(boat.pos) > 190.0) and (_nav.far(Nav.afloat(u.pos)) < 0 and u.pos.distance_to(boat.pos) > 40.0 or u.pos.distance_to(boat.pos) > 150.0):
			_drop(u)
			units.erase(u)
	if calm > 0.0:
		if seen: _back("Betrapt!", "Je voer er vlak langs")
	elif not met:
		_hunt += dt
		unseen = 0.0
		met = seen and closest < 34.0 or _hunt > 22.0
	elif seen or heli.lit:
		if unseen > 2.0 and lost > 1.5: main.hud.say("Daar is hij!", "Ze hebben je weer gezien")
		unseen = 0.0
		lost = maxf(0.0, lost - 2.5 * dt)
	else:
		unseen += dt
		if time > 4.0 and unseen > 0.7: lost += dt * (0.6 if closest < 16.0 else 1.0) * lerpf(1.0, 0.45, open) * (1.25 if boat.bank > -4.2 else 1.0)
		if unseen > 1.0 and _told <= 0.0 and time > 4.0:
			_told = 20.0
			main.hud.say("Uit het zicht!", "Blijf uit beeld tot de balk vol is")
		if lost >= hide_time():
			prize = 500 * stars
			points += prize
			# It cools down a little, but never below what goes with the time you have been at it.
			stars = clampi(stars - 1, mini(1 + int(time / 60.0), most), most)
			_star_t = 0.0
			_lose_them(REST)
			shakes += 1
			shaken.emit()
	if calm <= 0.0 and unseen > 1.0:
		for u in units: u.idle = false
	sheds.step(dt, boat, calm <= 0.0 and (closest < 20.0 and seen or heli.lit))
	_next_block -= dt
	if stars >= 3 and calm <= 0.0 and unseen < 1.0 and _next_block <= 0.0 and _gate.is_empty():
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
			_no_gate()
			_next_block = 24.0


## Straight through a road block instead of through the gap: the two boats spin aside, and the others are right behind you.
func rammed(id: int, hard: bool) -> void:
	if id < 990 or not hard or not on or _gate.is_empty() or _gate.has("passed"): return
	var boat = main.boat
	var ahead := Boat.dir(boat.vel_yaw)
	for u in units:
		if not u.block: continue
		u.block = false
		var off: float = (u.pos - boat.pos).cross(ahead)
		var away: Vector2 = Vector2(-ahead.y, ahead.x) * (-1.0 if off > 0.0 else 1.0) + ahead * 0.5
		u.hit(1.0)
		u._low = atan2(-away.x, -away.y)
		u.speed = 13.0
		_splash(u.pos)
	_gate.passed = true
	blocks_passed += 1
	grip = minf(0.95, grip + 0.22)
	main.shake = maxf(main.shake, 0.6)
	main.sound.one("thud", 0.75, 1.0)
	main.hud.say("Dwars erdoor!", "Dat kost lak")
	main._on_event("Blokkade geramd!", 150)


## Seconds out of sight before they give up.
func hide_time() -> float:
	var long := 5.0 if main.world.now in ["dag", "avond", "winter"] else 3.8
	# Low and quiet: a punter is gone before you know it.
	return long * (0.88 - 0.12 * main.boat.skill) if main.like() == "punter" else long


## How far along the next star is.
func rising() -> float:
	return clampf(_star_t / STEP, 0.0, 1.0) if on and calm <= 0.0 and stars < most else 0.0


## For the screen: 0 they see you, 1 they are searching, 2 quiet water; and how far along that is.
func hiding() -> Array:
	if not on: return [0, 0.0]
	if calm > 0.0: return [2, calm / rest]
	return [1, minf(lost / hide_time(), 1.0)] if unseen > 1.0 else [0, 0.0]


func _helicopter(dt: float, boat) -> void:
	heli.away = maxf(0.0, heli.away - dt)
	var want: bool = stars >= 4 and main.world.now != "storm" and calm <= 0.0 and heli.away <= 0.0
	if want and not heli.on:
		heli.on = true
		heli.pos = boat.pos - Boat.dir(boat.vel_yaw) * 130.0
		heli.spot = heli.pos
		heli.v = Vector2.ZERO
		heli.blind = 0.0
		_flown = 0.0
		main.hud.say("Helikopter!", "Riet, bomen en bruggen verbergen je")
	if not heli.on: return
	_flown += dt
	if _flown > 24.0 and heli.away <= 0.0:
		heli.away = 28.0
		main.hud.say("Helikopter moet tanken", "Even geen licht van boven")
	var hidden: bool = boat.in_reeds or Map.forest(boat.pos) > 0.45 or Map.roof(boat.pos, Boat.dir(boat.vel_yaw)) > 0.8
	heli.blind = heli.blind + dt if hidden else maxf(0.0, heli.blind - 0.5 * dt)
	var goal: Vector2 = boat.pos + Boat.dir(boat.vel_yaw) * 9.0
	if heli.away > 0.0 or not want: goal = heli.pos + Vector2(80, 50)
	elif heli.blind > 1.2 or unseen > 2.5: goal = (heli.spot if heli.blind > 1.2 else known) + Vector2(sin(time * 0.9), cos(time * 0.7)) * 14.0
	var pull: Vector2 = ((goal - heli.pos) * 1.1).limit_length(31.0)
	heli.v = heli.v.lerp(pull, 1.0 - exp(-1.4 * dt))
	heli.pos += heli.v * dt
	var aim: Vector2 = boat.pos if heli.blind <= 1.2 and unseen <= 2.5 else goal
	heli.spot += ((aim - heli.spot) * 2.6).limit_length(36.0) * dt
	heli.lit = heli.blind <= 1.2 and heli.spot.distance_to(boat.pos) < 7.0 and heli.away <= 0.0
	if heli.away > 0.0 and heli.pos.distance_to(boat.pos) > 260.0: heli.on = false
	if heli.blind > 5.0:
		heli.away = 16.0
		heli.blind = 0.0
		main._on_event("Helikopter kwijt!", 400)


func _crates(dt: float, boat) -> void:
	_next_goods -= dt
	if _next_goods <= 0.0 and unseen < 1.0:
		_next_goods = 9.0
		if goods.size() < 4:
			var c := _nav.pick(_rng, 14, 28, boat.pos, Boat.dir(boat.vel_yaw), 1.5)
			if c >= 0:
				var kind: String = "vuurpijl" if heli.on and _rng.randf() < 0.5 else ["paling", "tank", "paling", "friet", "kippen", "vuurpijl"][_rng.randi() % 6]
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
		if u.block and u.pos.distance_to(me) < 26.0: out.append([u.pos.x, u.pos.y, u.yaw, 2.2, 5.6, 1.9, 990 + i])
	return out


func update(dt: float, t: float, me: Vector3) -> void:
	if on: sheds.update(t, Vector2(me.x, me.z))
	wouter.update(dt, t)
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
	for r in _rockets:
		var f: float = clampf(r.t, 0.0, 1.0)
		r.node.position = r.from.lerp(r.goal, f * f)
		r.node.basis = Basis(Quaternion(Vector3.UP, (r.goal - r.from).normalized()))
	for h in _hens.duplicate():
		h.left -= dt
		if h.left <= 0.0:
			h.node.queue_free()
			_hens.erase(h)
			continue
		h.node.position.y = h.y + 0.35 * absf(sin(t * 6.0 + h.k * 1.3))
		h.node.rotation.y = sin(t * 3.0 + h.k * 2.0) * 1.5
		for w in h.node.get_children():
			if w.has_meta("side"): w.rotation.z = w.get_meta("side") * (0.3 + 0.8 * sin(t * 26.0 + h.k))
	if not _rope.is_empty(): _rope.node.position.y = Map.wave(_rope.p, t) * 0.6
	for i in _old.size() + (0 if drop.is_empty() else 1): main.story.greet(_old[i] if i < _old.size() else drop, i, dt, t)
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
	# In the sun you hardly see it, in the dark it is the only thing you see.
	var power: float = {"nacht": 1.5, "oudjaar": 1.5, "kerstnacht": 1.4, "avond": 0.8, "mist": 0.9, "storm": 1.0}.get(main.world.now, 0.32)
	for m in [_beam, _pool_light]: m.material_override.set_shader_parameter("power", power)
	_pool_light.position = to
	_pool_light.scale = Vector3(5.6, 1, 5.6)


## How loud the siren is.
func siren() -> float:
	if not on or calm > 0.0: return 0.0
	var gap := INF
	for u in units: gap = minf(gap, u.pos.distance_to(main.boat.pos))
	return 0.08 + 0.42 * clampf(1.0 - gap / 80.0, 0.0, 1.0) if gap < INF else 0.0


## Where they look, for the little map: place, direction, how far, sees you.
func cones() -> Array:
	return units.filter(func(u): return not u.block and u.dazed <= 0.0).map(func(u): return [u.pos, u.yaw, reach * (0.6 if u.idle else 1.0), u.sees and calm <= 0.0]) if on else []


func dots(clock: float) -> Array:
	var out := []
	var red := fmod(clock, 0.4) < 0.2
	for g in goods: out.append([g.pos, Color(1.0, 0.75, 0.25), 5.5])
	for u in units: out.append([u.pos, Color(0.95, 0.20, 0.18) if red != u.ski else Color(0.25, 0.50, 1.0), 5.5 if u.ski else 6.5])
	if not _rope.is_empty(): out.append([_rope.p, Color(0.98, 0.85, 0.20), 4.5])
	if heli.on: out.append([heli.pos, Color(1.0, 0.95, 0.7), 6.0])
	return out
