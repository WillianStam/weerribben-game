extends "res://tests/moods.gd"
## Pictures of the drowned village and part seven of the story. Run without --headless.
func _look(name: String, from: Vector3, to: Vector3) -> void:
	main.cam.look_at_from_position(from, to)
	await process_frame
	main.cam.look_at_from_position(from, to)
	await _shot(name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.play(false)
	main.life.beulake.show_up(true)
	main.world.mood("dag")
	await _go(462, 50)
	await _shot("beu1")
	main.boat.pos = Vector2(880, 228)
	main.life.beulake.ring()
	main._process(0.016)
	for i in 20: main.life.beulake.update(0.016, 1.0 + i * 0.016)
	await _look("beu2", Vector3(890, 3.0, 222), Vector3(872, 5.5, 238))
	await _look("beu3", Vector3(880.5, 3.6, 238), Vector3(872, 3.9, 238))
	main.hud.visible = false
	main.life.beulake.swing = 0.25
	main.life.beulake.update(0.0, 0.45)
	await _look("beu9", Vector3(880.0, 3.2, 234), Vector3(872, 3.6, 238))
	main.hud.visible = true
	for q in [[25, 462, 60, "beu4"], [26, 490, 40, "beu5"], [27, 434, 60, "beu6"], [28, 470, 60, "beu7"]]:
		main.play_job(q[0], false)
		main.countdown = 0.0
		main.story.go()
		await _go(q[1], q[2])
		await _shot(q[3])
		if not main.story.rivals.is_empty():
			var r = main.story.rivals[0]
			r.update(0.016, 1.0, Vector3(r.pos.x, 1, r.pos.y), 220.0)
			main.hud.visible = false
			await _look("beu10", Vector3(r.pos.x + 3.2, 2.2, r.pos.y + 4.6), Vector3(r.pos.x, 0.9, r.pos.y))
			main.hud.visible = true
	main.set_process(true)
	main.hud.menus.talk(main.Story.JOBS[27].before, func(): pass)
	for i in 60: await process_frame
	await _shot("beu8")
	quit()
