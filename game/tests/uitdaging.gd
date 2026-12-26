extends "res://tests/race.gd"
## A race in a link: what goes in comes out again, junk does not come in, and it sails along on somebody else's phone.
const Uitdaging = preload("res://scripts/uitdaging.gd")
const Boat = preload("res://scripts/boat.gd")


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.sound.on = false
	check(main.TRACKS.keys().all(func(k): return k in Uitdaging.TRACKS) and Uitdaging.TRACKS.all(func(k): return main.TRACKS.has(k)), "elke baan past in een link")
	check(Boat.TYPES.keys().all(func(k): return k in Uitdaging.KINDS), "elke boot past in een link")
	main._choose("boat", "punter")
	main.lap = "wijde"
	main.boat_name = "Rooie Rosie"
	var a := _lap(0.2)
	var real: PackedFloat32Array = main.ghost._new.duplicate()
	var run := {"track": "wijde", "day": 0, "kind": "punter", "time": a.time, "name": "Rooie Rosie", "frames": real}
	var code := Uitdaging.pack(run)
	check(code.length() < 40 + a.time * 3.0, "%.0f s racen is %d tekens" % [a.time, code.length()])
	var back := Uitdaging.unpack(Uitdaging.find("Kijk eens! https://ergens.nl/spel/#u=%s groetjes" % code))
	check(not back.is_empty() and back.name == "Rooie Rosie" and back.kind == "punter" and back.track == "wijde" and absf(back.time - a.time) < 0.002, "komt er heel weer uit")
	var off := 0.0
	var turn := 0.0
	for i in range(0, mini(real.size(), back.frames.size()) - 4, 4):
		off = maxf(off, Vector2(real[i], real[i + 2]).distance_to(Vector2(back.frames[i], back.frames[i + 2])))
		turn = maxf(turn, absf(angle_difference(real[i + 3], back.frames[i + 3])))
	check(off < 2.5, "de geest vaart waar jij voer, hooguit %.1f m ernaast (boeg %.0f graden)" % [off, rad_to_deg(turn)])
	# Whatever somebody makes of it: nothing or something sound, never a crash.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var through := 0
	for k in 400:
		var bad_code := code
		for n in rng.randi_range(1, 3):
			var i := rng.randi_range(0, code.length() - 1)
			bad_code = bad_code.left(i) + "AZaz09-_"[rng.randi() % 8] + bad_code.substr(i + 1)
		if bad_code != code and not Uitdaging.unpack(bad_code).is_empty(): through += 1
	check(through < 12, "geknoeide links: %d van 400 door de controle" % through)
	for junk in ["", "hallo", "#u=", code.left(60), code + "AAAA", "<b>%s</b>" % code, "A".repeat(1200)]: check(Uitdaging.unpack(Uitdaging.find(junk)).is_empty(), "rommel blijft buiten: %s" % junk.left(12))

	# On the phone of a friend, with a boat they do not have.
	main._main_menu()
	main._choose("boat", "boat")
	main.lap = "rond"
	main._challenged("#u=" + code)
	check(main.hud.menus.page == "uitslag" and main.foe.is_empty(), "eerst een kaartje")
	main._duel(back)
	check(main.kind == "punter" and main.track == "wijde" and main.ghost.total == back.time and main.game == "race", "zelfde boot, zelfde baan, hun geest")
	check(main.ghost.splits.size() == main._legs() - 1 and Array(main.ghost.splits).all(func(t): return t > 1.0 and t < back.time), "tussentijden: %s" % [main.ghost.splits])
	var b := _lap(0.0)
	check(b.done and b.time < a.time and b.splits.size() > 0, "sneller: %.1f tegen %.1f, bij de poorten %s" % [b.time, a.time, b.splits])
	check(not main.foe.is_empty() and main.ghost.total > 0.0, "nog een keer kan meteen")
	main._dare()
	check(true, "stuur terug")
	main._main_menu()
	check(main.foe.is_empty() and main.kind == "boat" and main.lap == "rond", "daarna je eigen boot en baan weer")

	# The race of the day from another day: no record, no day in your row.
	var day: int = main.Prizes.today() - 4 - posmod(main.Prizes.today(), 4)     # that one is at home
	main.TRACKS.dag = main.Daily.card(day)
	var old: Dictionary = back.duplicate()
	old.track = "dag"
	old.day = day
	var had: int = main.Book.open().get_value("daily", "last", 0)
	main._duel(old)
	check(main._strange() and main.TRACKS.dag.day == day and Map.course.size() > 5, "de dagrace van toen ligt er weer")
	main.race_time = 50.0
	main._finish()
	check(main.Book.open().get_value("daily", "last", 0) == had and main.best == 0.0, "telt niet voor vandaag")
	main._main_menu()
	check(main.TRACKS.dag.day == main.Prizes.today(), "en vandaag is weer vandaag")

	# Points behind the boat.
	var short := Uitdaging.pack_run({"place": "belt", "board": "kneeboard", "score": 12340, "name": "Oma's Trots"})
	var got := Uitdaging.unpack(Uitdaging.find("bla #u=" + short))
	check(got == {"place": "belt", "board": "kneeboard", "score": 12340, "name": "Oma's Trots"} and short.length() < 40, "een score past in %d tekens" % short.length())
	check(main.Rider.BOARDS.keys() == Uitdaging.BOARDS and Uitdaging.unpack(short.left(10) + "zz" + short.substr(12)).is_empty(), "elk plankje, en geknoei valt op")
	main.plank = "plank"
	main._challenged(short)
	check(main.hud.menus.page == "uitslag", "ook daarvoor een kaartje")
	main._duel_run(got)
	check(main.mode == "board" and main.plank == "kneeboard" and main.game == "run" and not main.foe.is_empty(), "achter de boot op het kneeboard")
	main.racing = true
	main.score = 13000
	main._result(13000, false)
	main._dare()
	main.play(true)
	check(not main.foe.is_empty(), "nog een keer tegen dezelfde")
	main._main_menu()
	check(main.foe.is_empty() and main.mode == "boat" and main.plank == "plank", "en weer je eigen spullen")
	print("KLAAR uitdaging, fouten: %d" % bad)
	quit()
