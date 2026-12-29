extends SceneTree
## The summer with the raft: which job is open when, a new piece after every job, the storm, and the raft as your home.
## Run: godot --headless --path game -s tests/vlot.gd
const Book = preload("res://scripts/boek.gd")
const Map = preload("res://scripts/map.gd")
const Story = preload("res://scripts/story.gd")
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _see(dt: float) -> void:
	main.vlot._process(dt)
	main._process(dt)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	var f: int = Story.FIRST
	check(Story.JOBS.size() == f + 80 and main.vlot.PIECES.size() == 80, "80 opdrachten, 80 stukken")
	check(Story.JOBS.all(func(j): return Story.JOBS.filter(func(q): return q.name == j.name).size() == 1), "geen naam twee keer")
	for k in 80:
		var j: Dictionary = Story.JOBS[f + k]
		if j.part != 16 + k / 4 or j.has("eve") != (k % 4 == 3) or j.raft.is_empty(): check(false, "opdracht %d klopt niet" % (k + 1))
	# In which order.
	var done := {}
	check(Story.may(f, done) and not Story.may(f + 1, done) and not Story.may(f + 3, done), "je begint met de koffer")
	done[f] = 1
	check(Story.may(f + 1, done) and Story.may(f + 2, done) and not Story.may(f + 3, done) and not Story.may(f + 4, done), "dan twee in eigen volgorde, de avond nog niet")
	done[f + 2] = 1
	check(not Story.may(f + 3, done), "de avond pas na alle drie")
	done[f + 1] = 1
	check(Story.may(f + 3, done) and not Story.may(f + 4, done), "nu is het avond")
	done[f + 3] = 1
	check(range(4, 7).all(func(k): return Story.may(f + k, done)) and not Story.may(f + 7, done), "en daarna drie tegelijk")
	# An old save: everything of the village done, nothing of the summer.
	main.story.done = {}
	for i in f: main.story.done[i] = 3
	check(main.story.next_job() == f and main.story.next_old() == f - 1 and main.story.after(f - 1) == -1, "wie alles al had begint aan het vlot")
	main._main_menu()
	check(not main.vlot.visible and not main.vlot.home(), "zonder opdracht nog geen vlot")
	var odd := Story.JOBS.filter(func(j): return not j.unit in ["punten", "helling"] and Story.wish(j).ends_with(" punten") and j.unit != "zwaai")
	check(odd.is_empty(), "bij drie sterren staat wat je moet doen, niet bij: %s" % [odd.map(func(j): return j.name)])
	# The whole summer: win, look, on.
	main.story.done = {}
	var many := 1
	for k in 80:
		var i: int = f + k
		main.story.clear()
		main.game = "story"
		main.mode = Story.JOBS[i].mode
		main._set_player()
		main.story.prepare(i)
		main._job_done(true, 2, 10.0, "")
		main.hud.menus._end_talk()
		if not main.vlot.on:
			check(false, "na opdracht %d geen vlot in beeld" % (k + 1))
			continue
		var fresh: int = main.vlot._wash.size()
		for q in 60: _see(0.05)
		var now: int = main.vlot.shown.size()
		if k == main.vlot.STORM: check(fresh > 12 and now == 5, "de storm neemt %d stukken mee, %d blijven" % [fresh, now])
		elif k == main.vlot.STORM + 1: check(now + fresh > 20, "en alles komt terug")
		elif fresh != 1: check(false, "opdracht %d brengt %d stukken" % [k + 1, fresh])
		var low: float = main.vlot._wash.map(func(m): return m.position.y).max()
		if k != main.vlot.STORM and absf(low) > 0.01: check(false, "stuk %d hangt nog in de lucht" % (k + 1))
		for q in 200:
			if not main.vlot.on: break
			_see(0.1)
		if k in [23, 55]:
			check(main.scene.on, "na de laatste opdracht de slotfilm")
			main.scene.skip()
		check(main.hud.menus.page == "uitslag" and not main.vlot.on, "%d %s: %d stukken, en de uitslag" % [k + 1, Story.JOBS[i].name, main.vlot.shown.size()])
		many += 1
	check(main.vlot.shown.size() == 80 and main.vlot._folk.size() > 7, "aan het eind is alles er: %d stukken, %d mensen" % [main.vlot.shown.size(), main.vlot._folk.size()])
	check(main.story.after(f + 75) == -1, "daarna is het verhaal uit")
	var off: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and "Koffer" in b.text)
	check(off.size() == 1, "en er is een knop om met De Koffer te varen")
	if off:
		off[0].pressed.emit()
		for q in 5: _see(0.05)
		check(main.kind == "koffer" and main.game == "vrij" and Map.place == "belt", "en dan vaar je ermee")
		main._choose("boat", "boat")
	# Home.
	main._main_menu()
	main._process(0.05)
	check(main.boat.pos.distance_to(main.vlot.MID) < 12.0 and Map.water_distance(main.boat.pos) < -2.0, "in het menu lig je bij je vlot")
	main.mood = "dag"
	main.outing = "vrij"
	main.lesson.known = {"varen": true, "ogen": true}
	main.play(false)
	check(main.boat.pos.distance_to(main.vlot.MID) < 12.0 and not main.life.around.is_empty() if "around" in main.life else true, "en vrij varen begint daar")
	check(not main.vlot.blocks(main.boat.pos).is_empty() and main.bom._where() == main.vlot.MID, "het vlot is dicht, en je mag eraf springen")
	# Sitting down.
	for q in 30: _see(0.1)
	main.boat.speed = 0.0
	main.controls.clear()
	for q in 3:
		main.vlot.sit()
		for w in 400:
			if not main.vlot.sitting: break
			_see(0.05)
	check(not main.vlot.sitting and main.started and not main.menu_open and main.mood == "dag", "drie keer gezeten: avond, nacht, en weer dag")
	# Your own flag, and something beside it.
	check(main.vlot.news(8) == "Voor op je vlot: vlag kikker en een flamingo. Ga er even zitten" and main.vlot.news(5) == "", "de uitslag zegt wat erbij kwam")
	main.vlot.sit()
	_see(0.05)
	var talk: String = str(main.vlot._here)
	main.vlot.furnish()
	check(main.hud.menus.page == "vlot", "zittend kun je het vlot inrichten")
	for k in 100: _see(0.05)
	check(main.vlot.sitting and main.hud.menus.page == "vlot" and str(main.vlot._here) == talk, "en dan wacht het gesprek")
	var plain: int = main.vlot._folk.size()
	check(main.vlot._folk.all(func(w): return Vector2(w.position.x - w.get_meta("f")[2].x, w.position.z - w.get_meta("f")[2].z).length() < 0.1), "iedereen zit op zijn eigen plek, dus niemand verdwijnt van dichtbij")
	for d in main.vlot.BESIDE:
		main.vlot._change("ernaast", d[0])
		check((main.vlot.blocks(main.boat.pos).size() == 14) == (d[0] != "") and main.vlot._folk.size() == plain + int(main.vlot.GUEST.has(d[0])), "ernaast: %s" % d[1])
	for d in main.vlot.BESIDE.slice(1):
		main.vlot.beside = d[0]
		var own: Array = main.vlot._talk()
		check(main.vlot.Zitten.TALKS.any(func(q): return q.size() > 2 and q[2] == d[0] and q[1] == own), "ze praten over: %s" % d[1])
	for d in main.vlot.FLAGS:
		main.vlot._change("vlag", d[0])
		check(d[0] == "" or main.vlot._all.has("naam_" + d[0]), "vlag: %s" % d[1])
	check(Book.open().get_value("vlot", "ernaast", "") == "hottub" and Book.open().get_value("vlot", "vlag", "") == "oranje", "en dat blijft bewaard")
	main.vlot._done_furnishing()
	check(main.hud.menus.page == "film" or not main.vlot.sitting, "daarna praten ze verder")
	main.vlot.rise()
	for p in ["vandaag", "verhaal", "dorp", "home"]:
		main._page(p)
		check(main.hud.menus.page == ("verhaal" if p == "dorp" else p), "bladzijde %s" % p)
	main._page("dagrace")
	check(main.hud.menus.page == "race" and main.lap == "dag", "de dagrace staat klaar")
	main._main_menu()
	main._page("heledag")
	check(main.hud.menus.page == "vrij" and main.outing == "dag", "de hele dag staat klaar")
	# Somebody new: one tap on the big card and the story begins; later the same card shows the list.
	var had: Dictionary = main.story.done
	main.story.done = {}
	main._main_menu()
	main.hud.menus.go.emit("verhaal")
	check(main.game == "story" and main.story.now == main.story.next_job(), "een nieuwe speler zit meteen in het verhaal")
	main.story.done = had
	main._main_menu()
	main.hud.menus.go.emit("verhaal")
	check(main.hud.menus.page == "verhaal", "en wie bezig is krijgt de lijst")
	main.hud.praise.clear()
	main.hud.praise.quiet = true
	main.hud.praise.praise("Hoi", "")
	check(not main.hud.praise.busy(), "in de les geen bordjes achter de leskaart")
	main.hud.praise.quiet = false
	print("KLAAR vlot, fouten: ", bad)
	quit()
