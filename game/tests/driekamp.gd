extends "res://tests/beurt.gd"
## All three on one phone: tricks, the banana and a race. Everybody plays, the points add up. "beeld": pictures.
func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	main.all_boats = true
	main.kind = "moeras"
	main.lap = "riet"
	main._set_player()
	main.outing = "kamp"
	main.players = 1
	main._page("vrij")
	if look:
		for i in 30: main._process(DT)
		await _shot("kamp_blad")
	main.players = 3
	main._begin("kamp")
	var t = main.turns
	check(t.on and t.who.size() == 3 and t.parts.size() == 3, "met zijn drieen, drie onderdelen")
	for part in 3:
		for i in 3:
			await process_frame
			check(t.at == part and t.now == i and _words().contains(t.name_(i) + " is aan de beurt"), "onderdeel %d, %s" % [part + 1, t.name_(i)])
			if look and i == 1: await _shot("kamp%d_beurt" % part)
			_button("Klaar voor de start").pressed.emit()
			check(main.mode == ("board" if part == 0 else "boat") and main.game == ["run", "banaan", "race"][part], "de goede sport")
			var p := Pilot.new()
			p.at = main.route_at
			var ticks := 0
			var steps := 170 * 60
			while t.now == i and t.at == part and main.started and ticks < steps or ticks < 200:
				if ticks > 200:
					if part == 2: p.drive(main.boat, DT)
					else: main.boat.steer = signf(sin(ticks * DT * (1.2 + i * 0.3))) * 0.8
				main._physics_process(DT)
				if ticks % 6 == 0: main._process(DT * 6)
				ticks += 1
				if look and ticks == 900 and i == 1: await _shot("kamp%d_spel" % part)
				if t.now != i or not main.started and ticks > 200: break
			check(t.had[i] != null, "%s: %s na %d s" % [t.name_(i), t._show(i) if t.had[i] != null else "?", ticks / 60])
		await process_frame
		if look: await _shot("kamp%d_stand" % part)
		print("      ", _words())
		if part < 2:
			var all: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Verder:") and not b.is_queued_for_deletion())
			check(all.size() > 0, "verder met het volgende")
			all[-1].pressed.emit()
	check(t.sum.reduce(func(a, b): return a + b) >= 18, "samen %s" % [t.sum])
	check(_words().contains("wint!") or _words().contains("Gelijkspel"), "er is een winnaar")
	check(main.lap == "wijde" and main.kind == "boat", "voor iedereen dezelfde boot")
	main._main_menu()
	check(not t.on and main.lap == "riet" and main.kind == "moeras" and main.boat.type.name == main.Boat.TYPES.moeras.name, "daarna is alles weer van jou")
	check(int(preload("res://scripts/boek.gd").open().get_value("race", "banaan", 0.0)) == 0, "je eigen records blijven leeg")
	print("KLAAR driekamp, fouten: ", bad)
	quit()
