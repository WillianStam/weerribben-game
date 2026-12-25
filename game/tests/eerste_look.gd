extends "res://tests/moods.gd"
## The first minutes of sailing around freely, as somebody new sees them: a picture every ten seconds, and what was said.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.play(false)
	main.set_physics_process(false)
	var p := Pilot.new()
	p.at = Map.nearest_route(main.boat.pos)
	var said := ""
	for i in 180 * 60:
		p.drive(main.boat, DT)
		# Friends beside the water: slow down for them, as you would.
		var g = main.life.guests
		if g.state == "wait" and g.at.distance_to(main.boat.pos) < 12.0:
			main.boat.speed = 0.0
			if g.at.distance_to(main.boat.pos) > 6.0: main.boat.pos = main.boat.pos.move_toward(g.at + Map.to_bank(g.at) * -3.0, 0.1)
		main._physics_process(DT)
		if i % 4 == 0: main._process(DT * 4.0)
		var now: String = main.hud.labels.big.text + " / " + main.hud.labels.sub.text if main.hud.labels.has("big") else main.hud.labels.sub.text
		if now != said and now.length() > 3:
			said = now
			print("%4d s  %s   [%s] [%s]" % [i / 60, now, g.state, main.life.mate.state])
		if i % 600 == 300:
			main._process(DT)
			await process_frame
			await _shot("eerste%02d" % (i / 600))
	quit()
