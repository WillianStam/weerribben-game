extends MeshInstance3D
## The far side of the Beulakerwijde, outside the window of the map: a low line of trees where the bank really is.
## The camera sees 900 metres, so the shader pulls everything closer along the line of sight. You cannot tell.

const Map = preload("res://scripts/map.gd")
const BANKS := {"beulaker": [
	[Vector2(500, -1000), Vector2(350, -1050), Vector2(100, -1200), Vector2(-250, -1300), Vector2(-400, -1350), Vector2(-800, -1550), Vector2(-1000, -1480), Vector2(-1400, -1250), Vector2(-1650, -1000), Vector2(-1950, -800), Vector2(-1940, -620), Vector2(-2080, -350), Vector2(-2300, -330)],
	[Vector2(-2300, 1650), Vector2(-1750, 1480), Vector2(-1300, 1220), Vector2(-1000, 1180), Vector2(-800, 1060), Vector2(-500, 1030), Vector2(-250, 1090), Vector2(250, 1000)]]}
const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
uniform vec3 haze : source_color = vec3(0.9);
varying float high;
void vertex() {
	high = VERTEX.y;
	vec3 to = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = to * min(1.0, 700.0 / length(to));
}
void fragment() { ALBEDO = mix(vec3(0.13, 0.19, 0.11), haze, 0.50 - 0.010 * high); }
"
var _mat := ShaderMaterial.new()


func setup() -> void:
	if not BANKS.has(Map.place):
		visible = false
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for line in BANKS[Map.place]:
		var last := Vector3.INF
		for i in line.size() - 1:
			var n := int(line[i].distance_to(line[i + 1]) / 14.0)
			for k in n:
				var p: Vector2 = line[i].lerp(line[i + 1], float(k) / n)
				var wood := 0.5 + 0.5 * sin((i * 31 + k) * 0.21) * sin((i * 17 + k) * 0.067)
				var now := Vector3(p.x, 2.0 + 13.0 * wood * rng.randf_range(0.55, 1.0), p.y)
				if last != Vector3.INF:
					for q in [Vector3(last.x, -0.5, last.z), last, now, Vector3(last.x, -0.5, last.z), now, Vector3(now.x, -0.5, now.z)]: st.add_vertex(q)
				last = now
	mesh = st.commit()
	var sh := Shader.new()
	sh.code = CODE
	_mat.shader = sh
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -50, -4000), Vector3(8000, 200, 8000))


func update(haze: Color) -> void:
	if not visible: return
	visibility_range_end = 0.0
	_mat.set_shader_parameter("haze", haze)
