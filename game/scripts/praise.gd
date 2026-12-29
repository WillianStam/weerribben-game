extends Control
## Everything that jumps out at you while you sail: a banner with confetti when something went well, the edges of the
## screen in blue and red when they nearly have you, and the pin over the place where you have to go.

const Look = preload("res://scripts/look.gd")
const INK := Color(0.09, 0.13, 0.13)
const CREAM := Color(1.0, 0.96, 0.87)
const PAPER := [Color(1.0, 0.55, 0.13), Color(0.36, 0.78, 0.72), Color(1.0, 0.82, 0.30), Color(0.95, 0.35, 0.40), Color(0.55, 0.75, 1.0)]
const LONG := 1.9
var tall := false
## During a lesson the card is what counts.
var quiet := false
var danger := 0.0
## 1: something else needs the middle of the screen now, the banner fades out of the way.
var aside := 0.0
var caught := false
## {at: Vector2 on the screen, seen, way, far, text} or empty.
var pin := {}
var _title := ""
var _sub := ""
var _c := Color.WHITE
var _age := 99.0
var _bits: Array = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func praise(title: String, sub: String, c := Color(1.0, 0.55, 0.13), confetti := 46) -> void:
	if quiet: return
	_title = title
	_sub = sub
	_c = c
	_age = 0.0
	var mid := Vector2(size.x * 0.5, _y() + 40.0)
	for i in confetti:
		var a := randf() * TAU
		_bits.append([mid + Vector2(randf_range(-160, 160), 0), Vector2(cos(a) * randf_range(120, 620), sin(a) * 300.0 - 330.0), PAPER[i % PAPER.size()], randf() * TAU, randf_range(9, 17), randf_range(1.0, 1.7)])
	while _bits.size() > 140: _bits.pop_front()


func clear() -> void:
	_age = 99.0
	_bits.clear()


func busy() -> bool:
	return _age < LONG


func _y() -> float:
	return size.y * (0.345 if tall else 0.235)


func tick(dt: float) -> void:
	_t += dt
	_age += dt
	for b in _bits:
		b[1] = Vector2(b[1].x * exp(-1.6 * dt), b[1].y + 900.0 * dt)
		b[0] += b[1] * dt
		b[3] += dt * 7.0
		b[5] -= dt
	_bits = _bits.filter(func(b): return b[5] > 0.0)
	queue_redraw()


func _words(at: Vector2, text: String, s: int, c: Color, edge := 10) -> void:
	var w := size.x
	draw_string_outline(Look.big(), Vector2(at.x - w * 0.5, at.y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, w, s, edge, INK)
	draw_string(Look.big(), Vector2(at.x - w * 0.5, at.y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, w, s, c)


func _draw() -> void:
	if danger > 0.02:
		# Blue on one side, red on the other, taking turns like the light on the roof.
		var flip := fmod(_t, 0.5) < 0.25
		var wide := size.x * 0.13 * (0.5 + 0.5 * danger)
		for side in 2:
			var c: Color = Color(0.15, 0.35, 1.0) if flip == (side == 0) else Color(1.0, 0.12, 0.10)
			var x0 := 0.0 if side == 0 else size.x
			var x1 := wide if side == 0 else size.x - wide
			draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([Color(c, 0.75 * danger), Color(c, 0), Color(c, 0), Color(c, 0.75 * danger)]))
	if not pin.is_empty(): _pin()
	for b in _bits:
		draw_set_transform(b[0], b[3], Vector2(1.0, 0.35 + 0.65 * absf(sin(b[3] * 1.7))))
		draw_rect(Rect2(-b[4] * 0.5, -b[4] * 0.3, b[4], b[4] * 0.6), Color(b[2], clampf(b[5] * 2.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)
	if _age < LONG:
		# Pops up too big, settles, and fades.
		var k := 1.0 + 0.45 * exp(-9.0 * _age) * cos(_age * 16.0) - 0.9 * exp(-26.0 * _age)
		var a := clampf((LONG - _age) * 4.0, 0.0, 1.0) * (1.0 - aside)
		var s := 58 if not tall else 50
		var wide := minf(maxf(Look.big().get_string_size(tr(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x, Look.big().get_string_size(tr(_sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x) + 90.0, size.x - 24.0)
		draw_set_transform(Vector2(size.x * 0.5, _y() + 34.0), -0.025, Vector2.ONE * k)
		modulate.a = 1.0
		draw_style_box(_box(Color(INK, 0.86 * a), 26), Rect2(-wide * 0.5 - 6, -56, wide + 12, 118))
		draw_style_box(_box(Color(_c, 0.95 * a), 22), Rect2(-wide * 0.5, -50, wide, 106))
		_words(Vector2(0, 8 if _sub != "" else 24), _title, s, Color(CREAM, a))
		if _sub != "": _words(Vector2(0, 42), _sub, 26, Color(CREAM, a), 7)
		draw_set_transform(Vector2.ZERO)


func _box(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s


## A drop-shaped pin with the distance under it; at the edge of the screen it points outwards.
func _pin() -> void:
	var at: Vector2 = pin.at
	var orange := Color(1.0, 0.55, 0.13)
	var hop := 5.0 * sin(_t * 5.0)
	if pin.seen:
		at.y -= 20.0 + hop
		for e in [[7.0, INK], [0.0, orange]]:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-15 - e[0] * 0.8, -20), at + Vector2(15 + e[0] * 0.8, -20), at + Vector2(0, 12 + e[0] * 1.5)]), e[1])
			draw_circle(at + Vector2(0, -34), 23.0 + e[0], e[1])
		draw_circle(at + Vector2(0, -34), 9.0, CREAM)
		_words(at + Vector2(0, -70), "%d m" % pin.far, 26, CREAM, 8)
	else:
		draw_circle(at, 40.0, Color(INK, 0.85))
		var f: Vector2 = pin.way
		var s := Vector2(-f.y, f.x)
		var tip := at + f * (6.0 + hop * 0.6)
		draw_colored_polygon(PackedVector2Array([tip + f * 22, tip - f * 12 + s * 22, tip - f * 5, tip - f * 12 - s * 22]), orange)
		_words(at + Vector2(0, 66), "%d m" % pin.far, 24, CREAM, 8)
