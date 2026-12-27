extends Control
## All screens around the game. Each page is built anew, for an upright or a lying phone, and says with a signal what
## the player wants; main.gd decides what happens.

const Look = preload("res://scripts/look.gd")
const Rider = preload("res://scripts/rider.gd")
const Story = preload("res://scripts/story.gd")
const Map = preload("res://scripts/map.gd")
const Vissen = preload("res://scripts/vissen.gd")
const Nature = preload("res://scripts/nature.gd")
const Swipe = preload("res://scripts/swipe.gd")
const Colours = preload("res://scripts/colours.gd")

signal go(page: String)            # another page
signal mumble(who: String, letter: String, lift: float)
signal choose(mode: String, kind: String)
signal choose_board(board: String)
signal choose_tab(which: String)     # in the shed: boot, bouw, ik or plank
signal choose_slot(which: String)
signal choose_item(which: String)
signal choose_colour(index: int)
signal turn_stand(dx: float)
signal choose_mood(mood: String)
signal choose_level(level: String)
signal trick_with(what: String)    # who shows the tricks: the boat or a plank
signal news_go(what: String)
signal choose_place(k: String)
signal begin(what: String)         # race, vrij, jacht, run
signal play_job(index: int)
signal film_again(which, job: int)
signal lesson(id: String)
signal station(index: int)
signal setting(key: String, value: float)
signal clicked

var tall := false
var view := Vector2(1280, 720)
var page := ""
## The panel that must stay on screen; the tests look at it.
var panel: Control
var _shade: ColorRect
var _box: Control
var _talk: Array = []
var _line := 0
var _letters := 0.0
## Up to which letter you heard somebody talk, and who says what in a film.
var _heard := 0
var _film := ["", ""]
var _words: Label
var _after := Callable()
## Your own drawing: "jij" when you have just arrived, "jij2" once you belong here. main sets it.
var me := "jij"
var _stage: Control
## Who stands left (-1) and right (1) in a conversation: {who, art, t: since a new face, came: since coming in, lit}.
var _cast := {}
var _pop := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)   # it is in the tree already: without the offsets it would stay 0 by 0
	mouse_filter = MOUSE_FILTER_IGNORE
	_shade = ColorRect.new()
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)


## Free at the sides and at the top; hud.gd knows what the phone needs.
var edge := Vector2(70, 24)


func margins() -> Vector2:
	return edge


func close() -> void:
	page = ""
	if _box:
		remove_child(_box)
		_box.queue_free()
		_box = null
	_shade.color = Color(0, 0, 0, 0)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().disable_3d = false
	visible = false


const Chores = preload("res://scripts/chores.gd")
const LIST := 0.66
const SUNSET := preload("res://ui/lucht.jpg")
func _open(new_page: String, dark: float) -> void:
	close()
	visible = true
	page = new_page
	# Pages full of lists get the drawn sunset behind them. The village rests meanwhile: that saves the battery.
	var art: bool = dark == LIST
	get_viewport().disable_3d = art
	_shade.color = Color(0.03, 0.08, 0.09, 0.0 if art else dark)
	_shade.mouse_filter = MOUSE_FILTER_STOP
	_box = Control.new()
	_box.set_anchors_preset(PRESET_FULL_RECT)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_box)
	if art:
		var t := TextureRect.new()
		t.texture = SUNSET
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_preset(PRESET_FULL_RECT)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.modulate = Color(0.50, 0.46, 0.56)
		_box.add_child(t)
	_pop = 0.0


func _put(c: Control, r: Rect2) -> Control:
	_box.add_child(c)
	c.position = r.position
	c.size = r.size
	return c


func _press(b: Button, action: Callable) -> Button:
	b.pressed.connect(func():
		clicked.emit()
		action.call())
	return b


## The side of the screen that the menu takes; the boat stays visible in the rest.
func _side(high := 0.0) -> Rect2:
	var m := margins()
	if tall:
		var h := high if high > 0.0 else 610.0
		return Rect2(m.x, view.y - h - 44, view.x - 2 * m.x, h)
	var h := high if high > 0.0 else view.y - 2 * m.y
	return Rect2(view.x - m.x - 540, (view.y - h) * 0.5, 540, h)


func _back(to: String) -> void:
	var m := margins()
	var b := Look.button("", Look.INK)
	b.draw.connect(func(): Look.icon(b, "terug", b.size * 0.5 - Vector2(2, 3), 1.0, Look.CREAM))
	_press(b, go.emit.bind(to))
	_put(b, Rect2(m.x, m.y, 76, 76))


func _title(text: String, sub := "") -> void:
	var m := margins()
	var name_ := Look.label(text, 50, Look.CREAM, true, 18)
	name_.add_theme_color_override("font_outline_color", Look.INK)
	_put(name_, Rect2(m.x + 96, m.y + (4 if sub == "" else -4), 500, 60))
	if sub != "": _put(Look.label(sub, 22, Look.CREAM, false, 13), Rect2(m.x + 98, m.y + 50, 520, 30))


# --- On the way to another village -------------------------------------------

var _way := 0.0
func journey(to: String) -> void:
	_open("reis", 1.0)
	var pic: Texture2D = load("res://ui/reis_%s.jpg" % Map.PLACES.find_key(Map.PLACES.values().filter(func(p): return p.name == to)[0]))
	var back := TextureRect.new()
	back.texture = pic
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.modulate = Color(0.42, 0.46, 0.50)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	_put(back, Rect2(Vector2.ZERO, view))
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	_put(c, Rect2(Vector2.ZERO, view))
	panel = c
	_way = 0.0
	var tip: String = ["Vergeet je zonnebrand niet.", "Rechts houden. Dat doet verder ook niemand.", "In Giethoorn zijn meer bruggen dan excuses.", "Truus geeft je een broodje mee voor onderweg.", "Op de Beulakerwijde waait het altijd net te hard.", "In Zwartsluis past de tol in een klomp.", "In Kalenberg is de gracht de hoofdstraat."].pick_random()
	c.draw.connect(func():
		var mid := view * 0.5
		c.draw_string(Look.body(), Vector2(0, mid.y - 92), "We varen naar", HORIZONTAL_ALIGNMENT_CENTER, view.x, 28, Look.CREAM)
		c.draw_string(Look.big(), Vector2(0, mid.y - 26), tr(to), HORIZONTAL_ALIGNMENT_CENTER, view.x, 64, Look.ORANGE)
		var w := minf(view.x - 120, 620.0)
		var r := Rect2(mid.x - w * 0.5, mid.y + 40, w, 16)
		c.draw_style_box(Look.plate(Color(Look.CREAM, 0.22), 8, 0), r)
		c.draw_style_box(Look.plate(Look.TEAL, 8, 0), Rect2(r.position, Vector2(maxf(16.0, w * _way), 16)))
		Look.icon(c, "boot", r.position + Vector2(w * _way, -20 + 3.0 * sin(Time.get_ticks_msec() * 0.005)), 1.0, Look.CREAM)
		c.draw_string(Look.body(), Vector2(0, mid.y + 110), tr(tip), HORIZONTAL_ALIGNMENT_CENTER, view.x, 22, Color(Look.CREAM, 0.8)))


func travelled(k: float) -> void:
	_way = clampf(k, 0.0, 1.0)
	if page == "reis" and is_instance_valid(panel): panel.queue_redraw()


# --- Home --------------------------------------------------------------------

## s: job, job_name, part, stars, rank, points, radio (text), chase (record), record, paint
func home(s: Dictionary) -> void:
	_open("home", 0.0)
	var m := margins()
	var logo := Control.new()
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.draw.connect(_logo.bind(logo))
	_put(logo, Rect2(m.x, m.y, 520, 150))
	var who := Look.label("%s   %d sterren" % [s.rank, s.stars], 24, Look.CREAM, true, 10)
	_put(who, Rect2(m.x + 6, m.y + 140, 460, 32))
	if s.get("on", "") != "":
		# The phone threw the game away, or you went to look at something: back to where you were.
		var back := Look.button("", Look.ORANGE)
		back.draw.connect(func():
			back.draw_string(Look.big(), Vector2(22, 36), "Verder waar je was", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.CREAM)
			back.draw_string(Look.body(), Vector2(22, 62), tr(s.on), HORIZONTAL_ALIGNMENT_LEFT, back.size.x - 44, 20, Look.CREAM))
		_press(back, go.emit.bind("verder"))
		_put(back, Rect2(m.x, m.y + 186, 340, 78))
	if s.get("fresh", false):
		var card := Look.button("", Look.TEAL)
		card.draw.connect(func():
			Look.icon(card, "bank", Vector2(42, 40), 1.0, Look.CREAM)
			card.draw_string(Look.big(), Vector2(82, 36), "Nieuw!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.GOLD)
			card.draw_string(Look.body(), Vector2(82, 62), "Een zomer op je eigen vlot", HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 90, 20, Look.CREAM))
		_press(card, go.emit.bind("nieuw"))
		_put(card, Rect2(m.x, m.y + (186 if s.get("on", "") == "" else 276), 380, 78))
	var r := _side(596.0 if tall else 612.0)
	panel = Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	_put(panel, r)
	var w := r.size.x
	var gap := 14.0
	var half := (w - gap) * 0.5
	var y := 0.0
	var high := 196.0 if not tall else 186.0
	_card(Rect2(0, y, w, high), "vlot", "Het vlot", s.line, Look.ORANGE, go.emit.bind("verhaal"), true)
	y += high + gap
	high = 148.0 if not tall else 140.0
	_card(Rect2(0, y, half, high), "vrij", "Vrij varen", "Een dag, banaan of piano", Color(0.28, 0.42, 0.20), go.emit.bind("water"))
	_card(Rect2(half + gap, y, half, high), "dag", "Vandaag", "Dagrace en drie klussen" if s.row < 1 else "Al %d %s op rij" % [s.row, "dag" if s.row == 1 else "dagen"], Color(0.62, 0.40, 0.12), go.emit.bind("vandaag"))
	y += high + gap
	var third := (w - 2 * gap) / 3.0
	_card(Rect2(0, y, third, high), "race", "Tijdrace", "Banen en een cup", Look.TEAL, go.emit.bind("races"))
	_card(Rect2(third + gap, y, third, high), "jacht", "Achtervolging", s.chase, Color(0.16, 0.28, 0.58), go.emit.bind("jachten"))
	_card(Rect2(2 * (third + gap), y, third, high), "plank", "Achter de boot", "Trucs en tuinen", Color(0.62, 0.26, 0.20), go.emit.bind("plank"))
	y += high + gap
	gap = 8.0
	var part := (w - 5 * gap) / 6.0
	var i := 0
	for d in [["boot", "Schuur", "schuur"], ["beker", "Prijzen", "prijzen"], ["salto", "Trucs", "trucs"], ["radio", "Radio", "radio"], ["foto", "Album", "album"], ["tandwiel", "Opties", "opties"]]:
		var b := Look.button("", Look.WOOD)
		b.draw.connect(func():
			Look.icon(b, d[0], Vector2(b.size.x * 0.5, b.size.y * 0.33), 0.86, Look.CREAM)
			b.draw_string(Look.big(), Vector2(0, b.size.y - 17), tr(d[1]), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, Look.CREAM))
		_press(b, go.emit.bind(d[2]))
		panel.add_child(b)
		b.position = Vector2(i * (part + gap), y)
		b.size = Vector2(part, r.size.y - y)
		i += 1


## What is there today and not tomorrow: the race, the three chores, and a whole day out.
func today(s: Dictionary) -> void:
	_open("vandaag", 0.35)
	_back("home")
	_title("Vandaag", "%d %s op rij de dagrace gevaren" % [s.row, "dag" if s.row == 1 else "dagen"] if s.row > 0 else "Morgen is alles weer anders")
	var m := margins()
	var gap := 16.0
	var top := m.y + 112.0
	var r := Rect2(m.x, top, view.x - 2 * m.x, view.y - top - maxf(m.y, 24.0) - (20.0 if tall else 0.0))
	panel = Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	_put(panel, r)
	var low := Chores.ROW * 3 + 12.0
	var high := minf(r.size.y - low - gap - 40.0, 330.0) if not tall else 270.0
	var half := (r.size.x - gap) * 0.5
	_card(Rect2(0, 0, half if not tall else r.size.x, high), "race", "Dagrace", "Gevaren! Kan het nog sneller?" if s.done else s.race.get_slice(".", 0), Look.TEAL, go.emit.bind("dagrace"), true)
	_card(Rect2(half + gap, 0, half, high) if not tall else Rect2(0, high + gap, r.size.x, high), "dag", "Een hele dag", "Met je vrienden, van de ochtend tot het vuur", Color(0.62, 0.40, 0.12), go.emit.bind("heledag"), true)
	var y := high + gap if not tall else 2.0 * (high + gap)
	var head := Look.label("Drie klussen, onderweg te doen", 24, Look.CREAM, true, 10)
	panel.add_child(head)
	head.position = Vector2(4, y)
	var todo := Control.new()
	todo.mouse_filter = MOUSE_FILTER_IGNORE
	todo.draw.connect(func(): Chores.rows(todo, s.chores, Look.big(), Look.body(), 1.0, -1))
	panel.add_child(todo)
	todo.position = Vector2(0, y + 38)
	todo.size = Vector2(r.size.x if tall else minf(r.size.x, 760.0), low)


func _logo(c: Control) -> void:
	var f := Look.big()
	c.draw_set_transform(Vector2(4, 0), -0.035)
	for q in [[Vector2(3, 7), Look.INK, 26], [Vector2.ZERO, Look.INK, 18]]:
		c.draw_string_outline(f, Vector2(0, 78) + q[0], "WEERRIBBEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 78, q[2], q[1])
	c.draw_string(f, Vector2(0, 78), "WEERRIBBEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 78, Look.CREAM)
	c.draw_set_transform(Vector2(30, 88), -0.035)
	c.draw_style_box(Look.plate(Look.ORANGE, 10, 0), Rect2(0, 0, 318, 42))
	c.draw_string(f, Vector2(0, 31), "VOLLE BAK DOOR HET RIET", HORIZONTAL_ALIGNMENT_CENTER, 318, 25, Look.INK)
	c.draw_set_transform(Vector2.ZERO)


## What there is to do on the water without a story: a picture for each. list: [key, name, what it is, colour, picture]
## All fourteen on one page make small letters: the outings on one side, the games on the other. on: what you did last.
const GAMES := ["banaan", "nat", "gitaar", "bak", "koor", "steek", "fierljep", "kamp"]

func water(all: Array, on: String) -> void:
	_open("water", 0.35)
	_back("home")
	_title("Vrij varen")
	var m := margins()
	var gap := 16.0
	var top := m.y + 96.0
	var games := on in GAMES
	var list := all.filter(func(q): return (q[0] in GAMES) == games)
	var wide := 190.0 if not tall else (view.x - 2 * m.x - gap) * 0.5
	for i in 2:
		var here := games == (i == 1)
		var b := Look.button(["Varen", "Spelletjes"][i], Look.ORANGE if here else Look.WOOD, 26)
		if not here: _press(b, water.bind(all, GAMES[0] if i == 1 else "vrij"))
		_put(b, Rect2(view.x - m.x - (2 - i) * wide - (1 - i) * gap, m.y + (92.0 if tall else 2.0), wide, 72))
	if tall: top += 84.0
	var r := Rect2(m.x, top, view.x - 2 * m.x, view.y - top - maxf(m.y, 24.0) - (20.0 if tall else 0.0))
	panel = Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	_put(panel, r)
	for i in list.size():
		var q: Array = list[i]
		var at: Rect2
		if tall and list.size() > 5:
			# Two by two: in a strip you cannot see what the picture is.
			var rows := ceili(list.size() / 2.0)
			var h := minf(300.0, (r.size.y - gap * (rows - 1)) / rows)
			var w := (r.size.x - gap) * 0.5
			at = Rect2((i % 2) * (w + gap), r.size.y - (rows - i / 2) * (h + gap) + gap, w, h)
		elif tall:
			var h := minf(270.0, (r.size.y - gap * (list.size() - 1)) / list.size())
			at = Rect2(0, r.size.y - (list.size() - i) * (h + gap) + gap, r.size.x, h)
		else:
			# The big ones above, the rest below.
			var first := 2 if list.size() < 6 else 3 if list.size() < 8 else list.size() / 2
			var row := 0 if i < first else 1
			var many := first if row == 0 else list.size() - first
			var w := (r.size.x - gap * (many - 1)) / many
			at = Rect2((i - row * first) * (w + gap), row * (r.size.y + gap) * 0.5, w, (r.size.y - gap) * 0.5)
		_card(at, q[4], q[1], q[2], q[3], choose_level.emit.bind(q[0]))


## Every chase or course with a picture: [key, name, line, colour, stars, open].
func wall(what: String, title: String, pictures: String, list: Array) -> void:
	_open(what, 0.35)
	_back("home")
	_title(title)
	var m := margins()
	var gap := 10.0 if tall else 14.0
	var top := m.y + 92.0
	var r := Rect2(m.x, top, view.x - 2 * m.x, view.y - top - maxf(m.y, 20.0) - (20.0 if tall else 0.0))
	panel = Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	_put(panel, r)
	var wide := 2 if tall else 4
	var rows := ceili(list.size() / float(wide))
	var size_ := Vector2((r.size.x - gap * (wide - 1)) / wide, (r.size.y - gap * (rows - 1)) / rows)
	for i in list.size():
		var q: Array = list[i]
		var at := Rect2(Vector2(i % wide, i / wide) * (size_ + Vector2(gap, gap)), size_)
		# No hole at the end: the last one is twice as wide.
		if i == list.size() - 1 and list.size() % wide == wide - 1: at.size.x = size_.x * 2.0 + gap
		var b := _card(at, pictures + q[0], q[1], q[2], q[3], choose_level.emit.bind(q[0]))
		var s := Look.stars(q[4], 9)
		s.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(s)
		s.position = Vector2(at.size.x - s.get_combined_minimum_size().x - 16, 12)
		if not q[5]:
			b.modulate = Color(0.62, 0.62, 0.66)
			b.disabled = true
			b.draw.connect(func():
				var c := Vector2(b.size.x * 0.5, (b.size.y - 60) * 0.5)
				b.draw_circle(c, 30, Color(Look.INK, 0.75))
				Look.icon(b, "slot", c, 1.0, Look.CREAM))


## A big button with a picture.
## The size at which this still fits on one line: a word that falls off helps nobody.
static func fit(font: Font, text: String, wide: float, size: int) -> int:
	while size > 12 and font.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide: size -= 1
	return size


## Too long even then: whole words, and dots.
static func short(font: Font, text: String, wide: float, size: int) -> String:
	if font.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide: return text
	while text != "" and font.get_string_size(TranslationServer.translate(text + "..."), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide: text = text.rsplit(" ", true, 1)[0] if " " in text else ""
	return text.trim_suffix(",") + "..."


## Two lines when one is not enough, cut where they come out most alike.
static func lines(font: Font, text: String, wide: float, size: int) -> Array:
	if font.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide: return [text]
	var words := text.split(" ")
	var cut := ""
	var least := INF
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var long := maxf(font.get_string_size(TranslationServer.translate(a), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, font.get_string_size(TranslationServer.translate(" ".join(words.slice(i))), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if long < least:
			least = long
			cut = a
	return [text] if cut == "" else [cut, text.substr(cut.length() + 1)]


func _card(r: Rect2, picture: String, title: String, sub: String, colour: Color, action: Callable, main := false) -> Button:
	var b := Look.button("", colour)
	b.clip_contents = true
	var file := "res://ui/%s.jpg" % picture
	var img: Texture2D = load(file) if ResourceLoader.exists(file) else null
	b.draw.connect(func():
		var in_ := Rect2(5, 5, b.size.x - 10, b.size.y - 16)
		var says := [sub] if main else lines(Look.body(), sub, b.size.x - 30, 15)
		var strip := 74.0 if main else 60.0 + 18.0 * (says.size() - 1)
		if img:
			var over := Rect2(in_.position, in_.size - Vector2(0, strip - 4))
			var k: float = maxf(over.size.x / img.get_width(), over.size.y / img.get_height())
			var part: Vector2 = over.size / k
			b.draw_texture_rect_region(img, over, Rect2((img.get_size() - part) * Vector2(0.5, 0.62), part))
		var low := Rect2(in_.position.x, in_.end.y - strip, in_.size.x, strip)
		b.draw_rect(low, colour.darkened(0.30))
		b.draw_string(Look.big(), low.position + Vector2(14, 36 if main else 29), tr(title), HORIZONTAL_ALIGNMENT_LEFT, low.size.x - 20, fit(Look.big(), title, low.size.x - 20, 34 if main else 26), Look.CREAM)
		var size_ := 20 if main else 17
		for s in says: size_ = mini(size_, fit(Look.body(), s, low.size.x - (80 if main else 20), size_))
		for i in says.size(): b.draw_string(Look.body(), low.position + Vector2(14, (62 if main else 50) + 18 * i), tr(says[i]), HORIZONTAL_ALIGNMENT_LEFT, low.size.x - 20, size_, Color(Look.CREAM, 0.92))
		if main: b.draw_colored_polygon(PackedVector2Array([low.end + Vector2(-46, -56), low.end + Vector2(-16, -37), low.end + Vector2(-46, -18)]), Look.CREAM))
	_press(b, action)
	panel.add_child(b)
	b.position = r.position
	b.size = r.size
	return b


# --- Choosing a boat ---------------------------------------------------------

func _paper(r: Rect2) -> VBoxContainer:
	var p := PanelContainer.new()
	var s := Look.plate(Look.PAPER, 24, 24, 9, Look.WOOD)
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 10
	p.add_theme_stylebox_override("panel", s)
	_put(p, r)
	panel = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v


## One of these: swipe. What is still locked is not in the way here; in the shed you can look at it.
func _choice(into: Container, items: Array, on: String, action: Callable, low := false) -> void:
	var c := Swipe.make(items.filter(func(d): return d.size() < 3 or not d[2]).map(func(d): return [d[0], d[1], 0]), on, 30 if not low else 24)
	if low: c.squeeze()
	c.picked.connect(func(k):
		clicked.emit()
		action.call(k))
	into.add_child(c)


func _bars(into: Container, rows: Array, wide: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(wide, rows.size() * 30.0)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in rows.size():
			c.draw_string(Look.body(), Vector2(0, i * 30.0 + 19), tr(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK)
			c.draw_style_box(Look.plate(Color(Look.INK, 0.15), 7, 0), Rect2(112, i * 30.0 + 6, c.size.x - 112, 14))
			var long := c.size.x - 112
			var full: float = maxf(long * clampf(rows[i][1], 0.0, 1.0), 16)
			# With parts on it: how much was won or lost against the bare boat.
			var was: float = maxf(long * clampf(rows[i][2], 0.0, 1.0), 16) if rows[i].size() > 2 else full
			c.draw_style_box(Look.plate(Color(0.40, 0.66, 0.22) if full > was + 2.0 else Color(0.80, 0.30, 0.16, 0.6), 7, 0), Rect2(112, i * 30.0 + 6, maxf(full, was), 14))
			c.draw_style_box(Look.plate(Look.TEAL, 7, 0), Rect2(112, i * 30.0 + 6, minf(full, was), 14)))
	into.add_child(c)


## The page before you start: which boat, what is the idea, what is your best.
func ready_page(what: String, d: Dictionary) -> void:
	_open(what, 0.0)
	_back({"vrij": "water", "jacht": "jachten", "race": "races", "cup": "races"}.get(what, "home"))
	_title(d.title)
	var r := _side((720.0 if d.has("boards") else 640.0 if d.has("levels") or d.has("moods") else 560.0) if tall else 0.0)
	var v := _paper(r)
	var wide := r.size.x - 48
	if d.has("levels"): _choice(v, d.levels, d.level, func(k): choose_level.emit(k), not tall and d.has("boards"))
	if d.has("places") and d.has("boards"): _choice(v, d.places, d.place, func(k): choose_place.emit(k), not tall)
	if d.has("boards"): _choice(v, d.boards, d.board, func(k): choose_board.emit(k))
	if not d.boats.is_empty(): _choice(v, d.boats, d.kind, func(k): choose.emit(d.mode, k))
	if d.has("places") and not d.has("boards"): _choice(v, d.places, d.place, func(k): choose_place.emit(k))
	if d.has("moods"): _choice(v, d.moods, d.mood, func(k): choose_mood.emit(k))
	if not d.has("levels") or d.boats.is_empty(): v.add_child(Look.wrap(Look.label(d.info, 20, Look.INK, false), wide))
	if not d.bars.is_empty(): _bars(v, d.bars, wide)
	var line := ColorRect.new()
	line.color = Color(Look.WOOD, 0.35)
	line.custom_minimum_size = Vector2(wide, 3)
	v.add_child(line)
	v.add_child(Look.wrap(Look.label(d.goal, 20, Look.INK, false), wide))
	if d.record != "" or d.has("goals") or d.has("paste"):
		# Your own course can make way for another.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		v.add_child(row)
		if d.has("goals"):
			# Tap it to see all of them.
			var all := Look.button(d.goals, Look.WOOD, 22)
			all.custom_minimum_size = Vector2(0, 56)
			_press(all, go.emit.bind("doelen"))
			row.add_child(all)
			var had := Look.label(d.record, 24, Look.WOOD)
			had.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(had)
		else:
			var had := Look.label(d.record, 26, Look.WOOD)
			row.add_child(had)
			# A long summer does not fit on one line, and would push the card off the glass.
			if had.get_minimum_size().x > wide - (100.0 if d.has("medals") else 0.0):
				had.add_theme_font_size_override("font_size", 21)
				Look.wrap(had, wide)
		if d.has("medals") and d.record != "": row.add_child(Look.stars(d.medals, 12))
		if d.has("fresh"):
			var other := Look.button("Nieuwe baan", Look.WOOD, 20)
			other.custom_minimum_size = Vector2(0, 50)
			other.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
			_press(other, d.fresh)
			row.add_child(other)
		elif d.has("paste"):
			var got := Look.button("Link plakken", Look.WOOD, 20)
			got.custom_minimum_size = Vector2(0, 50)
			got.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
			_press(got, d.paste)
			row.add_child(got)
	var room := Control.new()
	room.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(room)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 12)
	v.add_child(last)
	var b := Look.button(d.start, Look.ORANGE, 36)
	b.custom_minimum_size.y = 84
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	_press(b, begin.emit.bind(d.begin))
	last.add_child(b)
	if d.has("second"):
		# Another way to do the same: [text, what].
		var two := Look.button(d.second[0], Look.TEAL, 26)
		two.custom_minimum_size.y = 84
		two.size_flags_horizontal = SIZE_EXPAND_FILL
		_press(two, begin.emit.bind(d.second[1]))
		last.add_child(two)


## The shed. One picture of the boat, or of you, and beside it one thing at a time. Turn it with your finger; tap one of
## the rings on the boat to work on that spot.
## d: tab, items, on, info, and depending on the tab bars, slots, slot, colours, colour, low, tricks, coming.
func shed(d: Dictionary) -> void:
	_open("schuur", 0.0)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	var hands := Control.new()
	hands.set_anchors_preset(PRESET_FULL_RECT)
	hands.gui_input.connect(_turn_stand)
	hands.draw.connect(_draw_rings.bind(hands))
	_box.add_child(hands)
	rings = {}
	_hands = hands
	_back("home")
	_title("Schuur", d.place)
	var r := _side(566.0 if tall else 0.0)
	var v := _paper(r)
	var wide := r.size.x - 48
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for t in [["boot", "Boot"], ["bouw", "Bouwen"], ["ik", "Ik"], ["plank", "Plank"]]:
		var b := Look.button(t[1], Look.ORANGE if t[0] == d.tab else Look.WOOD, 22)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 60
		_press(b, choose_tab.emit.bind(t[0]))
		tabs.add_child(b)
	if d.has("slots"):
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		for q in d.slots:
			var b := Button.new()
			b.flat = true
			for look_ in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(look_, StyleBoxEmpty.new())
			b.custom_minimum_size = Vector2((wide - 6.0 * (d.slots.size() - 1)) / d.slots.size(), 74)
			var on: bool = q[0] == d.slot
			b.draw.connect(func():
				var c := Vector2(b.size.x * 0.5, 25)
				b.draw_circle(c, 24, Look.TEAL if on else Color(Look.WOOD, 0.22))
				Look.icon(b, q[2], c, 0.72, Look.CREAM if on else Look.WOOD)
				b.draw_string(Look.body(), Vector2(-6, 70), tr(q[1]), HORIZONTAL_ALIGNMENT_CENTER, b.size.x + 12, 16, Look.INK if on else Color(Look.INK, 0.65)))
			_press(b, choose_slot.emit.bind(q[0]))
			row.add_child(b)
	var pick := Swipe.make(d.items, d.on)
	pick.picked.connect(func(k):
		clicked.emit()
		choose_item.emit(k))
	v.add_child(pick)
	var say := Look.wrap(Look.label(d.info, 20, Look.INK, false), wide)
	say.custom_minimum_size.y = 52
	v.add_child(say)
	if d.has("colours"):
		var paint_ := Colours.make(d.colours, d.colour, wide)
		paint_.picked.connect(func(k):
			clicked.emit()
			choose_colour.emit(k))
		v.add_child(paint_)
	if d.has("bars"): _bars(v, d.bars, wide)
	if d.has("low"): v.add_child(_height(d.low, wide))
	# Upright there is less room: two tricks on a line.
	if tall and d.has("tricks"):
		var grid := GridContainer.new()
		grid.columns = 2
		v.add_child(grid)
		for t in d.tricks:
			var one := Look.label("%s  %s" % t, 20, Look.INK, false)
			one.custom_minimum_size.x = wide * 0.5
			grid.add_child(one)
		d.tricks = []
	for t in d.get("tricks", []):
		var row := HBoxContainer.new()
		var what := Look.label(t[0], 21, Look.INK, false)
		what.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(what)
		row.add_child(Look.label(t[1], 21, Look.WOOD))
		v.add_child(row)
	var room := Control.new()
	room.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(room)
	if d.coming != "" and not tall: v.add_child(Look.wrap(Look.label(d.coming, 18, Look.WOOD, true), wide))
	if d.has("write"):
		var b := Look.button(d.write, Look.TEAL, 26)
		b.custom_minimum_size.y = 64
		_press(b, begin.emit.bind("naam"))
		v.add_child(b)
	if d.has("go"):
		var b := Look.button(d.go, Look.ORANGE, 30)
		b.custom_minimum_size.y = 72
		_press(b, begin.emit.bind("vrij"))
		v.add_child(b)


## A little bridge, and whether you fit under the low ones.
func _height(low: Array, wide: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(wide, 40)
	c.draw.connect(func():
		var ink := Look.TEAL if low[1] else Color(0.72, 0.20, 0.12)
		var arch := PackedVector2Array()
		for i in 13: arch.append(Vector2(8 + 48.0 * i / 12.0, 30 - 17.0 * sin(PI * i / 12.0)))
		c.draw_polyline(arch, ink, 6.0, true)
		c.draw_line(Vector2(0, 33), Vector2(64, 33), Color(ink, 0.5), 3.0)
		c.draw_string(Look.body(), Vector2(80, 28), tr(low[0]), HORIZONTAL_ALIGNMENT_LEFT, wide - 80, 20, Look.INK))
	return c


## Where the parts go: slot -> [place on the screen, is there something on it]. main keeps it up to date.
var rings := {}
var ring := ""
var _hands: Control
var _spin_moved := 0.0


func show_rings(list: Dictionary, on: String) -> void:
	rings = list
	ring = on
	if page == "schuur" and is_instance_valid(_hands): _hands.queue_redraw()


func _draw_rings(c: Control) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	for k in rings:
		var p: Vector2 = rings[k][0]
		var on: bool = k == ring
		c.draw_circle(p, 17.0 + (4.0 * beat if on else 0.0), Color(0, 0, 0, 0.28))
		c.draw_arc(p, 15.0 + (4.0 * beat if on else 0.0), 0, TAU, 28, Look.ORANGE if on else Look.CREAM, 5.0, true)
		if rings[k][1]: c.draw_circle(p, 6.0, Look.ORANGE if on else Look.CREAM)


func _turn_stand(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_spin_moved += absf(e.relative.x)
		turn_stand.emit(e.relative.x)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _spin_moved = 0.0
		elif _spin_moved < 12.0:
			for k in rings:
				if e.position.distance_to(rings[k][0]) < 40.0:
					clicked.emit()
					choose_slot.emit(k)
					return


# --- Story -------------------------------------------------------------------

func _scroll(r: Rect2) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 12
	_put(s, r)
	panel = s
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	s.add_child(v)
	return v


## The lessons: a big button each, with a tick for the ones you have done.
## Every trick, shown by yourself. On the right what there is, on the left the name and what your thumb does.
func tricks(show) -> void:
	_open("trucs", 0.0)
	_back("home")
	_title("Trucs", "Tik er een aan, of kijk ze allemaal af")
	var r := _side(690.0 if tall else 0.0)
	var v := _paper(r)
	v.add_theme_constant_override("separation", 10)
	var wide := r.size.x - 48
	_choice(v, [["boat", "Met de boot"]] + Rider.BOARDS.keys().map(func(k): return [k, Rider.BOARDS[k].name]), show.what, func(k): trick_with.emit(k))
	_choice(v, show.kinds(), show.kind, func(k):
		show.turn_to(k)
		tricks(show), true)
	var list: Array = show.list()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var made: String = show.kind
	for i in list.size():
		var q: Array = list[i]
		var b := Look.button("", Look.CREAM)
		b.custom_minimum_size = Vector2((wide - 10) * 0.5, 78)
		b.draw.connect(func():
			var here: bool = show.pick == i
			if here: b.draw_style_box(Look.plate(Color(Look.ORANGE, 0.55), 16, 0), Rect2(5, 5, b.size.x - 10, b.size.y - 16))
			var x := 14.0
			for w in q[3]:
				_arrow(b, w, Vector2(x + 13, b.size.y * 0.5 - 4), 13.0, Look.WOOD)
				x += 32.0
			var room := b.size.x - x - 12
			var n := 19
			while n > 13 and Look.big().get_string_size(tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room: n -= 1
			b.draw_string(Look.big(), Vector2(x, 31), tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, room, n, Look.INK)
			var low: String = q[1] if q[1] != "" else "+%d" % q[2]
			var m := 16
			while m > 11 and Look.body().get_string_size(tr(low), HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > room: m -= 1
			b.draw_string(Look.body(), Vector2(x, 54), tr(low), HORIZONTAL_ALIGNMENT_LEFT, room, m, Look.WOOD))
		_press(b, func(): show.choose(i))
		grid.add_child(b)
	var fill := Control.new()
	fill.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(fill)
	var go_on := Look.button("", Look.ORANGE, 26)
	go_on.custom_minimum_size.y = 62
	go_on.draw.connect(func(): go_on.draw_string(Look.big(), Vector2(0, 38), tr("Ze komen allemaal langs" if show.all else "Alles achter elkaar"), HORIZONTAL_ALIGNMENT_CENTER, go_on.size.x, 25, Look.INK))
	_press(go_on, func(): show.all = true)
	v.add_child(go_on)
	# The name, the points and the thumb.
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var m := margins()
	var left := Rect2(m.x, view.y - 176 - m.y, r.position.x - m.x - 24, 176) if not tall else Rect2(m.x, r.position.y - 172, view.x - 2 * m.x, 160)
	c.draw.connect(func(): _show_hand(c, show))
	_put(c, left)
	var seen := [show.pick]
	_live = _follow.bind(c, show, made, grid, go_on, seen)


var _live := Callable()
## Redraws while the show goes on.
func _follow(c: Control, show, made: String, grid: Control, go_on: Control, seen: Array) -> void:
	if show.kind != made:
		tricks(show)
		return
	c.queue_redraw()
	if seen[0] != show.pick or go_on.get_meta("all", 0) != (1 if show.all else 0):
		seen[0] = show.pick
		go_on.set_meta("all", 1 if show.all else 0)
		go_on.queue_redraw()
		for b in grid.get_children(): b.queue_redraw()


## Points the way of the swipe.
func _arrow(on: Control, way: String, c: Vector2, r: float, ink: Color, thick := 4.5) -> void:
	var d := Vector2.ZERO
	for q in way.split("_"): d += {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[q]
	d = d.normalized()
	var s := Vector2(-d.y, d.x)
	on.draw_line(c - d * r, c + d * r * 0.7, ink, thick, true)
	on.draw_colored_polygon(PackedVector2Array([c + d * r * 1.15, c + d * r * 0.2 + s * r * 0.62, c + d * r * 0.2 - s * r * 0.62]), ink)


func _show_hand(c: Control, show) -> void:
	# A small phone, with the thumbs on it.
	var p := Rect2(0, c.size.y - 116, 214, 108)
	c.draw_style_box(Look.plate(Look.INK, 18, 0, 4, Look.CREAM), p)
	var hand: Array = show.hand()
	var l := p.position + Vector2(40, 74)
	var r := p.position + Vector2(174, 74)
	for q in [l, r]: c.draw_arc(q, 17, 0, TAU, 24, Color(Look.CREAM, 0.30), 3.0, true)
	if not hand.is_empty():
		var k: float = hand[2]
		match hand[0]:
			"tap":
				for q in [l, r]: c.draw_circle(q, 11.0 + 6.0 * sin(k * PI), Look.ORANGE)
			"hold": c.draw_circle(r, 13.0 + 4.0 * k, Look.ORANGE)
			"swipe":
				var mid := p.position + p.size * 0.5
				var d := Vector2.ZERO
				for q in str(hand[1]).split("_"): d += {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[q]
				d = d.normalized() * 34.0
				var to := mid - d + d * 2.0 * smoothstep(0.0, 1.0, k)
				c.draw_line(mid - d, to, Color(Look.ORANGE, 0.55), 12.0, true)
				c.draw_circle(to, 13.0, Look.ORANGE)
	var x := 236.0
	var room := c.size.x - x
	var text: String = show.title()
	var n := 40
	while n > 20 and Look.big().get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room: n -= 1
	var y := c.size.y - 72
	for q in [[Look.big(), text, y, n, Look.CREAM], [Look.body(), show.words(), y + 32, 21, Look.CREAM]] + ([[Look.big(), "+%d" % show.points(), y + 64, 28, Look.ORANGE]] if show.points() > 0 else []):
		var m: int = q[3]
		while m > 14 and q[0].get_string_size(tr(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > room: m -= 1
		c.draw_string_outline(q[0], Vector2(x, q[2]), tr(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, m, 11, Look.INK)
		c.draw_string(q[0], Vector2(x, q[2]), tr(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, m, q[4])


## What the last updates brought: a card each, some with a button that takes you there.
func news(list: Array) -> void:
	_open("nieuw", LIST)
	_back("home")
	_title("Wat is er nieuw?")
	var m := margins()
	var top := m.y + 104
	var wide := view.x - 2 * m.x
	var v := _scroll(Rect2(m.x, top, wide, view.y - top - (40 if tall else 14)))
	var grid := GridContainer.new()
	grid.columns = 1 if tall else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	var w := (wide - 14 * (grid.columns - 1)) / grid.columns
	# All cards as high as the longest story needs: lying down the lines are shorter.
	var high := 164.0
	for d in list: high = maxf(high, 54.0 + Look.body().get_multiline_string_size(tr(d[2]), HORIZONTAL_ALIGNMENT_LEFT, w - 120 - (150.0 if d[3] != "" else 0.0), 20).y * 1.12 + 14.0)
	for d in list:
		var c := Control.new()
		c.custom_minimum_size = Vector2(w, high)
		c.mouse_filter = MOUSE_FILTER_PASS
		var side := 150.0 if d[3] != "" else 0.0
		c.draw.connect(func():
			c.draw_style_box(Look.plate(Look.PAPER, 18, 0), Rect2(Vector2.ZERO, c.size))
			c.draw_circle(Vector2(52, 54), 34, Look.TEAL)
			Look.icon(c, d[0], Vector2(52, 54), 1.0, Look.CREAM)
			c.draw_string(Look.big(), Vector2(102, 42), tr(d[1]), HORIZONTAL_ALIGNMENT_LEFT, w - 116, 28, Look.WOOD))
		var l := Look.wrap(Look.label(d[2], 20, Look.INK, false), w - 120 - side)
		c.add_child(l)
		l.position = Vector2(102, 54)
		if side > 0.0:
			var b := Look.button(d[3], Look.ORANGE, 24)
			_press(b, news_go.emit.bind(d[4]))
			c.add_child(b)
			b.position = Vector2(w - 144, high - 80)
			b.size = Vector2(130, 66)
		grid.add_child(c)


## Everything there is to do behind the boat, per water. lists: [title, [[words, done]...], place]
func goals(lists: Array) -> void:
	_open("doelen", LIST)
	_back("plank")
	var n := 0
	var all := 0
	for l in lists:
		all += l[1].size()
		n += l[1].filter(func(q): return q[1]).size()
	_title("Doelen", "%d van de %d gehaald. Per ritje staan er drie klaar" % [n, all])
	var m := margins()
	var cols := 1 if tall else lists.size()
	var w := (view.x - 2 * m.x - (cols - 1) * 16.0) / cols
	var step := 41.0 if tall else 54.0
	var high: float = 62.0 + lists[0][1].size() * step + 10.0
	for i in lists.size():
		var l: Array = lists[i]
		var card := Control.new()
		card.mouse_filter = MOUSE_FILTER_IGNORE
		card.draw.connect(func():
			card.draw_style_box(Look.plate(Look.PAPER, 20, 0, 6, Look.WOOD), Rect2(Vector2.ZERO, card.size))
			var pen := Look.Pen.new()
			for k in l[1].size():
				var c := Vector2(32, 62 + (k + 0.5) * step)
				pen.draw_circle(c, 13.0, Color(0.16, 0.60, 0.52) if l[1][k][1] else Color(Look.INK, 0.16))
				if l[1][k][1]: pen.draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(6.5, -5)]), Look.CREAM, 3.5)
			pen.flush(card)
			card.draw_string(Look.big(), Vector2(20, 44), tr(l[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 90, 28, Look.WOOD)
			card.draw_string(Look.big(), Vector2(20, 44), tr("%d / %d" % [l[1].filter(func(q): return q[1]).size(), l[1].size()]), HORIZONTAL_ALIGNMENT_RIGHT, w - 40, 24, Look.WOOD)
			for k in l[1].size():
				var size := 21
				while size > 14 and Look.body().get_string_size(tr(l[1][k][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w - 74: size -= 1
				card.draw_string(Look.body(), Vector2(56, 62 + (k + 0.5) * step + 7), tr(l[1][k][0]), HORIZONTAL_ALIGNMENT_LEFT, w - 66, size, Look.INK if not l[1][k][1] else Color(Look.INK, 0.6)))
		_put(card, Rect2(m.x + (i % cols) * (w + 16), m.y + 112 + (i / cols) * (high + 14), w, high))


func lessons(list: Dictionary, known: Dictionary) -> void:
	_open("lessen", LIST)
	_back("verhaal")
	_title("Lesjes", "Tien seconden per kunstje. Fout gaan mag")
	var m := margins()
	var cols := 1 if tall else 2
	var w := (view.x - 2 * m.x - (cols - 1) * 16.0) / cols
	var i := 0
	for id in list:
		var l: Dictionary = list[id]
		var b := Look.button("", Look.PAPER)
		b.draw.connect(func():
			b.draw_string(Look.big(), Vector2(28, 52), tr(l.name), HORIZONTAL_ALIGNMENT_LEFT, w - 120, 32, Look.WOOD)
			b.draw_string(Look.body(), Vector2(28, 86), tr(l.steps[0][0]), HORIZONTAL_ALIGNMENT_LEFT, w - 120, 21, Look.INK)
			if known.has(id):
				var c := Vector2(w - 54, 58)
				b.draw_circle(c, 26, Color(0.16, 0.60, 0.52))
				b.draw_polyline(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(-3, 10), c + Vector2(13, -10)]), Look.CREAM, 6.0, true)
			else: Look.icon(b, "boot", Vector2(w - 54, 58), 1.2, Look.WOOD))
		_press(b, lesson.emit.bind(id))
		_put(b, Rect2(m.x + (i % cols) * (w + 16), m.y + 128 + (i / cols) * 138, w, 122))
		i += 1


## at: the job to show, if that is not the next one.
## The summer with the raft, or with old: the stories of the village.
func story(done: Dictionary, next: int, rank: String, stars: int, at := -1, old := false) -> void:
	_open("verhaal", LIST)
	_back("home")
	_title("Verhalen van het dorp" if old else "Het vlot", ("%d van %d sterren" % [stars, Story.JOBS.size() * 3]) if tall else "%s, %d van %d sterren" % [rank, stars, Story.JOBS.size() * 3])
	var other := Look.button("Het vlot" if old else "Verhalen van het dorp", Look.TEAL if old else Look.WOOD, 24)
	_press(other, go.emit.bind("verhaal" if old else "dorp"))
	var m := margins()
	var learn := Look.button("Les", Look.WOOD, 26)
	_press(learn, go.emit.bind("lessen"))
	_put(learn, Rect2(view.x - m.x - 92, m.y, 92, 76))
	var top := m.y + (184 if tall else 104)
	_put(other, Rect2(m.x, m.y + 100, view.x - 2 * m.x, 68) if tall else Rect2(view.x - m.x - 92 - 16 - 330, m.y, 330, 76))
	var v := _scroll(Rect2(m.x, top, view.x - 2 * m.x, view.y - top - (40 if tall else 14)))
	var part := -1
	var grid: GridContainer
	var here: Button
	for i in (range(Story.FIRST) if old else range(Story.FIRST, Story.JOBS.size())):
		var j: Dictionary = Story.JOBS[i]
		if j.part != part:
			part = j.part
			# The part of the story, and how much of it you have.
			var got := 0
			var of := 0
			for k in Story.JOBS.size():
				if Story.JOBS[k].part == part:
					of += 3
					got += done.get(k, 0)
			# On a narrow screen the buttons go to the next line.
			var head := HFlowContainer.new()
			head.add_theme_constant_override("h_separation", 14)
			head.add_theme_constant_override("v_separation", 6)
			head.add_child(Look.label("%s %d: %s" % ["Deel" if old else "Weekend", part + 1 if old else j.week + 1, Story.PARTS[part]], 32, Look.GOLD, true, 8))
			head.add_child(Look.label("%d / %d" % [got, of], 22, Color(Look.CREAM, 0.75), true, 6))
			# What you have seen once, you can see again.
			if done.has(i):
				var films := [["Film", part]]
				for k in range(i, Story.JOBS.size()):
					if Story.JOBS[k].part != part: break
					if Story.JOBS[k].has("film") and done.has(k): films.append(["Slotfilm", Story.JOBS[k].film])
				for q in films:
					var f := Look.button(q[0], Look.TEAL, 20)
					f.custom_minimum_size = Vector2(118 if q[0] == "Film" else 138, 50)
					_press(f, film_again.emit.bind(q[1], i))
					head.add_child(f)
			v.add_child(head)
			grid = GridContainer.new()
			grid.columns = 1 if tall else 2
			grid.add_theme_constant_override("h_separation", 14)
			grid.add_theme_constant_override("v_separation", 12)
			v.add_child(grid)
		var may: bool = Story.may(i, done)
		var b := Look.button("", Look.ORANGE if (i == next or not old) and may and not done.has(i) else (Look.PAPER if may else Color(0.30, 0.34, 0.33)))
		b.custom_minimum_size = Vector2((view.x - 2 * m.x) / grid.columns - (0 if tall else 7), 100)
		b.disabled = not may
		if i == (next if at < 0 else at): here = b
		# Who you do it for.
		var who := "geert"
		for q in j.before:
			if q[0] != "jij":
				who = q[0]
				break
		var face: Texture2D = load("res://ui/%s.jpg" % who)
		b.draw.connect(func():
			var ink := Look.INK if may else Color(Look.CREAM, 0.6)
			var box := Rect2(10, 9, 76, 76)
			b.draw_rect(box.grow(3), Look.WOOD if may else Color(0.12, 0.15, 0.15))
			b.draw_texture_rect(face, box, false, Color.WHITE if may else Color(0.30, 0.36, 0.37))
			var called := "%d  %s" % [i + 1 if old else i + 1 - Story.FIRST, j.name]
			b.draw_string(Look.big(), Vector2(104, 42), tr(called), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 246, fit(Look.big(), called, b.size.x - 250, 27), ink)
			# Under the stars there is room as well.
			var wide := b.size.x - 116 - (10 if may else 60)
			var goal: String = j.goal if may else "Eerst de andere drie van dit weekend" if j.has("eve") and Story.may(i - 1, done) else "Nog op slot"
			var size := maxi(16, fit(Look.body(), goal, wide, 18))
			b.draw_string(Look.body(), Vector2(104, 70), tr(short(Look.body(), goal, wide, size)), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(ink, 0.85))
			if may:
				for k in 3: Look.star(b, Vector2(b.size.x - 122 + k * 40, 34), 15, k < done.get(i, 0))
			else: Look.icon(b, "slot", Vector2(b.size.x - 50, 42), 1.1, ink))
		if may: _press(b, play_job.emit.bind(i))
		grid.add_child(b)
	# Bring the next job into view.
	await get_tree().process_frame
	if page == "verhaal" and is_instance_valid(panel) and panel is ScrollContainer and is_instance_valid(here): panel.scroll_vertical = int(maxf(0.0, here.global_position.y - v.global_position.y - 130.0))


## The frame around a film: bars, what is said, and for a new part its name. tap: next picture.
func film(say: Array, part, end: Array, tap_: Callable, skip_: Callable) -> void:
	if page != "film":
		_open("film", 0.0)
		var tap := Button.new()
		tap.name = "tik"
		tap.flat = true
		tap.focus_mode = FOCUS_NONE
		for s in ["normal", "hover", "pressed"]: tap.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		tap.pressed.connect(tap_)
		_put(tap, Rect2(Vector2.ZERO, view))
	var old := _box.get_node_or_null("beeld")
	if old:
		_box.remove_child(old)
		old.queue_free()
	var c := Control.new()
	c.name = "beeld"
	c.mouse_filter = MOUSE_FILTER_IGNORE
	_put(c, Rect2(Vector2.ZERO, view))
	panel = c
	var bar := view.y * (0.13 if tall else 0.12)
	c.draw.connect(func():
		c.draw_rect(Rect2(0, 0, view.x, bar), Color(0.02, 0.04, 0.05))
		c.draw_rect(Rect2(0, view.y - bar * 1.35, view.x, bar * 1.35), Color(0.02, 0.04, 0.05)))
	var m := margins()
	_film = say if say.size() == 2 else ["", ""]
	_letters = 0.0
	_heard = 0
	if say.size() == 2:
		# Long lines stay clear of the face in the corner.
		var side: float = m.x + (124.0 if say[0] != "" and not tall else 0.0)
		var words := Look.wrap(Look.label(say[1], 29, Look.CREAM, false, 8), view.x - 2 * side)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(words)
		words.position = Vector2(side, view.y - bar * 1.35 + (31 if say[0] != "" else 0))
		words.size = Vector2(view.x - 2 * side, bar * 1.35 - (33 if say[0] != "" else 0))
		if say[0] != "":
			var name_ := Look.label(Story.NAMES.get(say[0], say[0]), 22, Look.GOLD, true, 7)
			name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(name_)
			name_.position = Vector2(0, view.y - bar * 1.35 + 6)
			name_.size = Vector2(view.x, 30)
			# The drawn face of who is talking, on the edge of the bar.
			var face: Texture2D = load("res://ui/%s.jpg" % (me if say[0] == "jij" else say[0])) if Story.NAMES.has(say[0]) else null
			var big_ := 104.0
			var at := Vector2(m.x, view.y - bar * 1.35 - big_ * (0.86 if tall else 0.30))
			if face: c.draw.connect(func():
				c.draw_style_box(Look.plate(Look.WOOD, 18, 0), Rect2(at - Vector2(6, 6), Vector2(big_ + 12, big_ + 12)))
				c.draw_texture_rect(face, Rect2(at, Vector2(big_, big_)), false))
	if part is int and part >= 0 or not end.is_empty():
		var big := Look.label(end[0] if end else Story.PARTS[part], 86 if not tall else 62, Look.CREAM, true, 18)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(big)
		big.position = Vector2(0, view.y * (0.15 if end else 0.20))
		big.size = Vector2(view.x, 100)
		var small := Look.label(end[1] if end else ("Deel %d" % (part + 1) if part < 16 else "Weekend %d" % (part - 15)), 26 if end else 32, Look.GOLD, true, 9)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if tall: small = Look.wrap(small, view.x - 2 * m.x)
		c.add_child(small)
		small.position = Vector2(m.x, big.position.y + (96 if end else -36))
		small.size = Vector2(view.x - 2 * m.x, 40)
	var skip := Look.button("Overslaan", Look.INK, 22)
	_press(skip, skip_)
	c.add_child(skip)
	skip.position = Vector2(view.x - m.x - 160, 12 if not tall else bar - 70)
	skip.size = Vector2(160, 54)


## One more button in the film, beside the one that skips.
func beside_skip(text: String, action: Callable, second := false) -> void:
	var bar := view.y * (0.13 if tall else 0.12)
	var b := Look.button(text, Look.TEAL, 22)
	_press(b, action)
	panel.add_child(b)
	b.position = Vector2(margins().x + (172.0 if second else 0.0), 12 if not tall else bar - 70)
	b.size = Vector2(160, 54)


## Your own raft: which flag, and what floats beside it.
func raft(flags: Array, flag: String, things: Array, thing: String, more: String, on_flag: Callable, on_thing: Callable, ready_: Callable) -> void:
	_open("vlot", 0.0)
	_title("Je vlot", "")
	var v := _paper(_side(430.0 if tall else 0.0))
	var wide := _side(430.0 if tall else 0.0).size.x - 48
	v.add_child(Look.label("Vlag", 22, Look.WOOD))
	_choice(v, flags, flag, on_flag)
	v.add_child(Look.label("Ernaast", 22, Look.WOOD))
	_choice(v, things, thing, on_thing)
	var say := Look.wrap(Look.label(more, 20, Look.INK, false), wide)
	v.add_child(say)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(gap)
	var go := Look.button("Klaar", Look.ORANGE, 32)
	go.custom_minimum_size.y = 78
	_press(go, ready_)
	v.add_child(go)


## A conversation: two drawn people opposite each other, the one who talks in front.
## A line is [who, words, face (0 calm, 1 laughing, 2 angry or shocked), picture of the listener].
## after: called when the last line has been read or everything is skipped.
func talk(lines: Array, after: Callable, title := "") -> void:
	_open("praat", 0.42)
	_talk = lines
	_line = -1
	_after = after
	_cast = {}
	var m := margins()
	_stage = Control.new()
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_cast)
	_put(_stage, Rect2(Vector2.ZERO, view))
	if title != "":
		var t := Look.label(title, 40, Look.CREAM, true, 12)
		if tall: t = Look.wrap(t, view.x - 2 * m.x)
		else: t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_put(t, Rect2(m.x, m.y + (76 if tall else 4), view.x - 2 * m.x, 50))
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = FOCUS_NONE
	for s in ["normal", "hover", "pressed"]: tap.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	tap.pressed.connect(_next_line)
	_put(tap, Rect2(Vector2.ZERO, view))
	var skip := Look.button("Overslaan", Look.INK, 22)
	_press(skip, _end_talk)
	_put(skip, Rect2(view.x - m.x - 160, m.y, 160, 60))
	_next_line()


## You stand on the left, the others on the right; whoever is new takes the place of the one who said nothing last.
func _place(who: String, last: String) -> int:
	for side in _cast:
		if _cast[side].who == who: return side
	if who == "jij":
		if _cast.has(-1): _cast[1] = _cast[-1]
		return -1
	if _cast.has(1) and _cast[1].who == last: return -1
	return 1


func _art(who: String, face: int) -> Texture2D:
	return load("res://ui/figuren/%s_%d.webp" % [me if who == "jij" else who, face])


func _paper_at() -> Rect2:
	var h := 250.0 if tall else 186.0
	var w := minf(view.x - 2 * margins().x, 1260.0)
	return Rect2((view.x - w) * 0.5, view.y - h - (60 if tall else 26), w, h)


func _draw_cast() -> void:
	var paper := _paper_at()
	var foot := paper.position.y + 16.0
	var high := 640.0 if tall else 470.0
	var order := _cast.keys()
	order.sort_custom(func(a, b): return _cast[a].lit < _cast[b].lit)
	for side in order:
		var a: Dictionary = _cast[side]
		var tex: Texture2D = a.art
		var talks: bool = a.who == _talk[_line][0] and _words.visible_ratio < 1.0
		var k: float = high / 560.0 * lerpf(0.84, 1.0, a.lit)
		# A new face: a short squash and stretch.
		var jump := 0.07 * exp(-7.0 * a.t) * cos(19.0 * a.t)
		var size := Vector2(tex.get_width() * k * (1.0 - jump), tex.get_height() * k * (1.0 + jump))
		var come := 1.0 - pow(1.0 - clampf(a.came / 0.32, 0.0, 1.0), 3.0)
		var x: float = view.x * (0.5 + side * (0.155 if tall else 0.255) * lerpf(1.25 if tall else 1.08, 1.0, a.lit))
		# Never past the paper: there you would see where the drawing ends. Upright there is a floor for that.
		if not tall: x = clampf(x, paper.position.x + size.x * 0.5 + 6.0, paper.end.x - size.x * 0.5 - 6.0)
		x += side * (1.0 - come) * view.x * 0.5
		var y: float = foot + (absf(sin(a.t * 8.5)) * 7.0 if talks else 0.0)
		# The drawings look to the right; on the right they are turned round.
		_stage.draw_set_transform(Vector2(x, y), 0.0, Vector2(-side, 1))
		_stage.draw_texture_rect(tex, Rect2(-size.x * 0.5, -size.y, size.x, size.y), false, Color(0.45, 0.52, 0.60).lerp(Color.WHITE, a.lit))
	_stage.draw_set_transform(Vector2.ZERO)
	if tall: _stage.draw_rect(Rect2(0, foot, view.x, view.y - foot), Color(0.05, 0.11, 0.12))


func _end_talk() -> void:
	var f := _after
	_after = Callable()
	close()
	if f.is_valid(): f.call()


func _next_line() -> void:
	if _words and is_instance_valid(_words) and _line >= 0 and _words.visible_ratio < 1.0:
		_letters = 9999.0
		return
	clicked.emit()
	_line += 1
	if _line >= _talk.size():
		_end_talk()
		return
	var old := _box.get_node_or_null("spreker")
	if old:
		_box.remove_child(old)
		old.queue_free()
	var now: Array = _talk[_line]
	var who: String = now[0]
	var side := _place(who, _talk[_line - 1][0] if _line > 0 else "")
	if not _cast.has(side) or _cast[side].who != who: _cast[side] = {"who": who, "came": 0.0, "lit": 1.0}
	_cast[side].art = _art(who, now[2] if now.size() > 2 else 0)
	_cast[side].t = 0.0
	if now.size() > 3 and _cast.has(-side):
		_cast[-side].art = load("res://ui/figuren/%s.webp" % now[3])
		_cast[-side].t = 0.0
	var r := _paper_at()
	var hold := Control.new()
	hold.name = "spreker"
	hold.mouse_filter = MOUSE_FILTER_IGNORE
	_put(hold, r)
	panel = hold
	var name := Look.label(Story.NAMES[who], 28, Look.CREAM)
	var wide := Look.big().get_string_size(tr(name.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var tag := Rect2(30.0 if side < 0 else r.size.x - wide - 78.0, -26.0, wide + 48.0, 52.0)
	hold.draw.connect(func():
		hold.draw_style_box(Look.plate(Look.PAPER, 24, 0, 9, Look.WOOD), Rect2(Vector2.ZERO, hold.size))
		hold.draw_style_box(Look.plate(Look.WOOD, 16, 0), tag)
		if _words.visible_ratio >= 1.0:
			var p := hold.size + Vector2(-40, -36 + 4.0 * sin(_letters * 0.12))
			hold.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -9), p + Vector2(12, -9), p + Vector2(0, 9)]), Color(Look.WOOD, 0.8)))
	hold.add_child(name)
	name.position = tag.position + Vector2(24, 7)
	_words = Look.wrap(Look.label(now[1], 28, Look.INK, false), r.size.x - 84.0)
	hold.add_child(_words)
	_words.position = Vector2(36, 40)
	_words.size = Vector2(r.size.x - 84.0, 100)
	_words.visible_ratio = 0.0
	_letters = 0.0
	_heard = 0


# --- Results, pause ----------------------------------------------------------

## s: title, value, rows [[text, colour?]], stars (or -1), radio: [text, 0..1], buttons [[text, main, callable]]
func result(s: Dictionary) -> void:
	_open("uitslag", 0.45)
	var w := minf(view.x - 2 * margins().x, 640.0)
	var v := _paper(Rect2((view.x - w) * 0.5, 40, w, 100))
	var hold := panel
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Look.label(s.title, 46, Look.WOOD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(Look.wrap(t, w - 48))
	if s.get("stars", -1) >= 0:
		var c := Control.new()
		c.custom_minimum_size = Vector2(w - 48, 92)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.name = "sterren"
		c.draw.connect(func():
			for i in 3:
				var k := clampf((_pop - 0.25 - i * 0.28) * 4.0, 0.0, 1.0)
				var full: bool = i < s.stars and k > 0.0
				Look.star(c, Vector2(c.size.x * 0.5 + (i - 1) * 96, 48 + (0 if i == 1 else 6)), 36.0 * (1.0 + (0.5 * (1.0 - k) if full else 0.0)), full, Look.WOOD))
		v.add_child(c)
	if s.get("value", "") != "":
		var big := Look.label(s.value, 56, Look.INK)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(big)
	for row in s.get("rows", []):
		var l := Look.wrap(Look.label(row, 22, Look.INK, false), w - 48)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if s.has("radio") and s.radio[0] != "":
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(w - 48, 54)
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.draw.connect(func():
			bar.draw_string(Look.body(), Vector2(0, 20), tr(s.radio[0]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 19, Look.INK)
			bar.draw_style_box(Look.plate(Color(Look.INK, 0.15), 8, 0), Rect2(30, 32, bar.size.x - 60, 16))
			bar.draw_style_box(Look.plate(Look.TEAL, 8, 0), Rect2(30, 32, maxf((bar.size.x - 60) * clampf(s.radio[1], 0.0, 1.0), 18.0), 16)))
		v.add_child(bar)
	var line := GridContainer.new()
	line.columns = 1 if tall and s.buttons.size() == 3 else (2 if s.buttons.size() >= 4 else maxi(1, s.buttons.size()))
	for way in ["h_separation", "v_separation"]: line.add_theme_constant_override(way, 14)
	v.add_child(line)
	for d in s.buttons:
		var b := Look.button(d[0], Look.ORANGE if d[1] else Look.TEAL, 28)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 78
		_press(b, d[2])
		line.add_child(b)
	var film: Button = null
	if s.has("film"):
		# Your best jump, to send round.
		film = Look.button("Maak er een filmpje van" if tall else "Filmpje", Look.GOLD, 26)
		_press(film, s.film)
		_put(film, Rect2(view.x * 0.5 - 190, view.y - margins().y - 110, 380, 78) if tall else Rect2((view.x + w) * 0.5 + 22, view.y * 0.5 - 39, 190, 78))
	# As tall as the contents, in the middle.
	_card_film = film
	await get_tree().process_frame
	if is_instance_valid(hold) and hold == panel: fit_card()


var _card_film: Button
func fit_card() -> void:
	if page != "uitslag" or not is_instance_valid(panel): return
	var w := minf(view.x - 2 * margins().x, 640.0)
	panel.size = Vector2(w, 0)
	var need: float = panel.get_combined_minimum_size().y
	# A long story on a low screen: a little smaller, or the buttons fall off.
	var k := minf(1.0, (view.y - 24.0) / need)
	panel.scale = Vector2.ONE * k
	panel.position = Vector2((view.x - w * k) * 0.5, (view.y - need * k) * 0.5)
	if is_instance_valid(_card_film):
		if tall: _card_film.position.y = minf(panel.position.y + need + 26, view.y - 90.0)
		else: _card_film.position = Vector2((view.x + w) * 0.5 + 22, view.y * 0.5 - 39)


# --- Photo -------------------------------------------------------------------

## The boat stands still, you walk round it. turn(d): drag; zoom(k): closer or further; snap: take it.
func photo(turn: Callable, zoom: Callable, snap: Callable) -> void:
	_open("foto", 0.0)
	var m := margins()
	var pad := Control.new()
	var fingers := {}
	pad.gui_input.connect(func(e):
		if e is InputEventScreenTouch:
			if e.pressed: fingers[e.index] = e.position
			else: fingers.erase(e.index)
		elif e is InputEventScreenDrag and fingers.has(e.index):
			if fingers.size() == 2:
				var other: Vector2 = fingers[fingers.keys().filter(func(k): return k != e.index)[0]]
				zoom.call(clampf(fingers[e.index].distance_to(other) / maxf(e.position.distance_to(other), 1.0), 0.8, 1.25))
			fingers[e.index] = e.position
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and fingers.size() < 2: turn.call(e.relative)
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: zoom.call(0.93 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.07))
	_put(pad, Rect2(Vector2.ZERO, view))
	_back("pauze")
	_title("Foto", "Sleep om je boot heen")
	var x := view.x - m.x
	var y := view.y - m.y - (60 if tall else 10)
	for d in [["foto", Rect2(x - 124, y - 124, 124, 124), Look.ORANGE, 1.9, snap], ["min", Rect2(x - 230, y - 100, 84, 84), Look.TEAL, 1.1, zoom.bind(1.18)], ["plus", Rect2(x - 330, y - 100, 84, 84), Look.TEAL, 1.1, zoom.bind(0.85)]]:
		var b := Look.button("", d[2])
		b.draw.connect(func(): Look.icon(b, d[0], b.size * 0.5 - Vector2(0, 4), d[3], Look.CREAM if d[2] != Look.ORANGE else Look.INK))
		_press(b, d[4])
		_put(b, d[1])


## Only the name of the game in the corner, for on the photo.
func stamp() -> void:
	_open("stempel", 0.0)
	var logo := Control.new()
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.draw.connect(_logo.bind(logo))
	_put(logo, Rect2(margins().x, view.y - margins().y - (150 if tall else 104), 520, 150))
	logo.scale = Vector2.ONE * 0.72


## The album: prints on the wall, newest first.
## What you have photographed for Truus, as it hangs in her kitchen.
func calendar(k, better: bool, again: Callable, home: Callable, share: Callable) -> void:
	_open("kalender", LIST)
	var m := margins()
	_title("De kalender van Truus", "%d punten%s" % [k.total(), ", een record" if better else ""])
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func(): k.draw_on(c, tall))
	var top := m.y + 96.0
	_put(c, Rect2(m.x, top, view.x - 2 * m.x, view.y - top - (300.0 if tall else 116.0)))
	var s := Look.stars(k.stars(), 20)
	s.mouse_filter = MOUSE_FILTER_IGNORE
	_put(s, Rect2(view.x - m.x - s.get_combined_minimum_size().x, m.y + (56 if tall else 6), 0, 0))
	_buttons_ = Control.new()
	_buttons_.mouse_filter = MOUSE_FILTER_IGNORE
	_put(_buttons_, Rect2(Vector2.ZERO, view))
	var list := [["Delen", Look.ORANGE, share], ["Nog een keer", Look.TEAL, again], ["Menu", Look.WOOD, home]]
	# In the story you go on with it.
	if not again.is_valid(): list = [["Verder", Look.ORANGE, home], ["Delen", Look.TEAL, share]]
	var gap := 14.0
	var w := view.x - 2 * m.x if tall else minf((view.x - 2 * m.x - 2 * gap) / 3.0, 300.0)
	for i in list.size():
		var b := Look.button(list[i][0], list[i][1], 28)
		_press(b, list[i][2])
		_buttons_.add_child(b)
		b.size = Vector2(w, 78)
		b.position = Vector2(m.x, view.y - 280.0 + i * 90.0) if tall else Vector2(view.x * 0.5 + (i - (list.size() - 1) * 0.5) * (w + gap) - w * 0.5, view.y - m.y - 84.0)


## Without the buttons, for the picture that you send round.
var _buttons_: Control
func stamp_only(yes: bool) -> void:
	if is_instance_valid(_buttons_): _buttons_.visible = not yes


func album(a, share: Callable) -> void:
	_open("album", LIST)
	_back("home")
	var n: int = a.photos.size()
	_title("Fotoalbum", "Foto's komen vanzelf, als je vrienden meeneemt" if n == 0 else "Tik er een aan. Alleen jij hebt ze, op deze telefoon")
	var m := margins()
	var top := m.y + 104
	var wide := view.x - 2 * m.x
	if n == 0:
		var c := Control.new()
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.draw.connect(func():
			if tall: a.print_on(c, null, c.size * Vector2(0.5, 0.34), c.size.x * 0.7, -0.04, "Hier kom jij.")
			else:
				for i in 3: a.print_on(c, null, Vector2(c.size.x * (0.5 + (i - 1) * 0.27), c.size.y * 0.42), minf(c.size.x * 0.25, 330.0), (i - 1) * 0.09, ["Nog leeg.", "Hier ook.", "Hier kom jij."][i]))
		_put(c, Rect2(m.x, top, wide, view.y - top))
		var b := Look.button("Neem ze mee", Look.ORANGE, 26)
		_press(b, go.emit.bind("water"))
		_put(b, Rect2(view.x * 0.5 - 160, view.y - (190 if tall else 116), 320, 84))
		return
	var v := _scroll(Rect2(m.x, top, wide, view.y - top - (40 if tall else 14)))
	var grid := GridContainer.new()
	grid.columns = 2 if tall else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var w := (wide - 10 * (grid.columns - 1)) / grid.columns
	for i in n:
		var b := Button.new()
		b.flat = true
		b.focus_mode = FOCUS_NONE
		b.mouse_filter = MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(w, w * 0.98)
		b.draw.connect(func(): a.print_on(b, a.texture(i), b.size * 0.5, w * 0.84, [-0.03, 0.02, 0.035, -0.015, 0.01][i % 5], a.photos[i].say))
		_press(b, _hold.bind(a, i, share))
		grid.add_child(b)


## One print in your hand.
func _hold(a, i: int, share: Callable) -> void:
	_open("album", LIST)
	_back("album")
	var m := margins()
	var t: Texture2D = a.texture(i, true)
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var room := Rect2(m.x, m.y + (100 if tall else 0), view.x - 2 * m.x, view.y - 2 * m.y - (260 if tall else 0))
	var w := minf(room.size.x * (0.92 if tall else 0.62), room.size.y / 1.02)
	c.draw.connect(func(): a.print_on(c, t, Vector2(c.size.x * (0.5 if tall else 0.46), c.size.y * 0.5), w, -0.015, a.photos[i].say, a.photos[i].day))
	_put(c, room)
	var high := 84.0
	var x := m.x if tall else view.x - m.x - 210.0
	var y := view.y - m.y - high - (50 if tall else 0)
	var each := (view.x - 2 * m.x - 14) * 0.5 if tall else 210.0
	var give := Look.button("Delen", Look.ORANGE)
	_press(give, func(): share.call(a.image(i)))
	_put(give, Rect2(x, y if tall else y - high - 14, each, high))
	var gone := Look.button("Weggooien", Look.WOOD)
	var sure := [false]
	_press(gone, func():
		if not sure[0]:
			sure[0] = true
			gone.text = "Echt weg?"
			return
		a.remove(i)
		album(a, share))
	_put(gone, Rect2(x + (each + 14 if tall else 0.0), y, each, high))


## The end of a whole day: the prints on the table, and a mark. d: mark, best, rows, say, prints.
func day(d: Dictionary, a, share: Callable, again: Callable, home_: Callable) -> void:
	_open("dagboek", 0.5)
	var m := margins()
	var list: Array = d.prints.slice(0, 4)
	var table := Control.new()
	table.mouse_filter = MOUSE_FILTER_IGNORE
	var left := Rect2(m.x, m.y, view.x - 2 * m.x, view.y * 0.46) if tall else Rect2(m.x, m.y, view.x * 0.53, view.y - 2 * m.y)
	var clock := [0.0]
	var shown := list.map(func(q): return a.texture(a.photos.find(q)))
	table.draw.connect(func():
		var n := maxi(list.size(), 1)
		var wide := minf(table.size.x * (0.80 if n == 1 else 0.45), table.size.y * (0.86 if n == 1 else 0.72 if n == 2 else 0.41) / 0.78 * 0.80)
		for i in n:
			var k := clampf((clock[0] - 0.2 - i * 0.30) * 3.5, 0.0, 1.0)
			if k <= 0.0: continue
			var at := table.size * (Vector2(0.5, 0.5) if n == 1 else Vector2(0.27 + 0.46 * (i % 2), (0.5 if n == 2 else 0.26 + 0.48 * (i / 2)) + 0.02 * (i % 2)))
			a.print_on(table, shown[i] if i < shown.size() else null, at - Vector2(0, 260.0 * pow(1.0 - k, 3.0)), wide, [-0.05, 0.035, 0.045, -0.03][i], list[i].say if i < list.size() else "Vandaag geen foto's."))
	_put(table, left)
	var fall := table.create_tween()
	fall.tween_method(func(x):
		clock[0] = x
		table.queue_redraw(), 0.0, 2.2, 2.2)
	var w := minf(view.x - 2 * m.x, 620.0) if tall else view.x * 0.47 - m.x - 24.0
	var v := _paper(Rect2((view.x - w) * 0.5 if tall else view.x - m.x - w, left.end.y + 12 if tall else 40.0, w, 100))
	var hold := panel
	v.add_theme_constant_override("separation", 9)
	var middle := func(l: Label):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(Look.wrap(l, w - 48))
	middle.call(Look.label(d.title, 34, Look.WOOD))
	middle.call(Look.label(("%.1f" % d.mark).replace(".", ","), 76, Look.ORANGE))
	middle.call(Look.label("Je mooiste dag tot nu toe!" if d.mark > d.best else ("Je mooiste dag was een %.1f" % d.best).replace(".", ","), 19, Look.INK, false))
	middle.call(Look.label("\n".join(d.rows), 21, Look.INK, false))
	middle.call(Look.label("\"%s\"  Oma" % d.say, 21, Look.WOOD, false))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	v.add_child(line)
	for q in [["Delen", Look.ORANGE, func():
			# The whole table goes on the picture, the buttons do not.
			line.modulate.a = 0.0
			for i in 2: await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			line.modulate.a = 1.0
			if img: share.call(img)], ["Nog een dag", Look.TEAL, again], ["Klaar", Look.WOOD, home_]]:
		var b := Look.button(q[0], q[1], 23)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 74
		_press(b, q[2])
		line.add_child(b)
	await get_tree().process_frame
	if is_instance_valid(hold):
		hold.size = Vector2(w, 0)
		if not tall: hold.position.y = maxf((view.y - hold.get_combined_minimum_size().y) * 0.5, 10.0)


# --- Radio, options ----------------------------------------------------------

func radio(stations: Array, total: int, now: int) -> void:
	_open("radio", LIST)
	_back("home")
	_title("Radio", "%d punten verzameld" % total)
	var m := margins()
	var top := m.y + 104
	var v := _scroll(Rect2(m.x, top, view.x - 2 * m.x, view.y - top - (40 if tall else 14)))
	var grid := GridContainer.new()
	grid.columns = 1 if tall else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for i in stations.size():
		var s: Dictionary = stations[i]
		var may: bool = total >= s.points
		var b := Look.button("", Look.ORANGE if i == now else (Look.PAPER if may else Color(0.30, 0.34, 0.33)))
		b.custom_minimum_size = Vector2((view.x - 2 * m.x) / grid.columns - (0 if tall else 7), 92)
		b.disabled = not may
		b.draw.connect(func():
			var ink := Look.INK if may else Color(Look.CREAM, 0.65)
			Look.icon(b, "radio" if may else "slot", Vector2(46, 44), 1.15, ink)
			b.draw_string(Look.big(), Vector2(88, 38), tr(s.station), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 110, 26, ink)
			b.draw_string(Look.body(), Vector2(88, 66), tr(("Nu: " if i == now else "") + s.title if may else "Nog %d punten" % (int(s.points) - total)), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 110, 19, Color(ink, 0.9)))
		if may: _press(b, station.emit.bind(-1 if i == now else i))
		grid.add_child(b)


## The cabinet: job of the day, ducks, medals.
func prizes(p) -> void:
	_open("prijzen", LIST)
	_back("home")
	_title("Prijzenkast", "%d van de %d medailles" % [p.medals(), p.MEDALS.size()])
	var m := margins()
	var top := m.y + 104
	var wide := view.x - 2 * m.x
	var v := _scroll(Rect2(m.x, top, wide, view.y - top - (40 if tall else 14)))
	var two := GridContainer.new()
	two.columns = 1 if tall else 2
	two.add_theme_constant_override("h_separation", 14)
	two.add_theme_constant_override("v_separation", 12)
	v.add_child(two)
	var box := Vector2(wide / two.columns - (0 if tall else 7), 146)
	var j: Array = p.job()
	var d := Control.new()
	d.custom_minimum_size = box
	d.mouse_filter = MOUSE_FILTER_PASS
	d.draw.connect(func():
		d.draw_style_box(Look.plate(Look.ORANGE if not p.day_done else Look.TEAL, 20, 0), Rect2(Vector2.ZERO, d.size))
		d.draw_string(Look.big(), Vector2(22, 42), "Klus van de dag", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.CREAM)
		d.draw_string(Look.body(), Vector2(22, 74), tr(j[2] if not p.day_done else "Klaar! Morgen is er een nieuwe."), HORIZONTAL_ALIGNMENT_LEFT, d.size.x - 44, 20, Look.CREAM)
		_progress(d, Rect2(22, 94, d.size.x - 170, 16), 1.0 if p.day_done else p.day_count / j[1], Look.CREAM)
		d.draw_string(Look.big(), Vector2(d.size.x - 136, 110), tr("+%d" % p.DAY_POINTS), HORIZONTAL_ALIGNMENT_RIGHT, 114, 24, Look.CREAM))
	two.add_child(d)
	var e := Control.new()
	e.custom_minimum_size = box
	e.mouse_filter = MOUSE_FILTER_PASS
	e.draw.connect(func():
		e.draw_style_box(Look.plate(Look.PAPER, 20, 0), Rect2(Vector2.ZERO, e.size))
		e.draw_string(Look.big(), Vector2(22, 36), tr({"eend": "Badeendjes", "klomp": "Klompen", "post": "Flessenpost", "hoepel": "Reddingsboeien", "kaplaars": "Kaplaarzen"}[p.thing()]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.WOOD)
		e.draw_string(Look.body(), Vector2(150 if p.thing() == "klomp" else 194, 35), tr({"eend": "Truus is er 20 kwijt.", "klomp": "Gijs is er 20 kwijt.", "post": "Post uit een verdronken dorp.", "hoepel": "Van de sluiswachter.", "kaplaars": "Van de rietsnijder. Allemaal links."}[p.thing()]), HORIZONTAL_ALIGNMENT_LEFT, e.size.x - 320, 17, Look.INK)
		for i in p.spots.size():
			var gap: float = (e.size.x - 40) / 10.0
			Look.icon(e, p.thing(), Vector2(20 + gap * (i % 10 + 0.5), 82 + 40 * (i / 10)), 0.80, Color(0.93, 0.66, 0.08) if p.here.has(i) else Color(Look.INK, 0.20)))
	two.add_child(e)
	for q in [["Natuurkaart", "%d van de %d dieren en vissen" % [Nature.KINDS.keys().filter(func(k): return p.counts.get("dier_" + k, 0.0) >= 1.0).size() + Vissen.CARD.keys().filter(func(k): return not k in Vissen.JUNK and p.counts.get("vis_" + k, 0.0) >= 1.0).size(), Nature.KINDS.size() + Vissen.CARD.size() - Vissen.JUNK.size()], "natuur", Color(0.20, 0.42, 0.20)], ["Kaart", "Waar je bent en waar nog iets drijft", "kaart", Look.TEAL]]:
		var b := Look.button("", q[3])
		b.custom_minimum_size = Vector2(box.x, 92)
		var picture: Texture2D = load("res://figures/dier_ijsvogel.png")
		b.draw.connect(func():
			if q[2] == "natuur": b.draw_texture_rect(picture, Rect2(10, 2, 84, 84), false)
			else: Look.icon(b, "vlag", Vector2(52, 44), 1.0, Look.CREAM)
			b.draw_string(Look.big(), Vector2(106, 40), tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 120, 28, Look.CREAM)
			b.draw_string(Look.body(), Vector2(106, 66), tr(q[1]), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 120, 19, Look.CREAM))
		_press(b, go.emit.bind(q[2]))
		two.add_child(b)
	var grid := GridContainer.new()
	grid.columns = two.columns
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for i in p.order():
		var q: Array = p.MEDALS[i]
		var c := Control.new()
		c.custom_minimum_size = Vector2(box.x, 88)
		c.mouse_filter = MOUSE_FILTER_PASS
		c.draw.connect(func():
			var yes: bool = p.has(i)
			var ink := Look.INK if yes else Look.CREAM
			c.draw_style_box(Look.plate(Look.PAPER if yes else Color(0.24, 0.29, 0.29), 18, 0), Rect2(Vector2.ZERO, c.size))
			c.draw_circle(Vector2(46, 44), 30, Look.GOLD if yes else Color(0, 0, 0, 0.25))
			Look.icon(c, "beker", Vector2(46, 45), 1.0, Look.WOOD if yes else Color(Look.CREAM, 0.35))
			c.draw_string(Look.big(), Vector2(92, 34), tr(q[2]), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 200, 24, ink)
			c.draw_string(Look.body(), Vector2(92, 58), tr(q[3]), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 106, 17, Color(ink, 0.9))
			if not yes:
				_progress(c, Rect2(92, 68, c.size.x - 112, 8), p.counts.get(q[0], 0.0) / q[1], Look.ORANGE)
				c.draw_string(Look.big(), Vector2(c.size.x - 130, 32), tr(("%d / %d" % [int(p.counts.get(q[0], 0.0)), q[1]] if q[0] != "sleep" else "%.1f / %d km" % [p.counts.get(q[0], 0.0) / 10.0, q[1] / 10])), HORIZONTAL_ALIGNMENT_RIGHT, 112, 19, Color(ink, 0.8)))
		grid.add_child(c)


## The nature card: twelve animals, a shadow for the ones you have not seen yet.
func nature(p) -> void:
	_open("natuur", LIST)
	_back("prijzen")
	var had: int = Nature.KINDS.keys().filter(func(k): return p.counts.get("dier_" + k, 0.0) >= 1.0).size()
	var fish: Array = Vissen.FISH.keys().filter(func(k): return not k in Vissen.JUNK)
	_title("Natuurkaart", "%d van de %d dieren, %d van de %d vissen" % [had, Nature.KINDS.size(), fish.filter(func(k): return p.counts.get("vis_" + k, 0.0) >= 1.0).size(), fish.size()])
	var m := margins()
	var top := m.y + 104
	var wide := view.x - 2 * m.x
	var v := _scroll(Rect2(m.x, top, wide, view.y - top - (40 if tall else 14)))
	var grid := GridContainer.new()
	grid.columns = 1 if tall else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	var w := (wide - 12 * (grid.columns - 1)) / grid.columns
	for k in Nature.KINDS:
		var d: Dictionary = Nature.KINDS[k]
		var n := int(p.counts.get("dier_" + k, 0.0))
		var c := Control.new()
		c.custom_minimum_size = Vector2(w, 142)
		c.mouse_filter = MOUSE_FILTER_PASS
		var picture: Texture2D = load("res://figures/dier_%s.png" % k)
		c.draw.connect(func():
			c.draw_style_box(Look.plate(Look.PAPER if n > 0 else Color(0.24, 0.29, 0.29), 18, 0), Rect2(Vector2.ZERO, c.size))
			c.draw_style_box(Look.plate(Color(0.66, 0.80, 0.80) if n > 0 else Color(0.33, 0.39, 0.38), 14, 0), Rect2(9, 9, 124, 124))
			c.draw_texture_rect(picture, Rect2(11, 11, 120, 120), false, Color.WHITE if n > 0 else Color(0.08, 0.11, 0.11, 0.9))
			c.draw_string(Look.big(), Vector2(146, 34), tr(d.name if n > 0 else "???"), HORIZONTAL_ALIGNMENT_LEFT, w - 156, 22, Look.INK if n > 0 else Look.CREAM)
			if n > 1: c.draw_string(Look.big(), Vector2(w - 70, 128), tr("%dx" % n), HORIZONTAL_ALIGNMENT_RIGHT, 58, 18, Look.WOOD))
		var l := Look.wrap(Look.label(d.fact if n > 0 else d.where, 18, Look.INK if n > 0 else Look.CREAM, false), w - 158)
		c.add_child(l)
		l.position = Vector2(146, 44)
		grid.add_child(c)
	# And what came up on your line, with the longest you had.
	v.add_child(Look.label("Uit het water", 28, Look.CREAM))
	var pond := GridContainer.new()
	pond.columns = grid.columns
	pond.add_theme_constant_override("h_separation", 12)
	pond.add_theme_constant_override("v_separation", 12)
	v.add_child(pond)
	for k in Vissen.FISH:
		var long := int(p.counts.get("vis_" + k, 0.0))
		var c := Control.new()
		c.custom_minimum_size = Vector2(w, 142)
		c.mouse_filter = MOUSE_FILTER_PASS
		c.draw.connect(func():
			c.draw_style_box(Look.plate(Look.PAPER if long > 0 else Color(0.24, 0.29, 0.29), 18, 0), Rect2(Vector2.ZERO, c.size))
			c.draw_style_box(Look.plate(Color(0.56, 0.76, 0.82) if long > 0 else Color(0.33, 0.39, 0.38), 14, 0), Rect2(9, 9, 124, 124))
			Vissen.draw(c, k, Vector2(75, 71), 106.0, long > 0)
			c.draw_string(Look.big(), Vector2(146, 34), tr(Vissen.FISH[k][0] if long > 0 else "???"), HORIZONTAL_ALIGNMENT_LEFT, w - 156, 22, Look.INK if long > 0 else Look.CREAM)
			if long > 0: c.draw_string(Look.big(), Vector2(w - 110, 34), tr("%d cm" % long), HORIZONTAL_ALIGNMENT_RIGHT, 98, 18, Look.WOOD))
		var l := Look.wrap(Look.label(Vissen.CARD[k][0 if long > 0 else 1], 18, Look.INK if long > 0 else Look.CREAM, false), w - 158)
		c.add_child(l)
		l.position = Vector2(146, 44)
		pond.add_child(c)


## The way to the pin, when you may set one; and what to do with a tap.
var course = null
var pinned := Callable()
var _far: Label


## The whole area: where you are, the lap, the mills, and a circle around every place where a duck floats about.
func chart(p, me: Vector2, yaw: float, marks: Array, back: Callable) -> void:
	_open("kaart", 0.62)
	var m := margins()
	var b := Look.button("", Look.INK)
	b.draw.connect(func(): Look.icon(b, "terug", b.size * 0.5 - Vector2(2, 3), 1.0, Look.CREAM))
	_press(b, back)
	_put(b, Rect2(m.x, m.y, 76, 76))
	_title("Kaart", "" if tall else "Tik ergens op het water: dan wijst de pijl je de weg" if course else "%d van de 20 %s" % [p.here.size(), {"eend": "eendjes", "klomp": "klompen", "post": "flessen", "hoepel": "boeien", "kaplaars": "laarzen"}[p.thing()]])
	var turned := tall   # an upright phone gets the map on its side
	var room := Vector2(view.x - 2 * m.x, view.y - m.y - (150 if tall else 118) - 24)
	var full := Vector2(Map.size.y, Map.size.x) if turned else Map.size
	var k := minf(room.x / full.x, room.y / full.y)
	var c := Control.new()
	var size_ := full * k
	c.mouse_filter = MOUSE_FILTER_IGNORE if not course else MOUSE_FILTER_STOP
	_put(c, Rect2(Vector2((view.x - size_.x) * 0.5, m.y + (110 if tall else 92)), size_))
	panel = c
	var tex: Texture2D = Map.picture("minimap.png")
	var at := func(w: Vector2) -> Vector2:
		var q := (w - Map.origin) * k
		return Vector2(size_.x - q.y, q.x) if turned else q
	var mine = course
	if mine:
		var go := Look.button("Varen", Look.ORANGE, 30)
		_press(go, back)
		_put(go, Rect2(view.x - m.x - 200, m.y, 200, 70))
		var off := Look.button("Pin weg", Look.INK, 24)
		_press(off, func():
			mine.stop()
			chart(p, me, yaw, marks, back))
		off.visible = mine.on
		_put(off, Rect2(view.x - m.x - 366, m.y, 156, 70) if not tall else Rect2(view.x - m.x - 156, view.y - 76, 156, 62))
		_far = Look.label("", 24, Look.CREAM, true, 9)
		_put(_far, Rect2(m.x, view.y - 66, 520, 40) if tall else Rect2(view.x * 0.5 - 70, m.y + 16, 330, 40))
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
				var q: Vector2 = Vector2(e.position.y, size_.x - e.position.x) if turned else e.position
				if pinned.call(Map.origin + q / k):
					off.visible = true
					c.queue_redraw())
		var tick := Timer.new()
		tick.wait_time = 0.2
		tick.autostart = true
		tick.timeout.connect(func():
			_far.text = "" if not mine.on else "Route zoeken..." if not mine.ready else "Hemelsbreed %d m" % mine.left(me) if mine.cut_off else ("Tot hier: %d m varen" if mine.moved else "%d m varen") % (roundi(mine.left(me) / 10.0) * 10)
			c.queue_redraw())
		c.add_child(tick)
	c.draw.connect(func():
		c.draw_style_box(Look.plate(Look.CREAM, 14, 0), Rect2(Vector2(-8, -8), size_ + Vector2(16, 16)))
		if turned: c.draw_set_transform(Vector2(size_.x, 0), PI / 2)
		c.draw_texture_rect(tex, Rect2(Vector2.ZERO, Map.size * k), false)
		c.draw_set_transform(Vector2.ZERO)
		var lap := PackedVector2Array()
		for i in range(0, Map.route.size(), 4): lap.append(at.call(Map.route[i]))
		lap.append(lap[0])
		if not mine: c.draw_polyline(lap, Color(Look.ORANGE, 0.9), 4.0, true)
		elif mine.on and mine.ready and not mine.cut_off:
			var there := PackedVector2Array([at.call(me)])
			var steps: PackedVector2Array = mine.trail(me)
			for i in range(0, steps.size(), 2): there.append(at.call(steps[i]))
			there.append(at.call(mine.goal))
			c.draw_polyline(there, Look.INK, 9.0, true)
			c.draw_polyline(there, Look.GOLD, 5.0, true)
		for i in p.spots.size():
			if p.here.has(i):
				Look.icon(c, p.thing(), at.call(p.spots[i]), 0.62, Look.GOLD)
				continue
			# Not the exact place: it is somewhere in the circle.
			var o: Vector2 = at.call(p.spots[i] + Vector2(sin(i * 5.1), cos(i * 3.7)) * 38.0)
			c.draw_circle(o, 62.0 * k, Color(Look.INK, 0.30))
			c.draw_arc(o, 62.0 * k, 0, TAU, 32, Look.CREAM, 2.5, true)
			c.draw_string_outline(Look.big(), o + Vector2(-20, 9), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 24, 6, Look.INK)
			c.draw_string(Look.big(), o + Vector2(-20, 9), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 24, Look.CREAM)
		for q in marks:
			var o: Vector2 = at.call(q[0])
			c.draw_circle(o, 13.0, Look.INK)
			Look.icon(c, q[1], o, 0.52, Look.CREAM)
			if q.size() < 3: continue
			# The name of the place this water leads to, on whichever side there is room.
			var wide := Look.big().get_string_size(tr(q[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			var to := Vector2(o.x + 17 if o.x + wide + 34 < size_.x else o.x - wide - 33, o.y - 14)
			c.draw_style_box(Look.plate(Look.INK, 9, 0), Rect2(to, Vector2(wide + 16, 28)))
			c.draw_string(Look.big(), to + Vector2(8, 21), tr(q[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Look.CREAM)
		var o: Vector2 = at.call(me)
		var d := Vector2(-sin(yaw), -cos(yaw))
		if turned: d = Vector2(-d.y, d.x)
		var s := Vector2(-d.y, d.x)
		c.draw_circle(o, 15.0, Look.ORANGE)
		c.draw_colored_polygon(PackedVector2Array([o + d * 13, o - d * 8 + s * 9, o - d * 4, o - d * 8 - s * 9]), Color.WHITE)
		if mine and mine.on:
			var q: Vector2 = at.call(mine.goal)
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-13, -27), q + Vector2(13, -27)]), Look.INK)
			c.draw_circle(q + Vector2(0, -33), 17.0, Look.INK)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5), q + Vector2(-9, -26), q + Vector2(9, -26)]), Look.ORANGE)
			c.draw_circle(q + Vector2(0, -33), 13.0, Look.ORANGE)
			c.draw_circle(q + Vector2(0, -33), 5.0, Look.CREAM))
	if tall and not mine: _put(Look.wrap(Look.label("%d van de 20 %s. In elke cirkel drijft er nog een." % [p.here.size(), {"eend": "eendjes", "klomp": "klompen", "post": "flessen", "hoepel": "boeien", "kaplaars": "laarzen"}[p.thing()]], 21, Look.CREAM, false, 7), room.x), Rect2(m.x, view.y - 62, room.x, 50))


func _progress(on: Control, r: Rect2, k: float, colour: Color) -> void:
	on.draw_style_box(Look.plate(Color(0, 0, 0, 0.25), int(r.size.y * 0.5), 0), r)
	if k > 0.0: on.draw_style_box(Look.plate(colour, int(r.size.y * 0.5), 0), Rect2(r.position, Vector2(maxf(r.size.x * clampf(k, 0.0, 1.0), r.size.y), r.size.y)))


## Your best jump once more: only two bars, what it was, and a tap goes on.
func again(what: String, skip: Callable) -> void:
	_open("herhaal", 0.0)
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = FOCUS_NONE
	for s in ["normal", "hover", "pressed"]: tap.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	tap.pressed.connect(skip)
	_put(tap, Rect2(Vector2.ZERO, view))
	var high := 84.0 if not tall else 170.0
	for y in [0.0, view.y - high]:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.05, 0.06)
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		_put(bar, Rect2(0, y, view.x, high))
	for d in [["Je mooiste sprong", 34, Look.CREAM, high - 62], [what, 30, Look.GOLD, view.y - high + 14]]:
		var l := Look.label(d[0], d[1], d[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_put(l, Rect2(20, d[3], view.x - 40, 48))


## The film while it is being made: what stands on it is in the film. show: [where it is, the trick, the name of the game].
var _clip_parts: Array = []
func clip(place: String, what: String, skip: Callable) -> void:
	again(what, skip)
	for c in _box.get_children():
		if not c is Button: c.queue_free()
	page = "filmpje"
	_clip_parts = []
	var m := margins()
	var f := Look.big()
	for d in [[place, 30, Look.TEAL, m.y + (70 if tall else 20)], [what, 40 if tall else 36, Look.ORANGE, view.y - m.y - (230 if tall else 96)]]:
		var c := Control.new()
		c.mouse_filter = MOUSE_FILTER_IGNORE
		var big := int(d[1])
		while big > 18 and f.get_string_size(tr(d[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > view.x - 110: big -= 1
		var w := f.get_string_size(tr(d[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 44
		c.draw.connect(func():
			c.draw_set_transform(Vector2(view.x * 0.5, 30), -0.02)
			c.draw_style_box(Look.plate(d[2], 12, 0), Rect2(-w * 0.5, -big * 0.75, w, big * 1.5))
			c.draw_string(f, Vector2(-w * 0.5, big * 0.36), tr(d[0]), HORIZONTAL_ALIGNMENT_CENTER, w, big, Look.CREAM if d[2] == Look.TEAL else Look.INK))
		_put(c, Rect2(0, d[3], view.x, 60))
		_clip_parts.append(c)
	var logo := Control.new()
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.draw.connect(_logo.bind(logo))
	var k := 1.0 if tall else 1.15
	_put(logo, Rect2(view.x * 0.5 - 235 * k, view.y * (0.20 if tall else 0.16), 520, 150))
	logo.scale = Vector2.ONE * k
	_clip_parts.append(logo)
	clip_show([true, false, false])


func clip_show(which: Array) -> void:
	for i in _clip_parts.size(): _clip_parts[i].visible = which[i]


## Your progress as a file, and back again. say: what to tell; buttons: [text, main, action].
func copies(say: Array, buttons: Array) -> void:
	_open("kopie", 0.40)
	_back("opties")
	_title("Kopie van je spel")
	var m := margins()
	var w := minf(view.x - 2 * m.x, 760.0)
	var v := _paper(Rect2((view.x - w) * 0.5, m.y + 104, w, 100))
	for i in say.size(): v.add_child(Look.wrap(Look.label(say[i], 26 if i == 0 else 22, Look.WOOD if i == 0 else Look.INK, i == 0), w - 52))
	for q in buttons:
		var b := Look.button(q[0], Look.ORANGE if q[1] else Look.TEAL, 30)
		b.custom_minimum_size.y = 84
		_press(b, q[2])
		v.add_child(b)


## Your friends, one button each: the face, and what you call them.
func friends(who: Array, change: Callable) -> void:
	_open("vrienden", 0.40)
	_back("opties")
	_title("Je vrienden")
	var m := margins()
	var w := minf(view.x - 2 * m.x, 760.0)
	var v := _paper(Rect2((view.x - w) * 0.5, m.y + 104, w, 100))
	v.add_child(Look.wrap(Look.label("Tik op een vriend en geef een eigen naam. Die blijft op je eigen telefoon.", 21, Look.INK), w - 52))
	var grid := GridContainer.new()
	grid.columns = 1 if tall else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for q in who:
		var b := Look.button("", Look.CREAM, 28)
		b.custom_minimum_size = Vector2(w - 52 if tall else (w - 66) * 0.5, 84)
		var file := "res://ui/figuren/%s_0.webp" % String(q[0]).to_lower()
		var face: Texture2D = load(file) if ResourceLoader.exists(file) else null
		b.draw.connect(func():
			if face:
				var s := face.get_size()
				b.draw_texture_rect_region(face, Rect2(14, 6, 66, 66), Rect2(s.x * 0.22, s.y * 0.02, s.x * 0.56, s.x * 0.56))
			else:
				# Somebody without a portrait: the first letter.
				b.draw_circle(Vector2(47, 40), 29, Look.TEAL)
				b.draw_string(Look.big(), Vector2(18, 51), String(q[1]).left(1), HORIZONTAL_ALIGNMENT_CENTER, 58, 32, Look.CREAM)
			b.draw_string(Look.big(), Vector2(96, 50), q[1], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 110, fit(Look.big(), q[1], b.size.x - 110, 28), Look.INK)
			# Who it was, for when you no longer know.
			if q[1] != q[0]: b.draw_string(Look.body(), Vector2(96, 70), "eerst " + q[0], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 110, 15, Color(Look.INK, 0.6)))
		_press(b, change.bind(q[0]))
		grid.add_child(b)


func options(values: Dictionary, from := "home") -> void:
	_open("opties", 0.40)
	_back(from)
	_title("Opties")
	var m := margins()
	if from == "home":
		var fresh := Look.button("Nieuw", Look.WOOD, 26)
		_press(fresh, go.emit.bind("nieuw"))
		_put(fresh, Rect2(view.x - m.x - 120, m.y, 120, 76))
		var safe := Look.button("Kopie", Look.WOOD, 26)
		_press(safe, go.emit.bind("kopie"))
		_put(safe, Rect2(view.x - m.x - 256, m.y, 124, 76))
		var crew := Look.button("Vrienden", Look.WOOD, 26)
		_press(crew, go.emit.bind("vrienden"))
		# Upright there is less room beside the title.
		if tall: crew.add_theme_font_size_override("font_size", 23)
		_put(crew, Rect2(view.x - m.x - (400 if tall else 426), m.y, 134 if tall else 158, 76))
	var w := minf(view.x - 2 * m.x, 760.0)
	var v := _paper(Rect2((view.x - w) * 0.5, m.y + 104, w, 100))
	for d in [["geluid", "Geluid"], ["muziek", "Radio"], ["sturen", "Stuurkracht"], ["schudden", "Camera beweegt"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		v.add_child(row)
		var l := Look.label(d[1], 25, Look.INK)
		l.custom_minimum_size.x = 220
		row.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0 if d[0] != "sturen" else 0.6
		s.max_value = 1.0 if d[0] != "sturen" else 1.4
		s.step = 0.05
		s.value = values[d[0]]
		s.custom_minimum_size = Vector2(w - 310, 56)
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		var track := Look.plate(Color(Look.INK, 0.18), 9, 0)
		track.content_margin_top = 9
		track.content_margin_bottom = 9
		var fill := Look.plate(Look.TEAL, 9, 0)
		s.add_theme_stylebox_override("slider", track)
		s.add_theme_stylebox_override("grabber_area", fill)
		s.add_theme_stylebox_override("grabber_area_highlight", fill)
		for g in ["grabber", "grabber_highlight"]: s.add_theme_icon_override(g, _knob())
		s.value_changed.connect(func(x): setting.emit(d[0], x))
		row.add_child(s)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	v.add_child(line)
	var name_ := Look.label("Beeld", 25, Look.INK)
	name_.custom_minimum_size.x = 220
	line.add_child(name_)
	var hold := VBoxContainer.new()
	hold.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(hold)
	var line2 := HBoxContainer.new()
	line2.add_theme_constant_override("separation", 18)
	v.add_child(line2)
	var name2 := Look.label("Camera", 25, Look.INK)
	name2.custom_minimum_size.x = 220
	line2.add_child(name2)
	var hold2 := VBoxContainer.new()
	hold2.size_flags_horizontal = SIZE_EXPAND_FILL
	line2.add_child(hold2)
	_choice(hold2, [["0", "Gewoon"], ["1", "Ver"], ["2", "Boven"], ["3", "Roer"]], str(int(values.kijk)), func(k):
		setting.emit("kijk", float(k))
		options(values, from), true)
	_choice(hold, [["0", "Vanzelf"], ["1", "Mooi"], ["2", "Vlot"]], str(int(values.beeld)), func(k):
		setting.emit("beeld", float(k))
		options(values, from), true)
	v.add_child(Look.wrap(Look.label("Kaart: Kadaster, AHN en Beeldmateriaal Nederland via PDOK. Huizen: 3DBAG (tudelft3d, 3DGI). Letters: Lilita One en Nunito (OFL). Zangstemmen: Piper, CC0. Alle personen en bedrijven in het spel zijn verzonnen.", 17, Color(Look.INK, 0.8), false), w - 48))


static var _dot: ImageTexture
static func _knob() -> ImageTexture:
	if not _dot:
		var img := Image.create(44, 44, false, Image.FORMAT_RGBA8)
		for y in 44:
			for x in 44:
				var r := Vector2(x - 21.5, y - 21.5).length()
				img.set_pixel(x, y, Color(Look.ORANGE if r < 16.0 else Look.INK, clampf(21.5 - r, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot


## A sound along with the words: about every sixth letter, with the vowel that stands there.
func _mumble(who: String, text: String) -> void:
	if _letters >= text.length() or _letters < _heard: return
	for i in range(_heard, text.length()):
		var c := text[i].to_lower()
		if not c in "aeiou": continue
		_heard = i + 6
		var last := text.length() - i < 12
		mumble.emit(who, c, 1.16 if last and text.ends_with("?") else 0.92 if last and not text.ends_with("!") else 1.0)
		return
	_heard = text.length()


func _process(dt: float) -> void:
	if page == "trucs" and _live.is_valid(): _live.call()
	if page == "praat" and is_instance_valid(_words):
		_letters += dt * 48.0
		_words.visible_ratio = clampf(_letters / maxf(_words.text.length(), 1.0), 0.0, 1.0)
		_mumble(_talk[_line][0], _words.text)
		for side in _cast:
			var a: Dictionary = _cast[side]
			a.t += dt
			a.came += dt
			a.lit = move_toward(a.lit, 1.0 if a.who == _talk[_line][0] else 0.0, dt * 6.0)
		_stage.queue_redraw()
		panel.queue_redraw()
	elif page == "film" and _film[0] != "":
		_letters += dt * 40.0
		_mumble(_film[0], _film[1])
	elif page == "uitslag" and _box:
		_pop += dt
		if _pop < 2.0 and is_instance_valid(panel):
			var c := panel.find_child("sterren", true, false)
			if c: c.queue_redraw()
