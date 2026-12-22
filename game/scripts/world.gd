extends Node3D
## Shows the real map: ground and water follow the camera and read their shape from the map image;
## plants appear around the boat, houses and trees are grouped in blocks.

const Map = preload("res://scripts/map.gd")
const PLANT_CHUNK := 28.0
const REED_VIEW := 105.0
const GRASS_VIEW := 46.0

const LOOKUP := "
uniform sampler2D tiles : filter_linear, repeat_disable;
uniform vec4 area;
uniform float t = 0.0;
vec4 tile(vec2 p) { return textureLod(tiles, (p - area.xy) / area.zw, 0.0); }
float metres(float v) { return (v * 255.0 - 128.0) / 8.0; }
float wave(vec2 p, float d) {
	float amp = 0.45 + 1.15 * clamp(-d / 16.0, 0.0, 1.0);
	return amp * (0.10 * sin(p.x * 0.35 + t * 1.3) + 0.08 * sin(p.y * 0.45 - t * 1.7 + p.x * 0.1));
}
float firm(vec4 q) { return 1.0 - smoothstep(0.03, 0.2, q.a); }
float ground(vec2 p) {
	vec4 q = tile(p);
	float d = metres(q.r);
	float soft = d < 0.0 ? max(-1.5, d * 0.75) : 0.38 * smoothstep(0.0, 3.5, d);
	// Behind a timber bank the land stays level up to the edge.
	float h = mix(soft, -1.3 + 1.68 * smoothstep(-1.0, -0.1, d), firm(q));
	return h + (d > 0.0 ? 0.22 * (1.0 - smoothstep(-0.5, 1.5, metres(q.g))) : 0.0);
}
"

const FLECKS := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
" + LOOKUP + "
uniform vec2 at;
uniform vec2 heading;
uniform float stretch = 0.0;
varying float white;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	// Bits of foam and duckweed that stay put in the water: they show how fast you go.
	float id = float(INSTANCE_ID);
	vec2 span = vec2(52.0);
	vec2 p = at + mod(vec2(hash(id), hash(id + 91.7)) * span - at, span) - span * 0.5;
	float d = metres(tile(p).r);
	float big = mix(0.03, 0.10, pow(hash(id + 17.3), 3.0)) * step(d, -0.35);
	big *= 1.0 - smoothstep(19.0, 26.0, length(p - at));
	vec2 side = vec2(-heading.y, heading.x);
	vec2 q = p + (side * VERTEX.x + heading * VERTEX.z * (1.0 + stretch)) * big;
	white = hash(id + 5.1);
	VERTEX = vec3(q.x, wave(p, d) + 0.05, q.y);
}
void fragment() {
	ALBEDO = mix(vec3(0.42, 0.50, 0.24), vec3(0.88, 0.93, 0.92), step(0.35, white));
	// Soft drops with thin tails, fainter the longer they are drawn out.
	float r = length(UV * 2.0 - 1.0);
	ALPHA = (1.0 - smoothstep(0.15, 1.0, r)) * mix(0.75, 0.42, clamp(stretch / 6.0, 0.0, 1.0));
}
"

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
" + LOOKUP + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = length(w.xz - CAMERA_POSITION_WORLD.xz);
	VERTEX.y += wave(w.xz, metres(tile(w.xz).r)) * (1.0 - smoothstep(70.0, 125.0, dist));
}
void fragment() {
	float far = clamp(-VERTEX.z / 90.0, 0.0, 1.0);
	float d = metres(tile(w.xz).r);
	float open = clamp(-d / 16.0, 0.0, 1.0);
	vec2 a = texture(ripples, w.xz * 0.045 + vec2(t * 0.011, t * 0.016)).xy - 0.5;
	vec2 b = texture(ripples, w.xz * 0.115 - vec2(t * 0.021, t * 0.010)).xy - 0.5;
	float rough = (0.5 + 0.4 * open) * (1.0 - far * 0.7);
	vec3 n = normalize(vec3((a.x + b.x * 0.7) * rough, 1.0, (a.y + b.y * 0.7) * rough));
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-view, n);
	float h = max(r.y, 0.0);
	vec3 sky = mix(vec3(0.95, 0.80, 0.62), vec3(0.50, 0.68, 0.80), smoothstep(0.0, 0.30, h));
	sky = mix(sky, vec3(0.22, 0.42, 0.62), smoothstep(0.25, 0.9, h));
	float fres = 0.04 + 0.80 * pow(1.0 - max(dot(view, n), 0.0), 4.0);
	float foam_n = texture(noise, w.xz * 0.35 + vec2(t * 0.03, 0.0)).r;
	// Peat water: dark and brownish in the ditches, bluer on the lake.
	vec3 deep = mix(vec3(0.050, 0.062, 0.040), vec3(0.030, 0.085, 0.090), open);
	deep = mix(deep, vec3(0.13, 0.11, 0.055), smoothstep(-1.8, 0.2, d));
	float foam = smoothstep(0.56, 0.72, foam_n + 0.05 * sin(t * 1.5 + d * 3.0)) * smoothstep(-0.6, 0.0, d) * 0.18;
	ALBEDO = mix(deep, vec3(0.80, 0.80, 0.72), foam);
	EMISSION = sky * fres * (1.0 - foam) * 0.85;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.16 + 0.25 * far;
	SPECULAR = 0.30;
}
"

const GROUND := "
shader_type spatial;
" + LOOKUP + "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D photo : source_color, filter_linear, repeat_disable;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = ground(w.xz);
	VERTEX.y += h;
	NORMAL = normalize(vec3(h - ground(w.xz + vec2(1.0, 0.0)), 1.0, h - ground(w.xz + vec2(0.0, 1.0))));
}
void fragment() {
	vec4 q = tile(w.xz);
	float d = metres(q.r);
	float road = metres(q.g);
	float big = texture(noise, w.xz * 0.013).r;
	float mid = texture(noise, w.xz * 0.11).r;
	float fine = texture(noise, w.xz * vec2(0.9, 0.55)).r;
	vec3 grass = mix(vec3(0.105, 0.195, 0.038), vec3(0.27, 0.32, 0.085), smoothstep(0.30, 0.70, big * 0.6 + mid * 0.4));
	grass = mix(grass, vec3(0.085, 0.085, 0.035), smoothstep(0.3, 0.8, q.b) * 0.8);
	// Large colour differences come from the aerial photo: mown reed land, meadows, gardens.
	vec3 seen = texture(photo, (w.xz - area.xy) / area.zw).rgb;
	grass = mix(grass, seen * vec3(0.95, 1.0, 0.72), 0.55);
	grass *= 0.62 + 0.76 * fine;
	vec3 mud = vec3(0.13, 0.092, 0.050) * (0.6 + 0.8 * fine);
	vec3 c = mix(mud, grass, smoothstep(0.2, 1.1, d + (mid - 0.5) * 1.2 + firm(q) * 1.9));
	vec3 asphalt = vec3(0.115, 0.113, 0.112) * (0.75 + 0.5 * fine);
	c = mix(c, vec3(0.27, 0.25, 0.20) * (0.7 + 0.6 * fine), (1.0 - smoothstep(0.1, 0.7, road)) * step(0.0, d));
	c = mix(c, asphalt, (1.0 - smoothstep(-0.35, -0.05, road + (mid - 0.5) * 0.3)) * step(0.0, d));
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

## Everything from village.bin. The alpha of the colour says which surface it is; uv is in metres.
const VILLAGE := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying flat int kind;
varying vec3 paint;
void vertex() {
	kind = int(COLOR.a * 12.75 + 0.5);
	paint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	vec2 f = max(fwidth(UV), vec2(0.0001));
	float soft = texture(noise, UV * 0.17).r;
	vec3 c = paint * (0.82 + 0.36 * soft);
	float rough = 0.9;
	float shine = 0.15;
	if (kind == 1) {
		// Brick courses, fading out where they get smaller than a pixel.
		vec2 b = vec2(UV.x / 0.30 + 0.5 * floor(UV.y / 0.11), UV.y / 0.11);
		vec2 g = step(vec2(0.07, 0.16), fract(b));
		float tone = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 437.5);
		float show = clamp(1.4 - f.y * 26.0, 0.0, 1.0);
		c *= mix(1.0, mix(1.35, 0.80 + 0.32 * tone, g.x * g.y), show);
	} else if (kind == 2) {
		float straw = texture(noise, UV * vec2(2.3, 0.22)).r;
		c = paint * (0.55 + 0.75 * straw) * (0.86 + 0.3 * soft);
		c = mix(c, vec3(0.10, 0.125, 0.035), smoothstep(0.58, 0.80, texture(noise, UV * 0.06 + 0.3).r) * 0.55);
	} else if (kind == 3) {
		float show = clamp(1.5 - f.y * 7.0, 0.0, 1.0);
		float row = fract(UV.y / 0.34);
		float wave = 0.5 + 0.5 * sin(UV.x * 25.0);
		c *= mix(1.0, (0.72 + 0.36 * smoothstep(0.0, 0.22, row)) * (0.82 + 0.26 * wave), show);
		rough = 0.7;
	} else if (kind == 4) {
		// White frame, a glazing bar in the middle and one above, sky in the glass.
		vec2 e = min(UV, 1.0 - UV);
		float bars = max(step(min(e.x, e.y), 0.075), max(step(abs(UV.x - 0.5), 0.028), step(abs(UV.y - 0.70), 0.028)));
		vec3 glass = mix(vec3(0.018, 0.028, 0.034), vec3(0.17, 0.23, 0.27), smoothstep(0.1, 1.0, UV.y * 0.8 + UV.x * 0.25));
		c = mix(glass, paint, bars);
		rough = mix(0.12, 0.7, bars);
		shine = mix(0.6, 0.2, bars);
	} else if (kind == 5) {
		vec2 e = min(UV, 1.0 - UV);
		float frame = step(min(e.x, 1.0 - UV.y), 0.09);
		float pane = step(0.62, UV.y) * step(0.24, e.x) * step(UV.y, 0.86);
		c = mix(mix(paint, vec3(0.03, 0.04, 0.045), pane), vec3(0.75, 0.74, 0.68), frame);
	} else if (kind == 6) {
		float show = clamp(1.4 - f.x * 8.0, 0.0, 1.0);
		float board = floor(UV.x / 0.2);
		c = paint * (0.75 + 0.5 * texture(noise, vec2(UV.x * 1.7, UV.y * 0.12)).r) * mix(1.0, (0.85 + 0.3 * fract(sin(board * 43.7) * 91.3)) * (0.55 + 0.45 * step(0.09, fract(UV.x / 0.2))), show);
	} else if (kind == 7) {
		float show = clamp(1.4 - f.y * 9.0, 0.0, 1.0);
		float board = floor(UV.y / 0.17);
		c = paint * (0.70 + 0.6 * texture(noise, vec2(UV.x * 0.3, UV.y * 1.9)).r) * mix(0.9, (0.85 + 0.28 * fract(sin(board * 43.7) * 91.3)) * (0.45 + 0.55 * step(0.10, fract(UV.y / 0.17))), show);
	} else if (kind == 8) {
		float show = clamp(1.4 - f.x * 8.0, 0.0, 1.0);
		c *= mix(1.0, 0.80 + 0.35 * (0.5 + 0.5 * sin(UV.x * 34.0)), show);
		rough = 0.6;
	} else if (kind == 9) {
		c = paint * (0.72 + 0.56 * texture(noise, UV * 0.8).r);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = shine;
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

const People = preload("res://scripts/people.gd")

var _noise: ImageTexture
var _ripples: ImageTexture
var _tiles: ImageTexture
var _area: Vector4
var _flecks: ShaderMaterial
var _water: ShaderMaterial
var _plant_mats: Array[ShaderMaterial] = []
var _wake := ArrayMesh.new()
var _rings: Array = []
var _reed_meshes: Array = []
var _grass: ArrayMesh
var _chunks := {}
var _buoys: Node3D
var people: People


func build() -> void:
	seed(7)
	Map.setup()
	_textures()
	_sky()
	_land_and_water()
	_plant_setup()
	_trees()
	_village()
	_obstacles()
	_gates()
	_build_flecks()


func _build_flecks() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	many.mesh = flat
	many.instance_count = 420
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_flecks = _shader(FLECKS)
	node.material_override = _flecks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 10, 6000))
	add_child(node)


## Fills in everything around a point at once; used at the start and after a jump to another place.
func arrive(p: Vector2) -> void:
	while _grow(p):
		pass
	people.arrive(p)


## Called every frame: moves water, plants and wake along with the boat.
func update(boat, trail: Array[Vector4], gate: int) -> void:
	_water.set_shader_parameter("t", boat.time)
	var way := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
	_flecks.set_shader_parameter("t", boat.time)
	_flecks.set_shader_parameter("at", boat.pos + way * 8.0)
	_flecks.set_shader_parameter("heading", way)
	_flecks.set_shader_parameter("stretch", minf(boat.speed, 34.0) * 0.22)
	for r in _rings:
		var step: float = r[1] * 2.0
		r[0].position.x = snappedf(boat.pos.x, step)
		r[0].position.z = snappedf(boat.pos.y, step)
	var track := PackedVector4Array()
	track.append(Vector4(boat.pos.x, boat.pos.y, 1.0 - smoothstep(0.9, 2.0, boat.y), 0))
	for i in range(1, 6):
		var j := i * 2
		var v := Vector4.ZERO
		if j < trail.size():
			v = Vector4(trail[j].x, trail[j].y, trail[j].w * clampf(1.0 - (boat.time - trail[j].z) / 1.6, 0.0, 1.0), 0)
		track.append(v)
	for m in _plant_mats:
		m.set_shader_parameter("t", boat.time)
		m.set_shader_parameter("track", track)
	people.update(boat.pos, boat.time, get_process_delta_time())
	_draw_wake(boat, trail)
	_grow(boat.pos)
	_buoys.visible = gate >= 0
	if gate >= 0:
		var g: Dictionary = Map.gates[gate]
		_buoys.position = Vector3(g.p.x, 0, g.p.y)
		_buoys.rotation.y = atan2(-g.d.x, -g.d.y)
		_buoys.get_child(0).position.x = -g.half
		_buoys.get_child(1).position.x = g.half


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
	m.set_shader_parameter("tiles", _tiles)
	m.set_shader_parameter("area", _area)
	return m


static func _meshes(file: String) -> Array:
	var n: Node3D = load("res://models/%s.glb" % file).instantiate()
	var out := []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.mesh)
	n.free()
	return out


func _multi(mesh: Mesh, m: Material, xf: Array, mid: Vector3, from: float, to: float, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i].translated(-mid))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = mid
	n.material_override = m
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Spreads copies over square blocks, so the camera only draws what is near.
func _scatter(meshes: Array, m: Material, xf: Array, block: float, from: float, to: float, shadow := false) -> void:
	var blocks := {}
	for x in xf:
		var key := Vector2i(floori(x.origin.x / block), floori(x.origin.z / block))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(x)
	for key in blocks:
		for mesh in meshes:
			_multi(mesh, m, blocks[key], Vector3((key.x + 0.5) * block, 0, (key.y + 0.5) * block), from, to, shadow)


## One mesh out of many coloured boxes: [centre, size, colour, basis].
static func _boxes(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in list:
		var h: Vector3 = b[1] * 0.5
		var turn: Basis = b[3] if b.size() > 3 else Basis()
		for ax in 3:
			for s in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[ax] = s
				var u := Vector3.ZERO
				u[(ax + 1) % 3] = 1.0
				var v := n.cross(u)
				for c in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
					st.set_color(b[2])
					st.set_normal(turn * n)
					st.add_vertex(b[0] + turn * ((n + u * c[0] + v * c[1]) * h))
	return st.commit()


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
	_tiles = ImageTexture.create_from_image(Map.image)
	# Texel centres sit on the grid points, hence the half cell.
	_area = Vector4(Map.origin.x - Map.cell * 0.5, Map.origin.y - Map.cell * 0.5, Map.nx * Map.cell, Map.nz * Map.cell)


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


## Square ring of cells around the centre. The hole is a bit too small, so rings overlap.
static func _ring(step: float, half: int, hole: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var w := half * 2 + 1
	for j in w:
		for i in w:
			v.append(Vector3((i - half) * step, 0, (j - half) * step))
			n.append(Vector3.UP)
	for j in half * 2:
		for i in half * 2:
			if mini(i, j) >= half - hole and maxi(i, j) < half + hole:
				continue
			var a := j * w + i
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _land_and_water() -> void:
	var gm := _shader(GROUND)
	gm.set_shader_parameter("photo", load("res://map/ground.jpg"))
	_water = _shader(WATER)
	var land := [[1.0, 36, 0], [3.0, 36, 10], [9.0, 34, 10], [36.0, 34, 7]]
	var lake := [[2.5, 26, 0], [7.5, 24, 7], [60.0, 21, 2]]
	for i in land.size():
		_add_ring(_ring(land[i][0], land[i][1], land[i][2]), gm, land[i][0], -0.03 * i)
	for i in lake.size():
		_add_ring(_ring(lake[i][0], lake[i][1], lake[i][2]), _water, lake[i][0], -0.02 * i)
	var wake := add(self, _wake, _shader(WAKE), Vector3.ZERO)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 10, 6000))


func _add_ring(mesh: ArrayMesh, m: Material, step: float, y: float) -> void:
	var n := add(self, mesh, m, Vector3(0, y, 0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 4.0
	_rings.append([n, step])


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


func _plant_setup() -> void:
	var rm := _shader(PLANT)
	var gm := _shader(PLANT)
	gm.set_shader_parameter("height", 0.6)
	gm.set_shader_parameter("push", 0.5)
	_plant_mats = [rm, gm]
	_reed_meshes = [_reed_mesh(), _reed_mesh(), _reed_mesh()]
	_grass = _grass_mesh()


## Adds the nearest missing block of plants and drops blocks far behind. True when it added one.
func _grow(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / PLANT_CHUNK), floori(p.y / PLANT_CHUNK))
	var best := Vector2i.ZERO
	var len := INF
	for j in range(c.y - 4, c.y + 5):
		for i in range(c.x - 4, c.x + 5):
			var key := Vector2i(i, j)
			var d := ((Vector2(key) + Vector2(0.5, 0.5)) * PLANT_CHUNK - p).length()
			for kind in 2:
				if d < (REED_VIEW + 14.0 if kind == 0 else GRASS_VIEW + 22.0) and d < len and not _chunks.has([key, kind]):
					len = d
					best = key
	for k in _chunks.keys():
		if maxi(absi(k[0].x - c.x), absi(k[0].y - c.y)) > (6 if k[1] == 0 else 4):
			if _chunks[k]:
				_chunks[k].queue_free()
			_chunks.erase(k)
	if len == INF:
		return false
	for kind in 2:
		if not _chunks.has([best, kind]) and (kind == 0 or len < GRASS_VIEW + 22.0):
			_chunks[[best, kind]] = _plant_block(best, kind)
	return true


func _plant_block(key: Vector2i, kind: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, kind])
	var corner := Vector2(key) * PLANT_CHUNK
	var xf: Array = []
	var cells := int(PLANT_CHUNK / 2.0)
	for j in cells:
		for i in cells:
			var q := corner + Vector2(i, j) * 2.0
			var mid := q + Vector2.ONE
			if kind == 0:
				if Map._sample(mid, 3) < 83.0:
					continue
				var open := Map.water_distance(mid) < -3.5
				for k in 3 if open else 6:
					var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
					if Map.reeds(p):
						var s := rng.randf_range(0.75, 1.15)
						xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.15, s, 1.15)), Vector3(p.x, minf(Map.ground(p), -0.1) if Map.water_distance(p) < 0.0 else Map.ground(p) - 0.05, p.y)))
						xf[-1].origin.y = maxf(xf[-1].origin.y, -0.15)
			else:
				var d := Map.water_distance(mid)
				if d < 0.8 or d > 12.0 or Map.road_distance(mid) < 1.2:
					continue
				# Mown lawn behind the timber banks, rough grass elsewhere.
				var lawn := Map._sample(mid, 3) < 30.0
				for k in 1 if lawn else 3:
					var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
					xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4) * (0.45 if lawn else 1.0)), Vector3(p.x, (0.35 if lawn else Map.ground(p)) - 0.03, p.y)))
	if xf.is_empty():
		return null
	var at := Vector3(corner.x + PLANT_CHUNK * 0.5, 0, corner.y + PLANT_CHUNK * 0.5)
	return _multi(_reed_meshes[absi(key.x + key.y * 2) % 3] if kind == 0 else _grass, _plant_mats[kind], xf, at, 0.0, REED_VIEW if kind == 0 else GRASS_VIEW, false)


func _trees() -> void:
	var woods: Array = []
	var willows: Array = []
	# Real trees with their real height, found in the height map. Low and free-standing: pollard willow. Tall or in a wood: alder.
	for q in Map.village.trees:
		var p := Vector2(q[0], q[1])
		var wood: bool = q[2] > 9.0 or Map.forest(p) > 0.4
		var s := clampf(q[2] / (6.6 if wood else 4.6), 0.75, 2.1)
		var wide := pow(s, 0.8)
		(woods if wood else willows).append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(wide, s, wide)), Vector3(p.x, 0.3, p.y)))
	for file in ["willow", "alder"]:
		var list: Array = willows if file == "willow" else woods
		var meshes := _meshes(file)
		for mesh in meshes:
			for k in mesh.get_surface_count():
				var m: BaseMaterial3D = mesh.surface_get_material(k)
				if not m.albedo_texture:
					m.albedo_color = m.albedo_color.darkened(0.3)
					m.metallic_specular = 0.1
		_scatter(meshes, null, list, 56.0, 0.0, 80.0, true)
		# Far away a rounded shape in the same colours is enough.
		var crown := SphereMesh.new()
		crown.radius = 1.55 if file == "willow" else 1.9
		crown.height = 2.6 if file == "willow" else 5.4
		crown.radial_segments = 7
		crown.rings = 4
		var up := list.map(func(t): return t * Transform3D(Basis(), Vector3(0, 3.4 if file == "willow" else 3.8, 0)))
		_scatter([crown], material(Color(0.33, 0.41, 0.20) if file == "willow" else Color(0.19, 0.28, 0.13)), up, 112.0, 80.0, 650.0)
		if file == "willow":
			var stem := cyl(0.33, 2.4)
			stem.radial_segments = 5
			_scatter([stem], material(Color(0.33, 0.28, 0.21)), list.map(func(t): return t * Transform3D(Basis(), Vector3(0, 1.1, 0))), 112.0, 80.0, 350.0)


# --- Things ------------------------------------------------------------------

## Houses, bridges, jetties and paths come ready-made from mapdata/village.py, in blocks of 90 m.
func _village() -> void:
	var j := Map.village
	var raw := FileAccess.get_file_as_bytes("res://map/village.bin").decompress(int(j.size), FileAccess.COMPRESSION_DEFLATE)
	var m := _shader(VILLAGE)
	var loose := {}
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
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if h[0] == "big" or h[0] == "small":
			var node := add(self, mesh, m, Vector3(h[1], 0, h[2]))
			if h[0] == "small":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 520.0 if h[0] == "big" else 170.0
		else:
			loose[h[0]] = mesh
	var bank: Array = j.bank.map(func(b): return Transform3D(Basis(Vector3.UP, b[2]).scaled_local(Vector3(b[3] * 1.04, 1, 1)), Vector3(b[0], 0, b[1])))
	_scatter([loose.bank], m, bank, 42.0, 0.0, 105.0)
	_scatter([loose.bank_far], m, bank, 84.0, 105.0, 420.0)
	for k in 3:
		var boats: Array = j.moored.filter(func(b): return int(b[3]) == k).map(func(b): return Transform3D(Basis(Vector3.UP, b[2]), Vector3(b[0], 0, b[1])))
		_scatter([loose["moored%d" % k]], m, boats, 84.0, 0.0, 260.0, true)
	people = People.new()
	add_child(people)
	people.setup(j, loose)
	# Only needed while building.
	for k in ["bank", "edges", "nodes", "meshes", "blocks", "trees"]:
		j.erase(k)


func _obstacles() -> void:
	var drum := material(Color(0.12, 0.33, 0.58))
	for r in Map.ramps:
		var n := Node3D.new()
		n.position = Vector3(r.p.x, 0, r.p.y)
		n.rotation.y = atan2(-r.d.x, -r.d.y)
		add_child(n)
		# Upside down, bow in the water and stern on two drums: that is the ramp.
		var tilt := Node3D.new()
		tilt.position.y = Map.RAMP.h * 0.5 - 0.22
		tilt.rotation.x = atan2(Map.RAMP.h, Map.RAMP.l)
		n.add_child(tilt)
		var hull: Node3D = load("res://models/hull.glb").instantiate()
		hull.rotation.x = PI
		hull.scale = Vector3(1.55, 1.4, 1.42)
		tilt.add_child(hull)
		for x in [-0.75, 0.75]:
			add(n, cyl(0.34, 1.0), drum, Vector3(x, 0.35, -2.1))
	for l in Map.logs:
		var n: Node3D = load("res://models/log.glb").instantiate()
		n.position = Vector3(l[0], 0, l[1])
		n.rotation.y = l[2]
		n.scale.x = l[3] * 2.0 / 16.5
		add_child(n)


func _gates() -> void:
	var g: Dictionary = Map.gates[0]
	var pole := material(Color(0.36, 0.27, 0.19))
	var tip := material(Color(0.95, 0.35, 0.12), 0.3)
	var start := Node3D.new()
	start.position = Vector3(g.p.x, 0, g.p.y)
	start.rotation.y = atan2(-g.d.x, -g.d.y)
	add_child(start)
	for side in [-1.0, 1.0]:
		for k in 6:
			var at := Vector3(side * (g.half + k * 0.22), 0.9, -k * 1.5)
			var rot := Vector3(0.05 * sin(k * 3.0), 0, -side * 0.06 + 0.05 * sin(k * 7.0))
			add(start, cyl(0.085, 3.6, 0.06), pole, at, rot)
			add(start, cyl(0.10, 0.3), tip, at + Vector3(side * 0.08, 1.55, 0), rot)
			if k > 0:
				add(start, box(0.025, 0.025, 1.5), pole, at + Vector3(-side * 0.1, 0.1, 0.75))
	_buoys = Node3D.new()
	add_child(_buoys)
	var orange := material(Color(1.0, 0.42, 0.06), 0.35)
	var ball := SphereMesh.new()
	ball.radius = 0.6
	ball.height = 1.2
	for side in 2:
		var n := Node3D.new()
		_buoys.add_child(n)
		add(n, ball, orange, Vector3(0, 0.3, 0))
		add(n, cyl(0.05, 3.0), material(Color(0.95, 0.95, 0.92)), Vector3(0, 2.0, 0))
		add(n, box(0.9, 0.55, 0.03), orange, Vector3(0.45, 3.2, 0))
