extends SceneTree
## Pictures of the second village. -s tests/place_look.gd -- [mood=dag] 130 180 ...
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void: _run.call_deferred()


func _run() -> void:
	Map.go("belt" if "belt" in OS.get_cmdline_user_args() else "beulaker" if "beulaker" in OS.get_cmdline_user_args() else "kalenberg" if "kalenberg" in OS.get_cmdline_user_args() else "giethoorn")
	var t0 := Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	print("opgebouwd in %d ms, route %d, poorten %d, boten %d" % [Time.get_ticks_msec() - t0, Map.route.size(), Map.gates.size(), main.life.traffic.boats.size()])
	main.set_process(false)
	main.waters = Map.place
	main.mood = "dag"
	var spots := []
	for a in OS.get_cmdline_user_args():
		if a in ["belt", "beulaker", "kalenberg", "kaal"]: continue
		if a.begins_with("mood="): main.mood = a.trim_prefix("mood=")
		else: spots.append(int(a))
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	for at in spots:
		main.route_at = at
		main.hud.hint = 0.0
		main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 20.0)
		main.world.arrive(main.boat.pos)
		main.life.arrive()
		var f := Boat.dir(main.boat.yaw)
		main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
		var p := Pilot.new()
		p.at = at
		for i in 30:
			p.drive(main.boat, DT)
			main.life.step(DT, true)
			main.boat.step(DT)
			main.route_at = p.at
			main._process(DT)
			if i % 4 == 0 or i > 26: await process_frame
		main.hud.visible = not "kaal" in OS.get_cmdline_user_args()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/giet_%d.png" % at)
		print("%d %s: %d driehoeken, %d opdrachten" % [at, main.boat.pos.round(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
