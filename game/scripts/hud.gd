extends CanvasLayer
## Everything drawn over the game: dials, minimap, menus.

const Map = preload("res://scripts/map.gd")
const INK := Color(0.09, 0.13, 0.13)
const CREAM := Color(1.0, 0.96, 0.87)
const ORANGE := Color(1.0, 0.55, 0.13)

const MINI := "
shader_type canvas_item;
uniform sampler2D map : filter_linear, repeat_disable;
uniform vec2 at;
uniform float turn;
uniform vec2 span;
void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q);
	vec2 p = vec2(q.x * cos(turn) + q.y * sin(turn), -q.x * sin(turn) + q.y * cos(turn));
	vec3 c = texture(map, at + p * span).rgb;
	c = mix(c, vec3(1.0, 0.96, 0.87), smoothstep(0.462, 0.470, r));
	COLOR = vec4(c, 0.94 * (1.0 - smoothstep(0.492, 0.5, r)));
}
"

signal play(race: bool)
signal choose(mode: String, kind: String)
signal paused(on: bool)
signal sound

var root: Control
var play_ui: Control
var mini: ColorRect
var mini_mark: Control
var dial: Control
var pause_button: Button
var sound_button: Button
var sound_on := true
var menu: Control
var card: VBoxContainer
var middle: BoxContainer
var panel: PanelContainer
var labels := {}
var tall := false
var _message := 0.0
var _speed := 0.0
var _flow := 0.0
var _boost := false
var _next := Vector2.ZERO
var _show_next := false
var _boat := Vector2.ZERO
var _yaw := 0.0
var _progress := 0.0
## Where the ghost sails, or null.
var _ghost = null
var s_line := "LEKKERE LIJN"
var _font: FontVariation


func build() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.7
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	play_ui = Control.new()
	play_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(play_ui)
	for d in [["score", 40, 0], ["combo", 28, 0], ["time", 40, 2], ["best", 22, 2], ["split", 26, 2], ["message", 46, 1], ["sub", 26, 1], ["count", 130, 1]]:
		labels[d[0]] = _label(d[1], d[2])
		play_ui.add_child(labels[d[0]])
	labels.combo.add_theme_color_override("font_color", Color(1.0, 0.76, 0.32))
	dial = Control.new()
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_dial)
	play_ui.add_child(dial)
	mini = ColorRect.new()
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = MINI
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("map", load("res://map/minimap.png"))
	mini.material = m
	play_ui.add_child(mini)
	mini_mark = Control.new()
	mini_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_mark.draw.connect(_draw_marks)
	mini.add_child(mini_mark)
	mini_mark.use_parent_material = false
	pause_button = _button("II", false)
	pause_button.pressed.connect(func(): paused.emit(true))
	play_ui.add_child(pause_button)
	menu = ColorRect.new()
	menu.color = Color(0.05, 0.10, 0.11, 0.42)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu)
	middle = BoxContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(middle)
	_new_panel()
	# Always within reach, also on top of the menus.
	sound_button = _button("II", false)
	sound_button.text = ""
	sound_button.pressed.connect(sound.emit)
	sound_button.draw.connect(_draw_speaker)
	root.add_child(sound_button)


func _style(c: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


func _label(size: int, align: int, outline := 9) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", Color(INK, 0.75))
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = align as HorizontalAlignment
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, main := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 30)
	for state in ["normal", "hover", "pressed"]:
		var c := ORANGE if main else (Color(INK, 0.72) if text == "II" else Color(0.24, 0.36, 0.36))
		b.add_theme_stylebox_override(state, _style(c.darkened(0.15) if state == "pressed" else c, 20, 16))
		b.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), INK if main else CREAM)
	return b


## Shows a card. rows: [text, size]; buttons: [text, main, callable].
func show_menu(title: String, rows: Array, buttons: Array) -> void:
	_clear(false)
	var t := _label(50, 1, 0)
	t.text = title
	card.add_child(t)
	for r in rows:
		var l := _label(r[1], 1, 0)
		l.text = r[0]
		l.modulate.a = 0.88
		card.add_child(l)
	var line: BoxContainer = VBoxContainer.new() if tall else HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 16)
	card.add_child(line)
	for d in buttons:
		var b := _button(d[0], d[1])
		b.custom_minimum_size = Vector2(250, 76)
		b.pressed.connect(d[2])
		line.add_child(b)
	menu.show()
	play_ui.hide()


func _new_panel() -> void:
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(INK, 0.88), 28, 34))
	middle.add_child(panel)
	card = VBoxContainer.new()
	card.add_theme_constant_override("separation", 14)
	panel.add_child(card)


func _clear(side: bool) -> void:
	# A fresh panel every time: a reused one stays collapsed when the new content is exactly as big.
	middle.remove_child(panel)
	panel.queue_free()
	_new_panel()
	menu.color.a = 0.0 if side else 0.42
	# The start menu sits beside the boat, or below it on an upright phone.
	middle.vertical = tall
	middle.alignment = BoxContainer.ALIGNMENT_END if side else BoxContainer.ALIGNMENT_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.offset_right = -70.0 if side and not tall else 0.0
	middle.offset_bottom = -60.0 if side and tall else 0.0


func _pick(text: String, on: bool, size: int, wide: float, action: Callable) -> Button:
	var b := _button(text, on)
	b.add_theme_font_size_override("font_size", size)
	for state in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
		s.set_content_margin_all(10)
		s.set_corner_radius_all(16)
		b.add_theme_stylebox_override(state, s)
	b.custom_minimum_size = Vector2(wide, 62)
	b.pressed.connect(action)
	return b


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 12)
	card.add_child(r)
	return r


## Start menu: way of playing, boat, start.
func show_start(mode: String, kind: String, types: Dictionary, record: String) -> void:
	_clear(true)
	var t := _label(38, 1, 0)
	t.text = "Weerribben"
	card.add_child(t)
	var row := _row()
	row.add_child(_pick("Zelf varen", mode == "boat", 24, 250, choose.emit.bind("boat", kind)))
	row.add_child(_pick("Achter de boot", mode == "board", 24, 250, choose.emit.bind("board", kind)))
	var type: Dictionary = types[kind]
	row = _row()
	for k in types:
		row.add_child(_pick(types[k].name, k == kind, 21, 163, choose.emit.bind(mode, k)))
	var info := _label(20, 1, 0)
	info.text = type.info if mode == "boat" else "Je maat trekt je op een plankje over de Schutsloterwijde.\nZwaai over de hekgolf en spring."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(510, 56)
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.modulate.a = 0.88
	card.add_child(info)
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(510, 84)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var values: Array = type.bars if mode == "boat" else [type.bars[0], (type.wake - 0.25) / 0.35]
	var names := ["Snelheid", "Sturen", "Drift"] if mode == "boat" else ["Snelheid", "Hekgolf"]
	bars.draw.connect(func():
		for i in values.size():
			var y := 6.0 + i * 27.0
			bars.draw_string(_font, Vector2(10, y + 14), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(CREAM, 0.85))
			bars.draw_style_box(_style(Color(1, 1, 1, 0.15), 6, 0), Rect2(130, y, 370, 12))
			bars.draw_style_box(_style(Color(0.36, 0.78, 0.72), 6, 0), Rect2(130, y, maxf(370.0 * values[i], 14.0), 12)))
	card.add_child(bars)
	row = _row()
	row.add_child(_pick("Tijdrace" if mode == "boat" else "Trickrun 90 s", true, 28, 250, play.emit.bind(true)))
	row.add_child(_pick("Vrij varen" if mode == "boat" else "Vrij rijden", false, 28, 250, play.emit.bind(false)))
	var foot := _label(16, 1, 0)
	foot.text = (record + "\n" if record else "") + "Kaart: Kadaster en Beeldmateriaal Nederland, via PDOK"
	foot.modulate.a = 0.7
	card.add_child(foot)
	menu.show()
	play_ui.hide()


func hide_menu() -> void:
	menu.hide()
	play_ui.show()


func say(text: String, sub := "") -> void:
	labels.message.text = text
	labels.sub.text = sub
	_message = 1.7


func layout(s: Vector2, is_tall: bool) -> void:
	tall = is_tall
	# Room for the notch: beside the screen in landscape, above it in portrait.
	var mx := 28.0 if tall else 76.0
	var my := 84.0 if tall else 22.0
	var d := 190.0 if tall else 180.0
	_place(labels.score, mx, my, s.x * 0.4)
	_place(labels.combo, mx, my + 50, s.x * 0.4)
	mini.size = Vector2(d, d)
	mini.position = Vector2(s.x - mx - d, my)
	mini_mark.size = mini.size
	_place(labels.time, s.x - mx - d - 316, my, 300)
	_place(labels.best, s.x - mx - d - 316, my + 50, 300)
	_place(labels.message, 0, s.y * (0.27 if tall else 0.20), s.x)
	_place(labels.sub, 0, s.y * (0.27 if tall else 0.20) + 58, s.x)
	_place(labels.count, 0, s.y * 0.3, s.x)
	dial.size = Vector2(300, 84)
	dial.position = Vector2(s.x * 0.5 - 150, s.y - (150 if tall else 104))
	pause_button.size = Vector2(72, 72)
	pause_button.position = Vector2(mx, my + (104 if tall else 96))
	sound_button.size = pause_button.size
	sound_button.position = pause_button.position + Vector2(84, 0)
	_place(labels.split, s.x - mx - d - 316, my + 80, 300)


func _place(l: Label, x: float, y: float, w: float) -> void:
	l.position = Vector2(x, y)
	l.size = Vector2(w, 50)


## True for a touch that belongs to a button and not to the helm.
func on_button(p: Vector2) -> bool:
	return pause_button.get_global_rect().has_point(p) or sound_button.get_global_rect().has_point(p)


func set_sound(is_on: bool) -> void:
	sound_on = is_on
	sound_button.queue_redraw()


func _draw_speaker() -> void:
	var c := sound_button.size * 0.5 + Vector2(-6, 0)
	sound_button.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -6), c + Vector2(-5, -6), c + Vector2(5, -15), c + Vector2(5, 15), c + Vector2(-5, 6), c + Vector2(-13, 6)]), CREAM)
	if sound_on:
		sound_button.draw_arc(c + Vector2(6, 0), 8, -0.9, 0.9, 12, CREAM, 3.0, true)
		sound_button.draw_arc(c + Vector2(6, 0), 15, -0.9, 0.9, 16, CREAM, 3.0, true)
	else:
		sound_button.draw_line(c + Vector2(11, -7), c + Vector2(25, 7), ORANGE, 4.0, true)
		sound_button.draw_line(c + Vector2(25, -7), c + Vector2(11, 7), ORANGE, 4.0, true)


## s: everything the dials need this frame.
func update(dt: float, s: Dictionary) -> void:
	_message -= dt
	labels.message.visible = _message > 0.0
	labels.sub.visible = _message > 0.0
	labels.score.text = str(s.score)
	labels.combo.text = "%d x %d" % [s.pending, s.combo] if s.combo > 0 else ""
	labels.time.text = s.clock
	labels.best.text = s.record
	labels.split.text = "" if is_nan(s.split) else "%+.1f s" % s.split
	labels.split.add_theme_color_override("font_color", Color(0.62, 0.95, 0.66) if s.split < 0.0 else Color(1.0, 0.72, 0.50))
	_ghost = s.ghost
	labels.count.text = s.count
	_speed = lerpf(_speed, s.speed * 3.6, 1.0 - exp(-8.0 * dt))
	_flow = lerpf(_flow, s.boat.flow, 1.0 - exp(-10.0 * dt))
	_boost = s.boat.boost > 0.0
	_boat = s.boat.pos
	_yaw = s.boat.vel_yaw
	_show_next = s.show_next
	_next = s.target
	_progress = s.progress
	var m: ShaderMaterial = mini.material
	m.set_shader_parameter("at", (_boat - Map.origin) / Map.size)
	m.set_shader_parameter("turn", _yaw)
	m.set_shader_parameter("span", Vector2(330, 330) / Map.size)
	dial.queue_redraw()
	mini_mark.queue_redraw()


static func clock(t: float) -> String:
	return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]


func _draw_dial() -> void:
	var w := dial.size.x
	dial.draw_style_box(_style(Color(INK, 0.62), 22, 0), Rect2(Vector2.ZERO, dial.size))
	dial.draw_string(_font, Vector2(20, 46), "%d" % roundi(_speed), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, CREAM)
	dial.draw_string(_font, Vector2(100, 44), "km/u", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(CREAM, 0.75))
	var word := "BOOST" if _boost else (s_line if _flow > 0.75 else "FLOW")
	dial.draw_string(_font, Vector2(w - 160, 44), word, HORIZONTAL_ALIGNMENT_RIGHT, 140, 18, ORANGE if _boost or _flow > 0.75 else Color(CREAM, 0.75))
	var bar := Rect2(20, 58, w - 40, 12)
	dial.draw_style_box(_style(Color(1, 1, 1, 0.16), 6, 0), bar)
	if _flow > 0.03:
		dial.draw_style_box(_style(Color(0.36, 0.78, 0.72).lerp(ORANGE, smoothstep(0.5, 1.0, _flow)), 6, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * _flow, 12), 12)))


func _draw_marks() -> void:
	var c := mini_mark.size * 0.5
	if _show_next:
		var d := (_next - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		mini_mark.draw_circle(c + d.limit_length(c.x * 0.86), 8.0, INK)
		mini_mark.draw_circle(c + d.limit_length(c.x * 0.86), 6.0, ORANGE)
		mini_mark.draw_arc(c, c.x * 0.965, -PI / 2, -PI / 2 + TAU * _progress, 48, ORANGE, 6.0, true)
	if _ghost != null:
		var g: Vector2 = (_ghost - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		mini_mark.draw_circle(c + g.limit_length(c.x * 0.86), 7.0, INK)
		mini_mark.draw_circle(c + g.limit_length(c.x * 0.86), 5.0, Color(0.72, 0.93, 1.0))
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, 9), c + Vector2(0, 4), c + Vector2(-9, 9)]), INK)
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 6), c + Vector2(0, 2), c + Vector2(-6, 6)]), Color.WHITE)
