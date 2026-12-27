extends Node3D
## A cup: a row of races against your four friends, with points, a table after every race, and three blocks on the water
## for who did best. How far you are is kept: you can go on tomorrow.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Strijd = preload("res://scripts/strijd.gd")
const Book = preload("res://scripts/boek.gd")
## Both end at home, where the blocks lie.
const CUPS := {
	"sloten": {"name": "De Slotencup", "laps": ["gracht", "dorp", "riet", "wijde"], "say": "Vier korte races: Giethoorn, het dorp, het riet en de Wijde.", "sec": "Een minuut of vijf."},
	"wieden": {"name": "De Wiedencup", "laps": ["giet", "sluis", "meer", "petgat", "rond"], "say": "Vijf lange races, in elk dorp een. Neem brood mee.", "sec": "Een kwartier."}}
const POINTS := [10, 7, 5, 3, 1]
const PLACE := ["Eerste", "Tweede", "Derde", "Vierde", "Vijfde"]
const WORDS := {"jij": "Geen haast, stond er. Dat was gelogen.", "Sproet": "Ik heb nog nooit iets gewonnen! Mag hij mee naar huis?", "Lange": "Sorry allemaal. Volgend jaar doe ik rustiger aan.",
	"Krullie": "Ik zou zeggen dat het spannend was. Maar nee.", "Slof": "Is dit een beker? Ik dacht: een vergiet."}
const LINE := [Vector2(1010, 150), Vector2(1, 0)]
const BLOCKS := [[0.0, 1.10], [-1.5, 0.75], [1.5, 0.45], [-3.1, 0.0], [3.1, 0.0]]       # aside, high: from first to last

var main: Node
## True from the start of a race for the cup until you leave it.
var on := false
var _folk: Array = []
var _cup: Node3D
var _paper: CPUParticles3D


func setup(new_main: Node) -> void:
	main = new_main
	visible = false


## What you are in the middle of: {cup, leg, pts}, or nothing.
static func run() -> Dictionary: return Book.open().get_value("race", "cup", {})


static func _write(q: Dictionary) -> void:
	Book.open().set_value("race", "cup", q)
	Book.keep()


## The best you did in it: 3 for first, 2, 1, 0.
static func stars(which: String) -> int: return Book.open().get_value("race", "cups", {}).get(which, 0)


static func lap() -> String: return CUPS[run().cup].laps[run().leg]


func start(which: String) -> void:
	if run().get("cup", "") != which: _write({"cup": which, "leg": 0, "pts": {}})


## Names in the order in which they came in. Gives the card back: [title, rows, whether this was the last race].
func score(order: Array) -> Array:
	var q := run().duplicate(true)
	for i in order.size(): q.pts[order[i]] = q.pts.get(order[i], 0) + POINTS[i]
	q.leg += 1
	var legs: int = CUPS[q.cup].laps.size()
	_write(q)
	var rows := table().map(func(n): return "%d.  %s  %d  (+%d)" % [table().find(n) + 1, "Jij" if n == "jij" else n, q.pts[n], POINTS[order.find(n)]])
	return ["%s in race %d van %d" % [PLACE[order.find("jij")], q.leg, legs], rows, q.leg >= legs]


## From first to last. Just as many points: you are the one who sails here.
static func table() -> Array:
	var pts: Dictionary = run().get("pts", {})
	var names := pts.keys()
	names.sort_custom(func(a, b): return pts[a] > pts[b] or pts[a] == pts[b] and (a == "jij" or b != "jij" and a < b))
	return names


## The last race is over: the blocks, and then the card.
func finish(after: Callable) -> void:
	var names := table()
	var which: String = run().cup
	var mine := names.find("jij")
	var won := {0: 3, 1: 2, 2: 1}.get(mine, 0) as int
	var all: Dictionary = Book.open().get_value("race", "cups", {})
	all[which] = maxi(all.get(which, 0), won)
	Book.open().set_value("race", "cups", all)
	if mine == 0: Book.open().set_value("race", "cupwinst", int(Book.open().get_value("race", "cupwinst", 0)) + 1)
	var pts: Dictionary = run().pts
	_write({})
	if mine == 0: main.prizes.add("cup")
	blocks(names, CUPS[which].name, WORDS, func():
		after.call({"title": "%s is van jou!" % CUPS[which].name if mine == 0 else "%s in %s" % [PLACE[mine], CUPS[which].name.replace("De", "de")], "stars": won,
			"rows": names.map(func(n): return "%d.  %s  %d punten" % [names.find(n) + 1, "Jij" if n == "jij" else n, pts[n]])}))


## Three blocks on the water, for these five; after it what comes next.
func blocks(names: Array, title: String, words: Dictionary, after: Callable) -> void:
	_build(names)
	var first: String = names[0]
	var film := {"line": LINE, "at": 408, "mood": "avond", "shots": [
		{"sec": 4.0, "cam": [[-9, 13, 4.2], [-5, 9.5, 2.6]], "see": [[0, 0, 1.4], [0, 0, 1.6]], "fov": 46, "say": ["geert", "%s! Dit is de uitslag, en ik doe niet aan discussie." % title], "put": {"geert": [7.5, 3.0, 0.0]}},
		{"sec": 3.2, "cam": [[2.6, 4.6, 1.9], [1.9, 4.6, 1.9]], "see": [[1.0, 0, 1.4], [0.4, 0, 1.6]], "fov": 48, "say": ["geert", "Derde: %s. Tweede: %s." % [_name(names[2]), _name(names[1])]]},
		{"sec": 5.0, "cam": [[0.9, 4.8, 2.0], [0.2, 6.2, 2.2]], "see": [[0, 0, 2.75], [0, 0, 2.55]], "fov": 46, "say": [first.to_lower(), words[first]], "sound": ["finish", 1.0]}]}
	main.scene.begin("cup", func():
		_clear()
		after.call(), film)


static func _name(n: String) -> String: return "die neef van me" if n == "jij" else n


func _clear() -> void:
	visible = false
	for c in get_children(): c.queue_free()
	_folk.clear()


func _build(names: Array) -> void:
	_clear()
	visible = true
	position = Vector3(LINE[0].x, 0, LINE[0].y)
	var wood := World.material(Color(0.55, 0.40, 0.24))
	var dark := World.material(Color(0.30, 0.21, 0.13))
	for k in 5: World.add(self, World.box(8.0, 0.10, 0.46), wood if k % 2 else World.material(Color(0.50, 0.36, 0.21)), Vector3(0, 0.42, -1.0 + k * 0.5))
	for x in [-3.2, 0.0, 3.2]: World.add(self, World.box(0.7, 0.42, 2.5), World.material(Color(0.12, 0.30, 0.52)), Vector3(x, 0.16, 0))
	for i in 5:
		var b: Array = BLOCKS[i]
		if b[1] > 0.0:
			World.add(self, World.box(1.4, b[1], 1.1), World.material([Color(0.92, 0.66, 0.16), Color(0.80, 0.80, 0.82), Color(0.72, 0.44, 0.24)][i]), Vector3(b[0], 0.47 + b[1] * 0.5, 0))
			World.add(self, World.box(1.5, 0.06, 1.2), dark, Vector3(b[0], 0.47 + b[1], 0))
			var n := Label3D.new()
			n.text = str(i + 1)
			n.font = preload("res://scripts/look.gd").big()
			n.font_size = 96
			n.pixel_size = 0.0046
			n.outline_size = 0
			n.modulate = Color(0.25, 0.16, 0.09)
			n.position = Vector3(b[0], 0.45 + b[1] * 0.5, 0.56)
			add_child(n)
		var who := Person.new()
		add_child(who)
		if names[i] == "jij":
			var mine: Array = Dress.parts(false)
			who.wear("jij", mine[1], mine[2], mine[0], mine[3])
		else:
			var c: Array = main.scene.CAST[names[i].to_lower()]
			who.wear(c[1], c[2])
		who.position = Vector3(b[0], 0.50 + b[1], 0.0)
		who.rotation.y = PI       # towards the camera
		_folk.append(who)
	# The cup itself, over the head of whoever won it.
	_cup = Node3D.new()
	_folk[0].add_child(_cup)
	var gold := World.material(Color(0.95, 0.70, 0.18))
	gold.metallic = 0.6
	gold.roughness = 0.3
	for q in [[0.05, 0.15, 0.26, 0.20], [0.03, 0.03, 0.10, 0.03], [0.09, 0.12, 0.05, -0.04]]:
		var m := CylinderMesh.new()
		m.bottom_radius = q[0]
		m.top_radius = q[1]
		m.height = q[2]
		m.radial_segments = 16
		World.add(_cup, m, gold, Vector3(0, q[3], 0))
	for side in [-1.0, 1.0]:
		var ear := TorusMesh.new()
		ear.inner_radius = 0.055
		ear.outer_radius = 0.08
		ear.rings = 12
		ear.ring_segments = 6
		var n: Node3D = World.add(_cup, ear, gold, Vector3(side * 0.16, 0.22, 0))
		if n: n.rotation.x = PI * 0.5
	_paper = CPUParticles3D.new()
	_paper.amount = 90
	_paper.lifetime = 5.0
	_paper.preprocess = 1.5
	_paper.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_paper.emission_box_extents = Vector3(4.5, 0.4, 2.2)
	_paper.position = Vector3(0, 6.0, 0)
	_paper.gravity = Vector3(0, -0.25, 0)
	_paper.initial_velocity_min = 0.6
	_paper.initial_velocity_max = 1.1
	_paper.direction = Vector3(0.2, -1, 0)
	_paper.spread = 25.0
	_paper.angular_velocity_min = -300
	_paper.angular_velocity_max = 300
	var flake := QuadMesh.new()
	flake.size = Vector2(0.10, 0.06)
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flake.material = ink
	_paper.mesh = flake
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = [0.0, 0.25, 0.5, 0.75]
	g.colors = [Color(0.95, 0.45, 0.10), Color(0.12, 0.52, 0.50), Color(0.98, 0.86, 0.40), Color(0.86, 0.22, 0.22)]
	_paper.color_initial_ramp = g
	add_child(_paper)


func update(dt: float, t: float) -> void:
	if not visible: return
	position.y = Map.wave(LINE[0], t) * 0.8
	rotation.z = 0.012 * sin(t * 1.1)
	for i in _folk.size():
		var k := sin(t * (8.0 if i == 0 else 6.0) + i * 2.0)
		var p := {}
		if i == 0: p = {"hl": Vector3(-0.17, 1.98 + 0.05 * k, -0.10), "hr": Vector3(0.17, 1.98 + 0.05 * k, -0.10), "hip": Vector3(0, 0.93 + 0.02 * k, 0), "look": Vector3(0.12, 0, 0)}
		elif i < 3: p = {"hr": Vector3(0.36, 1.62 + 0.10 * k, -0.14), "look": Vector3(0, 0.3 if i == 1 else -0.3, 0)}
		else: p = {"hl": Vector3(-0.07 - 0.05 * k, 1.22, -0.36), "hr": Vector3(0.07 + 0.05 * k, 1.22, -0.36), "look": Vector3(0.1, -0.3 if i == 3 else 0.3, 0)}
		_folk[i].pose(p, dt, 14.0)
	if _cup: _cup.position = Vector3(0, 2.02 + 0.05 * sin(t * 8.0), -0.12)
