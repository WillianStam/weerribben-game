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
	quit()
