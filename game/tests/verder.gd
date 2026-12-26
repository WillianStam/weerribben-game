extends "res://tests/moods.gd"
## Thrown away by the phone and started again: back to where you were, sailing freely and in the middle of every sort of day.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## The file is read from the disk again, as after a new start.
func _fresh() -> void:
	if main:
		var Book = load("res://scripts/boek.gd")
		Book.write()
		Book._cfg = null
		main._main_menu()
		return
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false)


func _run() -> void:
	var Verder = load("res://scripts/verder.gd")
	await _fresh()
	Verder.forget()
	check(Verder.line(main) == "", "eerst is er niets om naar terug te gaan")
	main.play(false)
	main.lesson.stop()
	main.boat.place(Map.route[300], Map.route[303] - Map.route[300], 12.0)
	main.score = 1234
	var g = main.life.guests
	g.appear(main.boat.pos, 2)
	g.board()
	g.state = "on"
	g.to = Map.route[340]
	main._pause()
	var was: Vector2 = main.boat.pos
	await _fresh()
	check(Verder.line(main).contains("Belt"), "de knop staat er: " + Verder.line(main))
	main._page("verder")
	check(main.started and main.boat.pos.distance_to(was) < 4.0 and main.score == 1234, "zelfde plek, zelfde punten")
	check(main.life.guests.state in ["in", "on"] and main.life.guests.to == Map.route[340], "je vrienden zitten er nog in")
	check(Map.water_distance(main.boat.pos) < -1.0, "op het water")
	for n in 4:
		main.prizes.counts["dag"] = float(n)
		for part in 5:
			main.play_day()
			var d = main.day
			d.part = part - 1
			d.towed = 321.0
			d._next()
			d.hour = 0.4
			main.boat.place(Map.route[200], Map.route[203] - Map.route[200], 9.0)
			var before: Dictionary = d.kept()
			main._pause()
			main._main_menu()
			main._page("verder")
			d = main.day
			var after: Dictionary = d.kept()
			var same: bool = d.on and ["sort", "part", "hour", "towed", "group", "swimmer", "had"].all(func(k): return before[k] == after[k])
			for i in 90: main._physics_process(DT)
			check(same and d.part >= part and (part == 0 or main.life.guests.state in ["in", "on"]) and main.boat.pos.distance_to(Map.route[200]) < 60.0, "dag %s, deel %d: gaat verder" % [before.sort, part])
		await process_frame
	main.day.stop()
	print("KLAAR verder, fouten: ", bad)
	quit(1 if bad else 0)
