extends "res://tests/moods.gd"
## Pictures of the air boat. Run without --headless.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.story.done = {0: 3, 1: 3, 2: 3, 3: 3}
	main._choose("boat", "moeras")
	main._page("schuur")
	for i in 60: await process_frame
	await _shot("moeras0")
	main.story.done = {0: 3, 1: 3, 2: 3}
	main.story.prepare(3)
	main._job_done(true, 2, 60.0, "")
	main.hud.menus._end_talk()
	for i in 20: await process_frame
	await _shot("moeras4")
	main._page("schuur")
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	for q in [["moeras1", 655, 60], ["moeras2", 150, 90], ["moeras3", 700, 80]]:
		await _go(q[1], q[2])
		await _shot(q[0])
	main.set_process(true)
	main.hud.menus.talk(main.Story.JOBS[21].before, func(): pass)
	for i in 60: await process_frame
	await _shot("moeras5")
	quit()
