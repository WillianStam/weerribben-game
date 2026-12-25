extends SceneTree
## Pictures of the times of day and of the police chase. Run like scenes.gd: -s tests/moods.gd [-- dag nacht jacht ...]
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node

func _init() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_%s.png" % name)
	print("%s: %d driehoeken, %d tekenopdrachten" % [name, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

func _go(at: int, n: int) -> void:
	main.set_physics_process(false)
	main.route_at = at
	main.hud.hint = 0.0
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 20.0)
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	var f := Boat.dir(main.boat.yaw)
	main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
	var p := Pilot.new()
	p.at = at
	for i in n:
		p.drive(main.boat, DT)
		main.life.step(DT, true)
		main.boat.step(DT)
		main.pursuit.step(DT)
		if main.game == "story": main.story.step(DT)
		main.route_at = p.at
		main._process(DT)
		if i % 4 == 0 or i > n - 4: await process_frame

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	var only := OS.get_cmdline_user_args()
	main._choose("boat", "boat")
	for m in ["dag", "avond", "nacht", "mist", "storm", "winter"]:
		if not only.is_empty() and not m in only: continue
		main.mood = m
		main.play(false)
		await _go(116, 40)
		await _shot(m)
		await _go(210, 40)
		await _shot(m + "2")
		if m == "storm":
			for q in [490, 60]:
				await _go(q, 40)
				var f := Boat.dir(main.boat.yaw)
				main.world.storm.strike(main.boat.pos + f * 170.0 + f.orthogonal() * 40.0, Vector3(main.boat.pos.x, 2, main.boat.pos.y))
				main._process(0.03)
				await process_frame
				await _shot("bliksem%d" % q)
		if m == "winter":
			var w = main.world.winter
			var i := 0
			print("poppen %d, kinderen %d" % [w.men.size(), w.get_child_count()])
			for q in [44, 352, Map.nearest_route(w.men[3].p) - 9, Map.nearest_route(Vector2(w.get_child(w.get_child_count() - 7).position.x, w.get_child(w.get_child_count() - 7).position.z)) - 9]:
				await _go(q, 14)
				i += 1
				await _shot("winter_%d" % i)
	main.mood = "dag"
	if only.is_empty() or "jacht" in only:
		main.play_chase()
		main.countdown = 0.0
		main.pursuit.start(4, 5)
		main.pursuit.item = "paling"
		await _go(110, 260)
		await _shot("jacht")
		main.pursuit._barricade()
		var g: Dictionary = main.pursuit._gate
		if not g.is_empty():
			main.boat.place(g.p - g.d * 14.0, g.d, 12.0)
			var f: Vector2 = g.d
			main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
			for i in 8:
				main._process(DT)
				await process_frame
			await _shot("blokkade")
	if only.is_empty() or "kerstnacht" in only:
		main.play_job(16, false)
		main.countdown = 0.0
		main.story.go()
		await _go(126, 40)
		await _shot("kerst_uit")
		main.world.lights(1.0)
		await _go(126, 40)
		await _shot("kerst_aan")
		await _go(236, 40)
		await _shot("kerst_aan2")
		main.story.clear()
	if only.is_empty() or "spuiterij" in only:
		for q in [["dorp", 1], ["nacht", 2], ["wraak", 3]]:
			main.pursuit.level = q[0]
			main.play_chase()
			main.countdown = 0.0
			main.pursuit.start(4, 5)
			var s: Dictionary = main.pursuit.sheds.spots[q[1]]
			main.set_physics_process(false)
			main.boat.place(s.pos - s.d * 15.0, s.d, 12.0)
			main.world.arrive(main.boat.pos)
			main.cam.position = Vector3(main.boat.pos.x - s.d.x * 7, 3, main.boat.pos.y - s.d.y * 7)
			main.hud.hint = 0.0
			for i in 20:
				main._process(DT)
				await process_frame
			await _shot("spuit_" + q[0])
	if only.is_empty() or "verhaal" in only:
		main.play_job(10, false)
		main.countdown = 0.0
		main.story.go()
		await _go(356, 330)
		await _shot("verhaal11")
		main.play_job(1, false)
		main.countdown = 0.0
		main.story.go()
		await _go(108, 50)
		await _shot("verhaal2")
	quit()


## The heaviest there is: a boat full of friends and one more on a plank behind it.
func _full() -> void:
	var ahead := Vector2(-sin(main.boat.yaw), -cos(main.boat.yaw))
	main.life.guests.appear(main.boat.pos + Vector2(3, 0), 3)
	main.life.guests.board()
	main.life.mate.appear(main.boat.pos - ahead * 8.0, 0)
	main.life.mate.state = "tow"
