extends SceneTree
## Pictures of every page of the menu. Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/pages.gd [-- page page]
var main: Node

func _init() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/page_%s%s.png" % ["t_" if root.size.y > root.size.x else "", name])

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.story.done = {0: 3, 1: 2, 2: 1, 3: 3}
	main.radio.total = 27000
	main.jacht_best = 96.4
	main.jacht_stars = 2
	var only := OS.get_cmdline_user_args()
	for p in ["home", "race", "jacht", "plank", "schuur", "verhaal", "radio", "opties"]:
		if not only.is_empty() and not p in only: continue
		main._page(p)
		await _shot(p)
	if only.is_empty() or "praat" in only:
		main.play_job(5)
		main.hud.menus._letters = 999.0
		await _shot("praat")
		main.hud.menus._next_line()
		main.hud.menus._next_line()
		main.hud.menus._letters = 999.0
		await _shot("praat2")
	if only.is_empty() or "uitslag" in only:
		main.play_job(5, false)
		main.countdown = 0.0
		main.story.go()
		var keep: Dictionary = main.story.done.duplicate()
		main._job_done(true, 2, 2.4, "")
		main.hud.menus._end_talk()
		main.hud.menus._pop = 3.0
		await _shot("uitslag")
	quit()
