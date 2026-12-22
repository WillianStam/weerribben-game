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
	for i in 3: await process_frame
	await _shot("menu")
	main.play(false)
	main.racing = true
	main.next_gate = 2
	main.set_physics_process(false)
	for s in [["sloot", 20], ["dorp", 85], ["dorp2", 150], ["brug", 215], ["wijde", 400], ["slinger", 700]]:
		var p := Pilot.new()
		p.at = s[1]
		main.boat.place(Map.route[s[1]], Map.route[s[1] + 2] - Map.route[s[1]], 20.0)
		main.boat.flow = 0.6
		main.route_at = s[1]
		main.trail.clear()
		main.world.arrive(main.boat.pos)
		for i in 45:
			p.drive(main.boat, 1.0 / 60.0)
			main.boat.step(1.0 / 60.0)
			main.route_at = p.at
			main._process(1.0 / 60.0)
			if i % 3 == 0: await process_frame
		await _shot(s[0])
	quit()
