extends "res://tests/race.gd"
## Autumn: only in its own mood and in the last weekends of the story, never through the snow, and gone afterwards.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	await process_frame
	var w = main.world
	var kept: Array = w.MOODS.keys()
	for m in kept:
		w.mood(m)
		check(w.herfst.visible == (m in ["herfst", "lente"]), "blaadjes bij %s: %s" % [m, w.herfst.visible])
	w.late = 1.0
	for m in ["dag", "avond", "winter", "nacht"]:
		w.mood(m)
		check(w.herfst.visible == (m != "winter"), "laat in het jaar, %s: %s" % [m, w.herfst.visible])
	w.late = 0.0
	w.mood("dag")
	for i in range(main.story.FIRST, main.story.JOBS.size(), 4):
		var j: Dictionary = main.story.JOBS[i]
		main.play_job(i, false)
		check(w.late == (0.0 if j.week < 6 or j.week in [15, 16, 17] else 0.45 if j.week in [6, 18, 19] else -1.0 if j.week in [13, 14] else 1.0) and w.herfst.visible == (j.week > 6 and j.week not in [12, 15, 16, 17, 18, 19]), "weekend %d: herfst %.2f" % [j.week + 1, w.late])
	main._main_menu()
	check(w.late == 0.0 and not w.herfst.visible, "thuis is het weer gewoon zomer")
	main._news("herfst")
	check(main.started and w.herfst.visible, "het nieuws laat je erin varen")
	for i in 120:
		main._physics_process(DT)
		main._process(DT)
	# The weather behind the menu goes along with the story.
	var month: int = Time.get_date_dict_from_system().month
	var real: String = "winter" if main.World.december() else "herfst" if month in [10, 11] else "lente" if month in [3, 4, 5] else "avond"
	for q in [[0, "avond"], [4, "avond"], [28, "avond"], [32, "herfst"], [44, "herfst"], [48, "nacht"], [52, "lente"], [56, "lente"], [60, "avond"], [64, "avond"], [68, "avond"], [72, "avond"], [76, "avond"], [80, real]]:
		main.story.done = {}
		for k in q[0]: main.story.done[main.story.FIRST + k] = 1
		main._main_menu()
		check(main.world.now == q[1], "na %d opdrachten: %s achter het menu" % [q[0], main.world.now])
	print("KLAAR herfst, fouten: ", bad)
	quit()
