extends "res://tests/moods.gd"
## A whole day with the automatic skipper: all five parts, nothing left behind, the light goes from morning to evening,
## and the page at the end. "beeld": pictures on the way (add "staand" for upright).
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

## Which of the days; dag_bui.gd and dag_dier.gd are the other two.
var sort := "vlot"
## Dawdles in the race against the other boat, to lose it.
var slow := false
var look := false
var shots := 0
var ticks := 0
## After a bump: a moment the other way, as anybody would.
var _off := 0
var _side := 1.0

func _pic() -> void:
	if not look: return
	for i in 3: await process_frame
	await _shot("dag%02d" % shots)
	shots += 1

func _aim(at: Vector2) -> void:
	var to: Vector2 = at - main.boat.pos
	main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)

## Where the line goes; slower in the corners and near the end.
func _sail(slow := 26.0, near := 10.0) -> void:
	var boat = main.boat
	var at: Vector2 = main.day.place()
	var d: float = boat.pos.distance_to(at)
	if main.course.on and main.course.ready and d > 34.0:
		var ahead: Vector2 = main.course.ahead(boat.pos)
		_aim(ahead)
		var to: Vector2 = ahead - boat.pos
		boat.brake = boat.speed > 6.0 and absf(angle_difference(boat.vel_yaw, atan2(-to.x, -to.y))) > 0.75
	else:
		if d < 34.0: _aim(at)
		# Braking works best with the rudder straight.
		if d < near + 4.0: boat.steer = 0.0
		boat.brake = d < slow and boat.speed > 7.0 or d < near or d >= 34.0

## As in the game, but the skipper steers.
func _tick() -> void:
	if not main.started or not main.astray.is_empty():
		main._physics_process(DT)
		return
	main.life.step(DT, true)
	main.boat.step(DT)
	if main.nat.on: main.nat.step(DT, main.boat)
	if main.mode == "board":
		main.prizes.step(DT, main.boat)
		main.day.step(DT)
		return
	main.world.ijs.step(DT, main.boat)
	main.prizes.step(DT, main.boat)
	main.day.step(DT)
	main.life.nature.step(DT, main.boat, main.life.birds.groups)
	if main.course.step(DT, main.boat.pos): main.course.stop()
	main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
	# Too long on the grass: helped back, as in the game.
	if main.mode == "boat" and main.started: main._watch(DT)
	if main.combo > 0 and not main.boat.airborne:
		main.combo_left -= DT
		if main.combo_left <= 0.0: main._bank()

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main.hud.album.folder = "user://proef_album"
	main.hud.album.photos.clear()
	await process_frame
	main._page("vrij")
	await _pic()
	main.prizes.counts.dag = float(main.day.SORTS.keys().find(sort))
	for k in main.day.SORTS: main.prizes.counts["dag_" + k] = 0.0 if k == sort else 5.0
	var days: float = main.prizes.counts.get("dag", 0.0)
	# What you have had you can choose again; what you have not had is a surprise.
	main.outing = "dag"
	var list: Array = main.day.again_list().map(func(q): return q[0])
	check(list.size() == main.day.SORTS.size() and sort not in list and main.day.next_sort() == sort, "kiezen uit wat je al had")
	main.hud.menus.choose_mood.emit(list[-1])
	check(main.day.next_sort() == list[-1] and main.hud.menus.page == "vrij", "gekozen: " + list[-1])
	main.hud.menus.choose_mood.emit("")
	main._begin("dag")
	check(main.lesson.on and not main.day.on, "wie nog nooit voer, krijgt eerst de les")
	main._main_menu()
	main.play_day()
	var day = main.day
	main.boat.crashed.connect(func(_w):
		if _off <= 0:
			_off = 100
			_side = -_side)
	check(day.on and day.part == 0 and main.world.now == {"dier": "mist", "kou": "winter"}.get(sort, "ochtend") and day.sort == sort, "de dag begint 's ochtends")
	check(main.life.guests.state == "wait" and main.life.guests._who.size() == 3, "drie vrienden op de kant")
	main.set_process(false)
	main.set_physics_process(false)
	var seen := -1
	var limit := 60 * 420
	var part_t := 0
	var said := {}
	var same := true
	var gaps := []
	var crew: Array = day.group.duplicate()
	var rode := 0
	var aboard := 0
	while day.on and not day.over and ticks < limit:
		ticks += 1
		part_t += 1
		if day.group != crew or main.life.mate.state != "" and main.life.mate.who != day.swimmer: same = false
		if day.part != seen:
			print("      %3d s  deel %d, uur %.2f, licht %s" % [ticks / 60, day.part, day.hour, main.world.now])
			seen = day.part
			part_t = 0
		if main.keil.on:
			var q = main.keil
			if q.state == "gooi" and q.mine and q.t > 0.5: q.throw(0.95)
			elif q.state == "vlucht" and q.mine and q.left < 0.03 or q.state == "zonk" and q.t > 1.0: q.press()
			elif q.state == "klaar": q.leave()
		elif main.fire.on:
			if part_t % 60 == 0: main.fire.next()
		elif day.tent.on:
			var q = day.tent
			if q.state == "klap" and q.gap <= 0.0 and q.t >= q.due() - (0.01 if not slow else 0.4) and q.t < q.due() + 0.02:
				q.press()
				q.release()
			elif q.state == "wind" and q.hands == 0 and not slow: q.press()
			elif q.state == "klap" and q.hands > 0: q.release()
			elif q.state == "af" and q.t > 1.5:
				q.press()
				q.release()
		elif main.bom.on:
			var b = main.bom
			if b.state == "sta" and b.t > 0.4: b.press()
			elif b.state == "ren" and (b._z > 5.35 or not b.bridge.is_empty() and b.t > 2.1): b.press()
			elif b.state == "lucht" and not b.bridge.is_empty(): b.held = b.t < 0.95
			elif b.state == "lucht": b.held = b.t < 0.42 or b.t > 1.35
			elif b.state == "nat" and b.t > 1.8: b.press()
			elif b.state == "klaar": b.leave()
		elif day.riding:
			var b = main.boat
			b.steer = signf(sin(ticks * DT * 1.7))
			rode += 1
			if main.life.guests.state == "on": aboard += 1
			if not b.airborne and b.immune <= 0.0 and ticks % 90 == 0:
				b.jump()
				b.vy = 7.5
			elif b.airborne and b.trick == "" and b.moves.is_empty() and b._air_left() > 0.6: main._trick(main.beside.key if main.beside.state == "jij" else "left")
		elif main.started:
			match day.part:
				0: _sail(26.0, 4.0)
				1:
					_sail(32.0, 0.0)
					if main.life.mate.state in ["wait", "swim"] and main.boat.pos.distance_to(main.life.mate.pos) < 34.0: main.boat.brake = main.boat.speed > 7.0
				2: _sail(30.0, 15.0)
				3 when sort == "bui": _sail(34.0, 8.0)
				3 when sort == "twee":
					_sail(0.0, 0.0)
					if main.day.other.state == "binnen": main.boat.brake = main.boat.speed > 6.0
					elif main.day.other.state == "vaart":
						gaps.append(main.day.other.lead())
						if slow: main.boat.brake = main.boat.speed > 19.0
				3 when sort == "hitte":
					var to: Vector2 = main.day.place()
					var way := Boat.dir(main.boat.vel_yaw)
					if to.distance_to(main.boat.pos) > 60.0: _sail(0.0, 0.0)
					else:
						_aim(to + (way * 9.0 - way.orthogonal() * signf((to - main.boat.pos).dot(way.orthogonal()) + 0.01) * 9.0 if to.distance_to(main.boat.pos) < 16.0 else Vector2.ZERO))
						if Map.water_distance(main.boat.pos + way * 22.0) > -8.0: _aim(Map.circuit[Map.circuit.size() / 2])
						main.boat.brake = main.boat.speed > 14.0
				3 when sort == "tent": _sail(40.0, 9.0)
				3 when sort in ["stil", "brug"]: _sail(40.0, 20.0 if sort == "stil" else 9.0)
				3 when sort == "dier":
					_sail(30.0, 0.0)
					main.boat.brake = main.boat.brake or main.boat.speed > 12.0
				3:
					_sail(40.0, 12.0)
					if main.bom._ask.visible: main.bom.begin()
				4: _sail(28.0, 13.0)
		if _off > 0 and main.started and not day.riding:
			_off -= 1
			main.boat.steer = _side
			main.boat.brake = _off > 40 and main.boat.speed > 3.0
		_tick()
		if "log" in OS.get_cmdline_user_args() and ticks % 600 == 0: print("      ", ticks / 60, " near ", main.bom._near, " calm ", main.countdown, main.mode, main.game, main.pursuit.on, " ", main.boat.pos.round(), " v ", roundi(main.boat.speed), " baan ", main.course.on, main.course.ready, " doel ", day.place().round(), " g ", main.life.guests.state, " bom ", main.bom.on, main.bom._ask.visible)
		if look and part_t % 6 == 0:
			main._process(DT * 6.0)
			await process_frame
			if day.riding and rode in [30, 31, 32, 33, 34, 35] or day.riding and fmod(day.ridden, 9.0) < 0.1 or part_t in [90, 420, 900] or main.bom.on and main.bom.state == "nat" and not said.has("nat") or day.part == 3 and part_t % (240 if sort == "twee" else 480) == 60 or day.part == 4 and day._been and not said.has("foto"):
				if main.bom.on: said.nat = 1
				if day.part == 4 and day._been: said.foto = 1
				await _pic()
		elif not look and part_t % 15 == 0: main._process(DT * 15.0)
	if ticks >= limit: print("      vast op %s bij punt %d, %.1f van de kant, snelheid %.1f, deel %d, doel %s, hoogte %s, vriend %s bij %s, gast %s, weg %s" % [main.boat.pos, main.route_at, Map.water_distance(main.boat.pos), main.boat.speed, day.part, day.place(), main.boat.y, main.life.mate.state, main.life.mate.pos, main.life.guests.state, main.astray])
	print("      %d s, %.0f m getrokken, bom %.1f, %d wensen, %d botsingen" % [ticks / 60, day.towed, day.splash, day.wishes, day.bumps])
	if sort == "kou": check(day.ice > 1, "%d keer door het ijs" % day.ice)
	check(day.part == 4 and day.towed >= 500.0 and (day.splash > 0.0 if sort in ["vlot", "kou", "brug"] else day.spotted or sort in ["twee", "tent"]), "alle vijf de delen gedaan")
	check(rode > 44 * 60 and aboard > 40 * 60 and main.mode == "boat" and main.plank != "", "zelf %d s achter de boot, met vrienden aan boord (%d s), %d nagedaan" % [rode / 60, aboard / 60, day.tricks])
	check(main.world.now == "avond" or day.hour > 0.7, "het is laat geworden")
	if sort == "hitte": check(day.soaked >= 3 and not main.nat.visible and main.life.guests._who.all(func(w): return w.visible), "drie boten drijfnat (zelf %d keer), en daarna zit iedereen gewoon in de boot" % day.hits)
	if sort == "stil": check(day.stones[0] >= 8 and day.stones[1] > 0, "gekeild op spiegelglad water: %s" % [day.stones])
	if sort == "twee":
		print("      race: %d s, voorsprong van %d tot %d m, %s" % [gaps.size() / 60, gaps.min(), gaps.max(), "gewonnen" if day.spotted else "verloren"])
		check(day.spotted == (not slow), "wie doorvaart wint, wie treuzelt niet")
		check(gaps.size() > 60 * 25 and gaps.size() < 60 * 110, "er is echt geracet")
	check(same and day.swimmer not in crew, "de hele dag dezelfde vrienden %s, %d" % [crew, day.swimmer])
	if sort == "tent":
		check(day.next_day and (day.straight > 0.9 if not slow else day.straight < 0.5), "de tent stond %d%% recht" % roundi(day.straight * 100.0))
		for i in 400:
			await create_timer(0.02).timeout
			main._physics_process(DT)
			if main.hud.menus.page == "dagboek": break
		check(main.menu_open and main.hud.menus.page == "dagboek", "na het ontbijt de foto's op tafel")
		check(main.prizes.counts.get("dagcijfer", 0.0) >= 50.0 and main.prizes.counts.get("dag", 0.0) == days + 1.0, "cijfer bewaard: %s" % main.prizes.counts.get("dagcijfer", 0.0))
		if look:
			main.set_process(true)
			await create_timer(2.6).timeout
			await _pic()
		main._main_menu()
		check(not day.on and not day.tent.visible and not main.fire.on, "alles weer in de zak")
		print("KLAAR dag, fouten: ", bad)
		quit()
		return
	for i in 400:
		await create_timer(0.02).timeout
		main._physics_process(DT)
		if main.fire.on: break
	check(main.fire.on and main.fire._folk.size() == (6 if sort == "twee" else 5) and not main.started and main.menu_open, "met zijn vijven om het vuur")
	check(Map.water_distance(main.fire.at) > 2.0 and Map.water_distance(main.boat.pos) < -0.5, "vuur op het droge, boot in het water: %s, %s" % [Map.water_distance(main.fire.at), Map.water_distance(main.boat.pos)])
	print("      ", main.fire._lines)
	var beats := 0
	while main.fire.on and not main.fire.told and beats < 60 * 40:
		beats += 1
		main._physics_process(DT)
		main._process(DT)
		if look:
			await process_frame
			if beats in [90, 300, 700, 1000]: await _pic()
		if beats == 200:
			var was: float = main.fire.t
			main.fire.next()
			check(main.fire.t > was, "een tik gaat naar de volgende zin")
	check(main.fire.told and beats > 60 * 6 and beats < 60 * 30, "na %.1f s vanzelf naar de foto's" % (beats * DT))
	check(day.rain == 0.0 and (sort != "bui" or day.dry) and Map.swell == 1.0, "na de bui is het weer droog")
	check(main.menu_open and main.hud.menus.page == "dagboek", "de foto's op tafel")
	check(main.prizes.counts.get("dagcijfer", 0.0) >= 50.0 and main.prizes.counts.get("dag", 0.0) == days + 1.0, "cijfer bewaard: %s, %s" % [main.prizes.counts.get("dagcijfer", 0.0), main.prizes.counts.get("dag", 0.0)])
	if look:
		main.set_process(true)
		await create_timer(2.6).timeout
		await _pic()
		print("      foto's: ", day.prints.map(func(q): return q.say))
	main._main_menu()
	check(not main.fire.on and main.fire.get_child_count() == 0 or main.fire.get_children().all(func(q): return q.is_queued_for_deletion()), "het vuur is uit")
	check(not day.on and main.world.now == "avond" and main.life._calm <= 40.0, "terug in het menu is de dag voorbij (%s, %s, %s)" % [day.on, main.world.now, main.life._calm])
	print("KLAAR dag, fouten: ", bad)
	quit()
