extends Node3D
## The rink of the ice club: in winter a flooded meadow beside the canal, with skaters, bulbs on poles and a stall.
## Jump on it with your boat and you slide: no grip, no brakes, and the skaters have to look out.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Winter = preload("res://scripts/winter.gd")
const Camping = preload("res://scripts/camping.gd")
## Per village: which points of the lap it may lie beside, and on which side of the canal.
const SPOTS := {"belt": [[83, -1.0], [81, -1.0], [89, -1.0]], "giethoorn": [[1114, -1.0], [14, -1.0], [74, 1.0]], "kalenberg": [[164, -1.0], [174, -1.0], [834, 1.0]], "zwartsluis": [[720, -1.0], [773, -1.0]]}
const HALF := Vector2(17.5, 9.5)
const TALK := ["Van het ijs af!", "Dat is geen schaats!", "Hé! Mijn koek!", "Hij heeft geen remmen!", "Rechts houden!", "Een boot! Op het ijs!"]
const COATS := [Color(0.78, 0.20, 0.14), Color(0.16, 0.36, 0.56), Color(0.90, 0.62, 0.14), Color(0.20, 0.42, 0.26), Color(0.52, 0.22, 0.42), Color(0.86, 0.42, 0.16), Color(0.82, 0.80, 0.74)]
## What they wear: everybody in long trousers and a woolly hat, or a cap.
const WARM := [["eyes", "beard", "crop", "muts", "sleeves", "cuffs", "fists", "trousers", "boots"], ["eyes", "long", "muts", "sleeves", "cuffs", "palms", "trousers", "boots"], ["eyes", "crop", "cap", "sleeves", "cuffs", "palms", "trousers", "boots"]]
const ICE := "
shader_type spatial;
varying vec2 at;
varying float edge;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = UV; edge = UV2.x; }
float cut(float v, float w) { float f = abs(fract(v) - 0.5); return 1.0 - smoothstep(w, w + fwidth(v) * 1.2, f); }
void fragment() {
	float big = n(at * 0.35) * 0.6 + n(at * 1.1 + 7.0) * 0.4;
	vec3 c = mix(vec3(0.10, 0.22, 0.29), vec3(0.26, 0.40, 0.47), smoothstep(0.25, 0.8, big));
	// Tracks of the skates: round and round, and some across.
	float far = clamp(1.0 - length(VERTEX) / 45.0, 0.0, 1.0);
	float wob = n(at * 0.22) * 1.6;
	float worn = smoothstep(0.35, 0.55, edge) * (1.0 - smoothstep(0.80, 0.95, edge));
	float tracks = cut(edge * 15.0 + wob, 0.02) * 0.7 + cut(edge * 23.0 - wob * 1.4 + 0.3, 0.015) * 0.5;
	tracks *= step(0.35, n(at * 0.5 + 3.0));
	tracks = tracks * (0.25 + worn) + cut(at.x * 0.23 + at.y * 0.61 + wob * 0.6, 0.006) * 0.4;
	c = mix(c, vec3(0.62, 0.70, 0.76), clamp(tracks, 0.0, 1.0) * far * 0.8 + worn * 0.14);
	c = mix(c, vec3(0.60, 0.65, 0.74), smoothstep(0.86, 1.0, edge));
	ALBEDO = c;
	ROUGHNESS = mix(0.10, 0.5, max(worn * 0.5, smoothstep(0.86, 1.0, edge)));
	SPECULAR = 0.6;
}
"
## Somebody had to jump aside for you.
signal dodged(at: Vector3)
## You came onto the ice.
signal entered
## A full turn on the ice.
signal turned

var mid := Vector2.INF
var skaters: Array = []      # {who, u, lane, speed, sort, down, slide, spin, aside}
var _d := Vector2.RIGHT
var _o := Vector2.DOWN
var _y := 0.4
var _built := false
var _on := false
var _round_ := 0.0
var _yaw := 0.0
var _bulbs: ShaderMaterial
## The point of the lap it lies beside.
var at := 0


func _init() -> void: Map.rink = {}


## Where it lies: the first spot without a house, a road or a tree in the way. The cows are in the shed in winter.
func _choose() -> void:
	for s in SPOTS.get(Map.place, []):
		var n := Map.route.size()
		var a: Vector2 = Map.route[s[0] % n]
		var d: Vector2 = (Map.route[(s[0] + 2) % n] - a).normalized() * s[1]
		var o := Vector2(-d.y, d.x)
		var q := a
		for k in 40:
			if Map.water_distance(q) >= 0.0: break
			q += o
		var c := q + o * (HALF.y + 2.0)
		if not _open(c, d): continue
		mid = c
		at = s[0]
		_d = d
		_o = o
		return


static func _open(c: Vector2, d: Vector2) -> bool:
	var o := Vector2(-d.y, d.x)
	for i in 9:
		for j in 6:
			var p := c + d * HALF.x * (i / 4.0 - 1.0) + o * (HALF.y + 4.0) * (j / 2.5 - 1.0) + o * 3.0
			if Map.water_distance(p) < 0.8 or Map.road_distance(p) < 1.0: return false
	for list in [Map.houses.map(func(h): return [Vector2(h[0], h[1]), maxf(h[3], h[4]) * 0.5 + 1.0]), Map.trees.map(func(t): return [Vector2(t[0], t[1]), 0.5])]:
		for t in list:
			var r: Vector2 = t[0] - c
			if absf(r.dot(d)) < HALF.x + t[1] and r.dot(o) > -HALF.y - t[1] and r.dot(o) < HALF.y + 5.0 + t[1]: return false
	return true


func show_up(yes: bool) -> void:
	if yes and not _built:
		_built = true
		_choose()
		if mid != Vector2.INF: _build()
	visible = yes and mid != Vector2.INF
	Map.rink = {"p": mid, "d": _d, "half": HALF, "y": _y} if visible else {}


func dark(yes: bool) -> void:
	if _bulbs: _bulbs.set_shader_parameter("power", 1.0 if yes else 0.35)


static func _round(a: float, k := 1.0) -> Vector2:
	# Between an oval and a rectangle.
	var c := cos(a)
	var s := sin(a)
	var r := pow(pow(absf(c), 3.0) + pow(absf(s), 3.0), -1.0 / 3.0)
	return Vector2(c, s) * r * HALF * k


func _build() -> void:
	_y = Map.ground(mid) + 0.05
	position = Vector3(mid.x, _y, mid.y)
	basis = Basis(Vector3(_d.x, 0, _d.y), Vector3.UP, Vector3(_o.x, 0, _o.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 48:
		var a := i * TAU / 48.0
		var b := (i + 1) * TAU / 48.0
		for k in 4:
			var q := [[a, k], [a, k + 1], [b, k + 1], [a, k], [b, k + 1], [b, k]]
			for v in q if k > 0 else q.slice(0, 3):
				var p := _round(v[0], v[1] / 4.0)
				st.set_uv(p)
				st.set_uv2(Vector2(v[1] / 4.0, 0))
				st.add_vertex(Vector3(p.x, 0, p.y))
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = ICE
	st.index()
	_piece(st.commit(), m, 260.0, false)
	_rim()
	_poles()
	_stall()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		var who := Person.new()
		add_child(who)
		var sort: String = ["swing", "back", "swing", "chair", "back", "swing", "sit"][i]
		who.wear("woman" if i % 2 else "skipper", {0: Traffic.SKINS[rng.randi() % Traffic.SKINS.size()], 1: COATS[i % COATS.size()], 2: Color(0.16, 0.19, 0.26) if i % 3 else Color(0.30, 0.24, 0.20), 3: Color(0.12, 0.11, 0.11), 4: Traffic.HAIRS[rng.randi() % Traffic.HAIRS.size()], 5: COATS[(i + 3) % COATS.size()], 6: COATS[(i + 3) % COATS.size()]}, false, WARM[i % 3])
		if sort == "chair":
			who.scale = Vector3.ONE * 0.72
			_chair(who)
		skaters.append({"who": who, "u": i * TAU / 6.0 + rng.randf_range(-0.3, 0.3), "lane": [0.80, 0.66, 0.74, 0.40, 0.58, 0.84, 0.15][i], "speed": [5.6, 4.0, 6.4, 1.3, 3.6, 5.0, 0.0][i], "sort": sort, "down": 0.0, "slide": Vector2.ZERO, "spin": 0.0, "aside": Vector2.ZERO, "phase": rng.randf() * TAU, "p": Vector2.ZERO})


func _piece(mesh: Mesh, m: Material, far: float, shade := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.visibility_range_end = far
	if not shade: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


static func _paint(rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	return m


## The snow they swept off it, in a low bank all round.
func _rim() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.80, 0.83, 0.89))
	var row := func(i: int) -> Array:
		var a := (i % 72) * TAU / 72.0
		var p := _round(a)
		var out := p.normalized()
		# Low where you come up out of the water.
		var low := 0.25 if p.y < -HALF.y * 0.7 and absf(p.x) < 10.0 else 1.0
		var high := (0.24 + 0.09 * sin(a * 17.0) + 0.06 * sin(a * 31.0 + 1.0)) * low
		var wide := 1.1 + 0.25 * sin(a * 23.0)
		return [Vector3(p.x, -0.02, p.y) - Vector3(out.x, 0, out.y) * 0.35, Vector3(p.x, high, p.y) + Vector3(out.x, 0, out.y) * wide * 0.25, Vector3(p.x, high * 0.7, p.y) + Vector3(out.x, 0, out.y) * wide * 0.6, Vector3(p.x, -0.45, p.y) + Vector3(out.x, 0, out.y) * (wide + 0.5)]
	st.set_smooth_group(1)
	for i in 72:
		var a: Array = row.call(i)
		var b: Array = row.call(i + 1)
		for k in 3:
			for v in [a[k], b[k + 1], b[k], a[k], a[k + 1], b[k + 1]]: st.add_vertex(v)
	st.generate_normals()
	var m := _paint()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.index()
	_piece(st.commit(), m, 260.0, false)


func _poles() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := []
	var tops := []
	# Open on the side of the water: a boat has to be able to get in.
	for i in 9:
		var a := lerpf(-0.12, PI + 0.12, i / 8.0)
		var p := _round(a, 1.10)
		tops.append(Vector3(p.x, 3.2, p.y))
		Camping._box(st, Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), Vector3(-0.06, -0.5, -0.06), Vector3(0.06, 3.25, 0.06), Color(0.36, 0.27, 0.19))
	var tint := [Color(1.0, 0.30, 0.20), Color(1.0, 0.80, 0.30), Color(0.35, 0.62, 1.0), Color(0.40, 0.92, 0.42)]
	var c := 0
	for i in 8:
		var a: Vector3 = tops[i]
		var b: Vector3 = tops[i + 1]
		var many := int(a.distance_to(b) / 0.9)
		var old := a
		for k in range(1, many + 1):
			var f := float(k) / many
			var p := a.lerp(b, f) - Vector3(0, 0.8 * 4.0 * f * (1.0 - f), 0)
			var way := (p - old).normalized()
			Camping._box(st, Transform3D(Basis(way.cross(Vector3.UP).normalized(), way, way.cross(Vector3.UP).cross(way).normalized()), old), Vector3(-0.012, 0, -0.012), Vector3(0.012, old.distance_to(p), 0.012), Color(0.08, 0.08, 0.08))
			if k < many: lit.append([p - Vector3(0, 0.08, 0), tint[c % 4]])
			c += 1
			old = p
	st.generate_normals()
	st.index()
	_piece(st.commit(), _paint(), 170.0)
	_bulbs = ShaderMaterial.new()
	_bulbs.shader = Shader.new()
	_bulbs.shader.code = Winter.BULBS
	var many_ := MultiMesh.new()
	many_.transform_format = MultiMesh.TRANSFORM_3D
	many_.use_custom_data = true
	many_.mesh = QuadMesh.new()
	many_.instance_count = lit.size()
	for i in lit.size():
		many_.set_instance_transform(i, Transform3D(Basis(), lit[i][0]))
		many_.set_instance_custom_data(i, Color(lit[i][1], 0.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = many_
	n.material_override = _bulbs
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 220.0
	add_child(n)


## Cake and something hot. The man in it has been sold out since 1987.
func _stall() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D(Basis.IDENTITY, Vector3(5.5, -0.05, HALF.y + 2.9))
	var wood := Color(0.44, 0.30, 0.19)
	var white := Color(0.93, 0.92, 0.88)
	Camping._box(st, t, Vector3(-1.9, -0.4, 1.0), Vector3(1.9, 2.5, 1.1), wood)
	for x in [-1.9, 1.8]: Camping._box(st, t, Vector3(x, -0.4, -0.9), Vector3(x + 0.1, 2.5, 1.0), wood)
	Camping._box(st, t, Vector3(-1.9, -0.4, -1.0), Vector3(1.9, 1.0, -0.88), wood.lightened(0.12))
	Camping._box(st, t, Vector3(-2.0, 1.0, -1.25), Vector3(2.0, 1.07, -0.75), Color(0.70, 0.54, 0.34))
	for k in 10:
		var x := -2.1 + k * 0.42
		Camping._box(st, Transform3D(t.basis * Basis(Vector3.RIGHT, 0.32), t * Vector3(0, 2.42, -1.0)), Vector3(x, 0, -0.75), Vector3(x + 0.42, 0.05, 0.05), Color(0.78, 0.16, 0.12) if k % 2 else white)
	Camping._box(st, t, Vector3(-2.1, 2.5, -1.0), Vector3(2.1, 2.62, 1.25), Color(0.95, 0.96, 1.0))
	Camping._box(st, t, Vector3(-1.75, 2.62, -1.04), Vector3(1.75, 3.24, -0.96), white)
	# A pan of pea soup, mugs and a tower of cake.
	Camping._box(st, t, Vector3(-1.2, 1.07, -1.15), Vector3(-0.72, 1.42, -0.80), Color(0.20, 0.34, 0.26))
	for k in 5: Camping._box(st, t, Vector3(-0.35 + k * 0.2, 1.07, -1.12), Vector3(-0.24 + k * 0.2, 1.20, -1.0), white if k % 2 else Color(0.78, 0.20, 0.14))
	for k in 4: Camping._box(st, t, Vector3(0.95 + 0.03 * k, 1.07 + 0.07 * k, -1.12), Vector3(1.45 - 0.03 * k, 1.13 + 0.07 * k, -0.86), Color(0.62, 0.38, 0.16) if k % 2 else Color(0.86, 0.66, 0.34))
	# The board of the club beside it, towards the water.
	var b := Transform3D(Basis.IDENTITY, Vector3(-6.0, 0, HALF.y + 2.0))
	for x in [-1.75, 1.75]: Camping._box(st, b, Vector3(x - 0.07, -0.5, -0.07), Vector3(x + 0.07, 2.7, 0.07), wood)
	Camping._box(st, b, Vector3(-2.0, 1.35, -0.12), Vector3(2.0, 2.6, -0.05), Color(0.13, 0.27, 0.46))
	Camping._box(st, b, Vector3(-2.05, 2.6, -0.16), Vector3(2.05, 2.72, 0.06), Color(0.95, 0.96, 1.0))
	st.generate_normals()
	st.index()
	_piece(st.commit(), _paint(), 230.0)
	for w in [["Koek en zopie", t * Vector3(0, 2.93, -1.06), 0.0098, Color(0.62, 0.10, 0.07), 46], ["IJsclub\nDe Gladde Bocht", b * Vector3(0, 1.98, -0.14), 0.0072, Color(0.96, 0.95, 0.88), 60]]:
		var word := Label3D.new()
		word.text = w[0]
		word.font_size = w[4]
		word.outline_size = 0
		word.outline_modulate = Color(0.96, 0.94, 0.88)
		word.pixel_size = w[2]
		word.modulate = w[3]
		word.position = w[1]
		word.rotation.y = PI
		word.line_spacing = -8
		word.visibility_range_end = 150.0
		add_child(word)
	var who := Person.new()
	add_child(who)
	who.wear("fisher", {1: Color(0.32, 0.40, 0.30), 2: Color(0.90, 0.88, 0.82)})
	who.position = t.origin + Vector3(0.1, 0, 0.1)
	who.visibility_range_end = 70.0
	who.snap({"hl": Vector3(-0.45, 1.12, -0.62), "hr": Vector3(0.40, 1.12, -0.62)})


## Holding on to a kitchen chair: how everybody here learnt it.
func _chair(who: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.78))
	var c := Color(0.62, 0.44, 0.26)
	for x in [-0.24, 0.24]:
		for z in [-0.24, 0.24]: Camping._box(st, t, Vector3(x - 0.03, 0, z - 0.03), Vector3(x + 0.03, 1.12 if z > 0.0 else 0.55, z + 0.03), c)
	Camping._box(st, t, Vector3(-0.29, 0.55, -0.29), Vector3(0.29, 0.61, 0.29), c)
	for y in [0.78, 1.0]: Camping._box(st, t, Vector3(-0.24, y, 0.22), Vector3(0.24, y + 0.10, 0.26), c)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = _paint()
	who.add_child(n)


## boat: yours. How far you are from the ice is not asked here: main does that with Map.icy.
func update(boat, t: float, dt: float) -> void:
	if not visible: return
	var gap := mid.distance_to(boat.pos)
	var near: bool = gap < 95.0
	for s in skaters: s.who.visible = near
	if _bulbs: _bulbs.set_shader_parameter("t", t)
	var icy: bool = boat.get("canal") == null and boat.on_land and Map.icy(boat.pos)
	if icy and not _on:
		entered.emit()
		_round_ = 0.0
	if icy:
		# All the way round without leaving the ice.
		_round_ += angle_difference(_yaw, boat.yaw)
		if absf(_round_) > TAU:
			_round_ = 0.0
			turned.emit()
	_yaw = boat.yaw
	_on = icy
	if not near: return
	var r: Vector2 = boat.pos - mid
	var me := Vector2(r.dot(_d), r.dot(_o))
	var go: Vector2 = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)) * boat.speed
	go = Vector2(go.dot(_d), go.dot(_o))
	for s in skaters: _skate(s, me, go, icy, t, dt)


func _skate(s: Dictionary, me: Vector2, go: Vector2, danger: bool, t: float, dt: float) -> void:
	var who: Person = s.who
	if s.down > 0.0:
		# Shoved along in front of the boat, never through it.
		var off: Vector2 = s.p - me
		if danger and off.length() < 2.6 and off != Vector2.ZERO: s.p = me + off.normalized() * 2.6
		_tumble(s, dt)
		return
	var at := _round(s.u, s.lane)
	var ahead := _round(s.u + 0.05, s.lane)
	s.u = fmod(s.u + s.speed * dt / maxf(at.distance_to(ahead) / 0.05, 1.0), TAU)
	at += s.aside
	var way := (ahead - _round(s.u - 0.02, s.lane)).normalized() if s.speed > 0.0 else Vector2(0, -1)
	var d := at - me
	var want := Vector2.ZERO
	if danger and d.length() < 7.5 and go.length() > 2.0:
		# Out of your line, to the side where they already are.
		var side := Vector2(-go.y, go.x).normalized()
		want = side * (signf(side.dot(d)) if side.dot(d) != 0.0 else 1.0) * (7.5 - d.length()) * (0.0 if s.sort in ["sit", "chair"] else 0.45)
		if d.length() < 2.3:
			s.down = 3.4
			s.slide = go.limit_length(7.0) * 0.7 + d.normalized() * 2.5
			s.spin = 7.0 * (1.0 if s.u > PI else -1.0)
			s.aside = Vector2.ZERO
			s.p = at
			dodged.emit(to_global(Vector3(at.x, 1.9, at.y)))
			return
	s.aside = (s.aside as Vector2).lerp(want, 1.0 - exp(-4.0 * dt))
	who.position = Vector3(at.x, 0, at.y)
	var yaw := atan2(-way.x, -way.y)
	var ph: float = t * (1.5 + 0.28 * s.speed) + s.phase
	var push := sin(ph)
	who.rotation = Vector3(0, yaw - 0.10 * push * signf(s.speed), 0)
	if s.sort == "sit":
		who.pose({"hip": Vector3(0, 0.14, 0), "turn": Vector3(0.25, 0, 0), "fl": Vector3(-0.22, 0.08, -0.78), "fr": Vector3(0.22, 0.08, -0.74), "knee": Vector3(0, 1, -0.2), "hl": Vector3(-0.34, 0.06, 0.28), "hr": Vector3(0.34, 0.06, 0.28) if fmod(t, 9.0) > 2.5 else Vector3(0.30, 1.25 + 0.08 * sin(t * 9.0), -0.1), "look": Vector3(0.1, 0.5 * sin(t * 0.6), 0)}, dt, 8.0)
		return
	# One leg glides, the other pushes away sideways; the body hangs over the gliding one.
	var l := maxf(0.0, push)
	var q := maxf(0.0, -push)
	var deep := 0.10 if s.sort == "chair" else 0.17
	var p := {"hip": Vector3(-0.10 * push, 0.95 - deep, 0.02), "bend": Vector3(-0.30 if s.sort != "chair" else -0.15, 0.10 * push, 0.0), "turn": Vector3(-0.12, 0, 0.10 * push),
		"fl": Vector3(-0.10 - 0.42 * q, 0.09 + 0.10 * q * q, 0.10 + 0.42 * q), "fr": Vector3(0.10 + 0.42 * l, 0.09 + 0.10 * l * l, 0.10 + 0.42 * l), "look": Vector3(0.15, 0, 0)}
	match s.sort:
		"swing":
			p.hl = Vector3(-0.30 - 0.18 * l, 0.98 + 0.12 * absf(push), -0.02 - 0.42 * push)
			p.hr = Vector3(0.30 + 0.18 * q, 0.98 + 0.12 * absf(push), -0.02 + 0.42 * push)
		"back":
			p.hl = Vector3(-0.05, 0.98, 0.24)
			p.hr = Vector3(0.05, 1.00, 0.26)
			p.elbow = Vector3(0, 0, 1)
		"chair":
			p.hl = Vector3(-0.22, 1.10, -0.54)
			p.hr = Vector3(0.22, 1.10, -0.54)
	who.pose(p, dt, 14.0)


## Flat on the back, turning round and round, and up again. Nobody ever gets hurt here.
func _tumble(s: Dictionary, dt: float) -> void:
	var who: Person = s.who
	s.down -= dt
	s.slide *= exp(-0.9 * dt)
	s.spin *= exp(-0.8 * dt)
	s.p += s.slide * dt
	# The bank of snow stops them.
	var in_ := pow(pow(absf(s.p.x / HALF.x), 3.0) + pow(absf(s.p.y / HALF.y), 3.0), 1.0 / 3.0)
	if in_ > 0.93:
		s.p *= 0.93 / in_
		s.slide *= -0.3
	who.position = Vector3(s.p.x, 0, s.p.y)
	who.rotation.y += s.spin * dt
	var kick := 0.18 * sin(s.down * 11.0)
	who.pose({"hip": Vector3(0, 0.15, 0), "turn": Vector3(1.35, 0, 0), "fl": Vector3(-0.24, 0.50 + kick, -0.66), "fr": Vector3(0.24, 0.50 - kick, -0.66), "hl": Vector3(-0.62, 0.30 - kick, 0.42), "hr": Vector3(0.62, 0.30 + kick, 0.42)}, dt, 12.0)
	if s.down <= 0.0:
		# Back to the lane from where they lie.
		s.u = fposmod(atan2(s.p.y / HALF.y, s.p.x / HALF.x), TAU)
		s.aside = s.p - _round(s.u, s.lane)
