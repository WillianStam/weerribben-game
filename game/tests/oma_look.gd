extends "res://tests/moods.gd"
## Pictures of part eleven and of the page with lessons. Run without --headless.
func _run() -> void:
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.sound.on = false
	for q in [[43, 462, 50, "oma1"], [44, 254, 40, "oma2"], [47, 232, 90, "oma3"]]:
		main.play_job(q[0], false)
		main.countdown = 0.0
		main.story.go()
		await _go(q[1], q[2])
		await _shot(q[3])
	var r = main.story.rivals[0]
	r.update(0.016, 1.0, Vector3(r.pos.x, 1, r.pos.y), 220.0)
	main.cam.look_at_from_position(Vector3(r.pos.x + 3.0, 1.9, r.pos.y + 4.2), Vector3(r.pos.x, 0.9, r.pos.y))
	main.hud.visible = false
	await process_frame
	await _shot("oma4")
	main.hud.visible = true
	main.set_process(true)
	main.started = false
	main.hud.menus.talk(main.Story.JOBS[47].before, func(): pass, "48. Te laat voor het eten")
	for i in 90: await process_frame
	await _shot("oma5")
	main._main_menu()
	main.lesson.known = {"varen": true}
	for p in ["verhaal", "lessen"]:
		main._page(p)
		for i in 20: await process_frame
		await _shot("oma_" + p)
	quit()
