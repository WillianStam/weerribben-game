extends "res://tests/race.gd"
## The double wave: it rises, is called, throws you higher than a ramp when you jump on top, and does no harm when you do nothing.


## One pass over the first roller. at: metres before the top where both thumbs go down, INF never. Gives [highest, crashed, words].
func _pass(which: String, at: float) -> Array:
	main.mode = "board"
	main.plank = which
	main._set_player()
	main.play(true)
	main.countdown = 0.01
	var b = main.boat
	var r: Array = main.double.rollers[0]
	var words := []
	var fell := [false]
	b.event.connect(func(a, _p = 0, _q = 0): words.append(a))
	b.crashed.connect(func(_w): fell[0] = true)
	main._physics_process(DT)
	b.tow_at = float(Array(b.line()).find(r[0])) * 4.0 - 70.0
	b.tow_speed = 15.0
	var high := 0.0
	var done := false
	for i in 60 * 9:
		main._physics_process(DT)
		var left: float = (r[0] - b.pos).dot(r[1])
		if left < at and left > -8.0 and not done and at < INF: done = b.jump()
		if left < 10.0: high = maxf(high, b.y)
		if left < -45.0: break
	for i in 120: main._physics_process(DT)      # down again
	return [high, fell[0], words]


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	var said := [0]
	main.double.called.connect(func(_f): said[0] += 1)
	for b in main.Rider.BOARDS:
		var none := _pass(b, INF)
		check(not none[1] and none[0] < 3.0, "%s: niets doen gaat goed (%.1f m)" % [b, none[0]])
		var early := _pass(b, 6.5)
		var good := _pass(b, 1.0)
		check("Dubbele golf!" in good[2] and good[0] > 3.4 and good[0] < 9.0, "%s: bovenop gesprongen %.1f m" % [b, good[0]])
		check(not "Dubbele golf!" in early[2] and early[0] < good[0] - 0.6, "%s: te vroeg %.1f m" % [b, early[0]])
	check(main.run_high > 3.0 and main.Book.open().get_value("last", "hoog", 0.0) >= main.run_high - 0.06, "hoogste sprong gemeten: %.1f m" % main.run_high)
	check(main.double.rollers.size() >= 3 and said[0] == main.Rider.BOARDS.size() * 3, "%d golven, elke keer geroepen (%d)" % [main.double.rollers.size(), said[0]])
	for r in main.double.rollers:
		check(main.slalom.buoys.all(func(q): return q.p.distance_to(r[0]) > 25.0) and Map.ramps.all(func(q): return q.p.distance_to(r[0]) > 25.0), "vrij van boeien en schansen")
	main._main_menu()
	check(main.double.rollers.all(func(r): return r[2] == 0.0) or not main.double.on, "in het menu is het water vlak")
	print("KLAAR dubbel, fouten: %d" % bad)
	quit()
