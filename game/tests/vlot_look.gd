extends "res://tests/moods.gd"
## The big raft from all sides. -- naam x y z (from the middle of the raft)
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.play(false)
	main.set_physics_process(false)
	var m: Vector2 = main.life.feest.MID
	main.boat.place(m + Vector2(-3, 18), Vector2(1, 0), 0.0)
	main.world.arrive(main.boat.pos)
	for i in 30:
		main._process(DT)
		await process_frame
	var k := 0
	for v in [Vector3(12, 5, 14), Vector3(-12, 5, 14), Vector3(-10, 6, -14), Vector3(11, 5, -13), Vector3(0, 22, 4), Vector3(3, 2.2, 11)]:
		main._process(DT)
		main.cam.fov = 45
		main.cam.global_position = Vector3(m.x, 0, m.y) + v
		main.cam.look_at(Vector3(m.x, 1.0, m.y))
		await process_frame
		await _shot("vlot%d" % k)
		k += 1
	quit()
