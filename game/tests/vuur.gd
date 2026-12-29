extends "res://tests/moods.gd"
## The fire at the end of the day, wherever that day may end: always a dry place, a boat in the water, and quickly found.
## And not the same three friends every day. "beeld [staand]": a picture of each.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main.hud.album.folder = "user://proef_album"
	await process_frame
	var groups := {}
	for i in 8:
		main.play_day()
		groups[str(main.day.group) + str(main.day.swimmer)] = 1
		main._main_menu()
	check(groups.size() > 2, "niet elke dag dezelfde vrienden: %d van de 8" % groups.size())
	var n := 0
	var worst := 0.0
	var places := [204, 364, 240, 300, 150, 60]
	for i in places:
		main.play_day()
		main.set_process(false)
		main.set_physics_process(false)
		var q: Vector2 = main.day._nearest(main.life.guests._quays, func(p): return p.distance_to(Map.route[i]))
		main.boat.place(q + (Map.route[Map.nearest_route(q)] - q).limit_length(4.0), Vector2(1, 0))
		main.day.over = true
		var t := Time.get_ticks_usec()
		main.day._evening()
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		if main.fire.on and Map.water_distance(main.fire.at) > 2.0 and Map.water_distance(main.boat.pos) < -0.8 and main.fire.at.distance_to(q) < 90.0: n += 1
		if look:
			for k in 100:
				main._process(DT)
				await process_frame
			await _shot("vuur%d" % i)
		else: main._process(DT)
		main._main_menu()
		await process_frame
	check(n == places.size(), "%d van de %d plekken deugen" % [n, places.size()])
	# Every jetty and the whole lap: the boat never on the grass.
	var tried := 0
	var dry := []
	var far := 0.0
	for q in main.life.guests._quays + range(0, Map.route.size(), 7).map(func(k): return Map.route[k]):
		var where: Array = main.fire.spot(q)
		if where.is_empty(): continue
		tried += 1
		var lies: Vector2 = main.fire.pier(where)
		far = maxf(far, lies.distance_to(where[0]))
		if Map.water_distance(lies) > -1.4: dry.append(q)
	check(tried > 50 and dry.is_empty(), "%d plekken langs het water, boot op het gras: %s, hooguit %.0f m lopen" % [tried, dry, far])
	check(main.fire.get_child_count() == 0 and not main.sound.extra.has("vuur"), "daarna is alles weg")
	print("      klaarzetten duurt hooguit %.0f ms, onder het doek" % worst)
	print("KLAAR vuur, fouten: ", bad)
	quit()
