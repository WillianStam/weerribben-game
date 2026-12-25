extends SceneTree
## Checks what thumbs do, without a screen.
const Controls = preload("res://scripts/controls.gd")
var bad := 0

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _init() -> void:
	for v in [Vector2(1558, 720), Vector2(720, 1558)]:
		var s := func(x: float, y: float) -> float: return Controls.strength(Vector2(x, y) * v, v)
		check(is_equal_approx(s.call(0.85, 0.5), 0.3) and s.call(0.85, 0.9) > 0.99, "%s: midden rechts flauw, rechtsonder scherp" % v)
		check(is_equal_approx(s.call(0.15, 0.5), -0.3) and s.call(0.15, 0.9) < -0.99, "links net zo")
		check(s.call(0.85, 0.7) > 0.45 and s.call(0.85, 0.7) < 0.85, "daartussen loopt het geleidelijk op")
	var count := {"jump": 0, "swipe": 0}
	var c := Controls.new()
	c.jump.connect(func(): count.jump += 1)
	c.swipe.connect(func(_w): count.swipe += 1)
	var wait := func(sec: float) -> Array:
		var r := []
		for i in int(sec * 60): r = c.read(1.0 / 60.0)
		return r
	var L := Vector2(200, 600)
	var R := Vector2(1100, 600)
	c.press(0, R); wait.call(0.05); c.release(0); wait.call(0.1); c.press(0, R); wait.call(0.05); c.release(0)
	check(count.jump == 0, "tikken met een duim springt niet")
	c.press(0, R); wait.call(0.6); c.press(1, L); wait.call(0.1); c.release(0); wait.call(0.5)
	check(count.jump == 0, "van duim wisselen bij het sturen springt niet")
	c.clear()
	c.press(0, R); wait.call(0.05); c.press(1, R + Vector2(60, 0))
	check(count.jump == 0, "twee vingers aan dezelfde kant springt niet")
	c.clear()
	c.press(0, R); wait.call(0.1); c.press(1, L)
	check(count.jump == 1, "beide duimen samen springt")
	check(not wait.call(1.0)[1] and count.jump == 1, "blijven rusten na de sprong remt niet en springt niet nog eens")
	c.move(0, R + Vector2(90, 0), true)
	check(count.swipe == 1, "swipe in de lucht is een trick")
	c.clear(); wait.call(0.3); count.swipe = 0
	c.press(0, L)
	for i in 30:
		c.move(0, L + Vector2(i * 22, -i * 6), true); c.read(1.0 / 60.0)
	check(count.swipe == 1, "een lange veeg is een draai (%d)" % count.swipe)
	for i in 20:
		c.move(0, L + Vector2(638 - i * 30, -174), true); c.read(1.0 / 60.0)
	check(count.swipe == 1, "terug naar af in dezelfde beweging telt niet")
	wait.call(0.2)
	for i in 6:
		c.move(0, L + Vector2(38 + i * 25, -174), true); c.read(1.0 / 60.0)
	check(count.swipe == 2, "even stil en dan weer vegen is de tweede")
	c.release(0); wait.call(0.2); c.press(0, L); c.move(0, L + Vector2(90, 0), true)
	check(count.swipe == 3, "loslaten en opnieuw vegen ook")
	c.clear(); wait.call(0.3); count.swipe = 0
	c.press(0, L); c.press(1, R); c.move(0, L + Vector2(0, -90), true); c.move(1, R + Vector2(0, -90), true)
	check(count.swipe == 1, "met twee duimen tegelijk vegen telt een keer")
	count.jump = 1
	c.clear()
	c.press(0, R); wait.call(0.5); c.press(1, L)
	check(not wait.call(0.2)[1] and wait.call(0.3)[1], "tweede duim erbij houden remt")
	print("KLAAR duimen, fouten: ", bad)
	quit()
