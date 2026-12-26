extends "res://tests/moods.gd"
## A long evening: sails on and on through every sort of weather and in and out of the menu, and watches whether anything piles up. -- <place>
func _count() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "dingen": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "wees": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "bronnen": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "MB": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)}


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.sound.on = false
	main.all_boats = true
	main.waters = Map.place
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main.set_physics_process(false)
	main.set_process(false)
	var p := Pilot.new()
	var first := {}
	for lap in 6:
		for what in ["dag", "oudjaar", "winter", "storm", "jacht"]:
			if what == "jacht" and Map.place == "belt":
				main.pursuit.level = "dorp"
				main.play_chase()
			else:
				main.mood = what if what != "jacht" else "avond"
				main.play(false)
				if what == "jacht": main.pursuit.start(2)
			main.lesson.stop()
			main.countdown = 0.0
			p.at = main.route_at
			for i in 60 * 25:
				p.drive(main.boat, 1.0 / 60.0, "hop" if i % 900 < 400 else "clean")
				main._physics_process(1.0 / 60.0)
				if i % 4 == 0: main._process(1.0 / 15.0)
				if i % 300 == 0: await process_frame
			main._main_menu()
			await process_frame
			await process_frame
		var c := _count()
		print("      ronde %d  %s" % [lap, c])
		if lap == 1: first = c
		if lap == 5:
			var more: int = c.nodes - first.nodes
			print("OK    " if more < 60 and c.wees <= first.wees + 20 and c.MB < first.MB + 8.0 else "FOUT  ", "vier rondes later %d nodes en %.1f MB erbij" % [more, c.MB - first.MB])
	print("KLAAR duur")
	quit()
