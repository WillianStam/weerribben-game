extends "res://tests/ronde_look.gd"
## The menu pages with all places and tracks, and the chart of the lake. Give the window size with --resolution.
func _run() -> void:
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = "beulaker"
	main.lap = "meer"
	main.pursuit.level = "meer"
	var tall := "staand" in OS.get_cmdline_user_args()
	if tall:
		root.size = Vector2i(390, 844)
		for z in 5: await process_frame
	var name_ := "s" if tall else "l"
	for page in ["jacht", "vrij", "race", "prijzen", "kaart", "natuur"]:
		main._page(page)
		for z in 25: await process_frame
		await _shot("pl_%s_%s" % [page, name_])
	quit()
