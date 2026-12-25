extends Control
## A row of paint: tap one. What you have not earned yet has a lock.

const Look = preload("res://scripts/look.gd")

signal picked(index: int)

var list: Array = []       # [colour, stars you still need]
var at := 0
var _rows := 1


static func make(what: Array, on: int, wide: float) -> Control:
	var s = load("res://scripts/colours.gd").new()
	s.list = what
	s.at = on
	s._rows = 1 if what.size() <= 8 else 2
	s.custom_minimum_size = Vector2(wide, 62 * s._rows)
	return s


func _place(i: int) -> Vector2:
	var cols := ceili(list.size() / float(_rows))
	var row := i / cols
	return Vector2((i % cols + 0.5) * size.x / cols, row * 62 + 31)


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	for i in list.size():
		if e.position.distance_to(_place(i)) < 31.0 and list[i][1] <= 0: picked.emit(i)


func _draw() -> void:
	for i in list.size():
		var c := _place(i)
		if i == at: draw_circle(c, 29, Look.ORANGE)
		draw_circle(c, 24, Look.CREAM if i == at else Color(Look.WOOD, 0.55))
		draw_circle(c, 21.5, list[i][0])
		if list[i][1] > 0:
			draw_circle(c, 21.5, Color(0.1, 0.1, 0.1, 0.45))
			Look.icon(self, "slot", c + Vector2(0, -2), 0.7, Look.CREAM)
