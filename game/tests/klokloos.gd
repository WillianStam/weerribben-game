extends "res://tests/race.gd"
## Behind the boat without a clock: it goes on, keeps no record, and stops when you say so.


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	main.mode = "board"
	main.tow_where = "belt"
	main._set_player()
	main._page("plank")
	main.hud.menus.choose_level.emit("0")
	check(main.loose and main.players == 1, "gekozen: zonder klok")
	main._begin("run")
	main.countdown = 0.01
	var b = main.boat
	for i in 60 * 130:
		main._physics_process(DT)
		if i % 30 == 0: main._process(DT * 30)
		if i % 240 == 100:
			b.jump()
			b.vy = 7.0
			b.launched = true
			b.do_trick("left")
	check(main.world.now in ["dag", "avond"] and main.world._between, "de zon zakt")
	check(main.started and main.racing and main.race_time > 125.0, "na %.0f s nog steeds onderweg" % main.race_time)
	check(main.hud.labels.time.text == "" and not main.goals.on, "geen klok in beeld, geen doelen")
	var had: float = main.best
	var points: int = main.score
	check(points > 500, "punten tellen wel: %d" % points)
	main._pause()
	check(main.resting, "pauze")
	main._resume()
	for i in 30: main._physics_process(DT)
	main._pause()
	main._all_done()
	check(not main.started and not main.racing and main.best == had, "klaar, en het record is niet aangeraakt")
	for i in 5: main._process(DT)
	main._main_menu()
	main._page("plank")
	main.hud.menus.choose_level.emit("1")
	main._begin("run")
	check(not main.loose and main.run_time() == main.RUN_TIME and main.goals.on, "met klok is alles gewoon")
	main.loose = true
	main.mode = "boat"
	main._set_player()
	main.play(false)
	check(not main.loose, "in de boot bestaat het niet")
	print("KLAAR klokloos, fouten: %d" % bad)
	quit()
