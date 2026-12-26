extends Node3D
## The double wave: the boat has crossed its own wake and there a roller rises. Jump on top of it and you fly higher than anywhere.
## On the lake, in the gaps of the lap where no slalom buoys lie.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Rider = preload("res://scripts/rider.gd")
const WIDE := 11.0         # metres to either side
const SEEN := 105.0        # from here it begins to rise
const CALL := 62.0

signal called(first: bool)

var on := false
## What the rider feels: [place, direction of the boat, how high now]. The same list, always.
var rollers: Array = []
var _shown: Array = []
var _calls := 0

const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
" + World.LOOKUP + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 middle; uniform vec3 low; uniform float rise = 0.0;
varying vec3 w; varying float high; varying float off;
void vertex() {
	off = VERTEX.z;
	float side = 1.0 - smoothstep(0.62, 1.0, abs(VERTEX.x) / 11.0);
	high = rise * exp(-pow(VERTEX.z / 3.0, 2.0)) * side;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = wave(w.xz, metres(tile(w.xz).r)) + 0.04 + high;
}
void fragment() {
	float big = texture(noise, w.xz * 0.30).r;
	float small = texture(noise, w.xz * 0.9 + big * 0.35 + vec2(0.0, t * 0.03)).r;
	float n = big * 0.6 + small * 0.4;
	float light = clamp(0.10 + 1.25 * dot(middle, vec3(0.33)), 0.0, 1.0);
	float top = smoothstep(0.25, 0.95, high);
	vec3 deep = vec3(0.035, 0.185, 0.195) * (0.62 + 0.76 * n) + vec3(0.06, 0.27, 0.23) * top;
	deep = mix(deep * light, mix(low, middle, 0.6) * 0.72, 0.08 + 0.28 * smoothstep(0.46, 0.70, small));
	// It breaks a little along the top.
	float a = smoothstep(0.62, 0.92, high) * smoothstep(0.40, 0.60, n + 0.10 * sin(w.x * 0.7 + t * 2.0)) * 0.9;
	ALBEDO = mix(deep, vec3(0.93, 0.94, 0.90) * clamp(0.30 + 1.3 * dot(middle, vec3(0.33)), 0.0, 1.0), a);
	ALPHA = max(a, smoothstep(0.03, 0.34, high) * 0.86);
}
"


func setup(world, spots: Array) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE * 2.0, 15.0)
	plane.subdivide_width = 14
	plane.subdivide_depth = 13
	for s in spots:
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.material_override = world._shader(CODE)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(s.p.x, 0, s.p.y)
		node.rotation.y = atan2(-s.d.x, -s.d.y)
		node.custom_aabb = AABB(Vector3(-WIDE, -2, -8), Vector3(WIDE * 2.0, 5, 16))
		node.visible = false
		add_child(node)
		rollers.append([s.p, s.d, 0.0])
		_shown.append({"node": node, "called": false})


func show_up(yes: bool) -> void:
	on = yes and not rollers.is_empty()
	_calls = 0
	for i in rollers.size():
		rollers[i][2] = 0.0
		_shown[i].called = false
		_shown[i].node.visible = false


func step(rider) -> void:
	if not on: return
	for i in rollers.size():
		var r: Array = rollers[i]
		var to: Vector2 = r[0] - rider.pos
		var far := to.length()
		if far > SEEN + 30.0:
			r[2] = 0.0
			_shown[i].called = false
			continue
		var ahead: bool = to.dot(r[1]) > -4.0
		# It swells while you come nearer, and sinks away behind you.
		r[2] = (1.0 - smoothstep(48.0, SEEN, far)) if ahead else 1.0 - smoothstep(4.0, 45.0, far)
		if ahead and far < CALL and not _shown[i].called and rider.immune <= 0.0:
			_shown[i].called = true
			_calls += 1
			called.emit(_calls == 1)


func update(t: float, world) -> void:
	if not on: return
	for i in rollers.size():
		var node: MeshInstance3D = _shown[i].node
		var h: float = rollers[i][2]
		node.visible = h > 0.02
		if not node.visible: continue
		var m: ShaderMaterial = node.material_override
		m.set_shader_parameter("rise", h * Rider.ROLLER)
		m.set_shader_parameter("t", t)
		for k in ["low", "middle"]: m.set_shader_parameter(k, world._wake_mat.get_shader_parameter(k))


func dots(at: Vector2) -> Array:
	return rollers.filter(func(r): return at.distance_squared_to(r[0]) < 24000.0).map(func(r): return [r[0], Color(0.72, 0.95, 1.0), 4.5]) if on else []
