extends RefCounted
## Colours, letters, buttons and little drawings of all screens.
const Pen = preload("res://scripts/pen.gd")

const INK := Color(0.10, 0.15, 0.15)
const CREAM := Color(1.0, 0.96, 0.87)
const PAPER := Color(0.98, 0.93, 0.81)
const ORANGE := Color(1.0, 0.55, 0.13)
const TEAL := Color(0.13, 0.42, 0.42)
const WOOD := Color(0.47, 0.30, 0.17)
const GOLD := Color(1.0, 0.76, 0.22)

static var _big: Font
static var _text: Font
static var _disc: GradientTexture2D


static func big() -> Font:
	if not _big: _big = load("res://fonts/LilitaOne.ttf")
	return _big


static func body() -> Font:
	if not _text:
		var f := FontVariation.new()
		f.base_font = load("res://fonts/Nunito.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		_text = f
	return _text


## A round white stamp with a soft edge.
static func disc() -> Texture2D:
	if not _disc:
		_disc = GradientTexture2D.new()
		_disc.width = 64
		_disc.height = 64
		_disc.fill = GradientTexture2D.FILL_RADIAL
		_disc.fill_from = Vector2(0.5, 0.5)
		_disc.fill_to = Vector2(1.0, 0.5)
		_disc.gradient = Gradient.new()
		_disc.gradient.offsets = PackedFloat32Array([0.92, 1.0])
		_disc.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return _disc


static func plate(c: Color, radius := 20, pad := 16, edge := 0, edge_colour := Color.BLACK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	if edge > 0:
		s.border_width_bottom = edge
		s.border_color = edge_colour
	s.anti_aliasing = true
	return s


static func label(text: String, size: int, colour := CREAM, strong := true, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", big() if strong else body())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(INK, 0.85))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func wrap(l: Label, wide: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	return l


## A button that sits on a thicker edge and sinks when you press it.
static func button(text: String, colour := ORANGE, size := 30, action := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", big())
	b.add_theme_font_size_override("font_size", size)
	dress(b, colour)
	if action.is_valid(): b.pressed.connect(action)
	return b


static func dress(b: Button, colour: Color) -> void:
	var dark := colour.get_luminance() < 0.45
	var edge := colour.darkened(0.42)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var s := plate(colour, 18, 12, 7, edge)
		if state == "pressed":
			s = plate(colour.darkened(0.08), 18, 12, 2, edge)
			s.expand_margin_top = -5
			s.content_margin_top = 17
			s.content_margin_bottom = 7
		elif state == "disabled": s = plate(Color(colour, 0.45), 18, 12, 7, Color(edge, 0.45))
		b.add_theme_stylebox_override(state, s)
		b.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), CREAM if dark else INK)


static func star(on: Control, c: Vector2, r: float, full: bool, rim := INK) -> void:
	var p := PackedVector2Array()
	var q := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var d := Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.48)
		p.append(c + d * r)
		q.append(c + d * (r + maxf(2.5, r * 0.20)))
	var pen := Pen.new()
	pen.draw_colored_polygon(q, rim)
	pen.draw_colored_polygon(p, GOLD if full else Color(0.55, 0.52, 0.45))
	pen.flush(on)


## A row of three stars.
static func stars(n: int, r: float, of := 3) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(r * 2.5 * of, r * 2.5)
	c.draw.connect(func():
		for i in of: star(c, Vector2(r * 1.25 + i * r * 2.5, r * 1.3), r, i < n))
	return c


static func icon(on: Control, name: String, c: Vector2, k: float, ink: Color) -> void:
	var pen := Pen.new()
	_icon(pen, name, c, k, ink)
	pen.flush(on)


static func _icon(on: Pen, name: String, c: Vector2, k: float, ink: Color) -> void:
	var w := 4.0 * k
	match name:
		"boot":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 4) * k, c + Vector2(20, 4) * k, c + Vector2(12, 16) * k, c + Vector2(-13, 16) * k]), ink)
			on.draw_line(c + Vector2(-2, 2) * k, c + Vector2(-2, -18) * k, ink, w)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -17) * k, c + Vector2(15, 0) * k, c + Vector2(2, 0) * k]), ink)
		"motor":
			on.draw_style_box(plate(ink, int(5 * k), 0), Rect2(c + Vector2(-13, -19) * k, Vector2(24, 15) * k))
			on.draw_line(c + Vector2(-2, -5) * k, c + Vector2(-2, 14) * k, ink, 7.0 * k)
			on.draw_line(c + Vector2(-13, 14) * k, c + Vector2(9, 14) * k, ink, 5.0 * k)
			on.draw_line(c + Vector2(10, -12) * k, c + Vector2(21, -8) * k, ink, 4.0 * k)
		"boeg":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -9) * k, c + Vector2(4, -9) * k, c + Vector2(21, -15) * k, c + Vector2(6, 13) * k, c + Vector2(-20, 13) * k]), ink)
			on.draw_circle(c + Vector2(6, -2) * k, 4.0 * k, Color(0, 0, 0, 0.35))
		"achter":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 1) * k, c + Vector2(20, 1) * k, c + Vector2(20, 15) * k, c + Vector2(-10, 15) * k]), ink)
			on.draw_line(c + Vector2(-9, 2) * k, c + Vector2(-13, -20) * k, ink, 4.0 * k)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -20) * k, c + Vector2(6, -14) * k, c + Vector2(-11, -7) * k]), ink)
		"dak":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -4) * k, c + Vector2(0, -19) * k, c + Vector2(20, -4) * k]), ink)
			for x in [-12, 12]: on.draw_line(c + Vector2(x, -4) * k, c + Vector2(x, 16) * k, ink, 4.0 * k)
		"krat":
			on.draw_rect(Rect2(c + Vector2(-17, -2) * k, Vector2(34, 17) * k), ink)
			for x in [-11, 0, 11]: on.draw_line(c + Vector2(x, -2) * k, c + Vector2(x, -15) * k, ink, 6.0 * k)
		"naam":
			for y in [-11, 12]: on.draw_line(c + Vector2(-20, y) * k, c + Vector2(20, y) * k, ink, 4.0 * k)
			for x in [-18, 18]: on.draw_line(c + Vector2(x, -11) * k, c + Vector2(x, 12) * k, ink, 4.0 * k)
			for q in [[Vector2(-10, 6), Vector2(-10, -5)], [Vector2(-10, -5), Vector2(-3, 6)], [Vector2(-3, 6), Vector2(-3, -5)]]: on.draw_line(c + q[0] * k, c + q[1] * k, ink, 3.5 * k, true)
			on.draw_line(c + Vector2(3, 5) * k, c + Vector2(13, 5) * k, ink, 3.5 * k)
			on.draw_line(c + Vector2(3, -2) * k, c + Vector2(11, -2) * k, ink, 3.5 * k)
		"kwast":
			on.draw_line(c + Vector2(15, -16) * k, c + Vector2(0, 1) * k, ink, 6.0 * k, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -6) * k, c + Vector2(6, 5) * k, c + Vector2(-4, 15) * k, c + Vector2(-17, 17) * k, c + Vector2(-13, 4) * k]), ink)
		"haar":
			on.draw_arc(c + Vector2(0, 2) * k, 12.0 * k, PI * 0.95, TAU * 1.025, 18, ink, 9.0 * k, true)
			for x in [-13, 13]: on.draw_line(c + Vector2(x, 0) * k, c + Vector2(x * 1.15, 17) * k, ink, 7.0 * k)
		"gezicht":
			on.draw_arc(c, 16.0 * k, 0, TAU, 28, ink, 4.0 * k, true)
			for x in [-6, 6]: on.draw_circle(c + Vector2(x, -4) * k, 2.8 * k, ink)
			on.draw_arc(c + Vector2(0, 1) * k, 8.0 * k, 0.3, PI - 0.3, 12, ink, 3.5 * k, true)
		"hoed":
			on.draw_arc(c + Vector2(-3, 6) * k, 11.0 * k, PI, TAU, 16, ink, 11.0 * k, true)
			on.draw_line(c + Vector2(-18, 6) * k, c + Vector2(22, 6) * k, ink, 5.0 * k)
		"vest":
			for x in [-1, 1]: on.draw_colored_polygon(PackedVector2Array([c + Vector2(2 * x, -4) * k, c + Vector2(6 * x, -17) * k, c + Vector2(14 * x, -15) * k, c + Vector2(16 * x, 16) * k, c + Vector2(2 * x, 16) * k]), ink)
		"hond":
			on.draw_circle(c + Vector2(0, -1) * k, 11.0 * k, ink)
			for x in [-1, 1]: on.draw_colored_polygon(PackedVector2Array([c + Vector2(6 * x, -12) * k, c + Vector2(15 * x, -11) * k, c + Vector2(19 * x, 6) * k, c + Vector2(13 * x, 9) * k]), ink)
			on.draw_circle(c + Vector2(0, 9) * k, 7.0 * k, ink)
		"kleren":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -14) * k, c + Vector2(14, -14) * k, c + Vector2(18, 15) * k, c + Vector2(3, 15) * k, c + Vector2(0, -2) * k, c + Vector2(-3, 15) * k, c + Vector2(-18, 15) * k]), ink)
		"oog":
			var up_ := PackedVector2Array()
			for i in 17: up_.append(c + Vector2(-19.0 + 38.0 * i / 16.0, -11.0 * sin(PI * i / 16.0)) * k)
			for i in 17: up_.append(c + Vector2(19.0 - 38.0 * i / 16.0, 11.0 * sin(PI * i / 16.0)) * k)
			on.draw_polyline(up_, ink, w, true)
			on.draw_circle(c, 5.5 * k, ink)
		"slak":
			on.draw_arc(c + Vector2(-3, -2) * k, 9.0 * k, 0, TAU, 24, ink, w, true)
			on.draw_circle(c + Vector2(-3, -2) * k, 3.5 * k, ink)
			on.draw_line(c + Vector2(-17, 10) * k, c + Vector2(15, 10) * k, ink, w)
			on.draw_line(c + Vector2(14, 10) * k, c + Vector2(17, -3) * k, ink, w)
		"snel":
			for i in 3: on.draw_polyline(PackedVector2Array([c + Vector2(-16 + i * 11, -11) * k, c + Vector2(-6 + i * 11, 0) * k, c + Vector2(-16 + i * 11, 11) * k]), ink, w, true)
		"radio":
			on.draw_line(c + Vector2(-9, -7) * k, c + Vector2(11, -19) * k, ink, 3.0 * k, true)
			on.draw_style_box(plate(ink, int(5 * k), 0), Rect2(c + Vector2(-19, -8) * k, Vector2(38, 24) * k))
			on.draw_circle(c + Vector2(-8, 4) * k, 7.0 * k, Color(0, 0, 0, 0.55))
			on.draw_circle(c + Vector2(-8, 4) * k, 3.0 * k, ink)
			on.draw_rect(Rect2(c + Vector2(4, -2) * k, Vector2(11, 3) * k), Color(0, 0, 0, 0.55))
			on.draw_rect(Rect2(c + Vector2(4, 5) * k, Vector2(11, 3) * k), Color(0, 0, 0, 0.55))
		"tandwiel":
			for i in 8:
				var a := i * TAU / 8
				on.draw_line(c, c + Vector2(cos(a), sin(a)) * 18 * k, ink, 7.0 * k)
			on.draw_circle(c, 13.0 * k, ink)
			on.draw_circle(c, 5.5 * k, Color(0, 0, 0, 0.6))
		"eend":
			on.draw_circle(c + Vector2(-3, 6) * k, 12.0 * k, ink)
			on.draw_circle(c + Vector2(7, -8) * k, 8.5 * k, ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -5) * k, c + Vector2(-6, 3) * k, c + Vector2(-12, 12) * k]), ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(14, -10) * k, c + Vector2(23, -6) * k, c + Vector2(14, -3) * k]), ORANGE)
			on.draw_circle(c + Vector2(9, -10) * k, 1.9 * k, Color(0, 0, 0, 0.75))
		"klomp":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-19, -8) * k, c + Vector2(-3, -9) * k, c + Vector2(6, -4) * k, c + Vector2(15, -7) * k, c + Vector2(22, -15) * k, c + Vector2(21, 0) * k, c + Vector2(14, 11) * k, c + Vector2(-17, 11) * k, c + Vector2(-21, 2) * k]), ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -6) * k, c + Vector2(-4, -7) * k, c + Vector2(1, -3) * k, c + Vector2(-13, -1) * k]), Color(0, 0, 0, 0.45))
			on.draw_line(c + Vector2(9, -3) * k, c + Vector2(8, 8) * k, Color(0.78, 0.09, 0.07, ink.a), 3.0 * k)
		"post":
			on.draw_line(c + Vector2(-13, 9) * k, c + Vector2(4, -3) * k, ink, 15.0 * k)
			on.draw_circle(c + Vector2(-14, 10) * k, 7.5 * k, ink)
			on.draw_circle(c + Vector2(4, -3) * k, 7.5 * k, ink)
			on.draw_line(c + Vector2(4, -3) * k, c + Vector2(17, -12) * k, ink, 6.0 * k)
			on.draw_line(c + Vector2(15, -11) * k, c + Vector2(20, -14) * k, Color(0.55, 0.36, 0.18, ink.a), 6.5 * k)
			on.draw_line(c + Vector2(-9, 6) * k, c + Vector2(0, 0) * k, Color(0.97, 0.92, 0.78, ink.a), 9.0 * k)
		"sluis":
			for s in [-1.0, 1.0]:
				on.draw_line(c + Vector2(17 * s, -17) * k, c + Vector2(17 * s, 17) * k, ink, 5.0 * k)
				on.draw_line(c + Vector2(17 * s, 9) * k, c + Vector2(0, -4) * k, ORANGE, 6.0 * k)
		"kaplaars":
			var boot := Color(ink, ink.a)
			on.draw_colored_polygon(PackedVector2Array([Vector2(-11, -19), Vector2(5, -19), Vector2(5, 2), Vector2(16, 6), Vector2(18, 14), Vector2(-11, 14)].map(func(q): return c + q * k)), boot)
			on.draw_rect(Rect2(c + Vector2(-12, 15) * k, Vector2(31, 4) * k), Color(0.55, 0.16, 0.08, ink.a))
			on.draw_line(c + Vector2(-11, -13) * k, c + Vector2(5, -13) * k, Color(0.98, 0.95, 0.88, ink.a), 3.0 * k)
		"bank":
			for r in [Rect2(-15, -14, 30, 15), Rect2(-21, -6, 8, 18), Rect2(13, -6, 8, 18), Rect2(-12, 3, 24, 9), Rect2(-18, 12, 4, 5), Rect2(14, 12, 4, 5)]: on.draw_rect(Rect2(c + r.position * k, r.size * k), ink)
		"banaan":
			var peel := PackedVector2Array()
			for i in 9: peel.append(c + Vector2(cos(0.25 + i * 0.33), sin(0.25 + i * 0.33)) * Vector2(20, 17) * k + Vector2(0, -5) * k)
			for i in 9: peel.append(c + Vector2(cos(2.89 - i * 0.33), sin(2.89 - i * 0.33)) * Vector2(17, 7) * k + Vector2(0, -6) * k)
			on.draw_colored_polygon(peel, ink)
			on.draw_line(c + Vector2(18, -3) * k, c + Vector2(21, -12) * k, ink, 4.5 * k)
		"ballon":
			on.draw_circle(c + Vector2(-5, -4) * k, 13.0 * k, ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 13) * k, c + Vector2(-5, 6) * k, c + Vector2(-1, 13) * k]), ink)
			on.draw_arc(c + Vector2(-5, -4) * k, 8.0 * k, PI, PI * 1.5, 8, Color(1, 1, 1, 0.75 * ink.a), 3.0 * k)
			for q in [Vector2(13, -13), Vector2(17, -1), Vector2(12, 11)]: on.draw_circle(c + q * k, 3.4 * k, Color(0.30, 0.68, 1.0, ink.a))
		"brug":
			on.draw_arc(c + Vector2(0, 22) * k, 24.0 * k, PI * 1.12, PI * 1.88, 16, ink, 6.0 * k)
			on.draw_line(c + Vector2(-20, 1) * k, c + Vector2(20, 1) * k, ink, 3.5 * k)
			for x in [-18, 18]: on.draw_line(c + Vector2(x, 0) * k, c + Vector2(x, 13) * k, ink, 4.0 * k)
			for x in [-8, 8]:
				on.draw_circle(c + Vector2(x, -17) * k, 4.0 * k, ORANGE)
				on.draw_line(c + Vector2(x, -12) * k, c + Vector2(x, -4) * k, ORANGE, 5.0 * k)
		"vlieger":
			on.draw_arc(c + Vector2(0, 6) * k, 18.0 * k, PI * 1.08, PI * 1.92, 18, ORANGE, 8.0 * k)
			for x in [-16, 16]: on.draw_line(c + Vector2(x, 0) * k, c + Vector2(0, 19) * k, ink, 2.0 * k)
			on.draw_circle(c + Vector2(0, 19) * k, 3.4 * k, ink)
		"noot":
			for q in [-1, 1]: on.draw_circle(c + Vector2(q * 9.0 - 4.0, 11.0 - q * 2.0) * k, 5.4 * k, ink)
			for q in [-1, 1]: on.draw_line(c + Vector2(q * 9.0, 10.0 - q * 2.0) * k, c + Vector2(q * 9.0, -12.0 - q * 3.0) * k, ink, 3.0 * k)
			on.draw_line(c + Vector2(-10.0, -9.0) * k, c + Vector2(10.0, -15.0) * k, ink, 6.0 * k)
		"tent":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -17) * k, c + Vector2(20, 16) * k, c + Vector2(-20, 16) * k]), ORANGE)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8) * k, c + Vector2(7, 16) * k, c + Vector2(-7, 16) * k]), Color(0.16, 0.12, 0.10))
			on.draw_line(c + Vector2(0, -21) * k, c + Vector2(0, -14) * k, ink, 3.0 * k)
			on.draw_line(c + Vector2(-23, 17) * k, c + Vector2(23, 17) * k, ink, 3.5 * k)
		"touw":
			# A branch, the rope, and somebody on it.
			on.draw_line(c + Vector2(-18, -16) * k, c + Vector2(14, -19) * k, Color(0.55, 0.38, 0.20), 6.0 * k)
			on.draw_line(c + Vector2(-6, -17) * k, c + Vector2(6, 3) * k, ORANGE, 2.6 * k)
			on.draw_circle(c + Vector2(7, 5) * k, 4.2 * k, ink)
			on.draw_line(c + Vector2(8, 8) * k, c + Vector2(13, 15) * k, ink, 5.0 * k)
			on.draw_line(c + Vector2(-17, 18) * k, c + Vector2(17, 18) * k, Color(0.30, 0.62, 0.66), 3.0 * k)
		"golf":
			# The wave that curls over, and a board on it.
			on.draw_arc(c + Vector2(2, 5) * k, 15.0 * k, PI * 0.95, PI * 1.85, 18, Color(0.30, 0.62, 0.66), 6.0 * k, true)
			on.draw_arc(c + Vector2(12, -2) * k, 5.0 * k, PI * 1.6, PI * 2.7, 10, Color(0.30, 0.62, 0.66), 4.0 * k, true)
			on.draw_line(c + Vector2(-17, 16) * k, c + Vector2(17, 16) * k, Color(0.30, 0.62, 0.66), 3.0 * k)
			on.draw_line(c + Vector2(-9, 11) * k, c + Vector2(8, 5) * k, ORANGE, 5.0 * k)
			on.draw_line(c + Vector2(-1, 6) * k, c + Vector2(-3, -3) * k, ink, 3.6 * k)
			on.draw_circle(c + Vector2(-3, -7) * k, 3.4 * k, ink)
		"steen":
			for i in 3:
				var x: float = [-15.0, 1.0, 13.0][i]
				on.draw_arc(c + Vector2(x, 11) * k, [6.5, 4.8, 3.4][i] * k, PI * 0.02, PI * 0.98, 10, Color(0.30, 0.62, 0.66), 2.6 * k, true)
			on.draw_arc(c + Vector2(-7, 9) * k, 9.0 * k, PI * 1.1, PI * 1.9, 14, Color(ink, 0.45), 2.0 * k, true)
			on.draw_circle(c + Vector2(6, -5) * k, 6.5 * k, ink)
			on.draw_circle(c + Vector2(11, -4) * k, 4.8 * k, ink)
		"zon":
			on.draw_circle(c, 9.5 * k, ink)
			for i in 8: on.draw_line(c + Vector2.from_angle(i * TAU / 8.0) * 13.5 * k, c + Vector2.from_angle(i * TAU / 8.0) * 20.0 * k, ink, 4.0 * k)
		"trampoline":
			on.draw_polyline(PackedVector2Array([c + Vector2(-20, 4) * k, c + Vector2(0, 9) * k, c + Vector2(20, 4) * k]), ink, 5.0 * k)
			for x in [-16, 16]: on.draw_line(c + Vector2(x, 5) * k, c + Vector2(x * 1.1, 18) * k, ink, 3.5 * k)
			on.draw_circle(c + Vector2(0, -13) * k, 5.0 * k, ink)
			on.draw_polyline(PackedVector2Array([c + Vector2(-9, -9) * k, c + Vector2(0, -4) * k, c + Vector2(9, -9) * k]), ink, 4.0 * k)
		"hoepel":
			on.draw_arc(c, 13.0 * k, 0.0, TAU, 28, Color(0.98, 0.95, 0.88, ink.a), 9.0 * k)
			for i in 4: on.draw_arc(c, 13.0 * k, i * PI * 0.5 + 0.45, i * PI * 0.5 + 1.12, 8, Color(0.88, 0.16, 0.09, ink.a), 9.0 * k)
		"friet":
			for i in 4: on.draw_line(c + Vector2(-7 + i * 4.7, 4) * k, c + Vector2(-13 + i * 8.7, -17 + (i % 2) * 5) * k, ORANGE, 4.5 * k)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -4) * k, c + Vector2(14, -4) * k, c + Vector2(7, 18) * k, c + Vector2(-7, 18) * k]), ink)
		"molen":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4) * k, c + Vector2(6, -4) * k, c + Vector2(11, 18) * k, c + Vector2(-11, 18) * k]), ink)
			for i in 4:
				var a := i * PI / 2 + 0.5
				on.draw_line(c + Vector2(0, -4) * k, c + Vector2(0, -4) * k + Vector2(cos(a), sin(a)) * 19 * k, ink, 4.5 * k)
		"toren":
			on.draw_rect(Rect2(c + Vector2(-8, 0) * k, Vector2(16, 16) * k), ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 1) * k, c + Vector2(0, -22) * k, c + Vector2(11, 1) * k]), ink)
			on.draw_circle(c + Vector2(0, 7) * k, 4.0 * k, ORANGE)
		"kijker":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -8) * k, c + Vector2(0, -20) * k, c + Vector2(16, -8) * k]), ink)
			on.draw_line(c + Vector2(-13, 4) * k, c + Vector2(13, 4) * k, ink, 5.0 * k)
			for x in [-10, 10]: on.draw_line(c + Vector2(x, -8) * k, c + Vector2(x * 1.3, 19) * k, ink, 4.0 * k)
		"vlag":
			on.draw_line(c + Vector2(-9, -18) * k, c + Vector2(-9, 18) * k, ink, 4.0 * k)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -18) * k, c + Vector2(15, -10) * k, c + Vector2(-7, -2) * k]), ink)
		"beker":
			on.draw_arc(c + Vector2(-11, -7) * k, 6.5 * k, PI * 0.5, PI * 1.5, 12, ink, 3.5 * k, true)
			on.draw_arc(c + Vector2(11, -7) * k, 6.5 * k, -PI * 0.5, PI * 0.5, 12, ink, 3.5 * k, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -17) * k, c + Vector2(12, -17) * k, c + Vector2(9, -1) * k, c + Vector2(3, 5) * k, c + Vector2(-3, 5) * k, c + Vector2(-9, -1) * k]), ink)
			on.draw_line(c + Vector2(0, 4) * k, c + Vector2(0, 13) * k, ink, 4.5 * k)
			on.draw_style_box(plate(ink, int(3 * k), 0), Rect2(c + Vector2(-10, 11) * k, Vector2(20, 6) * k))
		"salto":
			on.draw_arc(c, 12.0 * k, -PI * 0.35, PI * 1.25, 22, ink, 5.0 * k, true)
			var tip: Vector2 = c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * 12.0 * k
			on.draw_colored_polygon(PackedVector2Array([tip + Vector2(-10, -7) * k, tip + Vector2(7, -5) * k, tip + Vector2(-3, 9) * k]), ink)
		"terug":
			on.draw_polyline(PackedVector2Array([c + Vector2(6, -13) * k, c + Vector2(-8, 0) * k, c + Vector2(6, 13) * k]), ink, 7.0 * k, true)
		"slot":
			on.draw_arc(c + Vector2(0, -4) * k, 8.0 * k, PI, TAU, 14, ink, 4.0 * k, true)
			on.draw_style_box(plate(ink, int(4 * k), 0), Rect2(c + Vector2(-12, -4) * k, Vector2(24, 18) * k))
			on.draw_circle(c + Vector2(0, 4) * k, 3.0 * k, Color(0, 0, 0, 0.6))
		"foto":
			on.draw_style_box(plate(ink, int(6 * k), 0), Rect2(c + Vector2(-20, -10) * k, Vector2(40, 27) * k))
			on.draw_style_box(plate(ink, int(3 * k), 0), Rect2(c + Vector2(-9, -16) * k, Vector2(18, 10) * k))
			on.draw_circle(c + Vector2(0, 3) * k, 9.5 * k, Color(0, 0, 0, 0.65))
			on.draw_circle(c + Vector2(0, 3) * k, 6.0 * k, ink)
		"plus", "min":
			on.draw_line(c + Vector2(-12, 0) * k, c + Vector2(12, 0) * k, ink, 6.0 * k)
			if name == "plus": on.draw_line(c + Vector2(0, -12) * k, c + Vector2(0, 12) * k, ink, 6.0 * k)
		"pauze":
			for x in [-10, 3]: on.draw_style_box(plate(ink, int(3 * k), 0), Rect2(c + Vector2(x, -13) * k, Vector2(7, 26) * k))
		"luid", "stil":
			var d := c + Vector2(-6, 0) * k
			on.draw_colored_polygon(PackedVector2Array([d + Vector2(-13, -6) * k, d + Vector2(-5, -6) * k, d + Vector2(5, -15) * k, d + Vector2(5, 15) * k, d + Vector2(-5, 6) * k, d + Vector2(-13, 6) * k]), ink)
			if name == "luid":
				on.draw_arc(d + Vector2(6, 0) * k, 8 * k, -0.9, 0.9, 12, ink, 3.0 * k, true)
				on.draw_arc(d + Vector2(6, 0) * k, 15 * k, -0.9, 0.9, 16, ink, 3.0 * k, true)
			else:
				on.draw_line(d + Vector2(11, -7) * k, d + Vector2(25, 7) * k, ORANGE, 4.0 * k, true)
				on.draw_line(d + Vector2(25, -7) * k, d + Vector2(11, 7) * k, ORANGE, 4.0 * k, true)
		"hengel":
			on.draw_line(c + Vector2(-17, 17) * k, c + Vector2(9, -18) * k, ink, 4.0 * k, true)
			on.draw_line(c + Vector2(9, -18) * k, c + Vector2(15, 3) * k, ink, 1.8 * k, true)
			on.draw_circle(c + Vector2(15, 7) * k, 5.0 * k, Color(0.86, 0.14, 0.08, ink.a))
			on.draw_circle(c + Vector2(-8, 5) * k, 4.5 * k, ink)
		"paling":
			for y in [-9, 0, 9]:
				var p := PackedVector2Array()
				for i in 13: p.append(c + Vector2(-18 + i * 3, y + 4.0 * sin(i * 0.9 + y)) * k)
				on.draw_polyline(p, ink, 5.0 * k, true)
		"tank":
			on.draw_style_box(plate(ink, int(5 * k), 0), Rect2(c + Vector2(-13, -10) * k, Vector2(26, 28) * k))
			on.draw_line(c + Vector2(-9, -16) * k, c + Vector2(5, -16) * k, ink, 5.0 * k)
			on.draw_line(c + Vector2(-7, -3) * k, c + Vector2(7, 11) * k, Color(0, 0, 0, 0.4), 3.0 * k)
			on.draw_line(c + Vector2(7, -3) * k, c + Vector2(-7, 11) * k, Color(0, 0, 0, 0.4), 3.0 * k)
		"schaats":
			# A wooden skate with a curl at the toe.
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -15) * k, c + Vector2(-3, -15) * k, c + Vector2(-1, -4) * k, c + Vector2(13, 0) * k, c + Vector2(15, 6) * k, c + Vector2(-17, 6) * k]), Color(0.60, 0.26, 0.12))
			on.draw_line(c + Vector2(-17, -11) * k, c + Vector2(-3, -11) * k, Color(0.97, 0.94, 0.86), 5.0 * k, true)
			for x in [-11.0, 8.0]: on.draw_line(c + Vector2(x, 6) * k, c + Vector2(x, 13) * k, ink, 3.5 * k, true)
			on.draw_line(c + Vector2(-18, 14) * k, c + Vector2(17, 14) * k, ink, 4.0 * k, true)
			on.draw_arc(c + Vector2(17, 8) * k, 6.0 * k, -PI * 0.6, PI * 0.5, 12, ink, 3.5 * k, true)
		"vuurpijl":
			on.draw_line(c + Vector2(-13, 15) * k, c + Vector2(8, -8) * k, ink, 9.0 * k, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(17, -18) * k, c + Vector2(15, 0) * k, c + Vector2(-1, -15) * k]), Color(0.86, 0.14, 0.08))
			for i in 3: on.draw_line(c + Vector2(-14 - 2 * i, 8 + 4 * i) * k, c + Vector2(-20 + 3 * i, 13 + 4 * i) * k, Color(1.0, 0.95, 0.80), 3.5 * k, true)
		"kippen":
			on.draw_circle(c + Vector2(-2, 5) * k, 12.0 * k, ink)
			on.draw_circle(c + Vector2(10, -9) * k, 7.0 * k, ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -10) * k, c + Vector2(-4, 0) * k, c + Vector2(-12, 11) * k]), ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(16, -11) * k, c + Vector2(23, -7) * k, c + Vector2(16, -5) * k]), ORANGE)
			for i in 3: on.draw_circle(c + Vector2(6 + 4 * i, -17 + absf(i - 1) * 2) * k, 2.8 * k, Color(0.82, 0.12, 0.08))
			on.draw_line(c + Vector2(-4, 15) * k, c + Vector2(-4, 22) * k, ORANGE, 3.0 * k)
			on.draw_line(c + Vector2(3, 15) * k, c + Vector2(3, 22) * k, ORANGE, 3.0 * k)
		"friet":
			for i in 5: on.draw_line(c + Vector2(-10 + i * 5, 4) * k, c + Vector2(-13 + i * 6.5, -17 + (i % 2) * 4) * k, ink, 4.0 * k)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 0) * k, c + Vector2(14, 0) * k, c + Vector2(9, 18) * k, c + Vector2(-9, 18) * k]), ink)


## The name of the game, as on the title page.
static func logo(c: Control, from := Vector2.ZERO, k := 1.0) -> void:
	var f := big()
	c.draw_set_transform(from + Vector2(4, 0) * k, -0.035, Vector2.ONE * k)
	for q in [[Vector2(3, 7), INK, 26], [Vector2.ZERO, INK, 18]]:
		c.draw_string_outline(f, Vector2(0, 78) + q[0], "WEERRIBBEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 78, q[2], q[1])
	c.draw_string(f, Vector2(0, 78), "WEERRIBBEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 78, CREAM)
	c.draw_set_transform(from + Vector2(30, 88) * k, -0.035, Vector2.ONE * k)
	c.draw_style_box(plate(ORANGE, 10, 0), Rect2(0, 0, 318, 42))
	c.draw_string(f, Vector2(0, 31), "VOLLE BAK DOOR HET RIET", HORIZONTAL_ALIGNMENT_CENTER, 318, 25, INK)
	c.draw_set_transform(Vector2.ZERO)
