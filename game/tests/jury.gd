extends "res://tests/moods.gd"
## The jury on your own raft. "beeld": pictures upright and on its side.
var bad := 0
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)

func _steps(sec: float) -> void:
	for i in int(sec * 60):
		main.jury.step(DT)
		main._process(DT)
		if i % 6 == 0: await process_frame

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	if look: root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.mood = "dag"
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	for k in 24: main.story.done[68 + k] = 2
	var j = main.jury
	for mode in ["boat", "board"]:
		main._choose(mode, "boat")
		main.play(false)
		main.countdown = 0.0
		main.set_process(false)
		main.set_physics_process(false)
		if mode == "boat": main.boat.place(main.vlot.MID + Vector2(-9, 24), Vector2(0.35, -1), 12.0)
		else:
			# The lap of the boat goes past the raft: a little before the nearest point of it.
			var line: PackedVector2Array = main.boat.line()
			var at := 0
			for i in line.size():
				if line[i].distance_to(main.vlot.MID) < line[at].distance_to(main.vlot.MID): at = i
			check(line[at].distance_to(main.vlot.MID) < 40.0, "de lus achter de boot komt langs het vlot (%.0f m)" % line[at].distance_to(main.vlot.MID))
			main.boat.from = maxf(at * 4.0 - 8.0, 0.0)
			main.boat.place()
		for i in 5:
			main._process(DT)
			await process_frame
		check(j.can(), "%s: bij het vlot kijkt de jury" % mode)
		main._on_event("Lekker sprongetje", 50)
		if not main.boat.is_trick("Lekker sprongetje"): check(j._trick.is_empty(), "een sprongetje is geen truc")
		j._trick = []
		var score: int = main.score
		var k: String = "Halve draai" if main.boat.is_trick("Halve draai") else ["Backflip", "Rondje", "Salto", "Tolletje"].filter(func(q): return main.boat.is_trick(q)).front()
		j.note(k, 300)
		j.note(k, 120)
		await _steps(1.0)
		check(j.last.size() == 3 and j.last.all(func(n): return n >= 1 and n <= 10), "%s: drie cijfers: %s" % [mode, j.last])
		check(main.score > score, "en punten")
		await _steps(0.9)
		check(j._cards.all(func(c): return c[0].visible), "ze houden de bordjes omhoog")
		if look: await _shot("jury_" + mode)
		await _steps(3.4)
		check(j._cards.all(func(c): return not c[0].visible), "en weer omlaag")
	var first: float = j.worth("Nieuwe truc", 300)
	j._done = ["Nieuwe truc", "Nieuwe truc"]
	check(j.worth("Nieuwe truc", 300) < first - 2.0, "steeds dezelfde truc levert minder op (%.1f, %.1f)" % [first, j.worth("Nieuwe truc", 300)])
	check(j.opinion("wouter", 9.9, 0.6) == 6 and j.opinion("wouter", 1.0, 0.0) == 6, "Wouter geeft een zes")
	check(j.opinion("oma", 7.0, 0.0) > j.opinion("siem", 7.0, 0.0), "oma is milder dan Siem")
	main._choose("board", "boat")
	main.play(false)
	main.countdown = 0.0
	main.boat.pos = main.vlot.MID + Vector2(0, 100)
	main.boat.speed = 14.0
	main.hud._message = 0.0
	for i in 3: await process_frame
	main.vlot.visible = true
	j.step(DT)
	check("jury" in main.hud.labels.message.text, "je hoort op tijd dat ze kijken: %s" % main.hud.labels.sub.text)
	check(not j.can(), "te ver weg kijkt er niemand")
	main._main_menu()
	check(j._cards.all(func(c): return not c[0].visible) and not j.can(), "in het menu geen bordjes")
	print("KLAAR jury, fouten: ", bad)
	quit()
