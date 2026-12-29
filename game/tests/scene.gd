extends SceneTree
## The films from the first to the last picture: every actor on the water, the camera above it, the game as it was
## afterwards, and the way through play_job: film, talk, lesson, job. godot --headless --path game -s tests/scene.gd -- belt
const Map = preload("res://scripts/map.gd")
const Scene = preload("res://scripts/scene.gd")
var bad := 0


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	var where: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "belt"
	Map.go(where)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	for w in {"belt": [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, "vlot", "koffer", "jaar"], "zwartsluis": [12], "kalenberg": [13, 14], "giethoorn": [9], "beulaker": [10, "slot"]}[where]:
		var ended := [0]
		main.game = "story"
		main.menu_open = true
		main.scene.begin(w, func(): ended[0] += 1)
		var dry := []
		var low := 99.0
		var sec := 0.0
		while main.scene.on and sec < 60.0:
			main._process(0.05)
			main.boat.time += 0.05
			sec += 0.05
			if not main.scene.on: break
			low = minf(low, main.cam.position.y)
			for id in main.scene._actors:
				if Map.water_distance(main.scene._actors[id].pos) > -0.3 and not id in dry: dry.append(id)
		await process_frame
		check(ended[0] == 1 and dry.is_empty() and low > 0.4 and main.scene.get_child_count() == 0 and sec < (34.0 if w is String and w == "jaar" else 26.0), "film %s: %.1f s, op het droge %s, laagste camera %.1f" % [w, sec, dry, low])
		main.scene.begin(w, func(): ended[0] += 1)
		main.scene.skip()
		check(ended[0] == 2 and not main.scene.on and main.boat_node.visible and main.life.traffic.visible, "film %s overslaan" % w)
		await process_frame
	if where == "belt":
		# Once more from the list, and then back to the list, with the raft as it is now.
		for k in 80: main.story.done[main.Story.FIRST + k] = 2
		for q in [[17, 72], ["jaar", main.Story.FIRST + 52]]:
			main._page("verhaal")
			main.play_film(q[0], q[1])
			var was: int = main.vlot.shown.size()
			check(main.scene.on and main.hud.menus.page == "film" and was < 7, "de film van %s nog eens, met %d stukken op het vlot" % [q[0], was])
			main.scene.skip()
			check(main.hud.menus.page == "verhaal" and main.vlot.shown.size() == 80 and main.world.late == 0.0, "en dan terug naar de lijst")
	# The whole way in: film, talk, lesson, job.
	var i: int = {"belt": 0, "giethoorn": 38, "beulaker": 43, "zwartsluis": 52, "kalenberg": 56}[where]
	while main.Story.JOBS[i].get("place", "belt") != where: i += 1
	main.story.done = {}
	main.lesson.known = {}
	main.play_job(i)
	check(main.scene.on and main.hud.menus.page == "film", "opdracht %d begint met de film" % (i + 1))
	main.scene.skip()
	check(main.hud.menus.page == "praat", "dan het gesprek")
	main.hud.menus._end_talk()
	if where == "belt":
		check(main.lesson.on and main.started, "dan het lesje")
		main.lesson._finish()
	check(main.countdown > 0.0 and main.game == "story" and main.story.now == i and not main.lesson.on, "dan de opdracht")
	if where == "beulaker":
		main.play_job(47, false)
		main._job_done(true, 3, 5.0, "")
		main.hud.menus._end_talk()
		check(main.scene.on, "na de laatste opdracht het slot")
		main.scene.skip()
		check(main.hud.menus.page == "uitslag", "en dan de uitslag")
	main._main_menu()
	main._page("lessen")
	check(main.hud.menus.page == "lessen", "bladzijde met lesjes")
	print("KLAAR scenes %s, fouten: %d" % [where, bad])
	quit()
