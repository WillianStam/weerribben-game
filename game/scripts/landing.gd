extends Control
## A dial round the boat while it hangs in the air. It fills while you turn; the green piece at the top is where you
## have to be when you touch the water, and the drop shows where you will be then. Drop in the green: you land.

const Look = preload("res://scripts/look.gd")
const GREEN := Color(0.42, 0.88, 0.45)
const AMBER := Color(1.0, 0.72, 0.20)
const RED := Color(1.0, 0.30, 0.20)
const WORDS := {"strak": ["Strak geland!", GREEN], "goed": ["Goed geland", GREEN], "net": ["Net aan!", AMBER], "laat": ["Eerder vegen", AMBER], "mis": ["Niet rond", RED]}
const TIMES := ["", "", "2x", "3x"]

var main: Node
## Landings that went well: after a few you know what to do and the words stay away.
var known := 0
var _show := 0.0
var _said := ""
var _since := 9.0
var _short := 0.0
var _at := Vector2.ZERO


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func update(dt: float) -> void:
	var boat = main.boat
	_since += dt
	if boat.verdict != "":
		_said = boat.verdict
		_short = boat.short
		_since = 0.0
		if _said not in ["mis", "laat"]: known += 1
		boat.verdict = ""
	var want: bool = main.started and boat.airborne and boat.launched and (boat.trick != "" or boat.tricks_in_air > 0 or known < 4 and boat.room())
	_show = move_toward(_show, 1.0 if want else 0.0, dt * (9.0 if want else 12.0))
	# The banner of the jump before this one makes room for the dial.
	main.hud.praise.aside = _show if main.started else 0.0
	visible = main.started and (_show > 0.0 or _since < 1.3)
	if not visible: return
	var spot: Vector3 = main.boat_node.position + Vector3(0, 0.7, 0)
	if main._helm_view: _at = Vector2(size.x * 0.5, size.y * 0.46)
	elif not main.cam.is_position_behind(spot): _at = main.cam.unproject_position(spot)
	queue_redraw()


func _draw() -> void:
	var boat = main.boat
	var r := clampf(size.y * 0.27, 150.0, 215.0) if size.x > size.y else size.x * 0.27
	if _show > 0.0 and _since > 0.3:
		var a := _show
		var need: float = boat.needed()
		draw_arc(_at, r, 0, TAU, 72, Color(Look.INK, 0.50 * a), 24.0, true)
		draw_arc(_at, r, _angle(need), _angle(1.0) + 0.05, 24, Color(GREEN, 0.55 * a), 18.0, true)
		if boat.trick != "":
			var ok: bool = boat.at_water() >= boat.turns - 1.0 + need
			var c := GREEN if ok else RED
			var part: float = fposmod(boat.trick_t, 1.0)
			draw_arc(_at, r, _angle(0.0), _angle(part), 60, Color(c, a), 11.0, true)
			var at_: Vector2 = _at + Vector2.from_angle(_angle(part)) * r
			draw_circle(at_, 13.0, Color(Look.CREAM, a))
			draw_circle(at_, 9.0, Color(c, a))
			_drop(_angle(1.0 if boat.at_water() >= boat.turns - 0.001 else fposmod(boat.at_water(), 1.0)), r, c, a)
			if boat.turns > 1: _text(TIMES[boat.turns], _at + Vector2(0, -r - 26), 38, Color(c, a))
		elif boat.tricks_in_air > 0:
			draw_arc(_at, r, 0, TAU, 72, Color(GREEN, a), 11.0, true)
		if known < 4:
			var word := ""
			if boat.trick == "" and boat.tricks_in_air == 0: word = "Veeg!"
			elif boat.trick == "": word = "Rond. Landen maar"
			elif boat.at_water() < boat.turns - 1.0 + need: word = "Te laat..."
			elif boat.room(): word = "Past. Kan nog eentje"
			else: word = "Dit past"
			if size.x > size.y: _text(word, _at + Vector2(r + 190, 10), 27, Color(Look.CREAM, a), 320.0)
			else: _text(word, _at + Vector2(0, r + 44), 27, Color(Look.CREAM, a))
	if _since < 1.3 and _said != "":
		var a := 1.0 - smoothstep(0.9, 1.3, _since)
		var grow := 1.0 - pow(1.0 - minf(_since / 0.25, 1.0), 3.0)
		var c: Color = WORDS[_said][1]
		draw_arc(_at, r * (0.55 + 0.6 * grow), 0, TAU, 72, Color(c, a * (1.0 - 0.75 * grow)), 16.0, true)
		_text(WORDS[_said][0] if _said != "mis" else "Je was pas %d%% rond" % int(_short * 100.0), _at + Vector2(0, -r * (0.75 + 0.25 * grow)), int(38 * (0.7 + 0.3 * grow)), Color(c, a))


## 0 and 1 are at the top, clockwise.
func _angle(turn: float) -> float: return -PI * 0.5 + TAU * turn


## The drop on the outside of the dial, pointing at the place where you touch the water.
func _drop(at: float, r: float, c: Color, a: float) -> void:
	var out := Vector2.from_angle(at)
	var side := out.orthogonal()
	var tip := _at + out * (r + 15.0)
	var mid := tip + out * 24.0
	draw_circle(mid, 13.0, Color(Look.INK, 0.7 * a))
	draw_colored_polygon(PackedVector2Array([tip, mid + side * 10.0, mid + out * 9.0, mid - side * 10.0]), Color(c, a))
	draw_circle(mid, 10.0, Color(c, a))


func _text(what: String, at: Vector2, big: int, c: Color, w := 700.0) -> void:
	draw_string_outline(Look.big(), at - Vector2(w * 0.5, 0), tr(what), HORIZONTAL_ALIGNMENT_CENTER, w, big, 10, Color(Look.INK, 0.8 * c.a))
	draw_string(Look.big(), at - Vector2(w * 0.5, 0), tr(what), HORIZONTAL_ALIGNMENT_CENTER, w, big, c)
