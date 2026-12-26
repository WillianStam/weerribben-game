extends "res://tests/race.gd"
## Laying out a course of your own, racing it, and sending it to somebody else, course and all. "beeld": pictures.
const Uitdaging = preload("res://scripts/uitdaging.gd")
var look := "beeld" in OS.get_cmdline_user_args()
var n := 0


func _pic() -> void:
	if not look: return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_eb%02d.png" % n)
	n += 1


## Along the lap, or along the course.
func _sail(p, seconds: float, until: Callable) -> void:
	for i in int(seconds * 60.0):
		p.drive(main.boat, DT)
		main._physics_process(DT)
		if i % 15 == 0:
			main._process(DT * 15.0)
			main.boat_node.force_update_transform()
		if look and i % 10 == 0: await process_frame
		if until.call(): return


func _race_it() -> Dictionary:
	main.play(true)
	main.countdown = 0.0
	main.set_physics_process(false)
	var lap := Map.route
	var p := Pilot.new()
	Map.route = Map.way
	main.boat.speed = 14.0
	for i in 60 * 200:
		p.drive(main.boat, DT)
		main.boat.step(DT)
		if i % 20 == 0: main._aim()
		main._race(DT)
		if look and i == 400:
			main._process(DT)
			await _pic()
		if not main.racing and i > 600: break
	Map.route = lap
	return {"done": not main.started, "time": main.race_time}


func _run() -> void:
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	main.Book.open().set_value("baan", "pts", PackedVector2Array())
	main.TRACKS.eigen = main.Baan.mine()
	main._choose("boat", "boat")
	main.lap = "eigen"
	main._page("race")
	main._process(DT)
	await _pic()
	check(not main.TRACKS.eigen.has("pts") and main.hud.menus.page == "race", "nog geen baan")
	main._begin("race")
	main.countdown = 0.0
	main.set_physics_process(false)
	check(main.baan.on and main.game == "vrij" and main.started, "vrij varen om hem uit te zetten")
	var b = main.baan
	main.boat.place(Map.route[96], Map.route[99] - Map.route[96], 12.0)
	main.route_at = 96
	b._tapped()
	check(not b.running, "eerst een aanloop")
	var p := Pilot.new()
	p.at = 98
	await _sail(p, 20.0, func(): return b._pts.size() > 5)
	b.update()
	await _pic()
	b._tapped()
	check(b.running, "gestart")
	b._tapped()
	check(b.on, "te kort om al te finishen")
	await _sail(p, 90.0, func(): return b.far > 640.0)
	await _pic()
	b._tapped()
	var card: Dictionary = main.TRACKS.eigen
	check(not b.on and card.has("pts") and absf(card.far - 640.0) < 60.0 and card.to >= 4, "baan van %.0f m met %d poorten" % [card.get("far", 0.0), card.to + 1])
	check(main.track == "eigen" and Map.course.size() == card.to + 1 and main.hud.menus.page == "uitslag", "hij ligt er, met een kaartje")
	await _pic()
	var first: float = main.best
	check(first > 15.0 and main.prizes.counts.get("eigenbaan", 0.0) >= 1.0, "eerste tijd %.1f s" % first)
	# That is a link already.
	var frames: PackedFloat32Array = main.ghost._new.duplicate()
	var code := Uitdaging.pack({"track": "eigen", "place": Map.place, "pts": card.pts, "day": 0, "kind": "boat", "time": first, "name": "Rooie Rosie", "frames": frames})
	var back := Uitdaging.unpack(Uitdaging.find("Kijk: https://ergens.nl/#u=" + code))
	check(not back.is_empty() and back.pts == card.pts and back.place == "belt" and back.track == "eigen", "de baan komt heel over, in %d tekens" % code.length())
	var way := Map.way.duplicate()
	var r: Dictionary = await _race_it()
	check(r.done and main.ghost.total > 0.0, "gevaren in %.1f s, tegen %.1f" % [r.time, first])
	await _pic()
	main._page("race")
	main._process(DT)
	await _pic()
	check(main.lap == "eigen" and main._own().has("fresh"), "racen of een nieuwe")

	# More than one: each with its own times, and the fifth pushes out the first.
	var one: String = main.TRACKS.eigen.id
	var best_one: float = main.best
	var pts2: PackedVector2Array = card.pts.slice(0, card.pts.size() - 12)
	main.laid(main.Baan.card("belt", pts2), 44.0)
	check(main.Baan.all().size() == 2 and main.best == 44.0 and main._key().ends_with(main.TRACKS.eigen.id) and main.TRACKS.eigen.id != one, "een tweede baan erbij, met een eigen record")
	main._page("race")
	main._process(DT)
	await _pic()
	main.hud.menus.choose_mood.emit(one)
	check(main.TRACKS.eigen.pts == card.pts and main.best == best_one and Map.way == way, "terug naar de eerste: %.1f s staat er nog" % main.best)
	main._begin("baan")
	await _pic()
	check(not main.TRACKS.eigen.has("pts") and main._own().moods.size() == 3, "een nieuwe uitzetten, maar de oude staan erbij")
	main.hud.menus.choose_mood.emit(one)
	for k in 3: main.laid(main.Baan.card("belt", pts2), 50.0 + k)
	check(main.Baan.all().size() == 4 and not main.Baan.all().any(func(c): return c.id == one) and not main.Book.open().has_section_key("race", main.TRACK + "boat_boat_eigen" + one), "meer dan vier: de oudste gaat weg, met zijn record")
	main.Book.open().set_value("baan", "lijst", [])

	# Somebody else's course: yours is still there afterwards.
	main.Book.open().set_value("baan", "pts", PackedVector2Array())
	main._main_menu()
	main.lap = "rond"
	main._challenged(code)
	check(main.hud.menus.page == "uitslag" and main.foe.is_empty(), "eerst een kaartje")
	await _pic()
	main._duel(back)
	check(main.track == "eigen" and Map.way == way and main._strange() and main.ghost.total == back.time, "precies dezelfde baan bij je vriend")
	check(main.ghost.splits.size() == main._legs() - 1, "met tussentijden: %s" % [main.ghost.splits])
	r = await _race_it()
	check(r.done, "ook daar te varen: %.1f s" % r.time)
	main._dare()
	main._main_menu()
	check(main.foe.is_empty() and not main.TRACKS.eigen.has("pts") and main.lap == "rond", "daarna is alles weer van jou")
	# A course through the houses, or junk.
	var land: Dictionary = back.duplicate()
	land.pts = PackedVector2Array()
	for i in 40: land.pts.append(Vector2(30 + i * 12.0, 60))
	main._duel(land)
	check(main.foe.is_empty(), "een baan over land gaat niet door")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var through := 0
	for k in 400:
		var i := rng.randi_range(0, code.length() - 1)
		var other := code.left(i) + "AZaz09-_"[rng.randi() % 8] + code.substr(i + 1)
		if other != code and not Uitdaging.unpack(other).is_empty(): through += 1
	check(through < 12, "geknoeide links: %d van 400 door de controle" % through)
	# The longest there can be still goes in.
	var long := PackedVector2Array()
	for i in 204: long.append((Vector2(500 + 200 * cos(i * 0.06), 500 + 200 * sin(i * 0.06)) / 0.3).round() * 0.3)
	var many := PackedFloat32Array()
	for i in 4001: many.append_array([500.0 + i * 0.1, 0.0, 500.0, 0.0])
	var big := Uitdaging.pack({"track": "eigen", "place": "giethoorn", "pts": long, "day": 0, "kind": "boat", "time": 400.0, "name": "Een hele lange naam", "frames": many})
	check(not Uitdaging.unpack(big).is_empty(), "de langste baan past ook: %d tekens" % big.length())
	print("KLAAR eigenbaan, fouten: ", bad)
	quit()
