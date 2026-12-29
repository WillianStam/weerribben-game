extends Node3D
## The winter: falling snow, snowmen along the lap and trees with lights. Only there when it is winter.

const Map = preload("res://scripts/map.gd")
const FALL := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 me;
uniform vec3 speed;
varying float shine;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	const vec3 WIDE = vec3(34.0, 15.0, 34.0);
	// The same flakes keep falling around the boat, drawn out a little when you go fast.
	vec3 p = h.xyz * WIDE + vec3(sin(t * 0.7 + h.w * 40.0) * 0.8 + t * 0.7, -t * (1.3 + 0.9 * h.w), cos(t * 0.6 + h.x * 40.0) * 0.8);
	p = me + mod(p - me + WIDE * 0.5, WIDE) - WIDE * 0.5;
	vec3 cam = CAMERA_POSITION_WORLD;
	float far = distance(p, cam);
	shine = smoothstep(1.2, 3.5, far) * (1.0 - smoothstep(11.0, 17.0, distance(p.xz, me.xz)));
	float size = 0.045 + 0.05 * h.w;
	vec3 v = (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	v += speed * 0.010 * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + v, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.97, 0.98, 1.0);
	ALPHA = (1.0 - smoothstep(0.35, 1.0, r)) * shine * 0.9;
}
"
## Coloured bulbs on a string. Custom data: colour, and the point of the lap: they come on from the start of the village.
const BULBS := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float reach = 1000.0;
uniform float power = 0.5;
uniform float t = 0.0;
varying vec3 paint;
varying float on;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	float far = length(CAMERA_POSITION_WORLD - mid);
	paint = INSTANCE_CUSTOM.rgb;
	on = smoothstep(0.0, 3.0, reach - INSTANCE_CUSTOM.a) * clamp(1.3 - far / 190.0, 0.0, 1.0) * smoothstep(2.0, 11.0, far) * (0.85 + 0.15 * sin(t * 2.0 + mid.x * 3.0));
	float size = 0.95 + far * 0.010;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = (paint * pow(max(0.0, 1.0 - r), 2.0) * 0.8 * power + mix(paint, vec3(1.0), 0.45) * smoothstep(0.24, 0.12, r) * (0.4 + power)) * on;
}
"
## Snow patted into a ball by hand: dents, and a blue underside.
const PACKED := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float bright = 0.0;   // the lights in a tree
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	// The whole thing is one mesh: white is snow, bright and coloured is a light, and the rest is as painted.
	float least = min(COLOR.r, min(COLOR.g, COLOR.b));
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float snowy = smoothstep(0.55, 0.75, least);
	float bulb = step(0.80, most) * step(least, 0.5);
	vec2 p = at.xy * 0.45 + at.zy * 0.33;
	float dent = texture(noise, p).r;
	vec2 lean = vec2(dent - texture(noise, p + vec2(0.02, 0.0)).r, dent - texture(noise, p + vec2(0.0, 0.02)).r);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	// Patted by hand: soft dents and a grain, not so deep that it gets the coat of a cow.
	float grain = texture(noise, p * 7.0).r - 0.5;
	NORMAL = normalize(NORMAL + (vec3(lean, 0.0) * 0.75 + 0.10 * grain) * snowy);
	vec3 c = mix(vec3(0.27, 0.33, 0.44), vec3(0.45, 0.47, 0.50), smoothstep(-0.7, 0.6, up)) * (0.94 + 0.10 * dent + 0.16 * grain);
	ALBEDO = mix(COLOR.rgb, c, snowy);
	EMISSION = COLOR.rgb * COLOR.rgb * bulb * bright * 0.36;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"
const PAINT := [Color(1.0, 0.22, 0.14), Color(1.0, 0.72, 0.22), Color(0.25, 0.55, 1.0), Color(0.30, 0.95, 0.35), Color(1.0, 0.35, 0.75)]
## Points of the lap where they stand.
const MEN := [16, 30, 44, 74, 118, 135, 152, 170, 186, 212, 224, 244, 268, 296, 326, 344, 392, 662, 676, 690, 716, 734, 762, 790]
const TREES := [58, 104, 126, 144, 166, 192, 206, 232, 250, 276, 304, 334, 360, 700, 770, 806]
signal toppled(left: int)
## Where the front doors are: x, y, z, turn.
var doors: Array = []
var men: Array = []       # {node, p, fall, way}
var _snow: ShaderMaterial
var _lamps: Array = []
var _bulbs: ShaderMaterial
var _bright := 2.2
var _ready_ := false


func _build() -> void:
	_ready_ = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	_snow = ShaderMaterial.new()
	_snow.shader = Shader.new()
	_snow.shader.code = FALL
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = 620
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = many
	n.material_override = _snow
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 60, 6000))
	add_child(n)
	var man := load("res://models/sneeuwpop.glb")
	var tree := load("res://models/kerstboom.glb")
	var packed_: ShaderMaterial = get_parent()._shader(PACKED)
	var lit_: ShaderMaterial = packed_.duplicate()
	_lamps.append(lit_)
	for i in MEN + TREES:
		var is_man: bool = men.size() < MEN.size()
		var p := _bank(i, 1.0 if is_man else 2.4, rng)
		if p == Vector2.INF:
			if is_man: men.append({"node": null, "p": Vector2(99999, 99999), "fall": 0.0})
			continue
		var m: Node3D = (man if is_man else tree).instantiate()
		add_child(m)
		var to := Map.route[Map.nearest_route(p)] - p
		m.position = Vector3(p.x, maxf(Map.ground(p), 0.2), p.y)
		m.rotation.y = atan2(-to.x, -to.y) + rng.randf_range(-0.4, 0.4)
		m.scale = Vector3.ONE * (rng.randf_range(1.3, 1.65) if is_man else rng.randf_range(1.15, 1.7))
		for g in m.find_children("*", "MeshInstance3D", true, false):
			g.visibility_range_end = 110.0 if is_man else 260.0
			g.material_override = packed_ if is_man else lit_
		if is_man: men.append({"node": m, "p": p, "fall": 0.0, "base": m.basis, "way": Vector3(-to.y, 0, to.x).normalized()})
	_strings()
	_wreaths()
	men = men.filter(func(q): return q.node != null)


## Poles beside the canal with strings of bulbs between them.
func _strings() -> void:
	var quay: Array = get_parent().night.quay
	var at := []
	var extra := []
	var poles := []
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_LINES)
	# Along both banks, and now and then across the water: [from, to, height, sag].
	var spans := []
	for side in [-1.0, 1.0]:
		var row := quay.filter(func(q): return q[1] == side)
		for k in row.size() - 1:
			if row[k][2].distance_to(row[k + 1][2]) < 62.0: spans.append([row[k], row[k + 1], 2.85, 0.95])
	var since := 0
	for k in quay.size() - 1:
		since += 1
		var mid: Vector3 = (quay[k][2] + quay[k + 1][2]) * 0.5
		if since < 3 or quay[k][1] == quay[k + 1][1] or quay[k][2].distance_to(quay[k + 1][2]) > 34.0: continue
		if Map.bridges.any(func(b): return Vector2(b[0], b[1]).distance_to(Vector2(mid.x, mid.z)) < 16.0): continue
		spans.append([quay[k], quay[k + 1], 5.6, 1.1])
		since = 0
	for k in spans.size():
		var a: Vector3 = spans[k][0][2]
		var b: Vector3 = spans[k][1][2]
		var high: float = spans[k][2]
		for q in [a, b]: poles.append(Transform3D(Basis.from_scale(Vector3(1, high / 2.85, 1)), q + Vector3(0, high * 0.5, 0)))
		var n := int(a.distance_to(b) / 1.0)
		var old := a + Vector3(0, high, 0)
		for i in range(1, n + 1):
			var f := float(i) / n
			var p := a.lerp(b, f) + Vector3(0, high - 4.0 * f * (1.0 - f) * spans[k][3], 0)
			wire.add_vertex(old)
			wire.add_vertex(p)
			old = p
			if i == n: continue
			at.append(Transform3D(Basis(), p - Vector3(0, 0.07, 0)))
			var c: Color = PAINT[(i + k) % PAINT.size()]
			extra.append(Color(c.r, c.g, c.b, lerpf(spans[k][0][0], spans[k][1][0], f)))
	_bulbs = ShaderMaterial.new()
	_bulbs.shader = Shader.new()
	_bulbs.shader.code = BULBS
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var dark_ := StandardMaterial3D.new()
	dark_.albedo_color = Color(0.10, 0.12, 0.11)
	var post := CylinderMesh.new()
	post.top_radius = 0.045
	post.bottom_radius = 0.06
	post.height = 2.9
	post.radial_segments = 6
	post.rings = 1
	for set_ in [[quad, _bulbs, at], [post, dark_, poles]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = set_[0] == quad
		many.mesh = set_[0]
		many.instance_count = set_[2].size()
		for i in set_[2].size():
			many.set_instance_transform(i, set_[2][i])
			if many.use_custom_data: many.set_instance_custom_data(i, extra[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = many
		n.material_override = set_[1]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	var line := MeshInstance3D.new()
	line.mesh = wire.commit()
	line.material_override = dark_
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)


## A wreath with a red bow on every front door.
func _wreaths() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(v: Array, c: Color) -> void:
		st.set_color(c)
		st.set_normal(Vector3(0, 0.2, -1).normalized())
		for p in v: st.add_vertex(p)
	for i in 14:
		var a := TAU * i / 14
		var b := TAU * (i + 1) / 14
		var o := func(t: float, r: float, z: float) -> Vector3: return Vector3(cos(t) * r, sin(t) * r, z)
		var c := Color(0.07, 0.26, 0.10) if i % 2 else Color(0.11, 0.34, 0.13)
		var out := 0.29 if i % 2 else 0.25
		put.call([o.call(a, 0.13, 0.0), o.call(b, 0.20, -0.07), o.call(a, 0.20, -0.07)], c)
		put.call([o.call(a, 0.13, 0.0), o.call(b, 0.13, 0.0), o.call(b, 0.20, -0.07)], c)
		put.call([o.call(a, 0.20, -0.07), o.call(b, 0.20, -0.07), o.call((a + b) * 0.5, out, -0.02)], c)
		if i % 3 == 0: put.call([o.call(a, 0.16, -0.09), o.call(a + 0.22, 0.20, -0.09), o.call(a, 0.23, -0.09)], Color(0.92, 0.72, 0.22))
	for s in [-1.0, 1.0]:
		put.call([Vector3(0, -0.20, -0.10), Vector3(0.15 * s, -0.12, -0.09), Vector3(0.15 * s, -0.28, -0.09)], Color(0.80, 0.10, 0.10))
		put.call([Vector3(0, -0.20, -0.10), Vector3(0.04 * s, -0.42, -0.06), Vector3(0.12 * s, -0.40, -0.06)], Color(0.66, 0.07, 0.08))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	st.index()
	many.mesh = st.commit()
	many.instance_count = doors.size()
	for i in doors.size(): many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, doors[i][3]).scaled(Vector3.ONE * 1.25), Vector3(doors[i][0], doors[i][1], doors[i][2])))
	var n := MultiMeshInstance3D.new()
	n.multimesh = many
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## A free place on the bank close to a point of the lap.
func _bank(i: int, off: float, rng: RandomNumberGenerator) -> Vector2:
	for step in 24:
		var at := posmod(i + (step + 1) / 2 * (1 if step % 2 else -1), Map.route.size())
		var d := (Map.route[(at + 1) % Map.route.size()] - Map.route[posmod(at - 1, Map.route.size())]).normalized()
		var first := 1.0 if rng.randf() < 0.5 else -1.0
		for side in [first, -first]:
			for f in range(5, 46):
				var p: Vector2 = Map.route[at] + Vector2(-d.y, d.x) * side * f * 0.5
				var w := Map.water_distance(p)
				if w < off: continue
				if w > off + 1.6: break
				var free := Map.road_distance(p) > 0.9 and Map.cover(p, 0) < 0.4
				for h in Map.near(p, "house"):
					if Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 0.8: free = false
				for b in Map.bridges:
					if Vector2(b[0], b[1]).distance_to(p) < b[3] * 0.5 + 3.0: free = false
				for t in Map.trees:
					if absf(t[0] - p.x) < off and absf(t[1] - p.y) < off: free = false
				if Map.route[Map.nearest_route(p)].distance_to(p) > 7.0: free = false
				if free: return p
	return Vector2.INF


func show_up(yes: bool) -> void:
	visible = yes
	if not yes: return
	if not _ready_: _build()
	for m in men:
		m.fall = 0.0
		m.node.basis = m.base


func dark(yes: bool) -> void:
	_bright = 5.0 if yes else 2.2
	if _bulbs: _bulbs.set_shader_parameter("power", 1.0 if yes else 0.35)
	lights(1.0)


func lights(part: float) -> void:
	for c in _lamps: c.set_shader_parameter("bright", _bright * part)
	if _bulbs: _bulbs.set_shader_parameter("reach", 96.0 + 224.0 * part if part < 1.0 else 9999.0)
	if _bulbs and part <= 0.0: _bulbs.set_shader_parameter("reach", 0.0)


func update(boat, dt: float) -> void:
	if not visible: return
	var way: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * boat.speed
	_snow.set_shader_parameter("t", boat.time)
	_bulbs.set_shader_parameter("t", boat.time)
	_snow.set_shader_parameter("me", Vector3(boat.pos.x, 5.0, boat.pos.y))
	_snow.set_shader_parameter("speed", Vector3(way.x, 0, way.y))
	for m in men:
		if m.fall <= 0.0:
			# Your bow wave knocks them over.
			if boat.speed > 14.0 and boat.y < 1.2 and boat.pos.distance_to(m.p) < 7.5:
				m.fall = 0.01
				toppled.emit(men.filter(func(q): return q.fall <= 0.0).size())
		elif m.fall < 1.0:
			m.fall = minf(1.0, m.fall + dt * 1.7)
			var a: float = m.fall * m.fall * 1.45
			m.node.basis = Basis(m.way, -a + 0.12 * sin(m.fall * 20.0) * (1.0 - m.fall)) * m.base
