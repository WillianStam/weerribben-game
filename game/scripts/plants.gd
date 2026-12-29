extends Node3D
## Reed, grass, flowers and water lilies. They come up in blocks around you; far away a block is drawn with fewer, wider stems.

const Map = preload("res://scripts/map.gd")
const CHUNK := 28.0
enum {REED, GRASS, FLORA, LILY}
## How far each sort is drawn.
const VIEW := [108.0, 44.0, 58.0, 62.0]
const REED_NEAR := 40.0
## Up to here a plume has all its wisps; further on a third of them, three times as wide: the same reed to the eye.
## Counted from the middle of a quarter of a block, and its corner is 10 m away from that.
const REED_FINE := 17.0
const GRASS_FINE := 24.0

## Sway in the wind, and are pushed aside by the boat and its recent track. Colour alpha 1 = petals: those keep their colour.
const Lamp = preload("res://scripts/vaarlicht.gd")
const PLANT := "
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
" + Lamp.BEAM + "
global uniform float snow;
global uniform float wet;
global uniform float fall;
global uniform float bloom;
uniform float t = 0.0;
uniform vec4 track[6];
uniform float height = 2.4;
uniform float push = 1.0;
uniform vec4 rink = vec4(0.0);   // where the ice of the rink lies: middle and long side; nothing grows through it
uniform vec3 young : source_color = vec3(0.80, 1.0, 0.62);
uniform vec3 ripe : source_color = vec3(1.0, 0.93, 0.74);
varying vec3 tint;
varying float shone;
varying float cold;
varying float foot;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	foot = VERTEX.y;
	float h = clamp((VERTEX.y - root.y) / height, 0.0, 1.2);
	// Waves of wind run over the reed.
	float gust = sin(t * 1.3 + root.x * 0.16 + root.z * 0.11) * 0.6 + sin(t * 2.9 + root.x * 0.7 + root.z * 0.5) * 0.25;
	gust = mix(gust, 1.6 + 1.1 * sin(t * 2.6 + root.x * 0.16 + root.z * 0.11) + 0.5 * sin(t * 5.3 + root.x * 0.7), wet);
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
	// What stands right in front of the camera ducks, or one leaf is as big as the boat behind it.
	VERTEX.y = mix(root.y, VERTEX.y, mix(0.30, 1.0, smoothstep(1.4, 4.2, distance(root.xz, CAMERA_POSITION_WORLD.xz))));
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
	// Patches of fresh and of golden stems, and every tuft a little different.
	float patch_ = 0.5 + 0.3 * sin(root.x * 0.071 + 1.3 * sin(root.z * 0.043)) + 0.3 * sin(root.z * 0.093 + root.x * 0.031);
	float own = fract(sin(dot(floor(root.xz * 8.0), vec2(12.99, 78.23))) * 437.5);
	tint = mix(young, ripe, clamp(patch_ * 0.7 + own * 0.4, 0.0, 1.0)) * (0.80 + 0.38 * own) * (1.0 + 0.10 * gust * h);
	tint = mix(tint, vec3(1.0), COLOR.a);
	shone = beam_on(VERTEX);
	cold = snow * smoothstep(0.30, 1.0, h + 0.35 * own) * 0.85;
	if (dot(rink.zw, rink.zw) > 0.5) {
		vec2 r = root.xz - rink.xy;
		vec2 q = abs(vec2(dot(r, rink.zw), r.x * rink.w - r.y * rink.z)) / vec2(18.6, 10.6);
		if (q.x * q.x * q.x + q.y * q.y * q.y < 1.0) VERTEX = root;
	}
}
void fragment() {
	// In winter the stems are straw, with snow on the plumes.
	vec3 c = COLOR.rgb * tint;
	c = mix(c, vec3(dot(c, vec3(0.5, 0.6, 0.1))) * vec3(1.12, 0.92, 0.66), snow * 0.75);
	c = mix(c, vec3(dot(c, vec3(0.5, 0.55, 0.1))) * vec3(1.42, 1.0, 0.44), fall * 0.6);
	if (bloom > 0.0) {
		// Spring: last year's straw with new green between it, and marsh marigolds where the purple flowers will be.
		c = mix(c, tint.r > 0.98 * tint.g ? vec3(dot(c, vec3(0.5, 0.55, 0.1))) * vec3(1.35, 1.12, 0.66) : c * vec3(1.05, 1.22, 0.80), bloom * 0.55);
		if (c.r > c.g * 1.25 && c.b > c.g) c = vec3(0.88, 0.62, 0.03) * (0.6 + c.r * 0.6);
	}
	// Wet and dark where it comes out of the water, with a last bit that is half under.
	float dry = smoothstep(0.0, 0.30, foot);
	c = mix(c * vec3(0.42, 0.50, 0.46) + vec3(0.006, 0.018, 0.016), c, dry);
	ALBEDO = mix(c, vec3(0.45, 0.48, 0.53), cold);
	EMISSION = ALBEDO * LAMP * shone * 2.4;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = ALBEDO * 0.55;
}
"

const LILY_SHADER := "
render_mode cull_disabled;
uniform vec4 track[6];
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dip = 0.0;
	for (int i = 0; i < 6; i++) dip = max(dip, smoothstep(2.6, 0.7, length(p.xz - track[i].xy)) * track[i].z);
	VERTEX.y += wave(p.xz, metres(tile(p.xz).r)) + 0.02 - dip * 0.35;
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a < 0.5) {
		float r = length(UV);
		float turn = atan(UV.y, UV.x);
		if (r > 0.97 + 0.025 * sin(turn * 7.0) || UV.x > 0.0 && abs(UV.y) < UV.x * 0.17) discard;
		// Veins from the stem to the edge, a lighter heart and a worn, reddish rim.
		float vein = smoothstep(0.80, 1.0, abs(cos(turn * 6.5))) * smoothstep(0.05, 0.3, r) * (1.0 - smoothstep(0.75, 0.95, r));
		c *= 0.88 + 0.30 * vein + 0.22 * smoothstep(0.35, 0.0, r) + 0.12 * r;
		c = mix(c, vec3(0.34, 0.24, 0.10), 0.55 * smoothstep(0.86, 0.98, r));
	}
	ALBEDO = c;
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
}
"

var mats: Array[ShaderMaterial] = []
var _meshes := {}
var _chunks := {}
var asleep := false
## Part of the stems that is drawn, and up to where reed gets separate stems: less on a slow phone.
var thick := 1.0
var near_ := REED_NEAR
var _line: PackedVector2Array


func setup(world) -> void:
	for i in 3:
		var m: ShaderMaterial = world._shader(PLANT)
		m.set_shader_parameter("height", [2.4, 0.6, 1.1][i])
		m.set_shader_parameter("push", [1.0, 0.5, 0.8][i])
		if i == GRASS:
			m.set_shader_parameter("young", Color(0.88, 1.0, 0.72))
			m.set_shader_parameter("ripe", Color(1.0, 0.98, 0.78))
		mats.append(m)
	mats.append(world._shader("shader_type spatial;" + world.LOOKUP + LILY_SHADER))
	_meshes = {
		"reed": [_reed(3), _reed(12), _reed(11)], "reed_mid": [_reed(3, true), _reed(12, true), _reed(11, true)], "reed_far": [_reed_far(), _reed_far()], "grass": [_grass(1), _grass(2), _grass(3)], "grass_mid": [_grass(1, true), _grass(2, true), _grass(3, true)], "lawn": [_lawn(), _lawn()],
		"flora": [_iris(), _loosestrife(), _cattail(), _parsley(), _buttercup()], "lily": [_lily(false), _lily(true)]}


func update(t: float, track: PackedVector4Array) -> void:
	for m in mats:
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("track", track)


func detail(level: int) -> void:
	thick = [1.0, 0.65, 0.42][level]
	near_ = [REED_NEAR, 26.0, 16.0][level]
	for c in _chunks.values():
		if not c: continue
		for n in c.get_children(): _thin(n)


func _thin(n: MultiMeshInstance3D) -> void:
	n.multimesh.visible_instance_count = ceili(n.multimesh.instance_count * thick)
	if not n.has_meta("reed"): return
	var r := _range(n.get_meta("reed"))
	n.visibility_range_begin = r.x
	n.visibility_range_end = r.y


## From where to where the three sorts of reed are drawn: 0 with every wisp, 1 the lighter one, 2 the wide stems far away.
func _range(sort: int) -> Vector2:
	var fine := minf(REED_FINE, near_)
	return [Vector2(0.0, fine), Vector2(fine, 0.0), Vector2(near_, VIEW[REED])][sort]


## Flowers and water lilies sleep under the snow.
func winter(white: float) -> void:
	asleep = white > 0.0
	for k in _chunks: _wake(k)


func _wake(k: Vector3i) -> void:
	if _chunks[k] and k.z >= FLORA: _chunks[k].visible = not asleep


# --- Meshes ------------------------------------------------------------------

func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## One flat stem or leaf that ends in a point, darker at the foot. slim: how wide the foot is, against the middle.
func _blade(st: SurfaceTool, foot: Vector3, lean: Vector3, h: float, w: float, turn: float, low: Color, high: Color, steps := 2, slim := 1.0) -> Vector3:
	var side := Vector3(cos(turn), 0, sin(turn)) * w * 0.5
	st.set_normal(Vector3(-sin(turn), 0.3, cos(turn)).normalized())
	var at := func(a: float) -> Vector3: return foot + Vector3.UP * h * a + lean * a * a
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var pa: Vector3 = at.call(a)
		var pb: Vector3 = at.call(b)
		var wa := side * (1.0 - a * a * 0.8) * lerpf(slim, 1.0, minf(a * 2.5, 1.0))
		var wb := side * (1.0 - b * b * 0.8) * lerpf(slim, 1.0, minf(b * 2.5, 1.0))
		var ca := low.lerp(high, a)
		var cb := low.lerp(high, b)
		var list := [[pa - wa, ca], [pa + wa, ca], [pb, cb]] if i == steps - 1 else [[pa - wa, ca], [pa + wa, ca], [pb + wb, cb], [pa - wa, ca], [pb + wb, cb], [pb - wb, cb]]
		for q in list:
			st.set_color(q[1])
			st.add_vertex(q[0])
	return at.call(1.0)


## Leaf shape that is widest in the middle: a plume, a petal.
func _petal(st: SurfaceTool, foot: Vector3, along: Vector3, side: Vector3, low: Color, high: Color) -> void:
	st.set_normal(along.cross(side).normalized())
	var mid := foot + along * 0.45
	for q in [[foot, low], [mid + side, high], [mid - side, high], [mid - side, high], [mid + side, high], [foot + along, high]]:
		st.set_color(q[1])
		st.add_vertex(q[0])


## The same number gives the same stems, light or not: nothing jumps where the one takes over from the other.
func _reed(which: int, light := false) -> ArrayMesh:
	var st := _start()
	var r := RandomNumberGenerator.new()
	r.seed = which * 101 + 7
	for i in 9:
		var a := r.randf() * TAU
		var foot := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.05, 0.50)
		var lean := Vector3(r.randf_range(-0.3, 0.3) + 0.1, 0, r.randf_range(-0.3, 0.3))
		var h := r.randf_range(1.5, 2.45)
		var turn := r.randf() * TAU
		var top := _blade(st, foot, lean, h, 0.045 if light else 0.034, turn, Color(0.13, 0.17, 0.05, 0), Color(0.42, 0.42, 0.16, 0), 1 if light else 2, 0.75)
		if h > 1.75:
			# Loose plume that hangs over with the wind.
			var tone := r.randf_range(0.8, 1.15)
			_plume(st, top - Vector3(0, 0.12, 0), Vector3(0.12 + lean.x * 0.4, 0.38, 0.05 + lean.z * 0.4), tone, r, light)
		for k in 2:
			var b := turn + PI * 0.5 + k * PI + r.randf_range(-0.5, 0.5)
			var out := Vector3(cos(b), -0.15, sin(b)) * r.randf_range(0.35, 0.6)
			var up := r.randf_range(0.2, 0.65)
			_blade(st, foot + Vector3.UP * h * up + lean * up * up, out, h * 0.26, 0.06, b + PI * 0.5, Color(0.17, 0.25, 0.06, 0), Color(0.38, 0.46, 0.15, 0), 1 if light else 2, 0.35)
	st.index()
	return st.commit()


## A plume: thin wisps all along the tip of the stem, that hang over to the side the wind blows to.
func _plume(st: SurfaceTool, foot: Vector3, along: Vector3, tone: float, r: RandomNumberGenerator, light := false) -> void:
	var wind := Vector3(along.x, 0, along.z).normalized()
	for k in 15:
		var a := k / 15.0
		var p := foot + along * a * 0.92 + wind * a * a * 0.07
		var b := k * 2.4 + tone * 9.0
		var out := (Vector3(cos(b), 0, sin(b)) * 0.55 + wind * 0.75) * lerpf(0.110, 0.045, a) * r.randf_range(0.6, 1.3)
		var tip := p + out + Vector3.UP * lerpf(0.11, 0.13, a) * r.randf_range(0.7, 1.2)
		var s := out.cross(Vector3.UP).normalized() * lerpf(0.0080, 0.0055, a) + Vector3.UP * 0.005
		var c := Color(0.27, 0.20, 0.15, 0).lerp(Color(0.47, 0.38, 0.28, 0), r.randf()) * tone
		if light:
			if k % 3 != 1: continue
			s *= 3.0
		st.set_normal((out + Vector3.UP * 0.05).normalized())
		for q in [[p - s, c * 0.7], [p + s, c * 0.8], [tip, c * 1.25]]:
			st.set_color(Color(q[1].r, q[1].g, q[1].b, 0))
			st.add_vertex(q[0])


func _reed_far() -> ArrayMesh:
	var st := _start()
	for i in 6:
		var a := i * 1.05 + randf() * 0.5
		var h := randf_range(1.6, 2.4)
		var top := _blade(st, Vector3(cos(a), 0, sin(a)) * randf_range(0.1, 0.5), Vector3(randf_range(-0.2, 0.3), 0, randf_range(-0.2, 0.2)), h, 0.15, a, Color(0.14, 0.19, 0.05, 0), Color(0.40, 0.42, 0.16, 0), 1)
		if i % 2 == 0:
			_petal(st, top - Vector3(0, 0.35, 0), Vector3(0.1, 0.5, 0.05), Vector3(cos(a), 0, sin(a)) * 0.08, Color(0.22, 0.18, 0.09, 0), Color(0.31, 0.25, 0.17, 0))
	st.index()
	return st.commit()


func _grass(which: int, light := false) -> ArrayMesh:
	var st := _start()
	var r := RandomNumberGenerator.new()
	r.seed = which * 57 + 3
	for i in 12:
		var a := i * 2.4 + r.randf()
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * r.randf_range(0.0, 0.45), dir * r.randf_range(0.05, 0.35), r.randf_range(0.22, 0.62), 0.055, r.randf() * TAU, Color(0.09, 0.15, 0.03, 0), Color(0.33, 0.42, 0.12, 0), 1 if light else 2)
	for i in 2:
		# Seed heads.
		var a := r.randf() * TAU
		var top := _blade(st, Vector3(cos(a), 0, sin(a)) * 0.25, Vector3(0.12, 0, 0.05), 0.72, 0.02, a, Color(0.16, 0.20, 0.06, 0), Color(0.42, 0.40, 0.20, 0), 1)
		_petal(st, top - Vector3(0, 0.1, 0), Vector3(0.05, 0.2, 0), Vector3(cos(a), 0, sin(a)) * 0.025, Color(0.42, 0.36, 0.22, 0), Color(0.50, 0.42, 0.28, 0))
	st.index()
	return st.commit()


## Short grass with daisies.
func _lawn() -> ArrayMesh:
	var st := _start()
	for i in 14:
		var a := i * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * 0.75 * sqrt((i + 0.5) / 14.0)
		_blade(st, foot, Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), randf_range(0.07, 0.15), 0.05, randf() * TAU, Color(0.13, 0.22, 0.045, 0), Color(0.30, 0.44, 0.11, 0), 1)
	for i in 3:
		var a := randf() * TAU
		var p := Vector3(cos(a) * randf_range(0.1, 0.7), 0.12, sin(a) * randf_range(0.1, 0.7))
		_flower(st, p, 0.032, 4, Color(0.74, 0.74, 0.68, 1), 0.1)
	st.index()
	return st.commit()


## Flat round flower: petals around a point.
func _flower(st: SurfaceTool, at: Vector3, r: float, n: int, c: Color, lift := 0.3) -> void:
	for k in n:
		var a := k * TAU / n
		var d := Vector3(cos(a), lift, sin(a)) * r
		_petal(st, at, d, Vector3(-sin(a), 0, cos(a)) * r * 0.45, c.darkened(0.2), c)


## Yellow iris: sword leaves and yellow flowers.
func _iris() -> ArrayMesh:
	var st := _start()
	for i in 11:
		var a := i * 2.4
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * randf_range(0.03, 0.22), dir * randf_range(0.08, 0.35), randf_range(0.6, 1.05), 0.085, a + PI * 0.5 + randf_range(-0.5, 0.5), Color(0.14, 0.24, 0.07, 0), Color(0.34, 0.50, 0.17, 0), 2)
	for i in 4:
		var a := i * 1.7
		var top := _blade(st, Vector3(cos(a), 0, sin(a)) * 0.1, Vector3(cos(a), 0, sin(a)) * 0.15, randf_range(0.8, 1.1), 0.03, a, Color(0.2, 0.32, 0.1, 0), Color(0.34, 0.48, 0.16, 0), 1)
		_flower(st, top, 0.12, 3, Color(0.98, 0.82, 0.10, 1), -0.3)
		_flower(st, top, 0.07, 3, Color(1.0, 0.88, 0.25, 1), 1.4)
	st.index()
	return st.commit()


## Purple loosestrife: tall purple spikes.
func _loosestrife() -> ArrayMesh:
	var st := _start()
	for i in 6:
		var a := i * 2.4
		var dir := Vector3(cos(a), 0, sin(a))
		var top := _blade(st, dir * 0.15, dir * randf_range(0.05, 0.25), randf_range(0.65, 0.95), 0.035, a, Color(0.22, 0.24, 0.08, 0), Color(0.36, 0.40, 0.16, 0), 1)
		# The spike is made of whorls, small towards the tip, some of them already over.
		var tall := randf_range(0.30, 0.46)
		for k in 6:
			var part := k / 6.0
			var b := a + k * 1.1
			var c := Color(0.30, 0.10, 0.27, 1).lerp(Color(0.40, 0.17, 0.38, 1), randf()) if randf() > 0.15 else Color(0.20, 0.15, 0.10, 1)
			for side in 2:
				var u := Vector3(cos(b + side * PI), 0.0, sin(b + side * PI))
				_petal(st, top + Vector3(dir.x * 0.1, 1.0, dir.z * 0.1) * tall * (part - 0.25), u * 0.066 * (1.0 - 0.72 * part) + Vector3(0, 0.055, 0), Vector3(-u.z, 0.3, u.x) * 0.034 * (1.0 - 0.5 * part), c.darkened(0.45), c)
		for k in 3:
			var b := a + k * 2.1
			_petal(st, dir * 0.15 + Vector3(0, 0.15 + 0.2 * k, 0), Vector3(cos(b) * 0.24, 0.14, sin(b) * 0.24), Vector3(-sin(b), 0, cos(b)) * 0.04, Color(0.17, 0.26, 0.08, 0), Color(0.32, 0.44, 0.16, 0))
	st.index()
	return st.commit()


## Cattail: brown cigars between long leaves.
func _cattail() -> ArrayMesh:
	var st := _start()
	for i in 10:
		var a := i * 2.4
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * randf_range(0.05, 0.3), dir * randf_range(0.1, 0.5), randf_range(1.2, 1.9), 0.06, a + PI * 0.5, Color(0.14, 0.21, 0.07, 0), Color(0.38, 0.48, 0.20, 0), 2)
	for i in 4:
		var a := i * 1.9
		var foot := Vector3(cos(a), 0, sin(a)) * 0.18
		var h := randf_range(1.35, 1.75)
		_blade(st, foot, Vector3(0.05, 0, 0), h + 0.28, 0.025, a, Color(0.25, 0.30, 0.12, 0), Color(0.42, 0.42, 0.20, 0), 1)
		for k in 4:
			var u := Vector3(cos(k * 1.571), 0, sin(k * 1.571)) * 0.032
			var v := Vector3(cos(k * 1.571 + 1.571), 0, sin(k * 1.571 + 1.571)) * 0.032
			st.set_normal((u + v).normalized())
			var b := foot + Vector3(0.03, h - 0.12, 0)
			# Round at both ends, and dark: a cigar, not a block.
			for ring in [[0.0, 0.35, 0.035, 1.0], [0.035, 1.0, 0.235, 1.0], [0.235, 1.0, 0.27, 0.35]]:
				var lo := b + Vector3(0, ring[0], 0)
				var hi := b + Vector3(0, ring[2], 0)
				for q in [lo + u * ring[1], lo + v * ring[1], hi + v * ring[3], lo + u * ring[1], hi + v * ring[3], hi + u * ring[3]]:
					st.set_color(Color(0.135, 0.062, 0.030, 1))
					st.add_vertex(q)
	st.index()
	return st.commit()


## White umbels of cow parsley and angelica.
func _parsley() -> ArrayMesh:
	var st := _start()
	for i in 6:
		var a := i * 2.4
		var dir := Vector3(cos(a), 0, sin(a))
		var top := _blade(st, dir * 0.12, dir * randf_range(0.1, 0.35), randf_range(0.55, 1.0), 0.03, a, Color(0.17, 0.25, 0.08, 0), Color(0.34, 0.44, 0.18, 0), 1)
		_flower(st, top, randf_range(0.07, 0.12), 6, Color(0.68, 0.69, 0.60, 1), 0.12)
		for k in 2:
			var b := a + 1.0 + k * 2.4
			_petal(st, dir * 0.12 + Vector3(0, 0.12, 0), Vector3(cos(b) * 0.34, 0.20, sin(b) * 0.34), Vector3(-sin(b), 0, cos(b)) * 0.10, Color(0.13, 0.22, 0.06, 0), Color(0.30, 0.42, 0.14, 0))
	st.index()
	return st.commit()


## Buttercups and red clover in the rough grass.
func _buttercup() -> ArrayMesh:
	var st := _start()
	for i in 12:
		var a := i * 2.4
		var r := 0.75 * sqrt((i + 0.5) / 12.0)
		var foot := Vector3(cos(a), 0, sin(a)) * r
		var top := _blade(st, foot, Vector3(0.05, 0, 0.02), randf_range(0.28, 0.55), 0.025, a, Color(0.13, 0.21, 0.05, 0), Color(0.30, 0.40, 0.13, 0), 1)
		_flower(st, top, 0.055, 4, Color(1.0, 0.82, 0.08, 1) if i % 4 != 3 else Color(0.80, 0.34, 0.48, 1), 0.5)
	st.index()
	return st.commit()


## Water lily and yellow pond lily: a raft of leaves with a few flowers.
func _lily(yellow: bool) -> ArrayMesh:
	var st := _start()
	for i in 9:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * 0.95 * sqrt((i + 0.3) / 9.0) + Vector3(0, 0.004 * i, 0)
		var r := randf_range(0.15, 0.25)
		var turn := randf() * TAU
		var c := Color(0.19, 0.33, 0.11).lerp(Color(0.36, 0.42, 0.15), randf())
		st.set_normal(Vector3.UP)
		c.a = 0.0      # a leaf: the shader cuts it round, with the notch where the stem joins
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var w: Vector2 = q.rotated(turn) * r
			st.set_color(c)
			st.set_uv(q)
			st.add_vertex(at + Vector3(w.x, 0, w.y))
	for i in 2:
		var at := Vector3(0.45 - i * 0.9, 0.05, 0.2 - i * 0.5)
		if yellow:
			_flower(st, at + Vector3(0, 0.08, 0), 0.08, 5, Color(0.98, 0.80, 0.10), 1.0)
		else:
			_flower(st, at, 0.15, 7, Color(0.95, 0.93, 0.90), 0.45)
			_flower(st, at, 0.10, 5, Color(0.98, 0.94, 0.86), 1.1)
	st.index()
	return st.commit()


# --- Blocks ------------------------------------------------------------------

## Adds the nearest missing block and drops blocks far behind. True when it added one.
var _full := Vector2.INF      # everything stood here already
func grow(p: Vector2) -> bool:
	var start := Time.get_ticks_usec()
	# Blocks where hardly anything stands go several to a picture.
	while _step(p, start):
		if Time.get_ticks_usec() - start > SHORT: return true
	return false


## One thing: a few rows, or putting a block down, or clearing away what is far behind.
func _step(p: Vector2, start: int) -> bool:
	if not _job.is_empty():
		if _job.j >= int(CHUNK / 2.0):
			_chunks[_job.key] = _finish(_job)
			_wake(_job.key)
			_job = {}
			_tidy = true
			return true
		_job.far = minf(_job.far, ((_job.corner as Vector2) + Vector2.ONE * CHUNK * 0.5).distance_to(p))
		_some(_job, start)
		return true
	if p.distance_squared_to(_full) < 9.0: return false
	if _tidy:
		_tidy = false
		var here := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
		for k in _chunks.keys():
			if maxi(absi(k.x - here.x), absi(k.y - here.y)) > (5 if k.z == REED else 4):
				if _chunks[k]: _chunks[k].queue_free()
				_chunks.erase(k)
		return true
	var c := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
	var best := Vector3i.ZERO
	var len := INF
	for j in range(c.y - 4, c.y + 5):
		for i in range(c.x - 4, c.x + 5):
			var d := ((Vector2(i, j) + Vector2(0.5, 0.5)) * CHUNK - p).length()
			for kind in 4:
				# Things close by go first, whatever their sort.
				if d < VIEW[kind] + 16.0 and d < len and not _chunks.has(Vector3i(i, j, kind)):
					len = d
					best = Vector3i(i, j, kind)
	if len == INF:
		_full = p
		return false
	_job = _open(best)
	_job.far = len
	_some(_job, start)
	return true


func _place(p: Vector2, y: float, wide: float, tall: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, tall, wide)), Vector3(p.x, y, p.y))


## The whole block at once.
func _block(key: Vector3i) -> Node3D:
	var job := _open(key)
	_rows(job, 999)
	return _finish(job)


## Row by row for as long as there is time in this picture: a phone would drop one for a whole block at once.
## The closer it is, the more haste; nearly under the bow it has to be there.
func _some(job: Dictionary, start: int) -> void:
	var haste: float = job.far / VIEW[job.key.z]
	var end := start + (LONG if haste > 0.9 else LONG * 2 if haste > 0.6 else 99000)
	while job.j < int(CHUNK / 2.0) and Time.get_ticks_usec() < end: _rows(job, 1)


var _job := {}
## Something was added: next picture the ones far behind can go.
var _tidy := false
## Microseconds per picture.
const SHORT := 700
const LONG := 1600


func _open(key: Vector3i) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var corner := Vector2(key.x, key.y) * CHUNK
	if key.z == LILY:
		_line = PackedVector2Array()
		for q in Map.route:
			if Rect2(corner, Vector2.ONE * CHUNK).grow(8.0).has_point(q): _line.append(q)
	# Which flowers stand here: each block has two sorts.
	return {"key": key, "rng": rng, "corner": corner, "sets": {}, "sorts": [rng.randi() % 5, rng.randi() % 5], "j": 0}


func _rows(job: Dictionary, n: int) -> void:
	var key: Vector3i = job.key
	var rng: RandomNumberGenerator = job.rng
	var corner: Vector2 = job.corner
	var sorts: Array = job.sorts
	var sets: Dictionary = job.sets
	var put := func(name: String, at: Transform3D) -> void:
		if not sets.has(name): sets[name] = []
		sets[name].append(at)
	var many := int(CHUNK / 2.0)
	var from: int = job.j
	job.j = mini(many, from + n)
	for j in range(from, job.j):
		for i in many:
			var q := corner + Vector2(i, j) * 2.0
			var mid := q + Vector2.ONE
			var d := Map.water_distance(mid)
			if Map.paved(mid): continue
			match key.z:
				REED:
					var stand := Map.cover(mid, 0)
					var belt := Map._sample(mid, 3) >= 83.0
					if belt:
						for k in 3 if d < -3.5 else 7:
							var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
							if Map.reeds(p):
								var y := maxf(minf(Map.ground(p), -0.1) if Map.water_distance(p) < 0.0 else Map.ground(p) - 0.05, -0.15)
								put.call("reed", _place(p, y, 1.15, rng.randf_range(0.72, 1.18), rng))
					elif stand > 0.5 and d > 1.2 and d < 26.0:
						for k in 4 if d < 7.0 else 2:
							var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
							put.call("reed", _place(p, Map.ground(p) - 0.05, 1.3, rng.randf_range(0.62, 1.0), rng))
				GRASS:
					if d < 0.5 or d > 14.0 or Map.road_distance(mid) < 1.2: continue
					# Mown lawn in the gardens and behind the timber banks, rough grass elsewhere.
					var lawn := Map._sample(mid, 3) < 30.0 or Map.cover(mid, 1) > 0.4
					for k in 1 if lawn else (4 if d < 5.0 else 2):
						var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
						if Map.water_distance(p) < 0.3: continue
						put.call("lawn" if lawn else "grass", _place(p, _top(p), rng.randf_range(0.9, 1.3), rng.randf_range(0.8, 1.3), rng))
				FLORA:
					if d < -1.4 or d > 9.0 or Map.road_distance(mid) < 1.4: continue
					var bank := Map._sample(mid, 3)
					if bank < 40.0 or Map.cover(mid, 1) > 0.4: continue
					for k in 2:
						if rng.randf() > (0.75 if d < 1.6 else 0.30): continue
						var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
						var w := Map.water_distance(p)
						var sort: int = sorts[k]
						# Cattail and iris want wet feet, the others stand on the land.
						if sort == 2 and (w > 0.4 or w < -1.3): sort = 4
						if sort == 0 and (w > 1.6 or w < -0.7): sort = 4
						if sort != 2 and sort != 0 and w < 0.35: continue
						if w > 2.5 and sort != 3: sort = 4
						put.call("flora%d" % sort, _place(p, maxf(Map.ground(p), -0.15) - 0.04, rng.randf_range(0.9, 1.25), rng.randf_range(0.75, 1.15), rng))
				LILY:
					if d > -0.9 or d < -5.0: continue
					var bank := Map._sample(mid, 3)
					if bank < 45.0 or bank > 140.0: continue
					# In patches, never on the line you sail.
					if sin(mid.x * 0.13 + 2.0 * sin(mid.y * 0.05)) + sin(mid.y * 0.17 + mid.x * 0.04) < 0.35: continue
					var p := q + Vector2(rng.randf(), rng.randf()) * 2.0
					var close := false
					for l in _line:
						if l.distance_squared_to(p) < 13.0: close = true
					if not close: put.call("lily%d" % (absi(key.x + key.y) % 2), _place(p, 0.0, rng.randf_range(0.8, 1.2), 1.0, rng))


func _finish(job: Dictionary) -> Node3D:
	var key: Vector3i = job.key
	var corner: Vector2 = job.corner
	var sets: Dictionary = job.sets
	if sets.is_empty():
		return null
	var out := Node3D.new()
	out.position = Vector3(corner.x + CHUNK * 0.5, 0, corner.y + CHUNK * 0.5)
	add_child(out)
	for name in sets:
		var pick := absi(key.x + key.y * 2)
		match name:
			"reed":
				var r := _range(2)
				var far := _multi(out, _meshes.reed_far[pick % 2], mats[REED], sets.reed, r.x, r.y)
				far.set_meta("reed", 2)
				# Close by in four quarters: what stands beside or behind you is not drawn, and only the nearest has every wisp.
				# They take over exactly when the block as a whole steps back (visibility_parent).
				var quarter := [[], [], [], []]
				for t in sets.reed: quarter[int(t.origin.x > out.position.x) + 2 * int(t.origin.z > out.position.z)].append(t)
				for q in quarter:
					if q.is_empty(): continue
					for sort in 2:
						r = _range(sort)
						var n := _multi(out, [_meshes.reed, _meshes.reed_mid][sort][pick % 3], mats[REED], q, r.x, r.y)
						n.set_meta("reed", sort)
						n.visibility_parent = n.get_path_to(far)
			"grass":
				# Further on a blade is straight.
				_multi(out, _meshes.grass[pick % 3], mats[GRASS], sets.grass, 0.0, GRASS_FINE)
				_multi(out, _meshes.grass_mid[pick % 3], mats[GRASS], sets.grass, GRASS_FINE, VIEW[GRASS])
			"lawn": _multi(out, _meshes.lawn[pick % 2], mats[GRASS], sets.lawn, 0.0, 32.0)
			_:
				var lily: bool = name.begins_with("lily")
				_multi(out, _meshes["lily" if lily else "flora"][int(name.right(1))], mats[LILY if lily else FLORA], sets[name], 0.0, VIEW[LILY if lily else FLORA])
	return out


## Height of the land as the ground shader draws it, also behind a timber bank.
func _top(p: Vector2) -> float:
	return (0.35 if Map._sample(p, 3) < 30.0 else Map.ground(p)) - 0.03


func _multi(parent: Node3D, mesh: Mesh, m: Material, xf: Array, from: float, to: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	# In any order, so that leaving out the last ones thins the whole patch.
	var step := 7919
	while xf.size() > 1 and step % xf.size() == 0: step += 2
	var common := func(a: int, b: int) -> int:
		while b:
			var c := a % b
			a = b
			b = c
		return a
	while xf.size() > 1 and common.call(step, xf.size()) != 1: step += 1
	for i in xf.size():
		mm.set_instance_transform(i, xf[(i * step) % xf.size()].translated(-parent.position))
	mm.visible_instance_count = ceili(xf.size() * thick)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n
