extends SceneTree
## The start menu must stay in place and on screen while switching, upright and lying down.
func _init() -> void:
	var main = load("res://main.tscn").instantiate() if ResourceLoader.exists("res://main.tscn") else load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	var bad := 0
	for size in [Vector2i(1266, 585), Vector2i(585, 1266)]:
		root.size = size
		for i in 6: await process_frame
		for m in [["boat", "boat"], ["boat", "punter"], ["board", "console"], ["boat", "console"]]:
			main._choose(m[0], m[1])
			var rects := []
			for i in 8:
				await process_frame
				rects.append(main.hud.panel.get_global_rect())
			var view: Rect2 = root.get_visible_rect()
			var ok: bool = rects.all(func(r): return view.encloses(r) and r.size.x > 300)
			if not ok: bad += 1
			print("OK    " if ok else "FOUT  ", size, " ", m, " eerst ", rects[0], " daarna ", rects[-1], " scherm ", view.size)
	print("KLAAR menu, fouten: ", bad)
	quit()
