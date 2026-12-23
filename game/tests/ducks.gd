extends SceneTree
## Pictures of a duck on the water and of the one on the bow. Run like scenes.gd: -s tests/ducks.gd
func _init() -> void: _run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/duck_%s.png" % name)

func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.prizes.ducks = {}
	main.play(false)
	main.set_physics_process(false)
	main.hud.hint = 0.0
	for i in [0, 14]:
		var at: Vector2 = main.Prizes.DUCKS[i]
		# From the side with the most open water.
		var from := Vector2.ZERO
		var best := 99.0
		for k in 16:
			var d := Vector2.from_angle(k * TAU / 16)
			var worst := -99.0
			for s in [4.0, 8.0, 12.0, 16.0]: worst = maxf(worst, main.Map.water_distance(at + d * s))
			if worst < best:
				best = worst
				from = d
		main.boat.place(at + from * 9.0, -from, 10.0)
		main.world.arrive(main.boat.pos)
		main.cam.position = Vector3(at.x + from.x * 16, 3, at.y + from.y * 16)
		for k in 20: await process_frame
		await _shot(str(i))
	for i in 20: main.prizes.ducks[i] = true
	for k in ["boat", "punter", "console", "moeras"]:
		main._choose("boat", k)
		main._page("schuur")
		main.menu_turn = 3.6
		for n in 8: await process_frame
		await _shot(k)
	quit()
