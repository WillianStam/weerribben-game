extends RefCounted
## The campings: chalets where they really stand, with the roof colour of the aerial photo, a deck, a hedge and a chair. One mesh per tile.
const Map = preload("res://scripts/map.gd")
const TILE := 90.0
const WALLS := [Color(0.90, 0.88, 0.82), Color(0.82, 0.79, 0.68), Color(0.36, 0.45, 0.38), Color(0.55, 0.42, 0.29), Color(0.42, 0.47, 0.52), Color(0.80, 0.80, 0.80), Color(0.30, 0.27, 0.25)]
const CLOTH := [Color(0.86, 0.30, 0.22), Color(0.95, 0.78, 0.25), Color(0.22, 0.48, 0.66), Color(0.30, 0.58, 0.34)]


static func make(list: Array, parks: Array) -> Node3D:
	var all := Node3D.new()
	var tiles := {}
	for c in list:
		var key := Vector2i(floori(c[0] / TILE), floori(c[1] / TILE))
		if not tiles.has(key): tiles[key] = []
		tiles[key].append(c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(0.70, 0.69, 0.66)      # the sun is strong here: plain white would glare
	m.roughness = 0.9
	for key in tiles:
		var mid := Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE)
		for near in [true, false]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for c in tiles[key]: _chalet(st, c, mid, near)
			st.generate_normals()
			var n := MeshInstance3D.new()
			st.index()
			n.mesh = st.commit()
			n.material_override = m
			n.position = mid
			n.visibility_range_end = 190.0 if near else 480.0
			if near: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			all.add_child(n)
	for p in parks: _board(all, p)
	return all


## A box between two corners, in the space of t.
static func _box(st: SurfaceTool, t: Transform3D, a: Vector3, b: Vector3, c: Color) -> void:
	var p := []
	for i in 8: p.append(t * Vector3(b.x if i & 1 else a.x, b.y if i & 2 else a.y, b.z if i & 4 else a.z))
	st.set_color(c)
	for q in [[4, 6, 7, 5], [1, 3, 2, 0], [5, 7, 3, 1], [0, 2, 6, 4], [6, 2, 3, 7]]:
		_quad(st, p[q[0]], p[q[1]], p[q[2]], p[q[3]])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_smooth_group(-1)
		st.add_vertex(v)


static func _chalet(st: SurfaceTool, c: Array, mid: Vector3, near: bool) -> void:
	var p := Vector2(c[0], c[1])
	var w: float = c[3] * 0.5
	var l: float = c[4] * 0.5
	var pick := absi(int(p.x * 7.3) + int(p.y * 3.1))
	var t := Transform3D(Basis(Vector3.UP, c[2]), Vector3(p.x, maxf(Map.ground(p), 0.25), p.y) - mid)
	var wall: Color = WALLS[pick % WALLS.size()]
	var white := Color(0.93, 0.93, 0.90)
	var side := 1.0 if pick % 2 else -1.0
	if not near:
		_box(st, t, Vector3(-w, 0.30, -l), Vector3(w, 2.45, l), wall)
		_box(st, t, Vector3(-w + 0.12, -0.3, -l + 0.12), Vector3(w - 0.12, 0.30, l - 0.12), Color(0.30, 0.29, 0.28))
		# A low roof with a bit of overhang, in the colour the photo gives it.
		var roof := Color.html(c[5]).lerp(Color(0.40, 0.38, 0.36), 0.45)
		var o := 0.22
		var up := 0.45 if pick % 3 else 0.16
		var a := t * Vector3(-w - o, 2.40, -l - o)
		var b := t * Vector3(w + o, 2.40, -l - o)
		var e := t * Vector3(w + o, 2.40, l + o)
		var f := t * Vector3(-w - o, 2.40, l + o)
		var r0 := t * Vector3(0, 2.44 + up, -l - o)
		var r1 := t * Vector3(0, 2.44 + up, l + o)
		st.set_color(roof)
		_quad(st, a, r0, r1, f)
		_quad(st, r0, b, e, r1)
		st.set_color(white)
		for q in [[b, r0, a], [f, r1, e]]:
			for v in q:
				st.set_smooth_group(-1)
				st.add_vertex(v)
		return
	var glass := Color(0.20, 0.27, 0.32)
	for s in [-1.0, 1.0]:
		var x: float = s * w
		for k in (3 if l > 4.4 else 2):
			var z: float = -l + 1.35 + k * (2.0 * l - 2.7) / (2 if l > 4.4 else 1)
			var door: bool = s == side and k == 1
			var low := 0.36 if door else 1.05
			_box(st, t, Vector3(minf(x, x + s * 0.05), low, z - 0.62), Vector3(maxf(x, x + s * 0.05), 2.16, z + 0.62), white)
			_box(st, t, Vector3(minf(x, x + s * 0.07), low + 0.10, z - 0.52), Vector3(maxf(x, x + s * 0.07), 2.06, z + 0.52), glass)
	_box(st, t, Vector3(-0.8, 0.95, -l - 0.06), Vector3(0.8, 2.12, -l), white)
	_box(st, t, Vector3(-0.7, 1.05, -l - 0.08), Vector3(0.7, 2.02, -l), glass)
	# Out in front of the door: a deck, a rail, a parasol or a chair. What stands there is up to the owner.
	var d0 := side * w
	var d1 := side * (w + 1.9)
	if Map.water_distance(p + Vector2(cos(c[2]), -sin(c[2])) * d1) < 0.4: return
	var plank := Color(0.56, 0.44, 0.31) if pick % 3 else Color(0.46, 0.45, 0.43)
	_box(st, t, Vector3(minf(d0, d1), -0.2, -l * 0.55), Vector3(maxf(d0, d1), 0.32, l * 0.55), plank)
	for z in [-l * 0.55, l * 0.55]:
		_box(st, t, Vector3(minf(d0, d1), 0.98, z - 0.04), Vector3(maxf(d0, d1), 1.06, z + 0.04), white)
		_box(st, t, Vector3(d1 - 0.05, 0.3, z - 0.05), Vector3(d1 + 0.05, 1.06, z + 0.05), white)
	var cloth: Color = CLOTH[pick / 3 % CLOTH.size()]
	var mx := (d0 + d1) * 0.5
	if pick % 4 == 0:
		_box(st, t, Vector3(mx - 0.04, 0.3, -0.04 - l * 0.3), Vector3(mx + 0.04, 2.5, 0.04 - l * 0.3), white)
		var top := t * Vector3(mx, 2.75, -l * 0.3)
		for k in 8:
			st.set_color(cloth if k % 2 else white)
			for v in [top, t * Vector3(mx + 1.25 * sin(k * TAU / 8.0), 2.25, -l * 0.3 + 1.25 * cos(k * TAU / 8.0)), t * Vector3(mx + 1.25 * sin((k + 1) * TAU / 8.0), 2.25, -l * 0.3 + 1.25 * cos((k + 1) * TAU / 8.0))]:
				st.set_smooth_group(-1)
				st.add_vertex(v)
	else:
		for z in [-0.5, 0.5]:
			_box(st, t, Vector3(mx - 0.25, 0.62, z * l * 0.6 - 0.25), Vector3(mx + 0.25, 0.70, z * l * 0.6 + 0.25), cloth)
			_box(st, t, Vector3(mx - 0.25, 0.70, z * l * 0.6 + 0.20), Vector3(mx + 0.25, 1.20, z * l * 0.6 + 0.26), cloth)
			_box(st, t, Vector3(mx - 0.22, 0.32, z * l * 0.6 - 0.22), Vector3(mx + 0.22, 0.62, z * l * 0.6 + 0.22), Color(0.75, 0.75, 0.74))
	# Gas bottles at the back, and a hedge to the neighbours.
	if pick % 3 == 0: _box(st, t, Vector3(-side * w - 0.16, 0.0, l * 0.5), Vector3(-side * w + 0.16, 0.75, l * 0.5 + 0.34), Color(0.36, 0.52, 0.66))
	var green := Color(0.20, 0.33, 0.13).lerp(Color(0.30, 0.42, 0.18), (pick % 5) / 4.0)
	_box(st, t, Vector3(-w - 0.3, -0.2, l + 0.55), Vector3(w + 0.3, 1.0 + 0.1 * (pick % 4), l + 1.05), green)


## The name of the place, on a wooden board towards the water.
static func _board(all: Node3D, p: Array) -> void:
	var n := Node3D.new()
	var at := Vector2(p[1], p[2])
	n.position = Vector3(at.x, maxf(Map.ground(at), 0.2), at.y)
	n.rotation.y = p[3]
	all.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D.IDENTITY
	for x in [-1.9, 1.9]: _box(st, t, Vector3(x - 0.08, -0.4, -0.08), Vector3(x + 0.08, 2.7, 0.08), Color(0.36, 0.27, 0.19))
	_box(st, t, Vector3(-2.2, 1.5, -0.05), Vector3(2.2, 2.6, 0.05), Color(0.16, 0.34, 0.24))
	st.generate_normals()
	var b := MeshInstance3D.new()
	b.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	b.material_override = m
	b.visibility_range_end = 220.0
	n.add_child(b)
	for s in [0.0, PI]:
		var word := Label3D.new()
		word.text = "Camping\n" + p[0]
		word.font_size = 60
		word.outline_size = 0
		word.line_spacing = -14
		word.pixel_size = minf(0.0065, 3.9 / (maxi(8, str(p[0]).length()) * 34.0))
		word.modulate = Color(0.97, 0.94, 0.84)
		word.position = Vector3(0, 2.05, 0.07 if s == 0.0 else -0.07)
		word.rotation.y = s
		word.visibility_range_end = 150.0
		n.add_child(word)
