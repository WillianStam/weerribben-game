extends MultiMeshInstance3D
## The car park by the water: estate cars of people who are out sailing, two with an empty trailer behind.
## The car, its wheels and the trailer are those of the slipway, see helling.gd. Every car gets paint of its own.

const Map = preload("res://scripts/map.gd")

## Where the middle of the car is, and which way the nose points.
const SPOTS := {"belt": [
	[Vector2(624.2, -179.4), 1.57, Color(0.55, 0.09, 0.07)], [Vector2(624.6, -182.8), 1.52, Color(0.10, 0.22, 0.42)], [Vector2(624.0, -186.0), -1.55, Color(0.62, 0.61, 0.57)],
	[Vector2(624.3, -193.0), 1.60, Color(0.09, 0.24, 0.15)], [Vector2(645.5, -183.2), 1.50, Color(0.70, 0.43, 0.05)], [Vector2(647.5, -187.2), 1.43, Color(0.30, 0.33, 0.36)]]}
const LINES := {"belt": [[Vector2(621.4, -177.7), Vector2(626.9, -177.7)], [Vector2(621.4, -181.1), Vector2(626.9, -181.1)], [Vector2(621.3, -184.5), Vector2(626.9, -184.5)], [Vector2(621.2, -187.9), Vector2(626.9, -187.9)], [Vector2(621.0, -191.3), Vector2(626.9, -191.3)], [Vector2(620.8, -194.7), Vector2(626.9, -194.7)]]}
## These have a trailer.
const TOWS := [4, 5]
const CODE := "
shader_type spatial;
global uniform float snow;
varying vec3 paint;
varying vec3 up;
void vertex() {
	paint = INSTANCE_CUSTOM.rgb;
	up = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec3 c = COLOR.rgb;
	// The yellow of the car on the slip becomes the paint of this one.
	float high = max(c.r, max(c.g, c.b));
	float yellow = step(c.b, 0.35 * c.r) * step(0.35 * c.r, c.g) * step(0.45, c.r);
	c = mix(c, paint * (high / 0.85), yellow);
	c = mix(c, vec3(0.62, 0.66, 0.74), snow * smoothstep(0.55, 0.80, normalize(up).y));
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.9, snow);
	SPECULAR = 0.4;
}
"


func setup(parts: Dictionary) -> void:
	if not SPOTS.has(Map.place): return
	var list: Array = SPOTS[Map.place]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(parts.wagen, 0, Transform3D())
	for y in [-1.35, 1.35]:
		for x in [-0.79, 0.79]: st.append_from(parts.wiel, 0, Transform3D(Basis(), Vector3(x, 0.32, y)))
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = CODE
	_fill(self, st.commit(), paint, list, 0.0)
	# Worn white lines between the places.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Color(0.42, 0.42, 0.40))
	for l in LINES[Map.place]:
		var way: Vector2 = (l[1] - l[0]).normalized().orthogonal() * 0.06
		for p in [l[0] - way, l[1] - way, l[1] + way, l[0] - way, l[1] + way, l[0] + way]: st.add_vertex(Vector3(p.x, Map.ground(p) + 0.035, p.y))
	var lines := MeshInstance3D.new()
	lines.mesh = st.commit()
	lines.material_override = StandardMaterial3D.new()
	lines.material_override.vertex_color_use_as_albedo = true
	lines.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines.visibility_range_end = 120.0
	add_child(lines)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(parts.kar, 0, Transform3D())
	for x in [-0.94, 0.94]: st.append_from(parts.wiel, 0, Transform3D(Basis(), Vector3(x, 0.32, 3.4)))
	var tows := MultiMeshInstance3D.new()
	add_child(tows)
	_fill(tows, st.commit(), paint, TOWS.map(func(i): return list[i]), 2.62)


func _fill(n: MultiMeshInstance3D, mesh: Mesh, m: Material, list: Array, behind: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true      # without these the colours of the mesh itself get lost
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var turn := Basis(Vector3.UP, list[i][1])
		var at := Vector3(list[i][0].x, Map.ground(list[i][0]), list[i][0].y) + turn * Vector3(0, 0, behind)
		mm.set_instance_transform(i, Transform3D(turn, at))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, list[i][2])
	n.multimesh = mm
	n.material_override = m
	n.visibility_range_end = 170.0
