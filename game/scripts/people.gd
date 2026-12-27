extends Node3D
## Walkers and cyclists on the real paths and bridges. Only the ones around the boat exist;
## who falls too far behind turns up again further on. They wave when you come close.

const FAR := 185.0
const COATS := [Color(0.72, 0.16, 0.12), Color(0.16, 0.30, 0.52), Color(0.86, 0.66, 0.18), Color(0.24, 0.40, 0.26), Color(0.80, 0.78, 0.72), Color(0.45, 0.22, 0.42), Color(0.18, 0.19, 0.22), Color(0.15, 0.50, 0.52)]
const CODE := "
shader_type spatial;
global uniform float low_sun;
uniform float t = 0.0;
uniform float cold = 0.0;
varying vec3 paint;
varying vec3 rest_;
varying float coat;
void vertex() {
	rest_ = VERTEX;
	coat = 1.0 - step(0.5, COLOR.a);
	int limb = int(UV.x + 0.5);
	vec3 rest = VERTEX;
	float ph = INSTANCE_CUSTOM.a;
	bool angry = ph > 90.0;
	bool wave = ph > 40.0 && !angry;
	if (angry) ph -= 100.0;
	if (wave) ph -= 50.0;
	if (limb > 10) {
		if (cold < 0.5) VERTEX = vec3(0.0, 1.5, 0.05);
	} else if (limb > 0 && limb < 5) {
		float a = sin(ph) * 0.52 * ((limb == 1 || limb == 4) ? 1.0 : -1.0);
		if (limb == 4 && wave) a = -2.75 + sin(t * 9.0) * 0.28;
		if (angry && limb > 2) a = -2.6 + sin(t * 19.0 + float(limb) * 1.5) * 0.40;
		if (limb < 3) VERTEX.y += 0.05 * max(0.0, sin(ph + (limb == 1 ? 1.6 : 4.7))) * step(VERTEX.y, 0.5);
		float y = VERTEX.y - UV.y;
		float z = VERTEX.z;
		VERTEX.y = UV.y + y * cos(a) + z * sin(a);
		VERTEX.z = z * cos(a) - y * sin(a);
	} else if (limb == 10) {
		VERTEX.x += sin(t * 15.0) * 0.30 * max(VERTEX.y - 0.42, 0.0);
	} else if (limb > 7) {
		// Four short legs, twice as quick as the two next to them.
		VERTEX.z += sin(ph * 2.0 + (limb == 8 ? 0.0 : PI)) * 0.36 * max(0.34 - VERTEX.y, 0.0);
	} else if (limb > 5) {
		float a = ph + (limb == 6 ? 0.0 : PI);
		float low = 1.0 - smoothstep(0.62, 1.0, VERTEX.y);
		VERTEX.y += 0.11 * sin(a) * (low * 0.6 + 0.4 * step(VERTEX.y, 0.9));
		VERTEX.z += 0.11 * cos(a) * low;
	}
	paint = pow(mix(INSTANCE_CUSTOM.rgb, COLOR.rgb, step(0.5, COLOR.a)), vec3(2.2));
	// In the snow: sleeves down to the hands and a woolly hat.
	if (cold > 0.5) {
		if ((limb == 3 || limb == 4) && rest.y > 0.865) paint = pow(INSTANCE_CUSTOM.rgb, vec3(2.2));
		if ((limb == 1 || limb == 2) && rest.y > 0.09) paint = min(paint, vec3(0.055, 0.060, 0.080));
		if (limb == 11) paint = pow(INSTANCE_CUSTOM.gbr, vec3(2.2));
		if (limb == 12) paint = vec3(0.70, 0.67, 0.60);
	}
	// The evening sun is warm already: bright paint would turn into plastic.
	paint = mix(vec3(dot(paint, vec3(0.30, 0.59, 0.11))), paint, 0.78) * vec3(0.97, 1.0, 1.04);
	paint *= 0.52 / max(0.52, max(paint.r, max(paint.g, paint.b)));
}
void fragment() {
	ALBEDO = paint;
	if (coat > 0.5 && rest_.y < 1.47 && rest_.z > -0.35) {
		// Folds from the armpit, a hem, and a zip down the front.
		float side = abs(rest_.x);
		float fold = mix(sin((rest_.y + side * 0.7) * 74.0 + rest_.z * 26.0), sin((rest_.y * 0.6 - side * 1.1) * 40.0 + sin(rest_.x * 23.0 + rest_.y * 9.0) * 2.2) * sin(rest_.x * 31.0 + rest_.y * 7.0 + rest_.z * 19.0), step(side, 0.19));
		ALBEDO *= 1.0 + 0.055 * fold - 0.20 * smoothstep(0.018, 0.012, abs(rest_.y - 0.965)) - 0.30 * smoothstep(0.007, 0.004, side) * step(rest_.z, -0.02) - 0.16 * smoothstep(1.385, 1.41, rest_.y);
	}
	// Water and sky light it from above and from one side: evenly all round would make it a paper doll.
	vec3 way_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float form = 0.30 + 0.85 * smoothstep(-0.7, 1.0, dot(way_, normalize(vec3(0.45, 0.70, 0.55))));
	EMISSION = paint * vec3(0.95, 0.70, 0.60) * low_sun * form;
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
			if q.distance_to(Map.route[Map.nearest_route(q)]) < 32.0 or Map.place == "giethoorn" and i % 3 == 0 and Map.water_distance(q) < 14.0:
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
	meshes = _bodies()
	var light: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://figures/tourists_ver.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE))
	var crowd := [["walker0", 7], ["walker1", 5], ["walker2", 5], ["walker3", 5], ["walker4", 4], ["cyclist0", 6], ["cyclist1", 4]]
	# Giethoorn is full of visitors, from everywhere.
	if Map.place == "giethoorn":
		crowd = [["walker0", 4], ["walker1", 3], ["walker2", 3], ["walker3", 3], ["walker4", 3], ["cyclist0", 4], ["cyclist1", 3], ["tour0", 20], ["tour1", 18], ["tour2", 13], ["tour3", 3]]
	for kind in crowd:
		var mm := _crowd(meshes[kind[0]], kind[1], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var plain := _small(light[kind[0]])
		var thin := _crowd(plain, kind[1], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# In a shadow nobody counts fingers: the light one throws it.
		var dark := _crowd(plain, kind[1], GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		_shades[mm] = dark
		for i in kind[1]:
			mm.set_instance_color(i, Color.WHITE)
			thin.set_instance_color(i, Color.WHITE)
			dark.set_instance_color(i, Color.WHITE)
			var bike: bool = kind[0].begins_with("cyclist")
			folk.append({"mm": mm, "i": i, "bike": bike, "edge": -1, "s": 0.0, "way": 1.0, "yaw": 0.0, "phase": _rng.randf() * TAU,
				"speed": _rng.randf_range(3.6, 5.2) if bike else _rng.randf_range(1.0, 1.5), "coat": COATS[_rng.randi() % COATS.size()], "size": _rng.randf_range(0.93, 1.06), "at": Vector3(1e6, 0, 0), "angry": 0.0, "dog": kind[0] == "walker4", "woof": 0.0, "guest": kind[0].begins_with("tour"), "form": Transform3D(), "look": Color()})
		_rows[mm] = [folk.slice(-kind[1]), 0]
		# The same people once more, for when they are far away.
		_rows[thin] = [folk.slice(-kind[1]).map(func(f):
			f.thin = {"mm": thin, "i": f.i}
			return f.thin), 0]
		mm.visible_instance_count = 0
	# White trousers with a white coat: that is a ghost.
	for f in folk: if f.mm.mesh == meshes.get("walker3") and f.coat == COATS[4]: f.coat = COATS[7]
	# Behind every umbrella walks a group, two by two.
	var guides := folk.filter(func(f): return f.mm.mesh == meshes.get("tour3"))
	var free := folk.filter(func(f): return f.guest and not guides.has(f))
	for g in guides:
		g.speed = 0.95
		g.trail = []
		for k in 9:
			var f: Dictionary = free.pop_at((k * 7) % free.size())
			f.lead = g
			f.place = k


func _crowd(mesh: Mesh, many: int, shade: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # without this the colours of the mesh itself get lost
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = many
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _mat
	node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 20, 6000))
	node.cast_shadow = shade
	add_child(node)
	return mm


## A quarter of the triangles: from figures/tourist_lods.gd.
func _small(q: Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = q[0]
	arr[Mesh.ARRAY_NORMAL] = q[1]
	arr[Mesh.ARRAY_TEX_UV] = q[2]
	arr[Mesh.ARRAY_COLOR] = q[3]
	arr[Mesh.ARRAY_INDEX] = q[4]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Everybody on the bank, laid out like the village: from mapdata/people.py and tourists.py.
func _bodies() -> Dictionary:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://figures/tourists.json"))
	var raw := Map.unpack(FileAccess.get_file_as_bytes("res://figures/tourists.bin"), int(j.size))
	var out := {}
	var at := 0
	for h in j.meshes:
		var n := int(h[3])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = raw.slice(at + n * 12, at + n * 24).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = raw.slice(at + n * 24, at + n * 32).to_vector2_array()
		arr[Mesh.ARRAY_COLOR] = raw.slice(at + n * 32, at + n * 48).to_color_array()
		at += n * 48
		out[h[0]] = ArrayMesh.new()
		out[h[0]].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## In the footsteps of the guide. True when there is a trail to follow.
func _follow(f: Dictionary, around: Vector2, speed: float, dt: float) -> bool:
	var trail: Array = f.lead.get("trail", [])
	var back: int = 4 + (f.place / 2) * 3
	if trail.size() <= back or f.lead.edge < 0: return false
	var a: Vector3 = trail[-1 - back]
	var b: Vector3 = trail[-back]
	var d := b - a
	var part: float = clampf((f.lead.at as Vector3).distance_to(trail[-1]) / STRIDE, 0.0, 1.0)
	var yaw := atan2(-d.x, -d.z)
	f.yaw = yaw if f.yaw == INF else lerp_angle(f.yaw, yaw, minf(1.0, dt * 4.0))
	var right := Vector3(cos(f.yaw), 0, -sin(f.yaw))
	var was: Vector3 = f.at
	f.at = a.lerp(b, part) + right * (0.42 if f.place % 2 else -0.36)
	f.phase = fmod(f.phase + minf(was.distance_to(f.at), 0.2) * 4.3, TAU)
	if was.distance_to(f.at) < 0.15 * dt: _halt(f, dt)
	f.edge = f.lead.edge
	f.s = f.lead.s
	_show(f, around, speed, dt, 0.0)
	return true


const STRIDE := 0.35


## Standing still is with your feet side by side, not half way through a step.
func _halt(f: Dictionary, dt: float) -> void: f.phase = move_toward(f.phase, roundf(f.phase / PI) * PI, 4.0 * dt)


func _spawn(f: Dictionary, around: Vector2, close: float) -> bool:
	for k in 24:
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
signal cross(at: Vector3, guest: bool)
## A dog that does not like fast boats.
signal barked(at: Vector3)
## Somebody comes sliding over the bank on a board: everybody aside.
signal leapt
var slider := Vector2.INF
var _quiet := 0.0


## Winter clothes for everybody on the bank.
func cold(yes: float) -> void:
	if _mat: _mat.set_shader_parameter("cold", yes)




var _beat := 0
func update(around: Vector2, t: float, dt: float, speed := 0.0) -> void:
	_quiet = maxf(0.0, _quiet - dt)
	_mat.set_shader_parameter("t", t)
	_beat += 1
	_look()
	var every := dt
	for n in folk.size():
		var f: Dictionary = folk[n]
		dt = every
		# Looking for a place to turn up is a lot of work: in turns as well.
		if f.edge < 0 and dt > 0.0 and (_beat + n) % 10: continue
		# Whoever is far away or out of the picture takes a step only every third picture, in turns: nobody sees that.
		if f.edge >= 0 and (not f.get("seen", false) or around.distance_squared_to(Vector2(f.at.x, f.at.z)) > 3000.0):
			if (_beat + n) % 3: continue
			dt *= 3.0
		if f.has("lead") and _follow(f, around, speed, dt): continue
		if f.edge < 0 or around.distance_to(Vector2(f.at.x, f.at.z)) > FAR:
			if not _spawn(f, around, 95.0):
				f.edge = -1
				_part(f, false)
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
		if pace == 0.0 and not f.bike: _halt(f, dt)
		if f.has("trail"):
			# Just turned up somewhere: pretend to have walked there.
			if f.trail.is_empty() or f.trail[-1].distance_to(f.at) > 3.0:
				f.trail = []
				var back := -d.normalized()
				for k in 20: f.trail.append(f.at + back * STRIDE * (20 - k))
				var i0 := i
				var from: Vector3 = f.at
				for k in 20:
					# Along the path that was, not straight through a garden.
					var next := i0 - int(f.way)
					if next < 0 or next > last: break
					from = from.move_toward(e.p[i0], STRIDE)
					if from.distance_to(e.p[i0]) < 0.02: i0 = next
					f.trail[19 - k] = from
			elif f.trail[-1].distance_to(f.at) >= STRIDE:
				f.trail.append(f.at)
				if f.trail.size() > 40: f.trail.pop_front()
		_show(f, around, speed, dt, atan2(d.y, Vector2(d.x, d.z).length()) if f.bike else 0.0)


func _show(f: Dictionary, around: Vector2, speed: float, dt: float, slope: float) -> void:
	var apart := around.distance_squared_to(Vector2(f.at.x, f.at.z))
	var near: bool = not f.bike and apart < 330.0
	# Racing past close by: two fists in the air.
	if apart < 72.0 and speed > 16.0 and f.angry <= 0.0:
		f.angry = 3.5
		if _quiet <= 0.0:
			_quiet = 2.2
			cross.emit(f.at + Vector3(0, 2.1 * f.size, 0), f.guest)
	if f.dog:
		f.woof -= dt
		if f.woof <= 0.0 and apart < 200.0 and speed > 7.0:
			f.woof = 9.0
			barked.emit(f.at + Basis(Vector3.UP, f.yaw) * Vector3(-0.46, 1.0, -0.35) * f.size)
	if f.angry > 0.0 and not f.bike: f.yaw = lerp_angle(f.yaw, atan2(f.at.x - around.x, f.at.z - around.y), minf(1.0, dt * 9.0))
	# Aside, with a jump, away from whoever comes sliding.
	var from := Vector2(f.at.x, f.at.z)
	if slider != Vector2.INF and f.get("leap", 0.0) <= 0.0 and slider.distance_squared_to(from) < 30.0:
		f.leap = 2.4
		var way := (from - slider).normalized()
		var bank := Map.to_bank(from)
		f.off = (way if bank == Vector2.ZERO else (way + bank.normalized() * 0.3).normalized()) * 1.9
		f.angry = 0.0 if f.bike else 3.0
		leapt.emit()
	var move := Vector3.ZERO
	if f.get("leap", 0.0) > 0.0:
		f.leap -= dt
		var u := clampf((2.4 - f.leap) * 3.6, 0.0, 1.0)
		var back := smoothstep(0.0, 0.8, f.leap)
		move = Vector3(f.off.x * u * back, 0.75 * sin(u * PI), f.off.y * u * back)
	var tilt := Basis(Vector3.RIGHT, slope)
	f.form = Transform3D((Basis(Vector3.UP, f.yaw) * tilt).scaled(Vector3.ONE * f.size), f.at + move + Vector3(0, 0.05, 0))
	f.look = Color(f.coat.r, f.coat.g, f.coat.b, f.phase + (100.0 if f.angry > 0.0 and not f.bike else 50.0 if near else 0.0))
	_part(f, _in_sight(f.at))


## Only who can be on the picture is drawn: they stand in front in the list of their kind, and the list is cut off there.
var _rows := {}      # MultiMesh -> [everyone of that kind in order, how many are drawn]
var _shades := {}    # MultiMesh -> the one that throws its shadow
var _eye := Vector2.INF
var _gaze := Vector2.ZERO


func _look() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if not c:
		_eye = Vector2.INF
		return
	_eye = Vector2(c.global_position.x, c.global_position.z)
	var d := -c.global_basis.z
	_gaze = Vector2(d.x, d.z)
	# Straight down from above there is no front.
	if _gaze.length() < 0.5: _eye = Vector2.INF


func _in_sight(at: Vector3) -> bool:
	if _eye == Vector2.INF: return true
	var to := Vector2(at.x, at.z) - _eye
	return to.length_squared() < 900.0 or to.dot(_gaze) > to.length() * _gaze.length() * 0.25


## Close by with everything on, further away the light one. In between it stays as it was, or it would flicker.
const NEAR := 40.0
func _part(f: Dictionary, yes: bool) -> void:
	f.seen = yes
	if yes:
		var far: float = _eye.distance_to(Vector2(f.at.x, f.at.z)) if _eye != Vector2.INF else 0.0
		f.away = far > NEAR + (-4.0 if f.get("away", false) else 0.0)
		f.thin.form = f.form
		f.thin.look = f.look
	_draw(f, yes and not f.away)
	_draw(f.thin, yes and f.away)


func _draw(f: Dictionary, yes: bool) -> void:
	var r: Array = _rows[f.mm]
	if (f.i < r[1]) == yes:
		# Mostly nothing changes place: only where they are, and how far they are in their step.
		if yes: _write(f)
		return
	var to: int = r[1] if yes else r[1] - 1
	var other: Dictionary = r[0][to]
	r[0][f.i] = other
	r[0][to] = f
	other.i = f.i
	f.i = to
	r[1] += 1 if yes else -1
	f.mm.visible_instance_count = r[1]
	if _shades.has(f.mm): _shades[f.mm].visible_instance_count = r[1]
	if other != f and other.i < r[1]: _write(other)
	if yes: _write(f)


func _write(f: Dictionary) -> void:
	f.mm.set_instance_transform(f.i, f.form)
	f.mm.set_instance_custom_data(f.i, f.look)
	var dark: MultiMesh = _shades.get(f.mm)
	if dark:
		dark.set_instance_transform(f.i, f.form)
		dark.set_instance_custom_data(f.i, f.look)


const Map = preload("res://scripts/map.gd")
