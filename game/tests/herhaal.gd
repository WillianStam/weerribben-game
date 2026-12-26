extends "res://tests/moods.gd"
## At the end of a trick run your best jump comes by once more, in slow motion, and then the points. "beeld": pictures.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	var name_ := "her" + ("t" if root.size.y > root.size.x else "")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.Book.open().set_value("last", "jump", 0.0)
	main.mode = "board"
	main.plank = "kneeboard"
	main._set_player()
	main.play(true)
	var ways := ["left", "up", "right", "down"]
	var n := 0
	var cost := 0
	var made := []
	main.film.pretend = true
	main.boat.event.connect(func(k, _p): if main.boat.is_trick(k): made.append(k))
	while main.started and n < 60 * 100:
		var b = main.boat
		b.steer = signf(sin(n * DT * 1.4))
		if not b.airborne and absf(absf(sin(b.angle)) * 15.0 - b.crest()) < 0.4: b.jump()
		if b.airborne and b.air_time > 0.06 and b.trick == "" and b.tricks_in_air == 0: b.do_trick(ways[made.size() % 4])
		main._physics_process(DT)
		n += 1
		if n % 4 == 0: main._process(DT * 4)
	var a = main.again
	check(made.size() > 3 and a.ready(), "%d trucs, de beste: %s (%.0f), %d beelden" % [made.size(), a.name_, a.worth, a._clip.size()])
	check(main.goals.Book.open().get_value("doelen", "belt", []).size() >= 1, "doelen op het open water: %s" % [main.goals.got])
	check(a.on and main.hud.menus.page == "herhaal", "eerst de herhaling")
	var real: Vector2 = a._keep[0]
	var top := 0.0
	var spun := 0.0
	var t := 0.0
	var pics := 0
	while a.on and t < 20.0:
		main._physics_process(DT)
		main._process(DT)
		t += DT
		top = maxf(top, main.boat.y)
		spun = maxf(spun, main.boat.trick_t)
		if look and pics < 4 and t > 0.8 + pics * 0.8:
			await process_frame
			await _shot(name_ + str(pics))
			pics += 1
	check(top > 0.6 and spun > 0.6 and t > 1.5 and t < 9.0, "%.1f s, %.1f m hoog, %.1f rond" % [t, top, spun])
	check(main._told.any(func(r): return "album" in r), "op de foto")
	check(main.hud.menus.page == "uitslag" and main.boat.pos == real, "dan de uitslag, en je staat weer waar je was")
	if look:
		for i in 30: await process_frame
		main.hud.album._process(1.0)
		await _shot(name_ + "u")
	# The same jump as a film to send round: from the boat, slowly from the side, the name of the game.
	var press := func(text: String) -> bool:
		for q in main.hud.menus.find_children("*", "Button", true, false):
			if text in q.text and not q.is_queued_for_deletion():
				q.pressed.emit()
				return true
		return false
	check(press.call("ilmpje"), "een knop om er een filmpje van te maken")
	check(a.on and a.film and main.hud.menus.page == "filmpje", "hij filmt")
	var shots_ := {}
	var seen := 0
	t = 0.0
	pics = 0
	while a.on and t < 30.0:
		main._physics_process(DT)
		main._process(DT)
		t += DT
		shots_[a.shot] = shots_.get(a.shot, 0.0) + DT
		if a.on and main.cam.is_position_in_frustum(Vector3(main.boat.pos.x, maxf(main.boat.y, 0.0) + 0.7, main.boat.pos.y)): seen += 1
		if look and pics < 8 and (t > 0.4 + pics * 1.35 or a.shot == a.END and a._hold > 0.5):
			await process_frame
			await _shot(name_ + "f" + str(pics))
			pics += 1
	check(shots_.size() == 3 and t > 5.0 and t < 14.0, "drie stukken, samen %.1f s: %s" % [t, shots_])
	check(seen > t * 60.0 * 0.97, "je blijft in beeld (%.0f%%)" % (seen / t / 0.6))
	for i in 4: await process_frame
	check(main.hud.menus.page == "uitslag" and main.boat.pos == real, "klaar, en je staat weer waar je was")
	if look:
		main.hud.album._process(1.0)
		await _shot(name_ + "fz")
	check(press.call("Nog eens") and a.on, "nog eens")
	main.hud.menus.find_children("*", "Button", true, false).filter(func(q): return q.size.x > 600 and not q.is_queued_for_deletion())[-1].pressed.emit()
	check(not a.on, "een tik stopt hem")
	check(press.call("ilmpje"), "en dan staat de uitslag er weer")
	a.done(main.boat)
	main.play(true)
	check(not a.on and not a.ready(), "een nieuwe run begint leeg")
	for i in 400: main._physics_process(DT)
	main._result(100.0, false)
	check(main.hud.menus.page == "uitslag", "zonder truc geen herhaling")
	# Skipped with a tap.
	a._clip = range(60).map(func(_i): return a.WHAT.map(func(k): return main.boat.get(k)))
	main._result(100.0, false)
	check(a.on, "met een sprong wel")
	main.hud.menus.find_children("*", "Button", true, false).filter(func(q): return q.size.x > 600)[-1].pressed.emit()
	await process_frame
	check(not a.on and main.hud.menus.page == "uitslag", "een tik slaat hem over")
	var u := Time.get_ticks_usec()
	for i in 1000: a.record(main.boat)
	print("      %.1f us per beeld" % ((Time.get_ticks_usec() - u) / 1000.0))
	print("KLAAR herhaal, fouten: ", bad)
	quit()
