extends Node3D
## Thunderstorm: rain that falls around the boat, lightning far off over the reed land and thunder that comes after it.

const Map = preload("res://scripts/map.gd")
const RAIN := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 me;
uniform vec3 speed;
uniform float flash = 0.0;
uniform float much = 1.0;
varying float shine;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	const vec3 WIDE = vec3(30.0, 13.0, 30.0);
	vec3 fall = vec3(3.2, -15.0 - 4.0 * h.w, 1.8);
	vec3 p = h.xyz * WIDE + fall * t;
	p = me + mod(p - me + WIDE * 0.5, WIDE) - WIDE * 0.5;
	float far = distance(p, CAMERA_POSITION_WORLD);
	shine = smoothstep(1.0, 3.0, far) * (1.0 - smoothstep(10.0, 15.0, distance(p.xz, me.xz)));
	// Drawn out along the way it falls, as seen from a moving boat.
	vec3 along = (fall - speed * 0.7) * 0.030;
	vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - p)) * (0.007 + 0.0011 * far);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + along * VERTEX.y + side * VERTEX.x * 2.0, 1.0);
}
void fragment() {
	ALBEDO = vec3(0.74, 0.80, 0.84) * (1.0 + flash);
	ALPHA = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y) * shine * 0.42 * much;
}
"
const BOLT := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
void fragment() { float r = abs(UV.x * 2.0 - 1.0); float core = smoothstep(0.42, 0.18, r); ALBEDO = mix(vec3(0.62, 0.70, 1.0), vec3(1.0), core); ALPHA = clamp(max(core, pow(1.0 - r, 2.0) * 0.55) * power * COLOR.r * 1.4, 0.0, 1.0); }
"

## Lightning struck: where.
signal struck(at: Vector2)

var on := false
## 0 to 1: how bright the sky is right now.
var flash := 0.0
var _rain: ShaderMaterial
var _bolt: MeshInstance3D
var _mat: ShaderMaterial
var _next := 3.0
var _age := 9.0
var _thunder := -1.0
var _far := 100.0
var _rng := RandomNumberGenerator.new()


func _build() -> void:
	_rng.randomize()
	_rain = ShaderMaterial.new()
	_rain.shader = Shader.new()
	_rain.shader.code = RAIN
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = 900
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = many
	n.material_override = _rain
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 60, 6000))
	add_child(n)
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = BOLT
	_bolt = MeshInstance3D.new()
	_bolt.material_override = _mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)


func show_up(yes: bool) -> void:
	on = yes
	visible = yes
	flash = 0.0
	Map.swell = 1.9 if yes else 1.0
	if yes and _rain == null: _build()
	thin(1.0)


func thin(k: float) -> void:
	if _rain: _rain.set_shader_parameter("much", k)


## No lightning this time.
func hush() -> void: _next = 9.0


## Before a day with a shower: rain and lightning are drawn a few times now, or the first drops cost you a hitch at full speed.
func warm() -> void:
	if on or _rain: return
	_build()
	visible = true
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.01
	_bolt.mesh = speck
	_bolt.visible = true
	var cam := get_viewport().get_camera_3d()
	if cam: _bolt.global_position = cam.global_position - cam.global_basis.z * 12.0
	for i in 3: await get_tree().process_frame
	_bolt.position = Vector3.ZERO
	_bolt.visible = false
	visible = on


## A crooked line from the clouds to the ground, with a few side branches.
func strike(at: Vector2, eye: Vector3) -> void:
	_age = 0.0
	_far = Vector2(eye.x, eye.z).distance_to(at)
	_thunder = clampf(_far / 170.0, 0.15, 2.6)
	var mesh := ImmediateMesh.new()
	var side := Vector3(eye.z - at.y, 0, at.x - eye.x).normalized()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_line(mesh, Vector3(at.x, 125, at.y) + side * _rng.randf_range(-30, 30), Vector3(at.x, 0, at.y), side, 0.9 + _far * 0.011, 1.0, 4)
	mesh.surface_end()
	_bolt.mesh = mesh
	_bolt.visible = true
	struck.emit(at)


func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, side: Vector3, wide: float, bright: float, forks: int) -> void:
	var n := 14 if forks > 0 else 6
	var last := a
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if i < n: p += side * _rng.randf_range(-1, 1) * a.distance_to(b) * 0.055 + Vector3(0, _rng.randf_range(-2, 2), 0)
		var w := side * wide * (1.0 - 0.45 * i / n)
		for q in [[last - w, 0.0], [last + w, 1.0], [p + w, 1.0], [last - w, 0.0], [p + w, 1.0], [p - w, 0.0]]:
			mesh.surface_set_color(Color(bright, 0, 0))
			mesh.surface_set_uv(Vector2(q[1], 0))
			mesh.surface_add_vertex(q[0])
		if forks > 0 and i > 2 and i < n - 2 and _rng.randf() < 0.30:
			forks -= 1
			_line(mesh, p, p + side * (_rng.randf_range(12, 26) * (1.0 if _rng.randf() < 0.5 else -1.0)) - Vector3(0, _rng.randf_range(14, 30), 0), side, wide * 0.55, 0.6, 0)
		last = p


## Gives back true at the moment the thunder is heard.
func update(boat, dt: float) -> bool:
	if not on: return false
	var way: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * boat.speed
	_rain.set_shader_parameter("t", boat.time)
	_rain.set_shader_parameter("me", Vector3(boat.pos.x, 4.5, boat.pos.y))
	_rain.set_shader_parameter("speed", Vector3(way.x, 0, way.y))
	_rain.set_shader_parameter("flash", flash)
	_next -= dt
	if _next <= 0.0:
		_next = _rng.randf_range(6.0, 12.0)
		# Mostly ahead, where you can see it.
		var a: float = boat.vel_yaw + _rng.randf_range(-0.9, 0.9)
		strike(boat.pos + Vector2(-sin(a), -cos(a)) * _rng.randf_range(90.0, 330.0), Vector3(boat.pos.x, 2, boat.pos.y))
	_age += dt
	# One soft afterglow, no hard flicker.
	flash = exp(-_age * 5.0) * clampf(1.25 - _far / 420.0, 0.35, 1.0) if _age < 1.2 else 0.0
	_mat.set_shader_parameter("power", maxf(0.0, 1.0 - _age / 0.38))
	if _age > 0.4: _bolt.visible = false
	if _thunder >= 0.0:
		_thunder -= dt
		if _thunder < 0.0: return true
	return false


## How loud and how deep the thunder is.
func rumble() -> Array:
	return [lerpf(1.15, 0.75, clampf(_far / 330.0, 0.0, 1.0)), lerpf(1.0, 0.45, clampf(_far / 330.0, 0.0, 1.0))]
