extends CanvasLayer
## Everything drawn over the game: dials, minimap, menus.

const Map = preload("res://scripts/map.gd")
const Controls = preload("res://scripts/controls.gd")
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

const RUSH := "
shader_type canvas_item;
uniform float power = 0.0;
uniform float t = 0.0;
uniform float ratio = 1.8;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void fragment() {
	// Streaks that shoot from the horizon to the edges of the screen; the middle stays clear.
	vec2 q = (UV - vec2(0.5, 0.42)) * vec2(ratio, 1.0) / max(min(ratio, 1.0), 0.6);
	float r = length(q);
	float a = (atan(q.y, q.x) / 6.28318 + 0.5) * 110.0;
	float id = floor(a);
	float run = fract(hash(id) + t * (0.9 + 0.9 * hash(id + 3.0)));
	float across = smoothstep(0.5, 0.05, abs(fract(a) - 0.5));
	float along = 1.0 - smoothstep(0.02, 0.22, abs(r - 0.35 - 1.25 * run));
	float edge = smoothstep(0.42, 0.95, r);
	COLOR = vec4(1.0, 0.98, 0.94, across * along * edge * step(0.45, hash(id + 7.0)) * power * 0.55);
}
"

signal play(race: bool)
signal choose(mode: String, kind: String)
signal choose_board(board: String)
signal paused(on: bool)
signal sound
signal radio

var root: Control
var play_ui: Control
var mini: ColorRect
var mini_mark: Control
var dial: Control
var pause_button: Button
var sound_button: Button
var sound_on := true
var radio_button: Button
var radio_name: Label
var radio_words: Label
var _station := -1
## Seconds that the radio line stays up when nothing plays.
var _radio_show := 0.0
var menu: Control
var card: VBoxContainer
var middle: BoxContainer
var panel: PanelContainer
var labels := {}
var rush: ColorRect
var thumbs: Control
## Seconds left of the picture that explains the thumbs.
var hint := 0.0
var _touches: Array = []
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
## Others on the map: [place, colour, size]. And who is after you: [text, 0..1 how close, colour], or empty.
var _dots: Array = []
var _alarm: Array = []
var siren: Control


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
	rush = ColorRect.new()
	rush.set_anchors_preset(Control.PRESET_FULL_RECT)
	rush.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := ShaderMaterial.new()
	lines.shader = Shader.new()
	lines.shader.code = RUSH
	rush.material = lines
	play_ui.add_child(rush)
	thumbs = Control.new()
	thumbs.set_anchors_preset(Control.PRESET_FULL_RECT)
	thumbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumbs.draw.connect(_draw_thumbs)
	play_ui.add_child(thumbs)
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
	siren = Control.new()
	siren.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren.draw.connect(_draw_alarm)
	play_ui.add_child(siren)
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
	radio_button = _button("II", false)
	radio_button.text = ""
	radio_button.pressed.connect(radio.emit)
	radio_button.draw.connect(_draw_radio)
	root.add_child(radio_button)
	radio_name = _label(19, 0, 7)
	radio_words = _label(21, 0, 8)
	radio_words.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	radio_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(radio_name)
	root.add_child(radio_words)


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
func show_start(mode: String, kind: String, types: Dictionary, plank: String, boards: Dictionary, record: String) -> void:
	_clear(true)
	var t := _label(38, 1, 0)
	t.text = "Weerribben"
	card.add_child(t)
	var row := _row()
	row.add_child(_pick("Zelf varen", mode == "boat", 24, 250, choose.emit.bind("boat", kind)))
	row.add_child(_pick("Achter de boot", mode == "board", 24, 250, choose.emit.bind("board", kind)))
	var type: Dictionary = types[kind]
	if mode == "board":
		row = _row()
		for k in boards:
			row.add_child(_pick(boards[k].name, k == plank, 18, 119, choose_board.emit.bind(k)))
	row = _row()
	for k in types:
		row.add_child(_pick(types[k].name, k == kind, 21, 163, choose.emit.bind(mode, k)))
	var info := _label(20, 1, 0)
	info.text = type.info if mode == "boat" else boards[plank].info + " Je maat vaart de " + type.name.to_lower() + "."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(510, 56)
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.modulate.a = 0.88
	card.add_child(info)
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(510, 84 if mode == "boat" else 57)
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
	foot.text = (record + "\n" if record else "") + "Kaart: Kadaster, AHN en Beeldmateriaal Nederland, via PDOK. Huizen: 3DBAG"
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
	siren.size = Vector2(340, 58)
	siren.position = Vector2(s.x * 0.5 - 170, my + (262.0 if tall else 0.0))
	dial.size = Vector2(300, 84)
	dial.position = Vector2(s.x * 0.5 - 150, s.y - (150 if tall else 104))
	pause_button.size = Vector2(72, 72)
	pause_button.position = Vector2(mx, my + (104 if tall else 96))
	sound_button.size = pause_button.size
	sound_button.position = pause_button.position + Vector2(84, 0)
	radio_button.size = pause_button.size
	radio_button.position = pause_button.position + Vector2(168, 0)
	_place(radio_name, mx + 2, pause_button.position.y + 80, 420)
	_place(radio_words, mx + 2, pause_button.position.y + 106, 330)
	_place(labels.split, s.x - mx - d - 316, my + 80, 300)


func _place(l: Label, x: float, y: float, w: float) -> void:
	l.position = Vector2(x, y)
	l.size = Vector2(w, 50)


## Shows where to put your thumbs, and a soft ring under each thumb.
func _draw_thumbs() -> void:
	var s := thumbs.size
	var a := clampf(hint, 0.0, 1.0)
	if a > 0.0:
		for side in [0, 1]:
			var w := s.x * 0.26
			var x: float = s.x - w if side else 0.0
			for z in [[0.42, 0.64, 0.17, "flauwe bocht"], [0.655, 0.97, 0.30, "scherpe bocht"]]:
				var box := Rect2(x + 14, s.y * z[0], w - 28, s.y * (z[1] - z[0]))
				thumbs.draw_style_box(_style(Color(CREAM, z[2] * a), 26, 0), box)
				var words: PackedStringArray = z[3].split(" ")
				for i in 2:
					thumbs.draw_string_outline(_font, Vector2(box.position.x, box.get_center().y + i * 30 - 4), words[i], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, 8, Color(INK, 0.7 * a))
					thumbs.draw_string(_font, Vector2(box.position.x, box.get_center().y + i * 30 - 4), words[i], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, Color(CREAM, a))
		var y := s.y * (0.238 if tall else 0.13)
		var line := "Beide duimen tegelijk: springen"
		thumbs.draw_string_outline(_font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, 9, Color(INK, 0.75 * a))
		thumbs.draw_string(_font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, Color(1.0, 0.76, 0.32, a))
	for f in _touches:
		var hard := absf(Controls.strength(f.pos, s))
		thumbs.draw_arc(f.pos, 62, 0, TAU, 40, Color(CREAM.lerp(ORANGE, hard), 0.20 + 0.25 * hard), 5.0 + 5.0 * hard, true)


## True for a touch that belongs to a button and not to the helm.
func on_button(p: Vector2) -> bool:
	return pause_button.get_global_rect().has_point(p) or sound_button.get_global_rect().has_point(p) or radio_button.get_global_rect().has_point(p)


func show_radio(seconds: float) -> void:
	_radio_show = seconds


func set_radio(dt: float, station: int, text: Array, may: bool) -> void:
	_radio_show = maxf(0.0, _radio_show - dt)
	if station != _station:
		_station = station
		radio_button.queue_redraw()
	# The menu of an upright phone needs the room itself.
	radio_name.visible = may and (station >= 0 or _radio_show > 0.0)
	radio_words.visible = radio_name.visible
	radio_name.text = text[0]
	radio_words.text = text[1]


func _draw_radio() -> void:
	var c := radio_button.size * 0.5
	var ink := CREAM if _station >= 0 else Color(CREAM, 0.55)
	radio_button.draw_line(c + Vector2(-10, -9), c + Vector2(12, -22), ink, 3.0, true)
	radio_button.draw_style_box(_style(ink, 6, 0), Rect2(c + Vector2(-20, -9), Vector2(40, 26)))
	radio_button.draw_circle(c + Vector2(-9, 4), 7.5, INK)
	radio_button.draw_circle(c + Vector2(-9, 4), 3.0, ink)
	radio_button.draw_rect(Rect2(c + Vector2(3, -3), Vector2(12, 4)), ORANGE if _station >= 0 else INK)
	radio_button.draw_rect(Rect2(c + Vector2(3, 6), Vector2(12, 3)), INK)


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
	hint = maxf(0.0, hint - dt)
	_touches = s.touches
	thumbs.queue_redraw()
	rush.visible = s.rush > 0.03
	rush.material.set_shader_parameter("power", s.rush)
	rush.material.set_shader_parameter("t", s.boat.time)
	rush.material.set_shader_parameter("ratio", rush.size.x / maxf(rush.size.y, 1.0))
	labels.message.visible = _message > 0.0
	labels.sub.visible = _message > 0.0
	labels.score.text = str(s.score)
	labels.combo.text = "%d x %d" % [s.pending, s.combo] if s.combo > 0 else ""
	labels.time.text = s.clock
	labels.best.text = s.record
	labels.split.text = "" if is_nan(s.split) else "%+.1f s" % s.split
	labels.split.add_theme_color_override("font_color", Color(0.62, 0.95, 0.66) if s.split < 0.0 else Color(1.0, 0.72, 0.50))
	_ghost = s.ghost
	_dots = s.dots
	_alarm = s.alarm
	siren.visible = not _alarm.is_empty()
	siren.queue_redraw()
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


## Who is chasing you, and how close.
func _draw_alarm() -> void:
	if _alarm.is_empty():
		return
	siren.draw_style_box(_style(Color(INK, 0.72), 18, 0), Rect2(Vector2.ZERO, siren.size))
	siren.draw_string(_font, Vector2(0, 32), _alarm[0], HORIZONTAL_ALIGNMENT_CENTER, siren.size.x, 23, CREAM)
	var bar := Rect2(20, 42, siren.size.x - 40, 8)
	siren.draw_style_box(_style(Color(1, 1, 1, 0.16), 4, 0), bar)
	siren.draw_style_box(_style(_alarm[2], 4, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * clampf(_alarm[1], 0.0, 1.0), 8.0), 8)))


func _draw_marks() -> void:
	var c := mini_mark.size * 0.5
	if _show_next:
		var d := (_next - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		mini_mark.draw_circle(c + d.limit_length(c.x * 0.86), 8.0, INK)
		mini_mark.draw_circle(c + d.limit_length(c.x * 0.86), 6.0, ORANGE)
		mini_mark.draw_arc(c, c.x * 0.965, -PI / 2, -PI / 2 + TAU * _progress, 48, ORANGE, 6.0, true)
	for d in _dots:
		var q: Vector2 = ((d[0] as Vector2) - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		if q.length() < c.x * 0.93 or d[2] > 5.0:
			mini_mark.draw_circle(c + q.limit_length(c.x * 0.86), d[2] + 2.0, INK)
			mini_mark.draw_circle(c + q.limit_length(c.x * 0.86), d[2], d[1])
	if _ghost != null:
		var g: Vector2 = (_ghost - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		mini_mark.draw_circle(c + g.limit_length(c.x * 0.86), 7.0, INK)
		mini_mark.draw_circle(c + g.limit_length(c.x * 0.86), 5.0, Color(0.72, 0.93, 1.0))
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, 9), c + Vector2(0, 4), c + Vector2(-9, 9)]), INK)
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 6), c + Vector2(0, 2), c + Vector2(-6, 6)]), Color.WHITE)
