extends "res://tests/travel.gd"
## A whole cup: four races in two villages, the points, going on after a stop, the blocks and the card. -s tests/cup.gd

func _race(far: float) -> void:
	main.countdown = 0.0
	var p := Pilot.new()
	p.at = main.route_at
	for i in 60 * 120:
		p.drive(main.boat, DT)
		main.boat.brake = main.boat.speed > far * (main.boat.type.cruise + main.boat.type.flow)
		main.boat.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		main.strijd.step(DT)
		main._race(DT)
		if not main.started: return


func _go(text: String) -> void:
	for b in main.hud.menus.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			b.pressed.emit()
			return
	check(false, "geen knop " + text)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await arrive("belt")
	var Cup = main.Cup
	for c in Cup.CUPS.values():
		check(c.laps.all(func(k): return main.TRACKS.has(k)) and main._place_of(c.laps[-1]) == "belt", "%s eindigt thuis" % c.name)
	Cup._write({})
	main._choose("boat", "boat")
	main._page("cup")
	main._begin("cup")
	await arrive("giethoorn")
	check(main.cup.on and main.track == "gracht" and main.strijd.on, "eerst naar Giethoorn, en ze zijn er alle vier")
	await _race(1.0)
	check(Cup.run().leg == 1 and Cup.table()[0] == "jij" and main.hud.menus.page == "uitslag", "gewonnen: %s" % Cup.run())
	_go("Later verder")
	check(not main.cup.on and main.hud.menus.page == "cup", "later verder")
	main.lap = "gracht"
	main._begin("race")
	check(not main.strijd.on, "tussendoor alleen racen kan gewoon")
	main._main_menu()
	main._page("cup")
	main._begin("cup")
	await arrive("belt")
	for far in [0.80, 0.80, 1.0]:
		check(main.cup.on and main.track == Cup.lap(), "race %d is %s" % [Cup.run().leg + 1, main.track])
		await _race(far)
		var pts: Dictionary = Cup.run().pts
		print("      ", pts)
		check(pts.size() == 5 and pts.values().reduce(func(a, b): return a + b) == 26 * Cup.run().leg, "alle punten verdeeld")
		if Cup.run().leg < 4: _go("Volgende race")
	_go("Naar het podium")
	check(main.scene.on and main.cup.visible and main.cup._folk.size() == 5, "het podium")
	for i in 60 * 14:
		main._process(DT)
		if not main.scene.on: break
	await process_frame
	check(main.hud.menus.page == "uitslag" and not main.cup.visible and Cup.run().is_empty(), "en de uitslag: beste %d" % Cup.stars("sloten"))
	_go("Menu")
	check(main.hud.menus.page == "home" and main.boat_node.visible, "terug naar huis")
	print("KLAAR cup, fouten: ", bad)
	quit()
