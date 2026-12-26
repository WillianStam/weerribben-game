extends "res://tests/race.gd"
## The camera never sticks into a bridge that you sail under, whatever the bends around it. A whole lap in every village.


func _run() -> void:
	var places := OS.get_cmdline_user_args()
	for where in (places if not places.is_empty() else ["belt", "giethoorn", "zwartsluis", "kalenberg"]):
		Map.go(where)
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		main.sound.on = false
		main.lesson.known = {"varen": true, "ogen": true}
		main.waters = where
		main.play(false)
		main.countdown = 0.0
		var b = main.boat
		for lap_ in 2:
			b.place(Map.route[0], Map.route[3] - Map.route[0], 12.0)
			var quiet: bool = lap_ == 0
			var p := Pilot.new()
			var hits := {}
			var under := {}
			var was := Vector3.INF
			var jump := 0.0
			for i in 60 * (420 if quiet else 260):
				p.drive(b, DT)
				b.calm = 0.52 if quiet else 1.0
				b.step(DT)
				if i % 2 == 0: main._process(DT * 2)
				var c: Vector3 = main.cam.position
				if i > 200 and i % 2 == 0:
					if was != Vector3.INF and c.distance_to(was) < 4.0:
						jump = maxf(jump, absf(c.y - was.y))
					was = c
					for q in Map.near(Vector2(c.x, c.z), "bridge"):
						if q[5] < Map.FIT_UNDER or q[5] > 4.0 or Map.raised.has(Vector2i(int(q[0]), int(q[1]))): continue
						var rel := Vector2(c.x - q[0], c.z - q[1])
						var u := Vector2(sin(q[2]), cos(q[2]))
						if absf(rel.dot(u)) < q[3] * 0.5 and absf(rel.cross(u)) < q[4] * 0.5 and b.y < 1.4 and not b.on_land:
							under[Vector2i(q[0], q[1])] = true
							if c.y > q[5] - 0.45 and c.y < q[5] + 1.2: hits[Vector2i(q[0], q[1])] = snappedf(c.y - q[5], 0.01)
				if p.travelled >= Map.route.size(): break
			check(hits.is_empty(), "%s, %s: onder %d bruggen door, camera erin bij %s" % [where, "rustig" if quiet else "vol gas", under.size(), hits])
			check(jump < 0.50, "%s: de camera zakt rustig (hooguit %.2f m per beeld)" % [where, jump])
		main.queue_free()
		await process_frame
	print("KLAAR camera, fouten: %d" % bad)
	quit()
