extends Node3D
## New Year's Eve: fireworks over the village, milk churns with carbide along the canal, rockets of your own, and midnight.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const BURSTS := 8
const SPARKS := 120
const LIFE := 3.2
const RISE := 1.1
const MIDNIGHT := 45.0      # seconds after you set off
const PAINT := [Color(1.0, 0.30, 0.18), Color(1.0, 0.76, 0.30), Color(0.35, 0.65, 1.0), Color(0.35, 1.0, 0.45), Color(1.0, 0.42, 0.85), Color(0.85, 0.90, 1.0)]
const WORDS := ["Oren dicht!", "Daar gaat het deksel!", "Vuur!"]
## Every burst: where it opens and how long ago (below nought: still going up); its colour and its sort.
const SPARK := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 at[8];
uniform vec4 paint[8];
varying vec3 glow;
void vertex() {
	int k = int(INSTANCE_CUSTOM.w * 8.0 + 0.5);
	vec3 way = INSTANCE_CUSTOM.xyz;
	float h = fract(way.x * 37.7 + way.y * 91.3);
	float a = at[k].w;
	float sort = paint[k].w;
	vec3 p = at[k].xyz;
	float on = 0.0;
	if (a < 0.0) {
		// Going up: a short tail of sparks.
		float b = a - h * 0.16;
		p.y -= b * b * 26.0;
		p.x += sin(b * 14.0 + h * 6.0) * 0.25 * h;
		on = step(h, 0.22) * step(-1.1, a) * (1.0 - h * 3.0);
	} else {
		if (sort > 1.5 && sort < 2.5) way = normalize(vec3(way.x, way.y * 0.12, way.z)) * 1.1;
		float slow = sort > 0.5 && sort < 1.5 ? 1.5 : 2.7;
		p += way * (13.5 + 5.0 * h * step(sort, 0.5)) * (1.0 - exp(-a * slow));
		p.y -= (sort > 0.5 && sort < 1.5 ? 1.5 : 0.9) * a * a;
		on = 1.0 - smoothstep(sort > 0.5 && sort < 1.5 ? 1.6 : 0.9, 3.1, a + h * 0.6);
		if (sort > 2.5) on *= step(0.45, fract(h * 9.0 + a * 7.0));
	}
	vec3 c = paint[k].rgb;
	glow = mix(c, vec3(1.0, 0.95, 0.85), a < 0.0 ? 0.6 : exp(-a * 5.0)) * on * 1.5;
	float size = on <= 0.01 ? 0.0 : 0.50 + 0.0095 * distance(p, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = glow * (pow(max(0.0, 1.0 - r), 2.0) + 1.5 * smoothstep(0.35, 0.1, r));
}
"
## The same burst in the water: a trembling streak where a mirror would show it.
const MIRROR := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 at[8];
uniform vec4 paint[8];
uniform float t = 0.0;
varying vec3 glow;
void vertex() {
	int k = INSTANCE_ID;
	float a = at[k].w;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec2 to = at[k].xz - cam.xz;
	float far = max(length(to), 1.0);
	vec2 d = to / far;
	float mid = far * cam.y / (cam.y + at[k].y);
	vec2 p = cam.xz + d * (mid * (1.0 + VERTEX.y * 0.62)) + vec2(-d.y, d.x) * VERTEX.x * (1.5 + mid * 0.42);
	float on = a < 0.0 ? 0.0 : exp(-a * 1.3) * clamp(1.6 - far / 220.0, 0.0, 1.0);
	glow = paint[k].rgb * on * 0.65;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p.x, on > 0.01 ? 0.22 : -50.0, p.y, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float soft = pow(max(0.0, 1.0 - abs(q.x)), 1.6) * pow(max(0.0, 1.0 - abs(q.y)), 1.2);
	float wave = smoothstep(-0.5, 1.0, sin(q.y * 31.0 + t * 4.0 + sin(q.x * 9.0 + t * 2.3) * 2.6) + 0.8 * sin(q.x * 23.0 + q.y * 17.0 - t * 3.1));
	ALBEDO = glow * soft * wave;
}
"
signal sounded(what: String, pitch: float, volume: float)
signal midnight
signal counting(left: int)
signal bang(first: bool, p: Vector3)
signal header
signal rocket

var on := false
## Seconds since you set off.
var clock := 0.0
var sites: Array = []
var _at := PackedVector4Array()
var _paint := PackedVector4Array()
var _spark: ShaderMaterial
var _mirror: ShaderMaterial
var _nodes: Array = []
var _next := 1.0
var _slot := 0
var _own := 0.0
var _flash := 0.0
var _lit := false
var _heard := {}
var _ball: Node3D
var _fly := {}
var _puffs: Array = []
var _rng := RandomNumberGenerator.new()


## The days around the turn of the year.
static func season() -> bool:
	var d := Time.get_date_dict_from_system()
	return d.month == 12 and d.day >= 26 or d.month == 1 and d.day <= 6


func _build() -> void:
	_rng.seed = 31
	_at.resize(BURSTS)
	_paint.resize(BURSTS)
	for i in BURSTS: _at[i] = Vector4(0, -100, 0, 99)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for sort in 2:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = [SPARK, MIRROR][sort]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = sort == 0
		many.mesh = quad
		many.instance_count = [BURSTS * SPARKS, BURSTS][sort]
		for i in many.instance_count:
			many.set_instance_transform(i, Transform3D.IDENTITY)
			if sort: continue
			# Evenly over a ball.
			var j := i % SPARKS
			var y := 1.0 - 2.0 * (j + 0.5) / SPARKS
			var a := j * 2.39996
			var r := sqrt(1.0 - y * y)
			many.set_instance_custom_data(i, Color(cos(a) * r, y, sin(a) * r, float(i / SPARKS) / 8.0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = many
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 200, 6000))
		add_child(n)
		_nodes.append(n)
		if sort == 0: _spark = m
		else: _mirror = m
	for k in 5:
		var p := _place(int(Map.route.size() * (0.09 + k * 0.19)))
		if p != Vector2.INF: sites.append(_churn(p, k))
	_ball = Node3D.new()
	add_child(_ball)
	World.add(_ball, _round(0.22), World.material(Color(0.94, 0.94, 0.92)), Vector3.ZERO)
	for v in [Vector3(1, 0.4, 0), Vector3(-0.7, 0.5, 0.6), Vector3(0, -0.8, 0.7), Vector3(0.1, 0.3, -1)]: World.add(_ball, _round(0.10), World.material(Color(0.06, 0.06, 0.07)), v.normalized() * 0.15)
	_ball.scale = Vector3.ONE * 1.5
	_ball.visible = false
	for i in 5:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var n := World.add(self, _round(1.0), m, Vector3.ZERO)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_puffs.append({"node": n, "m": m, "t": 9.0, "way": Vector3.ZERO})


static func _round(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


## A dry, open spot on the bank, as close to the lap as there is one.
static func _place(i: int) -> Vector2:
	var n := Map.route.size()
	for step in 90:
		var at := posmod(i + (step + 1) / 2 * (1 if step % 2 else -1), n)
		var d := (Map.route[(at + 1) % n] - Map.route[posmod(at - 1, n)]).normalized()
		for side in [1.0, -1.0]:
			for f in range(5, 80):
				var p: Vector2 = Map.route[at] + d.orthogonal() * side * f * 0.5
				var w := Map.water_distance(p)
				if w < 1.7: continue
				if w > 4.0: break
				if Map.road_distance(p) < 1.2 or Map.cover(p, 0) > 0.4 or Map.reeds(p): continue
				if (Map.near(p, "house") + Map.near(p, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 1.6): continue
				if Map.bridges.any(func(b): return Vector2(b[0], b[1]).distance_to(p) < b[3] * 0.5 + 5.0): continue
				if Map.trees.any(func(t): return absf(t[0] - p.x) < 1.8 and absf(t[1] - p.y) < 1.8): continue
				return p
	return Vector2.INF


## A milk churn on its side, mouth to the water, with a football for a lid and somebody with a burning stick.
func _churn(p: Vector2, k: int) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var to := Map.route[Map.nearest_route(p)] - p
	n.position = Vector3(p.x, maxf(Map.ground(p), 0.2), p.y)
	n.rotation.y = atan2(-to.x, -to.y)
	var tin := World.material(Color(0.62, 0.64, 0.66))
	var wood := World.material(Color(0.34, 0.23, 0.13))
	var can := Node3D.new()
	n.add_child(can)
	can.position = Vector3(0, 0.46, 0)
	can.rotation.x = 0.36
	var flat := Vector3(PI * 0.5, 0, 0)
	World.add(can, World.cyl(0.27, 0.78), tin, Vector3(0, 0, 0.12), flat)
	World.add(can, World.cyl(0.27, 0.20, 0.17), tin, Vector3(0, 0, -0.37), Vector3(-PI * 0.5, 0, 0))
	World.add(can, World.cyl(0.19, 0.12), tin, Vector3(0, 0, -0.52), flat)
	for z in [-0.20, 0.42]: World.add(can, World.cyl(0.285, 0.04), World.material(Color(0.45, 0.47, 0.49)), Vector3(0, 0, z), flat)
	var lid := World.add(can, _round(0.20), World.material(Color(0.94, 0.94, 0.92)), Vector3(0, 0, -0.62))
	World.add(n, World.box(1.2, 0.20, 0.20), wood, Vector3(0, 0.12, -0.18))
	World.add(n, World.box(1.0, 0.10, 0.16), wood, Vector3(0, 0.05, 0.42))
	var who := Person.new()
	n.add_child(who)
	who.wear(["man", "fisher", "woman", "man", "tourist"][k], {1: [Color(0.16, 0.26, 0.50), Color(0.42, 0.44, 0.40), Color(0.62, 0.16, 0.18), Color(0.24, 0.42, 0.26), Color(0.90, 0.48, 0.12)][k], 2: Color(0.18, 0.20, 0.26)})
	who.position = Vector3(1.05, 0, 0.75)
	who.rotation.y = 0.5
	var lamp := World.add(n, World.box(0.16, 0.24, 0.16), World.material(Color(1.0, 0.72, 0.36), 2.4), Vector3(-0.85, 0.14, 0.5))
	for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 130.0
	lamp.visibility_range_end = 260.0
	return {"node": n, "who": who, "lid": lid, "p": p, "state": "klaar", "t": 0.0, "far": 999.0}


func show_up(yes: bool) -> void:
	on = yes
	visible = yes
	if not yes: return
	if _nodes.is_empty(): _build()
	clock = 0.0
	_next = 1.5
	_heard = {}
	_fly = {}
	_ball.visible = false
	for i in BURSTS: _at[i] = Vector4(0, -100, 0, 99)
	for s in sites:
		s.state = "klaar"
		s.lid.visible = true


## Sends one up; it opens at p.
func launch(p: Vector3, sort := -1, colour := -1) -> void:
	_at[_slot] = Vector4(p.x, p.y, p.z, -RISE)
	var c: Color = PAINT[(colour if colour >= 0 else _rng.randi()) % PAINT.size()]
	var s := sort if sort >= 0 else _rng.randi() % 4
	if s == 1: c = PAINT[1]
	_paint[_slot] = Vector4(c.r, c.g, c.b, s)
	_slot = (_slot + 1) % BURSTS


## From your own boat.
func fire(boat) -> bool:
	if _own > 0.0: return false
	_own = 0.7
	var ahead: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * (boat.speed * RISE + 58.0)
	launch(Vector3(boat.pos.x + ahead.x + _rng.randf_range(-7, 7), _rng.randf_range(15, 20), boat.pos.y + ahead.y + _rng.randf_range(-7, 7)))
	sounded.emit("pijl", _rng.randf_range(0.9, 1.15), 0.5)
	rocket.emit()
	return true


func _show(dt: float, boat) -> void:
	_next -= dt
	if _next > 0.0: return
	var after := clock - MIDNIGHT
	# Now and then before midnight, everything at once after it, and then people run out.
	_next = _rng.randf_range(2.2, 4.0) if after < 0.0 else _rng.randf_range(0.30, 0.60) if after < 26.0 else _rng.randf_range(1.2, 2.6)
	var a: float = boat.vel_yaw + _rng.randf_range(-0.62, 0.62)
	var far := _rng.randf_range(80, 160)
	launch(Vector3(boat.pos.x - sin(a) * far, far * _rng.randf_range(0.13, 0.27), boat.pos.y - cos(a) * far))


## playing: the clock runs. boat: where you are.
func update(dt: float, t: float, boat, playing: bool) -> void:
	if not on: return
	_own = maxf(0.0, _own - dt)
	if playing:
		var before := MIDNIGHT - clock
		clock += dt
		var left := MIDNIGHT - clock
		if ceili(left) < ceili(before) and left > 0.0 and left <= 10.0: counting.emit(ceili(left))
		if before > 0.0 and left <= 0.0: midnight.emit()
	_show(dt, boat)
	var busy := false
	var light := 0.0
	for i in BURSTS:
		var q := _at[i]
		if q.w > LIFE: continue
		busy = true
		var was := q.w
		q.w += dt
		_at[i] = q
		var far := Vector2(q.x, q.z).distance_to(boat.pos)
		if was < 0.0 and q.w >= 0.0: sounded.emit("knal", _rng.randf_range(0.85, 1.2), clampf(1.0 - far / 190.0, 0.12, 0.7))
		if q.w >= 0.0: light += exp(-q.w * 3.0) * clampf(1.2 - far / 170.0, 0.0, 1.0)
	for n in _nodes: n.visible = busy
	if busy:
		for m in [_spark, _mirror]:
			m.set_shader_parameter("at", _at)
			m.set_shader_parameter("paint", _paint)
		_mirror.set_shader_parameter("t", t)
	_flash = maxf(_flash - dt * 5.0, 0.0)
	var k := minf(maxf(light * 0.35, _flash), 0.6)
	if k > 0.01 or _lit:
		_lit = k > 0.01
		get_parent().glow(k)
	for i in sites.size(): _site(sites[i], i, dt, t, boat, playing)
	_flying(dt, boat)
	for q in _puffs:
		if q.t > 2.6: continue
		q.t += dt
		q.node.visible = q.t < 2.6
		q.node.position += q.way * dt * exp(-q.t * 1.6)
		q.node.scale = Vector3.ONE * (0.4 + 1.5 * (1.0 - exp(-q.t * 1.8)))
		q.m.albedo_color = Color(1.0, 0.62, 0.22, 0.9) if q.t < 0.07 else Color(0.50, 0.52, 0.56, 0.34 * (1.0 - q.t / 2.6))


func _site(s: Dictionary, i: int, dt: float, t: float, boat, playing: bool) -> void:
	var far: float = boat.pos.distance_to(s.p)
	s.node.visible = far < 260.0
	s.t += dt
	match s.state:
		"klaar":
			if playing and far < 44.0 and boat.speed > 2.0 and _fly.is_empty():
				s.state = "lont"
				s.t = 0.0
				_shout.emit(WORDS[i % WORDS.size()], s.node.position + Vector3(0, 2.4, 0))
		"lont":
			if s.t > 0.85:
				s.state = "leeg"
				s.t = 0.0
				_boom(s, i, boat)
		"leeg":
			if s.t > 9.0 and far > 60.0:
				s.state = "klaar"
				s.lid.visible = true
	if far > 130.0: return
	# Fingers in the ears; afterwards both arms up.
	if s.state == "lont": s.who.pose({"hip": Vector3(0, 0.80, 0), "hl": Vector3(-0.16, 1.62, -0.05), "hr": Vector3(0.16, 1.62, -0.05)}, dt)
	elif s.state == "leeg" and s.t < 3.0: s.who.pose({"hip": Vector3(0, 0.93 + 0.10 * absf(sin(t * 7.0)), 0), "hl": Vector3(-0.35, 1.95, 0.0), "hr": Vector3(0.35, 1.95, 0.0)}, dt)
	else: s.who.pose({"hip": Vector3(0, 0.93, 0), "hl": Vector3(-0.22, 1.05, -0.28), "hr": Vector3(0.30, 1.10 + 0.05 * sin(t * 2.0 + i), -0.42)}, dt)


signal _shout(text: String, p: Vector3)


func _boom(s: Dictionary, i: int, boat) -> void:
	s.lid.visible = false
	var from: Vector3 = s.node.to_global(Vector3(0, 0.75, -0.7))
	var out: Vector3 = -s.node.global_basis.z
	for k in _puffs.size():
		var q: Dictionary = _puffs[k]
		q.t = 0.0 if k < 2 else 0.06
		q.node.position = from + out * k * 0.35
		q.way = out * (2.5 + k * 1.6) + Vector3(_rng.randf_range(-0.6, 0.6), 0.9, _rng.randf_range(-0.6, 0.6))
	# The ball comes down just in front of you, if you hold on.
	var ahead: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
	var to: Vector2 = boat.pos + ahead * (boat.speed * 1.5) + ahead.orthogonal() * _rng.randf_range(-5.0, 5.0)
	_fly = {"from": from, "to": Vector3(to.x, 0.3, to.y), "t": 0.0}
	_ball.visible = true
	_flash = 0.5
	var first := not _heard.has(i)
	_heard[i] = true
	sounded.emit("carbid", _rng.randf_range(0.92, 1.08), 1.0)
	bang.emit(first, from)


func _flying(dt: float, boat) -> void:
	if _fly.is_empty(): return
	var was: float = _fly.t
	_fly.t += dt / 1.5
	var k := minf(_fly.t, 1.0)
	_ball.position = (_fly.from as Vector3).lerp(_fly.to, k) + Vector3(0, 9.0 * 4.0 * k * (1.0 - k), 0)
	_ball.rotation = Vector3(k * 11.0, k * 7.0, 0)
	if was < 1.0 and k >= 1.0:
		if Vector2(_fly.to.x, _fly.to.z).distance_to(boat.pos) < 3.4 and boat.y < 2.5: header.emit()
		else: sounded.emit("plop", 0.8, 0.8)
	if _fly.t > 1.0: _ball.position.y = 0.15 + 0.06 * sin(_fly.t * 5.0)
	if _fly.t > 3.5:
		_fly = {}
		_ball.visible = false


## Is there a ball in the air for you, and where does it land?
func landing(): return Vector2(_fly.to.x, _fly.to.z) if not _fly.is_empty() and _fly.t < 1.0 else null
