extends "res://tests/moods.gd"
## Puts pins all over the map and does nothing but follow the arrow: how often do you end up on the grass or get stuck?

const TRIPS := 24
var fails := 0


func check(ok: bool, text: String) -> void:
	print("OK    " if ok else "FOUT  ", text)
	if not ok: fails += 1


func _run() -> void:
	if OS.has_environment("PLEK"): Map.go(OS.get_environment("PLEK"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	var Nav = main.course.Nav
	var c = main.course
	seed(int(OS.get_environment("ZAAD")) if OS.has_environment("ZAAD") else 7)
	var there := 0
	var grass := 0
	var stuck := 0
	var near := 0
	var worst := 0.0
	var sum := 0.0
	var tick := 0.0
	var metres := 0.0
	for n in TRIPS:
		var a: Vector2 = Map.route[randi() % Map.route.size()]
		var to := Vector2.ZERO
		while to == Vector2.ZERO or to.distance_to(a) < 200.0 or to.distance_to(a) > 700.0:
			var s := Nav.afloat(Map.origin + Vector2(randf(), randf()) * Map.size, 6) as int
			to = Nav.place(s) if s >= 0 else Vector2.ZERO
		if not c.begin(to): continue
		var t0 := Time.get_ticks_usec()
		while not c.ready:
			var one := Time.get_ticks_usec()
			c.work(a, 2.0)
			tick = maxf(tick, (Time.get_ticks_usec() - one) / 1000.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, ms)
		sum += ms
		c._wait = 0.0
		c.step(DT, a)
		if c.cut_off:
			print("      afgesneden: ", Vector2i(to))
			continue
		if c.moved: near += 1
		metres += c.left(a)
		main.boat.place(a, c.ahead(a) - a)
		var spot := a
		var still := 0.0
		var dry := 0.0
		var end := "te lang"
		for k in 60 * 170:
			var way: Vector2 = c.ahead(main.boat.pos) - main.boat.pos
			var off := angle_difference(main.boat.vel_yaw, atan2(-way.x, -way.y))
			main.boat.steer = clampf(-off * 2.4, -1.0, 1.0)
			main.boat.brake = main.boat.speed > 6.0 and absf(off) > 0.75
			main.boat.step(DT)
			dry = dry + DT if main.boat.on_land else 0.0
			still += DT
			if main.boat.pos.distance_to(spot) > 3.5:
				spot = main.boat.pos
				still = 0.0
			if dry > 3.2:
				end = "gras"
				break
			if still > 4.0:
				end = "vast"
				break
			if c.step(DT, main.boat.pos):
				end = "er"
				break
		if end == "er": there += 1
		elif end == "gras": grass += 1
		else: stuck += 1
		if end != "er": print("      ", end, " bij ", Vector2i(main.boat.pos), " van ", Vector2i(a), " naar ", Vector2i(to))
		if n % 6 == 0: await process_frame
	print("      %d ritten: %d aangekomen, %d op het gras, %d vast, %d keer pin verlegd; samen %d m; uitrekenen gemiddeld %d, hooguit %d ms, per stap hooguit %.1f ms" % [TRIPS, there, grass, stuck, near, metres, sum / TRIPS, worst, tick])
	check(there >= TRIPS - 1, "wie de pijl volgt, komt er")
	print("KLAAR wegwijzer, fouten: ", fails)
	quit(1 if fails else 0)
