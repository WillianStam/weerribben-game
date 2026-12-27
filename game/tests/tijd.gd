extends "res://tests/moods.gd"
## What a frame and a step cost, in every place and in the games: the skipper sails, the clock counts. The slowest ones as
## well, because those you feel. godot --headless --path game -s tests/tijd.gd
var rows := []


func _measure(name: String, secs: float) -> void:
	var p := Pilot.new()
	p.at = main.route_at
	var step := []
	var frame := []
	main.countdown = 0.0
	for i in int(secs * 60):
		if main.mode == "boat": p.drive(main.boat, DT)
		else: main.boat.steer = signf(sin(i * DT * 1.6))
		var a := Time.get_ticks_usec()
		main._physics_process(DT)
		var b := Time.get_ticks_usec()
		main._process(DT)
		step.append(b - a)
		frame.append(Time.get_ticks_usec() - b)
		if frame[-1] > 6000: print("     beeld %d: %.1f ms, '%s'" % [i, frame[-1] / 1000.0, main.hud.labels.message.text])
		if i % 10 == 0: await process_frame
	step.sort()
	frame.sort()
	var mid := func(q: Array) -> float: return q.reduce(func(x, y): return x + y) / float(q.size()) / 1000.0
	print("%-22s stap %.2f ms (99%%: %.1f)   beeld %.2f ms (99%%: %.1f, ergste %.1f)" % [name, mid.call(step), step[int(step.size() * 0.99)] / 1000.0, mid.call(frame), frame[int(frame.size() * 0.99)] / 1000.0, frame[-1] / 1000.0])


func _run() -> void:
	for place in ["belt", "giethoorn", "beulaker", "zwartsluis", "kalenberg"]:
		Map.go(place)
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		main.sound.on = false
		main.waters = place
		main.tow_where = place
		main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
		main.play(false)
		await _measure(place, 12.0)
		if place == "belt":
			main.play_chase()
			await _measure("  achtervolging", 12.0)
			main.play_moving("belt")
			await _measure("  verhuizing", 12.0)
			main.play_banana()
			await _measure("  banaan", 12.0)
			main.play_fight()
			await _measure("  watergevecht", 12.0)
			main.play_sailing()
			await _measure("  zeilwedstrijd", 12.0)
			main.play_still("mand")
			main.mand._key = true
			main._physics_process(DT)
			main.mand.state = "vaar"
			await _measure("  luchtballon", 12.0)
			main._main_menu()
			main.mode = "board"
			main._set_player()
			main.play(true)
			await _measure("  achter de boot", 12.0)
		main.free()
		await process_frame
	print("KLAAR tijd")
	quit()
