extends "res://tests/moods.gd"
## The banana: sail bends until they are off, then fetch them. Three sorts of drivers. With "beeld": pictures too.
var bad := 0
var look := false
var pic := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", what)


func _pic(name: String) -> void:
	for k in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/ban_%s.png" % name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = "beeld" in OS.get_cmdline_user_args()
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	var best := {}
	for style in ["rustig", "gewoon", "wild"]:
		for kind in (["boat", "console", "sloep"] if not look else ["boat"]):
			main.kind = kind
			main._set_player()
			main.play_banana()
			var boat = main.boat
			var ban = main.banaan
			for i in 200: main._physics_process(DT)
			check(ban.on and ban.aboard() == 4 and main.countdown <= 0.0, "%s: vier erop" % kind)
			var t := 0.0
			var side := 1.0
			var seen := {}
			var far := 0.0
			var slow := 0.0
			var pace := 0.0
			while main.started and t < 120.0:
				t += DT
				main.life.rap = 0.0
				var goal = ban.target()
				var fetch: bool = goal != null and (ban.aboard() <= (3 if style == "rustig" else 1))
				# Away from the bank first of all, then to who lies in the water, and otherwise from side to side.
				var ahead: Vector2 = boat.pos + Boat.dir(boat.vel_yaw) * 26.0
				var to = goal if fetch else Map.circuit[(Map.circuit.size() / 2 + int(t * 3.0)) % Map.circuit.size()] if Map.water_distance(ahead) > -9.0 else null
				if to != null:
					boat.steer = clampf(wrapf(boat.vel_yaw - atan2(boat.pos.x - to.x, boat.pos.y - to.y), -PI, PI) * 2.0, -1.0, 1.0)
				else:
					var beat: float = {"rustig": 3.2, "gewoon": 1.6, "wild": 2.3}[style]
					if fmod(t, beat) < DT: side = -side
					boat.steer = side * {"rustig": 0.35, "gewoon": 0.8, "wild": 1.0}[style]
				boat.step(DT)
				var near: bool = fetch and boat.pos.distance_to(goal) < 34.0
				pace = maxf(8.0, pace - 7.0 * DT) if near else boat.speed
				boat.speed = minf(boat.speed, pace)
				if near: slow += DT
				ban.step(DT, boat)
				main.life.step(DT, true)
				if main.combo > 0:
					main.combo_left -= DT
					if main.combo_left <= 0.0: main._bank()
				far = maxf(far, ban.pos.distance_to(boat.pos))
				if look:
					main._process(DT)
					for f in ban.folk:
						if f.state == "fly" and f.t > 0.25 and not seen.has("fly"): seen.fly = 1; await _pic(style + "_vlieg")
						if f.state == "swim" and f.t > 0.5 and boat.pos.distance_to(f.pos) < 14.0 and not seen.has("swim"): seen.swim = 1; await _pic(style + "_zwem")
						if f.state == "on" and f.grip < 0.45 and not seen.has("on"): seen.on = 1; await _pic(style + "_hang")
				if ban.left <= 0.0: main._banana_over()
			check(not main.started, "%s %s: klaar na %.0f s" % [style, kind, t])
			check(far < 14.0, "banaan blijft erachter: %.1f m" % far)
			print("      %s %s: %d eraf, beste worp %d, %d punten, %d sterren, %.0f s zacht" % [style, kind, ban.thrown, ban.most, main.score, ban.stars(main.score), slow])
			best[style] = maxi(best.get(style, 0), main.score)
			if look: await _pic(style + "_uitslag")
	check(best.values().all(func(q): return q >= 3000), "elke stijl haalt een ster: %s" % best)
	var best_ever: int = best.values().max()
	main.play_banana()
	for i in 200: main._physics_process(DT)
	var t0 := Time.get_ticks_usec()
	for i in 600: main.banaan.step(DT, main.boat)
	var t1 := Time.get_ticks_usec()
	for i in 600: main.banaan.update(DT, main.boat)
	print("      kost %d us per tik en %d us per beeld" % [(t1 - t0) / 600, (Time.get_ticks_usec() - t1) / 600])
	# With the four of them on one phone.
	main.outing = "banaan"
	main.players = 3
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main._page("vrij")
	if look:
		for i in 30: main._process(DT)
		await _pic("blad_samen")
	main._begin("banaan")
	var t = main.turns
	for i in 3:
		check(t.on and t.now == i, "speler %d" % (i + 1))
		t.go()
		check(main.banaan.folk.all(func(q): return q.who != t.who[i]) and main.banaan.left == main.Beurt.TIME, "%s stuurt, de rest zit erop" % t.name_(i))
		main.countdown = 0.0
		main.started = true
		if look:
			for k in 60: main._process(DT)
			await _pic("beurt%d" % i)
		main.score = [500, 2000, 900][i]
		main._banana_over()
	check(not main.started and t.order()[0] == 1, "de tweede wint")
	check(int(preload("res://scripts/boek.gd").open().get_value("race", "banaan", 0.0)) == best_ever, "je eigen record blijft staan")
	if look: await _pic("eind")
	main._main_menu()
	check(not main.banaan.visible and main.banaan.folk.is_empty(), "daarna is de banaan weg")
	if look:
		main.outing = "banaan"
		main._page("vrij")
		for i in 30: main._process(DT)
		await _pic("blad")
	print("KLAAR banaan, fouten: ", bad)
	quit()
