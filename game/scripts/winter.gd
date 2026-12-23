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
## Points of the lap where they stand.
const MEN := [16, 30, 44, 74, 118, 135, 152, 170, 186, 212, 224, 244, 268, 296, 326, 344, 392, 662, 676, 690, 716, 734, 762, 790]
const TREES := [58, 104, 126, 144, 166, 192, 206, 232, 250, 276, 304, 334, 360, 700, 770, 806]
signal toppled(left: int)
var men: Array = []       # {node, p, fall, way}
var _snow: ShaderMaterial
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
			if not is_man:
				for k in g.mesh.get_surface_count():
					var c: Material = g.mesh.surface_get_material(k)
					if c.resource_name.begins_with("l") or c.resource_name == "gold":
						c.emission_enabled = true
						c.emission = c.albedo_color
						c.emission_energy_multiplier = 2.2
		if is_man: men.append({"node": m, "p": p, "fall": 0.0, "base": m.basis, "way": Vector3(-to.y, 0, to.x).normalized()})
	men = men.filter(func(q): return q.node != null)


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


func update(boat, dt: float) -> void:
	if not visible: return
	var way: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * boat.speed
	_snow.set_shader_parameter("t", boat.time)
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
