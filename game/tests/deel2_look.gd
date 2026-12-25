extends SceneTree
## Pictures of the ways to look, the map with a pin, the storm on the lake and the wave that tips a canoe.
## Run with a window; -- kijk kaart storm golf (or nothing for all), staand for upright.
const Map = preload("res://scripts/map.gd")
var main: Node
var tag := ""

func _init() -> void: _run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_%s%s.png" % [tag, name])

func _sail(n: int, steer: Callable) -> void:
	for i in n:
		main.boat.steer = steer.call(i)
		main.boat.step(1.0 / 60.0)
		main.life.step(1.0 / 60.0, true)
		main._process(1.0 / 60.0)
		if i % 2 == 0: await process_frame

func _go(kind: String, at: Vector2, way: Vector2, speed: float, mood := "dag") -> void:
	main._choose("boat", kind)
	main.play(false)
	main.world.mood(mood)
	main.set_physics_process(false)
	main.hud.hint = 0.0
	main.boat.place(at, way, speed)
	main.world.arrive(at)
	main.life.arrive()

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.lesson.known = {"varen": 1, "ogen": 1}
	var what := OS.get_cmdline_user_args()
	if "staand" in what: tag = "s_"
	var all := not ["kijk", "kaart", "storm", "golf"].any(func(k): return k in what)
	if all or "kijk" in what:
		for v in 4:
			await _go("boat", Map.route[118], Map.route[120] - Map.route[118], 14.0)
			main.options.kijk = float(v)
			await _sail(70, func(i): return 0.0)
			await _shot("kijk_%d" % v)
		main.options.kijk = 0.0
	if all or "kaart" in what:
		await _go("boat", Map.route[118], Map.route[120] - Map.route[118], 14.0)
		await _sail(20, func(i): return 0.0)
		main._map()
		await process_frame
		var t0 := Time.get_ticks_msec()
		print("pin gezet: ", main._set_pin(Vector2(884, 216)))
		var n := 0
		while not main.course.ready and n < 3000:
			await process_frame
			n += 1
		print("route in %d ms, %d beelden, %d m, stukken %d, los %s" % [Time.get_ticks_msec() - t0, n, main.course.left(main.boat.pos), main.course.trail(main.boat.pos).size(), main.course.cut_off])
		for i in 30: await process_frame
		await _shot("kaart")
		main._resume()
		main.set_physics_process(false)
		main.course.step(0.5, main.boat.pos)
		await _sail(30, func(i): return 0.0)
		await _shot("kaart_na")
	if all or "storm" in what:
		await _go("console", Vector2(1000, 150), Vector2(0.4, 1), 20.0, "storm")
		var hop := 0
		for k in 5:
			await _sail(40, func(i): return 0.3 if k == 3 else 0.0)
			await _shot("storm_%d" % k)
	if all or "golf" in what:
		await _go("console", Vector2(1000, 150), Vector2(0, 1), 24.0)
		var b: Dictionary = main.life.traffic.boats.filter(func(q): return q.kind == "kano")[0]
		await _sail(60, func(i): return 0.0)
		await _shot("golf_recht")
		var f: Vector2 = main.boat.dir(main.boat.vel_yaw)
		# Hold a canoe beside the boat's course and pass it leaning over.
		var spot: Vector2 = main.boat.pos + f * 26.0 + Vector2(-f.y, f.x) * 2.4
		for i in 250:
			if not b.has("over"): b.push += spot - b.pos
			main.boat.steer = -0.6 if i > 30 else 0.0
			main.boat.step(1.0 / 60.0)
			main.life.step(1.0 / 60.0, true)
			main._process(1.0 / 60.0)
			if i % 2 == 0: await process_frame
			if i in [60, 100, 120, 130, 140, 155, 190, 235]:
				main.set_process(false)
				main.cam.position = Vector3(spot.x - f.x * 9.0, 3.0, spot.y - f.y * 9.0)
				main.cam.look_at(Vector3(spot.x, 0.5, spot.y))
				await _shot("golf_%d" % i)
				main.set_process(true)
		print("om: ", b.has("over"))
	print("KLAAR")
	quit()
