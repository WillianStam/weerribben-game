extends CanvasLayer
## Everything drawn over the game while you sail: dials, little map, buttons. The menus are in menus.gd.

const Map = preload("res://scripts/map.gd")
const Controls = preload("res://scripts/controls.gd")
const Look = preload("res://scripts/look.gd")
const Praise = preload("res://scripts/praise.gd")
const Menus = preload("res://scripts/menus.gd")
const Chores = preload("res://scripts/chores.gd")
const INK := Color(0.09, 0.13, 0.13)
const CREAM := Color(1.0, 0.96, 0.87)
const ORANGE := Color(1.0, 0.55, 0.13)

const MINI := "
shader_type canvas_item;
uniform sampler2D map : filter_linear, repeat_disable;
global uniform float snow;
uniform vec2 at;
uniform float turn;
uniform vec2 span;
void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q);
	vec2 p = vec2(q.x * cos(turn) + q.y * sin(turn), -q.x * sin(turn) + q.y * cos(turn));
	vec3 c = texture(map, at + p * span).rgb;
	// Green land turns white in the winter; water, roads and houses keep their colour.
	c = mix(c, vec3(0.88, 0.91, 0.95) * (0.80 + 0.35 * c.g), snow * smoothstep(0.02, 0.10, c.g - max(c.r, c.b)));
	c = mix(c, vec3(1.0, 0.96, 0.87), smoothstep(0.462, 0.470, r));
	COLOR = vec4(c, 0.94 * (1.0 - smoothstep(0.492, 0.5, r)));
}
"

const RUSH := "
shader_type canvas_item;
SCREEN
uniform float power = 0.0;
uniform float blur = 0.0;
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
	float line = across * along * edge * step(0.45, hash(id + 7.0)) * power * 0.55;
	COLOR = vec4(1.0, 0.98, 0.94, line);
SMEAR
}
"
## The edges of the picture are drawn out towards you, and get a little darker.
const SCREEN := "uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;"
const SMEAR := "
	float soft = smoothstep(0.34, 1.0, r) * blur;
	vec2 step_ = (UV - vec2(0.5, 0.42)) * -0.030 * soft;
	vec2 p = SCREEN_UV + step_ * hash(dot(floor(FRAGCOORD.xy), vec2(0.71, 1.37)));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) c += textureLod(screen, p + step_ * float(i), 0.0).rgb;
	c = c / 6.0 * (1.0 - 0.22 * soft);
	COLOR = vec4(mix(c, vec3(1.0, 0.98, 0.94), line), max(smoothstep(0.0, 0.08, soft), line));
"

signal paused(on: bool)
signal sound
signal radio
signal use
signal gas

var root: Control
var play_ui: Control
var mini: ColorRect
var mini_mark: Control
## Over the little map: a tap opens the big one.
var mini_button: Button
var look_button: Button
signal map
signal look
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
var _radio_said := ""
var menus: Menus
var praise: Praise
## The chase: how far the next star is, how often you shook them off and how often you must (0: no such goal).
var _chase: Array = [0.0, 0, 0]
var use_button: Button
var gas_button: Button
var _gear := 2
## What a phone keeps free itself: left, top, right, bottom, in our own measure. Negative: unknown.
var room := Vector4(-1, -1, -1, -1)
var _item := ""
## The police game: stars on, stars at most, how nearly caught, or empty.
var _heat: Array = []
var heat: Control
## See pursuit.hiding(), and where they are looking: [place, metres].
var _hiding: Array = [0, 0.0]
var _zone: Array = []
var goal: Label
var goal_back: Control
var _goal_style: StyleBoxFlat
var _goal_box := Rect2()
## Prints of what just happened.
var album: Control
var chores: Control
var labels := {}
var rush: ColorRect
var _plain: ShaderMaterial
var _smear: ShaderMaterial
var thumbs: Control
## Seconds left of the picture that explains the thumbs.
var hint := 0.0
var oars := false          # in the canoe: tapping instead of steering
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
var _font: Font
## Others on the map: [place, colour, size]. And who is after you: [text, 0..1 how close, colour], or empty.
var _dots: Array = []
var _cones: Array = []
var _way := PackedVector2Array()
var _alarm: Array = []
var siren: Control


func build() -> void:
	_font = Look.big()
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
	lines.shader.code = RUSH.replace("SCREEN\n", "").replace("SMEAR\n", "")
	rush.material = lines
	_plain = lines
	_smear = ShaderMaterial.new()
	_smear.shader = Shader.new()
	_smear.shader.code = RUSH.replace("SCREEN\n", SCREEN + "\n").replace("SMEAR\n", SMEAR)
	play_ui.add_child(rush)
	thumbs = Control.new()
	thumbs.set_anchors_preset(Control.PRESET_FULL_RECT)
	thumbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumbs.draw.connect(_draw_thumbs)
	play_ui.add_child(thumbs)
	for d in [["score", 40, 0], ["combo", 28, 0], ["time", 40, 2], ["best", 22, 2], ["split", 26, 2], ["message", 46, 1], ["sub", 26, 1], ["gain", 28, 1], ["count", 130, 1]]:
		labels[d[0]] = _label(d[1], d[2])
		play_ui.add_child(labels[d[0]])
	labels.combo.add_theme_color_override("font_color", Color(1.0, 0.76, 0.32))
	labels.gain.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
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
	m.set_shader_parameter("map", Map.picture("minimap.png"))
	mini.material = m
	play_ui.add_child(mini)
	mini_mark = Control.new()
	mini_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_mark.draw.connect(_draw_marks)
	mini.add_child(mini_mark)
	mini_mark.use_parent_material = false
	mini_button = Button.new()
	mini_button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]: mini_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mini_button.pressed.connect(map.emit)
	play_ui.add_child(mini_button)
	siren = Control.new()
	siren.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren.draw.connect(_draw_alarm)
	play_ui.add_child(siren)
	heat = Control.new()
	heat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat.draw.connect(_draw_heat)
	play_ui.add_child(heat)
	# A dark strip behind it, as wide as the words: readable over reed, clouds and sails.
	goal_back = Control.new()
	goal_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_back.draw.connect(func(): if _goal_box.size.x > 0.0: goal_back.draw_style_box(_goal_style, _goal_box))
	play_ui.add_child(goal_back)
	_goal_style = _style(Color(INK, 0.50), 16, 0)
	goal = _label(24, 1)
	play_ui.add_child(goal)
	use_button = _round()
	use_button.pressed.connect(use.emit)
	use_button.draw.connect(func(): Look.icon(use_button, _item, use_button.size * 0.5, 1.7, INK))
	for state in ["normal", "hover", "pressed"]: use_button.add_theme_stylebox_override(state, _style(ORANGE if state != "pressed" else ORANGE.darkened(0.2), 60, 0))
	play_ui.add_child(use_button)
	gas_button = _round()
	gas_button.pressed.connect(gas.emit)
	gas_button.draw.connect(func():
		# Three arrows, as many lit as you sail fast.
		var c := gas_button.size * 0.5
		var pen := Look.Pen.new()
		for i in 3:
			var p := c + Vector2(-20 + i * 14, -11)
			pen.draw_polyline(PackedVector2Array([p + Vector2(0, -12), p + Vector2(11, 0), p + Vector2(0, 12)]), Color(CREAM, 0.22) if i > _gear else CREAM if _gear == 2 else Color(0.55, 0.92, 0.70), 5.0, true)
		pen.flush(gas_button)
		gas_button.draw_string(_font, Vector2(0, gas_button.size.y - 13), tr(["Stapvoets", "Rustig", "Stevig" if oars else "Vol gas"][_gear]), HORIZONTAL_ALIGNMENT_CENTER, gas_button.size.x, 17, CREAM))
	play_ui.add_child(gas_button)
	pause_button = _round()
	pause_button.pressed.connect(func(): paused.emit(true))
	pause_button.draw.connect(func(): Look.icon(pause_button, "pauze", pause_button.size * 0.5, 1.0, CREAM))
	play_ui.add_child(pause_button)
	sound_button = _round()
	sound_button.pressed.connect(sound.emit)
	sound_button.draw.connect(func(): Look.icon(sound_button, "luid" if sound_on else "stil", sound_button.size * 0.5, 1.0, CREAM))
	play_ui.add_child(sound_button)
	radio_button = _round()
	radio_button.pressed.connect(radio.emit)
	radio_button.draw.connect(func(): Look.icon(radio_button, "radio", radio_button.size * 0.5 + Vector2(0, 2), 1.0, CREAM if _station >= 0 else Color(CREAM, 0.5)))
	play_ui.add_child(radio_button)
	look_button = _round()
	look_button.pressed.connect(look.emit)
	look_button.draw.connect(func(): Look.icon(look_button, "oog", look_button.size * 0.5, 1.0, CREAM))
	play_ui.add_child(look_button)
	radio_name = _label(19, 0, 7)
	radio_words = _label(21, 0, 8)
	for l in [radio_name, radio_words, goal]: l.add_theme_font_override("font", Look.body())
	radio_words.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	radio_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play_ui.add_child(radio_name)
	play_ui.add_child(radio_words)
	album = preload("res://scripts/album.gd").new()
	play_ui.add_child(album)
	chores = Chores.new()
	play_ui.add_child(chores)
	praise = Praise.new()
	play_ui.add_child(praise)
	menus = Menus.new()
	root.add_child(menus)


func show_gas(may: bool, gear: int) -> void:
	gas_button.visible = may
	if gear != _gear:
		_gear = gear
		gas_button.queue_redraw()


func _round() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(state, _style(Color(INK, 0.66 if state != "pressed" else 0.9), 24, 0))
	return b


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
	l.add_theme_color_override("font_outline_color", Color(INK, 0.92))
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = align as HorizontalAlignment
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func menu_open(yes: bool) -> void:
	play_ui.visible = not yes


func say(text: String, sub := "") -> void:
	labels.message.text = text
	labels.sub.text = sub
	_fit()
	# Longer sentences stay longer.
	_message = 1.7 + 0.02 * maxf(0.0, sub.length() - 14.0)


## Lying down, the words stand between the buttons and the little map; upright between the edges. Too long: a size smaller.
func _fit() -> void:
	var wide: float = play_ui.size.x if play_ui.size.x > 0.0 else 1280.0
	var free: float = wide - 40.0 if tall else 2.0 * minf(wide * 0.5 - look_button.position.x - look_button.size.x, mini.position.x - wide * 0.5) - 24.0
	var size := 46
	# In big steps: every size is a new set of letters to be drawn, see klaar.gd.
	while size > 28 and _font.get_string_size(tr(labels.message.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > free: size -= 6
	labels.message.add_theme_font_size_override("font_size", size)
	# What stands under it may come under the buttons, but not under the chores.
	var under: float = _font.get_string_size(tr(labels.sub.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	# Upright a long hint goes over two lines, as even as it gets.
	if tall and under > free and not "\n" in labels.sub.text:
		var s: String = labels.sub.text
		var cut := -1
		for i in s.length(): if s[i] == " " and (cut < 0 or absi(i - s.length() / 2) < absi(cut - s.length() / 2)): cut = i
		if cut > 0: labels.sub.text = s.substr(0, cut) + "\n" + s.substr(cut + 1)
		size = 26
		while size > 20 and _font.get_multiline_string_size(tr(labels.sub.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > free: size -= 3
		labels.sub.add_theme_font_size_override("font_size", size)
	else: labels.sub.add_theme_font_size_override("font_size", 26)
	_wide_words = not tall and wide * 0.5 + under * 0.5 + 10.0 > chores.position.x
var _wide_words := false


## What klaar.gd has to draw beforehand and does not find by looking around: the other sizes of the big words, and the smear.
func spare() -> Array:
	var all := []
	for d in [["message", [46, 40, 34, 28]], ["sub", [26, 23, 20]]]:
		for size in d[1]:
			var l := _label(size, 1)
			l.name = "maat_%d" % size
			all.append(l)
	var r := ColorRect.new()
	r.material = _smear
	var r2 := ColorRect.new()
	r2.material = _plain
	return all + [r, r2]


## A few points for something small: a line just above the speedometer. The middle of the screen is for what matters.
var _gain := 0.0
func gain(text: String, points: int) -> void:
	labels.gain.text = "%s  +%d" % [text, points]
	_gain = 1.4


func layout(s: Vector2, is_tall: bool) -> void:
	tall = is_tall
	praise.tall = is_tall
	# Room for the notch: beside the screen in landscape, above it in portrait.
	var mx := 28.0 if tall else 76.0
	var my := 84.0 if tall else 22.0
	var low := 0.0
	if room.x >= 0.0:
		mx = maxf(28.0, maxf(room.x, room.z) + 10.0)
		my = maxf(22.0, room.y + (14.0 if tall else 6.0))
		low = room.w * 0.4 if tall else 0.0
	menus.edge = Vector2(mx, my)
	var d := 190.0 if tall else 180.0
	_place(labels.score, mx, my, s.x * 0.4)
	_place(labels.combo, mx, my + 50, s.x * 0.4)
	mini.size = Vector2(d, d)
	mini.position = Vector2(s.x - mx - d, my)
	mini_mark.size = mini.size
	mini_button.position = mini.position
	mini_button.size = mini.size
	_place(labels.time, s.x - mx - d - 316, my, 300)
	_place(labels.best, s.x - mx - d - 316, my + 50, 300)
	# Upright it stays clear of the three chores under the little map.
	var text_y := maxf(s.y * 0.27, my + d + 172.0) if tall else s.y * 0.20
	_place(labels.message, 0, text_y, s.x)
	_place(labels.sub, 0, text_y + 58, s.x)
	_place(labels.gain, 0, s.y - 170, s.x)
	_place(labels.count, 0, maxf(s.y * 0.385, text_y + 104.0) if tall else s.y * 0.36, s.x)
	siren.size = Vector2(340, 58)
	siren.position = Vector2(s.x * 0.5 - 170, my + (262.0 if tall else 0.0))
	dial.size = Vector2(300, 84)
	dial.position = Vector2(s.x * 0.5 - 150, s.y - (112 + low if tall else 104.0))
	pause_button.size = Vector2(72, 72)
	pause_button.position = Vector2(mx, my + (104 if tall else 96))
	sound_button.size = pause_button.size
	sound_button.position = pause_button.position + Vector2(84, 0)
	radio_button.size = pause_button.size
	radio_button.position = pause_button.position + Vector2(168, 0)
	look_button.size = pause_button.size
	look_button.position = pause_button.position + Vector2(252, 0)
	_place(radio_name, mx + 2, pause_button.position.y + 80, s.x - 2 * mx - 388 if tall else 420.0)
	radio_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	radio_name.clip_text = true
	_place(radio_words, mx + 2, pause_button.position.y + 106, s.x - 2 * mx - 388 if tall else 330.0)
	_place(labels.split, s.x - mx - d - 316, my + 80, 300)
	heat.size = Vector2(320, 74)
	heat.position = Vector2(s.x * 0.5 - 160, my + (196.0 if tall else -4.0))
	_place(goal, s.x * 0.5 - 300, my + (290.0 if tall else 90.0), 600)
	_strip()
	use_button.size = Vector2(112, 112)
	use_button.position = Vector2(s.x * 0.5 - 56, dial.position.y - 128) if tall else Vector2(dial.position.x + dial.size.x + 18, s.y - my - 112)
	gas_button.size = Vector2(104, 84)
	gas_button.position = dial.position + Vector2(-116, 0)
	album.size = Vector2(240 if is_tall else 300, 220 if is_tall else 260)
	album.position = Vector2(mx, s.y * 0.335 if is_tall else s.y - 330.0)
	chores.size = Vector2(376 if tall else 390, 150)
	chores.position = Vector2(s.x - mx - chores.size.x, my + d + 12)
	menus.tall = tall
	menus.view = s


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
			for z in [[0.42, 0.97, 0.26, "tik links" if side == 0 else "tik rechts"]] if oars else [[0.42, 0.64, 0.17, "flauwe bocht"], [0.655, 0.97, 0.30, "scherpe bocht"]]:
				var box := Rect2(x + 14, s.y * z[0], w - 28, s.y * (z[1] - z[0]))
				thumbs.draw_style_box(_style(Color(CREAM, z[2] * a), 26, 0), box)
				var words: PackedStringArray = z[3].split(" ")
				for i in 2:
					thumbs.draw_string_outline(_font, Vector2(box.position.x, box.get_center().y + i * 30 - 4), tr(words[i]), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, 8, Color(INK, 0.7 * a))
					thumbs.draw_string(_font, Vector2(box.position.x, box.get_center().y + i * 30 - 4), tr(words[i]), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, Color(CREAM, a))
		# Lying down it sits between the thumbs, just above the speed: the top is full of words already.
		var y: float = labels.message.position.y + 130.0 if tall else dial.position.y - 22.0
		var line := ("Om en om, op de maat" if oars else "Beide duimen tegelijk: springen") if not heat.visible and not praise.busy() and praise.aside < 0.1 and not _asked(y) and not (oars and _message > 0.0) else ""
		thumbs.draw_string_outline(_font, Vector2(0, y), tr(line), HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, 9, Color(INK, 0.75 * a))
		thumbs.draw_string(_font, Vector2(0, y), tr(line), HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, Color(1.0, 0.76, 0.32, a))
	for f in _touches:
		var hard := absf(Controls.strength(f.pos, s))
		thumbs.draw_arc(f.pos, 62, 0, TAU, 40, Color(CREAM.lerp(ORANGE, hard), 0.20 + 0.25 * hard), 5.0 + 5.0 * hard, true)


## Is there a big button in the middle, where the hint would be?
func _asked(y: float) -> bool:
	for b in play_ui.get_children():
		if b is Button and b.visible and b.size.x > 250.0 and b.position.y < y + 8.0 and b.position.y + b.size.y > y - 34.0: return true
	return false


## True for a touch that belongs to a button and not to the helm.
var extra: Array = []      # more buttons, of a lesson
func on_button(p: Vector2) -> bool:
	return ([pause_button, sound_button, radio_button, use_button, gas_button, look_button, mini_button] + extra).any(func(b): return b.is_visible_in_tree() and b.get_global_rect().grow(6).has_point(p))


func show_radio(seconds: float) -> void:
	_radio_show = seconds


func set_radio(dt: float, station: int, text: Array, may: bool) -> void:
	# A message in the middle of the screen goes first; the name of the song waits.
	var wait: bool = labels.message.visible or tall and heat.visible
	if not wait: _radio_show = maxf(0.0, _radio_show - dt)
	if station != _station:
		_station = station
		radio_button.queue_redraw()
	# The menu of an upright phone needs the room itself.
	# A new song says its name for a moment; what the presenter says stays as long as they talk.
	var name_now: String = text[0] + (text[1] if text[1].begins_with("(") else "")
	if name_now != _radio_said:
		_radio_said = name_now
		if station >= 0: _radio_show = maxf(_radio_show, 6.0)
	var talks: bool = station >= 0 and text[1] != "" and not text[1].begins_with("(")
	radio_name.visible = may and not wait and (talks or _radio_show > 0.0)
	radio_words.visible = radio_name.visible
	# Upright there is room to the right as long as the three chores are away; then it stays clear of the line with the goal.
	if tall and radio_words.visible: radio_words.size.x = play_ui.size.x - 2.0 * radio_words.position.x - (388.0 if chores.visible else 0.0)
	# Two lines: the goal comes right under it.
	radio_words.max_lines_visible = 2 if tall and not chores.visible else -1
	radio_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for l in [radio_name, radio_words]: l.modulate.a = 1.0 if talks else clampf(_radio_show * 2.0, 0.0, 1.0)
	radio_name.text = text[0]
	radio_words.text = text[1]


func set_sound(is_on: bool) -> void:
	sound_on = is_on
	sound_button.queue_redraw()


func _strip() -> void:
	var lines: PackedStringArray = goal.text.split("\n")
	var wide := 0.0
	for l in lines: wide = maxf(wide, goal.get_theme_font("font").get_string_size(tr(l), HORIZONTAL_ALIGNMENT_LEFT, -1, goal.get_theme_font_size("font_size")).x)
	var high := goal.get_minimum_size().y
	_goal_box = Rect2(goal.position.x + goal.size.x * 0.5 - minf(wide, goal.size.x) * 0.5 - 16, goal.position.y - 4, minf(wide, goal.size.x) + 32, high + 8) if goal.text != "" else Rect2()
	goal_back.queue_redraw()


## s: everything the dials need this frame.
var _split_ink := Color.BLACK
var _dial_shows := []
func update(dt: float, s: Dictionary) -> void:
	praise.pin = s.pin
	praise.danger = s.danger
	praise.tick(dt)
	# Whatever was said waits until the banner is gone.
	if not praise.busy(): _message -= dt
	hint = maxf(0.0, hint - dt)
	_touches = s.touches
	thumbs.queue_redraw()
	rush.visible = s.rush > 0.03 or s.blur > 0.03
	# Reading back the picture costs something: only when it shows.
	rush.material = _smear if s.blur > 0.03 else _plain
	rush.material.set_shader_parameter("blur", s.blur)
	rush.material.set_shader_parameter("power", s.rush)
	rush.material.set_shader_parameter("t", s.boat.time)
	rush.material.set_shader_parameter("ratio", rush.size.x / maxf(rush.size.y, 1.0))
	labels.message.visible = _message > 0.0 and not praise.busy()
	labels.sub.visible = labels.message.visible
	chores.aside = _wide_words and labels.sub.visible
	_gain = maxf(0.0, _gain - dt)
	labels.gain.visible = _gain > 0.0
	if _gain > 0.0:
		labels.gain.modulate.a = minf(1.0, _gain * 3.0)
		labels.gain.position.y = (use_button.position.y if tall and use_button.visible else dial.position.y) - 50.0 - 10.0 * exp(-12.0 * (1.4 - _gain))
	labels.score.text = str(s.score)
	labels.combo.text = "%d x %d" % [s.pending, s.combo] if s.combo > 0 else ""
	labels.time.text = s.clock
	labels.best.text = s.record
	labels.split.text = "" if is_nan(s.split) else "%+.1f s" % s.split
	var ink := Color(0.62, 0.95, 0.66) if s.split < 0.0 else Color(1.0, 0.72, 0.50)
	if ink != _split_ink:
		_split_ink = ink
		labels.split.add_theme_color_override("font_color", ink)
	_ghost = s.ghost
	_dots = s.dots
	_cones = s.get("cones", [])
	_way = s.get("way", PackedVector2Array())
	# Lying still: say so, and say how to get going again.
	if s.get("anchor", "") != "":
		if _message <= 0.3 or s.get("still", "") == "BEET!":
			labels.message.text = s.get("still", "Stil")
			labels.sub.text = s.anchor
			_message = 0.25
	_alarm = s.alarm
	siren.visible = not _alarm.is_empty()
	_heat = s.heat
	_hiding = s.hiding
	_zone = s.zone
	_chase = s.chase
	heat.visible = not _heat.is_empty()
	heat.queue_redraw()
	if goal.text != s.goal:
		goal.text = s.goal
		_strip()
	# At the start the title says it already.
	goal.visible = not labels.message.visible or labels.sub.text == "" or not s.get("wait", false)
	# Upright the stars of a chase and the line of what you are doing stand where the little jobs are: those can wait.
	if tall and chores.visible and (heat.visible or goal.text != ""): chores.hide_now()
	# White, orange, red: what lies on the barge has a hard time.
	var tight: float = s.get("strain", 0.0)
	var tint := Color.WHITE.lerp(Color(1.0, 0.66, 0.22), smoothstep(0.55, 0.85, tight)).lerp(Color(1.0, 0.34, 0.24), smoothstep(0.9, 1.1, tight))
	goal.modulate = Color(tint, goal.modulate.a)
	# The big card says the same thing.
	goal.modulate.a = move_toward(goal.modulate.a, 0.0 if praise.busy() else 1.0, 5.0 * dt)
	goal_back.visible = goal.visible
	goal_back.modulate.a = goal.modulate.a
	if _item != s.item:
		_item = s.item
		use_button.queue_redraw()
	use_button.visible = _item != ""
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
	var shows := [roundi(_speed), roundi(_flow * 90.0), _boost, _chase, _progress, s_line]
	if shows != _dial_shows:
		_dial_shows = shows
		dial.queue_redraw()
	mini_mark.queue_redraw()


static func clock(t: float) -> String:
	return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]


func _draw_dial() -> void:
	var w := dial.size.x
	dial.draw_style_box(_style(Color(INK, 0.62), 22, 0), Rect2(Vector2.ZERO, dial.size))
	dial.draw_string(_font, Vector2(20, 46), tr("%d" % roundi(_speed)), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, CREAM)
	dial.draw_string(_font, Vector2(100, 44), "km/u", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(CREAM, 0.75))
	var word := "BOOST" if _boost else (s_line if _flow > 0.75 else "FLOW")
	dial.draw_string(_font, Vector2(w - 160, 44), tr(word), HORIZONTAL_ALIGNMENT_RIGHT, 140, 18, ORANGE if _boost or _flow > 0.75 else Color(CREAM, 0.75))
	var bar := Rect2(20, 58, w - 40, 12)
	dial.draw_style_box(_style(Color(1, 1, 1, 0.16), 6, 0), bar)
	if _flow > 0.03:
		dial.draw_style_box(_style(Color(0.36, 0.78, 0.72).lerp(ORANGE, smoothstep(0.5, 1.0, _flow)), 6, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * _flow, 12), 12)))


## Who is chasing you, and how close.
func _draw_alarm() -> void:
	if _alarm.is_empty():
		return
	siren.draw_style_box(_style(Color(INK, 0.72), 18, 0), Rect2(Vector2.ZERO, siren.size))
	siren.draw_string(_font, Vector2(0, 32), tr(_alarm[0]), HORIZONTAL_ALIGNMENT_CENTER, siren.size.x, 23, CREAM)
	var bar := Rect2(20, 42, siren.size.x - 40, 8)
	siren.draw_style_box(_style(Color(1, 1, 1, 0.16), 4, 0), bar)
	siren.draw_style_box(_style(_alarm[2], 4, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * clampf(_alarm[1], 0.0, 1.0), 8.0), 8)))


## Five stars, and a bar that fills when they have nearly got you.
func _draw_heat() -> void:
	if _heat.is_empty(): return
	for i in 5 if _heat[0] >= 0 else 0:
		var full: bool = i < _heat[0]
		# The stars blink while they are looking for you, and are dim on quiet water.
		if _hiding[0] == 1 and full: full = fmod(Time.get_ticks_msec() * 0.001, 0.7) < 0.42
		# The next one fills up while they see you.
		if i == _heat[0] and _hiding[0] == 0 and _chase[0] > 0.02:
			heat.draw_arc(Vector2(40 + i * 60, 28), 27.0, -PI * 0.5, -PI * 0.5 + TAU * _chase[0], 28, INK, 9.0, true)
			heat.draw_arc(Vector2(40 + i * 60, 28), 27.0, -PI * 0.5, -PI * 0.5 + TAU * _chase[0], 28, Color(1.0, 0.35, 0.20), 5.0, true)
		var beat: float = 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012 + i) * float(full and _heat[1] > 0.4)
		Look.star(heat, Vector2(40 + i * 60, 28), 21.0 * beat, full)
	if _heat.size() > 3:
		# Somebody on board: how loose he stands, and under it the time you have left.
		var box := Rect2(10, 58, 300, 26)
		heat.draw_style_box(_style(Color(INK, 0.85), 11, 0), box.grow(4))
		heat.draw_style_box(_style(Color(0.45, 0.80, 0.25), 11, 0), Rect2(box.position, Vector2(maxf(box.size.x * minf(_heat[2], 1.0), 22), 26)))
		var red: float = fmod(Time.get_ticks_msec() * 0.001, 0.5)
		heat.draw_style_box(_style(Color(0.95, 0.20, 0.14).lerp(Color(1.0, 0.75, 0.2), red), 4, 0), Rect2(10, 91, maxf(300.0 * _heat[3], 8.0), 8))
		heat.draw_string_outline(_font, Vector2(10, 80), "SLINGER HEM ERAF", HORIZONTAL_ALIGNMENT_CENTER, 300, 22, 8, INK)
		heat.draw_string(_font, Vector2(10, 80), "SLINGER HEM ERAF", HORIZONTAL_ALIGNMENT_CENTER, 300, 22, CREAM)
	elif _hiding[0] > 0:
		var box := Rect2(20, 57, 280, 28)
		var c := Color(0.35, 0.62, 1.0) if _hiding[0] == 1 else Color(0.40, 0.78, 0.45)
		heat.draw_style_box(_style(Color(INK, 0.80), 12, 0), box.grow(3))
		heat.draw_style_box(_style(Color(c, 0.85), 12, 0), Rect2(box.position, Vector2(maxf(box.size.x * clampf(_hiding[1], 0.0, 1.0), 24), 28)))
		var words := "UIT BEELD: BLIJF WEG" if _hiding[0] == 1 else "RUSTIG WATER"
		heat.draw_string_outline(_font, Vector2(20, 79), tr(words), HORIZONTAL_ALIGNMENT_CENTER, 280, 21, 7, INK)
		heat.draw_string(_font, Vector2(20, 79), tr(words), HORIZONTAL_ALIGNMENT_CENTER, 280, 21, CREAM)
	elif _heat[1] > 0.01:
		# Full is caught. Sail away from them and it runs empty.
		var box := Rect2(20, 57, 280, 28)
		var shake := Vector2(sin(Time.get_ticks_msec() * 0.06) * 4.0 * smoothstep(0.6, 1.0, _heat[1]), 0)
		box.position += shake
		heat.draw_style_box(_style(Color(INK, 0.80), 12, 0), box.grow(3))
		heat.draw_style_box(_style(Color(1.0, 0.68, 0.15).lerp(Color(0.95, 0.12, 0.10), _heat[1]), 12, 0), Rect2(box.position, Vector2(maxf(box.size.x * _heat[1], 24), 28)))
		var words := "BIJNA GEPAKT!" if _heat[1] > 0.55 else ("TE DICHTBIJ" if _heat[0] >= 0 else "BLIJF ERNAAST")
		heat.draw_string_outline(_font, box.position + Vector2(0, 22), tr(words), HORIZONTAL_ALIGNMENT_CENTER, 280, 21, 7, INK)
		heat.draw_string(_font, box.position + Vector2(0, 22), tr(words), HORIZONTAL_ALIGNMENT_CENTER, 280, 21, CREAM)
	elif not _cones.is_empty() and _heat[0] >= 0:
		var seen: bool = _cones.any(func(k): return k[3])
		heat.draw_style_box(_style(Color(0.85, 0.14, 0.10, 0.88) if seen else Color(INK, 0.80), 12, 0), Rect2(50, 57, 220, 28))
		var eye := Vector2(74, 71)
		heat.draw_arc(eye + Vector2(0, 7), 13.0, PI * 1.18, PI * 1.82, 12, CREAM, 3.0, true)
		heat.draw_arc(eye - Vector2(0, 7), 13.0, PI * 0.18, PI * 0.82, 12, CREAM, 3.0, true)
		heat.draw_circle(eye, 4.0, CREAM)
		heat.draw_string(_font, Vector2(94, 79), tr("ZE ZIEN JE" if seen else "EVEN KWIJT"), HORIZONTAL_ALIGNMENT_CENTER, 166, 20, CREAM)


func _draw_marks() -> void:
	var c := mini_mark.size * 0.5
	# The race of today has a course of its own: show it.
	var line := PackedVector2Array()
	for p in _way:
		var q: Vector2 = (p - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		if q.length() < c.x * 0.92: line.append(c + q)
		else:
			if line.size() > 1: mini_mark.draw_polyline(line, Color(1.0, 0.86, 0.30, 0.9), 3.0, true)
			line.clear()
	if line.size() > 1: mini_mark.draw_polyline(line, Color(1.0, 0.86, 0.30, 0.9), 3.0, true)
	if _show_next:
		var d := (_next - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		_dot(c + d.limit_length(c.x * 0.86), 8.0, INK)
		_dot(c + d.limit_length(c.x * 0.86), 6.0, ORANGE)
		mini_mark.draw_arc(c, c.x * 0.965, -PI / 2, -PI / 2 + TAU * _progress, 48, ORANGE, 6.0, true)
	if not _zone.is_empty():
		var z: Vector2 = ((_zone[0] as Vector2) - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		var wide: float = minf(_zone[1] * mini_mark.size.x / 330.0, c.x * 0.92 - z.length())
		if wide > 4.0:
			_dot(c + z, wide, Color(0.30, 0.55, 1.0, 0.28))
			mini_mark.draw_arc(c + z, wide, 0, TAU, 32, Color(0.30, 0.55, 1.0, 0.8), 2.0, true)
	for k in _cones:
		var at: Vector2 = c + ((k[0] as Vector2) - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		if at.distance_to(c) > c.x * 0.93: continue
		var far: float = k[2] * mini_mark.size.x / 330.0
		var fan := PackedVector2Array([at])
		for i in 11:
			var a: float = k[1] + 1.05 * (i / 5.0 - 1.0)
			fan.append(c + (at + Vector2(-sin(a), -cos(a)).rotated(_yaw) * far - c).limit_length(c.x * 0.93))
		var tint := Color(1.0, 0.22, 0.15) if k[3] else Color(0.35, 0.62, 1.0)
		if not Geometry2D.triangulate_polygon(fan).is_empty(): mini_mark.draw_colored_polygon(fan, Color(tint, 0.34))
		mini_mark.draw_polyline(fan, Color(tint, 0.9), 2.0, true)
	for d in _dots:
		var q: Vector2 = ((d[0] as Vector2) - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		if q.length() < c.x * 0.93 or d[2] > 5.0:
			_dot(c + q.limit_length(c.x * 0.86), d[2] + 2.0, INK)
			_dot(c + q.limit_length(c.x * 0.86), d[2], d[1])
	if _ghost != null:
		var g: Vector2 = (_ghost - _boat).rotated(_yaw) * mini_mark.size.x / 330.0
		_dot(c + g.limit_length(c.x * 0.86), 7.0, INK)
		_dot(c + g.limit_length(c.x * 0.86), 5.0, Color(0.72, 0.93, 1.0))
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, 9), c + Vector2(0, 4), c + Vector2(-9, 9)]), INK)
	mini_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 6), c + Vector2(0, 2), c + Vector2(-6, 6)]), Color.WHITE)


## A dot on the little map. Stamped from one picture, all dots together are a single draw call.
func _dot(at: Vector2, r: float, colour: Color) -> void:
	mini_mark.draw_texture_rect(Look.disc(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, colour)
