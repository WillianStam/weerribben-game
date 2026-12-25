extends SceneTree
## Pictures of a trick with its dial, a good landing, a fall and the crate. Run with a window; -- staand for upright.
const Map = preload("res://scripts/map.gd")

func _init() -> void: _run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_%s.png" % name)

func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	var tag := "s_" if "staand" in OS.get_cmdline_user_args() else ""
	for d in [["hoofd", "", 0, "boat", "boat"], ["goed", "up", 1, "boat", "boat"], ["mis", "down_left", 3, "boat", "boat"], ["plank", "up", 3, "board", "boat"], ["bocht", "", 0, "boat", "boat"]]:
		main._choose(d[3], d[4])
		main.play(false)
		main.set_physics_process(false)
		main.countdown = 0.0
		main.hud.hint = 0.0
		main.landing.known = 0
		var b = main.boat
		if d[3] == "boat":
			var q: Dictionary = Map.ramps.filter(func(r): return r.has("park"))[3]
			b.place(q.p - q.d * 14.0, q.d, 24.0)
			if d[0] == "bocht": b.place(Vector2(1000, 150), Vector2(0, 1), 22.0)
			if d[0] == "hoofd":
				var l: Array = Map.trunks.filter(func(x): return Map.headroom(x, 0.0) > 1.6)[0]
				var way := Vector2(-sin(l[2]), -cos(l[2]))
				b.place(Vector2(l[0], l[1]) - way * 15.0, way, 20.0)
		main.world.arrive(b.pos)
		var f := Vector2(-sin(b.vel_yaw), -cos(b.vel_yaw))
		main.cam.position = Vector3(b.pos.x - f.x * 7, 3, b.pos.y - f.y * 7)
		var t := -1.0
		var n := 0
		for i in 700:
			if d[3] == "board" and t < 0.0: b.steer = 1.0 if fmod(i / 60.0, 3.0) < 1.5 else -1.0
			if d[3] == "board" and b._since_slope < 0.05 and i > 200: b.jump()
			if d[0] == "bocht": b.steer = 1.0 if fmod(i / 60.0, 1.6) < 0.8 else -1.0
			if d[0] == "hoofd" and i == 24: b.jump()
			b.step(1.0 / 60.0)
			main._process(1.0 / 60.0)
			await process_frame
			if b.airborne and b.launched and t < 0.0:
				t = 0.0
				for k in d[2]: b.do_trick(d[1])
			if t >= 0.0:
				t += 1.0 / 60.0
				n += 1
				if n % 12 == 4 and n < 170: await _shot("%s%s_%02d" % [tag, d[0], n / 12])
				if n > 170: break
			if d[0] == "bocht" and i % 14 == 10 and i < 200: await _shot("%s%s_%02d" % [tag, d[0], i / 14])
			if d[0] == "bocht" and i > 200: break
			if d[0] == "hoofd" and i % 8 == 0 and i < 160: await _shot("%s%s_%02d" % [tag, d[0], i / 8])
			if d[0] == "hoofd" and i > 160: break
	print("KLAAR")
	quit()
