extends "res://tests/moods.gd"
## Pictures of the menu, the list pages, the small jobs and the water in every mood. -s tests/ronde18_look.gd
func _snap(n: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../blender/preview/r18_%s.png" % n)


func _run() -> void:
	var short: bool = "kort" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 30: await process_frame
	for p in ["home"] if short else ["home", "verhaal", "prijzen", "radio"]:
		main._page(p)
		for i in 20: await process_frame
		await _snap(p)
	main.play(false)
	for m in ["avond"] if short else ["dag", "avond", "mist", "nacht", "storm"]:
		main.world.mood(m)
		await _go(130 if m == "dag" else 700 if m == "avond" else 330, 60)
		main.hud.chores.show_all()
		await _snap(m)
	main.world.mood("dag")
	await _go(420, 40)
	await _snap("meer")
	main._pause()
	for i in 20: await process_frame
	await _snap("pauze")
	print("KLAAR")
	quit()
