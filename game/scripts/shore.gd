extends MeshInstance3D
## The far side of a lake: a low line of trees where the bank really is (from the water map), also outside the window of the map.
## Close by it sinks into the ground: there the real trees and reeds stand.
## The camera sees 900 metres, so the shader pulls everything closer along the line of sight. You cannot tell.

const Map = preload("res://scripts/map.gd")
const BANKS := {"belt": [
	[Vector2(2087, 111), Vector2(2074, -50), Vector2(1992, -269), Vector2(1854, -391), Vector2(1791, -384), Vector2(1705, -443), Vector2(1640, -418), Vector2(1609, -497), Vector2(1534, -529), Vector2(1391, -442), Vector2(1371, -385), Vector2(1311, -408), Vector2(1272, -363), Vector2(1162, -346), Vector2(1094, -249), Vector2(952, -197), Vector2(884, -44), Vector2(812, 26), Vector2(753, -36), Vector2(641, 25), Vector2(591, 183), Vector2(592, 357), Vector2(606, 435), Vector2(588, 671)],
	[Vector2(656, 740), Vector2(761, 702), Vector2(951, 749), Vector2(1154, 812), Vector2(1282, 794), Vector2(1316, 763), Vector2(1406, 750), Vector2(1465, 681), Vector2(1528, 669), Vector2(1607, 640), Vector2(1701, 614), Vector2(1707, 560), Vector2(1830, 588), Vector2(1891, 566), Vector2(1914, 506), Vector2(2059, 470), Vector2(2118, 336), Vector2(2087, 111)]],
	"beulaker": [
	[Vector2(-908, -1556), Vector2(-656, -1468), Vector2(-596, -1396), Vector2(-512, -1396), Vector2(-452, -1348), Vector2(-16, -1296), Vector2(88, -1240), Vector2(180, -1108), Vector2(304, -1052), Vector2(356, -988), Vector2(440, -1016), Vector2(496, -996), Vector2(676, 564), Vector2(652, 600), Vector2(600, 592), Vector2(584, 660), Vector2(288, 772), Vector2(208, 988), Vector2(-196, 1100), Vector2(-272, 1096), Vector2(-424, 1020), Vector2(-560, 1052), Vector2(-736, 1044), Vector2(-784, 1092), Vector2(-892, 1096), Vector2(-924, 1156), Vector2(-1076, 1200), Vector2(-1128, 1248), Vector2(-1248, 1244), Vector2(-1292, 1188), Vector2(-1296, 1248), Vector2(-1340, 1260), Vector2(-1344, 1260), Vector2(-1392, 1176), Vector2(-1380, 1236), Vector2(-1412, 1296), Vector2(-1524, 1304), Vector2(-1548, 1360), Vector2(-1748, 1484), Vector2(-1772, 1532), Vector2(-2260, 1808), Vector2(-2520, 1816), Vector2(-2524, 1864), Vector2(-2604, 1908), Vector2(-2628, 1988), Vector2(-2688, 2024), Vector2(-2820, 2000), Vector2(-2960, 1904), Vector2(-3156, 1620), Vector2(-3352, 1536), Vector2(-3460, 1348), Vector2(-3060, 844), Vector2(-3008, 844), Vector2(-2972, 892), Vector2(-2844, 888), Vector2(-2812, 840), Vector2(-2824, 740), Vector2(-2720, 740), Vector2(-2616, 588), Vector2(-2568, 296), Vector2(-2428, 220), Vector2(-2352, 56), Vector2(-2360, 32), Vector2(-2448, 60), Vector2(-2528, 44), Vector2(-2608, -108), Vector2(-2604, -164), Vector2(-2360, -316), Vector2(-2120, -336), Vector2(-2076, -444), Vector2(-1944, -608), Vector2(-1980, -736), Vector2(-1920, -748), Vector2(-1892, -828), Vector2(-1828, -872), Vector2(-1792, -1032), Vector2(-1548, -1284), Vector2(-908, -1556)]]}
const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
uniform vec3 haze : source_color = vec3(0.9);
uniform float thick = 0.0;
uniform vec3 wood : source_color = vec3(0.13, 0.19, 0.11);
varying float high;
varying float far;
void vertex() {
	high = VERTEX.y;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz);
	vec3 to = (MODELVIEW_MATRIX * vec4(VERTEX.x, mix(-1.0, VERTEX.y, smoothstep(260.0, 460.0, far)), VERTEX.z, 1.0)).xyz;
	// A little in front of the trees that really stand there: those have faded to white specks by then.
	VERTEX = to * min(1.0, 700.0 / length(to)) * mix(1.0, 0.86, smoothstep(300.0, 460.0, far));
}
void fragment() { ALBEDO = mix(wood, haze, max(0.38 + 0.12 * smoothstep(300.0, 1300.0, far) - 0.010 * high, thick)); }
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
		var m := 0.0       # metres along the bank
		for i in line.size() - 1:
			var n := maxi(1, int(line[i].distance_to(line[i + 1]) / 5.0))
			for k in n + 1:
				var p: Vector2 = line[i].lerp(line[i + 1], float(k) / n)
				if k > 0: m += 5.0
				# Flat land: reeds, and here and there a wood of even height with round crowns. No hills.
				var wood := smoothstep(-0.95, 0.75, sin(m * 0.023) + 0.8 * sin(m * 0.0083 + 1.0) + 0.45 * sin(m * 0.071))
				var tree := 6.4 + 1.9 * sin(m * 0.05) * sin(m * 0.031) + 2.2 * absf(sin(m * 0.17 + 1.3 * sin(m * 0.04))) + rng.randf_range(-0.8, 0.8)
				var now := Vector3(p.x, lerpf(rng.randf_range(1.7, 2.5), tree, wood), p.y)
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


func update(haze: Color, mood := "dag") -> void:
	if not visible: return
	visibility_range_end = 0.0
	_mat.set_shader_parameter("haze", haze)
	_mat.set_shader_parameter("wood", Color(0.50, 0.54, 0.62) if mood == "winter" else haze * 0.45 if haze.v < 0.4 else Color(0.13, 0.19, 0.11))
	_mat.set_shader_parameter("thick", {"mist": 0.90, "storm": 0.72, "bui": 0.65}.get(mood, 0.0))
