extends "res://tests/race.gd"
## Six animals for the calendar: a film of twelve, better from close by and slowly, and nothing when you scare them.
## Run: godot --headless --path game -s tests/kalender.gd -- kalenberg
func _run() -> void:
	var where: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "belt"
	Map.go(where)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.play_calendar(where)
	var k = main.kalender
	check(main.kind == "kanadees" and main._lent == "boat", "je leent de kano van Truus")
	check(k.wishes.size() == 6 and k.wishes.map(func(w): return w.kind).all(func(q): return k.wishes.filter(func(w): return w.kind == q).size() == 1), "zes verschillende: %s" % [k.wishes.map(func(w): return w.kind)])
	for i in 200: main._physics_process(DT)
	check(main.started and k.line() != "" and main.course.on, "en de weg naar de eerste: %s" % k.line())
	k.snap()
	var far := []
	var t := 0.0
	var pts := []
	var stuck := 0.0
	while main.started and t < 420.0:
		t += DT
		if main.course.on:
			main.course.step(DT, main.boat.pos)
			if main.course.line.size() > 1:
				var to: Vector2 = main.course.line[mini(3, main.course.line.size() - 1)] - main.boat.pos
				main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)
		var good: int = k.worth() if k.may() and k.shot.wanted else 0
		# As somebody would: calmly on when it is far, slowly when something comes into sight.
		main.gear = 2 if k.shot.is_empty() else (0 if k.shot.d < k.shot.far * 0.7 else 1) if k.shot.wanted else 1
		var w = null
		for q in k.wishes: if not k.shot.is_empty() and q.kind == k.shot.kind: w = q
		if good >= 74 and w.best == 0 or good > 40 and w.best == 0 and stuck > 3.0:
			var had: int = k.left
			k.snap()
			pts.append(good)
			check(k.left == had - 1 and w.best == good, "%3.0f s  %s: %d punten" % [t, w.kind, good])
		stuck = stuck + DT if main.boat.speed < 1.2 else 0.0
		if stuck > 7.0:
			stuck = 0.0
			main.boat.place(main.boat.pos, -preload("res://scripts/boat.gd").dir(main.boat.yaw), 3.0)
		main._physics_process(DT)
		if int(t / DT) % 4 == 0: main._process(DT * 4.0)
		if k.had() == k.wishes.size() and k._ready_.visible: k._ready_.pressed.emit()
	check(k.had() >= 4, "%d van de zes gevonden in %.0f s, %d punten" % [k.had(), t, k.total()])
	if main.started:
		k.left = 0
		for i in 300: main._physics_process(DT)
	check(main.hud.menus.page == "kalender" and not main.started, "de kalender hangt")
	main._layout()
	main._main_menu()
	check(main.kind == "boat" and main._lent == "" and not k.on and not main.life.nature.keen, "en je hebt je eigen boot terug")
	# Too fast: they are gone, and what is left is water.
	main.play_calendar(where)
	for i in 200: main._physics_process(DT)
	var shy: Array = main.life.nature.list.filter(func(a): return a.kind in ["otter", "ijsvogel", "roerdomp", "ree"])
	var a: Dictionary = shy[0]
	var i_: int = Map.nearest_route(a.at)
	main.boat.place(Map.route[posmod(i_ - 2, Map.route.size())], a.at - Map.route[posmod(i_ - 2, Map.route.size())], 18.0)
	main.life.nature.update(0.0, DT, main.boat.pos)
	a.seen = true
	for i in 40:
		main.boat.speed = 18.0
		main.life.nature.step(DT * 4, main.boat, [])
	check(a.gone > 0.0, "te hard: de %s is weg" % a.kind)
	k.shot = {"kind": a.kind, "p": a.node.position, "d": 8.0, "far": 24.0, "gone": 0.5, "wanted": true}
	check(k.worth() == 5, "en dan heb je mooi water")
	# Every single one frightened away: there is still a way to go, and they come back when it is quiet.
	main._main_menu()
	main.play_calendar(where)
	for i in 200: main._physics_process(DT)
	var hunted: String = k.wishes.map(func(w): return w.kind).filter(func(q): return main.life.nature.list.any(func(b): return b.kind == q))[0]
	for w in k.wishes: if w.kind != hunted: w.best = 50
	var all: Array = main.life.nature.list.filter(func(b): return b.kind == hunted)
	for b in all: b.gone = 3.01
	main._physics_process(DT)
	check(main.course.on and k.had() == 5, "alle %d van de soort %s weggejaagd: de pijl blijft" % [all.size(), hunted])
	main.boat.place(main.boat.pos, main.boat.dir(main.boat.yaw), 0.0)
	for i in int(25.0 / DT): main.life.nature.step(DT, main.boat, [])
	check(all.any(func(b): return b.gone <= 0.0), "en als het stil is komen ze terug")
	main._main_menu()
	main._news("kalender")
	await process_frame
	check(main.outing == "kalender" and main.hud.menus.page == "vrij", "het nieuws brengt je er")
	print("KLAAR kalender %s, fouten: %d" % [where, bad])
	quit()
