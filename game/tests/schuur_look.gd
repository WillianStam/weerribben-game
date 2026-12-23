extends SceneTree
## Pictures of the shed: every boat, with few and with many stars. -s tests/schuur_look.gd -- 0 60
var main: Node


func _init() -> void: _run.call_deferred()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for n in OS.get_cmdline_user_args():
		main.story.done = {}
		for i in int(n) / 3: main.story.done[i] = 3
		main._page("schuur")
		for k in ["boat", "punter", "console", "moeras", "plank", "band", "kneeboard", "wakeboard"] if OS.get_environment("ONLY") == "" else OS.get_environment("ONLY").split(","):
			main._choose_bench(k)
			if k == "punter": main._choose_paint(2 if int(n) > 5 else 0)
			for i in 24: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../blender/preview/s_%s%s_%s.png" % ["t_" if root.size.y > root.size.x else "", n, k])
	quit()
