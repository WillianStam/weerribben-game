extends MultiMeshInstance3D
## Smoke from the chimneys: a few puffs per house that rise, grow and blow away. More of it when it is cold or dark.

const PUFFS := 7
const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float snow;
uniform float dusk = 0.0;
varying float shine;
varying float turn;
void vertex() {
	vec4 h = INSTANCE_CUSTOM;   // moment in its life, which house, shape, size
	vec3 mid = MODEL_MATRIX[3].xyz;
	float a = fract(h.x + TIME * (0.085 + 0.03 * h.y));
	float far = distance(CAMERA_POSITION_WORLD, mid);
	// By day only one house in three has the stove burning.
	float burns = step(h.y, 0.30 + 0.55 * max(snow, dusk));
	mid += vec3(1.0, 0.0, 0.55) * (a * a * 5.5) + vec3(sin(a * 7.0 + h.z * 20.0), 0.0, cos(a * 6.0 + h.z * 30.0)) * 0.35 * a;
	mid.y += a * 5.2;
	float size = mix(0.35, 2.3, sqrt(a)) * (0.8 + 0.5 * h.w);
	shine = burns * smoothstep(0.0, 0.10, a) * pow(1.0 - a, 1.4) * (1.0 - smoothstep(170.0, 230.0, far)) * smoothstep(2.0, 7.0, far);
	size *= step(0.01, shine);
	turn = h.z * 6.28 + a;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size, 1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q) * 2.0 + 0.16 * sin(atan(q.y, q.x) * 3.0 + turn) + 0.08 * sin(atan(q.y, q.x) * 7.0 - turn);
	ALBEDO = mix(mix(vec3(0.74, 0.74, 0.74), vec3(0.56, 0.57, 0.62), snow), vec3(0.28, 0.32, 0.42), dusk);
	ALPHA = (1.0 - smoothstep(0.25, 0.95, r)) * shine * 0.55;
}
"


static func make(chimneys: Array) -> MultiMeshInstance3D:
	var n: MultiMeshInstance3D = load("res://scripts/smoke.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = chimneys.size() * PUFFS
	for i in chimneys.size():
		var c: Array = chimneys[i]
		var house := rng.randf()
		for k in PUFFS:
			many.set_instance_transform(i * PUFFS + k, Transform3D(Basis(), Vector3(c[0], c[1], c[2])))
			many.set_instance_custom_data(i * PUFFS + k, Color(float(k) / PUFFS, house, rng.randf(), rng.randf()))
	n.multimesh = many
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CODE
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.name = "rook"
	return n


func dark(how: float) -> void:
	material_override.set_shader_parameter("dusk", how)
