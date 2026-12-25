extends "res://tests/moods.gd"
## What takes the graphics chip its time, on a screen as sharp as a phone: switches one thing off at a time.
## Run with a window: --resolution 1688x780 -s tests/gpu.gd -- [mood] [place on the lap]
var rid: RID

func _cost(n := 90) -> float:
	for i in 12: await process_frame
	var g := []
	for i in n:
		await process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	g.sort()
	return g[n / 2]

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var a := OS.get_cmdline_user_args()
	main.play(false)
	main.world.mood(a[0] if a.size() > 0 else "dag")
	if a.size() > 1:
		var i := int(a[1])
		main.boat.place(Map.route[i], Map.route[i + 2] - Map.route[i], 18.0)
		main.world.arrive(main.boat.pos)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in 60: await process_frame
	main.set_physics_process(false)
	main.set_process(false)
	var w = main.world
	var all := await _cost(160)
	print("alles: %.3f ms" % all)
	var off := func(name: String, hide: Callable, back: Callable):
		hide.call()
		var c: float = await _cost()
		back.call()
		var again: float = await _cost(50)
		print("   %-26s %.3f ms   (%.3f)" % [name, (all + again) * 0.5 - c, again])
	await off.call("schaduw", func(): w._sun.shadow_enabled = false, func(): w._sun.shadow_enabled = true)
	await off.call("msaa", func(): root.msaa_3d = Viewport.MSAA_DISABLED, func(): root.msaa_3d = Viewport.MSAA_2X)
	await off.call("scherm (hud)", func(): main.hud.visible = false, func(): main.hud.visible = true)
	for c in main.hud.get_children():
		if c is CanvasItem and c.visible: await off.call("   " + str(c.name) + " " + str(c.get_class()) + (" " + c.get_script().resource_path.get_file() if c.get_script() else ""), func(): c.visible = false, func(): c.visible = true)
	for c in main.get_children() + w.get_children():
		if c is Node3D and c.visible and c != w: await off.call(str(c.name) + " " + str(c.get_class()) + (" " + c.get_script().resource_path.get_file() if c.get_script() else ""), func(): c.visible = false, func(): c.visible = true)
	quit()
