extends Control
## The three small jobs of now, under the little map: all of them for a while when you set off, one when it goes a step further.

const Look = preload("res://scripts/look.gd")
const ROW := 44.0
var prizes: Node
var _left := 0.0
var _one := -1


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


## All three, for so many seconds.
func show_all(seconds := 12.0) -> void:
	_one = -1
	_left = seconds


func hide_now() -> void:
	_left = 0.0
	visible = false


## Number i went one further.
func tell(i: int) -> void:
	if _one < 0 and _left > 3.0: return
	_one = i
	_left = 3.5


func _process(dt: float) -> void:
	if _left <= 0.0: return
	_left -= dt
	visible = _left > 0.0
	modulate.a = clampf(_left * 2.5, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if prizes == null: return
	rows(self, range(3).map(func(i): return [prizes.chore_text(i), int(prizes.chores[i][1]), prizes.chore_size(i)]), Look.big(), Look.body(), 1.0, _one)


## Draws them on anything: [text, done so far, how many].
static func rows(on: Control, list: Array, big: Font, body: Font, _k: float, one: int) -> void:
	var which: Array = range(list.size()) if one < 0 else [one]
	var w := on.size.x
	var y := 0.0
	on.draw_style_box(Look.plate(Color(Look.INK, 0.66), 18, 0), Rect2(0, 0, w, which.size() * ROW + 12))
	for i in which:
		var c: Array = list[i]
		on.draw_circle(Vector2(26, y + 28), 9.0, Look.ORANGE)
		var size := 19
		while size > 14 and body.get_string_size(c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w - 118: size -= 1
		on.draw_string(body, Vector2(46, y + 34), c[0], HORIZONTAL_ALIGNMENT_LEFT, w - 114, size, Look.CREAM)
		on.draw_string(big, Vector2(w - 70, y + 35), "%d/%d" % [c[1], c[2]], HORIZONTAL_ALIGNMENT_RIGHT, 54, 21, Look.ORANGE)
		y += ROW
