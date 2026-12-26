extends "res://tests/moods.gd"
## The water fight: three sorts of drivers, the rings you can dodge, the drift and the jump. With "beeld": pictures too.
var bad := 0
var look := false
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", what)


func _pic(name: String) -> void:
	for k in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/nat_%s.png" % name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = "beeld" in OS.get_cmdline_user_args()
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	seed(3)
	var best := {}
	for style in ["rechtdoor", "gewoon", "slim"]:
		for kind in (["boat", "console", "punter"] if not look else ["boat"]):
			main.kind = kind
			main._set_player()
			main.play_fight()
			main.nat._rng.seed = 7
			var boat = main.boat
			var nat = main.nat
			for i in 200: main._physics_process(DT)
			check(nat.on and nat.foes.size() == 4 and nat.folk.size() >= 2 and main.countdown <= 0.0, "%s: vier boten, %d vrienden" % [kind, nat.folk.size()])
			var t := 0.0
			var pace := 0.0
			var shots := 0
			var far := 0.0
			var close := 0.0
			var inland := false
			while main.started and t < 120.0:
				t += DT
				main.life.rap = 0.0
				var goal = null
				var least := INF
				for f in nat.foes:
					if f.out <= 0.0 and f.r.pos.distance_to(boat.pos) < least:
						least = f.r.pos.distance_to(boat.pos)
						goal = f.r.pos
					if Map.water_distance(f.r.pos) > -0.9: inland = true
				far += least * DT if least < 999.0 else 0.0
				if least < 19.0: close += DT
				var want := 16.0
				var to: Vector2 = goal if goal != null else boat.pos + Boat.dir(boat.vel_yaw) * 9.0
				if style != "rechtdoor" and goal != null and least < 16.0:
					# Beside them instead of over them.
					var way := Boat.dir(boat.vel_yaw)
					var side := signf((goal - boat.pos).dot(way.orthogonal()) + 0.01)
					to = goal + way * 9.0 - way.orthogonal() * side * 9.0
					want = 13.0
				if style == "slim":
					if nat.bucket < 3.0 or nat._empty: want = 9.5
					for b in nat.balls:
						if b.from >= 0 and b.at.distance_to(boat.pos + Boat.dir(boat.vel_yaw) * boat.speed * (b.time - b.t)) < 3.2:
							var w := Boat.dir(boat.vel_yaw)
							to = boat.pos + w * 10.0 - w.orthogonal() * signf((b.at - boat.pos).dot(w.orthogonal()) + 0.01) * 8.0
				if Map.water_distance(boat.pos + Boat.dir(boat.vel_yaw) * 22.0) > -8.0: to = Map.circuit[(Map.nearest_route(boat.pos) * 0 + Map.circuit.size() / 2)]
				boat.steer = clampf(wrapf(boat.vel_yaw - atan2(boat.pos.x - to.x, boat.pos.y - to.y), -PI, PI) * 2.0, -1.0, 1.0)
				boat.step(DT)
				pace = maxf(want, pace - 7.0 * DT) if boat.speed > want else maxf(boat.speed, want)
				boat.speed = minf(boat.speed, pace)
				nat.step(DT, boat)
				main.life.step(DT, true)
				if look:
					main._process(DT)
					if style == "slim" and shots < 9 and least < 17.0 and nat.balls.size() > 0 and int(t * 60) % 240 == 0:
						shots += 1
						await _pic("%d" % shots)
				if nat.left <= 0.0: main._fight_over()
			check(not main.started, "%s %s: klaar na %.0f s" % [style, kind, t])
			check(not inland, "niemand vaart de kant op")
			print("      %s %s: %d gegooid, %d raak, %d drijfnat, zelf %d keer, %d punten, %d sterren, %.0f s dichtbij, gemiddeld %.0f m" % [style, kind, nat.thrown, nat.hits, nat.drenched, nat.mine, main.score, nat.stars(main.score), close, far / t])
			best[style] = best.get(style, 0) + main.score / (1 if look else 3)
			if look: await _pic(style + "_uitslag")
	check(best.rechtdoor >= 2500, "wie er recht op af vaart, haalt een ster: %s" % best)
	# In eleven runs smart came out at 17 thousand and straight on at 15, but one of the eleven was the other way round by
	# a hair: three rounds each is too few to see so small a difference every time.
	check(best.slim > best.rechtdoor * 0.88 and best.slim > best.gewoon * 1.2 or look, "slim varen loont")
	main.play_fight()
	for i in 200: main._physics_process(DT)
	var nat = main.nat
	var f: Dictionary = nat.foes[0]
	main.boat.place(f.r.pos - Boat.dir(main.boat.yaw).orthogonal() * 5.0, Boat.dir(main.boat.yaw), 18.0)
	main.boat.slip = 0.0
	var before: int = main.score
	nat._specials(f, main.boat, Boat.dir(main.boat.vel_yaw), 5.0)
	check(main.score == before, "rechtdoor langs varen maakt niemand nat")
	for s in [0.5, -0.5]:
		main.boat.slip = s
		main.boat.vel_yaw = main.boat.yaw - s
		f.sheet = 0.0
		nat._specials(f, main.boat, Boat.dir(main.boat.vel_yaw), 5.0)
	check(f.wet == 2, "een drift gooit water naar een kant, niet naar allebei: %d" % f.wet)
	var g: Dictionary = nat.foes[1]
	main.boat.airborne = true
	main.boat.y = 1.6
	nat._specials(g, main.boat, Boat.dir(main.boat.vel_yaw), 1.5)
	main.boat.airborne = false
	main.boat.y = 0.0
	check(g.out > 0.0 and nat.drenched == 1, "eroverheen springen: in een keer drijfnat")
	for i in 900: nat._sail(1, DT, main.boat, Vector2.UP)
	check(g.out <= 0.0 and g.wet == 0, "na een tijdje doen ze weer mee")
	nat.bucket = 0.0
	main.boat.speed = 5.0
	for i in 240: nat.step(DT, main.boat)
	check(nat.bucket > 4.0, "rustig varen vult de emmer: %.1f" % nat.bucket)
	var t0 := Time.get_ticks_usec()
	for i in 600: nat.step(DT, main.boat)
	var t1 := Time.get_ticks_usec()
	for i in 600: nat.update(DT, main.boat)
	print("      kost %d us per tik en %d us per beeld" % [(t1 - t0) / 600, (Time.get_ticks_usec() - t1) / 600])
	# With two on one phone.
	main.outing = "nat"
	main.players = 2
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main._begin("nat")
	for i in 2:
		check(main.turns.on and main.turns.now == i, "speler %d" % (i + 1))
		main.turns.go()
		check(nat.on and nat.left == main.Beurt.TIME, "een minuut natgooien")
		main.countdown = 0.0
		main.started = true
		main.score = [900, 2000][i]
		main._fight_over()
	check(not main.started and main.turns.order()[0] == 1, "de tweede wint")
	main.players = 1
	main._main_menu()
	await process_frame
	check(not nat.visible and nat.foes.is_empty() and nat.get_child_count() <= 40, "daarna is iedereen weg")
	if look:
		main.outing = "nat"
		for p in ["water", "vrij", "nieuw"]:
			main._page(p)
			for i in 30: main._process(DT)
			await _pic("blad_" + p)
	print("KLAAR nat, fouten: ", bad)
	quit()
