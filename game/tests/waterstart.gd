extends "res://tests/race.gd"
## Behind the boat you start in the water, and the rope pulls you up. Never while you look at the menu, and again after a fall.


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	for b in main.Rider.BOARDS:
		main.mode = "board"
		main.plank = b
		main._set_player()
		main.play(true)
		for i in 40: await process_frame
		var low: float = main.body.position.y
		var wait: float = main.up
		main.countdown = 0.02
		var last := 0.0
		var backwards := false
		var end := Time.get_ticks_msec() + 2600
		while Time.get_ticks_msec() < end:
			await process_frame
			if main.up < last: backwards = true
			last = main.up
		check(wait == 0.0 and low < -0.02 and main.up == 1.0 and not backwards and main.body.position.y > low, "%s: in het water (%.2f m), dan overeind" % [b, low])
		check((main.beside.on or b == "surf") and main.racing and main.boat.tow_speed > 7.0, "%s: de boot trekt, je maat is mee" % b)
	main.boat.crash("Plons!")
	var again := false
	var stop := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < stop:
		await process_frame
		again = again or main.up < 0.9
	check(again and main.up == 1.0, "na een val kom je weer omhoog")
	main._main_menu()
	await process_frame
	main._page("plank")
	for i in 5: await process_frame
	check(main.up == 1.0 and main.down() == 0.0, "in het menu sta je gewoon")
	print("KLAAR waterstart, fouten: %d" % bad)
	quit()
