extends Node3D
## Autumn: leaves that come down over the ditches and drift on the water. The colour of the trees and the reed is in their own
## shaders, by the shared value "fall". In spring the same leaves are petals of the blossom ("bloom").

const LEAVES := "
global uniform float bloom;
uniform vec3 me;
uniform vec3 speed;
varying vec3 paint;
varying float shine;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;
	bool lies = COLOR.r > 0.5;
	vec3 wide = lies ? vec3(46.0, 1.0, 46.0) : vec3(38.0, 13.0, 38.0);
	float turn = t * (0.8 + 1.6 * h.w) + h.x * 40.0;
	// In the air they swing from side to side, on the water they only drift.
	vec3 p = h.xyz * wide + (lies ? vec3(t * 0.06, 0.0, t * 0.04) : vec3(1.1 * sin(turn) + t * 0.55, -t * (0.55 + 0.45 * h.w), 0.9 * cos(turn * 0.8) + t * 0.2));
	p = me + mod(p - me + wide * 0.5, wide) - wide * 0.5;
	float d = metres(tile(p.xz).r);
	float water = wave(p.xz, d);
	if (lies) p.y = water + 0.035;
	float a = lies ? h.w * 6.28 : turn * 1.7;
	float lean = lies ? 0.0 : 1.2 * sin(turn * 1.3);
	float size = (0.10 + 0.07 * h.w) * (1.0 - 0.25 * bloom);
	vec2 q = VERTEX.xy * size;
	vec3 v = vec3(q.x * cos(a) - q.y * sin(a), q.x * sin(lean), q.x * sin(a) + q.y * cos(a));
	float far = distance(p, CAMERA_POSITION_WORLD);
	shine = smoothstep(1.4, 3.6, far) * (1.0 - smoothstep(wide.x * 0.36, wide.x * 0.5, distance(p.xz, me.xz)));
	// Under the banks they gather; out on the lake there are few.
	if (lies && (d > -0.5 || h.w * 12.0 < -d - 2.0)) shine = 0.0;
	if (!lies && p.y < max(water, d > 0.0 ? 0.4 : -1.0)) shine = 0.0;
	paint = mix(mix(vec3(0.72, 0.42, 0.06), vec3(0.62, 0.17, 0.04), h.x), vec3(0.40, 0.20, 0.07), step(0.75, h.z)) * (lies ? 0.8 : 1.0);
	if (bloom > 0.0) paint = mix(vec3(0.95, 0.88, 0.86), vec3(0.92, 0.55, 0.66), step(0.55, h.x));
	VERTEX = p + v * step(0.01, shine);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	// A small leaf: pointed at both ends, with a darker rib.
	vec2 q = UV * 2.0 - 1.0;
	float edge = abs(q.y) - 0.62 * (1.0 - q.x * q.x);
	if (edge > 0.0 || shine < 0.05) discard;
	ALBEDO = paint * (abs(q.y) < 0.07 ? 0.7 : 1.0);
	EMISSION = paint * 0.12;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = shine;
}
"
const AIR := 60
const WATER := 90

var _mat: ShaderMaterial


func setup(world: Node3D) -> void:
	_mat = world._shader("shader_type spatial;\nrender_mode cull_disabled, shadows_disabled, depth_draw_never;\n" + world.LOOKUP + LEAVES)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 1.3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = AIR + WATER
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	for i in AIR + WATER:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		mm.set_instance_color(i, Color(1.0 if i >= AIR else 0.0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(8000, 40, 8000))
	add_child(n)
	visible = false


func update(boat) -> void:
	if not visible: return
	_mat.set_shader_parameter("t", boat.time)
	var way := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * 9.0
	_mat.set_shader_parameter("me", Vector3(boat.pos.x + way.x, 5.5, boat.pos.y + way.y))
