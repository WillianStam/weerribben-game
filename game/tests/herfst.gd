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
		check(w.herfst.visible == (m == "herfst"), "blaadjes bij %s: %s" % [m, w.herfst.visible])
	w.late = 1.0
	for m in ["dag", "avond", "winter", "nacht"]:
		w.mood(m)
		check(w.herfst.visible == (m != "winter"), "laat in het jaar, %s: %s" % [m, w.herfst.visible])
	w.late = 0.0
	w.mood("dag")
	for i in range(main.story.FIRST, main.story.JOBS.size(), 4):
		var j: Dictionary = main.story.JOBS[i]
		main.play_job(i, false)
		check(w.late == (0.0 if j.week < 6 else 0.45 if j.week == 6 else 1.0) and w.herfst.visible == (j.week > 6 and j.week < 12), "weekend %d: herfst %.2f" % [j.week + 1, w.late])
	main._main_menu()
	check(w.late == 0.0 and not w.herfst.visible, "thuis is het weer gewoon zomer")
	main._news("herfst")
	check(main.started and w.herfst.visible, "het nieuws laat je erin varen")
	for i in 120:
		main._physics_process(DT)
		main._process(DT)
	print("KLAAR herfst, fouten: ", bad)
	quit()
