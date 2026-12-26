extends "res://tests/moods.gd"
## Pictures of New Year's Eve: before midnight, a milk churn, midnight and your own rocket. Run without --headless, also upright.
func _run() -> void:
	var tall := "staand" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main.all_boats = true
	main.mood = "oudjaar"
	main.play(false)
	main.lesson.stop()
	var j = main.world.jaar
	var n := 0
	for q in ["voor", "bus", "nul", "zelf"]:
		var at := 110
		if q == "bus": at = Map.nearest_route(j.sites[1].p) - 9
		if q == "nul": j.clock = 44.6
		if q == "zelf": at = 440
		main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 12.0)
		main.world.arrive(main.boat.pos)
		var t := 0.0
		var shot := false
		var long: float = {"voor": 4.6, "bus": 2.6, "nul": 4.2, "zelf": 1.9}[q]
		while t < long:
			await process_frame
			t += main.get_process_delta_time()
			if q == "bus" and j._fly.has("t") and j._fly.t > 0.05: break
			if q == "zelf" and not shot and t > 0.4:
				shot = true
				main._use()
		await _shot("rt%s%d" % ["t" if tall else "", n])
		n += 1
	quit()
