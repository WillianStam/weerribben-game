extends Node3D
## What you only see when it gets dark: light around the lanterns and beside the front doors, fireflies above the reeds and bats.

const Map = preload("res://scripts/map.gd")
const GLOW := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
varying float far;
varying float flat_;
void vertex() {
	flat_ = INSTANCE_CUSTOM.y;
	vec3 mid = MODEL_MATRIX[3].xyz;
	far = length(CAMERA_POSITION_WORLD - mid);
	float size = INSTANCE_CUSTOM.x;
	// A halo that looks at you, or a pool of light on the ground.
	vec3 p = flat_ > 0.5 ? mid + vec3(VERTEX.x, 0.0, VERTEX.y) * size : mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float soft = pow(max(0.0, 1.0 - r), 2.2);
	float core = flat_ > 0.5 ? 0.0 : 1.4 * pow(max(0.0, 1.0 - r * 3.4), 1.5);
	ALBEDO = vec3(1.0, 0.72, 0.36) * (soft * (flat_ > 0.5 ? 0.42 : 0.62) + core) * power * clamp(1.35 - far / 260.0, 0.0, 1.0);
}
"
const FLIES := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float t = 0.0;
uniform vec2 me;
uniform float power = 0.0;
varying float shine;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	const float WIDE = 44.0;
	// The same swarm keeps turning up around the boat.
	vec2 p = h.xy * WIDE + vec2(sin(t * 0.5 + h.z * 40.0), cos(t * 0.43 + h.w * 40.0)) * 1.6;
	p = me + mod(p - me + WIDE * 0.5, WIDE) - WIDE * 0.5;
	float y = 0.6 + 1.7 * h.z + 0.4 * sin(t * 0.9 + h.w * 30.0);
	float edge = 1.0 - smoothstep(0.36, 0.5, max(abs(p.x - me.x), abs(p.y - me.y)) / WIDE);
	shine = pow(max(0.0, sin(t * (1.1 + h.w) + h.z * 50.0)), 3.0) * edge * smoothstep(3.5, 7.0, distance(p, me));
	vec3 mid = vec3(p.x, y, p.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 0.20, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.72, 1.0, 0.28) * (pow(max(0.0, 1.0 - r), 2.5) + 2.0 * pow(max(0.0, 1.0 - r * 3.0), 2.0)) * shine * power;
}
"
const BATS := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t = 0.0;
uniform vec2 me;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	float a = t * (0.55 + 0.5 * h.x) * (h.y > 0.5 ? 1.0 : -1.0) + h.z * 40.0;
	float r = 9.0 + 13.0 * h.w + 5.0 * sin(t * 1.3 + h.x * 20.0);
	vec3 mid = vec3(me.x + cos(a) * r, 5.0 + 3.0 * h.x + 1.3 * sin(t * 2.3 + h.z * 30.0), me.y + sin(a) * r);
	float yaw = -a + (h.y > 0.5 ? PI : 0.0);
	vec3 v = VERTEX;
	v.y += abs(v.x) * (0.9 * sin(t * 17.0 + h.z * 30.0));
	v = vec3(v.x * cos(yaw) + v.z * sin(yaw), v.y, v.z * cos(yaw) - v.x * sin(yaw));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + v, 1.0);
}
void fragment() { ALBEDO = vec3(0.012, 0.014, 0.022); }
"
## Where the lanterns stand: point of the lap, side, place.
var quay: Array = []
var _glow: ShaderMaterial
var _flies: ShaderMaterial
var _bats: ShaderMaterial
var _swarm: Node3D
var _flock: Node3D


static func _make(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


func _many(mesh: Mesh, mat: Material, places: Array, extra: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, Transform3D(Basis(), places[i]))
		mm.set_instance_custom_data(i, extra[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	add_child(n)
	return n


## Low lanterns along the quay in the village. Not on any map: there have to be some for the look of it.
func _quay() -> Array:
	var out := []
	var side := 1.0
	for i in range(98, 318, 3):
		side = -side
		var a: Vector2 = Map.route[i]
		var d: Vector2 = (Map.route[i + 1] - Map.route[i - 1]).normalized()
		for f in range(4, 40):
			var p := a + Vector2(-d.y, d.x) * side * f * 0.4
			if Map.water_distance(p) < 0.55: continue
			var free := Map.road_distance(p) > 0.6
			for b in Map.bridges:
				if Vector2(b[0], b[1]).distance_to(p) < b[3] * 0.5 + 4.0: free = false
			for h in Map.near(p, "house"):
				if Vector2(h[0], h[1]).distance_to(p) < minf(h[3], h[4]) * 0.5: free = false
			if free:
				out.append(Vector3(p.x, maxf(Map.ground(p), 0.2), p.y))
				quay.append([i, side, out[-1]])
			break
	var post := MultiMesh.new()
	post.transform_format = MultiMesh.TRANSFORM_3D
	post.mesh = _post()
	post.instance_count = out.size()
	for i in out.size(): post.set_instance_transform(i, Transform3D(Basis(), out[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = post
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(n)   # by day you see them too
	return out


## A post with a lantern on top.
func _post() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[0.0, 0.88, 0.05, Color(0.13, 0.19, 0.17)], [0.88, 1.08, 0.085, Color(0.98, 0.88, 0.62)], [1.08, 1.13, 0.13, Color(0.13, 0.19, 0.17)]]:
		for k in 6:
			var a: Vector3 = Vector3(cos(k * TAU / 6), 0, sin(k * TAU / 6)) * b[2]
			var c: Vector3 = Vector3(cos((k + 1) * TAU / 6), 0, sin((k + 1) * TAU / 6)) * b[2]
			var up: Vector3 = Vector3.UP * b[1]
			var low: Vector3 = Vector3.UP * b[0]
			st.set_color(b[3])
			st.set_normal((a + c).normalized())
			for v in [a + low, c + up, c + low, a + low, a + up, c + up]: st.add_vertex(v)
			st.set_normal(Vector3.UP)
			for v in [a + up, up, c + up]: st.add_vertex(v)
	return st.commit()


## lamps: x, y, z, and 1 for a small lamp beside a door.
func setup(lamps: Array) -> void:
	_glow = _make(GLOW)
	_flies = _make(FLIES)
	_bats = _make(BATS)
	var places := []
	var extra := []
	for l in lamps:
		var door: bool = l[3] == 1
		places.append(Vector3(l[0], l[1], l[2]))
		extra.append(Color(1.5 if door else 3.4, 0, 0, 0))
		if not door:
			places.append(Vector3(l[0], maxf(l[1] - 4.18, 0.14), l[2]))
			extra.append(Color(9.0, 1, 0, 0))
	for q in _quay():
		places.append(q + Vector3(0, 0.98, 0))
		extra.append(Color(2.3, 0, 0, 0))
		places.append(q + Vector3(0, 0.30, 0))
		extra.append(Color(11.0, 1, 0, 0))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_many(quad, _glow, places, extra)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var zero := []
	var h := []
	for i in 70:
		zero.append(Vector3.ZERO)
		h.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_swarm = _many(quad, _flies, zero, h)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for v in [Vector3(0, 0, -0.16), Vector3(0.42 * s, 0, -0.10), Vector3(0, 0, 0.14), Vector3(0.42 * s, 0, -0.10), Vector3(0.24 * s, 0, 0.12), Vector3(0, 0, 0.14)]: st.add_vertex(v)
	_flock = _many(st.commit(), _bats, zero.slice(0, 7), h.slice(0, 7))
	set_dark(0.0, false)


func set_dark(how: float, deep: bool) -> void:
	visible = how > 0.0
	_glow.set_shader_parameter("power", how)
	_flies.set_shader_parameter("power", how)
	_swarm.visible = how > 0.5
	_flock.visible = deep


func power(part: float) -> void:
	_glow.set_shader_parameter("power", part)


func update(t: float, me: Vector2) -> void:
	if not visible: return
	for m in [_flies, _bats]:
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("me", me)
