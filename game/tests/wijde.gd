extends SceneTree
## The Beulakerwijde: a whole lap can be sailed, the bell rings, all the letters can be found, and you get there from the menu.
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	for i in 60:
		await process_frame
		if current_scene and current_scene.is_node_ready(): break
	main = current_scene
	var old := main
	main._choose("boat", "boat")
	main.lap = "meer"
	main.play(true)
	for i in 900:
		await process_frame
		if current_scene and current_scene != old and current_scene.is_node_ready(): break
	main = current_scene
	check(Map.place == "beulaker" and main.game == "race", "gevaren naar de Beulakerwijde voor de race")
	main.set_physics_process(false)
	main.set_process(false)
	main.countdown = 0.0
	var p := Pilot.new()
	p.at = main.route_at
	var falls := [0]
	main.boat.crashed.connect(func(_w): falls[0] += 1)
	var t := 0.0
	while main.started and t < 420.0:
		t += DT
		p.drive(main.boat, DT, "clean")
		main.life.step(DT, true)
		main.boat.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		main._race(DT)
		if int(t * 60) % 20 == 0: main._process(DT)
	check(not main.started and t < 400.0 and falls[0] < 6, "race uitgevaren in %.0f s, %d keer om" % [t, falls[0]])
	main.waters = "beulaker"
	main.play(false)
	main.set_physics_process(false)
	var tower: Vector2 = main.life.beulake.AT
	var rung := [0]
	main.life.beulake.rang.connect(func(): rung[0] += 1)
	main.boat.place(tower + Vector2(9, -40), Vector2(0, 1), 16.0)
	for i in 260:
		main.life.step(DT, true)
		main.boat.step(DT)
	check(main.life.beulake.shown and rung[0] == 1, "de klok luidt: %d keer" % rung[0])
	# Letters: over water from the lap to each of them.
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
	main.prizes.letters.clear()
	main.play(false)
	for q in main.prizes.spots:
		if not seen.has(nav.afloat(q, 1)): check(false, "fles op %s bereikbaar" % q)
		for go in 3:
			if main.prizes.letters.has(main.prizes.spots.find(q)): break
			main.boat.place(q + Vector2(6, 0), Vector2(-1, 0))
			for k in 90: main._physics_process(DT)
	check(main.prizes.letters.size() == 20 and main.prizes.ducks.is_empty(), "alle flessenpost gevonden: %d, mist %s" % [main.prizes.letters.size(), range(20).filter(func(i): return not main.prizes.letters.has(i))])
	print("KLAAR wijde, fouten: ", bad)
	quit()
