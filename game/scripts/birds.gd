extends Node3D
## Ducks, coots, swans and herons in fixed families along the banks. They swim about, and get out of the way when you come.

const Map = preload("res://scripts/map.gd")
const NEAR := 95.0
const CODE := "
shader_type spatial;
render_mode cull_disabled;
varying vec3 paint;
void vertex() {
	// custom: beat of the wings, 1 = flying, nodding
	int limb = int(UV.x + 0.5);
	float fly = INSTANCE_CUSTOM.y;
	if (limb == 1 || limb == 2) {
		float a = sin(INSTANCE_CUSTOM.x) * 0.95 + 0.15;
		float out_ = abs(VERTEX.x);
		VERTEX.y = UV.y + (VERTEX.y - UV.y) + sin(a) * out_;
		VERTEX.x = sign(VERTEX.x) * cos(a) * out_;
		VERTEX = mix(vec3(0.0, UV.y, 0.0), VERTEX, fly);
	} else if (limb == 4) {
		VERTEX = mix(VERTEX, vec3(0.0, VERTEX.y, VERTEX.z), fly);
	} else if (limb == 3) {
		float down = UV.y - VERTEX.y;
		VERTEX.y = mix(VERTEX.y, UV.y - down * 0.1, fly);
		VERTEX.z = mix(VERTEX.z, 0.25 + down * 0.8, fly);
	} else if (VERTEX.z < -0.18) {
		VERTEX.z += 0.02 * sin(INSTANCE_CUSTOM.z) * (1.0 - fly);
	}
	paint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() { ALBEDO = paint; ROUGHNESS = 0.85; SPECULAR = 0.2; }
"
const CROWD := {"drake": 16, "hen": 16, "coot": 14, "chick": 24, "swan": 6, "heron": 5}

signal startled(kind: String)

var groups: Array = []
var _multi := {}
var _used := {}
var _live: Array = []
var _scan := 0.0


func setup() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://figures/birds.json"))
	var raw := FileAccess.get_file_as_bytes("res://figures/birds.bin").decompress(int(j.size), FileAccess.COMPRESSION_DEFLATE)
	var sh := Shader.new()
	sh.code = CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for kind in CROWD:
		var h: Array = j.birds[kind]
		var at := int(h[0])
		var n := int(h[1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = raw.slice(at + n * 12, at + n * 24).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = raw.slice(at + n * 24, at + n * 32).to_vector2_array()
		arr[Mesh.ARRAY_COLOR] = raw.slice(at + n * 32, at + n * 48).to_color_array()
		arr[Mesh.ARRAY_INDEX] = raw.slice(at + n * 48, at + n * 48 + int(h[2]) * 12).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = CROWD[kind]
		mm.visible_instance_count = 0
		for i in CROWD[kind]:
			mm.set_instance_color(i, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 60, 6000))
		add_child(node)
		_multi[kind] = mm
	# Families every 35 to 60 metres, always in the same places.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var i := 14
	while i < Map.route.size() - 4:
		var p := Map.route[i]
		var way := (Map.route[i + 2] - p).normalized()
		var side := Vector2(-way.y, way.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		var wide := -Map.water_distance(p)
		var roll := rng.randf()
		var g := {"calm": true, "t": 0.0, "birds": []}
		if roll < 0.16:
			# A heron on the bank, right at the edge.
			var q := p
			for k in 24:
				if Map.water_distance(q) > 0.35: break
				q += side * 0.6
			if Map.water_distance(q) > 0.2 and Map.near(q, "house").is_empty():
				g.at = q
				g.birds.append(_bird("heron", Vector2.ZERO, atan2(side.x, side.y) , rng))
		else:
			g.at = p + side * (maxf(wide - 1.0, 1.5) if wide < 9.0 else rng.randf_range(5.0, 11.0))
			var turn := rng.randf() * TAU
			if roll < 0.30:
				for k in 2: g.birds.append(_bird("swan", Vector2(k * 1.3, k * 0.8), turn, rng))
			elif roll < 0.48:
				for k in rng.randi_range(2, 3): g.birds.append(_bird("coot", Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 1.1, rng.randf() * TAU, rng))
			elif roll < 0.72:
				g.birds.append(_bird("hen", Vector2.ZERO, turn, rng))
				for k in rng.randi_range(4, 6): g.birds.append(_bird("chick", Vector2(sin(turn), cos(turn)) * (0.42 + 0.23 * k) + Vector2(rng.randf_range(-0.08, 0.08), 0), turn, rng))
			else:
				for k in rng.randi_range(2, 5): g.birds.append(_bird("drake" if k % 2 == 0 else "hen", Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 1.4, rng.randf() * TAU, rng))
		if not g.birds.is_empty():
			if roll >= 0.16: g.at = _free(g.at, way)
			groups.append(g)
		i += rng.randi_range(9, 15)


## The nearest place along the water where nothing lies in it: they used to swim right through a fallen tree.
static func _free(at: Vector2, way: Vector2) -> Vector2:
	for d in [0.0, 5.0, -5.0, 9.0, -9.0, 14.0, -14.0]:
		var p: Vector2 = at + way * d
		if (d == 0.0 or Map.water_distance(p) < -0.9) and _open(p): return p
	return at


static func _open(p: Vector2) -> bool:
	for l in Map.near(p, "log") + Map.near(p, "trunk"):
		# Clear of its length and of its thickness, with the young behind them.
		var ahead := Vector2(-sin(l[2]), -cos(l[2]))
		var rel := p - Vector2(l[0], l[1])
		if absf(ahead.cross(rel)) < l[3] + 2.0 and absf(ahead.dot(rel)) < 3.4: return false
	for r in Map.near(p, "ramp"):
		if r.p.distance_to(p) < 5.5: return false
	return true


func _bird(kind: String, off: Vector2, yaw: float, rng: RandomNumberGenerator) -> Dictionary:
	return {"kind": kind, "off": off, "yaw": yaw, "phase": rng.randf() * TAU, "size": rng.randf_range(0.95, 1.1) * (1.35 if kind in ["drake", "hen", "coot", "chick"] else 1.1), "p": Vector3.ZERO, "v": Vector3.ZERO}


func arrive() -> void:
	for g in groups:
		g.calm = true
		g.t = 0.0
	_scan = 0.0


var _beat := 0
func update(boat, t: float, dt: float) -> void:
	_scan -= dt
	_beat += 1
	var all := _scan <= 0.0
	if _scan <= 0.0:
		_scan = 0.4
		_live = groups.filter(func(g): return g.at.distance_to(boat.pos) < NEAR or not g.calm)
	for kind in _multi:
		_used[kind] = 0
	for g in _live:
		var far: float = g.at.distance_to(boat.pos)
		if g.calm:
			# Big birds need a longer run-up, or they end up in front of the lens.
			var shy := 30.0 if g.birds[0].kind == "swan" else 17.0
			if far < (shy if boat.speed > 9.0 else 6.0) and dt > 0.0 and boat.y < 4.0:
				g.calm = false
				g.t = 0.0
				startled.emit(g.birds[0].kind)
				for b in g.birds:
					var here := Vector2(b.p.x, b.p.z)
					var away: Vector2 = (here - boat.pos).normalized() * 0.7 + Vector2(sin(b.phase), cos(b.phase)) * 0.5
					if b.kind in ["coot", "chick"]:
						var bank := Map.to_bank(here)
						away = away * 0.35 + bank
					else:
						# Off to the side, never along with the boat: the camera comes right behind it.
						var ahead := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
						var side := ahead.orthogonal()
						if side.dot(g.at - boat.pos) < 0.0: side = -side
						away = side * 1.3 + ahead * (0.35 + 0.2 * sin(b.phase))
					b.v = Vector3(away.x, 0, away.y).normalized() * (2.6 if b.kind in ["coot", "chick"] else 7.5 + sin(b.phase))
		else:
			g.t += dt
			if g.t > 9.0 and far > NEAR:
				g.calm = true
				_beat = 3
				continue
		# Bobbing far away: every fourth picture is enough. They keep their place in the row.
		if g.calm and far > 45.0 and not all and _beat % 4:
			for b in g.birds: _used[b.kind] = mini(_used[b.kind] + 1, _multi[b.kind].instance_count)
			continue
		for b in g.birds:
			var fly := 0.0
			var beat: float = b.phase
			if g.calm:
				var drift := Vector2(sin(t * 0.11 + b.phase * 0.1), cos(t * 0.09 + b.phase * 0.1)) * (0.0 if b.kind == "heron" else 0.7)
				var p: Vector2 = g.at + b.off + drift
				b.p = Vector3(p.x, Map.wave(p, t) - 0.015 if b.kind != "heron" else Map.ground(p), p.y)
			elif b.kind in ["coot", "chick"]:
				# Too small or too stubborn to fly: they scoot to the bank, half running over the water.
				var q: Vector3 = b.p + b.v * dt * clampf(2.2 - g.t, 0.0, 1.0)
				if Map.water_distance(Vector2(q.x, q.z)) < -0.25:
					b.p = q
				b.p.y = Map.wave(Vector2(b.p.x, b.p.z), t) - 0.01 + 0.03 * absf(sin(g.t * 20.0)) * clampf(1.5 - g.t, 0.0, 1.0)
				if b.kind == "coot": fly = clampf(1.4 - g.t, 0.0, 1.0)
				beat = g.t * 30.0
			else:
				fly = clampf(g.t * 5.0, 0.0, 1.0)
				beat = b.phase + g.t * (10.0 if b.kind in ["swan", "heron"] else 24.0)
				var up: float = (3.0 if b.kind in ["swan", "heron"] else 4.2) * smoothstep(0.15, 1.2, g.t)
				b.p += Vector3(b.v.x * minf(g.t * 1.6, 1.0), up, b.v.z * minf(g.t * 1.6, 1.0)) * dt
				if b.p.y > 45.0: continue
			if not g.calm:
				b.yaw = lerp_angle(b.yaw, atan2(-b.v.x, -b.v.z), 1.0 - exp(-7.0 * dt))
			var mm: MultiMesh = _multi[b.kind]
			var i: int = _used[b.kind]
			if i >= mm.instance_count: continue
			_used[b.kind] = i + 1
			var turn := Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, 0.30 * fly * clampf(1.4 - g.t * 0.5, 0.0, 1.0))
			mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * b.size), b.p))
			mm.set_instance_custom_data(i, Color(beat, fly, t * 2.6 + b.phase, 0))
	for kind in _multi:
		_multi[kind].visible_instance_count = _used[kind]
