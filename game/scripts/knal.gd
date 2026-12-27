extends Node
## Midnight on the raft: your friends count down, and on every count you send up a rocket. Tap when the ring closes on the dot.
## They count together, so it is as good as they are: Slof says seven twice.

const Look = preload("res://scripts/look.gd")
const CALLS := [["Tien!", ""], ["Negen!", ""], ["Acht!", ""], ["Zeven!", ""], ["Zeven!", "Krullie: \"Slof.\""], ["Zes!", "Slof: \"Sorry.\""], ["Vijf!", ""], ["Vier!", ""], ["Drie!", ""], ["Twee!", ""], ["Eén!", ""], ["NUL!", ""]]
const BEAT := 1.05
const FIRST := 3.4           # seconds before the first count
const GOOD := 0.27
const SHARP := 0.12
const AFTER := 8.0           # how long you may look at it

var main: Node
var on := false
## tel (counting) and feest (looking).
var state := ""
var clock := 0.0
var hits := 0
var sharp := 0
## Which count the next tap belongs to, and what became of every count: 0 not yet, 1 hit, 2 sharp, -1 missed.
var marks: Array = []
var slack := 1.0             # wider for somebody who has lost before
var _after := Callable()
var _tap: Control
var _said := -1
var _word := ["", 0.0, Color.WHITE]
var _flash := 9.0
var _boom := 0.0


func setup(new_main: Node) -> void:
	main = new_main
	_tap = Control.new()
	_tap.visible = false
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	main.hud.add_child(_tap)


static func due(i: int) -> float: return FIRST + i * BEAT


func begin(after: Callable, help := 0) -> void:
	on = true
	state = "tel"
	clock = 0.0
	hits = 0
	sharp = 0
	slack = 1.0 + 0.2 * help
	_after = after
	_said = -1
	_flash = 9.0
	_word = ["", 0.0, Color.WHITE]
	marks = []
	marks.resize(CALLS.size())
	marks.fill(0)
	_tap.visible = true


func stop() -> void:
	on = false
	state = ""
	if _tap: _tap.visible = false


## The count that is closest and has not been used yet, or -1.
func _near() -> int:
	var i := roundi((clock - FIRST) / BEAT)
	return i if i >= 0 and i < CALLS.size() and marks[i] == 0 else -1


func press() -> void:
	if not on: return
	if state == "feest":
		_up(1, 0.6)
		return
	var i := _near()
	if i < 0: return
	var off := clock - due(i)
	if absf(off) > GOOD * slack:
		# Far too early: that rocket is gone, and this count with it.
		if off < 0.0 and absf(off) < BEAT * 0.45: _miss(i, "Te vroeg!")
		return
	var neat := absf(off) < SHARP * slack
	marks[i] = 2 if neat else 1
	hits += 1
	if neat: sharp += 1
	_flash = 0.0
	_word = ["Precies!" if neat else "Raak", 0.6, Look.GOLD if neat else Look.CREAM]
	main.shake = maxf(main.shake, 0.10)
	main.prizes.add("vuurpijl")
	_up(3 if i == CALLS.size() - 1 else 2 if neat else 1, 0.75)


func _miss(i: int, text: String) -> void:
	marks[i] = -1
	_word = [text, 0.7, Color(0.98, 0.50, 0.38)]
	main.sound.one("plop", 0.7, 0.6)


## Up from the raft, and open above it.
func _up(many: int, loud: float) -> void:
	var mid: Vector2 = main.vlot.MID
	for k in many:
		var a := randf_range(-0.9, 0.9)
		main.world.jaar.launch(Vector3(mid.x + 3.0 + 26.0 * a, randf_range(15.0, 25.0), mid.y - randf_range(18.0, 42.0)))
	main.sound.one("pijl", randf_range(0.9, 1.15), loud)


func step(dt: float) -> void:
	if not on: return
	clock += dt
	_flash += dt
	_word[1] = maxf(0.0, _word[1] - dt)
	var sky = main.world.jaar
	if state == "tel":
		# Not yet: now and then one in the village, far away.
		sky.clock = minf(sky.clock, sky.MIDNIGHT - 1.0)
		sky._next = maxf(sky._next, 0.5)
		var now := int(floor((clock - FIRST) / BEAT))
		if clock >= FIRST and now != _said and now < CALLS.size():
			_said = now
			main.sound.one("beep" if now < CALLS.size() - 1 else "klok", 1.0 + 0.03 * now, 0.6)
		for i in CALLS.size():
			if marks[i] == 0 and clock > due(i) + GOOD * slack: _miss(i, "Te laat!" if i > 0 else "Tik op de tel!")
		if clock > due(CALLS.size() - 1) + 0.45: _midnight()
	else:
		_boom -= dt
		if _boom <= 0.0:
			_boom = randf_range(0.40, 0.62)
			_up(1, 0.4)
		# Only ours: more at the same time and they put each other out.
		sky._next = 1.0
		if clock > AFTER: _done()


func _midnight() -> void:
	state = "feest"
	clock = 0.0
	_boom = 0.0
	main.world.jaar.clock = main.world.jaar.MIDNIGHT
	main.sound.one("klok", 1.0, 0.9)
	main.sound.one("finish", 1.0, 0.6)
	main.prizes.add("nieuwjaar")


func _done() -> void:
	var then := _after
	stop()
	if then.is_valid(): then.call(hits)


func _touch(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not e.pressed: return
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	press()


func _unhandled_key_input(e: InputEvent) -> void:
	if on and e.pressed and not e.is_echo() and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_UP, KEY_W]: press()


func update() -> void:
	if on: _tap.queue_redraw()


func _paint() -> void:
	var c := _tap
	var v := c.size
	var tall: bool = main.hud.tall
	var top: float = main.hud.menus.edge.y + (90.0 if tall else 16.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 30.0: size = int(size * (v.x - 30.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 10, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	if state == "feest":
		var k := minf(1.0, clock * 3.0)
		put.call("Gelukkig nieuwjaar!", top + 46, int(54 * (0.6 + 0.4 * k)), Color(Look.GOLD, k), Look.big())
		if clock > 1.6: put.call("%d van de %d op de tel" % [hits, CALLS.size()], top + 86, 24, Look.CREAM, Look.body())
		return
	# Every count a dot: which ones went up in time.
	for i in CALLS.size():
		var q := Vector2(v.x * 0.5 + (i - (CALLS.size() - 1) * 0.5) * 24.0, top + 8)
		c.draw_circle(q, 9.0, Color(Look.INK, 0.6))
		c.draw_circle(q, 6.0, [Color(1, 1, 1, 0.25), Look.CREAM, Look.GOLD, Color(0.85, 0.32, 0.24)][marks[i] if marks[i] >= 0 else 3])
	var mid := Vector2(v.x * 0.5, v.y * (0.80 if tall else 0.78))
	if clock < FIRST - BEAT * 1.1:
		put.call("Een kist vuurpijlen, en ze tellen af", top + 62, 34, Look.CREAM, Look.big())
		put.call("Tik als de ring om de stip sluit", top + 98, 24, Look.GOLD, Look.body())
	elif _said >= 0:
		var since := clock - due(_said)
		put.call(CALLS[_said][0], top + 84, int(64 + 26 * exp(-since * 7.0)), Look.CREAM, Look.big())
		if CALLS[_said][1] != "": put.call(CALLS[_said][1], top + 118, 23, Look.GOLD, Look.body())
	var pop := exp(-_flash * 7.0)
	c.draw_circle(mid, 40.0 + 10.0 * pop, Color(Look.INK, 0.62), true, -1.0, true)
	c.draw_circle(mid, 30.0 + 8.0 * pop, Look.ORANGE.lerp(Look.GOLD, pop), true, -1.0, true)
	c.draw_arc(mid, 40.0, 0, TAU, 48, Color(Look.CREAM, 0.9), 4.0, true)
	for i in CALLS.size():
		if marks[i] != 0: continue
		var left := due(i) - clock
		if left > BEAT * 1.15 or left < -0.12: continue
		var see := clampf(1.0 - left / (BEAT * 1.15), 0.0, 1.0)
		c.draw_arc(mid, 40.0 + maxf(left, 0.0) * 110.0, 0, TAU, 64, Color(Look.GOLD, 0.35 + 0.65 * see), 7.0, true)
		break
	if _word[1] > 0.0: put.call(_word[0], mid.y - 74.0, 32, Color(_word[2], minf(1.0, _word[1] * 3.0)), Look.big())
