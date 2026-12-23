extends "res://tests/ronde_look.gd"
## The picture for the trip to the Beulakerwijde, and the far bank. -s tests/oever_look.gd
func _run() -> void:
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.set_process(false)
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.hud.visible = false
	var s = main.life.shore
	print(s.visible, " ", s.mesh.get_surface_count(), " ", s.mesh.get_aabb())
	_go(Map.route[512], Map.route[516] - Map.route[512], 4.0)
	main._process(DT)
	for q in [["reis", Vector3(-528, 1.7, -340), Vector3(-539, 5.6, -313)], ["oever", Vector3(-420, 2.5, -400), Vector3(-1500, 4, -900)]]:
		main.cam.fov = 60.0
		for z in 3:
			await process_frame
			main.cam.look_at_from_position(q[1], q[2])
		await _shot(q[0])
	quit()
