extends "res://tests/moods.gd"
func _run() -> void:
	var tall := "staand" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.lesson.known = {"varen": 1, "ogen": 1}
	main.play(false)
	main.lesson.stop()
	main.boat.place(Map.route[300], Map.route[303] - Map.route[300], 12.0)
	for i in 80: await process_frame
	await _shot("v%s0" % ["t" if tall else ""])
	main._pause()
	main._main_menu()
	for i in 20: await process_frame
	await _shot("v%s1" % ["t" if tall else ""])
	main._page("verder")
	for i in 40: await process_frame
	await _shot("v%s2" % ["t" if tall else ""])
	main._main_menu()
	main._page("race")
	for i in 20: await process_frame
	await _shot("v%s3" % ["t" if tall else ""])
	quit()
