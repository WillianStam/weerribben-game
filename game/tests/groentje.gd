extends "res://tests/story.gd"
## Somebody new sails the jobs of the story and only looks at the arrow. Does it bring them there? -- 0,1,2



func _run() -> void:
	var jobs: Array = (OS.get_cmdline_user_args() + PackedStringArray(["2,3,7,9,13,14,16,18,21"]))[0].split(",")
	Map.go(preload("res://scripts/story.gd").JOBS[int(jobs[0])].get("place", "belt"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.story.finished.connect(func(won, _s, _v, why): if not won: print("   verloren: ", why, " bij ", main.boat.pos, " politie ", main.life.police.pos, " na ", main.story.time))
	for j in jobs:
		main.play_job(int(j), false)
		main.set_physics_process(false)
		main.countdown = 0.0
		if not main.story.running: main.story.go()
		var job: Dictionary = main.story.job
		for p in main.life.poles: p.shake = 0.0
		if main.mode == "board" or job.type in ["chase", "arrest", "score", "cargo"] or main.story.friends():
			main.hud.menus.close()
			continue
		var wild := 0
		var n := 0
		var lifts := 0
		var where := {}
		var dry := 0.0
		var still := 0.0
		var was: Vector2 = main.boat.pos
		var i := 0
		while i < 60 * 240 and main.story.running:
			i += 1
			var boat = main.boat
			var spot = main._spot()
			var to: Vector2 = (main._lead(spot) if spot != null else Map.route[(main.route_at + 6) % Map.route.size()]) - boat.pos
			if to.length() > 14.0 and i % 6 == 0:
				n += 1
				if not main.Course.straight(boat.pos, boat.pos + to * (1.0 - 6.0 / to.length())): wild += 1
			var off := angle_difference(boat.vel_yaw, atan2(-to.x, -to.y))
			boat.steer = clampf(-off * 2.4, -1.0, 1.0)
			boat.brake = boat.speed > 6.0 and absf(off) > 0.75 or job.type == "sneak" and boat.speed > 12.0
			main.life.step(DT, true)
			main.life.nature.step(DT, boat, main.life.birds.groups)
			boat.step(DT)
			main.pursuit.step(DT)
			if job.type == "snow": main.world.winter.update(boat, DT)
			main.story.step(DT)
			if main.course.on: main.course.step(DT, boat.pos)
			main.route_at = Map.nearest_route(boat.pos, main.route_at)
			dry = dry + DT if boat.on_land else 0.0
			still += DT
			if boat.pos.distance_to(was) > 3.5:
				was = boat.pos
				still = 0.0
			if dry > 3.2 or still > 4.0:
				lifts += 1
				where[Vector2i((boat.pos / 20.0).round() * 20.0)] = "gras" if dry > 3.2 else "vast"
				var r: int = Map.nearest_route(boat.pos)
				boat.place(Map.route[r], Map.route[(r + 3) % Map.route.size()] - Map.route[r])
				dry = 0.0
				still = 0.0
			if i % 300 == 0: await process_frame
		# Races can be lost: those ask for more than following the arrow.
		if main.story.done.get(int(j), 0) == 0 and job.type != "race" or lifts > 1 and job.type != "pass": bad += 1
		var won: bool = main.story.done.get(int(j), 0) > 0
		print("GROEN %2s %-9s %-28s %s na %3d s, pijl over land %2d%%, %d keer gered %s" % [j, job.type, job.name, "KLAAR  " if won else "nog bezig" if main.story.running else "mislukt", i / 60, 100 * wild / maxi(n, 1), lifts, where if lifts else ""])
		main.hud.menus.close()
		main.story.done.clear()
	print("KLAAR groentje, fouten: ", bad)
	quit(1 if bad else 0)
