extends SceneTree
## Takes pictures at fixed spots and prints how heavy each view is.
## Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/look.gd

const SPOTS := [
	["riet", Vector2(3.6, -29), 0.0, 38, ""], ["schans", Vector2(2, -87), 0.0, 48, "up"], ["weg", Vector2(0, -123), 0.0, 62, ""],
	["plas", Vector2(0, -196), 0.0, 40, ""], ["boomstam", Vector2(0, -47), 0.0, 30, ""],
]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	print("opbouwen: %d ms" % (Time.get_ticks_msec() - t0))
	main.started = true
	main.l_help.hide()
	for s in SPOTS:
		var b = main.boat
		b.pos = s[1]
		b.yaw = s[2]
		b.vel_yaw = s[2]
		b.speed = 15.0
		b.y = 0.0
		b.vy = 0.0
		b.immune = 0.0
		main.trail.clear()
		main.cam.position = Vector3(s[1].x, 3.4, s[1].y + 7.5)
		var frames := 0
		var start := Time.get_ticks_usec()
		for i in s[3]:
			await physics_frame
			frames += 1
			if s[0] == "boomstam" and i == 5: b.jump()
			if s[4] != "" and b.airborne: b.do_trick(s[4])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/look_%s.png" % s[0])
		print("%s: %d driehoeken, %d tekenopdrachten, fps %d" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_FPS)])
	quit()
