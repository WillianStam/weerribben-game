extends "res://tests/moods.gd"
## What costs the most to draw at a place: hides one kind of thing at a time. -s tests/cost.gd -- 130
func _count() -> Array:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	for a in OS.get_cmdline_user_args():
		if a == "vol": continue
		await _go(int(a), 40)
		if "vol" in OS.get_cmdline_user_args():
			print("leeg: ", await _count())
			_full()
			for i in 30:
				main.life.step(DT, true)
				main._process(DT)
		var all: Array = await _count()
		print("plek ", a, ": ", all)
		main.world._sun.shadow_enabled = false
		var c: Array = await _count()
		print("   schaduw %d driehoeken, %d opdrachten" % [all[0] - c[0], all[1] - c[1]])
		main.world._sun.shadow_enabled = true
		var kinds := {}
		for n in main.world.get_children() + main.life.get_children() + [main.boat_node, main.pursuit, main.story, main.prizes, main.duty]:
			if not n is Node3D or not n.visible: continue
			var key: String = str(n.name)
			if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh: key = "multi %d (%d-%d)" % [n.multimesh.mesh.get_faces().size() / 3, n.visibility_range_begin, n.visibility_range_end]
			elif n is MeshInstance3D: key = "mesh %d" % n.visibility_range_end
			elif n.get_script(): key = n.get_script().resource_path.get_file()
			if not kinds.has(key): kinds[key] = []
			kinds[key].append(n)
		var rows := []
		for k in kinds:
			for n in kinds[k]: n.visible = false
			var d: Array = await _count()
			for n in kinds[k]: n.visible = true
			rows.append([all[0] - d[0], all[1] - d[1], k])
		rows.sort_custom(func(x, y): return x[0] > y[0])
		for r in rows.slice(0, 6): print("   %7d %4d  %s" % r)
		rows.sort_custom(func(x, y): return x[1] > y[1])
		print("   meeste opdrachten:")
		for r in rows.slice(0, 14): print("   %7d %4d  %s" % r)
	quit()
