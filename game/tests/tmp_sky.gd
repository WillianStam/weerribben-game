extends "res://tests/moods.gd"
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.play(false)
	main.world.mood("dag")
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var sky: Sky = main.world._env.sky
	main.started = false
	var made: ShaderMaterial = sky.sky_material
	var still: ShaderMaterial = made.duplicate()
	var s := Shader.new()
	s.code = made.shader.code.replace("TIME", "1.0")
	still.shader = s
	for round in 3:
		for k in [["dag", made, 1], ["nacht", made, 1]]:
			sky.sky_material = k[1]
			sky.radiance_size = k[2]
			main.world.mood(k[0])
			for i in 40: await process_frame
			var a := Time.get_ticks_usec()
			var g := 0.0
			var n := 0.0
			for i in 300:
				await process_frame
				g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
				n += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			print("%-20s beeld %.2f ms, gpu %.2f, cpu %.2f, tekenopdrachten %d" % [k[0], (Time.get_ticks_usec() - a) / 300000.0, g / 300, n / 300, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
