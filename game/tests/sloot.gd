extends "res://tests/moods.gd"
## SLOOT behind the boat: you win, you lose, and in between everything that can happen. "beeld": pictures, "staand": upright.
var bad := 0
var look := false
var shots := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _words() -> String:
	return " | ".join(main.hud.menus.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.text))

## good: how often you manage something, from 0 to 1.
func _game(good: float, seen := {}) -> Dictionary:
	var n = main.beside
	var b = main.boat
	var k := 0
	var plan := ""
	var was := ""
	var could := false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while main.started and k < 60 * 900:
		k += 1
		main._physics_process(DT)
		if not main.started: break
		b.steer = signf(sin(k * DT * 1.6))
		if n.state != was:
			was = n.state
			seen[was] = seen.get(was, 0) + 1
			could = rng.randf() < good
			var book: Array = b.tricks.keys().filter(func(q): return not n.used.has(b.tricks[q][0]))
			plan = n.key if was == "jij" else book[-1] if book else "left"
		if n.state in ["jij", "doe"] and could:
			var twice: bool = n.state == "jij" and n._times > 1
			if not b.airborne and b.immune <= 0.0 and k % 50 == 0:
				b.jump()
				b.vy = 9.8 if twice else 7.8
				b.launched = true
			elif b.airborne and b.trick == "" and b.moves.is_empty() and b._air_left() > 0.7: main._trick(plan)
			elif twice and b.trick != "" and b.turns < 2: main._trick(plan)
		elif n.state == "jij" and k % 170 == 0: b.crash("Plons!")
		if look and k % 6 == 0:
			main._process(DT * 6.0)
			await process_frame
			var now: bool = n._show and n._air_t > 0.35 and n._air_t < 0.46 or n.state in ["jij", "doe"] and n.left > 11.2 and n.left < 11.3 or n._sunk > 0.6 and n._sunk < 0.68
			if now and shots < 7:
				await _shot("sl%d" % shots)
				shots += 1
		elif k % 15 == 0:
			main._process(DT * 15.0)
			await process_frame
	await process_frame
	return {"sec": k / 60, "mine": n.mine, "theirs": n.theirs, "rounds": n.rounds}

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": 1, "varen": 1, "ogen": 1}
	main._news("sloot")
	await process_frame
	check(main.letters() and _words().contains("Jij tegen Slof"), "op de kaart: eerst tegen Slof")
	if look: await _shot("sl_kaart")
	for board in (["kneeboard"] if look else ["kneeboard", "plank", "wakeboard", "band", "deur"]):
		main.plank = board
		main.mode = "board"
		main._set_player()
		main.play(true)
		var n = main.beside
		var who: int = n.who
		check(n == main.pals[1] and n.on and who == n.LADDER[["kneeboard", "plank", "wakeboard", "band", "deur"].find(board)], "%s: tegen %s" % [board, n.name_()])
		var seen := {}
		var r: Dictionary = await _game(1.0, seen)
		check(r.theirs == 5 and r.mine < 5 and _words().contains("is de sloot!"), "%s: gewonnen in %d s, %d beurten, zelf %d letters" % [board, r.sec, r.rounds, r.mine])
		check(seen.has("jij") and seen.has("doe") and seen.has("hun"), "alles kwam voorbij: %s" % seen)
		check(who in n.beaten(), "en opgeschreven")
		check(r.sec < 420, "het duurt niet te lang")
		if look:
			await _shot("sl_eind")
	if not look:
		check(main.prizes.counts.get("sloot_alle", 0.0) == 5.0, "alle vijf verslagen: medaille")
		main.play(true)
		var r: Dictionary = await _game(0.0)
		check(r.mine == 5 and _words().contains("Jij bent de sloot!"), "niets gelukt: verloren in %d s" % r.sec)
		main.play(true)
		r = await _game(0.6)
		check(r.mine == 5 or r.theirs == 5, "half om half: %s" % r)
	main._main_menu()
	check(not main.beside.on, "in het menu is de vriend weg")
	main.loose = false
	main.mode = "board"
	main._set_player()
	main.play(true)
	check(main.beside == main.pals[0] and main.beside.on, "de gewone trickrun is weer gewoon")
	print("KLAAR sloot, fouten: ", bad)
	quit()
