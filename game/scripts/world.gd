extends Node3D
## Builds the scenery: models from Blender, plus ground, water, reeds and sky from code.

const Map = preload("res://scripts/map.gd")
const CELL := 2.0
const CHUNK := 28.0

const SKY := "
shader_type sky;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.97, 0.80, 0.60), vec3(0.55, 0.72, 0.84), smoothstep(0.0, 0.22, h));
	c = mix(c, vec3(0.20, 0.42, 0.68), smoothstep(0.18, 0.9, h));
	if (EYEDIR.y > 0.01) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 0.16;
		float n = texture(noise, p).r * 0.62 + texture(noise, p * 2.7 + 0.3).r * 0.38;
		float m = smoothstep(0.50, 0.70, n) * smoothstep(0.02, 0.16, h);
		c = mix(c, mix(vec3(0.78, 0.68, 0.66), vec3(1.0, 0.95, 0.88), smoothstep(0.52, 0.72, n)), m * 0.85);
	}
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.72, 0.40) * (pow(s, 900.0) * 6.0 + pow(s, 14.0) * 0.28);
	COLOR = c;
}
"

const WATER := "
shader_type spatial;
uniform float t = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 area;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.10 * sin(w.x * 0.35 + t * 1.3) + 0.08 * sin(w.z * 0.45 - t * 1.7 + w.x * 0.1);
}
void fragment() {
	float far = clamp(-VERTEX.z / 90.0, 0.0, 1.0);
	vec2 a = texture(ripples, w.xz * 0.045 + vec2(t * 0.011, t * 0.016)).xy - 0.5;
	vec2 b = texture(ripples, w.xz * 0.115 - vec2(t * 0.021, t * 0.010)).xy - 0.5;
	vec3 n = normalize(vec3((a.x + b.x * 0.7) * 0.75, 1.0, (a.y + b.y * 0.7) * 0.75) * vec3(1.0 - far * 0.7, 1.0, 1.0 - far * 0.7));
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-view, n);
	float h = max(r.y, 0.0);
	vec3 sky = mix(vec3(0.95, 0.80, 0.62), vec3(0.50, 0.68, 0.80), smoothstep(0.0, 0.30, h));
	sky = mix(sky, vec3(0.22, 0.42, 0.62), smoothstep(0.25, 0.9, h));
	float fres = 0.04 + 0.80 * pow(1.0 - max(dot(view, n), 0.0), 4.0);
	float d = texture(shore, (w.xz - area.xy) / area.zw).r * 16.0 - 8.0;
	float foam_n = texture(noise, w.xz * 0.35 + vec2(t * 0.03, 0.0)).r;
	float bank = smoothstep(-2.4, 0.3, d);
	vec3 deep = mix(vec3(0.035, 0.085, 0.080), vec3(0.17, 0.15, 0.075), bank);
	float foam = smoothstep(0.56, 0.72, foam_n + 0.05 * sin(t * 1.5 + d * 3.0)) * smoothstep(-0.6, 0.0, d) * 0.22;
	ALBEDO = mix(deep, vec3(0.80, 0.80, 0.72), foam);
	EMISSION = sky * fres * (1.0 - foam) * 0.85;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
"

const GROUND := "
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 area;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float big = texture(noise, w.xz * 0.013).r;
	float mid = texture(noise, w.xz * 0.11).r;
	float fine = texture(noise, w.xz * vec2(0.9, 0.55)).r;
	vec3 grass = mix(vec3(0.115, 0.20, 0.040), vec3(0.30, 0.33, 0.085), smoothstep(0.30, 0.70, big * 0.6 + mid * 0.4));
	grass *= 0.62 + 0.76 * fine;
	float d = texture(shore, (w.xz - area.xy) / area.zw).r * 16.0 - 8.0;
	vec3 mud = vec3(0.13, 0.092, 0.050) * (0.6 + 0.8 * fine);
	vec3 c = mix(mud, grass, smoothstep(0.3, 1.5, d + (mid - 0.5) * 1.6));
	float r = abs(w.z + 140.0);
	if (r < 9.0 && w.y > 0.45) {
		vec3 road = vec3(0.105, 0.105, 0.110);
		if (r > 1.35) road = vec3(0.30, 0.085, 0.060);
		if (abs(r - 1.35) < 0.06 && fract(w.x * 0.33) < 0.5) road = vec3(0.75);
		road *= 0.75 + 0.5 * fine;
		c = mix(road, c, smoothstep(2.35, 2.75, r + (mid - 0.5) * 0.5));
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"

## Reeds and grass: sway in the wind and are pushed aside by the boat and its recent track.
const PLANT := "
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform float t = 0.0;
uniform vec4 track[6];
uniform float height = 2.4;
uniform float push = 1.0;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = clamp((VERTEX.y - root.y) / height, 0.0, 1.2);
	float gust = sin(t * 1.3 + root.x * 0.16 + root.z * 0.11) * 0.6 + sin(t * 2.9 + root.x * 0.7 + root.z * 0.5) * 0.25;
	VERTEX.xz += vec2(0.16, 0.09) * (gust + 0.6) * h * h * height * 0.5;
	vec2 bend = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec2 off = root.xz - track[i].xy;
		float len = max(length(off), 0.05);
		float k = smoothstep(2.3, 0.5, len) * track[i].z;
		if (k > length(bend)) bend = off / len * k;
	}
	float k = min(length(bend), 1.0) * push;
	VERTEX.xz += bend * h * height * 0.75 * push;
	VERTEX.y -= k * h * h * height * 0.62;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = COLOR.rgb * 0.5;
}
"

const WAKE := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float side = abs(UV.y * 2.0 - 1.0);
	float n = texture(noise, w.xz * 0.42).r * 0.6 + texture(noise, w.xz * 1.1).r * 0.4;
	float edge = smoothstep(0.62, 0.90, side) * smoothstep(1.0, 0.93, side);
	float core = smoothstep(0.42, 0.0, side) * (1.0 - UV.x);
	float a = (edge * 0.75 + core * 0.95) * smoothstep(0.30 + UV.x * 0.25, 0.62 + UV.x * 0.2, n + 0.12);
	ALBEDO = vec3(0.93, 0.93, 0.88);
	ALPHA = a * COLOR.a * pow(1.0 - UV.x, 1.3) * 0.85;
}
"

var gates: Array[Node3D] = []
var _nx := int((Map.MAX.x - Map.MIN.x) / CELL) + 1
var _nz := int((Map.MAX.y - Map.MIN.y) / CELL) + 1
var _dist := PackedFloat32Array()
var _noise: ImageTexture
var _ripples: ImageTexture
var _shore: ImageTexture
var _area: Vector4
var _water: ShaderMaterial
var _plant_mats: Array[ShaderMaterial] = []
var _wake := ArrayMesh.new()


func build() -> void:
	seed(7)
	_textures()
	_sky()
	_ground()
	_water_surface()
	_plants()
	_trees()
	_houses()
	_obstacles()
	_gates()


## Called every frame: moves the water and lets boat and track act on the reeds.
func update(boat, trail: Array[Vector4]) -> void:
	_water.set_shader_parameter("t", boat.time)
	var track := PackedVector4Array()
	var low := 1.0 - smoothstep(0.9, 2.0, boat.y)
	track.append(Vector4(boat.pos.x, boat.pos.y, low, 0))
	for i in range(1, 6):
		var j := i * 2
		var v := Vector4.ZERO
		if j < trail.size():
			v = Vector4(trail[j].x, trail[j].y, trail[j].w * clampf(1.0 - (boat.time - trail[j].z) / 1.6, 0.0, 1.0), 0)
		track.append(v)
	for m in _plant_mats:
		m.set_shader_parameter("t", boat.time)
		m.set_shader_parameter("track", track)
	_draw_wake(boat, trail)


func _draw_wake(boat, trail: Array[Vector4]) -> void:
	_wake.clear_surfaces()
	if trail.size() < 4:
		return
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	for i in trail.size():
		var p := Vector2(trail[i].x, trail[i].y)
		var a: Vector4 = trail[maxi(i - 1, 0)]
		var b: Vector4 = trail[mini(i + 1, trail.size() - 1)]
		var along := Vector2(a.x - b.x, a.y - b.y).normalized()
		var side := Vector2(-along.y, along.x)
		var age: float = boat.time - trail[i].z
		var f := maxf(float(i) / (trail.size() - 1), clampf(age / 3.0, 0.0, 1.0))
		var half := 0.75 + minf(age, 3.0) * 1.5
		for s in [-1.0, 1.0]:
			var q: Vector2 = p + side * s * half
			v.append(Vector3(q.x, Map.wave(q, boat.time) + 0.06, q.y))
			uv.append(Vector2(f, s * 0.5 + 0.5))
			col.append(Color(1, 1, 1, trail[i].w))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	_wake.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)


# --- Small helpers -----------------------------------------------------------

static func material(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Soft round billboard for spray and reed fluff.
static func puff(size: float, c: Color) -> QuadMesh:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	return q


static func add(parent: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation = rot
	parent.add_child(n)
	return n


static func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func cyl(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return c


func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("ripples", _ripples)
	m.set_shader_parameter("shore", _shore)
	m.set_shader_parameter("area", _area)
	return m


func _model(file: String, at: Vector3, yaw := 0.0) -> Node3D:
	var n: Node3D = load("res://models/%s.glb" % file).instantiate()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	return n


## Spreads copies over square chunks, so the camera only draws what is near.
func _scatter(mesh: Mesh, m: Material, xf: Array[Transform3D], from: float, to: float, shadow := false) -> void:
	var chunks := {}
	for x in xf:
		var key := Vector2i(floori(x.origin.x / CHUNK), floori(x.origin.z / CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(x)
	for key in chunks:
		var mid := Vector3((key.x + 0.5) * CHUNK, 0, (key.y + 0.5) * CHUNK)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i].translated(-mid))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = mid
		n.material_override = m
		n.visibility_range_begin = from
		n.visibility_range_end = to
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


# --- Land, water, sky --------------------------------------------------------

func _textures() -> void:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.02
	f.fractal_octaves = 4
	var img := f.get_seamless_image(256, 256)
	# Finer noise, so neighbouring pixels differ enough for smooth ripples.
	f.frequency = 0.05
	f.fractal_octaves = 3
	var bumps := f.get_seamless_image(256, 256)
	img.generate_mipmaps()
	_noise = ImageTexture.create_from_image(img)
	bumps.convert(Image.FORMAT_RGBA8)
	bumps.bump_map_to_normal_map(3.0)
	bumps.generate_mipmaps()
	_ripples = ImageTexture.create_from_image(bumps)
	var bytes := PackedByteArray()
	for j in _nz:
		for i in _nx:
			var d := Map.water_distance(Map.MIN + Vector2(i, j) * CELL)
			_dist.append(d)
			bytes.append(int(clampf((d + 8.0) / 16.0, 0.0, 1.0) * 255.0))
	_shore = ImageTexture.create_from_image(Image.create_from_data(_nx, _nz, false, Image.FORMAT_L8, bytes))
	# Texel centres sit on the grid points, hence the half cell.
	_area = Vector4(Map.MIN.x - CELL * 0.5, Map.MIN.y - CELL * 0.5, _nx * CELL, _nz * CELL)


func _sky() -> void:
	var e := Environment.new()
	var sky := Sky.new()
	sky.sky_material = _shader(SKY)
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.76, 0.84)
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.88, 0.80, 0.70)
	e.fog_density = 0.0032
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 118, 0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.06
	add_child(sun)


func _ground() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var h := PackedFloat32Array()
	for j in _nz:
		for i in _nx:
			h.append(Map.ground(Map.MIN + Vector2(i, j) * CELL))
	for j in _nz:
		for i in _nx:
			var p: Vector2 = Map.MIN + Vector2(i, j) * CELL
			var dx := h[j * _nx + mini(i + 1, _nx - 1)] - h[j * _nx + maxi(i - 1, 0)]
			var dz := h[mini(j + 1, _nz - 1) * _nx + i] - h[maxi(j - 1, 0) * _nx + i]
			v.append(Vector3(p.x, h[j * _nx + i], p.y))
			n.append(Vector3(-dx, 2.0 * CELL, -dz).normalized())
			if i < _nx - 1 and j < _nz - 1:
				var a := j * _nx + i
				idx.append_array([a, a + 1, a + _nx, a + 1, a + _nx + 1, a + _nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := _shader(GROUND)
	add(self, mesh, m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Flat land around the map, so the horizon is closed.
	var mid: Vector2 = (Map.MIN + Map.MAX) * 0.5
	var size: Vector2 = Map.MAX - Map.MIN
	for s in [-1.0, 1.0]:
		add(self, box(1400, 1, 500), m, Vector3(mid.x, -0.12, mid.y + s * (size.y * 0.5 + 250)))
		add(self, box(500, 1, size.y), m, Vector3(mid.x + s * (size.x * 0.5 + 250), -0.12, mid.y))


func _water_surface() -> void:
	var pm := PlaneMesh.new()
	pm.size = Map.MAX - Map.MIN
	pm.subdivide_width = 70
	pm.subdivide_depth = 105
	_water = _shader(WATER)
	var mid: Vector2 = (Map.MIN + Map.MAX) * 0.5
	add(self, pm, _water, Vector3(mid.x, 0, mid.y)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wake := add(self, _wake, _shader(WAKE), Vector3.ZERO)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1000, 10, 1000))


# --- Plants ------------------------------------------------------------------

## One flat, tapering stem in segments, darker at the foot.
func _blade(st: SurfaceTool, foot: Vector3, lean: Vector3, h: float, w: float, turn: float, low: Color, high: Color, steps := 3) -> Vector3:
	var side := Vector3(cos(turn), 0, sin(turn)) * w * 0.5
	var nrm := Vector3(-sin(turn), 0.3, cos(turn)).normalized()
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var pa := foot + Vector3.UP * h * a + lean * a * a
		var pb := foot + Vector3.UP * h * b + lean * b * b
		var wa := side * (1.0 - a * 0.75)
		var wb := side * (1.0 - b * 0.75)
		for q in [[pa - wa, a], [pa + wa, a], [pb + wb, b], [pa - wa, a], [pb + wb, b], [pb - wb, b]]:
			st.set_color(low.lerp(high, q[1]))
			st.set_normal(nrm)
			st.add_vertex(q[0])
	return foot + Vector3.UP * h + lean


func _reed_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := randf() * TAU
		var foot := Vector3(cos(a), 0, sin(a)) * randf_range(0.05, 0.42)
		var lean := Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		var h := randf_range(1.7, 2.4)
		var turn := randf() * TAU
		var top := _blade(st, foot, lean, h, 0.05, turn, Color(0.10, 0.14, 0.04), Color(0.46, 0.40, 0.17))
		if i % 3 != 2:
			for k in 2:
				_blade(st, top - Vector3(0, 0.12, 0), lean * 0.5 + Vector3(0.12, -0.05, 0.05), 0.34, 0.075, turn + k * PI * 0.5, Color(0.20, 0.145, 0.10), Color(0.36, 0.29, 0.21), 1)
		var out := Vector3(cos(turn), 0, sin(turn)) * randf_range(0.35, 0.6)
		_blade(st, foot + Vector3.UP * h * randf_range(0.2, 0.5), out, h * 0.4, 0.07, turn + PI * 0.5, Color(0.16, 0.22, 0.06), Color(0.38, 0.42, 0.15), 2)
	return st.commit()


func _grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * randf_range(0.0, 0.35), dir * randf_range(0.05, 0.3), randf_range(0.25, 0.6), 0.06, randf() * TAU, Color(0.07, 0.12, 0.025), Color(0.30, 0.36, 0.10), 2)
	return st.commit()


func _plants() -> void:
	var reeds: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	for j in _nz - 1:
		for i in _nx - 1:
			var d := _dist[j * _nx + i]
			var p0: Vector2 = Map.MIN + Vector2(i, j) * CELL
			if d > -75.0 and d < 4.0:
				for k in 7:
					var p := p0 + Vector2(randf(), randf()) * CELL
					if Map.reeds(p, Map.water_distance(p)):
						var s := randf_range(0.75, 1.15)
						reeds.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(1, s, 1)), Vector3(p.x, -0.15, p.y)))
						if k > 3 and d < -3.0:
							break
			if d > 1.0 and d < 11.0 and absf(p0.y - Map.ROAD_Z) > 5.0:
				for k in 3:
					var p := p0 + Vector2(randf(), randf()) * CELL
					grass.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.4)), Vector3(p.x, Map.ground(p) - 0.03, p.y)))
	var rm := _shader(PLANT)
	var gm := _shader(PLANT)
	gm.set_shader_parameter("height", 0.6)
	gm.set_shader_parameter("push", 0.5)
	_plant_mats = [rm, gm]
	for i in 2:
		var half: Array[Transform3D] = []
		half.assign(reeds.filter(func(x): return int(absf(x.origin.x) * 100.0) % 2 == i))
		_scatter(_reed_mesh(), rm, half, 0.0, 105.0)
	_scatter(_grass_mesh(), gm, grass, 0.0, 48.0)


func _trees() -> void:
	var near: Array[Transform3D] = []
	var tries := 0
	while near.size() < 330 and tries < 9000:
		tries += 1
		var p := Vector2(randf_range(Map.MIN.x, Map.MAX.x), randf_range(Map.MIN.y, Map.MAX.y))
		var d := Map.water_distance(p)
		if d < 4.0 or absf(p.y - Map.ROAD_Z) < 11.0 or (d < 9.0 and randf() < 0.6):
			continue
		if Map.HOUSES.any(func(h): return p.distance_to(h) < 10.0):
			continue
		var s := randf_range(0.9, 1.5)
		near.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s * randf_range(0.95, 1.25), s)), Vector3(p.x, 0.35, p.y)))
	# A row along the road.
	for x in range(-180, 88, 13):
		var p := Vector2(x, Map.ROAD_Z - 11.0)
		if Map.water_distance(p) > 3.0:
			near.append(Transform3D(Basis(Vector3.UP, x).scaled(Vector3(1.2, 1.7, 1.2)), Vector3(p.x, 0.35, p.y)))
	var tree: Node3D = load("res://models/willow.glb").instantiate()
	for mi in tree.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.mesh.surface_get_material(k)
			if not m.albedo_texture:
				m.albedo_color = m.albedo_color.darkened(0.3)
				m.metallic_specular = 0.1
		_scatter(mi.mesh, null, near, 0.0, 95.0, true)
	tree.free()
	# Far away a rounded shape in the same colours is enough.
	var crown := SphereMesh.new()
	crown.radius = 1.55
	crown.height = 2.6
	crown.radial_segments = 9
	crown.rings = 5
	var up: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for x in near:
		up.append(x * Transform3D(Basis(), Vector3(0, 3.4, 0)))
		stems.append(x * Transform3D(Basis(), Vector3(0, 1.1, 0)))
	_scatter(crown, material(Color(0.36, 0.44, 0.21)), up, 95.0, 0.0)
	_scatter(cyl(0.33, 2.4), material(Color(0.33, 0.28, 0.21)), stems, 95.0, 0.0)


# --- Things ------------------------------------------------------------------

func _houses() -> void:
	var plank := material(Color(0.40, 0.31, 0.22))
	for i in Map.HOUSES.size():
		var h: Vector2 = Map.HOUSES[i]
		_model("house", Vector3(h.x, 0.32, h.y), (PI if i % 2 else 0.0) + 0.05 * sin(i * 2.0))
		var s := signf(h.x)
		for k in 9:
			add(self, box(0.86, 0.07, 1.5), plank, Vector3(s * (6.4 + k * 0.92), 0.5, h.y - 0.8), Vector3(0, 0, 0.01 * sin(k * 5.0)))
		for z in [-1.6, 0.0]:
			add(self, cyl(0.10, 2.6, 0.08), plank, Vector3(s * 6.2, 0.2, h.y + z))


func _obstacles() -> void:
	var drum := material(Color(0.12, 0.33, 0.58))
	for r in Map.RAMPS:
		var n := Node3D.new()
		n.position = Vector3(r.p.x, 0, r.p.y)
		n.rotation.y = atan2(-r.d.x, -r.d.y)
		add_child(n)
		# Upside down, bow in the water and stern on two drums: that is the ramp.
		var tilt := Node3D.new()
		tilt.position.y = r.h * 0.5 - 0.22
		tilt.rotation.x = atan2(r.h, r.l)
		n.add_child(tilt)
		var hull: Node3D = load("res://models/hull.glb").instantiate()
		hull.rotation.x = PI
		hull.scale = Vector3(1.55, 1.4, 1.42)
		tilt.add_child(hull)
		for x in [-0.75, 0.75]:
			add(n, cyl(0.34, 1.0), drum, Vector3(x, 0.35, -2.1))
	for l in Map.LOGS:
		_model("log", Vector3(l.x, 0, l.y))


func _gates() -> void:
	var g0: Vector2 = Map.GATES[0]
	var pole := material(Color(0.36, 0.27, 0.19))
	var tip := material(Color(0.95, 0.35, 0.12), 0.3)
	for side in [-1.0, 1.0]:
		for k in 6:
			var at := Vector3(g0.x + side * (4.4 + k * 0.22), 0.9, g0.y - k * 1.5)
			var rot := Vector3(0.05 * sin(k * 3.0), 0, -side * 0.06 + 0.05 * sin(k * 7.0))
			add(self, cyl(0.085, 3.6, 0.06), pole, at, rot)
			add(self, cyl(0.10, 0.3), tip, at + Vector3(side * 0.08, 1.55, 0), rot)
			if k > 0:
				# Slack net line between the poles.
				add(self, box(0.025, 0.025, 1.5), pole, at + Vector3(-side * 0.1, 0.1, 0.75))
	var buoy := SphereMesh.new()
	buoy.radius = 0.75
	buoy.height = 1.5
	for i in Map.GATES.size():
		var g: Vector2 = Map.GATES[i]
		var before: Vector2 = Map.GATES[(i - 1 + Map.GATES.size()) % Map.GATES.size()]
		var travel := (g - before).normalized() if i > 0 else Vector2(0, -1)
		var n := Node3D.new()
		n.position = Vector3(g.x, 0, g.y)
		n.rotation.y = atan2(-travel.x, -travel.y)
		add_child(n)
		for side in [-1.0, 1.0]:
			add(n, buoy, material(Color(1.0, 0.42, 0.06), 0.35), Vector3(side * 5.0, 0.35, 0))
			add(n, cyl(0.05, 3.2), material(Color(0.95, 0.95, 0.92)), Vector3(side * 5.0, 2.2, 0))
			add(n, box(0.9, 0.55, 0.03), material(Color(1.0, 0.42, 0.06), 0.35), Vector3(side * 5.0 + 0.45, 3.5, 0))
		n.visible = false
		gates.append(n)
