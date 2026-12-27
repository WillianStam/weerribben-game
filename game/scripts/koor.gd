extends Node3D
## The choir of beasts at the fire. Four friends, four animals: they do a row of them, one after the other, and you tap the
## same row. Every time it goes well there is one more. Now and then your eyes are shut, and then you have to go by ear.
## What you hear is always written down as well: many a phone is silent.

const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")

## By seat: what it says, its sound, how high, and the colour of the ring.
const BEASTS := [["Kwak!", "quack", 1.0, Color(0.99, 0.82, 0.25)], ["Boeoe!", "boe", 1.0, Color(0.45, 0.80, 1.0)], ["Woef!", "blaf", 1.05, Color(1.0, 0.48, 0.30)], ["Bèèè!", "bee", 1.0, Color(0.62, 0.92, 0.45)]]
const FIRST := 2
const MOST := 20
const STARS := [5, 8, 12]
## In these rows you do not see who does it.
const BLIND := [5, 8, 11, 14, 17, 20]
## Seconds you may think about one of them.
const PATIENCE := 9.0
const SAYS := [["De eend heeft zich afgemeld.", "Was dat een koe of had je honger?"],
	["Aan de overkant deed iemand een raam dicht.", "Er blaft iets terug. Dat is een goed teken."],
	["Truus belt. Of er iets ontsnapt is.", "Er staat een schaap te luisteren. Het is onder de indruk."],
	["Drie koeien zijn hierheen komen lopen. Ze willen nog een nummer.", "Boer Harm wil jullie huren. Voor het hele seizoen."]]

var main: Node
var on := false
## "voor": they do it, "na": your turn, "pauze": between two rows, "klaar"
var state := ""
var t := 0.0
var row: Array = []
var at := 0
## The longest row that went well.
var best := 0
var stars := 0
## How many mistakes are still allowed.
var spare := 1
var _wait := 0.0
var _note := ""
var _heard := -1
var _loud := [9.0, 9.0, 9.0, 9.0]
var _wrong := 9.0
var _after: Callable
var _box: Control
var _tap: Control
var _end: Control
var _verdict := ""
var _new := false
var _ask: Button


func setup(new_main: Node) -> void:
	main = new_main
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.add_child(_box)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	_box.add_child(_tap)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)
	# At the end of a whole day somebody starts to quack all by himself.
	_ask = Look.button("Beestenkoor", Look.WOOD, 26, func(): begin(main.day._page))
	_ask.visible = false
	main.hud.add_child(_ask)


static func record() -> int: return int(Book.open().get_value("race", "koor", 0))


## The fire burns already. after: when you have had enough of it.
func begin(after: Callable) -> void:
	leave()
	_after = after
	on = true
	_ask.visible = false
	main.fire.stays = true
	main.fire.band = self
	main.hud.menus.close()
	_box.visible = true
	_again()


func _again() -> void:
	row.clear()
	for k in FIRST: _more()
	t = 0.0
	best = 0
	stars = 0
	spare = 1
	_wrong = 9.0
	_loud = [9.0, 9.0, 9.0, 9.0]
	_show("Kijk en luister", 1.6)
	for c in _end.get_children(): c.queue_free()
	var away := Look.button("Stoppen", Color(Look.INK, 0.8), 20, done)
	away.size = Vector2(130, 56)
	away.position = main.hud.menus.edge + Vector2(14, 14)
	_end.add_child(away)


## One more, and never three times the same in a row.
func _more() -> void:
	var may := range(BEASTS.size())
	if row.size() > 1 and row[-1] == row[-2]: may.erase(row[-1])
	row.append(may.pick_random())


func blind() -> bool: return row.size() in BLIND


## They are going to do it, after this many seconds.
func _show(note: String, wait: float) -> void:
	state = "voor"
	at = 0
	_heard = -1
	_note = note
	_wait = wait


## The longer the row, the quicker they are.
func _beat() -> float: return lerpf(0.85, 0.52, clampf((row.size() - FIRST) / 10.0, 0.0, 1.0))


func _sing(i: int) -> void:
	_loud[i] = 0.0
	_heard = i
	main.sound.one(BEASTS[i][1], BEASTS[i][2] * randf_range(0.97, 1.03), 0.75)


func step(dt: float) -> void:
	if not on or main.away: return
	dt = minf(dt, 0.1)
	t += dt
	_wrong += dt
	for i in _loud.size(): _loud[i] += dt
	if state == "klaar": return
	_wait -= dt
	if _wait > 0.0: return
	match state:
		"voor":
			if at < row.size():
				_sing(row[at])
				at += 1
				_wait = _beat()
			else:
				state = "na"
				at = 0
				_heard = -1
				_note = "Nu jij!"
				_wait = PATIENCE
		"na": _miss("Ben je er nog?")
		"pauze":
			_more()
			_show("Ogen dicht!" if blind() else "Eentje erbij", 1.1)


## Your finger on this one.
func press(i: int) -> void:
	if state != "na": return
	_sing(i)
	if i != row[at]:
		_miss("Dat was %s" % ["de eend", "de koe", "de hond", "het schaap"][row[at]])
		return
	at += 1
	_wait = PATIENCE
	if at < row.size(): return
	best = row.size()
	main.sound.one("point", minf(1.0 + 0.04 * best, 1.6), 0.5)
	if best >= MOST:
		finish()
		return
	state = "pauze"
	_note = ["Goed zo!", "Ja!", "Prachtig!", "Wat een koor!"].pick_random()
	_wait = 1.1


## Once you may hear it again. After that it is over.
func _miss(why: String) -> void:
	_wrong = 0.0
	main.sound.one("thud", 1.0, 0.5)
	if spare > 0:
		spare -= 1
		_show(why + ". Nog één kans", 2.0)
	else: finish()


func finish() -> void:
	state = "klaar"
	stars = STARS.filter(func(q): return best >= q).size()
	if main.turns.on:
		var many := best
		leave()
		main.fire.stop()
		main.still_over(many)
		return
	_new = best > record()
	if _new:
		Book.open().set_value("race", "koor", best)
		Book.keep()
	main.prizes.most("koor", best)
	main.prizes.save()
	_verdict = SAYS[stars].pick_random()
	main.sound.one("finish" if stars > 0 else "thud", 1.0, 0.7)
	for c in _end.get_children(): c.queue_free()
	var view_: Vector2 = main.hud.menus.view
	var w := minf(view_.x - 40.0, 520.0)
	var todo := [["Nog eens", Look.ORANGE, _again], ["Klaar", Look.TEAL, done]]
	for i in 2:
		var b := Look.button(todo[i][0], todo[i][1], 28, todo[i][2])
		b.size = Vector2((w - 12.0) * 0.5, 80)
		b.position = Vector2((view_.x - w) * 0.5 + i * (b.size.x + 12.0), view_.y - 110.0 - main.hud.menus.edge.y)
		_end.add_child(b)


## Enough of it.
func done() -> void:
	if not on: return
	var after := _after
	leave()
	after.call()


func leave() -> void:
	if _ask: _ask.visible = false
	if not on: return
	on = false
	state = ""
	_box.visible = false
	main.fire.stays = false
	main.fire.band = main.band


## Everybody an animal, with hands and all. With your eyes shut you do not get to see it.
func sits(i: int, p: Dictionary) -> Dictionary:
	if i >= BEASTS.size(): return p
	if state == "klaar" and stars > 1:
		p.hl = Vector3(-0.32, 1.40 + 0.07 * sin(t * 9.0 + i), -0.12)
		p.hr = Vector3(0.32, 1.40 - 0.07 * sin(t * 9.0 + i), -0.12)
		return p
	if _loud[i] > 0.6 or state == "voor" and blind():
		# Quiet hands: whoever moves is the one that counts.
		p.hl = Vector3(-0.15, 0.50, -0.42)
		p.hr = Vector3(0.15, 0.50, -0.42)
		p.look = Vector3(-0.05, 0, 0)
		return p
	var k := sin(_loud[i] * 24.0)
	p.bend = Vector3(-0.05, 0, 0)
	match i:
		0:
			# Wings.
			p.hl = Vector3(-0.42, 0.88 + 0.13 * k, 0.02)
			p.hr = Vector3(0.42, 0.88 + 0.13 * k, 0.02)
			p.look = Vector3(0.12, 0, 0)
		1:
			# Horns.
			p.hl = Vector3(-0.26, 1.32, -0.06)
			p.hr = Vector3(0.26, 1.32, -0.06)
			p.look = Vector3(0.22, 0, 0)
		2:
			# Paws, and a nose in the air.
			p.hl = Vector3(-0.13, 0.86 + 0.03 * k, -0.40)
			p.hr = Vector3(0.13, 0.86 + 0.03 * k, -0.40)
			p.look = Vector3(0.32, 0, 0)
		3:
			# Hands beside the head for ears, and shaking it.
			p.hl = Vector3(-0.24, 1.10, -0.10)
			p.hr = Vector3(0.24, 1.10, -0.10)
			p.look = Vector3(0.05, 0.30 * k, 0)
	return p


func update(_dt: float) -> void:
	if on: _tap.queue_redraw()
	var may: bool = not on and main.fire.on and not main.fire.told and not main.fire.stays and main.day.on and main.fire._folk.size() >= BEASTS.size()
	if _ask.visible != may: _ask.visible = may
	if may:
		_ask.size = Vector2(220, 64)
		_ask.position = main.hud.menus.edge + Vector2(14, 82)


func view(cam: Camera3D, tall: bool, _dt: float) -> void:
	var f = main.fire
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 58.0 if tall else 40.0
	var e: Vector2 = f.at + f.out * (6.9 if tall else 5.2)
	cam.position = Vector3(e.x, f._low + 1.75, e.y)
	cam.look_at(Vector3(f.at.x, f._low + (0.95 if tall else 0.88), f.at.y))


## Where somebody is on the glass.
func spot(i: int) -> Vector2:
	var p: Vector3 = main.fire._folk[i].global_position + Vector3(0, 0.80, 0)
	return main.cam.unproject_position(p) * _tap.size / Vector2(_tap.get_viewport_rect().size)


## Half of the smallest distance between two of them.
func _size() -> float:
	var least := INF
	for i in BEASTS.size():
		for k in i: least = minf(least, spot(i).distance_to(spot(k)))
	return least * 0.5


func _touch(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not e.pressed: return
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	touch(e.position)


func touch(p: Vector2) -> void:
	if state != "na": return
	var who := range(BEASTS.size())
	who.sort_custom(func(a, b): return spot(a).distance_to(p) < spot(b).distance_to(p))
	if spot(who[0]).distance_to(p) < maxf(_size() * 1.9, 90.0): press(who[0])


func _paint() -> void:
	if state == "": return
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var v := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (74.0 if tall else 8.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 30.0: size = int(size * (v.x - 30.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 10, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	if state == "klaar":
		put.call("Applaus!" if stars > 0 else "Stilte...", top + 30, 34, Look.CREAM, f)
		for k in 3: Look.star(c, Vector2(v.x * 0.5 + (k - 1) * 76.0, top + 86), 30, k < stars)
		put.call("\"%s\"" % _verdict, top + 156, 24, Look.CREAM, small)
		put.call("%s%s" % ["%d beesten op een rij" % best if best > 0 else "Geen enkele rij", ". Je beste tot nu toe!" if _new else ""], top + 190, 21, Look.GOLD, small)
		return
	var shut := state == "voor" and blind()
	if shut: c.draw_rect(Rect2(Vector2.ZERO, v), Color(0.01, 0.01, 0.03, 0.93))
	put.call(_note, top + 34, 34, Color(1.0, 0.62, 0.45) if _wrong < 2.0 else Look.CREAM, f)
	if t < 9.0 and best == 0: put.call("Onthoud wie er wat zegt, en tik ze in dezelfde volgorde aan", top + 66, 21, Look.CREAM, small)
	# A dot for each in the row.
	var gap := minf(24.0, (v.x - 60.0) / row.size())
	var low := v.y - m.y - (60.0 if tall else 30.0)
	for k in row.size():
		var p := Vector2(v.x * 0.5 + (k - (row.size() - 1) * 0.5) * gap, low)
		c.draw_circle(p, gap * 0.36, Color(Look.INK, 0.6), true, -1.0, true)
		if state != "pauze" and k >= at: continue
		c.draw_circle(p, gap * 0.28, Look.GOLD if state != "voor" else Look.CREAM, true, -1.0, true)
	if shut:
		if _heard >= 0 and _loud[_heard] < 0.45: put.call(BEASTS[_heard][0], v.y * 0.52, 64, BEASTS[_heard][3], f)
		return
	var r := minf(_size() * 0.92, 95.0)
	for i in BEASTS.size():
		var p := spot(i)
		if state == "na": c.draw_arc(p, r, 0, TAU, 48, Color(BEASTS[i][3], 0.55), 4.0, true)
		if _loud[i] > 0.5: continue
		var a := 1.0 - smoothstep(0.30, 0.5, _loud[i])
		c.draw_circle(p, r, Color(BEASTS[i][3], 0.16 * a), true, -1.0, true)
		c.draw_arc(p, r * (1.0 + 0.12 * _loud[i]), 0, TAU, 48, Color(BEASTS[i][3], a), 8.0, true)
		var word: String = BEASTS[i][0]
		var wide := f.get_string_size(tr(word), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		var w := Vector2(clampf(p.x - wide * 0.5, 14.0, v.x - wide - 14.0), p.y - r - 10.0)
		c.draw_string_outline(f, w, tr(word), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, Color(Look.INK, 0.85 * a))
		c.draw_string(f, w, tr(word), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(BEASTS[i][3], a))
