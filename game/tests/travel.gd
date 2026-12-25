extends SceneTree
## To Giethoorn and back: free sailing, races, the chase and the story, each time from the wrong village. -s tests/travel.gd
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node
var bad := 0


func _init() -> void: _run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("OK    " if ok else "FOUT  ", what)
	if not ok: bad += 1


func arrive(to: String) -> void:
	for i in 1500:
		await process_frame
		if current_scene and current_scene != main and current_scene.is_node_ready(): break
	check(current_scene != main and Map.place == to, "aangekomen in " + Map.PLACES[to].name)
	main = current_scene
	main.set_physics_process(false)
	main.set_process(false)


func sail(seconds: float, until := Callable()) -> float:
	main.countdown = 0.0
	var p := Pilot.new()
	p.at = main.route_at
	main.boat.speed = 14.0
	var falls := [0]
	main.boat.crashed.connect(func(_w): falls[0] += 1)
	for i in int(seconds * 60):
		p.drive(main.boat, DT, "weave" if main.pursuit.wouter.state == "on" else "clean")
		main.life.step(DT, true)
		main.boat.step(DT)
		main.pursuit.step(DT)
		if main.game == "story": main.story.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		if main.game == "race": main._race(DT)
		if i % 1800 == 0: print("      ", i / 60, " s: punt ", main.route_at, " poort ", main.next_gate, " vaart ", snappedf(main.boat.speed, 0.1), " omgeslagen ", falls[0])
		if i % 20 == 0: main._process(DT)
		if not main.started: break
	return falls[0]


func _run() -> void:
	var save: PackedByteArray = FileAccess.get_file_as_bytes("user://best.cfg") if FileAccess.file_exists("user://best.cfg") else PackedByteArray()
	change_scene_to_file("res://main.tscn")
	await arrive("belt")
	main.all_boats = true
	main._choose("boat", "boat")
	main._page("vrij")
	main.waters = "giethoorn"
	check(Map.home(), "kiezen alleen is nog niet varen")
	main.mood = "avond"
	main.play(false)
	check(main.hud.menus.page == "reis", "onderweg")
	await arrive("giethoorn")
	check(main.game == "vrij" and main.started and main.mood == "avond", "vrij varen in de avond")
	var falls: float = await sail(200.0)
	check(falls <= 9, "%d keer om in 200 s" % falls)
	print("      na 200 s op punt %d van %d" % [main.route_at, Map.route.size()])
	for t in ["gracht", "giet"]:
		main.lap = t
		main._page("race")
		check(main.track == t and main.hud.menus.page == "race", "baan " + t)
		main.play(true)
		check(Map.place == "giethoorn" and main.game == "race", "blijft hier voor " + t)
		var far: float = main._legs() * 240.0 if t != "giet" else Map.route.size() * 4.0
		check(absf(far - main.TRACKS[t].far) < 30.0, "%s is %.0f m" % [t, far])
		await sail(260.0)
		check(not main.started and main.race_time > 10.0 and main.hud.menus.page == "uitslag", "%s: %.1f s, %d sterren" % [t, main.race_time, main._race_stars(main.race_time)])
	main.pursuit.level = "giethoorn"
	main.play_chase()
	check(main.game == "jacht", "achtervolging")
	main.countdown = 0.0
	main.pursuit.start(2)
	falls = await sail(120.0)
	print("      achtervolging: %.0f s, %d sterren, %d keer om" % [main.pursuit.time, main.pursuit.stars, falls])
	check(main.pursuit.time > 40.0, "langer dan 40 s")
	# The wooden shoes: over water to each of them, and all of them count.
	var nav = preload("res://scripts/nav.gd").new()
	var seen := {}
	var list: Array[int] = [nav.afloat(Map.route[2])]
	seen[list[0]] = true
	var at := 0
	while at < list.size():
		var c := list[at]
		at += 1
		for i in 8:
			if nav._bytes[c * 4] >> i & 1:
				var n: int = c + nav.WAYS[i].y * nav.nx + nav.WAYS[i].x
				if not seen.has(n):
					seen[n] = true
					list.append(n)
	main.game = "vrij"
	main.mode = "boat"
	main.play(false)
	for q in main.prizes.spots:
		if not seen.has(nav.afloat(q, 1)): check(false, "klomp op %s bereikbaar" % q)
		# Somebody may just be sailing past: then once more.
		for go in 3:
			if main.prizes.clogs.has(main.prizes.spots.find(q)): break
			main.boat.place(q + Vector2(6, 0), Vector2(-1, 0))
			for k in 90: main._physics_process(DT)
	check(main.prizes.clogs.size() == 20 and main.prizes.ducks.size() < 20, "alle klompen opgepakt: %d, mist %s" % [main.prizes.clogs.size(), range(20).filter(func(i): return not main.prizes.clogs.has(i))])
	check(main.body.get_children().filter(func(n): return n.has_meta("model")).size() == 2, "klomp op de boeg")
	main._page("prijzen")
	main._page("kaart")
	main._main_menu()
	main._page("plank")
	await arrive("belt")
	check(main.hud.menus.page == "plank" and main.mode == "board", "achter de boot kan alleen thuis")
	main.lap = "gracht"
	main._page("race")
	check(main.hud.menus.page == "race" and Map.home() and main._race_goal(2) > 20.0, "baan van Giethoorn bekijken vanuit huis: %.0f s" % main._race_goal(2))
	main.play(true)
	await arrive("giethoorn")
	check(main.game == "race" and main.lap == "gracht", "race gestart na de reis")
	main.play_job(1, false)
	await arrive("belt")
	check(main.game == "story" and main.story.now == 1, "opdracht gestart na de reis")
	if save.size() > 0:
		var w := FileAccess.open("user://best.cfg", FileAccess.WRITE)
		w.store_buffer(save)
	print("KLAAR reis, fouten: ", bad)
	quit()
