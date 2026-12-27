extends Node3D
## Lights to sail by when it is dark: a lamp on your bow that shines over the water, along the reed and the walls, and the red,
## green and white ones that every boat carries. With the police behind you your lamp goes out: no need to make it easy.

## For every shader that the lamp can fall on. beam: x, z, heading, how bright.
const BEAM := "
global uniform vec4 beam;
float beam_on(vec3 p) {
	if (beam.w <= 0.0) return 0.0;
	vec2 d = p.xz - beam.xy; vec2 way = vec2(-sin(beam.z), -cos(beam.z));
	float a = dot(d, way); float s = abs(d.x * way.y - d.y * way.x);
	return beam.w * smoothstep(0.0, 3.5, a) * exp2(-max(a - 7.0, 0.0) / 11.0) * (1.0 - smoothstep(55.0, 90.0, a)) * (1.0 - smoothstep(0.04, 0.70, s / (a + 2.0))) * (1.0 - smoothstep(1.6, 7.0, p.y));
}
const vec3 LAMP = vec3(1.0, 0.84, 0.58);
"
const HALO := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
varying vec3 paint;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	float far = length(CAMERA_POSITION_WORLD - mid);
	// Far away it stays a point that you can see.
	float size = INSTANCE_CUSTOM.a * (1.0 + far * 0.018);
	paint = INSTANCE_CUSTOM.rgb * clamp(1.4 - far / 220.0, 0.0, 1.0);
	vec3 p = mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = (paint * 0.75 * pow(max(0.0, 1.0 - r), 2.4) + (paint + 0.25) * 1.5 * pow(max(0.0, 1.0 - r * 4.0), 1.2)) * power;
}
"
## How bright by which weather.
const DARK := {"nacht": 1.0, "oudjaar": 1.0, "kerstnacht": 0.9, "storm": 0.45}
const RED := Color(1.0, 0.10, 0.06)
const GREEN := Color(0.08, 1.0, 0.32)
const WHITE := Color(0.95, 0.90, 0.78)
const MOST := 10         # boats with lights at the same time
const Map = preload("res://scripts/map.gd")

var main: Node
var power := 0.0
var lamp := 0.0
var _mat := ShaderMaterial.new()
var _many := MultiMesh.new()
## Other lights that shine in the dark, from whoever has them: name -> [[place, colour with the size in a], ...]
var glows := {}
const MORE := 48


func setup(new_main: Node) -> void:
	main = new_main
	var sh := Shader.new()
	sh.code = HALO
	_mat.shader = sh
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_custom_data = true
	_many.mesh = quad
	_many.instance_count = MOST * 3 + MORE
	_many.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _many
	n.material_override = _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-4000, -5, -4000), Vector3(8000, 20, 8000))
	add_child(n)
	RenderingServer.global_shader_parameter_set("beam", Vector4.ZERO)


## Red on the left, green on the right, white at the back.
func _boat(i: int, at: Transform3D, wide: float, bow: float, stern: float, high: float) -> void:
	for q in [[Vector3(-wide, high, bow), RED, 0.8], [Vector3(wide, high, bow), GREEN, 0.8], [Vector3(0, high + 0.35, stern), WHITE, 0.7]]:
		_many.set_instance_transform(i, Transform3D(Basis.IDENTITY, at * (q[0] as Vector3)))
		var c: Color = q[1]
		c.a = q[2]
		_many.set_instance_custom_data(i, c)
		i += 1


func update(dt: float) -> void:
	var goal: float = DARK.get(main.world.now, 0.0)
	power = move_toward(power, goal, dt * 1.2)
	var mine: bool = main.boat_node.visible and not main.scene.on
	lamp = move_toward(lamp, power if mine and not main.pursuit.on and not main.duty.aboard and main.started else 0.0, dt * 2.5)
	visible = power > 0.0
	if not visible and lamp <= 0.0:
		if _many.visible_instance_count:
			_many.visible_instance_count = 0
			RenderingServer.global_shader_parameter_set("beam", Vector4.ZERO)
		return
	_mat.set_shader_parameter("power", power)
	var on: Transform3D = main.tow_node.global_transform if main.mode == "board" else main.body.global_transform
	var ahead := -on.basis.z
	# Who bought the searchlight for the bow sees more.
	var big: bool = main.parts.get(main.kind, {}).get("boeg", "") == "lamp"
	var nose := on * Vector3(0, 0, -1.6)
	RenderingServer.global_shader_parameter_set("beam", Vector4(nose.x, nose.z, atan2(-ahead.x, -ahead.z), lamp * (1.5 if big else 1.0)))
	var many := 0
	if mine and not main.pursuit.on:
		_boat(0, on, 0.62, -1.7, 2.0, 0.85)
		many = 1
	if main.life.traffic.visible:
		for b in main.life.traffic.boats:
			if many >= MOST: break
			if not b.node or not b.node.visible or b.has("hold"): continue
			var half: Vector2 = main.life.traffic.KINDS[b.kind].half
			_boat(many * 3, b.node.transform, half.x * 0.75, -half.y * 0.62, half.y * 0.85, 0.90)
			many += 1
	var i := many * 3
	for list in glows.values():
		for q in list:
			if i >= _many.instance_count: break
			_many.set_instance_transform(i, Transform3D(Basis.IDENTITY, q[0]))
			_many.set_instance_custom_data(i, q[1])
			i += 1
	_many.visible_instance_count = i
