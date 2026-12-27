extends "res://tests/race.gd"
## Modder: waits on a bank, comes along, fetches the bottle and finds his way back; and stays away where he does not belong.
## Run: godot --headless --path game -s tests/hond.gd   (without --headless: pictures)


const Boat = preload("res://scripts/boat.gd")


func _shot(n: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_%s.png" % n)


func _go(sec: float, till := Callable()) -> bool:
	for i in int(sec / DT):
		main._physics_process(DT)
		main._process(DT)
		if till.is_valid() and till.call(): return true
		if i % 60 == 0: await process_frame
	return not till.is_valid()


func _see(n: String) -> void:
	if DisplayServer.get_name() != "headless": await _shot(n)


func _start(game := "vrij") -> void:
	main.waters = Map.place
	main.play(game == "race")
	main.world.mood("dag")
	main.countdown = 0.0


func _run() -> void:
	seed(4)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": 1, "varen": 1, "ogen": 1}
	main.mood = "dag"
	var h = main.hond
	check(not h.known(), "eerst kent niemand hem")
	_start()
	await _go(0.3)
	check(h.state == "kant" and h.visible, "hij zit op de kant")
	check(Map.water_distance(h.pos) > 0.5 and Map.water_distance(h.pos) < 2.0, "op het droge, vlak aan het water (%.1f)" % Map.water_distance(h.pos))
	# Come alongside.
	var way: Vector2 = Vector2(-sin(h._yaw), -cos(h._yaw))
	main.boat.place(h.pos + way * 5.0, way.orthogonal(), 4.0)
	main.gear = 0
	await _go(0.1)
	await _see("h0")
	check(await _go(6.0, func(): return h.state == "boord"), "je vaart langs en hij springt aan boord")
	check(h.known(), "en dat blijft zo")
	await _go(1.0)
	await _see("h1")
	h._woof(9.0)
	main.cam.position = h.global_position + Vector3(1.6, 1.0, -1.9)
	main.cam.look_at(h.global_position + Vector3(0, 0.5, 0))
	await _see("h1b")
	# Out on open water, at speed, and a bottle overboard.
	_start()
	main.gear = 2
	main.boat.place(Vector2(760, 220), Vector2(1, 0), 20.0)
	await _go(1.5)
	check(h.aboard(), "een nieuwe tocht: hij zit er al")
	check(h.global_position.distance_to(Vector3(main.boat.pos.x, 0.8, main.boat.pos.y)) < 2.6, "op zijn plek op de boeg")
	await _see("h2")
	for u in main.life.traffic.boats: u.pos = Vector2.ZERO
	var was: int = main.prizes.counts.get("modder", 0)
	main.toss.splash.emit(Vector3(main.boat.pos.x + 9.0, 0.0, main.boat.pos.y + 5.0))
	check(h.state == "sprong", "het flesje ligt in het water en hij springt")
	await _go(0.35)
	await _see("h3")
	check(await _go(8.0, func(): return h.state == "terug"), "hij heeft het flesje")
	main.cam.position = h.global_position + Vector3(1.8, 1.3, 1.6)
	main.cam.look_at(h.global_position + Vector3(0, 0.4, 0))
	await _see("h4")
	main.gear = 1
	check(await _go(30.0, func(): return h.state == "sprong"), "en haalt je weer in")
	await _see("h5")
	check(await _go(2.0, func(): return h.state == "boord"), "terug aan boord")
	check(main.prizes.counts.get("modder", 0) == was + 1, "dat telt voor de medaille")
	await _go(0.4)
	await _see("h6")
	# Round the canals of the village: he follows your wake, not the crow.
	_start()
	var p = Pilot.new()
	p.at = main.route_at
	for i in 60 * 12:
		p.drive(main.boat, DT)
		main._physics_process(DT)
		main._process(DT)
	h.fetch(Vector3(main.boat.pos.x, 0, main.boat.pos.y) - Vector3(Boat.dir(main.boat.yaw).x, 0, Boat.dir(main.boat.yaw).y) * 6.0)
	check(h.state == "sprong", "ook in de sloot springt hij")
	var land := 0.0
	var sec := 0.0
	while h.state != "boord" and sec < 60.0:
		sec += DT
		p.drive(main.boat, DT)
		main.boat.brake = sec > 6.0
		main._physics_process(DT)
		main._process(DT)
		if h.state == "terug" and Map.water_distance(h.pos) > 1.0: land += DT
	check(h.state == "boord", "terug na %.0f s" % sec)
	check(land < 1.5, "door het water, niet door de tuinen (%.1f s over land)" % land)
	# Not everywhere.
	main.Dress.me.hond = ["thuis", 1]
	_start()
	await _go(0.3)
	check(not h.visible, "thuis is thuis")
	main.Dress.me.hond = ["mee", 1]
	_start()
	await _go(0.3)
	check(h.visible, "en mee is mee")
	main.kind = "punter"
	main._set_player()
	for k in ["punter", "console", "ski", "kanadees", "ton", "moeras", "speed", "zwaan", "sloep", "jol", "visser", "rubber", "koffer", "fluister"]:
		main.kind = k
		main._set_player()
		_start()
		await _go(0.5)
		check(h.aboard(), "%s: hij zit erop" % k)
		await _see("hb_" + k)
	# He smells an animal that is not on the card yet, and looks that way.
	main.kind = "boat"
	main._set_player()
	_start()
	main.gear = 0
	var beast: Dictionary = main.life.nature.list.filter(func(a): return a.kind == "ooievaar")[0]
	for a in main.life.nature.list: if a != beast: a.seen = true
	await _go(0.2)
	h._sniff = 0.0
	var ahead: Vector2 = Boat.dir(main.boat.yaw)
	beast.at = main.boat.pos + ahead * 45.0 - ahead.orthogonal() * 20.0
	beast.node.position = Vector3(beast.at.x, 0.5, beast.at.y)
	beast.seen = false
	await _go(1.5)
	check(h._smell == beast, "hij ruikt de ooievaar")
	check(absf(h._look) > 0.2, "en hij kijkt ernaar (%.2f)" % h._look)
	check(signf(h._look) == signf(angle_difference(main.boat.yaw, atan2(-(beast.at - main.boat.pos).x, -(beast.at - main.boat.pos).y))), "de goede kant op")
	h._look = 3.0
	h._pose(0.2, 0.0, -2.9, 0.0)
	check(absf(h._look) < 3.0, "zijn kop draait langs voren, niet over zijn rug (%.2f)" % h._look)
	await _see("h7")
	beast.seen = true
	await _go(0.2)
	check(h._smell.is_empty(), "gezien is gezien")
	# Behind the boat: he looks back at you, and a big jump is worth a bark.
	main.mode = "board"
	main.kind = "boat"
	main._set_player()
	main.play(false)
	main.countdown = 0.0
	await _go(1.0)
	check(h.aboard() and h.global_position.distance_to(main.tow_node.global_position) < 3.5, "achter de boot zit hij op de sleepboot")
	var see: Vector2 = -Vector2(h.global_basis.z.x, h.global_basis.z.z)
	check(see.dot((main.boat.pos - h.pos).normalized()) > 0.5, "en hij kijkt naar jou")
	h._bark = 0.0
	main._on_landed(1.3)
	check(h._bark > 5.0, "een hoge sprong: woef")
	h.fetch(Vector3(main.boat.pos.x, 0, main.boat.pos.y))
	check(h.state == "boord", "hij blijft daar zitten")
	main.mode = "boat"
	main._set_player()
	main.play_job(0, false)
	await _go(0.3)
	check(not h.visible, "in het verhaal is de boeg voor de spullen")
	main.menu_open = true
	main._main_menu()
	await _go(0.2)
	check(not h.visible, "en niet in het menu")
	print("KLAAR hond, fouten: ", bad)
	quit()
