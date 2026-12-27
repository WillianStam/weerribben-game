extends "res://tests/hond.gd"
## Up in the balloon: high is right, low is left, and bread for whoever is in the ring.
## Run: godot --headless --path game -s tests/mand.gd   (without --headless: pictures)

var b


func _fly(sec: float, till := func(): return false) -> void:
	for i in int(sec / DT):
		main._physics_process(DT)
		main._process(DT)
		if i % 20 == 0: await process_frame
		if till.call(): return


func _run() -> void:
	seed(5)
	var where: String = OS.get_environment("PLACE") if OS.has_environment("PLACE") else "belt"
	Map.go(where)
	if OS.has_environment("TALL"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": 1, "varen": 1, "ogen": 1}
	b = main.mand
	main.waters = where
	main.play_air(where)
	await _fly(1.0)
	check(b.on and b.state == "op" and not main.started and not main.boat_node.visible, "in de mand, en je boot blijft liggen")
	await _see("mand0")
	check(b.long > 480.0 and b.long < 760.0, "een tocht van %.0f meter over het dorp" % b.long)
	var dry := []
	var far := 0.0
	for k in 40:
		b._start()
		for q in b._boats:
			far = maxf(far, absf(q.at.y))
			if Map.water_distance(q.r.pos) > -1.5 or not Map.bridge_at(q.r.pos).is_empty(): dry.append(q.r.pos)
	check(dry.is_empty() and far < 26.0, "ze liggen in het water, en nooit verder opzij dan %.0f meter %s" % [far, dry])
	b._key = true
	await _fly(0.5)
	check(b.state == "vaar", "vuur, en daar ga je")
	# The boat lies still, but the picture does not: nothing may be made ready now, or the flight hitches.
	var to_do: int = main.ready_.left()
	for i in 200: main.ready_.work(DT)
	check(to_do > 0 and main.ready_.left() == to_do, "er wordt onderweg niets klaargezet, %d dingen wachten" % to_do)
	await _fly(6.0)
	check(b.high > b.EVEN + 5.0 and b.drift > 2.0, "vuur: %.0f meter hoog, en naar rechts" % b.high)
	b._key = false
	await _fly(9.0)
	check(b.high < b.EVEN - 6.0 and b.drift < -2.0, "loslaten: %.0f meter, en naar links" % b.high)
	# The bread comes down in the ring.
	var goal: Vector2 = b.aim()
	var had: int = b.left
	b.throw()
	b.throw()
	check(b.left == had - 1 and b._bread.size() == 1, "een voor een")
	var fell: Array = [Vector2.ZERO]
	await _fly(6.0, func():
		if not b._bread.is_empty(): fell[0] = Vector2(b._bread[0].p.x, b._bread[0].p.z)
		return b._bread.is_empty())
	check(fell[0].distance_to(goal) < 2.4, "het valt in de ring, %.1f meter ernaast" % fell[0].distance_to(goal))
	# A whole flight by somebody who gets the idea.
	b._rng.seed = 11
	b._start()
	b._key = true
	var seen := 0
	await _fly(110.0, func():
		if b.state == "op":
			b._key = true
			return false
		var best = null
		for q in b._boats:
			if q.r.visible and not q.done and q.at.x > b.turn + 8.0 and (best == null or q.at.x < best.at.x): best = q
		if best != null:
			var right: float = best.at.y
			var want: float = b.EVEN + clampf((right - b.off - b.drift * 1.6) * 1.4, -11.0, 14.0)
			b._key = b.high + b.climb * 1.2 < want
		elif b.state == "vaar": b._key = b.high < 20.0
		if b.ripe_(): b.throw()
		return b.state == "klaar")
	check(b.state == "klaar" and b.fed >= 4, "een rondje: %d van de %d bezorgd, %d punten, %.0f s" % [b.fed, b.MANY, b.points, b.t])
	check(b._boats.all(func(q): return q.who in ["Sproet", "Slof", "Krullie", "Lange", "Geert"]), "iedereen beneden heeft een naam")
	check(b.record() == b.points and b.points > 0, "het record is bewaard")
	await _fly(0.5)
	await _see("mand4")
	# Turned over with the end on screen: you can still reach the buttons.
	var was := root.size
	for s in [Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = s
		main._layout()
		await _fly(0.1)
		var view_: Vector2 = main.hud.menus.view
		var all: Array = b._end.get_children().filter(func(c): return not c.is_queued_for_deletion())
		check(all.size() == 2 and all.all(func(c): return Rect2(Vector2.ZERO, view_).encloses(Rect2(c.position, c.size))) and all[0].position.x + all[0].size.x < all[1].position.x, "gedraaid: de knoppen staan in beeld (%s)" % s)
	root.size = was
	main._layout()
	var at: Vector2 = b._back[0]
	b.leave()
	await _fly(0.2)
	check(main.started and main.boat_node.visible and main.boat.pos.distance_to(at) < 3.0 and not b.visible, "en weer in je eigen boot")
	# Out on the lake: touch the basket and you may get in.
	main.sky.fly = main.sky.DOWN + 1.0
	main.sky.spot = main.boat.pos
	main.sky._blow_up()
	main.sky.touched = true
	b._near = 0.0
	await _fly(0.8)
	check(b._ask.visible, "aangetikt? Dan mag je instappen")
	b._ask.pressed.emit()
	await _fly(0.3)
	check(b.on and not main.sky.visible, "en de andere ballon is weg")
	main._main_menu()
	# Taking turns: the same way for both of you, and the points go to the board.
	if where == "belt":
		var ways := []
		main.play_turns(2, ["mand"])
		await _fly(0.2)
		for k in 2:
			main.turns.go() if main.turns.has_method("go") else main.play_air("belt")
			await _fly(0.2)
			ways.append(b._path.duplicate())
			b.points = 100 + k
			b._finish()
			await _fly(0.1)
			b._end.get_children().filter(func(c): return not c.is_queued_for_deletion())[0].pressed.emit()
			await _fly(0.1)
		check(ways[0] == ways[1] and main.turns.had == [100, 101], "om de beurt: dezelfde weg, en %s" % [main.turns.had])
	# In the evening the starlings hang above the village: steer for them.
	main._main_menu()
	main._rides = 1
	main.play_air(where)
	await _fly(0.5)
	check(main.world.now == "avond" and main.sky.flock == "zwerm" and main.sky.visible, "'s avonds hangen de spreeuwen er ook")
	var cloud: Vector2 = b._where(main.sky.over)
	b.points = 0
	var birds: float = main.prizes.counts.get("spreeuw", 0.0)
	var near := [1e6]
	b._key = true
	await _fly(60.0, func():
		b._key = b.state == "op" or b.high + b.climb * 1.2 < b.EVEN + clampf((cloud.y - b.off - b.drift * 1.6) * 1.4, -11.0, 14.0)
		near[0] = minf(near[0], b.spot().distance_to(main.sky.over))
		return main.sky.flock == "weg")
	check(main.sky.flock == "weg" and b.points == b.SWARM and main.prizes.counts.get("spreeuw", 0.0) == birds + 1.0, "dwars door de spreeuwen: +%d" % b.points)
	await _see("mand6")
	await _fly(12.0)
	check(main.sky.flock == "weg" and b.points == b.SWARM and main.sky.over.distance_to(main.boat.pos) > 60.0, "en dat telt maar een keer")
	b.leave()
	check(not main.sky.visible and main.sky.flock == "", "na de vlucht zijn ze weg")
	main._main_menu()
	check(not b.on and not b.visible, "terug naar het menu")
	print("KLAAR mand %s, fouten: %d" % [where, bad])
	quit()
