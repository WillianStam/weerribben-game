extends "res://tests/race.gd"
## Every race with every boat: does it start and finish, and how fast is it. -s tests/tracks.gd
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var keep := {main.Book.FILE: FileAccess.get_file_as_bytes(main.Book.FILE) if FileAccess.file_exists(main.Book.FILE) else null}
	for t in main.TRACKS.keys().filter(func(k): return not main.TRACKS[k].has("place")):
		for k in ["boat", "punter", "console", "moeras"]:
			main.lap = t
			main._choose("boat", k)
			main.play(true)
			var f: String = main.ghost.path(main._key())
			if not keep.has(f): keep[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
			DirAccess.remove_absolute(f)
			main.play(true)
			main.best = 0.0
			var from: int = main.next_gate
			main.countdown = 0.0
			main.set_physics_process(false)
			main.boat.speed = 14.0
			var p := Pilot.new()
			p.at = main.route_at
			var top := 0.0
			for i in 60 * 260:
				p.drive(main.boat, DT)
				main.boat.step(DT)
				main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
				main._race(DT)
				if main.racing: top = maxf(top, float(posmod(main.next_gate - 1 - from, Map.gates.size())) / main._legs())
				if not main.started: break
			var far: float = Map.route.size() * 4.0 if t == "rond" else main._legs() * 240.0
			check(not main.started and from == main.TRACKS[t].from and top < 1.0, "%s met %s: %.1f s, vaart %.2f, %d sterren" % [t, k, main.race_time, far / main.race_time / (main.Boat.TYPES[k].cruise + main.Boat.TYPES[k].flow), main._race_stars(main.race_time)])
	main._elsewhere()
	check(main.hud.menus.page == "race", "terug naar de banen")
	for f in keep:
		if keep[f] == null: DirAccess.remove_absolute(f)
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(keep[f])
	print("KLAAR banen, fouten: ", bad)
	quit()
