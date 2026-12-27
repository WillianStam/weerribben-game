extends "res://tests/moods.gd"
## Lights to sail by: on in the dark, off by day and with the police behind you, on every boat that is near, and no work by day.

var wrong := 0


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FOUT  ", what)
	if not ok: wrong += 1


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": true, "ogen": true, "standen": true}
	main.mood = "dag"
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.started = true
	var l = main.lamp
	for i in 60: main._process(DT)
	check(l.lamp == 0.0 and not l.visible and l._many.visible_instance_count == 0, "overdag brandt er niets")
	main.world.mood("nacht")
	for i in 120: main._process(DT)
	check(l.lamp > 0.95 and l.visible and l._many.visible_instance_count >= 3, "'s nachts brandt alles: %d lampjes" % l._many.visible_instance_count)
	main.pursuit.start(2)
	for i in 60: main._process(DT)
	check(l.lamp == 0.0, "met de politie achter je gaat je lamp uit")
	main.pursuit.stop()
	for i in 60: main._process(DT)
	check(l.lamp > 0.95, "en daarna weer aan")
	main.boat_node.visible = false
	for i in 60: main._process(DT)
	check(l.lamp == 0.0, "geen boot, geen lamp")
	main.boat_node.visible = true
	main.world.mood("dag")
	for i in 120: main._process(DT)
	check(not l.visible and l._many.visible_instance_count == 0, "'s ochtends weer uit")
	var t0 := Time.get_ticks_usec()
	for i in 1000: l.update(DT)
	print("      %.1f us overdag" % ((Time.get_ticks_usec() - t0) / 1000.0))
	main.world.mood("nacht")
	for i in 60: main._process(DT)
	t0 = Time.get_ticks_usec()
	for i in 1000: l.update(DT)
	var us := (Time.get_ticks_usec() - t0) / 1000.0
	check(us < 150.0, "%.1f us 's nachts" % us)
	print("KLAAR licht, fouten: %d" % wrong)
	quit()
