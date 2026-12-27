extends Node3D
## Where you tinker with your boat: a patch of grass for the home-made plank, a small shed for the tube, a shop for
## the real boards, an old boathouse for the wooden boats and a dealer for the fast ones. High above the map, only there while the page of the shed is open.
## The stars of the story bring four more things to every place.

const Look = preload("res://scripts/look.gd")
const Craft = preload("res://scripts/craft.gd")
const Dress = preload("res://scripts/dress.gd")
const Person = preload("res://scripts/person.gd")
const Hond = preload("res://scripts/hond.gd")
const PLACE_OF := {"plank": "werk_gras", "band": "werk_hok", "deur": "werk_hok", "kneeboard": "werk_winkel", "wakeboard": "werk_winkel", "surf": "werk_winkel", "ik": "werk_winkel"}
const NAMES := {"werk_gras": "Het grasveldje", "werk_hok": "Het schuurtje", "werk_winkel": "Watersport De Hekgolf", "werk_schuur": "De botenschuur", "werk_zaak": "Jachtwerf De Wijde"}
const NEED := [4, 12, 25, 45]
const NEW := {
	"werk_gras": ["een vuurtje", "een parasol", "bier en een stoel", "lampjes"],
	"werk_hok": ["een radio", "twee krukjes", "een koelkast", "lampjes"],
	"werk_winkel": ["een rek met aanbiedingen", "zitballen", "een filmpje en koffie", "vlaggetjes en bekers"],
	"werk_schuur": ["een radio", "een kachel", "een koelkast", "lampjes en bekers"],
	"werk_zaak": ["motoren op een rij", "een rode loper", "een bank en koffie", "vlaggetjes en bekers"],
}
const AT := Vector3(0, 400, 0)
## How high the thing lies, and how you look at it: distance, height of the middle, height of the camera, extra on a tall screen.
const LIES := {"werk_gras": 0.76, "werk_hok": 0.44, "werk_winkel": 0.84}
const VIEW := {"werk_gras": [5.0, 0.95, 1.2, 1.25], "werk_hok": [6.2, 1.05, 0.9, 1.45], "werk_winkel": [7.9, 1.75, 0.5, 1.5], "werk_schuur": [8.6, 1.45, 0.75, 1.6], "werk_zaak": [9.6, 1.6, 1.0, 1.6]}

var _leaf: Material
var on := false
var place := ""
var stand := Node3D.new()      # what you are working on
var _places := {}
var _what := ""
var _motor: Node3D
var _puff := CPUParticles3D.new()
var _turn := 0.0
var _pop := 1.0
var _glow := OmniLight3D.new()


func setup(leaf: Material) -> void:
	_leaf = leaf
	position = AT
	visible = false
	add_child(stand)
	_glow.omni_range = 11.0
	_glow.position = Vector3(0.6, 3.4, 0)
	add_child(_glow)
	_puff.emitting = false
	_puff.one_shot = true
	_puff.amount = 46
	_puff.lifetime = 0.9
	_puff.explosiveness = 0.8
	_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_puff.emission_box_extents = Vector3(0.8, 0.3, 2.0)
	_puff.direction = Vector3(0.6, 1, 0)
	_puff.spread = 60.0
	_puff.initial_velocity_min = 0.4
	_puff.initial_velocity_max = 1.6
	_puff.gravity = Vector3(0, 0.3, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 8
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	ball.material = m
	_puff.mesh = ball
	var thin := Curve.new()
	thin.add_point(Vector2(0, 0.5))
	thin.add_point(Vector2(0.3, 1.0))
	thin.add_point(Vector2(1, 0.0))
	_puff.scale_amount_curve = thin
	_puff.position = Vector3(0.3, 1.2, 0)
	add_child(_puff)


static func level(stars: int) -> int:
	return NEED.filter(func(n): return stars >= n).size()


## What the next stars bring to this place.
static func coming(where: String, stars: int) -> String:
	var k := level(stars)
	return "Nog %d sterren: %s." % [NEED[k] - stars, NEW[where][k]] if k < NEED.size() else "Mooier wordt het hier niet."


## The open side towards the sun, a little from the left.
func face(sun: Vector3) -> void:
	rotation.y = atan2(-sun.z, sun.x) - 0.55


static func place_of(what: String) -> String:
	return Craft.BOATS[what].place if Craft.BOATS.has(what) else PLACE_OF[what]


## What stands here now: the boat right side up, for the rings of the parts.
var piece: Node3D
var _me: Person
## Your own finger turns it; after a while it goes back to swaying by itself.
var _spin := 0.0
var _push := 0.0
## Shows you the stern, until your own finger turns it on.
var stern := false:
	set(v):
		if v and not stern: _aim = true
		elif not v and stern:
			_aim = false
			_back = true
		stern = v
var _aim := false
var _back := false


func push(dx: float) -> void:
	_aim = false
	_back = false
	_push = clampf(_push - dx * 0.5, -9.0, 9.0)
	_spin -= dx * 0.009


## what: plank, the kind of boat, or "ik". build: gives the painted model as a child of the node you hand it.
## upright: you are fixing things onto it, so it stands on its keel.
func show_up(what: String, file: String, stars: int, build: Callable, upright := false) -> void:
	if not on: _spin = 0.0
	on = true
	place = place_of(what)
	if not _places.has(place): _places[place] = _build(place)
	for k in _places:
		_places[k].visible = k == place
		for c in _places[k].find_children("extra*", "", true, false): c.visible = int(str(c.name).trim_prefix("extra")) <= level(stars) and not (Craft.BOATS.has(what) and str(c.name) == "extra2" and k == "werk_gras")
	_glow.visible = place != "werk_gras"
	_glow.light_color = Color(1.0, 0.86, 0.62) if place in ["werk_schuur", "werk_hok"] else Color(1.0, 0.98, 0.94)
	_glow.light_energy = 2.6 if place == "werk_schuur" else 1.8 if place == "werk_hok" else 0.9
	if _what != file: _pop = 0.0
	_what = file
	for c in stand.get_children():
		stand.remove_child(c)
		c.queue_free()
	stand.transform = Transform3D.IDENTITY
	_motor = null
	_me = null
	piece = null
	if what == "ik":
		_me = Person.new()
		stand.add_child(_me)
		var mine: Array = Dress.parts(false)
		_me.wear("jij", mine[1], mine[2], mine[0], mine[3])
		_me.position = Vector3.ZERO
		_me.rotation.y = -PI * 0.5
		_me.snap({"hl": Vector3(-0.30, 1.0, -0.12), "hr": Vector3(0.30, 1.0, -0.12)})
		if Hond.known() and not Hond.home():
			var pal := Node3D.new()
			stand.add_child(pal)
			pal.position = Vector3(0.10, 0, 0.72)
			pal.rotation.y = -PI * 0.5
			Hond.dye(Hond.make(pal), Dress.CLOTH[Dress.me.hond[1]])
		return
	var m: Node3D = build.call(stand, file)
	m.position = Vector3.ZERO
	piece = m
	if Craft.BOATS.has(what) and Craft.BOATS[what].has("flip") and not upright:
		# On its head on the trestles; the motor hangs on its own stand beside it.
		var flip: Array = Craft.BOATS[what].flip
		m.rotation.z = PI
		m.position = Vector3(0, flip[0], flip[1])
		for c in m.find_children("flag", "", true, false) + m.find_children("deel_*", "", true, false) + m.find_children("krat*", "", true, false): c.visible = false
		var motor := m.find_child("motor", true, false) as Node3D
		if motor:
			motor.get_parent().remove_child(motor)
			motor.owner = null
			stand.add_child(motor)
			motor.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.35), Vector3(1.55, 1.15, 3.05))
			_motor = motor
			_rack(motor.position)
	elif LIES.has(place) and not Craft.BOATS.has(what):
		m.position = Vector3(0, LIES[place], 0)
		m.rotation.y = 0.12
	else:
		m.position = Vector3(0, 1.0 if what == "console" else 0.62 if place == "werk_gras" else 0.88, 0.0)
		if place in ["werk_gras", "werk_winkel"]: _blocks(what)


## Two beams under a boat where there are no trestles.
func _blocks(what: String) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.30, 0.19)
	var high := 0.44 if place == "werk_gras" else 0.70
	for z in [-1.0, 1.0]:
		var b := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.7, high, 0.22)
		box.material = wood
		b.mesh = box
		b.position = Vector3(0, high * 0.5, z)
		stand.add_child(b)


## Two posts and a beam to hang the motor on.
func _rack(at: Vector3) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.40, 0.28, 0.18)
	for d in [[Vector3(0, -0.02, -0.02), Vector3(0.10, 0.26, 0.60)], [Vector3(0, -0.60, -0.30), Vector3(0.08, 1.12, 0.08)], [Vector3(0, -0.60, 0.30), Vector3(0.08, 1.12, 0.08)], [Vector3(-0.1, -1.10, -0.30), Vector3(0.70, 0.07, 0.09)], [Vector3(-0.1, -1.10, 0.30), Vector3(0.70, 0.07, 0.09)]]:
		var b := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = d[1]
		box.material = wood
		b.mesh = box
		b.position = at + (d[0] + Vector3(-0.10, 0, 0)).rotated(Vector3.UP, 0.35)
		b.rotation.y = 0.35
		stand.add_child(b)


## A cloud of paint in the new colour.
func sprayed(c: Color) -> void:
	_pop = 0.0
	_puff.color = Color(c.lightened(0.12), 0.75)
	_puff.restart()
	_puff.emitting = true


func leave() -> void:
	on = false
	visible = false


func update(dt: float) -> void:
	visible = on
	if not on: return
	_pop = minf(1.0, _pop + dt * 2.6)
	stand.scale = Vector3.ONE * (1.0 + 0.07 * sin(_pop * PI) * (1.0 - _pop))
	var p: Node3D = _places[place]
	var fire: Node3D = p.get_meta("fire") if p.has_meta("fire") else null
	_turn += dt
	if absf(_push) > 0.01:
		_spin -= _push * 0.012
		_push *= exp(-6.0 * dt)
	if _aim: _spin = lerp_angle(_spin, PI * 0.5 - 0.25, 1.0 - exp(-4.0 * dt))
	elif _back:
		_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-4.0 * dt))
		if absf(_spin) < 0.01: _back = false
	stand.rotation.y = _spin
	if _me:
		_me.pose({"hl": Vector3(-0.33, 0.98, -0.10 + 0.015 * sin(_turn * 1.7)), "hr": Vector3(0.30, 1.02, -0.16) if fmod(_turn, 7.0) > 1.3 else Vector3(0.40, 1.82 + 0.05 * sin(_turn * 14.0), -0.10), "hip": Vector3(0, 0.93 + 0.004 * sin(_turn * 1.7), 0), "look": Vector3(0, 0.22 * sin(_turn * 0.5), 0)}, dt, 9.0)
		_me.blow(0.15, 0.0, dt)
	if fire:
		fire.visible = p.find_child("extra1", true, false).visible
		fire.light_energy = 1.3 + 0.35 * sin(_turn * 11.0) + 0.25 * sin(_turn * 17.3)


## Where the camera stands: on the open side, swaying a little.
func view(cam: Camera3D, tall: bool) -> void:
	var a := 0.30 * sin(_turn * 0.32)
	var v: Array = VIEW[place] if not _me else [3.5, 0.98, 0.35, 1.45]
	if place in ["werk_gras", "werk_winkel"] and Craft.BOATS.has(_what): v = [8.2, 1.35, 0.9, 1.7]
	var far: float = v[0] * (v[3] if tall else 1.0)
	var mid := AT + Vector3(0, v[1], 0)
	cam.fov = 50.0
	cam.h_offset = 0.0 if tall else far * 0.29
	cam.v_offset = -far * 0.17 if tall else 0.0
	var up := far * 0.17 if tall else 0.0
	cam.position = mid + Vector3(0, up, 0) + Vector3(cos(a) * far, v[2], sin(a) * far).rotated(Vector3.UP, rotation.y)
	cam.look_at(mid)


## The yard: grass with tufts and a daisy here and there, as along the water, or old asphalt.
const YARD := "
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float paved = 0.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float big = texture(noise, w.xz * 0.035).r;
	float mid = texture(noise, w.xz * 0.17 + 0.3).r;
	float blades = texture(noise, w.xz * vec2(5.9, 8.1) + mid).r * 0.6 + texture(noise, w.zx * vec2(2.3, 10.4)).r * 0.4;
	vec3 grass = mix(vec3(0.095, 0.165, 0.035), vec3(0.185, 0.255, 0.060), smoothstep(0.35, 0.65, big * 0.5 + mid * 0.5));
	float near_ = clamp(1.3 - length(VERTEX) * 0.045, 0.0, 1.0);
	grass *= mix(vec3(1.0), mix(vec3(0.62, 0.66, 0.60), vec3(1.36, 1.30, 1.15), smoothstep(0.34, 0.66, blades)), near_);
	grass = mix(grass, vec3(0.55, 0.54, 0.48), smoothstep(0.83, 0.88, texture(noise, w.xz * 2.1 + 0.37).r) * near_ * step(0.52, mid));
	vec3 stone = vec3(0.135, 0.140, 0.150) * (0.90 + 0.2 * mid) * (0.80 + 0.4 * blades);
	ALBEDO = mix(grass, stone, paved);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"
func _build(where: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.add_child(load("res://models/%s.glb" % where).instantiate())
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 90.0
	disc.bottom_radius = 90.0
	disc.height = 0.1
	disc.radial_segments = 40
	disc.rings = 1
	var g := ShaderMaterial.new()
	g.shader = Shader.new()
	g.shader.code = YARD
	g.set_shader_parameter("noise", _leaf.get_shader_parameter("noise"))
	g.set_shader_parameter("paved", 1.0 if where in ["werk_zaak", "werk_winkel"] else 0.0)
	disc.material = g
	ground.mesh = disc
	ground.position.y = -0.08 if where in ["werk_gras", "werk_hok"] else -0.20
	n.add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees: Array = {"werk_gras": [9, 11.0, 24.0], "werk_hok": [15, 6.5, 17.0], "werk_winkel": [8, 12.0, 24.0], "werk_schuur": [16, 9.0, 22.0], "werk_zaak": [12, 14.0, 26.0]}[where]
	var alder := load("res://models/alder.glb")
	for i in trees[0]:
		# In a half circle behind the place, never between you and the boat.
		var a := lerpf(0.58, 1.42, (i + rng.randf_range(0.1, 0.9)) / trees[0]) * PI
		var r: float = lerpf(trees[1], trees[2], pow(rng.randf(), 0.8))
		var t: Node3D = alder.instantiate()
		t.position = Vector3(cos(a) * r, -0.1, sin(a) * r)
		t.rotation.y = rng.randf() * TAU
		t.scale = Vector3.ONE * rng.randf_range(0.85, 1.35)
		for q in t.find_children("leaves", "MeshInstance3D", true, false): q.material_override = _leaf
		n.add_child(t)
	if where == "werk_zaak":
		for s in ["JACHTWERF DE WIJDE"]:
			var word := _word(s, 88, Color(1, 1, 1))
			word.position = Vector3(3.62, 3.96, -0.9)
			n.add_child(word)
		var price := _word("PRIJS\nop aanvraag", 26, Look.INK)
		price.position = Vector3(2.30, 1.13, 2.6)
		n.add_child(price)
	elif where == "werk_schuur":
		var word := _word("NIET AANKOMEN", 40, Color(0.95, 0.90, 0.78))
		word.position = Vector3(-2.60, 2.45, 1.75)
		n.add_child(word)
	elif where == "werk_winkel":
		var word := _word("WATERSPORT DE HEKGOLF", 74, Color(1, 1, 1))
		word.position = Vector3(2.90, 3.22, -1.9)
		n.add_child(word)
		var sale := _word("ALLES 10%\nte duur", 26, Look.INK)
		sale.position = Vector3(-2.28, 2.86, -2.6)
		sale.modulate = Color(1, 1, 1)
		n.add_child(sale)
	elif where == "werk_hok":
		var word := _word("ZWEMVEST VERPLICHT\n(zwembroek ook)", 26, Color(0.95, 0.90, 0.78))
		word.position = Vector3(-1.60, 2.10, 0.2)
		n.add_child(word)
	else:
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.55, 0.2)
		fire.omni_range = 5.0
		fire.position = Vector3(-0.2, 0.6, 3.0)
		n.add_child(fire)
		n.set_meta("fire", fire)
	return n


func _word(text: String, size: int, c: Color) -> Label3D:
	var w := Label3D.new()
	w.text = text
	w.font = Look.big()
	w.font_size = size
	w.outline_size = 0
	w.pixel_size = 0.0036
	w.modulate = c
	w.double_sided = false
	w.rotation.y = PI * 0.5
	return w
