extends Control
## The three small jobs of now, under the little map: all of them for a while when you set off, one when it goes a step further.

const Look = preload("res://scripts/look.gd")
const ROW := 44.0
var prizes: Node
## Something else to show than the jobs of free roam: gives rows of [text, done so far, how many].
var other: Callable
## Behind the boat: the jobs that only the skipper can do stay away.
var board := false
const SKIPPER := ["bocht", "sleep", "vriend", "gast", "vis", "hap", "brugsprong", "keilen"]
var _left := 0.0
var _one := -1


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


## Which of the three you can do now.
func mine() -> Array:
	return range(3).filter(func(i): return not board or not prizes.CHORES[prizes.chores[i][0]][0] in SKIPPER)


## All three, for so many seconds.
func show_all(seconds := 12.0) -> void:
	_one = -1
	_left = seconds


## Something is being said that needs the room: out of the way for as long as that takes.
var aside := false
var _room := 1.0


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
	_room = move_toward(_room, 0.0 if aside else 1.0, dt * 6.0)
	modulate.a = clampf(_left * 2.5, 0.0, 1.0) * _room
	queue_redraw()


func _draw() -> void:
	if other.is_valid():
		var list: Array = other.call()
		if not list.is_empty(): rows(self, list, Look.big(), Look.body(), 1.0, _one if _one < list.size() else -1)
		return
	if prizes == null: return
	var now := mine()
	if now.is_empty() or _one >= 0 and not _one in now: return
	rows(self, now.map(func(i): return [prizes.chore_text(i), int(prizes.chores[i][1]) * prizes.chore_unit(i), prizes.chore_size(i) * prizes.chore_unit(i)]), Look.big(), Look.body(), 1.0, now.find(_one) if _one >= 0 else -1)


static func _far(c: Array) -> String: return "%d/%d" % [c[1], c[2]] if c[2] < 1000 else "%d%%" % (100 * c[1] / c[2])


## Draws them on anything: [text, done so far, how many].
static func rows(on: Control, list: Array, big: Font, body: Font, _k: float, one: int) -> void:
	var which: Array = range(list.size()) if one < 0 else [one]
	var w := on.size.x
	var y := 0.0
	on.draw_style_box(Look.plate(Color(Look.INK, 0.66), 18, 0), Rect2(0, 0, w, which.size() * ROW + 12))
	# First all the dots, then all the words, then all the numbers: like with like is drawn in one go.
	var pen := Look.Pen.new()
	for k in which.size(): pen.draw_circle(Vector2(26, k * ROW + 28), 9.0, Look.ORANGE)
	pen.flush(on)
	for i in which:
		var c: Array = list[i]
		var size := 19
		var room := w - 46.0 - 26.0 - big.get_string_size(TranslationServer.translate(_far(c)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		while size > 12 and body.get_string_size(TranslationServer.translate(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room: size -= 1
		on.draw_string(body, Vector2(46, y + 34), TranslationServer.translate(c[0]), HORIZONTAL_ALIGNMENT_LEFT, room, size, Look.CREAM)
		y += ROW
	y = 0.0
	for i in which:
		var c: Array = list[i]
		on.draw_string(big, Vector2(w - 116, y + 35), TranslationServer.translate(_far(c)), HORIZONTAL_ALIGNMENT_RIGHT, 100, 20, Look.ORANGE)
		y += ROW
