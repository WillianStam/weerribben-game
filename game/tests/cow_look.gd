extends "res://tests/beulake_look.gd"
## Pictures of the cattle barge, the mill and part eight of the story. Run without --headless.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	var barges: Array = main.life.traffic.boats.filter(func(b): return b.kind == "koepont")
	print("koeienponten: ", barges.size(), " van ", main.life.traffic.boats.size())
	if not barges.is_empty():
		var b: Dictionary = barges[0]
		main.boat.place(b.pos + Vector2(3.4, 9.0), Vector2(0, -1), 12.0)
		main.world.arrive(main.boat.pos)
		main.route_at = Map.nearest_route(main.boat.pos)
		for i in 30:
			main.life.update(DT, 1.0 + i * DT) if main.life.has_method("nothing") else main._process(DT)
			await process_frame
		var f := Boat.dir(b.yaw)
		var s := Vector2(-f.y, f.x)
		await _look("koe1", Vector3(b.pos.x + f.x * 7.5 + s.x * 4.2, 3.0, b.pos.y + f.y * 7.5 + s.y * 4.2), Vector3(b.pos.x, 0.9, b.pos.y))
	for m in main.life.get_children() + main.world.get_children():
		if m.get_script() and m.get_script().resource_path.ends_with("landmarks.gd"):
			for q in m.marks:
				if q[1] == "molen" and Map.nearest_route(q[0]) in range(50, 76):
					var p: Vector2 = Map.route[Map.nearest_route(q[0])]
					main.boat.place(p, Vector2(1, 0))
					main.world.arrive(p)
					for i in 40:
						main._process(DT)
						await process_frame
					var h: Vector2 = q[0] + (p - q[0]).normalized() * 17.0
					await _look("koe2", Vector3(h.x, 4.0, h.y), Vector3(q[0].x, 4.2, q[0].y))
	main.play_job(30, false)
	main.countdown = 0.0
	main.story.go()
	await _go(236, 2)
	var pilot := Pilot.new()
	pilot.at = 236
	for i in 60 * 14:
		pilot.drive(main.boat, DT)
		main.life.step(DT, true)
		main.boat.step(DT)
		main.duty.step(DT)
		main.story.step(DT)
		main.route_at = pilot.at
		if i % 3 == 0:
			main._process(DT * 3)
			await process_frame
		if main.duty._soap.size() > 0 and main.duty._soap[-1].age > 0.7: break
	await _shot("koe3")
	var it = main.duty.it
	var f := Boat.dir(it.yaw)
	main.hud.visible = false
	it.update(DT, 1.0, Vector3(it.pos.x, 1, it.pos.y), 220.0)
	await _look("koe4", Vector3(it.pos.x + f.x * 3.0 - f.y * 3.6, 2.6, it.pos.y + f.y * 3.0 + f.x * 3.6), Vector3(it.pos.x - f.x * 0.4, 1.4, it.pos.y - f.y * 0.4))
	if not main.duty._soap.is_empty():
		var s: Vector2 = main.duty._soap[-1].pos
		await _look("koe5", Vector3(s.x + 3.5, 2.6, s.y + 3.5), Vector3(s.x, 0.0, s.y))
	main.hud.visible = true
	main.set_process(true)
	main.hud.menus.talk([["berta", "Boe."]], func(): pass)
	for i in 60: await process_frame
	await _shot("koe6")
	quit()
