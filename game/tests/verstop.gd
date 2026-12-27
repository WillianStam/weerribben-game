extends "res://tests/race.gd"
## Hide and seek: four friends in reachable places, giggling, found one by one, and a row of boats behind you.
## Run: godot --headless --path game -s tests/verstop.gd -- giethoorn
func _aim(at: Vector2) -> void:
	var to: Vector2 = at - main.boat.pos
	main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)


func _run() -> void:
	var where: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "belt"
	Map.go(where)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	for turn in 3:
		main.verstop._rng.seed = 11 + turn
		main.play_hide(where)
		var v = main.verstop
		check(main.game == "zoek" and v.on and v.hidden.size() == 4, "%s: %d vrienden verstopt" % [where, v.hidden.size()])
		var close := INF
		for a in v.hidden:
			if Map.water_distance(a.spot) > -1.4: check(false, "%s ligt op het droge" % a.who.name)
			for b in v.hidden: if a != b: close = minf(close, a.spot.distance_to(b.spot))
		check(close > 40.0, "ze liggen niet op een kluitje: %.0f m" % close)
		check(v.hidden.all(func(h): return not h.r.crew.visible), "en je ziet alleen waar ze achter zitten")
		check(v.target() == null, "niemand wijst")
		for i in 200: main._physics_process(DT)
		check(main.countdown <= 0.0 and main.started, "tien! ik kom")
		var pointed := false
		var stuck := 0.0
		var t := 0.0
		while main.started and t < 320.0:
			t += DT
			var h: Dictionary = v.nearest()
			if not h.is_empty():
				if not main.course.on or main.course.goal.distance_to(h.spot) > 9.0: main.course.begin(h.spot)
				main.course.step(DT, main.boat.pos)
				if main.boat.pos.distance_to(h.spot) < 12.0: _aim(h.spot)
				elif main.course.line.size() > 1: _aim(main.course.line[mini(3, main.course.line.size() - 1)])
			main.boat.brake = main.boat.speed > 10.0
			main._physics_process(DT)
			if int(t / DT) % 4 == 0: main._process(DT * 4.0)
			if v.found < 4: pointed = pointed or v.target() != null
			stuck = stuck + DT if main.boat.speed < 1.0 else 0.0
			if stuck > 6.0:
				stuck = 0.0
				main.boat.place(main.boat.pos, -preload("res://scripts/boat.gd").dir(main.boat.yaw), 3.0)
			if v.found == 4 and v._after > 2.0 and v._after < 2.0 + DT * 1.5:
				var gaps := []
				for q in v.hidden: gaps.append(snappedf(q.r.pos.distance_to(main.boat.pos), 0.1))
				gaps.sort()
				check(gaps[0] > 4.0 and gaps[3] < 60.0, "alle vier varen mee, op %s m" % [gaps])
		check(v.found == 4 and not main.started and main.hud.menus.page == "uitslag", "ronde %d: %d gevonden in %.0f s, drie sterren onder %.0f s" % [turn + 1, v.found, v.time, v.par])
		check(pointed, "wie gevonden is, wijst de volgende aan")
	main._main_menu()
	await process_frame
	await process_frame
	check(not main.verstop.on and main.verstop.get_child_count() <= 4, "en daarna is het weer stil")
	# Nobody comes: the time runs out, and that is no disaster.
	main.play_hide(where)
	for i in 200: main._physics_process(DT)
	main.verstop.time = main.verstop.TIME - 0.1
	main.boat.anchored = true
	for i in 60:
		if main.started: main._physics_process(DT)
	check(main.hud.menus.page == "uitslag" and main.verstop.stars() == 0, "te goed verstopt: gewoon een uitslag")
	main._main_menu()
	main.outing = "zoek"
	main._page("vrij")
	await process_frame
	check(main.hud.menus.page == "vrij", "de pagina ervoor staat klaar")
	main._news("zoek")
	await process_frame
	check(main.outing == "zoek", "en het nieuws brengt je er")
	print("KLAAR verstop %s, fouten: %d" % [where, bad])
	quit()
