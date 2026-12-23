extends "res://tests/race.gd"
## The race of the day: a month of courses, and a skipper who sails some of them. -s tests/daily.gd -- belt
func _run() -> void:
	var where: String = (OS.get_cmdline_user_args() + PackedStringArray(["belt"]))[0]
	Map.go(where)
	main = load("res://main.tscn").instantiate()
	main.waters = where
	root.add_child(main)
	await process_frame
	var Daily = load("res://scripts/daily.gd")
	var first: int = Daily.PLACES.find(where)
	var short := 0
	var dry := 0
	var slow := 0
	var keep := {}
	for k in 30:
		var card: Dictionary = Daily.card(20800 - 20800 % 3 + first + k * 3)
		var t0 := Time.get_ticks_msec()
		Daily.lay(card)
		slow = maxi(slow, Time.get_ticks_msec() - t0)
		if Map.way.size() < Daily.LEAD + card.to * Daily.LEG + 3:
			short += 1
			print("      kort: dag ", card.day, " ", Map.way.size(), " van ", card.to * Daily.LEG)
		for p in Map.way: if Map.water_distance(p) > -0.6: dry += 1
		keep[k] = Map.way.duplicate()
	check(short == 0, "%s: 30 dagen, %d te kort, langzaamst %d ms" % [where, short, slow])
	check(dry == 0, "%d punten op het droge" % dry)
	Daily.lay(Daily.card(20800 - 20800 % 3 + first))
	check(Map.way == keep[0] and keep[0] != keep[1], "zelfde dag zelfde baan, andere dag andere baan")
	var lap := Map.route
	for q in [[0, "boat"], [1, "punter"], [2, "console"], [3, "boat"]]:
		main.TRACKS.dag = Daily.card(20800 - 20800 % 3 + first + q[0] * 3)
		main.lap = "dag"
		main.game = "race"
		main.kind = q[1]
		main.mode = "boat"
		main._set_player()
		main.track = "dag"
		Daily.lay(main.TRACKS.dag)
		main.best = 0.0
		main.menu_open = false
		main.started = true
		main.racing = false
		main.race_time = 0.0
		main.to_start()
		main.set_physics_process(false)
		check(main.boat.pos == Map.way[0] and main.next_gate == 0, "aan de start")
		main.boat.speed = 14.0
		var falls := [0]
		var count := func(w):
			falls[0] += 1
			if falls[0] < 6: print("      ", w, " bij ", main.boat.pos.round(), " punt ", Daily.along(main.boat.pos, main.way_at))
		main.boat.crashed.connect(count)
		var p := Pilot.new()
		Map.route = Map.way
		for i in 60 * 300:
			p.drive(main.boat, DT)
			main.boat.step(DT)
			main.route_at = p.at
			if i % 20 == 0: main._aim()
			main._race(DT)
			if not main.racing and i > 600: break
		Map.route = lap
		main.boat.crashed.disconnect(count)
		check(main.race_time > 20.0 and not main.started, "%s dag %d: %d m in %.1f s, %d keer om, doel %.1f / %.1f, %d sterren" % [q[1], main.TRACKS.dag.day, main.TRACKS.dag.far, main.race_time, falls[0], main._race_goal(2), main._race_goal(3), main._race_stars(main.race_time)])
	print("KLAAR dagrace, fouten: ", bad)
	quit()
