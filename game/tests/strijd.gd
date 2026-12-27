extends "res://tests/race.gd"
## The race against your four friends: on every course of this village they sail through the water, to the finish, and how you
## come in is what the card says. -- giethoorn for another village.

func _ride(t: String, kind: String, part: float) -> Dictionary:
	main.lap = t
	main._choose("boat", kind)
	main.Strijd.wanted = true
	main.play(true)
	main.countdown = 0.0
	main.set_physics_process(false)
	var s = main.strijd
	var p := Pilot.new()
	p.at = main.route_at
	var dry := 0.0
	var seen := {}
	var low := 99.0
	var way := not Map.course.is_empty()
	for i in 60 * 300:
		if way:
			# A course beside the lap: along its own line.
			var to: Vector2 = s.path[mini(s._i + 5, s.path.size() - 1)] - main.boat.pos
			main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.2, -1.0, 1.0)
		else: p.drive(main.boat, DT)
		main.boat.brake = main.boat.speed > part * (main.boat.type.cruise + main.boat.type.flow)
		main.boat.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		s.step(DT)
		main._race(DT)
		seen[s.place] = true
		for r in s.rivals: dry = maxf(dry, Map.water_distance(r.pos))
		if not main.started: break
	return {"done": not main.started, "place": s._done.size() + 1, "time": main.race_time, "dry": dry, "seen": seen.keys(), "title": main.hud.menus.page}


func _run() -> void:
	var where := OS.get_cmdline_user_args()
	if where: Map.go(where[0])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.all_boats = true
	var tracks: Array = main.TRACKS.keys().filter(func(k): return main._place_of(k) == Map.place and k != "eigen")
	for t in tracks:
		for q in [["boat", 1.0], ["boat", 0.80]] if t != tracks[0] else [["boat", 1.0], ["boat", 0.80], ["console", 1.0], ["punter", 0.9], ["boat", 0.6]]:
			var out := _ride(t, q[0], q[1])
			check(out.done and out.title == "uitslag", "%s met %s op %d%%: plek %d in %.1f s, onderweg %s" % [t, q[0], q[1] * 100, out.place, out.time, out.seen])
			check(out.dry < 0.6, "  iedereen blijft in het water (%.1f)" % out.dry)
			if q[1] == 0.6: check(out.place >= 3, "  wie sukkelt wint niet")
	check(main.strijd.rivals.size() == 4, "ze zijn met zijn vieren")
	main.Strijd.wanted = false
	main.play(true)
	check(not main.strijd.on and main.strijd.rivals.is_empty(), "alleen is ook weer alleen")
	print("KLAAR strijd, fouten: ", bad)
	quit()
