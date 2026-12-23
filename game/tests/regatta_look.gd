extends "res://tests/moods.gd"
## Pictures of the regatta part of the story. Run without --headless.
func _job(name: String, i: int, secs: float) -> void:
	main.play_job(i, false)
	main.countdown = 0.0
	main.story.go()
	var p := Pilot.new()
	p.at = main.route_at
	for k in int(secs * 60):
		p.drive(main.boat, DT)
		var s = main.story.target()
		if main.story.job.type == "sail" and s != null:
			var to: Vector2 = s + (s - main.boat.pos).normalized().orthogonal() * 4.5 - main.boat.pos
			main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)
		if main.duty.it and main.boat.pos.distance_to(main.duty.it.pos) < 12.0: main.boat.brake = true
		main.life.step(DT, true)
		main.boat.step(DT)
		main.duty.step(DT)
		main.story.step(DT)
		main.route_at = p.at
		main._process(DT)
		if k % 4 == 0 or k > secs * 60 - 4: await process_frame
	await _shot(name)

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main._choose("boat", "boat")
	await _job("reg1", 21, 7.5)
	await _job("reg2", 22, 6.0)
	await _job("reg3", 23, 5.0)
	await _job("reg4", 24, 6.0)
	quit()
