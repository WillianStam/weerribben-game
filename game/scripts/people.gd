extends Node3D
## Walkers and cyclists on the real paths and bridges. Only the ones around the boat exist;
## who falls too far behind turns up again further on. They wave when you come close.

const FAR := 185.0
const COATS := [Color(0.72, 0.16, 0.12), Color(0.16, 0.30, 0.52), Color(0.86, 0.66, 0.18), Color(0.24, 0.40, 0.26), Color(0.80, 0.78, 0.72), Color(0.45, 0.22, 0.42), Color(0.18, 0.19, 0.22), Color(0.15, 0.50, 0.52)]
const CODE := "
shader_type spatial;
uniform float t = 0.0;
varying vec3 paint;
void vertex() {
	int limb = int(UV.x + 0.5);
	float ph = INSTANCE_CUSTOM.a;
	bool angry = ph > 90.0;
	bool wave = ph > 40.0 && !angry;
	if (angry) ph -= 100.0;
	if (wave) ph -= 50.0;
	if (limb > 0 && limb < 5) {
		float a = sin(ph) * 0.52 * ((limb == 1 || limb == 4) ? 1.0 : -1.0);
		if (limb == 4 && wave) a = -2.75 + sin(t * 9.0) * 0.28;
		if (angry && limb > 2) a = -2.6 + sin(t * 19.0 + float(limb) * 1.5) * 0.40;
		if (limb < 3) VERTEX.y += 0.05 * max(0.0, sin(ph + (limb == 1 ? 1.6 : 4.7))) * step(VERTEX.y, 0.5);
		float y = VERTEX.y - UV.y;
		float z = VERTEX.z;
		VERTEX.y = UV.y + y * cos(a) + z * sin(a);
		VERTEX.z = z * cos(a) - y * sin(a);
	} else if (limb > 5) {
		float a = ph + (limb == 6 ? 0.0 : PI);
		float low = 1.0 - smoothstep(0.62, 1.0, VERTEX.y);
		VERTEX.y += 0.11 * sin(a) * (low * 0.6 + 0.4 * step(VERTEX.y, 0.9));
		VERTEX.z += 0.11 * cos(a) * low;
	}
	paint = pow(mix(INSTANCE_CUSTOM.rgb, COLOR.rgb, step(0.5, COLOR.a)), vec3(2.2));
}
void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
"

var edges: Array = []   # {p: PackedVector3Array, step, ends: [node, node]}
var nodes: Array = []
var folk: Array = []
var _spots: Array = []  # [edge, index] near the water
var _mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func setup(j: Dictionary, meshes: Dictionary) -> void:
	_rng.seed = 5
	for e in j.edges:
		var p := PackedVector3Array()
		var len := 0.0
		for q in e:
			p.append(Vector3(q[0], q[1], q[2]))
			if p.size() > 1:
				len += p[-1].distance_to(p[-2])
		edges.append({"p": p, "step": maxf(len / (p.size() - 1), 0.1), "ends": [0, 0]})
		for i in p.size():
			# Mostly where you can see them from the boat: along the lap.
			var q := Vector2(p[i].x, p[i].z)
			if q.distance_to(Map.route[Map.nearest_route(q)]) < 32.0:
				_spots.append([edges.size() - 1, i])
	for n in j.nodes:
		var out := []
		for q in n:
			edges[int(q[0])].ends[int(q[1])] = nodes.size()
			out.append([int(q[0]), int(q[1])])
		nodes.append(out)
	var sh := Shader.new()
	sh.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	for kind in [["walker0", 11], ["walker1", 7], ["walker2", 8], ["cyclist", 10]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true  # without this the colours of the mesh itself get lost
		mm.use_custom_data = true
		mm.mesh = meshes[kind[0]]
		mm.instance_count = kind[1]
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _mat
		node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 20, 6000))
		add_child(node)
		for i in kind[1]:
			mm.set_instance_color(i, Color.WHITE)
			var bike: bool = kind[0] == "cyclist"
			folk.append({"mm": mm, "i": i, "bike": bike, "edge": -1, "s": 0.0, "way": 1.0, "yaw": 0.0, "phase": _rng.randf() * TAU,
				"speed": _rng.randf_range(3.6, 5.2) if bike else _rng.randf_range(1.0, 1.5), "coat": COATS[_rng.randi() % COATS.size()], "size": _rng.randf_range(0.93, 1.06), "at": Vector3(1e6, 0, 0), "angry": 0.0})


func _spawn(f: Dictionary, around: Vector2, close: float) -> bool:
	for k in 10:
		var s: Array = _spots[_rng.randi() % _spots.size()]
		var p: Vector3 = edges[s[0]].p[s[1]]
		var d := around.distance_to(Vector2(p.x, p.z))
		if d > close and d < FAR - 15.0:
			f.edge = s[0]
			f.s = float(s[1])
			f.way = 1.0 if _rng.randf() < 0.5 else -1.0
			f.at = p
			f.yaw = INF
			return true
	return false


## Puts everyone in place at once, for the start or after a jump to another place.
func arrive(around: Vector2) -> void:
	for f in folk:
		f.edge = -1
		for k in 12:
			if _spawn(f, around, 6.0):
				break
	update(around, 0.0, 0.0)


## Somebody on the bank shouts at you: where.
signal cross(at: Vector3)
var _quiet := 0.0


func update(around: Vector2, t: float, dt: float, speed := 0.0) -> void:
	_quiet = maxf(0.0, _quiet - dt)
	_mat.set_shader_parameter("t", t)
	for f in folk:
		if f.edge < 0 or around.distance_to(Vector2(f.at.x, f.at.z)) > FAR:
			if not _spawn(f, around, 95.0):
				f.edge = -1
				f.mm.set_instance_transform(f.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(around.x, -30, around.y)))
				continue
		var e: Dictionary = edges[f.edge]
		var last: int = e.p.size() - 1
		f.angry = maxf(0.0, f.angry - dt)
		var pace: float = f.speed
		# Wait for an open bridge.
		for key in Map.ringing:
			var gap := Vector2(f.at.x - key.x, f.at.z - key.y).length()
			if gap < 8.0 and not Map.raised.has(key): pace *= 5.0      # run!
			elif gap < 11.5: pace = 0.0
		if f.angry > 0.0 and not f.bike: pace = 0.0
		f.s += f.way * pace * dt / e.step
		if f.s <= 0.0 or f.s >= last:
			var side := 0 if f.s <= 0.0 else 1
			var ways: Array = nodes[e.ends[side]].filter(func(w): return w[0] != f.edge or w[1] != side)
			if ways.is_empty():
				f.way = -f.way
				f.s = clampf(f.s, 0.0, last)
			else:
				var w: Array = ways[_rng.randi() % ways.size()]
				f.edge = w[0]
				e = edges[f.edge]
				last = e.p.size() - 1
				f.way = 1.0 if w[1] == 0 else -1.0
				f.s = 0.0 if w[1] == 0 else float(last)
		var i := mini(int(f.s), last - 1)
		var a: Vector3 = e.p[i]
		var b: Vector3 = e.p[i + 1]
		var d: Vector3 = (b - a) * f.way
		var yaw := atan2(-d.x, -d.z)
		f.yaw = yaw if f.yaw == INF else lerp_angle(f.yaw, yaw, minf(1.0, dt * 5.0))
		var right := Vector3(cos(f.yaw), 0, -sin(f.yaw))
		f.at = a.lerp(b, f.s - i) + right * (0.45 if f.bike else 0.3)
		f.phase = fmod(f.phase + dt * pace * (1.5 if f.bike else 4.3), TAU)
		var apart := around.distance_squared_to(Vector2(f.at.x, f.at.z))
		var near: bool = not f.bike and apart < 330.0
		# Racing past close by: two fists in the air.
		if apart < 72.0 and speed > 16.0 and f.angry <= 0.0:
			f.angry = 3.5
			if _quiet <= 0.0:
				_quiet = 2.2
				cross.emit(f.at + Vector3(0, 2.1 * f.size, 0))
		if f.angry > 0.0 and not f.bike: f.yaw = lerp_angle(f.yaw, atan2(f.at.x - around.x, f.at.z - around.y), minf(1.0, dt * 9.0))
		var tilt := Basis(Vector3.RIGHT, atan2(d.y, Vector2(d.x, d.z).length()) if f.bike else 0.0)
		f.mm.set_instance_transform(f.i, Transform3D((Basis(Vector3.UP, f.yaw) * tilt).scaled(Vector3.ONE * f.size), f.at + Vector3(0, 0.05, 0)))
		f.mm.set_instance_custom_data(f.i, Color(f.coat.r, f.coat.g, f.coat.b, f.phase + (100.0 if f.angry > 0.0 and not f.bike else 50.0 if near else 0.0)))


const Map = preload("res://scripts/map.gd")
