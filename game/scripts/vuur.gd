extends Node3D
## The end of a day on the water: a fire on the bank, your friends around it, and what there is to say about the day.
## Everything is made while the cloth covers the picture, and gone again when the next trip starts.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const FLAME := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float t = 0.0;
varying float own;
void vertex() {
	own = INSTANCE_CUSTOM.x * 6.283;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	float high = 1.0 - UV.y;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float tall = size.y * (0.86 + 0.14 * sin(t * 9.0 + own) + 0.07 * sin(t * 23.0 + own * 3.0));
	vec3 p = at + side * (VERTEX.x * size.x + 0.10 * high * high * sin(t * 6.0 + own * 2.0)) + vec3(0.0, high * tall, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float up = 1.0 - UV.y;
	float wide = mix(0.92, 0.0, pow(up, 1.35)) * smoothstep(-0.10, 0.22, up);
	float x = abs(UV.x * 2.0 - 1.0 + 0.16 * sin(up * 9.0 - t * 11.0 + own));
	float body = smoothstep(wide, wide * 0.35, x) * step(0.001, wide);
	float core = smoothstep(wide * 0.55, 0.0, x) * (1.0 - smoothstep(0.15, 0.70, up));
	ALBEDO = mix(vec3(0.95, 0.20, 0.03), vec3(1.0, 0.72, 0.26), clamp(core + 0.35 * (1.0 - up), 0.0, 1.0));
	ALPHA = body * (0.78 - 0.45 * up);
}
"
const SPARK := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float t = 0.0;
varying float shine;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	float age = fract(t * (0.22 + 0.20 * h.x) + h.y);
	vec3 p = MODEL_MATRIX[3].xyz + vec3((h.z - 0.5) * 0.4 + 0.5 * age * sin(age * 7.0 + h.x * 20.0), 0.3 + age * 3.4, (h.w - 0.5) * 0.4 + 0.4 * age * cos(age * 6.0 + h.y * 20.0));
	shine = (1.0 - age) * smoothstep(0.0, 0.1, age);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	POSITION = PROJECTION_MATRIX * (v + vec4(VERTEX.xy * 0.035, 0.0, 0.0));
}
void fragment() { ALBEDO = vec3(1.0, 0.55, 0.16); ALPHA = shine * smoothstep(1.0, 0.2, length(UV * 2.0 - 1.0)); }
"
const GLOW := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 1.0;
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(1.0, 0.42, 0.12); ALPHA = pow(max(0.0, 1.0 - r), 2.0) * 0.55 * power; }
"
## Where everybody sits: with their backs to the water, seen from the land, so that nobody sits in front of the fire.
const ROUND := [-0.35, 0.42, -1.12, 1.18, -1.85]
const SIX := [-0.30, 0.32, -0.92, 0.94, -1.55, 1.58]
const FAR := 1.55
## Seconds before the first one speaks, and per line after that.
const BEFORE := 1.8
const EACH := 2.9

var on := false
var main: Node
var at := Vector2.ZERO
## From the fire to whoever is watching: away from the water, so that the lake lies behind them.
var out := Vector2(0, 1)
var t := 0.0
## The page with the photos has been called up.
var told := false
## With music nobody goes to bed: it burns on until somebody says so. And who plays it (gitaar.gd).
var stays := false
var band: Node
## Where the boat lies, and which way.
var moor := Vector2.ZERO
var _low := 0.12
var _folk: Array[Person] = []
var _light: OmniLight3D
var _mats: Array[ShaderMaterial] = []
var _lines: Array = []
var _next := 0
var _shot := false
var _after: Callable


## A flat dry place at the water with nothing in the way, near this one.
static func spot(near: Vector2) -> Array:
	var best := []
	var least := INF
	var near_trees := Map.trees.filter(func(q): return absf(q[0] - near.x) < 75.0 and absf(q[1] - near.y) < 75.0)
	# From near to far: whatever lies further off than the best so far is worth, need not be looked at.
	for ring in 21:
		if 0.6 * ring >= least: break
		for step in maxi(1, ring * 8):
			var side := step / maxi(1, ring * 2)
			var k_ := step % maxi(1, ring * 2) - ring
			var p: Vector2 = near + 3.0 * [Vector2(k_, -ring), Vector2(ring, k_), Vector2(-k_, ring), Vector2(-ring, -k_)][side]
			var w := Map.water_distance(p)
			if w < 2.6 or w > 4.6: continue
			var way := Map.to_bank(p)
			var eye := p + way * 6.0
			if Map.water_distance(eye) < 0.5: continue
			var bad := 0.2 * p.distance_to(near)
			for k in 8:
				var q := p + Vector2.from_angle(k * TAU / 8.0) * 2.2
				if Map.water_distance(q) < 0.3 or Map.road_distance(q) < 0.6: bad += 100.0
				bad += 14.0 * Map.cover(q, 0)
			for k in 5:
				var q := p.lerp(eye, k / 4.0)
				bad += 25.0 * Map.cover(q, 0) + (25.0 if Map.reeds(q) else 0.0)
			if (Map.near(p, "house") + Map.near(p, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 3.0): bad += 100.0
			if Map.near(p, "bridge").any(func(b): return Vector2(b[0], b[1]).distance_to(p) < 9.0): bad += 100.0
			# All the trees, one by one: only for a place that would win.
			if bad >= least: continue
			if near_trees.any(func(q): return Vector2(q[0], q[1]).distance_squared_to(p) < 10.0 or Vector2(q[0], q[1]).distance_squared_to(p + way * 3.5) < 9.0): bad += 60.0
			for k in range(1, 5):
				var q := p - way * k * 1.2
				bad += 12.0 * Map.cover(q, 0) + (12.0 if Map.reeds(q) else 0.0)
			if (Map.near(eye, "house") + Map.near(eye, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(eye) < maxf(h[3], h[4]) * 0.5 + 2.5): bad += 60.0
			if near_trees.any(func(q): return Vector2(q[0], q[1]).distance_squared_to(eye) < 20.0): bad += 40.0
			# Wide water behind them, if there is any.
			for d in [8.0, 16.0, 30.0]: bad += 5.0 if Map.water_distance(p - way * d) > -2.0 else 0.0
			if bad < least:
				least = bad
				best = [p, way]
	return best


## Where your boat lies beside such a place.
static func pier(where: Array) -> Vector2:
	var p: Vector2 = where[0] + where[1].orthogonal() * 2.6
	for k in 40:
		p -= where[1] * 0.5
		if Map.water_distance(p) < -1.5: return p
	# The bank bends away and there is no water straight ahead: then the nearest there is.
	for ring in range(2, 60):
		for k in 24:
			p = where[0] + Vector2.from_angle(atan2(-where[1].y, -where[1].x) + (k / 2 + k % 2) * (1 if k % 2 else -1) * TAU / 24.0) * ring * 0.75
			if Map.water_distance(p) < -1.5: return p
	return p


## looks: what to do to dress each of them: a function that gets the Person. lines: [name, what]. after: when it is over.
func begin(new_main: Node, near: Vector2, looks: Array, lines: Array, after: Callable) -> bool:
	stop()
	main = new_main
	var where := spot(near)
	if where.is_empty(): return false
	at = where[0]
	out = where[1]
	_low = maxf(Map.ground(at), 0.12)
	moor = pier(where)
	main.world.camp = at - out * 2.0
	_lines = lines
	_after = after
	on = true
	told = false
	visible = true
	t = 0.0
	_next = 0
	_shot = false
	position = Vector3(at.x, _low, at.y)
	var wood := World.material(Color(0.24, 0.15, 0.09))
	for k in 5:
		var log := World.add(self, World.box(0.09, 0.09, 0.62), wood, Vector3.ZERO)
		log.basis = Basis(Vector3.UP, k * TAU / 5.0) * Basis(Vector3.RIGHT, 0.55)
		log.position = Vector3(sin(k * TAU / 5.0), 0.0, cos(k * TAU / 5.0)) * 0.17 + Vector3(0, 0.15, 0)
	var stone := World.material(Color(0.36, 0.35, 0.33))
	for k in 9:
		var s := World.add(self, World.box(0.17, 0.13, 0.13), stone, Vector3(sin(k * TAU / 9.0) * 0.50, 0.04, cos(k * TAU / 9.0) * 0.50))
		s.rotation = Vector3(0.2 * sin(k * 3.0), k * 1.7, 0.2 * cos(k * 5.0))
	_mats.clear()
	_many(FLAME, 6, func(k): return Transform3D(Basis.from_scale(Vector3(0.52 - 0.04 * k, 1.05 - 0.10 * k, 1)), Vector3(0.15 * sin(k * 2.4), 0.06, 0.15 * cos(k * 2.4))), Vector2(1, 1), Vector2(0, 0.5))
	_many(SPARK, 26, func(_k): return Transform3D(), Vector2(2, 2), Vector2.ZERO)
	var glow := QuadMesh.new()
	glow.size = Vector2(7.0, 7.0)
	var g := MeshInstance3D.new()
	g.mesh = glow
	g.material_override = _paint(GLOW)
	g.rotation.x = -PI * 0.5
	g.position.y = 0.10
	add_child(g)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.52, 0.20)
	_light.omni_range = 9.0
	_light.position = Vector3(0, 0.95, 0)
	add_child(_light)
	var back := atan2(-out.x, -out.y)
	for i in mini(looks.size(), SIX.size()):
		var who := Person.new()
		add_child(who)
		looks[i].call(who)
		var a: float = back + (SIX if looks.size() > ROUND.size() else ROUND)[i]
		who.position = Vector3(sin(a), 0, cos(a)) * (FAR if looks.size() <= ROUND.size() else FAR + 0.22)
		who.rotation.y = a
		_folk.append(who)
		var seat := World.add(self, World.box(0.62, 0.26, 0.24), wood, who.position + Vector3(0, 0.13, 0))
		seat.rotation.y = a
		_sit(who, i, 1.0)
	if not _lines.is_empty(): main.hud.menus.film([], -1, [], next, skip)
	return true


func _paint(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	_mats.append(m)
	return m


func _many(code: String, n: int, where: Callable, size: Vector2, middle: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(middle.x, middle.y, 0)
	quad.flip_faces = false
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = n
	for k in n:
		many.set_instance_transform(k, where.call(k))
		many.set_instance_custom_data(k, Color(fmod(k * 0.618, 1.0), fmod(k * 0.377, 1.0), fmod(k * 0.733, 1.0), fmod(k * 0.271, 1.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paint(code)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 7, 6))
	add_child(node)


func stop() -> void:
	if not on: return
	on = false
	main.world.camp = Vector2.INF
	visible = false
	stays = false
	for c in get_children(): c.queue_free()
	_folk.clear()
	_mats.clear()
	main.sound.extra.erase("vuur")


## A tap: the next line.
func next() -> void:
	if told or stays or t < 0.8: return
	if _next < _lines.size(): t = maxf(t, BEFORE + _next * EACH)
	else: _end()


## Enough of it.
func skip() -> void:
	if on and not told and not stays and t > 0.8: _end()


func _end() -> void:
	told = true
	_after.call()


func length() -> float: return BEFORE + _lines.size() * EACH + 1.6


func update(dt: float) -> void:
	if not on: return
	t += dt
	for m in _mats: m.set_shader_parameter("t", t)
	var beat := 1.0 + 0.10 * sin(t * 11.0) + 0.07 * sin(t * 17.3)
	_light.light_energy = 2.3 * beat
	_mats[-1].set_shader_parameter("power", beat)
	main.sound.extra["vuur"] = 0.5 if not told else 0.25
	for i in _folk.size(): _sit(_folk[i], i, dt)
	if told or stays: return
	if _next < _lines.size() and t > BEFORE + _next * EACH:
		var l: Array = _lines[_next]
		_next += 1
		main.hud.menus.film([l[0], l[1]], -1, [], next, skip)
	# The last picture of the day.
	if not _shot and t > BEFORE + 0.4 * _lines.size() * EACH:
		_shot = true
		var e := _eye(0.0) * 0.86
		main.hud.album.take(Vector3(at.x + e.x, _low + 1.25, at.y + e.y), Vector3(at.x, _low + 0.72, at.y), 38.0, "Nog even blijven zitten.")
		main.sound.one("click", 0.5)
	if t > length(): _end()


func _eye(turn: float) -> Vector2: return out.rotated(turn) * 5.6


func view(cam: Camera3D, tall: bool) -> void:
	# Drifts past slowly, a little closer all the time.
	var e := _eye(0.24 - 0.022 * minf(t, 22.0)) * (1.14 if tall else 1.0) * (1.10 - 0.008 * minf(t, 22.0))
	cam.fov = 58.0 if tall else 40.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.position = Vector3(at.x + e.x, _low + 1.35, at.y + e.y)
	cam.look_at(Vector3(at.x, _low + (1.05 if tall else 0.95), at.y))


## On a log, feet to the fire. Each has something of their own to do.
func _sit(who: Person, i: int, dt: float) -> void:
	var ph := t * 1.1 + i * 1.9
	var p := {"hip": Vector3(0, 0.36, 0), "turn": Vector3(-0.05, 0.10 * sin(ph * 0.3), 0), "bend": Vector3(-0.20 + 0.03 * sin(ph), 0, 0), "look": Vector3(-0.10, 0.55 * sin(ph * 0.37), 0), "knee": Vector3(0, 0.8, -0.6),
		"fl": Vector3(-0.15, 0.07, -0.52), "fr": Vector3(0.16, 0.07, -0.46), "hl": Vector3(-0.15, 0.50, -0.42), "hr": Vector3(0.15, 0.50, -0.42)}
	match i % 5:
		0:
			# Warming their hands.
			p.hl = Vector3(-0.15, 0.66 + 0.02 * sin(ph * 2.0), -0.58)
			p.hr = Vector3(0.15, 0.66 + 0.02 * cos(ph * 2.0), -0.58)
		1:
			# Has a story, with arms and all.
			p.hr = Vector3(0.38 + 0.10 * sin(ph * 3.1), 0.86 + 0.16 * sin(ph * 2.3), -0.36)
			p.hl = Vector3(-0.34 - 0.08 * sin(ph * 2.7), 0.72 + 0.10 * cos(ph * 2.9), -0.38)
		2: p.bend = Vector3(-0.32, 0.12, 0.0)
		3:
			# Leans back and looks at the stars now and then.
			p.bend = Vector3(0.10, 0, 0)
			p.look = Vector3(0.35 * smoothstep(0.2, 0.8, sin(ph * 0.4)), 0.2 * sin(ph * 0.5), 0)
			p.hl = Vector3(-0.32, 0.26, 0.10)
	if band and band.on:
		p = band.sits(i, p)
		who.pose(p, dt, 14.0)
		return
	who.pose(p, dt, 6.0)
