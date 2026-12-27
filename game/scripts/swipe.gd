extends Control
## One thing at a time: swipe, or tap an arrow, for the next one. Dots underneath show how many there are, or the
## colours when that is what you choose.

const Look = preload("res://scripts/look.gd")

signal picked(id)

## [id, name, stars you still need (0 when it is yours)]
var items: Array = []
var at := 0
var size_ := 34
var _drag := 0.0
var _held := false
var _moved := false
var _slide := 0.0
## Which way the last swipe went, so that the new page comes in from the right side.
static var _way := 0
static var _when := 0


static func make(list: Array, on, text := 34) -> Control:
	var s = load("res://scripts/swipe.gd").new()
	s.items = list
	s.size_ = text
	for i in list.size():
		if list[i][0] == on: s.at = i
	s.custom_minimum_size = Vector2(0, 92)
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	return s


## Without the dots, for a row among others.
var _low := false
func squeeze() -> void:
	_low = true
	custom_minimum_size.y = 58


func _ready() -> void:
	if _way != 0 and Time.get_ticks_msec() - _when < 250: _slide = _way * 90.0
	_way = 0


func _process(dt: float) -> void:
	if _held or absf(_slide) < 0.3 and absf(_drag) < 0.3: return
	_slide *= exp(-13.0 * dt)
	_drag *= exp(-16.0 * dt)
	queue_redraw()


func step(way: int) -> void:
	if items.size() < 2: return
	_way = way
	_when = Time.get_ticks_msec()
	picked.emit(items[posmod(at + way, items.size())][0])


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_held = true
			_moved = false
			_drag = 0.0
		elif _held:
			_held = false
			if absf(_drag) > 36.0: step(-1 if _drag > 0.0 else 1)
			elif not _moved:
				if e.position.x < size.x * 0.30: step(-1)
				elif e.position.x > size.x * 0.70: step(1)
		accept_event()
	elif e is InputEventMouseMotion and _held:
		_drag += e.relative.x
		if absf(_drag) > 8.0: _moved = true
		queue_redraw()
		accept_event()


func _draw() -> void:
	if items.is_empty(): return
	var d: Array = items[at]
	var mid := Vector2(size.x * 0.5, 38 if not _low else 29)
	draw_style_box(Look.plate(Color(Look.WOOD, 0.13), 18, 0), Rect2(0, 0, size.x, 72 if not _low else 58))
	var many := items.size() > 1
	if many:
		for way in [-1.0, 1.0]:
			var c := Vector2(mid.x + way * (size.x * 0.5 - 32), mid.y - (2 if not _low else 0))
			draw_circle(c, 23, Look.WOOD)
			draw_polyline(PackedVector2Array([c + Vector2(-4 * way, -10), c + Vector2(6 * way, 0), c + Vector2(-4 * way, 10)]), Look.CREAM, 5.5, true)
	var shift := clampf(_drag + _slide, -120.0, 120.0)
	var fade := 1.0 - absf(shift) / 150.0
	var locked: bool = d.size() > 2 and d[2] > 0
	var room := size.x - 132.0
	var text: String = d[1]
	var n := size_
	while n > 17 and Look.big().get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room - (70.0 if locked else 0.0): n -= 1
	var w: float = Look.big().get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	var x := mid.x - w * 0.5 + shift - (34.0 if locked else 0.0)
	draw_string(Look.big(), Vector2(x, mid.y + n * 0.33), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(Look.INK, fade * (0.55 if locked else 1.0)))
	if locked:
		Look.icon(self, "slot", Vector2(x + w + 26, mid.y - 4), 0.75, Color(Look.WOOD, fade))
		draw_string(Look.big(), Vector2(x + w + 42, mid.y + 8), str(d[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Look.WOOD, fade))
	if many and not _low:
		var gap := minf(18.0, (size.x - 40.0) / items.size())
		for i in items.size():
			var c := Vector2(mid.x + (i - (items.size() - 1) * 0.5) * gap, 84)
			draw_circle(c, 5.5 if i == at else 3.6, Look.ORANGE if i == at else Color(Look.WOOD, 0.45))
