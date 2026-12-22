extends SceneTree
## Takes pictures along the route and prints how heavy each view is.
## Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/look.gd

const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")


func _init() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/look_%s.png" % name)
	print("%s: %d driehoeken, %d tekenopdrachten" % [name, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	print("opbouwen: %d ms" % (Time.get_ticks_msec() - t0))
	for m in [["boat", "boat"], ["boat", "punter"], ["board", "console"]]:
		main._choose(m[0], m[1])
		main.menu_turn = 0.7
		for i in 3: await process_frame
		await _shot("menu_%s_%s" % m)
	for d in [["dorp", "boat", 118], ["drift", "boat", 420], ["brug", "console", 215], ["slinger", "punter", 700]]:
		main._choose("boat", d[1])
		main.play(false)
		main.racing = true
		main.next_gate = 2
		main.set_physics_process(false)
		var p := Pilot.new()
		p.at = d[2]
		main.boat.place(Map.route[d[2]], Map.route[d[2] + 2] - Map.route[d[2]], 20.0)
		main.boat.flow = 0.6
		main.world.arrive(main.boat.pos)
		for i in 50:
			p.drive(main.boat, 1.0 / 60.0)
			if d[0] == "drift" and i > 22: main.boat.steer = 1.0
			main.boat.step(1.0 / 60.0)
			main.route_at = p.at
			main._process(1.0 / 60.0)
			if i % 3 == 0: await process_frame
		await _shot(d[0])
	main._choose("board", "boat")
	main.play(false)
	main.racing = true
	var side := 1.0
	for i in 330:
		var b = main.boat
		if b.angle * side > 0.62: side = -side
		b.steer = side
		if b._since_slope < 0.05: b.jump()
		if b.airborne and b.air_time < 0.12 and i > 250: b.do_trick("up")
		b.step(1.0 / 60.0)
		main._process(1.0 / 60.0)
		if i % 6 == 0: await process_frame
		if i == 200: await _shot("plank")
		if i > 262 and b.trick != "" and b.trick_t > 0.3 and b.trick_t < 0.34: break
	await _shot("plank_trick")
	# Landing after a ramp, a bump, and the ghost, lying down and upright.
	main._choose("boat", "boat")
	for shape in [Vector2i(1266, 585), Vector2i(585, 1266)]:
		var tag := "staand_" if shape.y > shape.x else ""
		root.size = shape
		for i in 4: await process_frame
		main.play(false)
		main.set_physics_process(false)
		main.racing = true
		main.next_gate = 2
		var p := Pilot.new()
		p.at = 420
		main.boat.place(Map.route[420], Map.route[422] - Map.route[420], 22.0)
		main.world.arrive(main.boat.pos)
		main.split = -1.4
		main.best = 121.3
		var g = main.ghost
		g.fetch("bestaat_niet", "boat")
		g.frames = PackedFloat32Array()
		for k in 30:
			var q: Vector2 = Map.route[424 + k / 8]
			var to: Vector2 = Map.route[426] - Map.route[424]
			g.frames.append_array([q.x + 3.0, 0.1, q.y, atan2(-to.x, -to.y)])
		g.total = 99.0
		var m: Node3D = load("res://models/boat.glb").instantiate()
		g.add_child(m)
		for x in m.find_children("*", "MeshInstance3D", true, false): x.material_override = g._paint
		main.race_time = 0.4
		for i in 20:
			p.drive(main.boat, 1.0 / 60.0)
			main.boat.step(1.0 / 60.0)
			main.route_at = p.at
			main._process(1.0 / 60.0)
			if i % 4 == 0: await process_frame
		await _shot(tag + "geest")
		main._on_landed(1.15)
		for i in 9:
			main.boat.step(1.0 / 60.0)
			main._process(1.0 / 60.0)
			await process_frame
		await _shot(tag + "landing")
		g.total = 0.0
	# Flat out through the ditch and the village, and the thumbs picture.
	for d in [["snel_dorp", "boat", 130, Vector2i(1266, 585)], ["snel_meer", "console", 330, Vector2i(1266, 585)], ["snel_staand", "boat", 700, Vector2i(585, 1266)]]:
		root.size = d[3]
		for i in 4: await process_frame
		main._choose("boat", d[1])
		main.play(false)
		main.set_physics_process(false)
		if d[0] != "snel_dorp": main.hud.hint = 0.0
		var p := Pilot.new()
		p.at = d[2]
		main.boat.place(Map.route[d[2]], Map.route[d[2] + 2] - Map.route[d[2]], 28.0)
		main.boat.flow = 1.0
		main.world.arrive(main.boat.pos)
		var f := Vector2(Map.route[d[2] + 2] - Map.route[d[2]]).normalized()
		main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
		if d[0] == "snel_dorp": main.controls.press(0, Vector2(1150, 600))
		for i in 60:
			p.drive(main.boat, 1.0 / 60.0)
			main.boat.step(1.0 / 60.0)
			main.route_at = p.at
			main._process(1.0 / 60.0)
			await process_frame
		await _shot(d[0])
	quit()
