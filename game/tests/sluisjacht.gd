extends "res://tests/levels.gd"
## The chase in Zwartsluis: follow the arrow to the lock with the police behind you, twice through it.


func _run() -> void:
	Map.go("zwartsluis")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.sound.on = false
	main.waters = "zwartsluis"
	main._choose("boat", "boat")
	for go in 3:
		main.pursuit.level = "sluis"
		main.play_chase()
		main.set_physics_process(false)
		main.countdown = 0.0
		main.pursuit.start(main.Pursuit.LEVELS.sluis.from)
		var boat = main.boat
		boat.speed = 14.0
		var shuts := [0]
		var shut := func(): shuts[0] += 1
		main.life.sluis.shut.connect(shut)
		var first := 0.0
		var falls := [0]
		var fall := func(_w): falls[0] += 1
		boat.crashed.connect(fall)
		var last := 0.0
		for i in 60 * 110:
			var spot = main._spot()
			boat.steer = 0.0
			boat.brake = false
			if spot != null:
				var to: Vector2 = main._lead(spot) - boat.pos
				# Straight on out of the lock.
				if boat.pos.distance_to(spot) < 40.0 and main.life.sluis.state != "vrij": to = Vector2.ZERO
				if to != Vector2.ZERO:
					var a := angle_difference(boat.vel_yaw, atan2(-to.x, -to.y))
					boat.steer = clampf(-a * 2.4, -1.0, 1.0)
					boat.brake = absf(a) > 0.8
			main.life.step(DT, true)
			boat.step(DT)
			main.pursuit.step(DT)
			if main._to_lock():
				if not main.course.on: main.course.begin(main.life.Sluis.at(Map.LOCK_LONG * 0.5, 0.0))
				main.course.step(DT, boat.pos)
			last = i * DT
			if shuts[0] == 1 and first == 0.0: first = last
			if not main.pursuit.on: break
		main.life.sluis.shut.disconnect(shut)
		boat.crashed.disconnect(fall)
		print("      rit %d: %.0f s, eerste deur na %.0f s, %d keer dicht, %d keer afgeschud, %d klappen" % [go, last, first, shuts[0], main.pursuit.shakes, falls[0]])
		check(shuts[0] >= 1, "de sluis is te halen")
		if not go:
			var had: int = main.pursuit.shakes
			main.pursuit._lock_at = had
			check(not main.pursuit.locked() and main.pursuit.shakes == had, "twee keer achter elkaar telt niet")
	print("KLAAR sluisjacht, fouten: %d" % bad)
	quit()
