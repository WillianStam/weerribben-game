extends "res://tests/maat.gd"
## Every friend from close by: waiting, on the rope, in the air. "staand" for a phone held upright.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = true
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	main.hud.chores.hide_now()
	var mate = main.life.mate
	var up := "staand" in OS.get_cmdline_user_args()
	for i in 5:
		await _go(170 if up else 420, 10)
		var p := Pilot.new()
		p.at = 170 if up else 420
		mate.appear(main.boat.pos + Boat.dir(main.boat.yaw) * 14.0, i)
		await _tick(p, 20, "clean", true)
		if not up: await _near("%d_wacht" % i, 3.2)
		await _tick(p, 130, "clean", true)
		for k in 130: if mate.state == "tow": await _tick(p, 1)
		if up:
			await _shot("maatv%d" % i)
			if i == 1: break
			continue
		await _near("%d_sleep" % i, 4.0)
		if mate.state == "tow":
			mate._air = false
			mate._hop(6.0)
			for k in 22: if mate.state == "tow": await _tick(p, 1)
			await _near("%d_lucht" % i, 4.0)
	quit()

func _near(name: String, far: float) -> void:
	main.hud.visible = false
	var was: Transform3D = main.cam.global_transform
	var m: Vector3 = main.life.mate._hold.global_position
	var f := Boat.dir(main.boat.yaw).rotated(2.2) * far
	main.cam.global_position = m + Vector3(f.x, 1.5, f.y)
	main.cam.look_at(m + Vector3(0, 0.5, 0))
	main.cam.fov = 55
	await process_frame
	await _shot("maatl" + name)
	main.cam.global_transform = was
	main.hud.visible = true
