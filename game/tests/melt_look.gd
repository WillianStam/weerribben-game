extends "res://tests/moods.gd"
## Close to the things that were melted into one mesh: a jetty, a crooked willow, the party boats, a bell at a bridge.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.play(false)
	main.world.mood("dag")
	await _go(100, 30)
	main.set_process(false)
	main.set_physics_process(false)
	main.hud.visible = false
	var Map = main.Map
	var Party = load("res://scripts/party.gd")
	var spots := {"schans1": Map.ramps[2].p, "schans2": Map.ramps[1].p, "wilg": Map.crooked[0].p, "feest": Party.MID}
	for b in main.world.bridges.list: spots["bel"] = b.bells[0].p
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	for k in spots:
		var p: Vector2 = spots[k]
		var far := 26.0 if k == "feest" else 7.0
		cam.global_position = Vector3(p.x + far * 0.7, 3.0 if far < 10.0 else 9.0, p.y + far * 0.7)
		cam.look_at(Vector3(p.x, 1.0, p.y))
		cam.fov = 60
		for i in 10: await process_frame
		root.get_texture().get_image().save_png("user://melt_%s.png" % k)
	quit()
