extends RefCounted
## Collects the shapes of a little drawing and hands them over as one. It knows the same draw_ words as a Control, so that
## the same drawing can go to either; every shape a Control draws by itself is a draw call, and an icon has up to eleven.
## Edges fade out over one pixel. For things that seldom change: the sums are done here.

const FADE := 1.0
var _p := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func flush(on: CanvasItem) -> void:
	if _i.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _i, _p, _c)
	_p = PackedVector2Array()
	_c = PackedColorArray()
	_i = PackedInt32Array()


func draw_colored_polygon(points: PackedVector2Array, colour: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(points)
	if tri.is_empty(): return
	var n := points.size()
	var area := 0.0
	for k in n: area += points[k].cross(points[(k + 1) % n])
	var out := 1.0 if area > 0.0 else -1.0
	var base := _p.size()
	for q in points:
		_p.append(q)
		_c.append(colour)
	for t in tri: _i.append(base + t)
	# A rim that fades to nothing.
	var none := Color(colour, 0.0)
	for k in n:
		var a := (points[k] - points[posmod(k - 1, n)]).normalized()
		var b := (points[(k + 1) % n] - points[k]).normalized()
		var side := Vector2(a.y + b.y, -a.x - b.x) * out
		side = side.normalized() if side.length_squared() > 0.0001 else Vector2(a.y, -a.x) * out
		_p.append(points[k] + side * FADE * minf(1.0 / maxf(absf(side.dot(Vector2(a.y, -a.x))), 0.35), 2.5))
		_c.append(none)
	for k in n:
		var m := (k + 1) % n
		_i.append_array([base + k, base + m, base + n + m, base + k, base + n + m, base + n + k])


func draw_circle(at: Vector2, r: float, colour: Color) -> void:
	var p := PackedVector2Array()
	var n := clampi(int(r * 1.6) + 10, 12, 40)
	for k in n: p.append(at + Vector2.from_angle(k * TAU / n) * r)
	draw_colored_polygon(p, colour)


func draw_rect(r: Rect2, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), colour)


## Only the plain plates of Look: one colour and round corners.
func draw_style_box(box: StyleBoxFlat, r: Rect2) -> void:
	var c := minf(float(box.corner_radius_top_left), minf(r.size.x, r.size.y) * 0.5 - 0.01)
	if c < 0.5: return draw_rect(r, box.bg_color)
	var p := PackedVector2Array()
	for q in 4:
		var at := [r.position + Vector2(c, c), Vector2(r.end.x - c, r.position.y + c), r.end - Vector2(c, c), Vector2(r.position.x + c, r.end.y - c)][q] as Vector2
		for k in 6: p.append(at + Vector2.from_angle(PI + q * PI * 0.5 + k * PI * 0.1) * c)
	draw_colored_polygon(p, box.bg_color)


func draw_line(a: Vector2, b: Vector2, colour: Color, wide: float, _soft := false) -> void:
	draw_polyline(PackedVector2Array([a, b]), colour, wide)


func draw_arc(at: Vector2, r: float, from: float, to: float, n: int, colour: Color, wide: float, _soft := false) -> void:
	var p := PackedVector2Array()
	for k in n: p.append(at + Vector2.from_angle(lerpf(from, to, float(k) / (n - 1))) * r)
	draw_polyline(p, colour, wide)


func draw_polyline(p: PackedVector2Array, colour: Color, wide: float, _soft := false) -> void:
	var n := p.size()
	if n < 2: return
	var none := Color(colour, 0.0)
	var closed := n > 3 and p[0].distance_squared_to(p[n - 1]) < 0.01
	var half := wide * 0.5
	var base := _p.size()
	for k in n:
		var a := (p[k] - p[k - 1]).normalized() if k > 0 else (p[0] - p[n - 2]).normalized() if closed else Vector2.ZERO
		var b := (p[k + 1] - p[k]).normalized() if k < n - 1 else (p[1] - p[0]).normalized() if closed else Vector2.ZERO
		if a == Vector2.ZERO: a = b
		if b == Vector2.ZERO: b = a
		var side := (a + b).orthogonal().normalized()
		var reach := minf(1.0 / maxf(absf(side.dot(b.orthogonal())), 0.35), 2.5)
		_p.append_array([p[k] + side * (half + FADE) * reach, p[k] + side * half * reach, p[k] - side * half * reach, p[k] - side * (half + FADE) * reach])
		_c.append_array([none, colour, colour, none])
	for k in n - 1:
		var q := base + k * 4
		for s in 3: _i.append_array([q + s, q + s + 1, q + s + 5, q + s, q + s + 5, q + s + 4])
