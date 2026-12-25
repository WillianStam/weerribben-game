extends "res://tests/story.gd"
## Jobs of the story as somebody new sees them: a picture every few seconds, and what was said. -- 0,1,2 [staand]
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_%s.png" % name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var jobs: PackedStringArray = args[0].split(",")
	Map.go(preload("res://scripts/story.gd").JOBS[int(jobs[0])].get("place", "belt"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in args: root.size = Vector2i(390, 844)
	main.set_process(false)
	for j in jobs:
		main.play_job(int(j), false)
		main.set_physics_process(false)
		main.countdown = 0.0
		if not main.story.running: main.story.go()
		var p := Pilot.new()
		p.at = main.route_at
		var said := ""
		print("== %s: %s" % [main.story.job.name, main.story.job.goal])
		for i in 60 * 75:
			if main.mode == "board":
				main.boat.steer = signf(sin(i * DT * 1.6))
				if i % 150 == 100: main.boat.jump()
			else:
				p.drive(main.boat, DT)
				if main.story.job.type == "sneak": main.boat.brake = main.boat.speed > 12.0
				if main.story.friends(): _with_friends(i)
			# As _physics_process does it, but without thumbs on the screen.
			main.life.step(DT, true)
			main.life.nature.step(DT, main.boat, main.life.birds.groups)
			main.boat.step(DT)
			main.pursuit.step(DT)
			main.story.step(DT)
			if main.course.on: main.course.step(DT, main.boat.pos)
			main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
			if i % 4 == 0: main._process(DT * 4.0)
			var now: String = main.hud.labels.big.text + " / " + main.hud.labels.sub.text if main.hud.labels.has("big") else main.hud.labels.sub.text
			if now != said and now.length() > 3:
				said = now
				print("%4d s  %s   [%s]" % [i / 60, now, main.story.line()])
			if (i % 360 == 90 or i in [200, 240] and main.story.job.has("quay")) and i < 60 * 45:
				main._process(DT)
				await process_frame
				await _shot("verhaal%s_%d" % [j, i / 360 + (10 if i in [200, 240] else 0) + int(i == 240)])
			if not main.story.running:
				print("     klaar na %.0f s" % (i * DT))
				break
		for k in 90: main._process(DT)
		await process_frame
		main.hud.menus.close()
	quit()
